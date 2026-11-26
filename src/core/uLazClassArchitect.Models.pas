{******************************************************************************
  LazClassArchitect - Lazarus IDE Extension for Visual Class Design &
  Firebird 5.0 Reverse Engineering (DB-to-Class / DAO Generator)

  Unit: uLazClassArchitect.Models.pas
  Layer: Core (Domain models & identifier formatting helpers, independent of IDEIntf/LCL)
******************************************************************************}
unit uLazClassArchitect.Models;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, uLazClassArchitect.Contracts;

type
  { TParameterModel }
  TParameterModel = class(TInterfacedObject, IParameterModel)
  private
    FName: string;
    FDataType: string;
    FModifier: TParamModifier;
    FDefaultValue: string;
  public
    constructor Create(const AName, ADataType: string;
      AModifier: TParamModifier = pmValue; const ADefaultValue: string = '');
    function GetName: string;
    procedure SetName(const AValue: string);
    function GetDataType: string;
    procedure SetDataType(const AValue: string);
    function GetModifier: TParamModifier;
    procedure SetModifier(AValue: TParamModifier);
    function GetDefaultValue: string;
    procedure SetDefaultValue(const AValue: string);
    function FormatPascalSignature: string;
  end;

  { TFieldModel }
  TFieldModel = class(TInterfacedObject, IFieldModel)
  private
    FName: string;
    FDataType: string;
    FVisibility: TMemberVisibility;
    FComment: string;
  public
    constructor Create(const AName, ADataType: string;
      AVisibility: TMemberVisibility = mvPrivate);
    function GetName: string;
    procedure SetName(const AValue: string);
    function GetDataType: string;
    procedure SetDataType(const AValue: string);
    function GetVisibility: TMemberVisibility;
    procedure SetVisibility(AValue: TMemberVisibility);
    function GetComment: string;
    procedure SetComment(const AValue: string);
  end;

  { TPropertyModel }
  TPropertyModel = class(TInterfacedObject, IPropertyModel)
  private
    FName: string;
    FDataType: string;
    FVisibility: TMemberVisibility;
    FReadKind: TPropertyAccessKind;
    FWriteKind: TPropertyAccessKind;
    FReadMemberName: string;
    FWriteMemberName: string;
    FColumnName: string;
    FIsPrimaryKey: Boolean;
    FIsForeignKey: Boolean;
    FForeignTableName: string;
    FForeignColumnName: string;
    FIsIdentity: Boolean;
    FIsNullable: Boolean;
    FMaxLength: Integer;
    FPrecision: Integer;
    FScale: Integer;
    FComment: string;
  public
    constructor Create(const AName, ADataType: string;
      AVisibility: TMemberVisibility = mvPublic;
      AReadKind: TPropertyAccessKind = pakField;
      AWriteKind: TPropertyAccessKind = pakField);
    function GetName: string;
    procedure SetName(const AValue: string);
    function GetDataType: string;
    procedure SetDataType(const AValue: string);
    function GetVisibility: TMemberVisibility;
    procedure SetVisibility(AValue: TMemberVisibility);
    function GetReadKind: TPropertyAccessKind;
    procedure SetReadKind(AValue: TPropertyAccessKind);
    function GetWriteKind: TPropertyAccessKind;
    procedure SetWriteKind(AValue: TPropertyAccessKind);
    function GetReadMemberName: string;
    procedure SetReadMemberName(const AValue: string);
    function GetWriteMemberName: string;
    procedure SetWriteMemberName(const AValue: string);
    function GetColumnName: string;
    procedure SetColumnName(const AValue: string);
    function GetIsPrimaryKey: Boolean;
    procedure SetIsPrimaryKey(AValue: Boolean);
    function GetIsForeignKey: Boolean;
    procedure SetIsForeignKey(AValue: Boolean);
    function GetForeignTableName: string;
    procedure SetForeignTableName(const AValue: string);
    function GetForeignColumnName: string;
    procedure SetForeignColumnName(const AValue: string);
    function GetIsIdentity: Boolean;
    procedure SetIsIdentity(AValue: Boolean);
    function GetIsNullable: Boolean;
    procedure SetIsNullable(AValue: Boolean);
    function GetMaxLength: Integer;
    procedure SetMaxLength(AValue: Integer);
    function GetPrecision: Integer;
    procedure SetPrecision(AValue: Integer);
    function GetScale: Integer;
    procedure SetScale(AValue: Integer);
    function GetComment: string;
    procedure SetComment(const AValue: string);
  end;

  { TMethodModel }
  TMethodModel = class(TInterfacedObject, IMethodModel)
  private
    FName: string;
    FKind: TMethodKind;
    FReturnType: string;
    FVisibility: TMemberVisibility;
    FBindings: TMethodBindings;
    FIsClassMethod: Boolean;
    FComment: string;
    FBodyLines: TStringList;
    FParameters: TInterfaceList;
  public
    constructor Create(const AName: string; AKind: TMethodKind;
      const AReturnType: string = ''; AVisibility: TMemberVisibility = mvPublic;
      ABindings: TMethodBindings = []);
    destructor Destroy; override;
    function GetName: string;
    procedure SetName(const AValue: string);
    function GetKind: TMethodKind;
    procedure SetKind(AValue: TMethodKind);
    function GetReturnType: string;
    procedure SetReturnType(const AValue: string);
    function GetVisibility: TMemberVisibility;
    procedure SetVisibility(AValue: TMemberVisibility);
    function GetBindings: TMethodBindings;
    procedure SetBindings(AValue: TMethodBindings);
    function GetIsClassMethod: Boolean;
    procedure SetIsClassMethod(AValue: Boolean);
    function GetComment: string;
    procedure SetComment(const AValue: string);
    function GetBodyLines: TStrings;

    function GetParameterCount: Integer;
    function GetParameter(AIndex: Integer): IParameterModel;
    function AddParameter(const AName, ADataType: string;
      AModifier: TParamModifier = pmValue; const ADefaultValue: string = ''): IParameterModel;
    procedure RemoveParameter(AIndex: Integer);
    procedure ClearParameters;

    function FormatDeclarationHeader(const AClassName: string = ''; AIncludeDirectives: Boolean = True): string;
  end;

  { TClassModel }
  TClassModel = class(TInterfacedObject, IClassModel)
  private
    FName: string;
    FEntityKind: TClassEntityKind;
    FAncestorName: string;
    FInterfaceGUID: string;
    FUnitName: string;
    FSourceTableName: string;
    FComment: string;
    FImplementedInterfaces: TStringList;
    FExtraUsesInterface: TStringList;
    FExtraUsesImplementation: TStringList;
    FFields: TInterfaceList;
    FProperties: TInterfaceList;
    FMethods: TInterfaceList;
  public
    constructor Create(const AName: string = 'TMyNewClass';
      const AAncestorName: string = 'TObject';
      AEntityKind: TClassEntityKind = cekClass);
    destructor Destroy; override;

    function GetName: string;
    procedure SetName(const AValue: string);
    function GetEntityKind: TClassEntityKind;
    procedure SetEntityKind(AValue: TClassEntityKind);
    function GetAncestorName: string;
    procedure SetAncestorName(const AValue: string);
    function GetInterfaceGUID: string;
    procedure SetInterfaceGUID(const AValue: string);
    function GetUnitName: string;
    procedure SetUnitName(const AValue: string);
    function GetSourceTableName: string;
    procedure SetSourceTableName(const AValue: string);
    function GetComment: string;
    procedure SetComment(const AValue: string);
    function GetImplementedInterfaces: TStrings;
    function GetExtraUsesInterface: TStrings;
    function GetExtraUsesImplementation: TStrings;

    function GetFieldCount: Integer;
    function GetField(AIndex: Integer): IFieldModel;
    function AddField(const AName, ADataType: string;
      AVisibility: TMemberVisibility = mvPrivate): IFieldModel;
    function FindField(const AName: string): IFieldModel;
    procedure RemoveField(AIndex: Integer);
    procedure ClearFields;

    function GetPropertyCount: Integer;
    function GetProperty(AIndex: Integer): IPropertyModel;
    function AddProperty(const AName, ADataType: string;
      AVisibility: TMemberVisibility = mvPublic;
      AReadKind: TPropertyAccessKind = pakField;
      AWriteKind: TPropertyAccessKind = pakField): IPropertyModel;
    function FindProperty(const AName: string): IPropertyModel;
    procedure RemoveProperty(AIndex: Integer);
    procedure ClearProperties;

    function GetMethodCount: Integer;
    function GetMethod(AIndex: Integer): IMethodModel;
    function AddMethod(const AName: string; AKind: TMethodKind;
      const AReturnType: string = ''; AVisibility: TMemberVisibility = mvPublic;
      ABindings: TMethodBindings = []): IMethodModel;
    function FindMethod(const AName: string): IMethodModel;
    procedure RemoveMethod(AIndex: Integer);
    procedure ClearMethods;

    procedure SynchronizeBackingFieldsAndAccessors(const AFieldPrefix: string = 'F');
  end;

  { TFirebirdColumnMetadata }
  TFirebirdColumnMetadata = class(TInterfacedObject, IFirebirdColumnMetadata)
  private
    FColumnName: string;
    FDomainName: string;
    FFieldType: SmallInt;
    FFieldSubType: SmallInt;
    FFieldLength: Integer;
    FCharacterLength: Integer;
    FFieldPrecision: SmallInt;
    FFieldScale: SmallInt;
    FCharacterSetName: string;
    FIsNullable: Boolean;
    FIsPrimaryKey: Boolean;
    FIsForeignKey: Boolean;
    FForeignTableName: string;
    FForeignColumnName: string;
    FIsComputed: Boolean;
    FIdentityKind: TFirebirdIdentityKind;
    FDefaultSource: string;
    FDescription: string;
    FFieldPosition: SmallInt;
    FFirebirdSQLTypeDesc: string;
    FPascalType: string;
  public
    function GetColumnName: string;
    procedure SetColumnName(const AValue: string);
    function GetDomainName: string;
    procedure SetDomainName(const AValue: string);
    function GetFieldType: SmallInt;
    procedure SetFieldType(AValue: SmallInt);
    function GetFieldSubType: SmallInt;
    procedure SetFieldSubType(AValue: SmallInt);
    function GetFieldLength: Integer;
    procedure SetFieldLength(AValue: Integer);
    function GetCharacterLength: Integer;
    procedure SetCharacterLength(AValue: Integer);
    function GetFieldPrecision: SmallInt;
    procedure SetFieldPrecision(AValue: SmallInt);
    function GetFieldScale: SmallInt;
    procedure SetFieldScale(AValue: SmallInt);
    function GetCharacterSetName: string;
    procedure SetCharacterSetName(const AValue: string);
    function GetIsNullable: Boolean;
    procedure SetIsNullable(AValue: Boolean);
    function GetIsPrimaryKey: Boolean;
    procedure SetIsPrimaryKey(AValue: Boolean);
    function GetIsForeignKey: Boolean;
    procedure SetIsForeignKey(AValue: Boolean);
    function GetForeignTableName: string;
    procedure SetForeignTableName(const AValue: string);
    function GetForeignColumnName: string;
    procedure SetForeignColumnName(const AValue: string);
    function GetIsComputed: Boolean;
    procedure SetIsComputed(AValue: Boolean);
    function GetIdentityKind: TFirebirdIdentityKind;
    procedure SetIdentityKind(AValue: TFirebirdIdentityKind);
    function GetDefaultSource: string;
    procedure SetDefaultSource(const AValue: string);
    function GetDescription: string;
    procedure SetDescription(const AValue: string);
    function GetFieldPosition: SmallInt;
    procedure SetFieldPosition(AValue: SmallInt);
    function GetFirebirdSQLTypeDesc: string;
    procedure SetFirebirdSQLTypeDesc(const AValue: string);
    function GetPascalType: string;
    procedure SetPascalType(const AValue: string);
  end;

  { TFirebirdTableMetadata }
  TFirebirdTableMetadata = class(TInterfacedObject, IFirebirdTableMetadata)
  private
    FRelationName: string;
    FRelationKind: TFirebirdRelationKind;
    FDescription: string;
    FPrimaryKeyConstraintName: string;
    FColumns: TInterfaceList;
  public
    constructor Create(const ARelationName: string = '';
      ARelationKind: TFirebirdRelationKind = frkTable);
    destructor Destroy; override;
    function GetRelationName: string;
    procedure SetRelationName(const AValue: string);
    function GetRelationKind: TFirebirdRelationKind;
    procedure SetRelationKind(AValue: TFirebirdRelationKind);
    function GetDescription: string;
    procedure SetDescription(const AValue: string);
    function GetPrimaryKeyConstraintName: string;
    procedure SetPrimaryKeyConstraintName(const AValue: string);
    function GetColumnCount: Integer;
    function GetColumn(AIndex: Integer): IFirebirdColumnMetadata;
    function AddColumn: IFirebirdColumnMetadata;
    function FindColumn(const AColumnName: string): IFirebirdColumnMetadata;
    procedure ClearColumns;
  end;

