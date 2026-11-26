{******************************************************************************
  LazClassArchitect - Lazarus IDE Extension for Visual Class Design &
  Firebird 5.0 Reverse Engineering (DB-to-Class / DAO Generator)

  Unit: uLazClassArchitect.CodeInspector.pas
  Layer: IDE.Bridge (Uses CodeTools & SrcEditorIntf to inspect classes in active unit)
******************************************************************************}
unit uLazClassArchitect.CodeInspector;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils,
  // LazUtils
  LazFileUtils,
  // IDEIntf
  LazIDEIntf, SrcEditorIntf,
  // CodeTools
  CodeToolManager, CodeCache, CodeTree, PascalParserTool, PascalReaderTool,
  // LazClassArchitect
  uLazClassArchitect.Contracts,
  uLazClassArchitect.Models;

type
  { TIDECodeInspector }
  TIDECodeInspector = class(TInterfacedObject, IIDECodeInspector)
  private
    function NodeDescToVisibility(ADesc: TCodeTreeNodeDesc;
      ADefault: TMemberVisibility = mvPublic): TMemberVisibility;
    procedure ExtractClassInheritanceToModel(ATool: TCodeTool;
      AClassNode: TCodeTreeNode; const AModel: IClassModel);
    procedure ParsePropertySpecifiers(const AFullPropDecl: string;
      const AProp: IPropertyModel);
    procedure ExtractParametersFromProcNode(ATool: TCodeTool;
      AProcNode: TCodeTreeNode; const AMethod: IMethodModel);
    procedure ExtractMembersFromSectionNode(ATool: TCodeTool;
      ASectionNode: TCodeTreeNode; AVisibility: TMemberVisibility;
      const AModel: IClassModel);
    function InspectCodeBuffer(ABuffer: TCodeBuffer; const AUnitName: string;
      out AClasses: TClassModelArray; out AErrorMessage: string): Boolean;
  public
    function HasActiveSourceEditor: Boolean;
    function GetActiveUnitFileName: string;
    function GetActiveUnitName: string;
    function InspectActiveUnitClasses(out AClasses: TClassModelArray;
      out AErrorMessage: string): Boolean;
    function InspectSourceClasses(const ASourceText, AUnitName: string;
      out AClasses: TClassModelArray; out AErrorMessage: string): Boolean;
  end;

implementation

{ TIDECodeInspector }

function TIDECodeInspector.HasActiveSourceEditor: Boolean;
begin
  Result := (SourceEditorManagerIntf <> nil) and
            (SourceEditorManagerIntf.ActiveEditor <> nil);
end;

function TIDECodeInspector.GetActiveUnitFileName: string;
begin
  if HasActiveSourceEditor then
    Result := SourceEditorManagerIntf.ActiveEditor.FileName
  else
    Result := '';
end;

function TIDECodeInspector.GetActiveUnitName: string;
var
  LFileName: string;
begin
  LFileName := GetActiveUnitFileName;
  if LFileName <> '' then
    Result := ExtractFileNameOnly(LFileName)
  else if HasActiveSourceEditor then
    Result := ChangeFileExt(SourceEditorManagerIntf.ActiveEditor.PageName, '')
  else
    Result := 'uGeneratedEntities';
end;

function TIDECodeInspector.NodeDescToVisibility(ADesc: TCodeTreeNodeDesc;
  ADefault: TMemberVisibility): TMemberVisibility;
begin
  case ADesc of
    ctnClassPrivate:   Result := mvPrivate;
    ctnClassProtected: Result := mvProtected;
    ctnClassPublic:    Result := mvPublic;
    ctnClassPublished: Result := mvPublished;
  else
    Result := ADefault;
  end;
end;

procedure TIDECodeInspector.ExtractClassInheritanceToModel(ATool: TCodeTool;
  AClassNode: TCodeTreeNode; const AModel: IClassModel);
var
  FRawInh, LClean: string;
  LParts: TStringList;
  I: Integer;
