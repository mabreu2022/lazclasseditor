{******************************************************************************
  LazClassArchitect - Lazarus IDE Extension for Visual Class Design &
  Firebird 5.0 Reverse Engineering (DB-to-Class / DAO Generator)

  Unit: uLazClassArchitect.Contracts.pas
  Layer: Contracts (Zero circular dependencies, independent of LCL and IDEIntf)
******************************************************************************}
unit uLazClassArchitect.Contracts;

{$mode objfpc}{$H+}
{$modeswitch advancedrecords}

interface

uses
  Classes, SysUtils;

type
  TMemberVisibility = (mvPrivate, mvProtected, mvPublic, mvPublished);
  TMethodKind = (mkProcedure, mkFunction, mkConstructor, mkDestructor);
  TMethodBinding = (mbVirtual, mbDynamic, mbOverride, mbAbstract, mbReintroduce, mbOverload);
  TMethodBindings = set of TMethodBinding;
  TParamModifier = (pmValue, pmConst, pmVar, pmOut, pmConstRef);
  TPropertyAccessKind = (pakNone, pakField, pakMethod);
  TClassEntityKind = (cekClass, cekInterface);

  TFirebirdRelationKind = (frkTable, frkView);
  TFirebirdIdentityKind = (fikNone, fikAlways, fikByDefault);

  TCodeInjectionMode = (cimInjectIntoActiveUnit, cimReplaceActiveUnit, cimCreateNewProjectUnit);

  { TFirebirdConnectionParams }
  TFirebirdConnectionParams = record
    ProfileName: string;
    Host: string;
    Port: Integer;
    DatabasePath: string;
    UserName: string;
    Password: string;
    CharSet: string;
    RoleName: string;
    ClientLibraryPath: string;
    Dialect: Integer;
    class function Default: TFirebirdConnectionParams; static;
  end;

  { TPascalCodeGenOptions }
  TPascalCodeGenOptions = record
    TargetUnitName: string;
    ClassPrefix: string;
    InterfacePrefix: string;
    FieldPrefix: string;
    BaseClassName: string;
    UsePascalCase: Boolean;
    SingularizeTableNames: Boolean;
    GenerateEntityClass: Boolean;
    GenerateConstructorDestructor: Boolean;
    GenerateClearMethod: Boolean;
    GenerateAssignMethod: Boolean;
    GenerateORMComments: Boolean;
    GenerateORMAttributes: Boolean;
    GenerateDAOInterface: Boolean;
    GenerateDAOClass: Boolean;
    UsePublishedProperties: Boolean;
    IndentSpaces: Integer;
    class function Default: TPascalCodeGenOptions; static;
  end;

  IParameterModel = interface;
  IFieldModel = interface;
  IPropertyModel = interface;
  IMethodModel = interface;
  IClassModel = interface;
  IFirebirdColumnMetadata = interface;
  IFirebirdTableMetadata = interface;

  TClassModelArray = array of IClassModel;
  TFirebirdTableMetadataArray = array of IFirebirdTableMetadata;

  { IParameterModel }
  IParameterModel = interface
    ['{7D82C110-1A4E-4B19-9E51-2D384F1E0001}']
    function GetName: string;
    procedure SetName(const AValue: string);
    function GetDataType: string;
    procedure SetDataType(const AValue: string);
    function GetModifier: TParamModifier;
    procedure SetModifier(AValue: TParamModifier);
    function GetDefaultValue: string;
    procedure SetDefaultValue(const AValue: string);
    function FormatPascalSignature: string;

    property Name: string read GetName write SetName;
    property DataType: string read GetDataType write SetDataType;
    property Modifier: TParamModifier read GetModifier write SetModifier;
    property DefaultValue: string read GetDefaultValue write SetDefaultValue;
  end;

  { IFieldModel }
  IFieldModel = interface
    ['{7D82C110-1A4E-4B19-9E51-2D384F1E0002}']
    function GetName: string;
    procedure SetName(const AValue: string);
    function GetDataType: string;
    procedure SetDataType(const AValue: string);
    function GetVisibility: TMemberVisibility;
    procedure SetVisibility(AValue: TMemberVisibility);
    function GetComment: string;
    procedure SetComment(const AValue: string);

    property Name: string read GetName write SetName;
    property DataType: string read GetDataType write SetDataType;
    property Visibility: TMemberVisibility read GetVisibility write SetVisibility;
    property Comment: string read GetComment write SetComment;
  end;

  { IPropertyModel }
  IPropertyModel = interface
    ['{7D82C110-1A4E-4B19-9E51-2D384F1E0003}']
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

    property Name: string read GetName write SetName;
    property DataType: string read GetDataType write SetDataType;
    property Visibility: TMemberVisibility read GetVisibility write SetVisibility;
    property ReadKind: TPropertyAccessKind read GetReadKind write SetReadKind;
    property WriteKind: TPropertyAccessKind read GetWriteKind write SetWriteKind;
    property ReadMemberName: string read GetReadMemberName write SetReadMemberName;
    property WriteMemberName: string read GetWriteMemberName write SetWriteMemberName;
    property ColumnName: string read GetColumnName write SetColumnName;
    property IsPrimaryKey: Boolean read GetIsPrimaryKey write SetIsPrimaryKey;
    property IsForeignKey: Boolean read GetIsForeignKey write SetIsForeignKey;
    property ForeignTableName: string read GetForeignTableName write SetForeignTableName;
    property ForeignColumnName: string read GetForeignColumnName write SetForeignColumnName;
    property IsIdentity: Boolean read GetIsIdentity write SetIsIdentity;
    property IsNullable: Boolean read GetIsNullable write SetIsNullable;
    property MaxLength: Integer read GetMaxLength write SetMaxLength;
    property Precision: Integer read GetPrecision write SetPrecision;
    property Scale: Integer read GetScale write SetScale;
    property Comment: string read GetComment write SetComment;
  end;

  { IMethodModel }
  IMethodModel = interface
    ['{7D82C110-1A4E-4B19-9E51-2D384F1E0004}']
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

    property Name: string read GetName write SetName;
    property Kind: TMethodKind read GetKind write SetKind;
    property ReturnType: string read GetReturnType write SetReturnType;
    property Visibility: TMemberVisibility read GetVisibility write SetVisibility;
    property Bindings: TMethodBindings read GetBindings write SetBindings;
    property IsClassMethod: Boolean read GetIsClassMethod write SetIsClassMethod;
    property Comment: string read GetComment write SetComment;
    property BodyLines: TStrings read GetBodyLines;
    property ParameterCount: Integer read GetParameterCount;
    property Parameters[AIndex: Integer]: IParameterModel read GetParameter;
  end;

  { IClassModel }
  IClassModel = interface
    ['{7D82C110-1A4E-4B19-9E51-2D384F1E0005}']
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
    function AddField(const AName, ADataType: string; AVisibility: TMemberVisibility = mvPrivate): IFieldModel;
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

    property Name: string read GetName write SetName;
    property EntityKind: TClassEntityKind read GetEntityKind write SetEntityKind;
    property AncestorName: string read GetAncestorName write SetAncestorName;
    property InterfaceGUID: string read GetInterfaceGUID write SetInterfaceGUID;
    property UnitName: string read GetUnitName write SetUnitName;
    property SourceTableName: string read GetSourceTableName write SetSourceTableName;
    property Comment: string read GetComment write SetComment;
    property ImplementedInterfaces: TStrings read GetImplementedInterfaces;
    property ExtraUsesInterface: TStrings read GetExtraUsesInterface;
    property ExtraUsesImplementation: TStrings read GetExtraUsesImplementation;

    property FieldCount: Integer read GetFieldCount;
    property Fields[AIndex: Integer]: IFieldModel read GetField;
    property PropertyCount: Integer read GetPropertyCount;
    property Properties[AIndex: Integer]: IPropertyModel read GetProperty;
    property MethodCount: Integer read GetMethodCount;
    property Methods[AIndex: Integer]: IMethodModel read GetMethod;
  end;

  { IFirebirdColumnMetadata }
  IFirebirdColumnMetadata = interface
    ['{7D82C110-1A4E-4B19-9E51-2D384F1E0006}']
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

    property ColumnName: string read GetColumnName write SetColumnName;
    property DomainName: string read GetDomainName write SetDomainName;
    property FieldType: SmallInt read GetFieldType write SetFieldType;
    property FieldSubType: SmallInt read GetFieldSubType write SetFieldSubType;
    property FieldLength: Integer read GetFieldLength write SetFieldLength;
    property CharacterLength: Integer read GetCharacterLength write SetCharacterLength;
    property FieldPrecision: SmallInt read GetFieldPrecision write SetFieldPrecision;
    property FieldScale: SmallInt read GetFieldScale write SetFieldScale;
    property CharacterSetName: string read GetCharacterSetName write SetCharacterSetName;
    property IsNullable: Boolean read GetIsNullable write SetIsNullable;
    property IsPrimaryKey: Boolean read GetIsPrimaryKey write SetIsPrimaryKey;
    property IsForeignKey: Boolean read GetIsForeignKey write SetIsForeignKey;
    property ForeignTableName: string read GetForeignTableName write SetForeignTableName;
    property ForeignColumnName: string read GetForeignColumnName write SetForeignColumnName;
    property IsComputed: Boolean read GetIsComputed write SetIsComputed;
    property IdentityKind: TFirebirdIdentityKind read GetIdentityKind write SetIdentityKind;
    property DefaultSource: string read GetDefaultSource write SetDefaultSource;
    property Description: string read GetDescription write SetDescription;
    property FieldPosition: SmallInt read GetFieldPosition write SetFieldPosition;
    property FirebirdSQLTypeDesc: string read GetFirebirdSQLTypeDesc write SetFirebirdSQLTypeDesc;
    property PascalType: string read GetPascalType write SetPascalType;
  end;

  { IFirebirdTableMetadata }
  IFirebirdTableMetadata = interface
    ['{7D82C110-1A4E-4B19-9E51-2D384F1E0007}']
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

    property RelationName: string read GetRelationName write SetRelationName;
    property RelationKind: TFirebirdRelationKind read GetRelationKind write SetRelationKind;
    property Description: string read GetDescription write SetDescription;
    property PrimaryKeyConstraintName: string read GetPrimaryKeyConstraintName write SetPrimaryKeyConstraintName;
    property ColumnCount: Integer read GetColumnCount;
    property Columns[AIndex: Integer]: IFirebirdColumnMetadata read GetColumn;
  end;

  { IFirebirdMetadataReader }
  IFirebirdMetadataReader = interface
    ['{7D82C110-1A4E-4B19-9E51-2D384F1E0008}']
    procedure Configure(const AParams: TFirebirdConnectionParams);
    function GetConnectionParams: TFirebirdConnectionParams;
    function TestConnection(out AServerVersion, AErrorMessage: string): Boolean;
    function ListRelations(AIncludeViews: Boolean = True): TFirebirdTableMetadataArray;
    function LoadRelationMetadata(const ARelationName: string): IFirebirdTableMetadata;
    function BuildClassModelFromRelation(const ARelation: IFirebirdTableMetadata;
      const AOptions: TPascalCodeGenOptions): IClassModel;
  end;

  { IPascalCodeGenerator }
  IPascalCodeGenerator = interface
    ['{7D82C110-1A4E-4B19-9E51-2D384F1E0009}']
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

  { IIDECodeInspector }
  IIDECodeInspector = interface
    ['{7D82C110-1A4E-4B19-9E51-2D384F1E000A}']
    function HasActiveSourceEditor: Boolean;
    function GetActiveUnitFileName: string;
    function GetActiveUnitName: string;
    function InspectActiveUnitClasses(out AClasses: TClassModelArray;
      out AErrorMessage: string): Boolean;
    function InspectSourceClasses(const ASourceText, AUnitName: string;
      out AClasses: TClassModelArray; out AErrorMessage: string): Boolean;
  end;

  { IIDECodeInjector }
  IIDECodeInjector = interface
    ['{7D82C110-1A4E-4B19-9E51-2D384F1E000B}']
    function InjectClassIntoActiveUnit(const AModel: IClassModel;
      const AGenerator: IPascalCodeGenerator;
      const AOptions: TPascalCodeGenOptions;
      out AErrorMessage: string): Boolean;
    function ReplaceActiveEditorSource(const AUnitSource: string;
      out AErrorMessage: string): Boolean;
    function CreateAndAddUnitToActiveProject(const ATargetFileName, AUnitSource: string;
      AOpenInEditor: Boolean; out AErrorMessage: string): Boolean;
  end;