{ Identifier and Naming Helpers }
function ToPascalCaseIdentifier(const ARawName: string; AStripCommonPrefixes: Boolean = False): string;
function SingularizeIdentifier(const AIdentifier: string): string;
function SanitizePascalIdentifier(const AIdent: string): string;
function IsReservedPascalWord(const AIdent: string): Boolean;

implementation

const
  RESERVED_PASCAL_WORDS: array[0..65] of string = (
    'and', 'array', 'as', 'asm', 'begin', 'case', 'class', 'const', 'constref',
    'constructor', 'destructor', 'dispinterface', 'div', 'do', 'downto', 'else',
    'end', 'except', 'exports', 'file', 'finalization', 'finally', 'for',
    'function', 'goto', 'if', 'implementation', 'in', 'inherited',
    'initialization', 'inline', 'interface', 'is', 'label', 'library', 'mod',
    'nil', 'not', 'object', 'of', 'on', 'operator', 'or', 'out', 'packed',
    'procedure', 'program', 'property', 'raise', 'record', 'repeat',
    'resourcestring', 'self', 'set', 'shl', 'shr', 'string', 'then',
    'threadvar', 'to', 'try', 'type', 'unit', 'until', 'uses', 'var'
  );

function IsReservedPascalWord(const AIdent: string): Boolean;
var
  LNorm: string;
  I: Integer;
