program preview_smoke;

{ Headless preview-path smoke test: LoadDFM -> Generate(usg_Preview)
  -> AssignDFMToForm. Exercises the same code TB_GenPreviewClick uses.
  Usage: preview_smoke <input.lfm|dfm|rst>   Exit 0 = preview form shown. }

{$mode objfpc}{$H+}

uses
  Interfaces, Forms, ComCtrls, SysUtils, Classes,
  main_u, preview_u, addproperty_u, about_u, chooseRes_u, options_u,
  inspector_u, palette_u, dfmparse_u, Classes_u, log_u;

var
  InFile, OutText: string;
  SrcSL, ObjList, OutSL: TStringList;
  TV: TTreeView;
  OK: Boolean;
begin
  if ParamCount < 1 then
  begin
    WriteLn('usage: preview_smoke <file>');
    Halt(2);
  end;
  InFile := ParamStr(1);
  Application.Initialize;
  Application.CreateForm(TForm_DFMMain, Form_DFMMain);
  Application.CreateForm(TForm_DFMAbout, Form_DFMAbout);
  Application.CreateForm(TForm_DFMChooseRes, Form_DFMChooseRes);
  Application.CreateForm(TForm_DFMOptions, Form_DFMOptions);
  loading := True;
  Application.CreateForm(TForm_DFMPreview, Form_DFMPreview);
  Application.CreateForm(TForm_DFMInspector, Form_DFMInspector);
  Application.CreateForm(TForm_DFMPalette, Form_DFMPalette);
  Application.CreateForm(TForm_DFMAdd, Form_DFMAdd);
  loading := False;
  // tests run from tests\; class replacements live in the repo root
  CompFile := ExtractFilePath(ParamStr(0)) + '..\components.obj';
  Application.ProcessMessages;
  try
    SrcSL := TStringList.Create;
    ObjList := TStringList.Create;
    TV := TTreeView.Create(Form_DFMMain);
    TV.Parent := Form_DFMMain;
    TV.Visible := False;
    try
      if not LoadDFMFile(InFile, SrcSL) and (SrcSL.Text = '') then
      begin
        LogMsg('PREVIEW_SMOKE: load failed for ' + InFile);
        Halt(1);
      end;
      LoadDFM(TV, SrcSL, ObjList, nil);
      OutText := Generate(TV, usg_preview, False, False, nil);
      if OutText = '' then
      begin
        LogMsg('PREVIEW_SMOKE: empty Generate output for ' + InFile);
        Halt(1);
      end;
      OutSL := TStringList.Create;
      try
        OutSL.Text := OutText;
        LogMsg('PREVIEW_SMOKE: calling AssignDFMToForm');
        AssignDFMToForm(OutSL, InFile);
        LogMsg('PREVIEW_SMOKE: AssignDFMToForm returned');
      finally
        OutSL.Free;
      end;
      LogMsg('PREVIEW_SMOKE: pm1');
      Application.ProcessMessages;
      LogMsg('PREVIEW_SMOKE: pm1 done, sleeping');
      Sleep(1000);
      LogMsg('PREVIEW_SMOKE: slept, pm2');
      Application.ProcessMessages;
      LogMsg('PREVIEW_SMOKE: pm2 done');
      OK := Assigned(Form_DFMPreview) and Form_DFMPreview.Visible;
      if OK then
        LogMsg('PREVIEW_SMOKE: OK ' + InFile)
      else
        LogMsg('PREVIEW_SMOKE: preview form not visible for ' + InFile);
      if not OK then Halt(1);
    finally
      TV.Free;
      SrcSL.Free;
      ObjList.Free;
    end;
  except
    on E: Exception do
    begin
      LogException(E);
      Halt(1);
    end;
  end;
end.
