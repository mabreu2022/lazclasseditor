{******************************************************************************
  LazClassArchitect - Lazarus IDE Extension for Visual Class Design &
  Firebird 5.0 Reverse Engineering (DB-to-Class / DAO Generator)

  Unit: ufrmLazClassArchitect.pas
  Layer: UI (Dockable / Non-Modal Visual Class Designer & Firebird 5.0 Importer)
******************************************************************************}
unit ufrmLazClassArchitect;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, Forms, Controls, Graphics, Dialogs, ComCtrls, ExtCtrls,
  StdCtrls, CheckLst, Clipbrd, IniFiles,
  // LazUtils / IDEIntf
  LazFileUtils, LazIDEIntf,
  // LazClassArchitect
  uLazClassArchitect.Contracts,
  uLazClassArchitect.Models,
  uLazClassArchitect.FirebirdReader,
  uLazClassArchitect.PascalGen,
  uLazClassArchitect.CodeInspector,
  uLazClassArchitect.IDEInjector;

const
  LAZ_CLASS_ARCHITECT_FORM_NAME = 'frmLazClassArchitect';

type
  { TfrmLazClassArchitect }
  TfrmLazClassArchitect = class(TForm)
    pgcMain: TPageControl;
    tsClassDesigner: TTabSheet;
    tsFirebirdImport: TTabSheet;
    tsPreviewAndOptions: TTabSheet;

    // Top bar on Tab 1 (Class Designer)
    pnlClassHeader: TPanel;
    lblActiveUnitClasses: TLabel;
    cmbExistingClasses: TComboBox;
    btnInspectActiveUnit: TButton;
    btnNewClassModel: TButton;
    lblClassName: TLabel;
    edtClassName: TEdit;
    lblEntityKind: TLabel;
    cmbEntityKind: TComboBox;
    lblAncestor: TLabel;
    edtAncestorName: TEdit;
    lblInterfaces: TLabel;
    edtImplementedInterfaces: TEdit;

    // Properties & Fields Group on Tab 1
    pnlDesignerBody: TPanel;
    grpProperties: TGroupBox;
    lvProperties: TListView;
    pnlPropEditor: TPanel;
    lblPropName: TLabel;
    edtPropName: TEdit;
    lblPropType: TLabel;
    cmbPropType: TComboBox;
    lblPropVis: TLabel;
    cmbPropVisibility: TComboBox;
    lblPropRead: TLabel;
    cmbPropReadKind: TComboBox;
    lblPropWrite: TLabel;
    cmbPropWriteKind: TComboBox;
    btnAddUpdateProp: TButton;
    btnDeleteProp: TButton;

    splDesigner: TSplitter;

    // Methods Group on Tab 1
    grpMethods: TGroupBox;
    lvMethods: TListView;
    pnlMethodEditor: TPanel;
    lblMethodName: TLabel;
    edtMethodName: TEdit;
    lblMethodKind: TLabel;
    cmbMethodKind: TComboBox;
    lblMethodReturn: TLabel;
    cmbMethodReturnType: TComboBox;
    lblMethodVis: TLabel;
    cmbMethodVisibility: TComboBox;
    lblMethodBinding: TLabel;
    cmbMethodBinding: TComboBox;
    lblMethodParams: TLabel;
    edtMethodParams: TEdit;
    btnAddUpdateMethod: TButton;
    btnDeleteMethod: TButton;

    // Tab 2 (Firebird 5.0 Import)
    pnlFBConnection: TPanel;
    grpFBConnParams: TGroupBox;
    lblFBHost: TLabel;
    edtFBHost: TEdit;
    lblFBPort: TLabel;
    edtFBPort: TEdit;
    lblFBDatabase: TLabel;
    edtFBDatabase: TEdit;
    btnBrowseDatabase: TButton;
    lblFBUser: TLabel;
    edtFBUser: TEdit;
    lblFBPassword: TLabel;
    edtFBPassword: TEdit;
    lblFBCharSet: TLabel;
    cmbFBCharSet: TComboBox;
    lblFBRole: TLabel;
    edtFBRole: TEdit;
    lblFBClientLib: TLabel;
    edtFBClientLib: TEdit;
    btnBrowseClientLib: TButton;
    chkIncludeViews: TCheckBox;
    btnTestFBConn: TButton;
    btnListFBRelations: TButton;
    lblFBConnStatus: TLabel;

    splFirebird: TSplitter;

    pnlFBRelationsContainer: TPanel;
    grpFBRelations: TGroupBox;
    clbRelations: TCheckListBox;
    pnlFBRelButtons: TPanel;
    btnSelectAllRelations: TButton;
    btnUnselectAllRelations: TButton;
    btnLoadRelationToDesigner: TButton;
    btnGenerateSelectedRelations: TButton;

    splFBCols: TSplitter;

    grpFBColumns: TGroupBox;
    lvFBColumns: TListView;

    // Tab 3 (Preview & Options)
    pnlGenOptions: TPanel;
    grpCodeGenOptions: TGroupBox;
    lblTargetUnitName: TLabel;
    edtTargetUnitName: TEdit;
    lblClassPrefix: TLabel;
    edtClassPrefix: TEdit;
    lblIntfPrefix: TLabel;
    edtInterfacePrefix: TEdit;
    lblFieldPrefix: TLabel;
    edtFieldPrefix: TEdit;
    lblBaseClass: TLabel;
    edtBaseClassName: TEdit;
    chkUsePascalCase: TCheckBox;
    chkSingularizeNames: TCheckBox;
    chkGenConstructorDestructor: TCheckBox;
    chkGenClearMethod: TCheckBox;
    chkGenAssignMethod: TCheckBox;
    chkGenORMComments: TCheckBox;
    chkGenORMAttributes: TCheckBox;
    chkGenDAOInterface: TCheckBox;
    chkGenDAOClass: TCheckBox;
    chkPublishedProperties: TCheckBox;
    btnRefreshPreview: TButton;
    btnCopyPreview: TButton;

    grpPascalPreview: TGroupBox;
    mmoPascalPreview: TMemo;

    // Bottom Action Bar
    pnlBottomActions: TPanel;
    lblStatusInfo: TLabel;
    btnInjectIntoActiveUnit: TButton;
    btnReplaceActiveUnit: TButton;
    btnCreateNewProjectUnit: TButton;
    btnCloseWindow: TButton;

    dlgOpenFDB: TOpenDialog;
    dlgOpenClientLib: TOpenDialog;
    dlgSaveUnit: TSaveDialog;

    procedure FormCreate(Sender: TObject);
    procedure FormDestroy(Sender: TObject);
    procedure FormClose(Sender: TObject; var CloseAction: TCloseAction);
    procedure pgcMainChange(Sender: TObject);

    // Tab 1 handlers
    procedure btnInspectActiveUnitClick(Sender: TObject);
    procedure btnNewClassModelClick(Sender: TObject);
    procedure cmbExistingClassesSelect(Sender: TObject);
    procedure edtClassHeaderChange(Sender: TObject);
    procedure lvPropertiesSelectItem(Sender: TObject; Item: TListItem; Selected: Boolean);
    procedure btnAddUpdatePropClick(Sender: TObject);
    procedure btnDeletePropClick(Sender: TObject);
    procedure lvMethodsSelectItem(Sender: TObject; Item: TListItem; Selected: Boolean);
    procedure btnAddUpdateMethodClick(Sender: TObject);
    procedure btnDeleteMethodClick(Sender: TObject);

    // Tab 2 handlers
    procedure btnBrowseDatabaseClick(Sender: TObject);
    procedure btnBrowseClientLibClick(Sender: TObject);
    procedure btnTestFBConnClick(Sender: TObject);
    procedure btnListFBRelationsClick(Sender: TObject);
    procedure clbRelationsClick(Sender: TObject);
    procedure btnSelectAllRelationsClick(Sender: TObject);
    procedure btnUnselectAllRelationsClick(Sender: TObject);
    procedure btnLoadRelationToDesignerClick(Sender: TObject);
    procedure btnGenerateSelectedRelationsClick(Sender: TObject);

    // Tab 3 & Bottom Bar handlers
    procedure CodeGenOptionChange(Sender: TObject);
    procedure btnRefreshPreviewClick(Sender: TObject);
    procedure btnCopyPreviewClick(Sender: TObject);
    procedure btnInjectIntoActiveUnitClick(Sender: TObject);
    procedure btnReplaceActiveUnitClick(Sender: TObject);
    procedure btnCreateNewProjectUnitClick(Sender: TObject);
    procedure btnCloseWindowClick(Sender: TObject);
  private
    FCurrentModel: IClassModel;
    FInspectedClasses: TClassModelArray;
    FLoadedRelations: TFirebirdTableMetadataArray;
    FBatchModels: TClassModelArray;
    FBatchRelations: TFirebirdTableMetadataArray;
    FPreviewIsBatchDB: Boolean;
    FUpdatingUI: Boolean;

    FMetadataReader: IFirebirdMetadataReader;
    FCodeGenerator: IPascalCodeGenerator;
    FCodeInspector: IIDECodeInspector;
    FCodeInjector: IIDECodeInjector;

    function GetConfigFilePath: string;
    procedure LoadSettingsFromDisk;
    procedure SaveSettingsToDisk;

    function ReadConnectionParamsFromUI: TFirebirdConnectionParams;
    function ReadCodeGenOptionsFromUI: TPascalCodeGenOptions;
    procedure SyncCurrentModelFromHeaderUI;
    procedure PopulateDesignerUIFromModel(const AModel: IClassModel);
    procedure RefreshPropertiesListView;
    procedure RefreshMethodsListView;
    procedure ParseRawParametersIntoMethod(const ARawParams: string; const AMethod: IMethodModel);
    function FormatMethodParametersInline(const AMethod: IMethodModel): string;
    procedure UpdateLivePascalPreview;
    procedure SetStatusMessage(const AMessage: string);
  public
  end;

