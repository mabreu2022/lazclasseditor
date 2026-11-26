{******************************************************************************
  LazClassArchitect - Lazarus IDE Extension for Visual Class Design &
  Firebird 5.0 Reverse Engineering (DB-to-Class / DAO Generator)

  Unit: uLazClassArchitect.FirebirdReader.pas
  Layer: Metadata.Firebird (Introspection of Firebird 5.0 RDB$ system tables)
******************************************************************************}
unit uLazClassArchitect.FirebirdReader;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, DB, SQLDB, IBConnection, ibase60dyn,
  uLazClassArchitect.Contracts,
  uLazClassArchitect.Models,
  uLazClassArchitect.TypeMapper;

type
  { TFirebirdMetadataReader }
  TFirebirdMetadataReader = class(TInterfacedObject, IFirebirdMetadataReader)
  private
    FParams: TFirebirdConnectionParams;
    procedure EnsureClientLibraryPinned;
    function CreateConnection(out ATransaction: TSQLTransaction): TIBConnection;
    procedure PopulatePrimaryKeys(AConn: TIBConnection; ATrans: TSQLTransaction;
      const ARelationName: string; const ATableMeta: IFirebirdTableMetadata);
    procedure PopulateForeignKeys(AConn: TIBConnection; ATrans: TSQLTransaction;
      const ARelationName: string; const ATableMeta: IFirebirdTableMetadata);
  public
    constructor Create;
    destructor Destroy; override;

    procedure Configure(const AParams: TFirebirdConnectionParams);
    function GetConnectionParams: TFirebirdConnectionParams;
    function TestConnection(out AServerVersion, AErrorMessage: string): Boolean;
    function ListRelations(AIncludeViews: Boolean = True): TFirebirdTableMetadataArray;
    function LoadRelationMetadata(const ARelationName: string): IFirebirdTableMetadata;
    function BuildClassModelFromRelation(const ARelation: IFirebirdTableMetadata;
      const AOptions: TPascalCodeGenOptions): IClassModel;
  end;

implementation

var
  GFirebirdClientPinned: Boolean = False;

{ TFirebirdMetadataReader }

constructor TFirebirdMetadataReader.Create;
begin
  inherited Create;
  FParams := TFirebirdConnectionParams.Default;
end;

destructor TFirebirdMetadataReader.Destroy;
begin
  inherited Destroy;
end;

procedure TFirebirdMetadataReader.Configure(const AParams: TFirebirdConnectionParams);
begin
  FParams := AParams;
  if Trim(FParams.CharSet) = '' then
    FParams.CharSet := 'UTF8';
  if FParams.Port <= 0 then
    FParams.Port := 3050;
  if FParams.Dialect <= 0 then
    FParams.Dialect := 3;
end;

function TFirebirdMetadataReader.GetConnectionParams: TFirebirdConnectionParams;
begin
  Result := FParams;
end;

procedure TFirebirdMetadataReader.EnsureClientLibraryPinned;
var
  LLibPath: string;
begin
  LLibPath := Trim(FParams.ClientLibraryPath);

  { FPC 3.2.2 ibase60dyn bug workaround for Firebird 3.0 / 4.0 / 5.0:
    When TIBConnection disconnects and ibase60dyn's RefCount drops to 0,
    ReleaseIBase60 calls fb_shutdown(300, 1). In Firebird 4.0/5.0, fb_shutdown
    permanently shuts down the yvalve/dispatcher inside the host process
    (lazarus.exe), causing all subsequent connections to fail with:
      "TIBConnection : DoInternalConnect : -connection shutdown".
    By keeping one permanent reference in ibase60dyn (RefCount >= 1) and
    clearing the fb_shutdown pointer, subsequent connections work reliably
    throughout the entire Lazarus IDE session. }
  if not GFirebirdClientPinned then
  begin
    if LLibPath <> '' then
      InitialiseIBase60(LLibPath)
    else
      InitialiseIBase60;
    GFirebirdClientPinned := True;
  end
  else if (LLibPath <> '') and (IBaseLoadedLibrary <> '') and
          (not SameFileName(LLibPath, IBaseLoadedLibrary)) then
  begin
    // Already initialized in IDE process; keep active client library
  end;

  // Prevent ibase60dyn.ReleaseIBase60 from ever shutting down Firebird 5.0 yvalve in IDE
  Pointer(ibase60dyn.fb_shutdown) := nil;