begin
  LNorm := LowerCase(Trim(AIdent));
  for I := Low(RESERVED_PASCAL_WORDS) to High(RESERVED_PASCAL_WORDS) do
    if RESERVED_PASCAL_WORDS[I] = LNorm then
      Exit(True);
  Result := False;
end;

function SanitizePascalIdentifier(const AIdent: string): string;
var
  I: Integer;
  C: Char;
begin
  Result := '';
  for I := 1 to Length(AIdent) do
  begin
    C := AIdent[I];
    if C in ['A'..'Z', 'a'..'z', '0'..'9', '_'] then
      Result := Result + C;
  end;
  if Result = '' then
    Result := 'UnnamedField';
  if Result[1] in ['0'..'9'] then
    Result := 'Fld' + Result;
  if IsReservedPascalWord(Result) then
    Result := Result + 'Value';
end;

function ToPascalCaseIdentifier(const ARawName: string; AStripCommonPrefixes: Boolean): string;
var
  S, Token: string;
  I: Integer;
  C: Char;
begin
  S := Trim(ARawName);
  if AStripCommonPrefixes then
  begin
    if (Pos('TB_', UpperCase(S)) = 1) or (Pos('VW_', UpperCase(S)) = 1) then
      Delete(S, 1, 3)
    else if (Pos('TBL_', UpperCase(S)) = 1) then
      Delete(S, 1, 4);
  end;

  Result := '';
  Token := '';
  for I := 1 to Length(S) do
  begin
    C := S[I];
    if C in ['A'..'Z', 'a'..'z', '0'..'9'] then
      Token := Token + C
    else
    begin
      if Token <> '' then
      begin
        Result := Result + UpperCase(Copy(Token, 1, 1)) + LowerCase(Copy(Token, 2, MaxInt));
        Token := '';
      end;
    end;
  end;
  if Token <> '' then
  begin
    // Preserve existing inner PascalCase if mixed case without underscores
    if (Pos('_', S) = 0) and (Pos(' ', S) = 0) and (UpperCase(S) <> S) and (LowerCase(S) <> S) then
      Result := Result + UpperCase(Copy(Token, 1, 1)) + Copy(Token, 2, MaxInt)
    else
      Result := Result + UpperCase(Copy(Token, 1, 1)) + LowerCase(Copy(Token, 2, MaxInt));
  end;

  Result := SanitizePascalIdentifier(Result);
end;

function SingularizeIdentifier(const AIdentifier: string): string;
var
  LUpper: string;
begin
  Result := AIdentifier;
  if Length(Result) <= 3 then
    Exit;
  LUpper := UpperCase(Result);
  // Common Portuguese & English plural endings in DB schemas
  if Copy(LUpper, Length(LUpper) - 2, 3) = 'IES' then
    Result := Copy(Result, 1, Length(Result) - 3) + 'y'
  else if Copy(LUpper, Length(LUpper) - 2, 3) = 'OES' then
    Result := Copy(Result, 1, Length(Result) - 3) + 'ao'
  else if Copy(LUpper, Length(LUpper) - 2, 3) = 'RES' then
    Result := Copy(Result, 1, Length(Result) - 2)
  else if (LUpper[Length(LUpper)] = 'S') and
          not (Copy(LUpper, Length(LUpper) - 1, 2) = 'SS') and
          not (Copy(LUpper, Length(LUpper) - 2, 3) = 'TUS') then
    Result := Copy(Result, 1, Length(Result) - 1);