var
  frmLazClassArchitect: TfrmLazClassArchitect = nil;

implementation

{$R *.lfm}

{ TfrmLazClassArchitect }

procedure TfrmLazClassArchitect.FormCreate(Sender: TObject);
begin
  FUpdatingUI := False;
  FPreviewIsBatchDB := False;

  FMetadataReader := TFirebirdMetadataReader.Create;
  FCodeGenerator := TPascalCodeGenerator.Create;
  FCodeInspector := TIDECodeInspector.Create;
  FCodeInjector := TIDECodeInjector.Create;

  FCurrentModel := TClassModel.Create('TCliente', 'TObject', cekClass);
  FCurrentModel.AddProperty('Id', 'Int64', mvPublic, pakField, pakField).IsPrimaryKey := True;
  FCurrentModel.AddProperty('Nome', 'string', mvPublic, pakField, pakField);
  FCurrentModel.AddProperty('Ativo', 'Boolean', mvPublic, pakField, pakField);
  FCurrentModel.SynchronizeBackingFieldsAndAccessors('F');

  LoadSettingsFromDisk;
  PopulateDesignerUIFromModel(FCurrentModel);
  UpdateLivePascalPreview;
end;

procedure TfrmLazClassArchitect.FormDestroy(Sender: TObject);
begin
  SaveSettingsToDisk;
  if frmLazClassArchitect = Self then
    frmLazClassArchitect := nil;
end;

procedure TfrmLazClassArchitect.FormClose(Sender: TObject;
  var CloseAction: TCloseAction);
begin
  SaveSettingsToDisk;
  CloseAction := caHide;
end;

procedure TfrmLazClassArchitect.pgcMainChange(Sender: TObject);
begin
  if pgcMain.ActivePage = tsPreviewAndOptions then
    UpdateLivePascalPreview;
end;

function TfrmLazClassArchitect.GetConfigFilePath: string;
var
  LConfigDir: string;
begin
  if LazarusIDE <> nil then
    LConfigDir := LazarusIDE.GetPrimaryConfigPath
  else
    LConfigDir := GetAppConfigDir(False);

  if (LConfigDir <> '') and (not DirectoryExists(LConfigDir)) then
    ForceDirectories(LConfigDir);
  Result := AppendPathDelim(LConfigDir) + 'lazclassarchitect.ini';
end;

procedure TfrmLazClassArchitect.LoadSettingsFromDisk;
var
  LIni: TIniFile;
  LCfgFile: string;
