(******************************************************************************
  LazClassArchitect - Lazarus IDE Extension for Visual Class Design &
  Firebird 5.0 Reverse Engineering (DB-to-Class / DAO Generator)

  Unit: uLazClassArchitect.PascalGen.pas
  Layer: Generator (Clean Free Pascalmode objfpc Entity & DAO Generator)
******************************************************************************)
unit uLazClassArchitect.PascalGen;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils,
  uLazClassArchitect.Contracts,
  uLazClassArchitect.Models,
  uLazClassArchitect.TypeMapper;

type
  { TPascalCodeGenerator }
  TPascalCodeGenerator = class(TInterfacedObject, IPascalCodeGenerator)
  private
    function Indent(ALevel: Integer; const AOptions: TPascalCodeGenOptions): string;
    function ResolveEntityBaseName(const AModel: IClassModel; const AOptions: TPascalCodeGenOptions): string;
    function ResolvePrimaryKeyProperty(const AModel: IClassModel): IPropertyModel;
    function FormatPropertyLine(const AProp: IPropertyModel; AIsInterface: Boolean): string;
    function FormatPropertyORMComment(const AProp: IPropertyModel): string;
    function FormatPropertyORMAttribute(const AProp: IPropertyModel): string;
    procedure EmitSectionMembers(ALines: TStrings; const AModel: IClassModel;
      AVisibility: TMemberVisibility; const AOptions: TPascalCodeGenOptions;
      AIncludeAutoLifecycle: Boolean);
  public
    function GenerateFullUnit(const AModels: array of IClassModel;
      const ARelations: array of IFirebirdTableMetadata;
      const AOptions: TPascalCodeGenOptions): string;
    function GenerateSingleClassUnit(const AModel: IClassModel;
      const ARelation: IFirebirdTableMetadata;
      const AOptions: TPascalCodeGenOptions): string;
    function GenerateClassInterfaceDecl(const AModel: IClassModel;
      const AOptions: TPascalCodeGenOptions): string;
    function GenerateClassImplementation(const AModel: IClassModel;
      const AOptions: TPascalCodeGenOptions): string;
    function GenerateDAOInterfaceDecl(const AModel: IClassModel;
      const ARelation: IFirebirdTableMetadata;
      const AOptions: TPascalCodeGenOptions): string;
    function GenerateDAOClassDecl(const AModel: IClassModel;
      const ARelation: IFirebirdTableMetadata;
      const AOptions: TPascalCodeGenOptions): string;
    function GenerateDAOClassImplementation(const AModel: IClassModel;
      const ARelation: IFirebirdTableMetadata;
      const AOptions: TPascalCodeGenOptions): string;
  end;

implementation

{ TPascalCodeGenerator }

function TPascalCodeGenerator.Indent(ALevel: Integer;
  const AOptions: TPascalCodeGenOptions): string;
var
  LSpaces: Integer;
begin
  LSpaces := AOptions.IndentSpaces;
  if LSpaces <= 0 then
    LSpaces := 2;
  Result := StringOfChar(' ', ALevel * LSpaces);
end;

function TPascalCodeGenerator.ResolveEntityBaseName(const AModel: IClassModel;
  const AOptions: TPascalCodeGenOptions): string;
var
  LPref: string;
begin
  Result := Trim(AModel.Name);
  LPref := Trim(AOptions.ClassPrefix);
  if (LPref <> '') and (Length(Result) > Length(LPref)) and
     SameText(Copy(Result, 1, Length(LPref)), LPref) then
    Delete(Result, 1, Length(LPref));
end;

function TPascalCodeGenerator.ResolvePrimaryKeyProperty(const AModel: IClassModel): IPropertyModel;
var
  I: Integer;
  LProp: IPropertyModel;
begin
  Result := nil;
  for I := 0 to AModel.PropertyCount - 1 do
  begin
    LProp := AModel.Properties[I];
    if LProp.IsPrimaryKey then
      Exit(LProp);
  end;
  if AModel.PropertyCount > 0 then
    Result := AModel.Properties[0];
end;

function TPascalCodeGenerator.FormatPropertyLine(const AProp: IPropertyModel;
  AIsInterface: Boolean): string;
begin
  Result := 'property ' + AProp.Name + ': ' + AProp.DataType;
  if not AIsInterface then
  begin
    if (AProp.ReadKind <> pakNone) and (AProp.ReadMemberName <> '') then
      Result := Result + ' read ' + AProp.ReadMemberName;
    if (AProp.WriteKind <> pakNone) and (AProp.WriteMemberName <> '') then
      Result := Result + ' write ' + AProp.WriteMemberName;
  end
  else
  begin
    if AProp.ReadKind <> pakNone then
    begin
      if AProp.ReadMemberName <> '' then
        Result := Result + ' read ' + AProp.ReadMemberName
      else
        Result := Result + ' read Get' + AProp.Name;
    end;
    if AProp.WriteKind <> pakNone then
    begin
      if AProp.WriteMemberName <> '' then
        Result := Result + ' write ' + AProp.WriteMemberName
      else
        Result := Result + ' write Set' + AProp.Name;
    end;
  end;
  Result := Result + ';';
end;

function TPascalCodeGenerator.FormatPropertyORMComment(const AProp: IPropertyModel): string;
var
  LTags: string;