begin
  FRawInh := Trim(ATool.ExtractClassInheritance(AClassNode, []));
  if FRawInh = '' then
  begin
    if AModel.EntityKind = cekClass then
      AModel.AncestorName := 'TObject'
    else
      AModel.AncestorName := 'IInterface';
    Exit;
  end;

  LClean := FRawInh;
  if (Length(LClean) >= 2) and (LClean[1] = '(') and (LClean[Length(LClean)] = ')') then
    LClean := Copy(LClean, 2, Length(LClean) - 2);

  LParts := TStringList.Create;
  try
    LParts.Delimiter := ',';
    LParts.StrictDelimiter := True;
    LParts.DelimitedText := LClean;
    if LParts.Count > 0 then
    begin
      AModel.AncestorName := Trim(LParts[0]);
      for I := 1 to LParts.Count - 1 do
        if Trim(LParts[I]) <> '' then
          AModel.ImplementedInterfaces.Add(Trim(LParts[I]));
    end;
  finally
    LParts.Free;
  end;
end;

procedure TIDECodeInspector.ParsePropertySpecifiers(const AFullPropDecl: string;
  const AProp: IPropertyModel);
var
  FTokens: TStringList;
  S, LTok, LNext: string;
  I: Integer;
  LInToken: string;
  C: Char;
begin
  AProp.ReadKind := pakNone;
  AProp.WriteKind := pakNone;
  AProp.ReadMemberName := '';
  AProp.WriteMemberName := '';

  FTokens := TStringList.Create;
  try
    S := AFullPropDecl;
    LInToken := '';
    for I := 1 to Length(S) do
    begin
      C := S[I];
      if C in ['A'..'Z', 'a'..'z', '0'..'9', '_'] then
        LInToken := LInToken + C
      else
      begin
        if LInToken <> '' then
        begin
          FTokens.Add(LInToken);
          LInToken := '';
        end;
      end;
    end;
    if LInToken <> '' then
      FTokens.Add(LInToken);

    for I := 0 to FTokens.Count - 2 do
    begin
      LTok := LowerCase(FTokens[I]);
      LNext := FTokens[I + 1];
      if LTok = 'read' then
      begin
        AProp.ReadMemberName := LNext;
        if Pos('GET', UpperCase(LNext)) = 1 then
          AProp.ReadKind := pakMethod
        else
          AProp.ReadKind := pakField;
      end
      else if LTok = 'write' then
      begin
        AProp.WriteMemberName := LNext;
        if Pos('SET', UpperCase(LNext)) = 1 then
          AProp.WriteKind := pakMethod
        else
          AProp.WriteKind := pakField;
      end;
    end;
  finally
    FTokens.Free;
  end;
end;

procedure TIDECodeInspector.ExtractParametersFromProcNode(ATool: TCodeTool;
  AProcNode: TCodeTreeNode; const AMethod: IMethodModel);
var
  LParamListNode, LParamNode: TCodeTreeNode;
  LParamName, LParamType, LRawNode: string;
  LModifier: TParamModifier;
begin
  LParamListNode := ATool.GetProcParamList(AProcNode, True);
  if LParamListNode = nil then
    Exit;

  LParamNode := LParamListNode.FirstChild;
  while LParamNode <> nil do
  begin
    if LParamNode.Desc = ctnVarDefinition then
    begin
      LParamName := Trim(ATool.ExtractDefinitionName(LParamNode));
      LParamType := Trim(ATool.ExtractDefinitionNodeType(LParamNode));
      LRawNode := LowerCase(Trim(ATool.ExtractNode(LParamNode, [phpWithVarModifiers])));

      LModifier := pmValue;
      if Pos('constref ', LRawNode) = 1 then
        LModifier := pmConstRef
      else if Pos('const ', LRawNode) = 1 then
        LModifier := pmConst
      else if Pos('var ', LRawNode) = 1 then
        LModifier := pmVar
      else if Pos('out ', LRawNode) = 1 then
        LModifier := pmOut;

      if LParamName <> '' then
        AMethod.AddParameter(LParamName, LParamType, LModifier);
    end;
    LParamNode := LParamNode.NextBrother;
  end;
end;

procedure TIDECodeInspector.ExtractMembersFromSectionNode(ATool: TCodeTool;
  ASectionNode: TCodeTreeNode; AVisibility: TMemberVisibility;
  const AModel: IClassModel);