begin
  LCfgFile := GetConfigFilePath;
  if not FileExists(LCfgFile) then
    Exit;

  FUpdatingUI := True;
  try
    LIni := TIniFile.Create(LCfgFile);
    try
      edtFBHost.Text := LIni.ReadString('Firebird', 'Host', 'localhost');
      edtFBPort.Text := IntToStr(LIni.ReadInteger('Firebird', 'Port', 3050));
      edtFBDatabase.Text := LIni.ReadString('Firebird', 'DatabasePath', '');
      edtFBUser.Text := LIni.ReadString('Firebird', 'UserName', 'SYSDBA');
      edtFBPassword.Text := LIni.ReadString('Firebird', 'Password', 'masterkey');
      cmbFBCharSet.Text := LIni.ReadString('Firebird', 'CharSet', 'UTF8');
      edtFBRole.Text := LIni.ReadString('Firebird', 'RoleName', '');
      edtFBClientLib.Text := LIni.ReadString('Firebird', 'ClientLibraryPath', '');
      chkIncludeViews.Checked := LIni.ReadBool('Firebird', 'IncludeViews', True);

      edtTargetUnitName.Text := LIni.ReadString('Generator', 'TargetUnitName', 'uGeneratedEntities');
      edtClassPrefix.Text := LIni.ReadString('Generator', 'ClassPrefix', 'T');
      edtInterfacePrefix.Text := LIni.ReadString('Generator', 'InterfacePrefix', 'I');
      edtFieldPrefix.Text := LIni.ReadString('Generator', 'FieldPrefix', 'F');
      edtBaseClassName.Text := LIni.ReadString('Generator', 'BaseClassName', 'TObject');
      chkUsePascalCase.Checked := LIni.ReadBool('Generator', 'UsePascalCase', True);
      chkSingularizeNames.Checked := LIni.ReadBool('Generator', 'SingularizeTableNames', True);
      chkGenConstructorDestructor.Checked := LIni.ReadBool('Generator', 'GenerateConstructorDestructor', True);
      chkGenClearMethod.Checked := LIni.ReadBool('Generator', 'GenerateClearMethod', True);
      chkGenAssignMethod.Checked := LIni.ReadBool('Generator', 'GenerateAssignMethod', True);
      chkGenORMComments.Checked := LIni.ReadBool('Generator', 'GenerateORMComments', True);
      chkGenORMAttributes.Checked := LIni.ReadBool('Generator', 'GenerateORMAttributes', False);
      chkGenDAOInterface.Checked := LIni.ReadBool('Generator', 'GenerateDAOInterface', True);
      chkGenDAOClass.Checked := LIni.ReadBool('Generator', 'GenerateDAOClass', True);
      chkPublishedProperties.Checked := LIni.ReadBool('Generator', 'UsePublishedProperties', False);
    finally
      LIni.Free;
    end;
  finally
    FUpdatingUI := False;
  end;
end;

procedure TfrmLazClassArchitect.SaveSettingsToDisk;
var
  LIni: TIniFile;
begin
  try
    LIni := TIniFile.Create(GetConfigFilePath);
    try
      LIni.WriteString('Firebird', 'Host', Trim(edtFBHost.Text));
      LIni.WriteInteger('Firebird', 'Port', StrToIntDef(Trim(edtFBPort.Text), 3050));
      LIni.WriteString('Firebird', 'DatabasePath', Trim(edtFBDatabase.Text));
      LIni.WriteString('Firebird', 'UserName', Trim(edtFBUser.Text));
      LIni.WriteString('Firebird', 'Password', edtFBPassword.Text);
      LIni.WriteString('Firebird', 'CharSet', Trim(cmbFBCharSet.Text));
      LIni.WriteString('Firebird', 'RoleName', Trim(edtFBRole.Text));
      LIni.WriteString('Firebird', 'ClientLibraryPath', Trim(edtFBClientLib.Text));
      LIni.WriteBool('Firebird', 'IncludeViews', chkIncludeViews.Checked);

      LIni.WriteString('Generator', 'TargetUnitName', Trim(edtTargetUnitName.Text));
      LIni.WriteString('Generator', 'ClassPrefix', Trim(edtClassPrefix.Text));
      LIni.WriteString('Generator', 'InterfacePrefix', Trim(edtInterfacePrefix.Text));
      LIni.WriteString('Generator', 'FieldPrefix', Trim(edtFieldPrefix.Text));
      LIni.WriteString('Generator', 'BaseClassName', Trim(edtBaseClassName.Text));
      LIni.WriteBool('Generator', 'UsePascalCase', chkUsePascalCase.Checked);
      LIni.WriteBool('Generator', 'SingularizeTableNames', chkSingularizeNames.Checked);
      LIni.WriteBool('Generator', 'GenerateConstructorDestructor', chkGenConstructorDestructor.Checked);
      LIni.WriteBool('Generator', 'GenerateClearMethod', chkGenClearMethod.Checked);
      LIni.WriteBool('Generator', 'GenerateAssignMethod', chkGenAssignMethod.Checked);
      LIni.WriteBool('Generator', 'GenerateORMComments', chkGenORMComments.Checked);
      LIni.WriteBool('Generator', 'GenerateORMAttributes', chkGenORMAttributes.Checked);
      LIni.WriteBool('Generator', 'GenerateDAOInterface', chkGenDAOInterface.Checked);
      LIni.WriteBool('Generator', 'GenerateDAOClass', chkGenDAOClass.Checked);
      LIni.WriteBool('Generator', 'UsePublishedProperties', chkPublishedProperties.Checked);
    finally
      LIni.Free;
    end;
  except
    // Ignore disk write errors on IDE shutdown
  end;
end;

function TfrmLazClassArchitect.ReadConnectionParamsFromUI: TFirebirdConnectionParams;
begin
  Result := TFirebirdConnectionParams.Default;
  Result.Host := Trim(edtFBHost.Text);
  Result.Port := StrToIntDef(Trim(edtFBPort.Text), 3050);
  Result.DatabasePath := Trim(edtFBDatabase.Text);
  Result.UserName := Trim(edtFBUser.Text);
  Result.Password := edtFBPassword.Text;
  Result.CharSet := Trim(cmbFBCharSet.Text);
  Result.RoleName := Trim(edtFBRole.Text);
  Result.ClientLibraryPath := Trim(edtFBClientLib.Text);
  Result.Dialect := 3;
end;

function TfrmLazClassArchitect.ReadCodeGenOptionsFromUI: TPascalCodeGenOptions;
begin
  Result := TPascalCodeGenOptions.Default;
  Result.TargetUnitName := Trim(edtTargetUnitName.Text);
  if Result.TargetUnitName = '' then
    Result.TargetUnitName := FCodeInspector.GetActiveUnitName;
  Result.ClassPrefix := Trim(edtClassPrefix.Text);
  Result.InterfacePrefix := Trim(edtInterfacePrefix.Text);
  Result.FieldPrefix := Trim(edtFieldPrefix.Text);
  Result.BaseClassName := Trim(edtBaseClassName.Text);
  Result.UsePascalCase := chkUsePascalCase.Checked;
  Result.SingularizeTableNames := chkSingularizeNames.Checked;
  Result.GenerateEntityClass := True;
  Result.GenerateConstructorDestructor := chkGenConstructorDestructor.Checked;
  Result.GenerateClearMethod := chkGenClearMethod.Checked;
  Result.GenerateAssignMethod := chkGenAssignMethod.Checked;
  Result.GenerateORMComments := chkGenORMComments.Checked;
  Result.GenerateORMAttributes := chkGenORMAttributes.Checked;
  Result.GenerateDAOInterface := chkGenDAOInterface.Checked;
  Result.GenerateDAOClass := chkGenDAOClass.Checked;
  Result.UsePublishedProperties := chkPublishedProperties.Checked;
  Result.IndentSpaces := 2;
end;

procedure TfrmLazClassArchitect.SyncCurrentModelFromHeaderUI;
var
  LParts: TStringList;
  I: Integer;