end;

function TFirebirdMetadataReader.CreateConnection(out ATransaction: TSQLTransaction): TIBConnection;
var
  LHost: string;
begin
  EnsureClientLibraryPinned;

  Result := TIBConnection.Create(nil);
  ATransaction := TSQLTransaction.Create(Result);
  try
    LHost := Trim(FParams.Host);
    Result.HostName := LHost;
    if (LHost <> '') and (FParams.Port > 0) and (Pos('/', LHost) = 0) then
      Result.Port := FParams.Port;

    Result.DatabaseName := Trim(FParams.DatabasePath);
    Result.UserName := Trim(FParams.UserName);
    Result.Password := FParams.Password;
    Result.CharSet := Trim(FParams.CharSet);
    Result.Role := Trim(FParams.RoleName);
    Result.Dialect := FParams.Dialect;
    Result.LoginPrompt := False;
    Result.UseConnectionCharSetIfNone := True;

    ATransaction.Database := Result;
    ATransaction.Params.Add('isc_tpb_read');
    ATransaction.Params.Add('isc_tpb_read_committed');
    ATransaction.Params.Add('isc_tpb_rec_version');
    ATransaction.Params.Add('isc_tpb_nowait');
    Result.Transaction := ATransaction;
  except
    Result.Free;
    raise;
  end;
end;

function TFirebirdMetadataReader.TestConnection(out AServerVersion, AErrorMessage: string): Boolean;
var
  LConn: TIBConnection;
  LTrans: TSQLTransaction;
  LQry: TSQLQuery;
begin
  Result := False;
  AServerVersion := '';
  AErrorMessage := '';

  if Trim(FParams.DatabasePath) = '' then
  begin
    AErrorMessage := 'O caminho ou alias do banco de dados Firebird não foi informado.';
    Exit;
  end;

  try
    LConn := CreateConnection(LTrans);
    try
      LConn.Open;
      LQry := TSQLQuery.Create(LConn);
      try
        LQry.Database := LConn;
        LQry.Transaction := LTrans;
        LQry.SQL.Text :=
          'SELECT CAST(TRIM(rdb$get_context(''SYSTEM'', ''ENGINE_VERSION'')) AS VARCHAR(64)) AS ENGINE_VER ' +
          'FROM RDB$DATABASE';
        LQry.Open;
        if not LQry.EOF then
          AServerVersion := 'Firebird ' + Trim(LQry.FieldByName('ENGINE_VER').AsString)
        else
          AServerVersion := 'Firebird Connected';
      finally
        LQry.Free;
      end;
      Result := True;
    finally
      LConn.Free;
    end;
  except
    on E: Exception do
      AErrorMessage := E.Message;
  end;
end;

function TFirebirdMetadataReader.ListRelations(AIncludeViews: Boolean): TFirebirdTableMetadataArray;
var
  LConn: TIBConnection;
  LTrans: TSQLTransaction;
  LQry: TSQLQuery;
  LItem: IFirebirdTableMetadata;
  LRelName, LDesc: string;
  LIsView: Boolean;
  LCount: Integer;
