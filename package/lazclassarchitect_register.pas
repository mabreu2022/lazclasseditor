{******************************************************************************
  LazClassArchitect - Lazarus IDE Extension for Visual Class Design &
  Firebird 5.0 Reverse Engineering (DB-to-Class / DAO Generator)

  Unit: lazclassarchitect_register.pas
  Layer: Package Registration (Menu item, Ctrl+Alt+C shortcut, dockable window,
         and IDE Toolbar button command)
******************************************************************************}
unit lazclassarchitect_register;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, LCLType, Forms, Controls,
  // IDEIntf
  MenuIntf, IDECommands, ToolBarIntf, IDEWindowIntf, LazIDEIntf,
  // LazClassArchitect UI
  ufrmLazClassArchitect;

procedure Register;
procedure ShowLazClassArchitectWindow(Sender: TObject);

implementation

var
  GLazClassArchitectCreator: TIDEWindowCreator = nil;
  GLazClassArchitectCmd: TIDECommand = nil;

procedure CreateLazClassArchitectWindow(Sender: TObject; aFormName: string;
  var AForm: TCustomForm; DoDisableAutoSizing: Boolean);
begin
  if CompareText(aFormName, LAZ_CLASS_ARCHITECT_FORM_NAME) <> 0 then
    Exit;
  IDEWindowCreators.CreateForm(frmLazClassArchitect, TfrmLazClassArchitect,
    DoDisableAutoSizing, LazarusIDE.OwningComponent);
  AForm := frmLazClassArchitect;
end;

procedure ShowLazClassArchitectWindow(Sender: TObject);
begin
  if IDEWindowCreators <> nil then
    IDEWindowCreators.ShowForm(LAZ_CLASS_ARCHITECT_FORM_NAME, True)
  else
  begin
    if frmLazClassArchitect = nil then
      Application.CreateForm(TfrmLazClassArchitect, frmLazClassArchitect);
    frmLazClassArchitect.Show;
    frmLazClassArchitect.BringToFront;
  end;
end;

procedure Register;
var
  LCategory: TIDECommandCategory;
  LShortcut: TIDEShortCut;
  LBtnCmd: TIDEButtonCommand;
begin
  // 1. Register Dockable IDE Window Creator
  if IDEWindowCreators <> nil then
  begin
    GLazClassArchitectCreator := IDEWindowCreators.Add(
      LAZ_CLASS_ARCHITECT_FORM_NAME,
      @CreateLazClassArchitectWindow, nil,
      '160', '100', '+1020', '+700');
  end;

  // 2. Register Keyboard Shortcut (Ctrl+Alt+C) & IDE Command
  LShortcut := IDEShortCut(VK_C, [ssCtrl, ssAlt], VK_UNKNOWN, []);
  if IDECommandList <> nil then
  begin
    LCategory := IDECommandList.FindCategoryByName(CommandCategoryToolMenuName);
    if LCategory = nil then
      LCategory := IDECommandList.CreateCategory(nil,
        'LazClassArchitectCategory', 'LazClassArchitect Tools', IDECmdScopeSrcEdit);

    GLazClassArchitectCmd := RegisterIDECommand(
      LCategory,
      'cmdLazClassArchitectOpen',
      'LazClassArchitect - Designer de Classes & Firebird 5.0',
      LShortcut,
      CleanIDEShortCut,
      nil,
      @ShowLazClassArchitectWindow);
  end;

  // 3. Register Menu Items in Tools, Source, and View -> IDE Windows
  if itmCustomTools <> nil then
    RegisterIDEMenuCommand(
      itmCustomTools,
      'mnuToolsLazClassArchitect',
      'LazClassArchitect - Class Designer && Firebird 5.0...',
      nil,
      @ShowLazClassArchitectWindow,
      GLazClassArchitectCmd);

  if itmSourceTools <> nil then
    RegisterIDEMenuCommand(
      itmSourceTools,
      'mnuSourceLazClassArchitect',
      'LazClassArchitect - Class Designer && Firebird 5.0...',
      nil,
      @ShowLazClassArchitectWindow,
      GLazClassArchitectCmd);

  if itmViewSecondaryWindows <> nil then
    RegisterIDEMenuCommand(
      itmViewSecondaryWindows,
      'mnuViewLazClassArchitect',
      'LazClassArchitect',
      nil,
      @ShowLazClassArchitectWindow,
      GLazClassArchitectCmd);

  // 4. Register IDE Toolbar Button Command so user can pin it to IDE CoolBar/ToolBar
  if (IDEToolButtonCategories <> nil) and (GLazClassArchitectCmd <> nil) then
  begin
    LBtnCmd := RegisterIDEButtonCommand(GLazClassArchitectCmd);
    if LBtnCmd <> nil then
    begin
      LBtnCmd.Caption := 'LazClassArchitect';
      LBtnCmd.Hint := 'Abrir LazClassArchitect - Designer de Classes & Firebird 5.0 (Ctrl+Alt+C)';
    end;
  end;
end;

end.