begin
  if FUpdatingUI or (FCurrentModel = nil) then
    Exit;

  FCurrentModel.Name := SanitizePascalIdentifier(Trim(edtClassName.Text));
  if cmbEntityKind.ItemIndex = 1 then
    FCurrentModel.EntityKind := cekInterface
  else
    FCurrentModel.EntityKind := cekClass;

  FCurrentModel.AncestorName := Trim(edtAncestorName.Text);
  FCurrentModel.ImplementedInterfaces.Clear;

  if FCurrentModel.EntityKind = cekInterface then
    FCurrentModel.InterfaceGUID := Trim(edtImplementedInterfaces.Text)
  else
  begin
    LParts := TStringList.Create;
    try
      LParts.Delimiter := ',';
      LParts.StrictDelimiter := True;
      LParts.DelimitedText := Trim(edtImplementedInterfaces.Text);
      for I := 0 to LParts.Count - 1 do
        if Trim(LParts[I]) <> '' then
          FCurrentModel.ImplementedInterfaces.Add(Trim(LParts[I]));
    finally
      LParts.Free;
    end;
  end;
  FCurrentModel.SynchronizeBackingFieldsAndAccessors(Trim(edtFieldPrefix.Text));
end;

procedure TfrmLazClassArchitect.PopulateDesignerUIFromModel(const AModel: IClassModel);
var
  I: Integer;
  LIntfs: string;
begin
  if AModel = nil then
    Exit;
  FUpdatingUI := True;
  try
    edtClassName.Text := AModel.Name;
    if AModel.EntityKind = cekInterface then
      cmbEntityKind.ItemIndex := 1
    else
      cmbEntityKind.ItemIndex := 0;
    edtAncestorName.Text := AModel.AncestorName;

    if AModel.EntityKind = cekInterface then
      edtImplementedInterfaces.Text := AModel.InterfaceGUID
    else
    begin
      LIntfs := '';
      for I := 0 to AModel.ImplementedInterfaces.Count - 1 do
      begin
        if I > 0 then
          LIntfs := LIntfs + ', ';
        LIntfs := LIntfs + AModel.ImplementedInterfaces[I];
      end;
      edtImplementedInterfaces.Text := LIntfs;
    end;

    RefreshPropertiesListView;
    RefreshMethodsListView;
  finally
    FUpdatingUI := False;
  end;
end;

procedure TfrmLazClassArchitect.RefreshPropertiesListView;
var
  I: Integer;
  LProp: IPropertyModel;
  LItem: TListItem;
  LReadStr, LWriteStr, LDBInfo: string;
begin
  lvProperties.Items.BeginUpdate;
  try
    lvProperties.Items.Clear;
    if FCurrentModel = nil then
      Exit;

    for I := 0 to FCurrentModel.PropertyCount - 1 do
    begin
      LProp := FCurrentModel.Properties[I];
      LItem := lvProperties.Items.Add;
      LItem.Caption := LProp.Name;
      LItem.SubItems.Add(LProp.DataType);
      LItem.SubItems.Add(VisibilityToPascalKeyword(LProp.Visibility));

      case LProp.ReadKind of
        pakNone:   LReadStr := '(nenhum)';
        pakField:  LReadStr := 'Field (' + LProp.ReadMemberName + ')';
        pakMethod: LReadStr := 'Getter (' + LProp.ReadMemberName + ')';
      end;
      LItem.SubItems.Add(LReadStr);

      case LProp.WriteKind of
        pakNone:   LWriteStr := 'Somente Leitura';
        pakField:  LWriteStr := 'Field (' + LProp.WriteMemberName + ')';
        pakMethod: LWriteStr := 'Setter (' + LProp.WriteMemberName + ')';
      end;
      LItem.SubItems.Add(LWriteStr);

      LDBInfo := LProp.ColumnName;
      if LProp.IsPrimaryKey then
        LDBInfo := LDBInfo + ' [PK]';
      if LProp.IsIdentity then
        LDBInfo := LDBInfo + ' [IDENTITY]';
      if LProp.IsForeignKey then
        LDBInfo := LDBInfo + ' [FK]';
      LItem.SubItems.Add(Trim(LDBInfo));
    end;
  finally
    lvProperties.Items.EndUpdate;
  end;
end;

function TfrmLazClassArchitect.FormatMethodParametersInline(const AMethod: IMethodModel): string;
var
  I: Integer;
begin
  Result := '';
  for I := 0 to AMethod.ParameterCount - 1 do
  begin
    if I > 0 then
      Result := Result + '; ';
    Result := Result + AMethod.Parameters[I].FormatPascalSignature;
  end;
end;

procedure TfrmLazClassArchitect.ParseRawParametersIntoMethod(const ARawParams: string;
  const AMethod: IMethodModel);
var
  LGroups: TStringList;
  I, LColonPos, LEqualPos: Integer;
  LSeg, LLeft, LRight, LDefVal, LParamName, LParamType: string;
  LMod: TParamModifier;
begin
  AMethod.ClearParameters;
  if Trim(ARawParams) = '' then
    Exit;

  LGroups := TStringList.Create;
  try
    LGroups.Delimiter := ';';
    LGroups.StrictDelimiter := True;
    LGroups.DelimitedText := Trim(ARawParams);
    for I := 0 to LGroups.Count - 1 do
    begin
      LSeg := Trim(LGroups[I]);
      if LSeg = '' then
        Continue;

      LDefVal := '';
      LEqualPos := Pos('=', LSeg);
      if LEqualPos > 0 then
      begin
        LDefVal := Trim(Copy(LSeg, LEqualPos + 1, MaxInt));
        LSeg := Trim(Copy(LSeg, 1, LEqualPos - 1));
      end;

      LColonPos := Pos(':', LSeg);
      if LColonPos > 0 then
      begin
        LLeft := Trim(Copy(LSeg, 1, LColonPos - 1));
        LRight := Trim(Copy(LSeg, LColonPos + 1, MaxInt));
      end
      else
      begin
        LLeft := LSeg;
        LRight := 'Variant';
      end;

      LMod := pmValue;
      if Pos('constref ', LowerCase(LLeft)) = 1 then
      begin
        LMod := pmConstRef;
        Delete(LLeft, 1, 9);
      end
      else if Pos('const ', LowerCase(LLeft)) = 1 then
      begin
        LMod := pmConst;
        Delete(LLeft, 1, 6);
      end
      else if Pos('var ', LowerCase(LLeft)) = 1 then
      begin
        LMod := pmVar;
        Delete(LLeft, 1, 4);
      end
      else if Pos('out ', LowerCase(LLeft)) = 1 then
      begin
        LMod := pmOut;
        Delete(LLeft, 1, 4);
      end;

      LParamName := SanitizePascalIdentifier(Trim(LLeft));
      LParamType := Trim(LRight);
      AMethod.AddParameter(LParamName, LParamType, LMod, LDefVal);
    end;
  finally
    LGroups.Free;
  end;