begin
  Result := nil;
  SetLength(Result, 0);
  LCount := 0;

  LConn := CreateConnection(LTrans);
  try
    LConn.Open;
    LQry := TSQLQuery.Create(LConn);
    try
      LQry.Database := LConn;
      LQry.Transaction := LTrans;
      LQry.SQL.Text :=
        'SELECT ' +
        '  CAST(TRIM(R.RDB$RELATION_NAME) AS VARCHAR(128)) AS REL_NAME, ' +
        '  CASE WHEN R.RDB$VIEW_BLR IS NULL THEN 0 ELSE 1 END AS IS_VIEW, ' +
        '  CAST(LEFT(R.RDB$DESCRIPTION, 500) AS VARCHAR(500)) AS REL_DESC ' +
        'FROM RDB$RELATIONS R ' +
        'WHERE COALESCE(R.RDB$SYSTEM_FLAG, 0) = 0 ' +
        '  AND COALESCE(R.RDB$RELATION_TYPE, 0) IN (0, 1, 2, 4) ' +
        'ORDER BY IS_VIEW, TRIM(R.RDB$RELATION_NAME)';
      LQry.Open;
      while not LQry.EOF do
      begin
        LRelName := Trim(LQry.FieldByName('REL_NAME').AsString);
        LIsView := LQry.FieldByName('IS_VIEW').AsInteger = 1;
        if LIsView and (not AIncludeViews) then
        begin
          LQry.Next;
          Continue;
        end;
        if not LQry.FieldByName('REL_DESC').IsNull then
          LDesc := Trim(LQry.FieldByName('REL_DESC').AsString)
        else
          LDesc := '';

        if LIsView then
          LItem := TFirebirdTableMetadata.Create(LRelName, frkView)
        else
          LItem := TFirebirdTableMetadata.Create(LRelName, frkTable);
        LItem.Description := LDesc;

        SetLength(Result, LCount + 1);
        Result[LCount] := LItem;
        Inc(LCount);

        LQry.Next;
      end;
    finally
      LQry.Free;
    end;
  finally
    LConn.Free;
  end;
end;

procedure TFirebirdMetadataReader.PopulatePrimaryKeys(AConn: TIBConnection;
  ATrans: TSQLTransaction; const ARelationName: string;
  const ATableMeta: IFirebirdTableMetadata);
var
  LQry: TSQLQuery;
  LColName, LConstName: string;
  LCol: IFirebirdColumnMetadata;
begin
  LQry := TSQLQuery.Create(AConn);
  try
    LQry.Database := AConn;
    LQry.Transaction := ATrans;
    LQry.SQL.Text :=
      'SELECT ' +
      '  CAST(TRIM(RC.RDB$CONSTRAINT_NAME) AS VARCHAR(128)) AS CONST_NAME, ' +
      '  CAST(TRIM(ISG.RDB$FIELD_NAME) AS VARCHAR(128)) AS FIELD_NAME ' +
      'FROM RDB$RELATION_CONSTRAINTS RC ' +
      'JOIN RDB$INDEX_SEGMENTS ISG ON ISG.RDB$INDEX_NAME = RC.RDB$INDEX_NAME ' +
      'WHERE RC.RDB$RELATION_NAME = :REL_NAME ' +
      '  AND RC.RDB$CONSTRAINT_TYPE = ''PRIMARY KEY'' ' +
      'ORDER BY ISG.RDB$FIELD_POSITION';
    LQry.ParamByName('REL_NAME').AsString := Trim(ARelationName);
    LQry.Open;
    while not LQry.EOF do
    begin
      LConstName := Trim(LQry.FieldByName('CONST_NAME').AsString);
      LColName := Trim(LQry.FieldByName('FIELD_NAME').AsString);
      if ATableMeta.PrimaryKeyConstraintName = '' then
        ATableMeta.PrimaryKeyConstraintName := LConstName;

      LCol := ATableMeta.FindColumn(LColName);
      if LCol <> nil then
        LCol.IsPrimaryKey := True;
      LQry.Next;
    end;
  finally
    LQry.Free;
  end;
end;

procedure TFirebirdMetadataReader.PopulateForeignKeys(AConn: TIBConnection;
  ATrans: TSQLTransaction; const ARelationName: string;
  const ATableMeta: IFirebirdTableMetadata);
var
  LQry: TSQLQuery;
  LLocalField, LRefTable, LRefField: string;
  LCol: IFirebirdColumnMetadata;
