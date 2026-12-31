program dfmedit;

{ Lazarus/LCL entry point. Delphi builds still use dfmedit.dpr. }

{$mode objfpc}{$H+}

uses
  {$IFDEF UNIX}{$IFDEF UseCThreads}
  cthreads,
  {$ENDIF}{$ENDIF}
  Interfaces, // this includes the LCL interface
  Forms, Dialogs,
  main_u, preview_u, addproperty_u, dfmparse_u, Classes_u, Version_u,
  pref_u, about_u, chooseRes_u, functions_u, unit_u,
  inspector_u, rttifunctions_u, options_u, MenuEdit_u, palette_u,
  dialogs_u, convert_u, cli_u;

{$R *.res}

var
  CliCode: Integer;

begin
  Application.Initialize;
  Recreate := False;
  Application.CreateForm(TForm_DFMMain, Form_DFMMain);
  Application.CreateForm(TForm_DFMAbout, Form_DFMAbout);
  Application.CreateForm(TForm_DFMChooseRes, Form_DFMChooseRes);
  Application.CreateForm(TForm_DFMOptions, Form_DFMOptions);
  loading := True;
  Application.CreateForm(TForm_DFMPreview, Form_DFMPreview);
  Application.CreateForm(TForm_DFMInspector, Form_DFMInspector);
  Application.CreateForm(TForm_DFMPalette, Form_DFMPalette);
  // Inspector/Palette are design-time helpers; keep them hidden at
  // startup under FPC (preview is view-only there).
  Form_DFMInspector.Visible := False;
  Form_DFMPalette.Visible := False;
  Application.CreateForm(TForm_DFMAdd, Form_DFMAdd);
  readconfig;
  loading := False;
  Application.OnException := nil;
  CliCode := RunCLI;
  if CliCode >= 0 then
    Halt(CliCode);
  Application.Run;
end.