end;

procedure TfrmLazClassArchitect.RefreshMethodsListView;
var
  I: Integer;
  LMtd: IMethodModel;
  LItem: TListItem;
  LDirs: string;
begin
  lvMethods.Items.BeginUpdate;
  try
    lvMethods.Items.Clear;
    if FCurrentModel = nil then
      Exit;

    for I := 0 to FCurrentModel.MethodCount - 1 do
    begin
      LMtd := FCurrentModel.Methods[I];
      LItem := lvMethods.Items.Add;
      LItem.Caption := LMtd.Name;
      LItem.SubItems.Add(MethodKindToPascalKeyword(LMtd.Kind));
      LItem.SubItems.Add(LMtd.ReturnType);
      LItem.SubItems.Add(VisibilityToPascalKeyword(LMtd.Visibility));

      LDirs := '';
      if mbVirtual in LMtd.Bindings then LDirs := LDirs + 'virtual ';
      if mbOverride in LMtd.Bindings then LDirs := LDirs + 'override ';
      if mbAbstract in LMtd.Bindings then LDirs := LDirs + 'abstract ';
      if mbReintroduce in LMtd.Bindings then LDirs := LDirs + 'reintroduce ';
      if mbOverload in LMtd.Bindings then LDirs := LDirs + 'overload ';
      LItem.SubItems.Add(Trim(LDirs));
      LItem.SubItems.Add(FormatMethodParametersInline(LMtd));
    end;
  finally
    lvMethods.Items.EndUpdate;
  end;
end;

procedure TfrmLazClassArchitect.UpdateLivePascalPreview;
var
  LOpts: TPascalCodeGenOptions;
begin
  LOpts := ReadCodeGenOptionsFromUI;
  if FPreviewIsBatchDB and (Length(FBatchModels) > 0) then
  begin
    mmoPascalPreview.Lines.Text := FCodeGenerator.GenerateFullUnit(
      FBatchModels, FBatchRelations, LOpts);
  end
  else if FCurrentModel <> nil then
  begin
    SyncCurrentModelFromHeaderUI;
    mmoPascalPreview.Lines.Text := FCodeGenerator.GenerateSingleClassUnit(
      FCurrentModel, nil, LOpts);
  end;
end;

procedure TfrmLazClassArchitect.SetStatusMessage(const AMessage: string);
begin
  lblStatusInfo.Caption := AMessage;
end;

{ Tab 1 Handlers }

procedure TfrmLazClassArchitect.btnInspectActiveUnitClick(Sender: TObject);
var
  LErr: string;
  I: Integer;
begin
  cmbExistingClasses.Items.Clear;
  if not FCodeInspector.InspectActiveUnitClasses(FInspectedClasses, LErr) then
  begin
    MessageDlg('LazClassArchitect - CodeTools', LErr, mtWarning, [mbOK], 0);
    SetStatusMessage(LErr);
    Exit;
  end;

  if Length(FInspectedClasses) = 0 then
  begin
    SetStatusMessage('Nenhuma classe ou interface encontrada na seção interface da unit ativa.');
    MessageDlg('LazClassArchitect',
      'Nenhuma classe ou interface foi encontrada na unit ativa.', mtInformation, [mbOK], 0);
    Exit;
  end;

  for I := 0 to High(FInspectedClasses) do
    cmbExistingClasses.Items.Add(FInspectedClasses[I].Name);

  cmbExistingClasses.ItemIndex := 0;
  FCurrentModel := FInspectedClasses[0];
  FPreviewIsBatchDB := False;
  edtTargetUnitName.Text := FCodeInspector.GetActiveUnitName;
  PopulateDesignerUIFromModel(FCurrentModel);
  UpdateLivePascalPreview;
  SetStatusMessage(Format('%d classe(s)/interface(s) carregada(s) da unit "%s".',
    [Length(FInspectedClasses), FCodeInspector.GetActiveUnitName]));
end;

procedure TfrmLazClassArchitect.btnNewClassModelClick(Sender: TObject);
begin
  FCurrentModel := TClassModel.Create('TNovaEntidade', Trim(edtBaseClassName.Text), cekClass);
  FPreviewIsBatchDB := False;
  PopulateDesignerUIFromModel(FCurrentModel);
  UpdateLivePascalPreview;
  SetStatusMessage('Novo modelo de classe iniciado no Designer Visual.');
end;

procedure TfrmLazClassArchitect.cmbExistingClassesSelect(Sender: TObject);
var
  LIdx: Integer;
begin
  LIdx := cmbExistingClasses.ItemIndex;
  if (LIdx >= 0) and (LIdx <= High(FInspectedClasses)) then
  begin
    FCurrentModel := FInspectedClasses[LIdx];
    FPreviewIsBatchDB := False;
    PopulateDesignerUIFromModel(FCurrentModel);
    UpdateLivePascalPreview;
    SetStatusMessage('Classe selecionada: ' + FCurrentModel.Name);
  end;
end;

procedure TfrmLazClassArchitect.edtClassHeaderChange(Sender: TObject);
begin
  if FUpdatingUI then
    Exit;
  FPreviewIsBatchDB := False;
  SyncCurrentModelFromHeaderUI;
  UpdateLivePascalPreview;
end;

procedure TfrmLazClassArchitect.lvPropertiesSelectItem(Sender: TObject;
  Item: TListItem; Selected: Boolean);
var
  LProp: IPropertyModel;
begin
  if (not Selected) or (Item = nil) or (FCurrentModel = nil) then
    Exit;
  if (Item.Index < 0) or (Item.Index >= FCurrentModel.PropertyCount) then
    Exit;

  LProp := FCurrentModel.Properties[Item.Index];
  edtPropName.Text := LProp.Name;
  cmbPropType.Text := LProp.DataType;
  cmbPropVisibility.ItemIndex := Ord(LProp.Visibility);

  case LProp.ReadKind of
    pakField:  cmbPropReadKind.ItemIndex := 0;
    pakMethod: cmbPropReadKind.ItemIndex := 1;
    pakNone:   cmbPropReadKind.ItemIndex := 2;
  end;

  case LProp.WriteKind of
    pakField:  cmbPropWriteKind.ItemIndex := 0;
    pakMethod: cmbPropWriteKind.ItemIndex := 1;
    pakNone:   cmbPropWriteKind.ItemIndex := 2;
  end;
end;

procedure TfrmLazClassArchitect.btnAddUpdatePropClick(Sender: TObject);
var
  LName, LType: string;
  LVis: TMemberVisibility;
  LRead, LWrite: TPropertyAccessKind;
  LProp: IPropertyModel;