begin
  Result := '';
  if AProp.ColumnName = '' then
  begin
    if AProp.Comment <> '' then
      Result := '// ' + AProp.Comment;
    Exit;
  end;

  LTags := 'Column: ' + AProp.ColumnName;
  if AProp.IsPrimaryKey then
    LTags := LTags + ' | PK';
  if AProp.IsIdentity then
    LTags := LTags + ' | IDENTITY';
  if not AProp.IsNullable then
    LTags := LTags + ' | NOT NULL';
  if AProp.IsForeignKey and (AProp.ForeignTableName <> '') then
    LTags := LTags + Format(' | FK -> %s(%s)', [AProp.ForeignTableName, AProp.ForeignColumnName]);
  if AProp.Comment <> '' then
    LTags := LTags + ' | ' + AProp.Comment;

  Result := '{ ' + LTags + ' }';
end;

function TPascalCodeGenerator.FormatPropertyORMAttribute(const AProp: IPropertyModel): string;
var
  LFlags: string;
begin
  if AProp.ColumnName = '' then
    Exit('');
  LFlags := '';
  if AProp.IsPrimaryKey then
    LFlags := LFlags + ', [cpPrimaryKey]';
  if AProp.IsIdentity then
    LFlags := LFlags + ', [cpIdentity]';
  Result := Format('[Column(''%s''%s)]', [AProp.ColumnName, LFlags]);
end;

procedure TPascalCodeGenerator.EmitSectionMembers(ALines: TStrings;
  const AModel: IClassModel; AVisibility: TMemberVisibility;
  const AOptions: TPascalCodeGenOptions; AIncludeAutoLifecycle: Boolean);
var
  LSectionLines: TStringList;
  I: Integer;
  LFld: IFieldModel;
  LMtd: IMethodModel;
  LProp: IPropertyModel;
  LComment, LAttr: string;
  LHasCustomCreate, LHasCustomDestroy, LHasCustomClear, LHasCustomAssign: Boolean;
begin
  LSectionLines := TStringList.Create;
  try
    // 1. Fields in this visibility
    for I := 0 to AModel.FieldCount - 1 do
    begin
      LFld := AModel.Fields[I];
      if LFld.Visibility = AVisibility then
      begin
        if LFld.Comment <> '' then
          LSectionLines.Add(Indent(2, AOptions) + LFld.Name + ': ' + LFld.DataType + '; // ' + LFld.Comment)
        else
          LSectionLines.Add(Indent(2, AOptions) + LFld.Name + ': ' + LFld.DataType + ';');
      end;
    end;

    // 2. Auto lifecycle methods in Public section if requested and not already declared
    if (AVisibility = mvPublic) and AIncludeAutoLifecycle and (AModel.EntityKind = cekClass) then
    begin
      LHasCustomCreate := AModel.FindMethod('Create') <> nil;
      LHasCustomDestroy := AModel.FindMethod('Destroy') <> nil;
      LHasCustomClear := AModel.FindMethod('Clear') <> nil;
      LHasCustomAssign := AModel.FindMethod('AssignFrom') <> nil;

      if AOptions.GenerateConstructorDestructor and (not LHasCustomCreate) then
        LSectionLines.Add(Indent(2, AOptions) + 'constructor Create;');
      if AOptions.GenerateConstructorDestructor and (not LHasCustomDestroy) then
        LSectionLines.Add(Indent(2, AOptions) + 'destructor Destroy; override;');
      if AOptions.GenerateClearMethod and (not LHasCustomClear) then
        LSectionLines.Add(Indent(2, AOptions) + 'procedure Clear;');
      if AOptions.GenerateAssignMethod and (not LHasCustomAssign) then
        LSectionLines.Add(Indent(2, AOptions) + Format('procedure AssignFrom(const ASource: %s);', [AModel.Name]));
    end;

    // 3. Explicit methods in this visibility
    for I := 0 to AModel.MethodCount - 1 do
    begin
      LMtd := AModel.Methods[I];
      if LMtd.Visibility = AVisibility then
      begin
        if LMtd.Comment <> '' then
          LSectionLines.Add(Indent(2, AOptions) + '// ' + LMtd.Comment);
        LSectionLines.Add(Indent(2, AOptions) + LMtd.FormatDeclarationHeader('', True));
      end;
    end;

    // 4. Properties in this visibility
    for I := 0 to AModel.PropertyCount - 1 do
    begin
      LProp := AModel.Properties[I];
      if LProp.Visibility = AVisibility then
      begin
        if AOptions.GenerateORMComments then
        begin
          LComment := FormatPropertyORMComment(LProp);
          if LComment <> '' then
            LSectionLines.Add(Indent(2, AOptions) + LComment);
        end;
        if AOptions.GenerateORMAttributes then
        begin
          LAttr := FormatPropertyORMAttribute(LProp);
          if LAttr <> '' then
            LSectionLines.Add(Indent(2, AOptions) + LAttr);
        end;
        LSectionLines.Add(Indent(2, AOptions) + FormatPropertyLine(LProp, False));
      end;
    end;

    if LSectionLines.Count > 0 then
    begin
      ALines.Add(Indent(1, AOptions) + VisibilityToPascalKeyword(AVisibility));
      ALines.AddStrings(LSectionLines);
    end;
  finally
    LSectionLines.Free;
  end;
end;