end;

{ TParameterModel }

constructor TParameterModel.Create(const AName, ADataType: string;
  AModifier: TParamModifier; const ADefaultValue: string);
begin
  inherited Create;
  FName := Trim(AName);
  FDataType := Trim(ADataType);
  FModifier := AModifier;
  FDefaultValue := Trim(ADefaultValue);
end;

function TParameterModel.GetName: string;
begin
  Result := FName;
end;

procedure TParameterModel.SetName(const AValue: string);
begin
  FName := Trim(AValue);
end;

function TParameterModel.GetDataType: string;
begin
  Result := FDataType;
end;

procedure TParameterModel.SetDataType(const AValue: string);
begin
  FDataType := Trim(AValue);
end;

function TParameterModel.GetModifier: TParamModifier;
begin
  Result := FModifier;
end;

procedure TParameterModel.SetModifier(AValue: TParamModifier);
begin
  FModifier := AValue;
end;

function TParameterModel.GetDefaultValue: string;
begin
  Result := FDefaultValue;
end;

procedure TParameterModel.SetDefaultValue(const AValue: string);
begin
  FDefaultValue := Trim(AValue);
end;

function TParameterModel.FormatPascalSignature: string;
var
  LMod: string;
begin
  LMod := ParamModifierToPascalKeyword(FModifier);
  if LMod <> '' then
    Result := LMod + ' ' + FName
  else
    Result := FName;
  if FDataType <> '' then
    Result := Result + ': ' + FDataType;
  if FDefaultValue <> '' then
    Result := Result + ' = ' + FDefaultValue;
end;

{ TFieldModel }

constructor TFieldModel.Create(const AName, ADataType: string;
  AVisibility: TMemberVisibility);
begin
  inherited Create;
  FName := Trim(AName);
  FDataType := Trim(ADataType);
  FVisibility := AVisibility;
end;

function TFieldModel.GetName: string;
begin
  Result := FName;
end;

procedure TFieldModel.SetName(const AValue: string);
begin
  FName := Trim(AValue);
end;

function TFieldModel.GetDataType: string;
begin
  Result := FDataType;
end;

procedure TFieldModel.SetDataType(const AValue: string);
begin
  FDataType := Trim(AValue);
end;

function TFieldModel.GetVisibility: TMemberVisibility;
begin
  Result := FVisibility;
end;

procedure TFieldModel.SetVisibility(AValue: TMemberVisibility);
begin
  FVisibility := AValue;
end;

function TFieldModel.GetComment: string;
begin
  Result := FComment;
end;

procedure TFieldModel.SetComment(const AValue: string);
begin
  FComment := Trim(AValue);
end;

{ TPropertyModel }

constructor TPropertyModel.Create(const AName, ADataType: string;
  AVisibility: TMemberVisibility; AReadKind: TPropertyAccessKind;
  AWriteKind: TPropertyAccessKind);
begin
  inherited Create;
  FName := Trim(AName);
  FDataType := Trim(ADataType);
  FVisibility := AVisibility;
  FReadKind := AReadKind;
  FWriteKind := AWriteKind;
  if FReadKind = pakField then
    FReadMemberName := 'F' + FName
  else if FReadKind = pakMethod then
    FReadMemberName := 'Get' + FName;

  if FWriteKind = pakField then
    FWriteMemberName := 'F' + FName
  else if FWriteKind = pakMethod then
    FWriteMemberName := 'Set' + FName;
end;

function TPropertyModel.GetName: string;
begin
  Result := FName;
end;

procedure TPropertyModel.SetName(const AValue: string);
begin
  FName := Trim(AValue);
end;

function TPropertyModel.GetDataType: string;
begin
  Result := FDataType;
end;

procedure TPropertyModel.SetDataType(const AValue: string);
begin
  FDataType := Trim(AValue);
end;

function TPropertyModel.GetVisibility: TMemberVisibility;
begin
  Result := FVisibility;
end;

procedure TPropertyModel.SetVisibility(AValue: TMemberVisibility);
begin
  FVisibility := AValue;
end;

function TPropertyModel.GetReadKind: TPropertyAccessKind;
begin
  Result := FReadKind;
end;

procedure TPropertyModel.SetReadKind(AValue: TPropertyAccessKind);
begin
  FReadKind := AValue;
end;

function TPropertyModel.GetWriteKind: TPropertyAccessKind;
begin
  Result := FWriteKind;
end;

procedure TPropertyModel.SetWriteKind(AValue: TPropertyAccessKind);
begin
  FWriteKind := AValue;
end;

function TPropertyModel.GetReadMemberName: string;
begin
  Result := FReadMemberName;
end;

procedure TPropertyModel.SetReadMemberName(const AValue: string);
begin
  FReadMemberName := Trim(AValue);
end;

function TPropertyModel.GetWriteMemberName: string;
begin
  Result := FWriteMemberName;
end;

procedure TPropertyModel.SetWriteMemberName(const AValue: string);
begin
  FWriteMemberName := Trim(AValue);
end;

function TPropertyModel.GetColumnName: string;
begin
  Result := FColumnName;
end;

procedure TPropertyModel.SetColumnName(const AValue: string);
begin
  FColumnName := Trim(AValue);
end;

function TPropertyModel.GetIsPrimaryKey: Boolean;
begin
  Result := FIsPrimaryKey;
end;

procedure TPropertyModel.SetIsPrimaryKey(AValue: Boolean);
begin
  FIsPrimaryKey := AValue;
end;

function TPropertyModel.GetIsForeignKey: Boolean;
begin
  Result := FIsForeignKey;
end;

procedure TPropertyModel.SetIsForeignKey(AValue: Boolean);
begin
  FIsForeignKey := AValue;
end;