begin
  if FCurrentModel = nil then
    Exit;

  LName := SanitizePascalIdentifier(Trim(edtPropName.Text));
  LType := Trim(cmbPropType.Text);
  if LType = '' then
    LType := 'string';

  if (cmbPropVisibility.ItemIndex >= 0) and (cmbPropVisibility.ItemIndex <= 3) then
    LVis := TMemberVisibility(cmbPropVisibility.ItemIndex)
  else
    LVis := mvPublic;

  case cmbPropReadKind.ItemIndex of
    0: LRead := pakField;
    1: LRead := pakMethod;
  else
    LRead := pakNone;
  end;

  case cmbPropWriteKind.ItemIndex of
    0: LWrite := pakField;
    1: LWrite := pakMethod;
  else
    LWrite := pakNone;
  end;

  LProp := FCurrentModel.AddProperty(LName, LType, LVis, LRead, LWrite);
  if LRead = pakField then
    LProp.ReadMemberName := Trim(edtFieldPrefix.Text) + LName
  else if LRead = pakMethod then
    LProp.ReadMemberName := 'Get' + LName;

  if LWrite = pakField then
    LProp.WriteMemberName := Trim(edtFieldPrefix.Text) + LName
  else if LWrite = pakMethod then
    LProp.WriteMemberName := 'Set' + LName;

  FCurrentModel.SynchronizeBackingFieldsAndAccessors(Trim(edtFieldPrefix.Text));
  FPreviewIsBatchDB := False;
  RefreshPropertiesListView;
  RefreshMethodsListView;
  UpdateLivePascalPreview;
  SetStatusMessage(Format('Propriedade "%s: %s" adicionada/atualizada em %s.',
    [LName, LType, FCurrentModel.Name]));
end;

procedure TfrmLazClassArchitect.btnDeletePropClick(Sender: TObject);
var
  LIdx: Integer;
begin
  if (FCurrentModel = nil) or (lvProperties.Selected = nil) then
    Exit;
  LIdx := lvProperties.Selected.Index;
  FCurrentModel.RemoveProperty(LIdx);
  FPreviewIsBatchDB := False;
  RefreshPropertiesListView;
  UpdateLivePascalPreview;
end;

procedure TfrmLazClassArchitect.lvMethodsSelectItem(Sender: TObject;
  Item: TListItem; Selected: Boolean);
var
  LMtd: IMethodModel;
begin
  if (not Selected) or (Item = nil) or (FCurrentModel = nil) then
    Exit;
  if (Item.Index < 0) or (Item.Index >= FCurrentModel.MethodCount) then
    Exit;

  LMtd := FCurrentModel.Methods[Item.Index];
  edtMethodName.Text := LMtd.Name;
  cmbMethodKind.ItemIndex := Ord(LMtd.Kind);
  cmbMethodReturnType.Text := LMtd.ReturnType;
  cmbMethodVisibility.ItemIndex := Ord(LMtd.Visibility);

  if (mbVirtual in LMtd.Bindings) and (mbAbstract in LMtd.Bindings) then
    cmbMethodBinding.ItemIndex := 3
  else if mbVirtual in LMtd.Bindings then
    cmbMethodBinding.ItemIndex := 1
  else if mbOverride in LMtd.Bindings then
    cmbMethodBinding.ItemIndex := 2
  else if mbReintroduce in LMtd.Bindings then
    cmbMethodBinding.ItemIndex := 4
  else if mbOverload in LMtd.Bindings then
    cmbMethodBinding.ItemIndex := 5
  else
    cmbMethodBinding.ItemIndex := 0;

  edtMethodParams.Text := FormatMethodParametersInline(LMtd);
end;

procedure TfrmLazClassArchitect.btnAddUpdateMethodClick(Sender: TObject);
var
  LName, LRet: string;
  LKind: TMethodKind;
  LVis: TMemberVisibility;
  LBindings: TMethodBindings;
  LMtd: IMethodModel;
begin
  if FCurrentModel = nil then
    Exit;

  LName := SanitizePascalIdentifier(Trim(edtMethodName.Text));
  if (cmbMethodKind.ItemIndex >= 0) and (cmbMethodKind.ItemIndex <= 3) then
    LKind := TMethodKind(cmbMethodKind.ItemIndex)
  else
    LKind := mkProcedure;

  if LKind = mkFunction then
  begin
    LRet := Trim(cmbMethodReturnType.Text);
    if LRet = '' then
      LRet := 'Boolean';
  end
  else
    LRet := '';

  if (cmbMethodVisibility.ItemIndex >= 0) and (cmbMethodVisibility.ItemIndex <= 3) then
    LVis := TMemberVisibility(cmbMethodVisibility.ItemIndex)
  else
    LVis := mvPublic;

  LBindings := [];
  case cmbMethodBinding.ItemIndex of
    1: Include(LBindings, mbVirtual);
    2: Include(LBindings, mbOverride);
    3: LBindings := [mbVirtual, mbAbstract];
    4: Include(LBindings, mbReintroduce);
    5: Include(LBindings, mbOverload);
  end;

  LMtd := FCurrentModel.FindMethod(LName);
  if LMtd = nil then
    LMtd := FCurrentModel.AddMethod(LName, LKind, LRet, LVis, LBindings)
  else
  begin
    LMtd.Kind := LKind;
    LMtd.ReturnType := LRet;
    LMtd.Visibility := LVis;
    LMtd.Bindings := LBindings;
  end;

  ParseRawParametersIntoMethod(edtMethodParams.Text, LMtd);
  FPreviewIsBatchDB := False;
  RefreshMethodsListView;
  UpdateLivePascalPreview;
  SetStatusMessage(Format('Método "%s" adicionado/atualizado em %s.', [LName, FCurrentModel.Name]));
end;

procedure TfrmLazClassArchitect.btnDeleteMethodClick(Sender: TObject);
var
  LIdx: Integer;
begin
  if (FCurrentModel = nil) or (lvMethods.Selected = nil) then
    Exit;
  LIdx := lvMethods.Selected.Index;
  FCurrentModel.RemoveMethod(LIdx);
  FPreviewIsBatchDB := False;
  RefreshMethodsListView;
  UpdateLivePascalPreview;
end;

{ Tab 2 (Firebird 5.0) Handlers }

procedure TfrmLazClassArchitect.btnBrowseDatabaseClick(Sender: TObject);
begin
  if dlgOpenFDB.Execute then
    edtFBDatabase.Text := dlgOpenFDB.FileName;
end;

procedure TfrmLazClassArchitect.btnBrowseClientLibClick(Sender: TObject);
begin
  if dlgOpenClientLib.Execute then
    edtFBClientLib.Text := dlgOpenClientLib.FileName;
end;

procedure TfrmLazClassArchitect.btnTestFBConnClick(Sender: TObject);
var
  LVer, LErr: string;
