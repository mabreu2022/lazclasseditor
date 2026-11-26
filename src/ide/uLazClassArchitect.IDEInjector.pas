{******************************************************************************
  LazClassArchitect - Lazarus IDE Extension for Visual Class Design &
  Firebird 5.0 Reverse Engineering (DB-to-Class / DAO Generator)

  Unit: uLazClassArchitect.IDEInjector.pas
  Layer: IDE.Bridge (Uses SourceEditorManagerIntf, CodeTools & LazarusIDE to
         inject/update classes in active editor or create new project units)
******************************************************************************}
unit uLazClassArchitect.IDEInjector;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils,
  // LazUtils
  LazFileUtils,
  // BuildIntf / IDEIntf
  ProjectIntf, LazIDEIntf, SrcEditorIntf,
  // CodeTools
  CodeToolManager, CodeCache, CodeTree, PascalParserTool, PascalReaderTool,
  // LazClassArchitect
  uLazClassArchitect.Contracts,
  uLazClassArchitect.Models;

type
  { TIDECodeInjector }
  TIDECodeInjector = class(TInterfacedObject, IIDECodeInjector)
  private
    function ResolveActiveCodeBuffer(AEditor: TSourceEditorInterface): TCodeBuffer;
    function TryRepairMisplacedClassInEditor(AEditor: TSourceEditorInterface; AErrorLine: Integer): Boolean;
    function FindExistingTypeDefNode(ATool: TCodeTool; const ATypeName: string): TCodeTreeNode;
    function AdjustReplaceStartLineForHeaderComments(ALines: TStrings;
      ATypeStartLine: Integer; const AClassName: string): Integer;
    function FindInterfaceInsertionLine(ATool: TCodeTool; out ANeedsTypeKeyword: Boolean): Integer;
    function FindImplementationInsertionLine(ATool: TCodeTool): Integer;
    function MethodExistsInImplementation(ATool: TCodeTool; const AClassName, AMethodName: string): Boolean;
    function BuildFilteredImplementationBlock(ATool: TCodeTool; const AModel: IClassModel;
      const AGenerator: IPascalCodeGenerator; const AOptions: TPascalCodeGenOptions): string;
  public
    function InjectClassIntoActiveUnit(const AModel: IClassModel;
      const AGenerator: IPascalCodeGenerator;
      const AOptions: TPascalCodeGenOptions;
      out AErrorMessage: string): Boolean;
    function ReplaceActiveEditorSource(const AUnitSource: string;
      out AErrorMessage: string): Boolean;
    function CreateAndAddUnitToActiveProject(const ATargetFileName, AUnitSource: string;
      AOpenInEditor: Boolean; out AErrorMessage: string): Boolean;
  end;

implementation

{ TIDECodeInjector }

function TIDECodeInjector.ResolveActiveCodeBuffer(AEditor: TSourceEditorInterface): TCodeBuffer;
begin
  Result := nil;
  if AEditor = nil then
    Exit;
  if LazarusIDE <> nil then
    LazarusIDE.SaveSourceEditorChangesToCodeCache(AEditor)
  else
    AEditor.UpdateCodeBuffer;

  if AEditor.CodeToolsBuffer is TCodeBuffer then
    Result := TCodeBuffer(AEditor.CodeToolsBuffer);
  if (Result = nil) and (AEditor.FileName <> '') then
    Result := CodeToolBoss.FindFile(AEditor.FileName);
end;

function TIDECodeInjector.TryRepairMisplacedClassInEditor(
  AEditor: TSourceEditorInterface; AErrorLine: Integer): Boolean;
var
  LLines: TStringList;
  LErrIdx, LTopIdx, LInnerEndIdx, LOuterEndIdx, I: Integer;
  LLineTrim, LOuterEndLine: string;