function TPropertyModel.GetForeignTableName: string;
begin
  Result := FForeignTableName;
end;

procedure TPropertyModel.SetForeignTableName(const AValue: string);
begin
  FForeignTableName := Trim(AValue);
end;

function TPropertyModel.GetForeignColumnName: string;
begin
  Result := FForeignColumnName;
end;

procedure TPropertyModel.SetForeignColumnName(const AValue: string);
begin
  FForeignColumnName := Trim(AValue);
end;

function TPropertyModel.GetIsIdentity: Boolean;
begin
  Result := FIsIdentity;
end;

procedure TPropertyModel.SetIsIdentity(AValue: Boolean);
begin
  FIsIdentity := AValue;
end;

function TPropertyModel.GetIsNullable: Boolean;
begin
  Result := FIsNullable;
end;

procedure TPropertyModel.SetIsNullable(AValue: Boolean);
begin
  FIsNullable := AValue;
end;

function TPropertyModel.GetMaxLength: Integer;
begin
  Result := FMaxLength;
end;

procedure TPropertyModel.SetMaxLength(AValue: Integer);
begin
  FMaxLength := AValue;
end;

function TPropertyModel.GetPrecision: Integer;
begin
  Result := FPrecision;
end;

procedure TPropertyModel.SetPrecision(AValue: Integer);
begin
  FPrecision := AValue;
end;

function TPropertyModel.GetScale: Integer;
begin
  Result := FScale;
end;

procedure TPropertyModel.SetScale(AValue: Integer);
begin
  FScale := AValue;
end;

function TPropertyModel.GetComment: string;
begin
  Result := FComment;
end;

procedure TPropertyModel.SetComment(const AValue: string);
begin
  FComment := Trim(AValue);
end;

{ TMethodModel }

constructor TMethodModel.Create(const AName: string; AKind: TMethodKind;
  const AReturnType: string; AVisibility: TMemberVisibility;
  ABindings: TMethodBindings);
begin
  inherited Create;
  FName := Trim(AName);
  FKind := AKind;
  FReturnType := Trim(AReturnType);
  FVisibility := AVisibility;
  FBindings := ABindings;
  FIsClassMethod := False;
  FBodyLines := TStringList.Create;
  FParameters := TInterfaceList.Create;
end;

destructor TMethodModel.Destroy;
begin
  FParameters.Free;
  FBodyLines.Free;
  inherited Destroy;
end;

function TMethodModel.GetName: string;
begin
  Result := FName;
end;

procedure TMethodModel.SetName(const AValue: string);
begin
  FName := Trim(AValue);
end;

function TMethodModel.GetKind: TMethodKind;
begin
  Result := FKind;
end;

procedure TMethodModel.SetKind(AValue: TMethodKind);
begin
  FKind := AValue;
end;

function TMethodModel.GetReturnType: string;
begin
  Result := FReturnType;
end;

procedure TMethodModel.SetReturnType(const AValue: string);
begin
  FReturnType := Trim(AValue);
end;

function TMethodModel.GetVisibility: TMemberVisibility;
begin
  Result := FVisibility;
end;

procedure TMethodModel.SetVisibility(AValue: TMemberVisibility);
begin
  FVisibility := AValue;
end;

function TMethodModel.GetBindings: TMethodBindings;
begin
  Result := FBindings;
end;

procedure TMethodModel.SetBindings(AValue: TMethodBindings);
begin
  FBindings := AValue;
end;

function TMethodModel.GetIsClassMethod: Boolean;
begin
  Result := FIsClassMethod;
end;

procedure TMethodModel.SetIsClassMethod(AValue: Boolean);
begin
  FIsClassMethod := AValue;
end;

function TMethodModel.GetComment: string;
begin
  Result := FComment;
end;

procedure TMethodModel.SetComment(const AValue: string);
begin
  FComment := Trim(AValue);
end;

function TMethodModel.GetBodyLines: TStrings;
begin
  Result := FBodyLines;
end;

function TMethodModel.GetParameterCount: Integer;
begin
  Result := FParameters.Count;
end;

function TMethodModel.GetParameter(AIndex: Integer): IParameterModel;
begin
  Result := FParameters[AIndex] as IParameterModel;
end;

function TMethodModel.AddParameter(const AName, ADataType: string;
  AModifier: TParamModifier; const ADefaultValue: string): IParameterModel;
begin
  Result := TParameterModel.Create(AName, ADataType, AModifier, ADefaultValue);
  FParameters.Add(Result);
end;

procedure TMethodModel.RemoveParameter(AIndex: Integer);
begin
  if (AIndex >= 0) and (AIndex < FParameters.Count) then
    FParameters.Delete(AIndex);
end;

procedure TMethodModel.ClearParameters;
begin
  FParameters.Clear;
end;

function TMethodModel.FormatDeclarationHeader(const AClassName: string;
  AIncludeDirectives: Boolean): string;
var
  I: Integer;
  LParams, LPrefix: string;
begin
  LPrefix := '';
  if FIsClassMethod and (FKind in [mkProcedure, mkFunction]) then
    LPrefix := 'class ';

  LParams := '';
  if FParameters.Count > 0 then
  begin
    LParams := '(';
    for I := 0 to FParameters.Count - 1 do
    begin
      if I > 0 then
        LParams := LParams + '; ';
      LParams := LParams + GetParameter(I).FormatPascalSignature;
    end;
    LParams := LParams + ')';
  end;

  if AClassName <> '' then
    Result := LPrefix + MethodKindToPascalKeyword(FKind) + ' ' + AClassName + '.' + FName + LParams
  else
    Result := LPrefix + MethodKindToPascalKeyword(FKind) + ' ' + FName + LParams;

  if (FKind = mkFunction) and (FReturnType <> '') then
    Result := Result + ': ' + FReturnType;

  Result := Result + ';';

  if AIncludeDirectives and (AClassName = '') then
  begin
    if mbReintroduce in FBindings then
      Result := Result + ' reintroduce;';
    if mbOverload in FBindings then
      Result := Result + ' overload;';
    if mbVirtual in FBindings then
      Result := Result + ' virtual;';
    if mbDynamic in FBindings then
      Result := Result + ' dynamic;';
    if mbOverride in FBindings then
      Result := Result + ' override;';
    if mbAbstract in FBindings then
      Result := Result + ' abstract;';
  end;