function TPascalCodeGenerator.GenerateClassInterfaceDecl(const AModel: IClassModel;
  const AOptions: TPascalCodeGenOptions): string;
var
  LLines: TStringList;
  LHeader, LInh: string;
  I: Integer;
  LMtd: IMethodModel;
  LProp: IPropertyModel;
  LIncludeLifecycle: Boolean;
begin
  AModel.SynchronizeBackingFieldsAndAccessors(AOptions.FieldPrefix);

  LLines := TStringList.Create;
  try
    LLines.Add(Indent(1, AOptions) + '{ ' + AModel.Name + ' }');
    if AOptions.GenerateORMComments and (AModel.SourceTableName <> '') then
    begin
      if AModel.Comment <> '' then
        LLines.Add(Indent(1, AOptions) + Format('{ @Table: %s - %s }', [AModel.SourceTableName, AModel.Comment]))
      else
        LLines.Add(Indent(1, AOptions) + Format('{ @Table: %s }', [AModel.SourceTableName]));
    end
    else if AModel.Comment <> '' then
      LLines.Add(Indent(1, AOptions) + '{ ' + AModel.Comment + ' }');

    if AOptions.GenerateORMAttributes and (AModel.SourceTableName <> '') then
      LLines.Add(Indent(1, AOptions) + Format('[Table(''%s'')]', [AModel.SourceTableName]));

    if AModel.EntityKind = cekInterface then
    begin
      LInh := Trim(AModel.AncestorName);
      if (LInh <> '') and (not SameText(LInh, 'TObject')) then
        LHeader := Format('%s = interface(%s)', [AModel.Name, LInh])
      else
        LHeader := Format('%s = interface', [AModel.Name]);
      LLines.Add(Indent(1, AOptions) + LHeader);
      if Trim(AModel.InterfaceGUID) <> '' then
        LLines.Add(Indent(2, AOptions) + '[''' + Trim(AModel.InterfaceGUID) + ''']');

      for I := 0 to AModel.MethodCount - 1 do
      begin
        LMtd := AModel.Methods[I];
        LLines.Add(Indent(2, AOptions) + LMtd.FormatDeclarationHeader('', False));
      end;
      for I := 0 to AModel.PropertyCount - 1 do
      begin
        LProp := AModel.Properties[I];
        LLines.Add(Indent(2, AOptions) + FormatPropertyLine(LProp, True));
      end;
      LLines.Add(Indent(1, AOptions) + 'end;');
    end
    else
    begin
      LInh := Trim(AModel.AncestorName);
      if LInh = '' then
        LInh := 'TObject';
      for I := 0 to AModel.ImplementedInterfaces.Count - 1 do
        if Trim(AModel.ImplementedInterfaces[I]) <> '' then
          LInh := LInh + ', ' + Trim(AModel.ImplementedInterfaces[I]);

      LHeader := Format('%s = class(%s)', [AModel.Name, LInh]);
      LLines.Add(Indent(1, AOptions) + LHeader);

      LIncludeLifecycle := (AModel.SourceTableName <> '') or
        AOptions.GenerateConstructorDestructor or
        AOptions.GenerateClearMethod or
        AOptions.GenerateAssignMethod;

      EmitSectionMembers(LLines, AModel, mvPrivate, AOptions, LIncludeLifecycle);
      EmitSectionMembers(LLines, AModel, mvProtected, AOptions, LIncludeLifecycle);
      EmitSectionMembers(LLines, AModel, mvPublic, AOptions, LIncludeLifecycle);
      EmitSectionMembers(LLines, AModel, mvPublished, AOptions, LIncludeLifecycle);

      LLines.Add(Indent(1, AOptions) + 'end;');
    end;

    Result := TrimRight(LLines.Text);
  finally
    LLines.Free;
  end;
end;

function TPascalCodeGenerator.GenerateClassImplementation(const AModel: IClassModel;
  const AOptions: TPascalCodeGenOptions): string;
var
  LLines: TStringList;
  I, J: Integer;
  LMtd: IMethodModel;
  LProp: IPropertyModel;
  LFld: IFieldModel;
  LHasCustomCreate, LHasCustomDestroy, LHasCustomClear, LHasCustomAssign: Boolean;
  LIncludeLifecycle: Boolean;
begin
  if AModel.EntityKind = cekInterface then
    Exit('');

  AModel.SynchronizeBackingFieldsAndAccessors(AOptions.FieldPrefix);

  LLines := TStringList.Create;
  try
    LLines.Add('{ ' + AModel.Name + ' }');
    LLines.Add('');

    LIncludeLifecycle := (AModel.SourceTableName <> '') or
      AOptions.GenerateConstructorDestructor or
      AOptions.GenerateClearMethod or
      AOptions.GenerateAssignMethod;

    LHasCustomCreate := AModel.FindMethod('Create') <> nil;
    LHasCustomDestroy := AModel.FindMethod('Destroy') <> nil;
    LHasCustomClear := AModel.FindMethod('Clear') <> nil;
    LHasCustomAssign := AModel.FindMethod('AssignFrom') <> nil;

    if LIncludeLifecycle and AOptions.GenerateConstructorDestructor and (not LHasCustomCreate) then
    begin
      LLines.Add(Format('constructor %s.Create;', [AModel.Name]));
      LLines.Add('begin');
      LLines.Add(Indent(1, AOptions) + 'inherited Create;');
      if AOptions.GenerateClearMethod or LHasCustomClear then
        LLines.Add(Indent(1, AOptions) + 'Clear;');
      LLines.Add('end;');
      LLines.Add('');
    end;

    if LIncludeLifecycle and AOptions.GenerateConstructorDestructor and (not LHasCustomDestroy) then
    begin
      LLines.Add(Format('destructor %s.Destroy;', [AModel.Name]));
      LLines.Add('begin');
      LLines.Add(Indent(1, AOptions) + 'inherited Destroy;');
      LLines.Add('end;');
      LLines.Add('');
    end;

    if LIncludeLifecycle and AOptions.GenerateClearMethod and (not LHasCustomClear) then
    begin
      LLines.Add(Format('procedure %s.Clear;', [AModel.Name]));
      LLines.Add('begin');
      for I := 0 to AModel.FieldCount - 1 do
      begin
        LFld := AModel.Fields[I];
        LLines.Add(Indent(1, AOptions) + Format('%s := %s;',
          [LFld.Name, TFirebirdTypeMapper.DefaultZeroValueForPascalType(LFld.DataType)]));
      end;
      LLines.Add('end;');
      LLines.Add('');
    end;

    if LIncludeLifecycle and AOptions.GenerateAssignMethod and (not LHasCustomAssign) then
    begin
      LLines.Add(Format('procedure %s.AssignFrom(const ASource: %s);', [AModel.Name, AModel.Name]));
      LLines.Add('begin');
      LLines.Add(Indent(1, AOptions) + 'if ASource = nil then');
      LLines.Add(Indent(2, AOptions) + 'Exit;');
      for I := 0 to AModel.PropertyCount - 1 do
      begin
        LProp := AModel.Properties[I];
        if (LProp.WriteKind <> pakNone) and (LProp.ReadKind <> pakNone) then
          LLines.Add(Indent(1, AOptions) + Format('Self.%s := ASource.%s;', [LProp.Name, LProp.Name]));
      end;
      LLines.Add('end;');
      LLines.Add('');
    end;

    // Explicit methods
    for I := 0 to AModel.MethodCount - 1 do
    begin
      LMtd := AModel.Methods[I];
      if mbAbstract in LMtd.Bindings then
        Continue;

      LLines.Add(LMtd.FormatDeclarationHeader(AModel.Name, False));
      LLines.Add('begin');
      if LMtd.BodyLines.Count > 0 then
      begin
        for J := 0 to LMtd.BodyLines.Count - 1 do
          LLines.Add(Indent(1, AOptions) + LMtd.BodyLines[J]);
      end
      else
      begin
        if LMtd.Kind = mkConstructor then
          LLines.Add(Indent(1, AOptions) + 'inherited Create;')
        else if LMtd.Kind = mkDestructor then
          LLines.Add(Indent(1, AOptions) + 'inherited Destroy;')
        else if (LMtd.Kind = mkFunction) and (LMtd.ReturnType <> '') then
          LLines.Add(Indent(1, AOptions) + Format('Result := %s;',
            [TFirebirdTypeMapper.DefaultZeroValueForPascalType(LMtd.ReturnType)]))
        else
          LLines.Add(Indent(1, AOptions) + '// TODO: Implement ' + LMtd.Name);
      end;
      LLines.Add('end;');
      LLines.Add('');
    end;

    Result := TrimRight(LLines.Text);
  finally
    LLines.Free;
  end;
end;

function TPascalCodeGenerator.GenerateDAOInterfaceDecl(const AModel: IClassModel;
  const ARelation: IFirebirdTableMetadata;
  const AOptions: TPascalCodeGenOptions): string;
var
  LLines: TStringList;
  LBaseName, LIntfName, LPKType, LPKParamName: string;
  LPKProp: IPropertyModel;
  LGuid: TGUID;
begin
  LBaseName := ResolveEntityBaseName(AModel, AOptions);
  LIntfName := Trim(AOptions.InterfacePrefix) + LBaseName + 'DAO';
  LPKProp := ResolvePrimaryKeyProperty(AModel);
  if LPKProp <> nil then
  begin
    LPKType := LPKProp.DataType;
    LPKParamName := 'A' + LPKProp.Name;
  end
  else
  begin
    LPKType := 'Int64';
    LPKParamName := 'AId';
  end;

  LLines := TStringList.Create;
  try
    LLines.Add(Indent(1, AOptions) + '{ ' + LIntfName + ' }');
    LLines.Add(Indent(1, AOptions) + LIntfName + ' = interface');
    if CreateGUID(LGuid) = 0 then
      LLines.Add(Indent(2, AOptions) + '[''' + GUIDToString(LGuid) + ''']');
    LLines.Add(Indent(2, AOptions) + Format('function FindById(const %s: %s): %s;',
      [LPKParamName, LPKType, AModel.Name]));
    LLines.Add(Indent(2, AOptions) + Format('function ListAll: specialize TFPGObjectList<%s>;',
      [AModel.Name]));
    if (ARelation = nil) or (ARelation.RelationKind = frkTable) then
    begin
      LLines.Add(Indent(2, AOptions) + Format('procedure Insert(const AEntity: %s);', [AModel.Name]));
      LLines.Add(Indent(2, AOptions) + Format('procedure Update(const AEntity: %s);', [AModel.Name]));
      LLines.Add(Indent(2, AOptions) + Format('procedure Delete(const %s: %s);', [LPKParamName, LPKType]));
    end;
    LLines.Add(Indent(1, AOptions) + 'end;');
    Result := TrimRight(LLines.Text);
  finally
    LLines.Free;
  end;
end;

function TPascalCodeGenerator.GenerateDAOClassDecl(const AModel: IClassModel;
  const ARelation: IFirebirdTableMetadata;
  const AOptions: TPascalCodeGenOptions): string;
var
  LLines: TStringList;
  LBaseName, LIntfName, LDAOClassName, LPKType, LPKParamName, LInh: string;
  LPKProp: IPropertyModel;
begin
  LBaseName := ResolveEntityBaseName(AModel, AOptions);
  LIntfName := Trim(AOptions.InterfacePrefix) + LBaseName + 'DAO';
  LDAOClassName := Trim(AOptions.ClassPrefix) + LBaseName + 'FirebirdDAO';
  LPKProp := ResolvePrimaryKeyProperty(AModel);
  if LPKProp <> nil then
  begin
    LPKType := LPKProp.DataType;
    LPKParamName := 'A' + LPKProp.Name;
  end
  else
  begin
    LPKType := 'Int64';
    LPKParamName := 'AId';
  end;

  if AOptions.GenerateDAOInterface then
    LInh := 'TInterfacedObject, ' + LIntfName
  else
    LInh := 'TObject';

  LLines := TStringList.Create;
  try
    LLines.Add(Indent(1, AOptions) + '{ ' + LDAOClassName + ' }');
    LLines.Add(Indent(1, AOptions) + Format('%s = class(%s)', [LDAOClassName, LInh]));
    LLines.Add(Indent(1, AOptions) + 'private');
    LLines.Add(Indent(2, AOptions) + 'FConnection: TSQLConnection;');
    LLines.Add(Indent(2, AOptions) + Format('procedure HydrateEntity(AQuery: TSQLQuery; AEntity: %s);', [AModel.Name]));
    LLines.Add(Indent(1, AOptions) + 'public');
    LLines.Add(Indent(2, AOptions) + 'constructor Create(AConnection: TSQLConnection);');
    LLines.Add(Indent(2, AOptions) + Format('function FindById(const %s: %s): %s;',
      [LPKParamName, LPKType, AModel.Name]));
    LLines.Add(Indent(2, AOptions) + Format('function ListAll: specialize TFPGObjectList<%s>;',
      [AModel.Name]));
    if (ARelation = nil) or (ARelation.RelationKind = frkTable) then
    begin
      LLines.Add(Indent(2, AOptions) + Format('procedure Insert(const AEntity: %s);', [AModel.Name]));
      LLines.Add(Indent(2, AOptions) + Format('procedure Update(const AEntity: %s);', [AModel.Name]));
      LLines.Add(Indent(2, AOptions) + Format('procedure Delete(const %s: %s);', [LPKParamName, LPKType]));
    end;
    LLines.Add(Indent(1, AOptions) + 'end;');
    Result := TrimRight(LLines.Text);
  finally
    LLines.Free;
  end;
end;

function TPascalCodeGenerator.GenerateDAOClassImplementation(const AModel: IClassModel;
  const ARelation: IFirebirdTableMetadata;
  const AOptions: TPascalCodeGenOptions): string;
var
  LLines: TStringList;
  LBaseName, LDAOClassName, LTableName, LPKColName, LPKType, LPKParamName, LPKGetter: string;
  LSelectCols, LInsertCols, LInsertParams, LUpdatePairs: string;
  LPKProp, LProp: IPropertyModel;
  I: Integer;
  LColName, LGetter: string;
begin
  LBaseName := ResolveEntityBaseName(AModel, AOptions);
  LDAOClassName := Trim(AOptions.ClassPrefix) + LBaseName + 'FirebirdDAO';
  LTableName := Trim(AModel.SourceTableName);
  if (LTableName = '') and (ARelation <> nil) then
    LTableName := ARelation.RelationName;
  if LTableName = '' then
    LTableName := UpperCase(LBaseName);

  LPKProp := ResolvePrimaryKeyProperty(AModel);
  if LPKProp <> nil then
  begin
    LPKType := LPKProp.DataType;
    LPKParamName := 'A' + LPKProp.Name;
    if LPKProp.ColumnName <> '' then
      LPKColName := LPKProp.ColumnName
    else
      LPKColName := UpperCase(LPKProp.Name);
    LPKGetter := TFirebirdTypeMapper.SQLDBDatasetGetterForPascalType(LPKType);
  end
  else
  begin
    LPKType := 'Int64';
    LPKParamName := 'AId';
    LPKColName := 'ID';
    LPKGetter := 'AsLargeInt';
  end;

  LSelectCols := '';
  LInsertCols := '';
  LInsertParams := '';
  LUpdatePairs := '';

  for I := 0 to AModel.PropertyCount - 1 do
  begin
    LProp := AModel.Properties[I];
    if LProp.ColumnName <> '' then
      LColName := LProp.ColumnName
    else
      LColName := UpperCase(LProp.Name);

    if LSelectCols <> '' then
      LSelectCols := LSelectCols + ', ';
    LSelectCols := LSelectCols + LColName;

    if not LProp.IsIdentity then
    begin
      if LInsertCols <> '' then
      begin
        LInsertCols := LInsertCols + ', ';
        LInsertParams := LInsertParams + ', ';
      end;
      LInsertCols := LInsertCols + LColName;
      LInsertParams := LInsertParams + ':P_' + LProp.Name;
    end;

    if (not LProp.IsPrimaryKey) and (not LProp.IsIdentity) then
    begin
      if LUpdatePairs <> '' then
        LUpdatePairs := LUpdatePairs + ', ';
      LUpdatePairs := LUpdatePairs + LColName + ' = :P_' + LProp.Name;
    end;
  end;

  if LSelectCols = '' then
    LSelectCols := '*';

  LLines := TStringList.Create;
  try
    LLines.Add('{ ' + LDAOClassName + ' }');
    LLines.Add('');
    LLines.Add(Format('constructor %s.Create(AConnection: TSQLConnection);', [LDAOClassName]));
    LLines.Add('begin');
    LLines.Add(Indent(1, AOptions) + 'inherited Create;');
    LLines.Add(Indent(1, AOptions) + 'FConnection := AConnection;');
    LLines.Add('end;');
    LLines.Add('');

    // HydrateEntity
    LLines.Add(Format('procedure %s.HydrateEntity(AQuery: TSQLQuery; AEntity: %s);',
      [LDAOClassName, AModel.Name]));
    LLines.Add('begin');
    for I := 0 to AModel.PropertyCount - 1 do
    begin
      LProp := AModel.Properties[I];
      if LProp.ColumnName <> '' then
        LColName := LProp.ColumnName
      else
        LColName := UpperCase(LProp.Name);
      LGetter := TFirebirdTypeMapper.SQLDBDatasetGetterForPascalType(LProp.DataType);
      LLines.Add(Indent(1, AOptions) + Format('if not AQuery.FieldByName(''%s'').IsNull then', [LColName]));
      LLines.Add(Indent(2, AOptions) + Format('AEntity.%s := AQuery.FieldByName(''%s'').%s;',
        [LProp.Name, LColName, LGetter]));
    end;
    LLines.Add('end;');
    LLines.Add('');

    // FindById
    LLines.Add(Format('function %s.FindById(const %s: %s): %s;',
      [LDAOClassName, LPKParamName, LPKType, AModel.Name]));
    LLines.Add('var');
    LLines.Add(Indent(1, AOptions) + 'LQry: TSQLQuery;');
    LLines.Add('begin');
    LLines.Add(Indent(1, AOptions) + 'Result := nil;');
    LLines.Add(Indent(1, AOptions) + 'LQry := TSQLQuery.Create(nil);');
    LLines.Add(Indent(1, AOptions) + 'try');
    LLines.Add(Indent(2, AOptions) + 'LQry.DataBase := FConnection;');
    LLines.Add(Indent(2, AOptions) + Format('LQry.SQL.Text := ''SELECT %s FROM %s WHERE %s = :PK_VAL'';',
      [LSelectCols, LTableName, LPKColName]));
    LLines.Add(Indent(2, AOptions) + Format('LQry.ParamByName(''PK_VAL'').%s := %s;',
      [LPKGetter, LPKParamName]));
    LLines.Add(Indent(2, AOptions) + 'LQry.Open;');
    LLines.Add(Indent(2, AOptions) + 'if not LQry.EOF then');
    LLines.Add(Indent(2, AOptions) + 'begin');
    LLines.Add(Indent(3, AOptions) + Format('Result := %s.Create;', [AModel.Name]));
    LLines.Add(Indent(3, AOptions) + 'HydrateEntity(LQry, Result);');
    LLines.Add(Indent(2, AOptions) + 'end;');
    LLines.Add(Indent(1, AOptions) + 'finally');
    LLines.Add(Indent(2, AOptions) + 'LQry.Free;');
    LLines.Add(Indent(1, AOptions) + 'end;');
    LLines.Add('end;');
    LLines.Add('');

    // ListAll
    LLines.Add(Format('function %s.ListAll: specialize TFPGObjectList<%s>;',
      [LDAOClassName, AModel.Name]));
    LLines.Add('var');
    LLines.Add(Indent(1, AOptions) + 'LQry: TSQLQuery;');
    LLines.Add(Indent(1, AOptions) + Format('LItem: %s;', [AModel.Name]));
    LLines.Add('begin');
    LLines.Add(Indent(1, AOptions) + Format('Result := specialize TFPGObjectList<%s>.Create(True);',
      [AModel.Name]));
    LLines.Add(Indent(1, AOptions) + 'LQry := TSQLQuery.Create(nil);');
    LLines.Add(Indent(1, AOptions) + 'try');
    LLines.Add(Indent(2, AOptions) + 'LQry.DataBase := FConnection;');
    LLines.Add(Indent(2, AOptions) + Format('LQry.SQL.Text := ''SELECT %s FROM %s'';',
      [LSelectCols, LTableName]));
    LLines.Add(Indent(2, AOptions) + 'LQry.Open;');
    LLines.Add(Indent(2, AOptions) + 'while not LQry.EOF do');
    LLines.Add(Indent(2, AOptions) + 'begin');
    LLines.Add(Indent(3, AOptions) + Format('LItem := %s.Create;', [AModel.Name]));
    LLines.Add(Indent(3, AOptions) + 'HydrateEntity(LQry, LItem);');
    LLines.Add(Indent(3, AOptions) + 'Result.Add(LItem);');
    LLines.Add(Indent(3, AOptions) + 'LQry.Next;');
    LLines.Add(Indent(2, AOptions) + 'end;');
    LLines.Add(Indent(1, AOptions) + 'finally');
    LLines.Add(Indent(2, AOptions) + 'LQry.Free;');
    LLines.Add(Indent(1, AOptions) + 'end;');
    LLines.Add('end;');

    if (ARelation = nil) or (ARelation.RelationKind = frkTable) then
    begin
      LLines.Add('');
      // Insert
      LLines.Add(Format('procedure %s.Insert(const AEntity: %s);', [LDAOClassName, AModel.Name]));
      LLines.Add('var');
      LLines.Add(Indent(1, AOptions) + 'LQry: TSQLQuery;');
      LLines.Add('begin');
      LLines.Add(Indent(1, AOptions) + 'LQry := TSQLQuery.Create(nil);');
      LLines.Add(Indent(1, AOptions) + 'try');
      LLines.Add(Indent(2, AOptions) + 'LQry.DataBase := FConnection;');
      if (LPKProp <> nil) and LPKProp.IsIdentity then
        LLines.Add(Indent(2, AOptions) + Format(
          'LQry.SQL.Text := ''INSERT INTO %s (%s) VALUES (%s) RETURNING %s'';',
          [LTableName, LInsertCols, LInsertParams, LPKColName]))
      else
        LLines.Add(Indent(2, AOptions) + Format(
          'LQry.SQL.Text := ''INSERT INTO %s (%s) VALUES (%s)'';',
          [LTableName, LInsertCols, LInsertParams]));

      for I := 0 to AModel.PropertyCount - 1 do
      begin
        LProp := AModel.Properties[I];
        if not LProp.IsIdentity then
        begin
          LGetter := TFirebirdTypeMapper.SQLDBDatasetGetterForPascalType(LProp.DataType);
          LLines.Add(Indent(2, AOptions) + Format('LQry.ParamByName(''P_%s'').%s := AEntity.%s;',
            [LProp.Name, LGetter, LProp.Name]));
        end;
      end;

      if (LPKProp <> nil) and LPKProp.IsIdentity then
      begin
        LLines.Add(Indent(2, AOptions) + 'LQry.Open;');
        LLines.Add(Indent(2, AOptions) + 'if not LQry.EOF then');
        LLines.Add(Indent(3, AOptions) + Format('AEntity.%s := LQry.FieldByName(''%s'').%s;',
          [LPKProp.Name, LPKColName, LPKGetter]));
      end
      else
        LLines.Add(Indent(2, AOptions) + 'LQry.ExecSQL;');

      LLines.Add(Indent(1, AOptions) + 'finally');
      LLines.Add(Indent(2, AOptions) + 'LQry.Free;');
      LLines.Add(Indent(1, AOptions) + 'end;');
      LLines.Add('end;');
      LLines.Add('');

      // Update
      LLines.Add(Format('procedure %s.Update(const AEntity: %s);', [LDAOClassName, AModel.Name]));
      LLines.Add('var');
      LLines.Add(Indent(1, AOptions) + 'LQry: TSQLQuery;');
      LLines.Add('begin');
      LLines.Add(Indent(1, AOptions) + 'LQry := TSQLQuery.Create(nil);');
      LLines.Add(Indent(1, AOptions) + 'try');
      LLines.Add(Indent(2, AOptions) + 'LQry.DataBase := FConnection;');
      LLines.Add(Indent(2, AOptions) + Format(
        'LQry.SQL.Text := ''UPDATE %s SET %s WHERE %s = :PK_VAL'';',
        [LTableName, LUpdatePairs, LPKColName]));

      for I := 0 to AModel.PropertyCount - 1 do
      begin
        LProp := AModel.Properties[I];
        if (not LProp.IsPrimaryKey) and (not LProp.IsIdentity) then
        begin
          LGetter := TFirebirdTypeMapper.SQLDBDatasetGetterForPascalType(LProp.DataType);
          LLines.Add(Indent(2, AOptions) + Format('LQry.ParamByName(''P_%s'').%s := AEntity.%s;',
            [LProp.Name, LGetter, LProp.Name]));
        end;
      end;
      if LPKProp <> nil then
        LLines.Add(Indent(2, AOptions) + Format('LQry.ParamByName(''PK_VAL'').%s := AEntity.%s;',
          [LPKGetter, LPKProp.Name]));
      LLines.Add(Indent(2, AOptions) + 'LQry.ExecSQL;');
      LLines.Add(Indent(1, AOptions) + 'finally');
      LLines.Add(Indent(2, AOptions) + 'LQry.Free;');
      LLines.Add(Indent(1, AOptions) + 'end;');
      LLines.Add('end;');
      LLines.Add('');

      // Delete
      LLines.Add(Format('procedure %s.Delete(const %s: %s);',
        [LDAOClassName, LPKParamName, LPKType]));
      LLines.Add('var');
      LLines.Add(Indent(1, AOptions) + 'LQry: TSQLQuery;');
      LLines.Add('begin');
      LLines.Add(Indent(1, AOptions) + 'LQry := TSQLQuery.Create(nil);');
      LLines.Add(Indent(1, AOptions) + 'try');
      LLines.Add(Indent(2, AOptions) + 'LQry.DataBase := FConnection;');
      LLines.Add(Indent(2, AOptions) + Format(
        'LQry.SQL.Text := ''DELETE FROM %s WHERE %s = :PK_VAL'';',
        [LTableName, LPKColName]));
      LLines.Add(Indent(2, AOptions) + Format('LQry.ParamByName(''PK_VAL'').%s := %s;',
        [LPKGetter, LPKParamName]));
      LLines.Add(Indent(2, AOptions) + 'LQry.ExecSQL;');
      LLines.Add(Indent(1, AOptions) + 'finally');
      LLines.Add(Indent(2, AOptions) + 'LQry.Free;');
      LLines.Add(Indent(1, AOptions) + 'end;');
      LLines.Add('end;');
    end;

    Result := TrimRight(LLines.Text);
  finally
    LLines.Free;
  end;
end;

function TPascalCodeGenerator.GenerateFullUnit(const AModels: array of IClassModel;
  const ARelations: array of IFirebirdTableMetadata;
  const AOptions: TPascalCodeGenOptions): string;
var
  LLines: TStringList;
  LUnitName, LUsesLine, LBlock: string;
  I: Integer;
  LRel: IFirebirdTableMetadata;
  LNeedsDB: Boolean;
begin
  LUnitName := Trim(AOptions.TargetUnitName);
  if LUnitName = '' then
  begin
    if (Length(AModels) > 0) and (Trim(AModels[0].UnitName) <> '') then
      LUnitName := Trim(AModels[0].UnitName)
    else
      LUnitName := 'uGeneratedEntities';
  end;

  LNeedsDB := AOptions.GenerateDAOInterface or AOptions.GenerateDAOClass;

  LLines := TStringList.Create;
  try
    LLines.Add('{******************************************************************************');
    LLines.Add('  Generated by LazClassArchitect (Lazarus IDE Extension)');
    LLines.Add('  Target Unit: ' + LUnitName);
    LLines.Add('******************************************************************************}');
    LLines.Add('unit ' + LUnitName + ';');
    LLines.Add('');
    LLines.Add('{$mode objfpc}{$H+}');
    LLines.Add('');
    LLines.Add('interface');
    LLines.Add('');
    if LNeedsDB then
      LUsesLine := '  Classes, SysUtils, fgl, DB, SQLDB;'
    else
      LUsesLine := '  Classes, SysUtils;';
    LLines.Add('uses');
    LLines.Add(LUsesLine);
    LLines.Add('');
    LLines.Add('type');

    // Forward declarations if multiple classes
    if Length(AModels) > 1 then
    begin
      for I := 0 to High(AModels) do
        if AModels[I].EntityKind = cekClass then
          LLines.Add(Indent(1, AOptions) + AModels[I].Name + ' = class;');
      LLines.Add('');
    end;

    for I := 0 to High(AModels) do
    begin
      if I <= High(ARelations) then
        LRel := ARelations[I]
      else
        LRel := nil;

      if AOptions.GenerateEntityClass or (AModels[I].SourceTableName = '') then
      begin
        LLines.Add(GenerateClassInterfaceDecl(AModels[I], AOptions));
        LLines.Add('');
      end;

      if AOptions.GenerateDAOInterface and (AModels[I].EntityKind = cekClass) and
         ((AModels[I].SourceTableName <> '') or (LRel <> nil)) then
      begin
        LLines.Add(GenerateDAOInterfaceDecl(AModels[I], LRel, AOptions));
        LLines.Add('');
      end;

      if AOptions.GenerateDAOClass and (AModels[I].EntityKind = cekClass) and
         ((AModels[I].SourceTableName <> '') or (LRel <> nil)) then
      begin
        LLines.Add(GenerateDAOClassDecl(AModels[I], LRel, AOptions));
        LLines.Add('');
      end;
    end;

    LLines.Add('implementation');
    LLines.Add('');

    for I := 0 to High(AModels) do
    begin
      if I <= High(ARelations) then
        LRel := ARelations[I]
      else
        LRel := nil;

      if (AOptions.GenerateEntityClass or (AModels[I].SourceTableName = '')) and
         (AModels[I].EntityKind = cekClass) then
      begin
        LBlock := GenerateClassImplementation(AModels[I], AOptions);
        if LBlock <> '' then
        begin
          LLines.Add(LBlock);
          LLines.Add('');
        end;
      end;

      if AOptions.GenerateDAOClass and (AModels[I].EntityKind = cekClass) and
         ((AModels[I].SourceTableName <> '') or (LRel <> nil)) then
      begin
        LBlock := GenerateDAOClassImplementation(AModels[I], LRel, AOptions);
        if LBlock <> '' then
        begin
          LLines.Add(LBlock);
          LLines.Add('');
        end;
      end;
    end;

    LLines.Add('end.');
    Result := LLines.Text;
  finally
    LLines.Free;
  end;
end;

function TPascalCodeGenerator.GenerateSingleClassUnit(const AModel: IClassModel;
  const ARelation: IFirebirdTableMetadata;
  const AOptions: TPascalCodeGenOptions): string;
begin
  if ARelation <> nil then
    Result := GenerateFullUnit([AModel], [ARelation], AOptions)
  else
    Result := GenerateFullUnit([AModel], [], AOptions);
end;

end.