begin
  Result := False;
  if (AEditor = nil) or (AErrorLine < 2) or (AErrorLine > AEditor.LineCount) then
    Exit;

  LLines := TStringList.Create;
  try
    LLines.Assign(AEditor.Lines);
    LErrIdx := AErrorLine - 1; // 0-based
    LLineTrim := LowerCase(Trim(LLines[LErrIdx]));
    if (Pos('= class', LLineTrim) = 0) and (Pos('= interface', LLineTrim) = 0) then
      Exit;

    // Walk up over generated header comments/attributes right above the misplaced class
    LTopIdx := LErrIdx;
    while LTopIdx > 0 do
    begin
      LLineTrim := Trim(LLines[LTopIdx - 1]);
      if (LLineTrim = '') or
         ((Length(LLineTrim) >= 2) and (LLineTrim[1] = '{') and (LLineTrim[Length(LLineTrim)] = '}')) or
         ((Length(LLineTrim) >= 2) and (LLineTrim[1] = '[') and (LLineTrim[Length(LLineTrim)] = ']')) then
        Dec(LTopIdx)
      else
        Break;
    end;

    // Find the two consecutive 'end;' lines closing the inner injected class and the outer class
    LInnerEndIdx := -1;
    LOuterEndIdx := -1;
    for I := LErrIdx + 1 to LLines.Count - 2 do
    begin
      if SameText(Trim(LLines[I]), 'end;') then
      begin
        LInnerEndIdx := I;
        if SameText(Trim(LLines[I + 1]), 'end;') then
        begin
          LOuterEndIdx := I + 1;
          Break;
        end;
      end;
      if SameText(Trim(LLines[I]), 'implementation') then
        Break;
    end;

    if (LInnerEndIdx > LErrIdx) and (LOuterEndIdx = LInnerEndIdx + 1) then
    begin
      LOuterEndLine := LLines[LOuterEndIdx];
      LLines.Delete(LOuterEndIdx);
      LLines.Insert(LTopIdx, '');
      LLines.Insert(LTopIdx, LOuterEndLine);
      AEditor.ReplaceLines(1, AEditor.LineCount, TrimRight(LLines.Text), True);
      AEditor.UpdateCodeBuffer;
      Result := True;
    end;
  finally
    LLines.Free;
  end;
end;

function TIDECodeInjector.FindExistingTypeDefNode(ATool: TCodeTool;
  const ATypeName: string): TCodeTreeNode;
var
  LNode, LChild: TCodeTreeNode;
  LDefName: string;
begin
  Result := nil;
  if (ATool = nil) or (ATool.Tree = nil) then
    Exit;

  LNode := ATool.Tree.Root;
  while LNode <> nil do
  begin
    if LNode.Desc = ctnTypeDefinition then
    begin
      LChild := LNode.FirstChild;
      if (LChild <> nil) and (LChild.Desc in [ctnClass, ctnClassInterface]) and
         ((LChild.SubDesc and ctnsForwardDeclaration) = 0) then
      begin
        LDefName := Trim(ATool.ExtractDefinitionName(LNode));
        if SameText(LDefName, ATypeName) then
          Exit(LNode);
      end;
    end;
    LNode := LNode.Next;
  end;
end;

function TIDECodeInjector.AdjustReplaceStartLineForHeaderComments(
  ALines: TStrings; ATypeStartLine: Integer; const AClassName: string): Integer;
var
  LTrim: string;
begin
  Result := ATypeStartLine;
  if ALines = nil then
    Exit;

  while Result > 1 do
  begin
    LTrim := Trim(ALines[Result - 2]); // 0-based line right above Result
    if SameText(LTrim, '{ ' + AClassName + ' }') or
       (Pos('{ @Table:', LTrim) = 1) or
       (Pos('[Table(', LTrim) = 1) then
      Dec(Result)
    else
      Break;
  end;
end;

function TIDECodeInjector.FindInterfaceInsertionLine(ATool: TCodeTool;
  out ANeedsTypeKeyword: Boolean): Integer;
var
  LNode, LLastTypeSection, LImplNode: TCodeTreeNode;
  LCaret: TCodeXYPosition;
begin
  Result := -1;
  ANeedsTypeKeyword := True;
  if (ATool = nil) or (ATool.Tree = nil) then
    Exit;

  LLastTypeSection := nil;
  LImplNode := ATool.FindImplementationNode;

  LNode := ATool.Tree.Root;
  while LNode <> nil do
  begin
    if (LImplNode <> nil) and (LNode.StartPos >= LImplNode.StartPos) then
      Break;
    if LNode.Desc = ctnTypeSection then
      LLastTypeSection := LNode;
    LNode := LNode.Next;
  end;

  { IMPORTANT: TSourceEditorInterface.InsertLine(StartLine, ...) inserts BEFORE StartLine!
    - For LLastTypeSection.EndPos (which sits at the end of 'end;' on line LCaret.Y),
      we must pass LCaret.Y + 1 so the new class is inserted AFTER 'end;' (never inside the prior class!).
    - For LImplNode.StartPos (which sits on 'implementation' at line LCaret.Y),
      passing LCaret.Y inserts right BEFORE 'implementation'. }
  if LLastTypeSection <> nil then
  begin
    ANeedsTypeKeyword := False;
    if ATool.CleanPosToCaret(LLastTypeSection.EndPos, LCaret) then
      Result := LCaret.Y + 1;
  end
  else if LImplNode <> nil then
  begin
    ANeedsTypeKeyword := True;
    if ATool.CleanPosToCaret(LImplNode.StartPos, LCaret) then
      Result := LCaret.Y;
  end;