end;

{ TClassModel }

constructor TClassModel.Create(const AName, AAncestorName: string;
  AEntityKind: TClassEntityKind);
begin
  inherited Create;
  FName := Trim(AName);
  FAncestorName := Trim(AAncestorName);
  FEntityKind := AEntityKind;
  FInterfaceGUID := '';
  FUnitName := '';
  FSourceTableName := '';
  FComment := '';
  FImplementedInterfaces := TStringList.Create;
  FImplementedInterfaces.Duplicates := dupIgnore;
  FExtraUsesInterface := TStringList.Create;
  FExtraUsesInterface.Duplicates := dupIgnore;
  FExtraUsesImplementation := TStringList.Create;
  FExtraUsesImplementation.Duplicates := dupIgnore;
  FFields := TInterfaceList.Create;
  FProperties := TInterfaceList.Create;
  FMethods := TInterfaceList.Create;
end;

destructor TClassModel.Destroy;
begin
  FMethods.Free;
  FProperties.Free;
  FFields.Free;
  FExtraUsesImplementation.Free;
  FExtraUsesInterface.Free;
  FImplementedInterfaces.Free;
  inherited Destroy;
end;

function TClassModel.GetName: string;
begin
  Result := FName;
end;

procedure TClassModel.SetName(const AValue: string);
begin
  FName := Trim(AValue);
end;

function TClassModel.GetEntityKind: TClassEntityKind;
begin
  Result := FEntityKind;
end;

procedure TClassModel.SetEntityKind(AValue: TClassEntityKind);
begin
  FEntityKind := AValue;
end;

function TClassModel.GetAncestorName: string;
begin
  Result := FAncestorName;
end;

procedure TClassModel.SetAncestorName(const AValue: string);
begin
  FAncestorName := Trim(AValue);
end;

function TClassModel.GetInterfaceGUID: string;
begin
  Result := FInterfaceGUID;
end;

procedure TClassModel.SetInterfaceGUID(const AValue: string);
begin
  FInterfaceGUID := Trim(AValue);
end;

function TClassModel.GetUnitName: string;
begin
  Result := FUnitName;
end;

procedure TClassModel.SetUnitName(const AValue: string);
begin
  FUnitName := Trim(AValue);
end;

function TClassModel.GetSourceTableName: string;
begin
  Result := FSourceTableName;
end;

procedure TClassModel.SetSourceTableName(const AValue: string);
begin
  FSourceTableName := Trim(AValue);
end;

function TClassModel.GetComment: string;
begin
  Result := FComment;
end;

procedure TClassModel.SetComment(const AValue: string);
begin
  FComment := Trim(AValue);
end;

function TClassModel.GetImplementedInterfaces: TStrings;
begin
  Result := FImplementedInterfaces;
end;

function TClassModel.GetExtraUsesInterface: TStrings;
begin
  Result := FExtraUsesInterface;
end;

function TClassModel.GetExtraUsesImplementation: TStrings;
begin
  Result := FExtraUsesImplementation;
end;

function TClassModel.GetFieldCount: Integer;
begin
  Result := FFields.Count;
end;

function TClassModel.GetField(AIndex: Integer): IFieldModel;
begin
  Result := FFields[AIndex] as IFieldModel;
end;

function TClassModel.AddField(const AName, ADataType: string;
  AVisibility: TMemberVisibility): IFieldModel;
begin
  Result := FindField(AName);
  if Result <> nil then
  begin
    Result.DataType := ADataType;
    Result.Visibility := AVisibility;
    Exit;
  end;
  Result := TFieldModel.Create(AName, ADataType, AVisibility);
  FFields.Add(Result);
end;

function TClassModel.FindField(const AName: string): IFieldModel;
var
  I: Integer;
  LFld: IFieldModel;
begin
  Result := nil;
  for I := 0 to FFields.Count - 1 do
  begin
    LFld := GetField(I);
    if SameText(LFld.Name, AName) then
      Exit(LFld);
  end;
end;

procedure TClassModel.RemoveField(AIndex: Integer);
begin
  if (AIndex >= 0) and (AIndex < FFields.Count) then
    FFields.Delete(AIndex);
end;

procedure TClassModel.ClearFields;
begin
  FFields.Clear;
end;

function TClassModel.GetPropertyCount: Integer;
begin
  Result := FProperties.Count;
end;

function TClassModel.GetProperty(AIndex: Integer): IPropertyModel;
begin
  Result := FProperties[AIndex] as IPropertyModel;
end;

function TClassModel.AddProperty(const AName, ADataType: string;
  AVisibility: TMemberVisibility; AReadKind: TPropertyAccessKind;
  AWriteKind: TPropertyAccessKind): IPropertyModel;
begin
  Result := FindProperty(AName);
  if Result <> nil then
  begin
    Result.DataType := ADataType;
    Result.Visibility := AVisibility;
    Result.ReadKind := AReadKind;
    Result.WriteKind := AWriteKind;
    Exit;
  end;
  Result := TPropertyModel.Create(AName, ADataType, AVisibility, AReadKind, AWriteKind);
  FProperties.Add(Result);
end;

function TClassModel.FindProperty(const AName: string): IPropertyModel;
var
  I: Integer;
  LProp: IPropertyModel;
begin
  Result := nil;
  for I := 0 to FProperties.Count - 1 do
  begin
    LProp := GetProperty(I);
    if SameText(LProp.Name, AName) then
      Exit(LProp);
  end;
end;

procedure TClassModel.RemoveProperty(AIndex: Integer);
begin
  if (AIndex >= 0) and (AIndex < FProperties.Count) then
    FProperties.Delete(AIndex);