begin
  LQry := TSQLQuery.Create(AConn);
  try
    LQry.Database := AConn;
    LQry.Transaction := ATrans;
    LQry.SQL.Text :=
      'SELECT ' +
      '  CAST(TRIM(ISP.RDB$FIELD_NAME) AS VARCHAR(128)) AS LOCAL_FIELD, ' +
      '  CAST(TRIM(RCT.RDB$RELATION_NAME) AS VARCHAR(128)) AS REF_TABLE, ' +
      '  CAST(TRIM(IST.RDB$FIELD_NAME) AS VARCHAR(128)) AS REF_FIELD ' +
      'FROM RDB$RELATION_CONSTRAINTS RC ' +
      'JOIN RDB$INDEX_SEGMENTS ISP ON ISP.RDB$INDEX_NAME = RC.RDB$INDEX_NAME ' +
      'JOIN RDB$REF_CONSTRAINTS REFC ON REFC.RDB$CONSTRAINT_NAME = RC.RDB$CONSTRAINT_NAME ' +
      'JOIN RDB$RELATION_CONSTRAINTS RCT ON RCT.RDB$CONSTRAINT_NAME = REFC.RDB$CONST_NAME_UQ ' +
      'JOIN RDB$INDEX_SEGMENTS IST ON IST.RDB$INDEX_NAME = RCT.RDB$INDEX_NAME ' +
      '  AND IST.RDB$FIELD_POSITION = ISP.RDB$FIELD_POSITION ' +
      'WHERE RC.RDB$RELATION_NAME = :REL_NAME ' +
      '  AND RC.RDB$CONSTRAINT_TYPE = ''FOREIGN KEY'' ' +
      'ORDER BY ISP.RDB$FIELD_POSITION';
    LQry.ParamByName('REL_NAME').AsString := Trim(ARelationName);
    LQry.Open;
    while not LQry.EOF do
    begin
      LLocalField := Trim(LQry.FieldByName('LOCAL_FIELD').AsString);
      LRefTable := Trim(LQry.FieldByName('REF_TABLE').AsString);
      LRefField := Trim(LQry.FieldByName('REF_FIELD').AsString);
      LCol := ATableMeta.FindColumn(LLocalField);
      if LCol <> nil then
      begin
        LCol.IsForeignKey := True;
        LCol.ForeignTableName := LRefTable;
        LCol.ForeignColumnName := LRefField;
      end;
      LQry.Next;
    end;
  finally
    LQry.Free;
  end;
end;

function TFirebirdMetadataReader.LoadRelationMetadata(const ARelationName: string): IFirebirdTableMetadata;
var
  LConn: TIBConnection;
  LTrans: TSQLTransaction;
  LQry: TSQLQuery;
  LCol: IFirebirdColumnMetadata;
  LNullFlag: Integer;