end;

function TIDECodeInjector.FindImplementationInsertionLine(ATool: TCodeTool): Integer;
var
  LTargetNode: TCodeTreeNode;
  LCaret: TCodeXYPosition;
begin
  Result := -1;
  if (ATool = nil) or (ATool.Tree = nil) then
    Exit;

  LTargetNode := ATool.FindInitializationNode;
  if LTargetNode = nil then
    LTargetNode := ATool.FindFinalizationNode;
  if LTargetNode = nil then
    LTargetNode := ATool.FindRootNode(ctnEndPoint);

  if (LTargetNode <> nil) and ATool.CleanPosToCaret(LTargetNode.StartPos, LCaret) then
    Result := LCaret.Y;
end;

function TIDECodeInjector.MethodExistsInImplementation(ATool: TCodeTool;
  const AClassName, AMethodName: string): Boolean;
var
  LNode, LImplNode: TCodeTreeNode;
  LProcClass, LProcName: string;
begin
  Result := False;
  if (ATool = nil) or (ATool.Tree = nil) then
    Exit;

  LImplNode := ATool.FindImplementationNode;
  if LImplNode = nil then
    Exit;

  LNode := LImplNode.FirstChild;
  while LNode <> nil do
  begin
    if LNode.Desc = ctnProcedure then
    begin
      LProcClass := Trim(ATool.ExtractClassNameOfProcNode(LNode, True, False));
      LProcName := Trim(ATool.ExtractProcName(LNode, [phpWithoutClassName]));
      if SameText(LProcClass, AClassName) and SameText(LProcName, AMethodName) then
        Exit(True);
    end;
    LNode := LNode.NextBrother;
  end;
end;

function TIDECodeInjector.BuildFilteredImplementationBlock(ATool: TCodeTool;
  const AModel: IClassModel; const AGenerator: IPascalCodeGenerator;
  const AOptions: TPascalCodeGenOptions): string;
var
  LFilteredModel: IClassModel;
  LFilteredOpts: TPascalCodeGenOptions;
  I, J: Integer;
  LSrcMtd, LDstMtd: IMethodModel;
  LSrcParam: IParameterModel;
  LHasAnyNewMethod: Boolean;
begin
  if AModel.EntityKind = cekInterface then
    Exit('');

  AModel.SynchronizeBackingFieldsAndAccessors(AOptions.FieldPrefix);

  LFilteredOpts := AOptions;
  if MethodExistsInImplementation(ATool, AModel.Name, 'Create') and
     MethodExistsInImplementation(ATool, AModel.Name, 'Destroy') then
    LFilteredOpts.GenerateConstructorDestructor := False;
  if MethodExistsInImplementation(ATool, AModel.Name, 'Clear') then
    LFilteredOpts.GenerateClearMethod := False;
  if MethodExistsInImplementation(ATool, AModel.Name, 'AssignFrom') then
    LFilteredOpts.GenerateAssignMethod := False;

  LFilteredModel := TClassModel.Create(AModel.Name, AModel.AncestorName, AModel.EntityKind);
  LFilteredModel.SourceTableName := AModel.SourceTableName;

  for I := 0 to AModel.FieldCount - 1 do
    LFilteredModel.AddField(AModel.Fields[I].Name, AModel.Fields[I].DataType, AModel.Fields[I].Visibility);

  for I := 0 to AModel.PropertyCount - 1 do
    LFilteredModel.AddProperty(AModel.Properties[I].Name, AModel.Properties[I].DataType,
      AModel.Properties[I].Visibility, pakField, pakField);

  LHasAnyNewMethod := LFilteredOpts.GenerateConstructorDestructor or
                      LFilteredOpts.GenerateClearMethod or
                      LFilteredOpts.GenerateAssignMethod;

  for I := 0 to AModel.MethodCount - 1 do
  begin
    LSrcMtd := AModel.Methods[I];
    if not MethodExistsInImplementation(ATool, AModel.Name, LSrcMtd.Name) then
    begin
      LDstMtd := LFilteredModel.AddMethod(LSrcMtd.Name, LSrcMtd.Kind,
        LSrcMtd.ReturnType, LSrcMtd.Visibility, LSrcMtd.Bindings);
      LDstMtd.IsClassMethod := LSrcMtd.IsClassMethod;
      LDstMtd.BodyLines.Assign(LSrcMtd.BodyLines);
      for J := 0 to LSrcMtd.ParameterCount - 1 do
      begin
        LSrcParam := LSrcMtd.Parameters[J];
        LDstMtd.AddParameter(LSrcParam.Name, LSrcParam.DataType,
          LSrcParam.Modifier, LSrcParam.DefaultValue);
      end;
      LHasAnyNewMethod := True;
    end;
  end;

  if not LHasAnyNewMethod then
    Result := ''
  else
    Result := AGenerator.GenerateClassImplementation(LFilteredModel, LFilteredOpts);
