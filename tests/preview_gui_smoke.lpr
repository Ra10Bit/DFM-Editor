program preview_gui_smoke;

{ GUI-flow smoke test: creates forms like dfmedit.lpr, loads a file via
  Form_DFMMain.LoadDFMFile, calls RefreshPreview, then dumps every
  preview component's bounds/visibility. Usage: preview_gui_smoke <file>
  Exit 0 = preview shown. }

{$mode objfpc}{$H+}

uses
  Interfaces, Forms, Controls, SysUtils, Classes,
  main_u, preview_u, addproperty_u, about_u, chooseRes_u, options_u,
  inspector_u, palette_u, dfmparse_u, Classes_u, log_u;

function ParentName(Ctrl: TControl): string;
begin
  if Assigned(Ctrl.Parent) then
    Result := Ctrl.Parent.Name
  else
    Result := '-';
end;

var
  InFile: string;
  i: Integer;
  C: TComponent;
  Ctrl: TControl;
begin
  Application.Initialize;
  Application.CreateForm(TForm_DFMMain, Form_DFMMain);
  Application.CreateForm(TForm_DFMAbout, Form_DFMAbout);
  Application.CreateForm(TForm_DFMChooseRes, Form_DFMChooseRes);
  Application.CreateForm(TForm_DFMOptions, Form_DFMOptions);
  loading := True;
  Application.CreateForm(TForm_DFMPreview, Form_DFMPreview);
  Application.CreateForm(TForm_DFMInspector, Form_DFMInspector);
  Application.CreateForm(TForm_DFMPalette, Form_DFMPalette);
  Form_DFMInspector.Visible := False;
  Form_DFMPalette.Visible := False;
  Application.CreateForm(TForm_DFMAdd, Form_DFMAdd);
  loading := False;
  // tests run from tests\; class replacements live in the repo root
  CompFile := ExtractFilePath(ParamStr(0)) + '..\components.obj';

  if ParamCount < 1 then
  begin
    LogMsg('PREVIEW_GUI_SMOKE: no input file');
    Halt(2);
  end;
  InFile := ParamStr(1);
  Form_DFMMain.LoadDFMFile(InFile);
  Form_DFMMain.RefreshPreview;
  Application.ProcessMessages;
  LogMsg('PREVIEW_GUI_SMOKE: preview Visible=' + BoolToStr(Form_DFMPreview.Visible, True) +
         ' ClientW=' + IntToStr(Form_DFMPreview.ClientWidth) +
         ' ClientH=' + IntToStr(Form_DFMPreview.ClientHeight) +
         ' W=' + IntToStr(Form_DFMPreview.Width) + ' H=' + IntToStr(Form_DFMPreview.Height));
  for i := 0 to Form_DFMPreview.ComponentCount - 1 do
  begin
    C := Form_DFMPreview.Components[i];
    if C is TControl then
    begin
      Ctrl := TControl(C);
      LogMsg('  ctrl ' + C.Name + ' : ' + C.ClassName +
             ' L=' + IntToStr(Ctrl.Left) + ' T=' + IntToStr(Ctrl.Top) +
             ' W=' + IntToStr(Ctrl.Width) + ' H=' + IntToStr(Ctrl.Height) +
             ' Visible=' + BoolToStr(Ctrl.Visible, True) +
             ' Enabled=' + BoolToStr(Ctrl.Enabled, True) +
             ' Parent=' + ParentName(Ctrl));
    end
    else
      LogMsg('  comp ' + C.Name + ' : ' + C.ClassName);
  end;
  LogMsg('PREVIEW_GUI_SMOKE: OK ' + InFile);
end.