begin
  SaveSettingsToDisk;
  FMetadataReader.Configure(ReadConnectionParamsFromUI);
  Screen.Cursor := crHourGlass;
  try
    if FMetadataReader.TestConnection(LVer, LErr) then
    begin
      lblFBConnStatus.Caption := 'Conectado: ' + LVer;
      lblFBConnStatus.Font.Color := clGreen;
      SetStatusMessage('Conexão bem-sucedida com ' + LVer);
      MessageDlg('Firebird 5.0 Conectado',
        'Conexão estabelecida com sucesso!' + LineEnding + 'Servidor: ' + LVer,
        mtInformation, [mbOK], 0);
    end
    else
    begin
      lblFBConnStatus.Caption := 'Erro na conexão';
      lblFBConnStatus.Font.Color := clRed;
      SetStatusMessage('Falha ao conectar ao Firebird: ' + LErr);
      MessageDlg('Erro de Conexão Firebird', LErr, mtError, [mbOK], 0);
    end;
  finally
    Screen.Cursor := crDefault;
  end;
end;

procedure TfrmLazClassArchitect.btnListFBRelationsClick(Sender: TObject);
var
  I: Integer;
  LPrefix: string;
begin
  SaveSettingsToDisk;
  FMetadataReader.Configure(ReadConnectionParamsFromUI);
  Screen.Cursor := crHourGlass;
  try
    try
      FLoadedRelations := FMetadataReader.ListRelations(chkIncludeViews.Checked);
      clbRelations.Items.BeginUpdate;
      try
        clbRelations.Items.Clear;
        for I := 0 to High(FLoadedRelations) do
        begin
          if FLoadedRelations[I].RelationKind = frkView then
            LPrefix := '[VIEW] '
          else
            LPrefix := '[TABLE] ';
          clbRelations.Items.Add(LPrefix + FLoadedRelations[I].RelationName);
        end;
      finally
        clbRelations.Items.EndUpdate;
      end;
      lblFBConnStatus.Caption := Format('%d tabelas/views listadas', [Length(FLoadedRelations)]);
      lblFBConnStatus.Font.Color := clGreen;
      SetStatusMessage(Format('%d relações carregadas do catálogo Firebird (RDB$RELATIONS).',
        [Length(FLoadedRelations)]));
      if clbRelations.Items.Count > 0 then
      begin
        clbRelations.ItemIndex := 0;
        clbRelationsClick(nil);
      end;
    except
      on E: Exception do
      begin
        lblFBConnStatus.Caption := 'Erro ao listar tabelas';
        lblFBConnStatus.Font.Color := clRed;
        MessageDlg('Erro Firebird 5.0', E.Message, mtError, [mbOK], 0);
      end;
    end;
  finally
    Screen.Cursor := crDefault;
  end;
end;

procedure TfrmLazClassArchitect.clbRelationsClick(Sender: TObject);
var
  LIdx, I: Integer;
  LRelMeta: IFirebirdTableMetadata;
  LCol: IFirebirdColumnMetadata;
  LItem: TListItem;
  LIdStr, LFKStr: string;
begin
  LIdx := clbRelations.ItemIndex;
  if (LIdx < 0) or (LIdx > High(FLoadedRelations)) then
    Exit;

  Screen.Cursor := crHourGlass;
  try
    try
      if FLoadedRelations[LIdx].ColumnCount = 0 then
        FLoadedRelations[LIdx] := FMetadataReader.LoadRelationMetadata(
          FLoadedRelations[LIdx].RelationName);
      LRelMeta := FLoadedRelations[LIdx];

      lvFBColumns.Items.BeginUpdate;
      try
        lvFBColumns.Items.Clear;
        for I := 0 to LRelMeta.ColumnCount - 1 do
        begin
          LCol := LRelMeta.Columns[I];
          LItem := lvFBColumns.Items.Add;
          LItem.Caption := LCol.ColumnName;
          LItem.SubItems.Add(LCol.FirebirdSQLTypeDesc);
          LItem.SubItems.Add(LCol.PascalType);
          if LCol.IsPrimaryKey then
            LItem.SubItems.Add('PK')
          else
            LItem.SubItems.Add('');

          if LCol.IsForeignKey then
            LFKStr := LCol.ForeignTableName + '(' + LCol.ForeignColumnName + ')'
          else
            LFKStr := '';
          LItem.SubItems.Add(LFKStr);

          case LCol.IdentityKind of
            fikAlways:    LIdStr := 'ALWAYS';
            fikByDefault: LIdStr := 'BY DEFAULT';
          else
            LIdStr := '';
          end;
          LItem.SubItems.Add(LIdStr);

          if LCol.IsNullable then
            LItem.SubItems.Add('NULL')
          else
            LItem.SubItems.Add('NOT NULL');

          if LCol.Description <> '' then
            LItem.SubItems.Add(LCol.DomainName + ' - ' + LCol.Description)
          else
            LItem.SubItems.Add(LCol.DomainName);
        end;
      finally
        lvFBColumns.Items.EndUpdate;
      end;
      SetStatusMessage(Format('Metadados de "%s": %d coluna(s) inspecionadas.',
        [LRelMeta.RelationName, LRelMeta.ColumnCount]));
    except
      on E: Exception do
        SetStatusMessage('Erro ao ler colunas de ' + FLoadedRelations[LIdx].RelationName + ': ' + E.Message);
    end;
  finally
    Screen.Cursor := crDefault;
  end;
end;

procedure TfrmLazClassArchitect.btnSelectAllRelationsClick(Sender: TObject);
var
  I: Integer;
begin
  for I := 0 to clbRelations.Items.Count - 1 do
    clbRelations.Checked[I] := True;
end;

procedure TfrmLazClassArchitect.btnUnselectAllRelationsClick(Sender: TObject);
var
  I: Integer;
begin
  for I := 0 to clbRelations.Items.Count - 1 do
    clbRelations.Checked[I] := False;
end;

procedure TfrmLazClassArchitect.btnLoadRelationToDesignerClick(Sender: TObject);
var
  LIdx: Integer;
  LOpts: TPascalCodeGenOptions;
begin
  LIdx := clbRelations.ItemIndex;
  if (LIdx < 0) or (LIdx > High(FLoadedRelations)) then
  begin
    MessageDlg('LazClassArchitect', 'Selecione uma tabela ou view na lista.', mtInformation, [mbOK], 0);
    Exit;
  end;

  if FLoadedRelations[LIdx].ColumnCount = 0 then
    FLoadedRelations[LIdx] := FMetadataReader.LoadRelationMetadata(FLoadedRelations[LIdx].RelationName);

  LOpts := ReadCodeGenOptionsFromUI;
  FCurrentModel := FMetadataReader.BuildClassModelFromRelation(FLoadedRelations[LIdx], LOpts);
  FPreviewIsBatchDB := False;
  PopulateDesignerUIFromModel(FCurrentModel);
  UpdateLivePascalPreview;
  pgcMain.ActivePage := tsClassDesigner;
  SetStatusMessage(Format('Tabela "%s" carregada no Designer Visual como "%s".',
    [FLoadedRelations[LIdx].RelationName, FCurrentModel.Name]));