var
  LMemberNode: TCodeTreeNode;
  LName, LType, LFullProp: string;
  LProp: IPropertyModel;
  LMethodKind: TMethodKind;
  LBindings: TMethodBindings;
  LMethod: IMethodModel;
begin
  LMemberNode := ASectionNode.FirstChild;
  while LMemberNode <> nil do
  begin
    case LMemberNode.Desc of
      ctnVarDefinition:
        begin
          LName := Trim(ATool.ExtractDefinitionName(LMemberNode));
          LType := Trim(ATool.ExtractDefinitionNodeType(LMemberNode));
          if LName <> '' then
            AModel.AddField(LName, LType, AVisibility);
        end;

      ctnProperty:
        begin
          LName := Trim(ATool.ExtractPropName(LMemberNode, False));
          LType := Trim(ATool.ExtractPropType(LMemberNode, False, False));
          if LName <> '' then
          begin
            LProp := AModel.AddProperty(LName, LType, AVisibility, pakField, pakField);
            LFullProp := ATool.ExtractProperty(LMemberNode, []);
            ParsePropertySpecifiers(LFullProp, LProp);
          end;
        end;

      ctnProcedure:
        begin
          LName := Trim(ATool.ExtractProcName(LMemberNode, [phpWithoutClassName]));
          if ATool.NodeIsConstructor(LMemberNode) then
            LMethodKind := mkConstructor
          else if ATool.NodeIsDestructor(LMemberNode) then
            LMethodKind := mkDestructor
          else if ATool.NodeIsFunction(LMemberNode) then
            LMethodKind := mkFunction
          else
            LMethodKind := mkProcedure;

          if LMethodKind = mkFunction then
            LType := Trim(ATool.ExtractFuncResultType(LMemberNode, []))
          else
            LType := '';

          LBindings := [];
          if ATool.ProcNodeHasSpecifier(LMemberNode, psVirtual) then
            Include(LBindings, mbVirtual);
          if ATool.ProcNodeHasSpecifier(LMemberNode, psDynamic) then
            Include(LBindings, mbDynamic);
          if ATool.ProcNodeHasSpecifier(LMemberNode, psOverride) then
            Include(LBindings, mbOverride);
          if ATool.ProcNodeHasSpecifier(LMemberNode, psAbstract) then
            Include(LBindings, mbAbstract);
          if ATool.ProcNodeHasSpecifier(LMemberNode, psReintroduce) then
            Include(LBindings, mbReintroduce);
          if ATool.ProcNodeHasSpecifier(LMemberNode, psOverload) then
            Include(LBindings, mbOverload);

          if LName <> '' then
          begin
            LMethod := AModel.AddMethod(LName, LMethodKind, LType, AVisibility, LBindings);
            ExtractParametersFromProcNode(ATool, LMemberNode, LMethod);
          end;
        end;
    end;
    LMemberNode := LMemberNode.NextBrother;
  end;
end;

function TIDECodeInspector.InspectCodeBuffer(ABuffer: TCodeBuffer;
  const AUnitName: string; out AClasses: TClassModelArray;
  out AErrorMessage: string): Boolean;
var
  LTool: TCodeTool;
  LNode, LChild, LSubNode: TCodeTreeNode;
  LClassName: string;
  LModel: IClassModel;
  LCount: Integer;