end;

function TIDECodeInjector.InjectClassIntoActiveUnit(const AModel: IClassModel;
  const AGenerator: IPascalCodeGenerator;
  const AOptions: TPascalCodeGenOptions;
  out AErrorMessage: string): Boolean;
var
  LEditor: TSourceEditorInterface;
  LBuffer: TCodeBuffer;
  LTool: TCodeTool;
  LExistingTypeNode: TCodeTreeNode;
  LStartCaret, LEndCaret: TCodeXYPosition;
  LClassDecl, LClassImpl, LBlockToInsert: string;
  LInsertLine, LReplaceStartLine: Integer;
  LNeedsTypeKeyword: Boolean;
begin
  Result := False;
  AErrorMessage := '';

  if (SourceEditorManagerIntf = nil) or (SourceEditorManagerIntf.ActiveEditor = nil) then
  begin
    AErrorMessage := 'Nenhum editor de código ativo no Lazarus IDE.';
    Exit;
  end;

  LEditor := SourceEditorManagerIntf.ActiveEditor;
  if LEditor.ReadOnly then
  begin
    AErrorMessage := 'A unit ativa no editor está marcada como somente-leitura.';
    Exit;
  end;

  LEditor.BeginUpdate;
  LEditor.BeginUndoBlock;
  try
    LBuffer := ResolveActiveCodeBuffer(LEditor);
    if (LBuffer = nil) or (not CodeToolBoss.Explore(LBuffer, LTool, False, False)) then
    begin
      // Auto-heal if a previous injection placed a class inside TForm1 right before 'end;'
      if (LBuffer <> nil) and TryRepairMisplacedClassInEditor(LEditor, CodeToolBoss.ErrorLine) then
        LBuffer := ResolveActiveCodeBuffer(LEditor);

      if (LBuffer = nil) or (not CodeToolBoss.Explore(LBuffer, LTool, False, False)) then
      begin
        AErrorMessage := Format('CodeTools não pôde analisar a unit ativa (Linha %d, Col %d): %s',
          [CodeToolBoss.ErrorLine, CodeToolBoss.ErrorColumn, CodeToolBoss.ErrorMessage]);
        Exit;
      end;
    end;

    LClassDecl := AGenerator.GenerateClassInterfaceDecl(AModel, AOptions);
    LExistingTypeNode := FindExistingTypeDefNode(LTool, AModel.Name);

    // 1. Insert or update class declaration in interface section
    if (LExistingTypeNode <> nil) and
       LTool.CleanPosToCaret(LExistingTypeNode.StartPos, LStartCaret) and
       LTool.CleanPosToCaret(LExistingTypeNode.EndPos, LEndCaret) then
    begin
      LReplaceStartLine := AdjustReplaceStartLineForHeaderComments(
        LEditor.Lines, LStartCaret.Y, AModel.Name);
      LEditor.ReplaceLines(LReplaceStartLine, LEndCaret.Y, LClassDecl, True);
    end
    else
    begin
      LInsertLine := FindInterfaceInsertionLine(LTool, LNeedsTypeKeyword);
      if LInsertLine <= 0 then
      begin
        AErrorMessage := 'Não foi possível localizar a seção interface/implementation da unit ativa.';
        Exit;
      end;

      if LNeedsTypeKeyword then
        LBlockToInsert := 'type' + LineEnding + LClassDecl + LineEnding
      else
        LBlockToInsert := LineEnding + LClassDecl;

      LEditor.InsertLine(LInsertLine, LBlockToInsert, True);
    end;

    // 2. Re-sync CodeTools buffer after interface edit to get exact implementation line numbers
    LBuffer := ResolveActiveCodeBuffer(LEditor);
    if (LBuffer <> nil) and CodeToolBoss.Explore(LBuffer, LTool, False, False) then
    begin
      if AModel.EntityKind = cekClass then
      begin
        LClassImpl := BuildFilteredImplementationBlock(LTool, AModel, AGenerator, AOptions);
        if Trim(LClassImpl) <> '' then
        begin
          LInsertLine := FindImplementationInsertionLine(LTool);
          if LInsertLine > 0 then
            LEditor.InsertLine(LInsertLine, LineEnding + LClassImpl + LineEnding, True);
        end;
      end;
    end
    else
    begin
      AErrorMessage := Format('Erro ao sincronizar seção implementation (Linha %d): %s',
        [CodeToolBoss.ErrorLine, CodeToolBoss.ErrorMessage]);
      Exit;
    end;

    LEditor.Modified := True;
    LEditor.UpdateCodeBuffer;
    Result := True;
  finally
    LEditor.EndUndoBlock;
    LEditor.EndUpdate;
  end;