end;

procedure TClassModel.ClearProperties;
begin
  FProperties.Clear;
end;

function TClassModel.GetMethodCount: Integer;
begin
  Result := FMethods.Count;
end;

function TClassModel.GetMethod(AIndex: Integer): IMethodModel;
begin
  Result := FMethods[AIndex] as IMethodModel;
end;

function TClassModel.AddMethod(const AName: string; AKind: TMethodKind;
  const AReturnType: string; AVisibility: TMemberVisibility;
  ABindings: TMethodBindings): IMethodModel;
begin
  Result := TMethodModel.Create(AName, AKind, AReturnType, AVisibility, ABindings);
  FMethods.Add(Result);
end;

function TClassModel.FindMethod(const AName: string): IMethodModel;
var
  I: Integer;
  LMtd: IMethodModel;
begin
  Result := nil;
  for I := 0 to FMethods.Count - 1 do
  begin
    LMtd := GetMethod(I);
    if SameText(LMtd.Name, AName) then
      Exit(LMtd);
  end;
end;

procedure TClassModel.RemoveMethod(AIndex: Integer);
begin
  if (AIndex >= 0) and (AIndex < FMethods.Count) then
    FMethods.Delete(AIndex);
end;

procedure TClassModel.ClearMethods;
begin
  FMethods.Clear;
end;

procedure TClassModel.SynchronizeBackingFieldsAndAccessors(const AFieldPrefix: string);
var
  I: Integer;
  LProp: IPropertyModel;
  LFieldName, LGetterName, LSetterName: string;
  LMtd: IMethodModel;
  LPrefix: string;
begin
  if FEntityKind = cekInterface then
    Exit;

  LPrefix := Trim(AFieldPrefix);
  if LPrefix = '' then
    LPrefix := 'F';

  for I := 0 to FProperties.Count - 1 do
  begin
    LProp := GetProperty(I);
    LFieldName := LPrefix + LProp.Name;

    if (LProp.ReadKind in [pakField, pakMethod]) or (LProp.WriteKind in [pakField, pakMethod]) then
      AddField(LFieldName, LProp.DataType, mvPrivate);

    if LProp.ReadKind = pakField then
      LProp.ReadMemberName := LFieldName
    else if LProp.ReadKind = pakMethod then
    begin
      LGetterName := LProp.ReadMemberName;
      if (LGetterName = '') or SameText(LGetterName, LFieldName) then
        LGetterName := 'Get' + LProp.Name;
      LProp.ReadMemberName := LGetterName;
      LMtd := FindMethod(LGetterName);
      if LMtd = nil then
      begin
        LMtd := AddMethod(LGetterName, mkFunction, LProp.DataType, mvPrivate);
        LMtd.BodyLines.Clear;
        LMtd.BodyLines.Add('Result := ' + LFieldName + ';');
      end;
    end;

    if LProp.WriteKind = pakField then
      LProp.WriteMemberName := LFieldName
    else if LProp.WriteKind = pakMethod then
    begin
      LSetterName := LProp.WriteMemberName;
      if (LSetterName = '') or SameText(LSetterName, LFieldName) then
        LSetterName := 'Set' + LProp.Name;
      LProp.WriteMemberName := LSetterName;
      LMtd := FindMethod(LSetterName);
      if LMtd = nil then
      begin
        LMtd := AddMethod(LSetterName, mkProcedure, '', mvPrivate);
        LMtd.AddParameter('AValue', LProp.DataType, pmConst);
        LMtd.BodyLines.Clear;
        LMtd.BodyLines.Add('if ' + LFieldName + ' = AValue then Exit;');
        LMtd.BodyLines.Add(LFieldName + ' := AValue;');
      end;
    end;
  end;
end;

{ TFirebirdColumnMetadata }

function TFirebirdColumnMetadata.GetColumnName: string;
begin
  Result := FColumnName;
end;

procedure TFirebirdColumnMetadata.SetColumnName(const AValue: string);
begin
  FColumnName := Trim(AValue);
end;

function TFirebirdColumnMetadata.GetDomainName: string;
begin
  Result := FDomainName;
end;

procedure TFirebirdColumnMetadata.SetDomainName(const AValue: string);
begin
  FDomainName := Trim(AValue);
end;

function TFirebirdColumnMetadata.GetFieldType: SmallInt;
begin
  Result := FFieldType;
end;

procedure TFirebirdColumnMetadata.SetFieldType(AValue: SmallInt);
begin
  FFieldType := AValue;
end;

function TFirebirdColumnMetadata.GetFieldSubType: SmallInt;
begin
  Result := FFieldSubType;
end;

procedure TFirebirdColumnMetadata.SetFieldSubType(AValue: SmallInt);
begin
  FFieldSubType := AValue;
end;

function TFirebirdColumnMetadata.GetFieldLength: Integer;
begin
  Result := FFieldLength;
end;

procedure TFirebirdColumnMetadata.SetFieldLength(AValue: Integer);
begin
  FFieldLength := AValue;
end;

function TFirebirdColumnMetadata.GetCharacterLength: Integer;
begin
  Result := FCharacterLength;
end;

procedure TFirebirdColumnMetadata.SetCharacterLength(AValue: Integer);
begin
  FCharacterLength := AValue;
end;

function TFirebirdColumnMetadata.GetFieldPrecision: SmallInt;
begin
  Result := FFieldPrecision;
end;

procedure TFirebirdColumnMetadata.SetFieldPrecision(AValue: SmallInt);
begin
  FFieldPrecision := AValue;
end;

function TFirebirdColumnMetadata.GetFieldScale: SmallInt;
begin
  Result := FFieldScale;
end;

procedure TFirebirdColumnMetadata.SetFieldScale(AValue: SmallInt);
begin
  FFieldScale := AValue;
end;

function TFirebirdColumnMetadata.GetCharacterSetName: string;
begin
  Result := FCharacterSetName;
end;