begin
  Result := False;
  AClasses := nil;
  SetLength(AClasses, 0);
  AErrorMessage := '';
  LCount := 0;

  if ABuffer = nil then
  begin
    AErrorMessage := 'CodeTools buffer inválido.';
    Exit;
  end;

  if not CodeToolBoss.Explore(ABuffer, LTool, False, False) then
  begin
    AErrorMessage := Format('CodeTools falhou ao analisar a unit (%s - Linha %d, Col %d).',
      [CodeToolBoss.ErrorMessage, CodeToolBoss.ErrorLine, CodeToolBoss.ErrorColumn]);
    Exit;
  end;

  if (LTool = nil) or (LTool.Tree = nil) then
  begin
    AErrorMessage := 'Árvore sintática do CodeTools indisponível.';
    Exit;
  end;

  LNode := LTool.Tree.Root;
  while LNode <> nil do
  begin
    if LNode.Desc = ctnTypeDefinition then
    begin
      LChild := LNode.FirstChild;
      if (LChild <> nil) and (LChild.Desc in [ctnClass, ctnClassInterface]) and
         ((LChild.SubDesc and ctnsForwardDeclaration) = 0) then
      begin
        LClassName := Trim(LTool.ExtractDefinitionName(LNode));
        if LClassName <> '' then
        begin
          if LChild.Desc = ctnClassInterface then
            LModel := TClassModel.Create(LClassName, 'IInterface', cekInterface)
          else
            LModel := TClassModel.Create(LClassName, 'TObject', cekClass);

          LModel.UnitName := AUnitName;
          ExtractClassInheritanceToModel(LTool, LChild, LModel);

          LSubNode := LChild.FirstChild;
          while LSubNode <> nil do
          begin
            if LSubNode.Desc = ctnClassGUID then
              LModel.InterfaceGUID := Trim(LTool.ExtractNode(LSubNode, []))
            else if LSubNode.Desc in AllClassBaseSections then
              ExtractMembersFromSectionNode(LTool, LSubNode,
                NodeDescToVisibility(LSubNode.Desc, mvPublic), LModel);
            LSubNode := LSubNode.NextBrother;
          end;

          // If interface has direct children (ctnProcedure / ctnProperty) without visibility sections
          if LChild.Desc = ctnClassInterface then
            ExtractMembersFromSectionNode(LTool, LChild, mvPublic, LModel);

          SetLength(AClasses, LCount + 1);
          AClasses[LCount] := LModel;
          Inc(LCount);
        end;
      end;
    end;
    LNode := LNode.Next;
  end;

  Result := True;
end;

function TIDECodeInspector.InspectActiveUnitClasses(out AClasses: TClassModelArray;
  out AErrorMessage: string): Boolean;
var
  LEditor: TSourceEditorInterface;
  LBuffer: TCodeBuffer;
begin
  AClasses := nil;
  SetLength(AClasses, 0);
  AErrorMessage := '';

  if not HasActiveSourceEditor then
  begin
    AErrorMessage := 'Nenhuma unit ativa aberta no Source Editor do Lazarus.';
    Exit(False);
  end;

  LEditor := SourceEditorManagerIntf.ActiveEditor;
  if LazarusIDE <> nil then
    LazarusIDE.SaveSourceEditorChangesToCodeCache(LEditor)
  else
    LEditor.UpdateCodeBuffer;

  LBuffer := nil;
  if LEditor.CodeToolsBuffer is TCodeBuffer then
    LBuffer := TCodeBuffer(LEditor.CodeToolsBuffer);
  if (LBuffer = nil) and (LEditor.FileName <> '') then
    LBuffer := CodeToolBoss.FindFile(LEditor.FileName);

  if LBuffer <> nil then
    Result := InspectCodeBuffer(LBuffer, GetActiveUnitName, AClasses, AErrorMessage)
  else
    Result := InspectSourceClasses(LEditor.SourceText, GetActiveUnitName, AClasses, AErrorMessage);
end;

function TIDECodeInspector.InspectSourceClasses(const ASourceText, AUnitName: string;
  out AClasses: TClassModelArray; out AErrorMessage: string): Boolean;
var
  LTempBuf: TCodeBuffer;
  LTempName: string;
begin
  LTempName := Trim(AUnitName);
  if LTempName = '' then
    LTempName := 'TempInspectUnit';
  LTempBuf := CodeToolBoss.CreateTempFile(LTempName + '.pas');
  if LTempBuf = nil then
  begin
    AErrorMessage := 'Não foi possível criar buffer temporário no CodeToolBoss.';
    Exit(False);
  end;
  try
    LTempBuf.Source := ASourceText;
    Result := InspectCodeBuffer(LTempBuf, LTempName, AClasses, AErrorMessage);
  finally
    CodeToolBoss.ReleaseTempFile(LTempBuf);
  end;
end;

end.