function VisibilityToPascalKeyword(AVisibility: TMemberVisibility): string;
function MethodKindToPascalKeyword(AKind: TMethodKind): string;
function ParamModifierToPascalKeyword(AModifier: TParamModifier): string;

implementation

{ TFirebirdConnectionParams }

class function TFirebirdConnectionParams.Default: TFirebirdConnectionParams;
begin
  Result.ProfileName := 'Local Firebird 5.0';
  Result.Host := 'localhost';
  Result.Port := 3050;
  Result.DatabasePath := '';
  Result.UserName := 'SYSDBA';
  Result.Password := 'masterkey';
  Result.CharSet := 'UTF8';
  Result.RoleName := '';
  Result.ClientLibraryPath := '';
  Result.Dialect := 3;
end;

{ TPascalCodeGenOptions }

class function TPascalCodeGenOptions.Default: TPascalCodeGenOptions;
begin
  Result.TargetUnitName := 'uGeneratedEntities';
  Result.ClassPrefix := 'T';
  Result.InterfacePrefix := 'I';
  Result.FieldPrefix := 'F';
  Result.BaseClassName := 'TObject';
  Result.UsePascalCase := True;
  Result.SingularizeTableNames := True;
  Result.GenerateEntityClass := True;
  Result.GenerateConstructorDestructor := True;
  Result.GenerateClearMethod := True;
  Result.GenerateAssignMethod := True;
  Result.GenerateORMComments := True;
  Result.GenerateORMAttributes := False;
  Result.GenerateDAOInterface := True;
  Result.GenerateDAOClass := True;
  Result.UsePublishedProperties := False;
  Result.IndentSpaces := 2;
end;

function VisibilityToPascalKeyword(AVisibility: TMemberVisibility): string;
begin
  case AVisibility of
    mvPrivate:   Result := 'private';
    mvProtected: Result := 'protected';
    mvPublic:    Result := 'public';
    mvPublished: Result := 'published';
  end;
end;

function MethodKindToPascalKeyword(AKind: TMethodKind): string;
begin
  case AKind of
    mkProcedure:   Result := 'procedure';
    mkFunction:    Result := 'function';
    mkConstructor: Result := 'constructor';
    mkDestructor:  Result := 'destructor';
  end;
end;

function ParamModifierToPascalKeyword(AModifier: TParamModifier): string;
begin
  case AModifier of
    pmValue:    Result := '';
    pmConst:    Result := 'const';
    pmVar:      Result := 'var';
    pmOut:      Result := 'out';
    pmConstRef: Result := 'constref';
  end;
end;

end.