procedure TFirebirdColumnMetadata.SetCharacterSetName(const AValue: string);
begin
  FCharacterSetName := Trim(AValue);
end;

function TFirebirdColumnMetadata.GetIsNullable: Boolean;
begin
  Result := FIsNullable;
end;

procedure TFirebirdColumnMetadata.SetIsNullable(AValue: Boolean);
begin
  FIsNullable := AValue;
end;

function TFirebirdColumnMetadata.GetIsPrimaryKey: Boolean;
begin
  Result := FIsPrimaryKey;
end;

procedure TFirebirdColumnMetadata.SetIsPrimaryKey(AValue: Boolean);
begin
  FIsPrimaryKey := AValue;
end;

function TFirebirdColumnMetadata.GetIsForeignKey: Boolean;
begin
  Result := FIsForeignKey;
end;

procedure TFirebirdColumnMetadata.SetIsForeignKey(AValue: Boolean);
begin
  FIsForeignKey := AValue;
end;

function TFirebirdColumnMetadata.GetForeignTableName: string;
begin
  Result := FForeignTableName;
end;

procedure TFirebirdColumnMetadata.SetForeignTableName(const AValue: string);
begin
  FForeignTableName := Trim(AValue);
end;

function TFirebirdColumnMetadata.GetForeignColumnName: string;
begin
  Result := FForeignColumnName;
end;

procedure TFirebirdColumnMetadata.SetForeignColumnName(const AValue: string);
begin
  FForeignColumnName := Trim(AValue);
end;

function TFirebirdColumnMetadata.GetIsComputed: Boolean;
begin
  Result := FIsComputed;
end;

procedure TFirebirdColumnMetadata.SetIsComputed(AValue: Boolean);
begin
  FIsComputed := AValue;
end;

function TFirebirdColumnMetadata.GetIdentityKind: TFirebirdIdentityKind;
begin
  Result := FIdentityKind;
end;

procedure TFirebirdColumnMetadata.SetIdentityKind(AValue: TFirebirdIdentityKind);
begin
  FIdentityKind := AValue;
end;

function TFirebirdColumnMetadata.GetDefaultSource: string;
begin
  Result := FDefaultSource;
end;

procedure TFirebirdColumnMetadata.SetDefaultSource(const AValue: string);
begin
  FDefaultSource := Trim(AValue);
end;

function TFirebirdColumnMetadata.GetDescription: string;
begin
  Result := FDescription;
end;

procedure TFirebirdColumnMetadata.SetDescription(const AValue: string);
begin
  FDescription := Trim(AValue);
end;

function TFirebirdColumnMetadata.GetFieldPosition: SmallInt;
begin
  Result := FFieldPosition;
end;

procedure TFirebirdColumnMetadata.SetFieldPosition(AValue: SmallInt);
begin
  FFieldPosition := AValue;
end;

function TFirebirdColumnMetadata.GetFirebirdSQLTypeDesc: string;
begin
  Result := FFirebirdSQLTypeDesc;
end;

procedure TFirebirdColumnMetadata.SetFirebirdSQLTypeDesc(const AValue: string);
begin
  FFirebirdSQLTypeDesc := Trim(AValue);
end;

function TFirebirdColumnMetadata.GetPascalType: string;
begin
  Result := FPascalType;
end;

procedure TFirebirdColumnMetadata.SetPascalType(const AValue: string);
begin
  FPascalType := Trim(AValue);
end;

{ TFirebirdTableMetadata }

constructor TFirebirdTableMetadata.Create(const ARelationName: string;
  ARelationKind: TFirebirdRelationKind);
begin
  inherited Create;
  FRelationName := Trim(ARelationName);
  FRelationKind := ARelationKind;
  FColumns := TInterfaceList.Create;
end;

destructor TFirebirdTableMetadata.Destroy;
begin
  FColumns.Free;
  inherited Destroy;
end;

function TFirebirdTableMetadata.GetRelationName: string;
begin
  Result := FRelationName;
end;

procedure TFirebirdTableMetadata.SetRelationName(const AValue: string);
begin
  FRelationName := Trim(AValue);
end;

function TFirebirdTableMetadata.GetRelationKind: TFirebirdRelationKind;
begin
  Result := FRelationKind;
end;

procedure TFirebirdTableMetadata.SetRelationKind(AValue: TFirebirdRelationKind);
begin
  FRelationKind := AValue;
end;

function TFirebirdTableMetadata.GetDescription: string;
begin
  Result := FDescription;
end;

procedure TFirebirdTableMetadata.SetDescription(const AValue: string);
begin
  FDescription := Trim(AValue);
end;

function TFirebirdTableMetadata.GetPrimaryKeyConstraintName: string;
begin
  Result := FPrimaryKeyConstraintName;
end;

procedure TFirebirdTableMetadata.SetPrimaryKeyConstraintName(const AValue: string);
begin
  FPrimaryKeyConstraintName := Trim(AValue);
end;

function TFirebirdTableMetadata.GetColumnCount: Integer;
begin
  Result := FColumns.Count;
end;

function TFirebirdTableMetadata.GetColumn(AIndex: Integer): IFirebirdColumnMetadata;
begin
  Result := FColumns[AIndex] as IFirebirdColumnMetadata;
end;

function TFirebirdTableMetadata.AddColumn: IFirebirdColumnMetadata;
begin
  Result := TFirebirdColumnMetadata.Create;
  FColumns.Add(Result);
end;

function TFirebirdTableMetadata.FindColumn(const AColumnName: string): IFirebirdColumnMetadata;
var
  I: Integer;
  LCol: IFirebirdColumnMetadata;
begin
  Result := nil;
  for I := 0 to FColumns.Count - 1 do
  begin
    LCol := GetColumn(I);
    if SameText(LCol.ColumnName, AColumnName) then
      Exit(LCol);
  end;
end;

procedure TFirebirdTableMetadata.ClearColumns;
begin
  FColumns.Clear;
end;

end.