end;

procedure TfrmLazClassArchitect.btnGenerateSelectedRelationsClick(Sender: TObject);
var
  I, LCount: Integer;
  LOpts: TPascalCodeGenOptions;
begin
  LOpts := ReadCodeGenOptionsFromUI;
  SetLength(FBatchModels, 0);
  SetLength(FBatchRelations, 0);
  LCount := 0;

  Screen.Cursor := crHourGlass;
  try
    for I := 0 to clbRelations.Items.Count - 1 do
    begin
      if clbRelations.Checked[I] and (I <= High(FLoadedRelations)) then
      begin
        if FLoadedRelations[I].ColumnCount = 0 then
          FLoadedRelations[I] := FMetadataReader.LoadRelationMetadata(FLoadedRelations[I].RelationName);

        SetLength(FBatchRelations, LCount + 1);
        SetLength(FBatchModels, LCount + 1);
        FBatchRelations[LCount] := FLoadedRelations[I];
        FBatchModels[LCount] := FMetadataReader.BuildClassModelFromRelation(FLoadedRelations[I], LOpts);
        Inc(LCount);
      end;
    end;

    // If none checked, use the currently highlighted relation
    if (LCount = 0) and (clbRelations.ItemIndex >= 0) and
       (clbRelations.ItemIndex <= High(FLoadedRelations)) then
    begin
      I := clbRelations.ItemIndex;
      if FLoadedRelations[I].ColumnCount = 0 then
        FLoadedRelations[I] := FMetadataReader.LoadRelationMetadata(FLoadedRelations[I].RelationName);
      SetLength(FBatchRelations, 1);
      SetLength(FBatchModels, 1);
      FBatchRelations[0] := FLoadedRelations[I];
      FBatchModels[0] := FMetadataReader.BuildClassModelFromRelation(FLoadedRelations[I], LOpts);
      LCount := 1;
    end;

    if LCount = 0 then
    begin
      MessageDlg('LazClassArchitect',
        'Marque ao menos uma tabela/view na lista para gerar as classes.',
        mtInformation, [mbOK], 0);
      Exit;
    end;

    FCurrentModel := FBatchModels[0];
    PopulateDesignerUIFromModel(FCurrentModel);
    FPreviewIsBatchDB := True;
    UpdateLivePascalPreview;
    pgcMain.ActivePage := tsPreviewAndOptions;
    SetStatusMessage(Format('%d entidade(s)/DAO(s) gerados a partir do Firebird 5.0.', [LCount]));
  finally
    Screen.Cursor := crDefault;
  end;
end;

{ Tab 3 & Bottom Action Bar Handlers }

procedure TfrmLazClassArchitect.CodeGenOptionChange(Sender: TObject);
begin
  if FUpdatingUI then
    Exit;
  UpdateLivePascalPreview;
end;

procedure TfrmLazClassArchitect.btnRefreshPreviewClick(Sender: TObject);
begin
  UpdateLivePascalPreview;
  SetStatusMessage('Preview de código Free Pascal atualizado.');
end;

procedure TfrmLazClassArchitect.btnCopyPreviewClick(Sender: TObject);
begin
  Clipboard.AsText := mmoPascalPreview.Lines.Text;
  SetStatusMessage('Código Pascal copiado para a área de transferência.');
end;

procedure TfrmLazClassArchitect.btnInjectIntoActiveUnitClick(Sender: TObject);
var
  LOpts: TPascalCodeGenOptions;
  LErr: string;
  I: Integer;
begin
  LOpts := ReadCodeGenOptionsFromUI;
  if FPreviewIsBatchDB and (Length(FBatchModels) > 0) then
  begin
    for I := 0 to High(FBatchModels) do
    begin
      if not FCodeInjector.InjectClassIntoActiveUnit(FBatchModels[I], FCodeGenerator, LOpts, LErr) then
      begin
        MessageDlg('Erro ao Injetar na Unit Ativa', LErr, mtError, [mbOK], 0);
        SetStatusMessage('Erro: ' + LErr);
        Exit;
      end;
    end;
    SetStatusMessage(Format('%d classe(s) injetada(s)/atualizada(s) na unit ativa.', [Length(FBatchModels)]));
  end
  else if FCurrentModel <> nil then
  begin
    SyncCurrentModelFromHeaderUI;
    if FCodeInjector.InjectClassIntoActiveUnit(FCurrentModel, FCodeGenerator, LOpts, LErr) then
      SetStatusMessage(Format('Classe "%s" injetada/atualizada com sucesso na unit ativa.', [FCurrentModel.Name]))
    else
    begin
      MessageDlg('Erro ao Injetar na Unit Ativa', LErr, mtError, [mbOK], 0);
      SetStatusMessage('Erro: ' + LErr);
    end;
  end;
end;

procedure TfrmLazClassArchitect.btnReplaceActiveUnitClick(Sender: TObject);
var
  LErr: string;
begin
  UpdateLivePascalPreview;
  if FCodeInjector.ReplaceActiveEditorSource(mmoPascalPreview.Lines.Text, LErr) then
    SetStatusMessage('Conteúdo da unit ativa atualizado com o código do Preview.')
  else
  begin
    MessageDlg('Erro ao Atualizar Editor Ativo', LErr, mtError, [mbOK], 0);
    SetStatusMessage('Erro: ' + LErr);
  end;
end;

procedure TfrmLazClassArchitect.btnCreateNewProjectUnitClick(Sender: TObject);
var
  LDefaultUnitName, LTargetFile, LErr: string;
begin
  LDefaultUnitName := Trim(edtTargetUnitName.Text);
  if LDefaultUnitName = '' then
    LDefaultUnitName := 'uGeneratedEntities';

  dlgSaveUnit.FileName := LDefaultUnitName + '.pas';
  if not dlgSaveUnit.Execute then
    Exit;

  LTargetFile := dlgSaveUnit.FileName;
  edtTargetUnitName.Text := ExtractFileNameOnly(LTargetFile);
  UpdateLivePascalPreview;

  if FCodeInjector.CreateAndAddUnitToActiveProject(
    LTargetFile, mmoPascalPreview.Lines.Text, True, LErr) then
  begin
    SetStatusMessage('Nova unit criada e adicionada ao projeto ativo: ' + LTargetFile);
  end
  else
  begin
    MessageDlg('Erro ao Criar Nova Unit', LErr, mtError, [mbOK], 0);
    SetStatusMessage('Erro: ' + LErr);
  end;
end;

procedure TfrmLazClassArchitect.btnCloseWindowClick(Sender: TObject);
begin
  Close;
end;

end.