begin
  Result := TFirebirdTableMetadata.Create(Trim(ARelationName), frkTable);

  LConn := CreateConnection(LTrans);
  try
    LConn.Open;
    LQry := TSQLQuery.Create(LConn);
    try
      LQry.Database := LConn;
      LQry.Transaction := LTrans;

      // 1. Relation header info
      LQry.SQL.Text :=
        'SELECT ' +
        '  CASE WHEN R.RDB$VIEW_BLR IS NULL THEN 0 ELSE 1 END AS IS_VIEW, ' +
        '  CAST(LEFT(R.RDB$DESCRIPTION, 500) AS VARCHAR(500)) AS REL_DESC ' +
        'FROM RDB$RELATIONS R ' +
        'WHERE R.RDB$RELATION_NAME = :REL_NAME';
      LQry.ParamByName('REL_NAME').AsString := Trim(ARelationName);
      LQry.Open;
      if not LQry.EOF then
      begin
        if LQry.FieldByName('IS_VIEW').AsInteger = 1 then
          Result.RelationKind := frkView
        else
          Result.RelationKind := frkTable;
        if not LQry.FieldByName('REL_DESC').IsNull then
          Result.Description := Trim(LQry.FieldByName('REL_DESC').AsString);
      end;
      LQry.Close;

      // 2. Columns, domains, types, precision, scale, charset, identity (Firebird 3.0 - 5.0)
      LQry.SQL.Text :=
        'SELECT ' +
        '  CAST(TRIM(RF.RDB$FIELD_NAME) AS VARCHAR(128)) AS COL_NAME, ' +
        '  CAST(TRIM(RF.RDB$FIELD_SOURCE) AS VARCHAR(128)) AS DOMAIN_NAME, ' +
        '  COALESCE(RF.RDB$FIELD_POSITION, 0) AS FIELD_POS, ' +
        '  F.RDB$FIELD_TYPE AS FIELD_TYPE, ' +
        '  COALESCE(F.RDB$FIELD_SUB_TYPE, 0) AS FIELD_SUB_TYPE, ' +
        '  COALESCE(F.RDB$FIELD_LENGTH, 0) AS FIELD_LEN, ' +
        '  COALESCE(F.RDB$CHARACTER_LENGTH, F.RDB$FIELD_LENGTH, 0) AS CHAR_LEN, ' +
        '  COALESCE(F.RDB$FIELD_PRECISION, 0) AS FIELD_PREC, ' +
        '  COALESCE(F.RDB$FIELD_SCALE, 0) AS FIELD_SCALE, ' +
        '  CAST(TRIM(COALESCE(CS.RDB$CHARACTER_SET_NAME, '''')) AS VARCHAR(64)) AS CHARSET_NAME, ' +
        '  COALESCE(RF.RDB$NULL_FLAG, F.RDB$NULL_FLAG, 0) AS NULL_FLAG, ' +
        '  RF.RDB$IDENTITY_TYPE AS IDENTITY_TYPE, ' +
        '  CASE WHEN F.RDB$COMPUTED_BLR IS NULL THEN 0 ELSE 1 END AS IS_COMPUTED, ' +
        '  CAST(LEFT(COALESCE(RF.RDB$DEFAULT_SOURCE, F.RDB$DEFAULT_SOURCE), 250) AS VARCHAR(250)) AS DEFAULT_SRC, ' +
        '  CAST(LEFT(COALESCE(RF.RDB$DESCRIPTION, F.RDB$DESCRIPTION), 500) AS VARCHAR(500)) AS COL_DESC ' +
        'FROM RDB$RELATION_FIELDS RF ' +
        'JOIN RDB$FIELDS F ON F.RDB$FIELD_NAME = RF.RDB$FIELD_SOURCE ' +
        'LEFT JOIN RDB$CHARACTER_SETS CS ON CS.RDB$CHARACTER_SET_ID = F.RDB$CHARACTER_SET_ID ' +
        'WHERE RF.RDB$RELATION_NAME = :REL_NAME ' +
        'ORDER BY RF.RDB$FIELD_POSITION, RF.RDB$FIELD_NAME';
      LQry.ParamByName('REL_NAME').AsString := Trim(ARelationName);
      LQry.Open;

      while not LQry.EOF do
      begin
        LCol := Result.AddColumn;
        LCol.ColumnName := Trim(LQry.FieldByName('COL_NAME').AsString);
        LCol.DomainName := Trim(LQry.FieldByName('DOMAIN_NAME').AsString);
        LCol.FieldPosition := LQry.FieldByName('FIELD_POS').AsInteger;
        LCol.FieldType := LQry.FieldByName('FIELD_TYPE').AsInteger;
        LCol.FieldSubType := LQry.FieldByName('FIELD_SUB_TYPE').AsInteger;
        LCol.FieldLength := LQry.FieldByName('FIELD_LEN').AsInteger;
        LCol.CharacterLength := LQry.FieldByName('CHAR_LEN').AsInteger;
        LCol.FieldPrecision := LQry.FieldByName('FIELD_PREC').AsInteger;
        LCol.FieldScale := LQry.FieldByName('FIELD_SCALE').AsInteger;
        LCol.CharacterSetName := Trim(LQry.FieldByName('CHARSET_NAME').AsString);

        LNullFlag := LQry.FieldByName('NULL_FLAG').AsInteger;
        LCol.IsNullable := (LNullFlag = 0);
        LCol.IsComputed := (LQry.FieldByName('IS_COMPUTED').AsInteger = 1);

        if LQry.FieldByName('IDENTITY_TYPE').IsNull then
          LCol.IdentityKind := fikNone
        else if LQry.FieldByName('IDENTITY_TYPE').AsInteger = 0 then
          LCol.IdentityKind := fikAlways
        else
          LCol.IdentityKind := fikByDefault;

        if not LQry.FieldByName('DEFAULT_SRC').IsNull then
          LCol.DefaultSource := Trim(LQry.FieldByName('DEFAULT_SRC').AsString);

        if not LQry.FieldByName('COL_DESC').IsNull then
          LCol.Description := Trim(LQry.FieldByName('COL_DESC').AsString);

        LCol.FirebirdSQLTypeDesc := TFirebirdTypeMapper.DescribeFirebirdSQLType(
          LCol.FieldType, LCol.FieldSubType, LCol.FieldScale, LCol.FieldPrecision,
          LCol.CharacterLength, LCol.FieldLength, LCol.CharacterSetName);

        LCol.PascalType := TFirebirdTypeMapper.MapToPascalType(
          LCol.FieldType, LCol.FieldSubType, LCol.FieldScale, LCol.FieldPrecision,
          LCol.CharacterLength, LCol.CharacterSetName, LCol.DomainName);

        LQry.Next;
      end;
      LQry.Close;
    finally
      LQry.Free;
    end;

    // 3. Populate PK and FK metadata
    PopulatePrimaryKeys(LConn, LTrans, ARelationName, Result);
    PopulateForeignKeys(LConn, LTrans, ARelationName, Result);
  finally
    LConn.Free;
  end;
end;

function TFirebirdMetadataReader.BuildClassModelFromRelation(
  const ARelation: IFirebirdTableMetadata;
  const AOptions: TPascalCodeGenOptions): IClassModel;
var
  LBaseEntityName, LClassName, LPropName, LBaseClass: string;
  I: Integer;
  LCol: IFirebirdColumnMetadata;
  LProp: IPropertyModel;
  LVis: TMemberVisibility;
begin
  if AOptions.UsePascalCase then
    LBaseEntityName := ToPascalCaseIdentifier(ARelation.RelationName, True)
  else
    LBaseEntityName := SanitizePascalIdentifier(ARelation.RelationName);

  if AOptions.SingularizeTableNames then
    LBaseEntityName := SingularizeIdentifier(LBaseEntityName);

  LClassName := Trim(AOptions.ClassPrefix) + LBaseEntityName;
  LBaseClass := Trim(AOptions.BaseClassName);
  if LBaseClass = '' then
    LBaseClass := 'TObject';

  Result := TClassModel.Create(LClassName, LBaseClass, cekClass);
  Result.UnitName := Trim(AOptions.TargetUnitName);
  Result.SourceTableName := ARelation.RelationName;
  Result.Comment := ARelation.Description;

  if AOptions.UsePublishedProperties then
    LVis := mvPublished
  else
    LVis := mvPublic;

  for I := 0 to ARelation.ColumnCount - 1 do
  begin
    LCol := ARelation.Columns[I];
    if AOptions.UsePascalCase then
      LPropName := ToPascalCaseIdentifier(LCol.ColumnName, False)
    else
      LPropName := SanitizePascalIdentifier(LCol.ColumnName);

    if SameText(LPropName, LClassName) then
      LPropName := LPropName + 'Value';

    LProp := Result.AddProperty(LPropName, LCol.PascalType, LVis, pakField, pakField);
    LProp.ColumnName := LCol.ColumnName;
    LProp.IsPrimaryKey := LCol.IsPrimaryKey;
    LProp.IsForeignKey := LCol.IsForeignKey;
    LProp.ForeignTableName := LCol.ForeignTableName;
    LProp.ForeignColumnName := LCol.ForeignColumnName;
    LProp.IsIdentity := (LCol.IdentityKind <> fikNone);
    LProp.IsNullable := LCol.IsNullable;
    LProp.MaxLength := LCol.CharacterLength;
    LProp.Precision := LCol.FieldPrecision;
    LProp.Scale := Abs(LCol.FieldScale);
    if LCol.Description <> '' then
      LProp.Comment := LCol.Description
    else
      LProp.Comment := LCol.FirebirdSQLTypeDesc;
  end;

  Result.SynchronizeBackingFieldsAndAccessors(AOptions.FieldPrefix);
end;

end.
