program overlay_smoke;

{ Headless drag/resize test for TPreviewOverlay: simulates mouse messages
  with the real OS cursor (SetCursorPos), so the screen-space delta logic
  is exercised. Usage: overlay_smoke <file.rst>
  Exit 0 = move and resize behave as expected. }

{$mode objfpc}{$H+}

uses
  Interfaces, Forms, Controls, SysUtils, Classes, Windows, LMessages, LCLType,
  main_u, preview_u, addproperty_u, about_u, chooseRes_u, options_u,
  inspector_u, palette_u, dfmparse_u, Classes_u, log_u;

var
  InFile: string;
  i: Integer;
  C: TComponent;
  Btn: TControl;
  Ov: TPreviewSelection;
  Hdl: TPreviewHandle;
  P: TPoint;
  L0, T0, W0, H0: Integer;
  Fail: Boolean;

function FindControl(const AName: string): TControl;
var
  j: Integer;
begin
  Result := nil;
  for j := 0 to Form_DFMPreview.ComponentCount - 1 do
    if (Form_DFMPreview.Components[j].Name = AName) and
       (Form_DFMPreview.Components[j] is TControl) then
      Exit(TControl(Form_DFMPreview.Components[j]));
end;

procedure Check(const What: string; Actual, Expected: Integer);
begin
  if Actual <> Expected then
  begin
    Fail := True;
    LogMsg('OVERLAY_SMOKE: FAIL ' + What + ': got ' + IntToStr(Actual) +
           ', expected ' + IntToStr(Expected));
  end;
end;

begin
  Fail := False;
  if ParamCount < 1 then
  begin
    LogMsg('OVERLAY_SMOKE: no input file');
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
  Form_DFMInspector.Visible := False;
  Form_DFMPalette.Visible := False;
  Application.CreateForm(TForm_DFMAdd, Form_DFMAdd);
  loading := False;
  CompFile := ExtractFilePath(ParamStr(0)) + '..\components.obj';

  Form_DFMMain.LoadDFMFile(InFile);
  Form_DFMMain.RefreshPreview;
  Application.ProcessMessages;

  Btn := FindControl('Button1');
  if Btn = nil then
  begin
    LogMsg('OVERLAY_SMOKE: Button1 not found');
    Halt(1);
  end;
  Ov := Form_DFMPreview.PreviewOverlay;
  if Ov = nil then
  begin
    LogMsg('OVERLAY_SMOKE: no overlay');
    Halt(1);
  end;
  // GUI clicks reach the frame through hit-testing; it must not report
  // HTTRANSPARENT (the bug that killed drag)
  if Ov.Frame.Perform(CM_HITTEST, 0, 0) = HTTRANSPARENT then
  begin
    LogMsg('OVERLAY_SMOKE: frame is hit-test transparent - drag would not start');
    Halt(1);
  end;
  L0 := Btn.Left; T0 := Btn.Top; W0 := Btn.Width; H0 := Btn.Height;
  LogMsg('OVERLAY_SMOKE: initial L=' + IntToStr(L0) + ' T=' + IntToStr(T0) +
         ' W=' + IntToStr(W0) + ' H=' + IntToStr(H0));

  // --- move by (+40, +20): press on the frame ring (interior is a hole) ---
  Ov.Target := Btn;
  Application.ProcessMessages;
  P := Ov.Frame.ClientToScreen(TPoint.Create(Ov.Frame.Width div 2, 1));
  SetCursorPos(P.X, P.Y);
  Ov.Frame.Perform(LM_LBUTTONDOWN, 1, MakeLParam(Ov.Frame.Width div 2, 1));
  SetCursorPos(P.X + 40, P.Y + 20);
  // relative coords deliberately bogus: drag must use the screen delta
  Ov.Frame.Perform(LM_MOUSEMOVE, 1, MakeLParam(0, 0));
  Check('move Left', Btn.Left, L0 + 40);
  Check('move Top', Btn.Top, T0 + 20);
  Check('move Width', Btn.Width, W0);
  Check('move Height', Btn.Height, H0);
  Ov.Frame.Perform(LM_LBUTTONUP, 0, MakeLParam(0, 0));
  // bounds must survive the release (no snap-back)
  Check('after-up Left', Btn.Left, L0 + 40);
  Check('after-up Top', Btn.Top, T0 + 20);
  Check('after-up Width', Btn.Width, W0);
  Check('after-up Height', Btn.Height, H0);
  LogMsg('OVERLAY_SMOKE: move done L=' + IntToStr(Btn.Left) + ' T=' +
         IntToStr(Btn.Top) + ' W=' + IntToStr(Btn.Width) + ' H=' + IntToStr(Btn.Height));

  // --- resize by (+30, +10) from the bottom-right handle ---
  Ov.Target := Btn;
  Application.ProcessMessages;
  Hdl := Ov.HandleAt(4);
  P := Hdl.ClientToScreen(TPoint.Create(5, 5));
  SetCursorPos(P.X, P.Y);
  Hdl.Perform(LM_LBUTTONDOWN, 1, MakeLParam(5, 5));
  SetCursorPos(P.X + 30, P.Y + 10);
  Hdl.Perform(LM_MOUSEMOVE, 1, MakeLParam(0, 0));
  Check('resize Left', Btn.Left, L0 + 40);
  Check('resize Top', Btn.Top, T0 + 20);
  Check('resize Width', Btn.Width, W0 + 30);
  Check('resize Height', Btn.Height, H0 + 10);
  Hdl.Perform(LM_LBUTTONUP, 0, MakeLParam(0, 0));
  Check('after-up resize Width', Btn.Width, W0 + 30);
  Check('after-up resize Height', Btn.Height, H0 + 10);
  LogMsg('OVERLAY_SMOKE: resize done W=' + IntToStr(Btn.Width) +
         ' H=' + IntToStr(Btn.Height));

  // --- move by (-20, +10) from the control body itself (no ring press) ---
  P := Btn.ClientToScreen(TPoint.Create(Btn.Width div 2, Btn.Height div 2));
  SetCursorPos(P.X, P.Y);
  Btn.Perform(LM_LBUTTONDOWN, 1, MakeLParam(Btn.Width div 2, Btn.Height div 2));
  SetCursorPos(P.X - 20, P.Y + 10);
  Btn.Perform(LM_MOUSEMOVE, 1, MakeLParam(0, 0));
  Btn.Perform(LM_LBUTTONUP, 0, MakeLParam(0, 0));
  LogMsg('OVERLAY_SMOKE: body-drag done L=' + IntToStr(Btn.Left) + ' T=' +
         IntToStr(Btn.Top) + ' W=' + IntToStr(Btn.Width) + ' H=' + IntToStr(Btn.Height));
  Check('body-drag Left', Btn.Left, L0 + 40 - 20);
  Check('body-drag Top', Btn.Top, T0 + 20 + 10);
  Check('body-drag Width', Btn.Width, W0 + 30);
  Check('body-drag Height', Btn.Height, H0 + 10);

  if Fail then
    Halt(1);
  LogMsg('OVERLAY_SMOKE: OK ' + InFile);
end.