end;

function TIDECodeInjector.ReplaceActiveEditorSource(const AUnitSource: string;
  out AErrorMessage: string): Boolean;
var
  LEditor: TSourceEditorInterface;
begin
  Result := False;
  AErrorMessage := '';

  if (SourceEditorManagerIntf = nil) or (SourceEditorManagerIntf.ActiveEditor = nil) then
  begin
    AErrorMessage := 'Nenhum editor ativo disponível no Lazarus IDE.';
    Exit;
  end;

  LEditor := SourceEditorManagerIntf.ActiveEditor;
  if LEditor.ReadOnly then
  begin
    AErrorMessage := 'O editor ativo está em modo somente-leitura.';
    Exit;
  end;

  LEditor.BeginUpdate;
  LEditor.BeginUndoBlock;
  try
    if LEditor.LineCount > 0 then
      LEditor.ReplaceLines(1, LEditor.LineCount, AUnitSource, False)
    else
      LEditor.SourceText := AUnitSource;
    LEditor.Modified := True;
    LEditor.UpdateCodeBuffer;
    Result := True;
  finally
    LEditor.EndUndoBlock;
    LEditor.EndUpdate;
  end;
end;

function TIDECodeInjector.CreateAndAddUnitToActiveProject(
  const ATargetFileName, AUnitSource: string;
  AOpenInEditor: Boolean; out AErrorMessage: string): Boolean;
var
  LFileName, LDir: string;
  LStream: TFileStream;
  LFlags: TOpenFlags;
  LNewFlags: TNewFlags;
begin
  Result := False;
  AErrorMessage := '';
  LFileName := Trim(ATargetFileName);

  // If no explicit file path on disk is given, create a new unsaved editor unit in Lazarus IDE
  if (LFileName = '') or (ExtractFileDir(LFileName) = '') then
  begin
    if LazarusIDE = nil then
    begin
      AErrorMessage := 'Interface LazarusIDE não disponível.';
      Exit;
    end;
    if (LFileName <> '') and (ExtractFileExt(LFileName) = '') then
      LFileName := LFileName + '.pas';

    LNewFlags := [nfIsPartOfProject, nfCreateDefaultSrc];
    if AOpenInEditor then
      Include(LNewFlags, nfOpenInEditor);

    Result := LazarusIDE.DoNewEditorFile(FileDescriptorUnit, LFileName, AUnitSource, LNewFlags) = 1 {mrOk};
    if not Result then
      AErrorMessage := 'LazarusIDE.DoNewEditorFile não pôde criar a nova unit.';
    Exit;
  end;

  if ExtractFileExt(LFileName) = '' then
    LFileName := LFileName + '.pas';

  LDir := ExtractFileDir(LFileName);
  if (LDir <> '') and (not DirectoryExists(LDir)) then
    ForceDirectories(LDir);

  try
    LStream := TFileStream.Create(LFileName, fmCreate);
    try
      if Length(AUnitSource) > 0 then
        LStream.WriteBuffer(AUnitSource[1], Length(AUnitSource));
    finally
      LStream.Free;
    end;

    if LazarusIDE <> nil then
    begin
      LFlags := [ofOnlyIfExists, ofAddToRecent, ofRegularFile, ofAddToProject];
      if not AOpenInEditor then
        Include(LFlags, ofDoNotActivateSourceEditor);
      LazarusIDE.DoOpenEditorFile(LFileName, -1, -1, LFlags);
    end;
    Result := True;
  except
    on E: Exception do
      AErrorMessage := 'Erro ao gravar ou adicionar unit ao projeto: ' + E.Message;
  end;
end;

end.
