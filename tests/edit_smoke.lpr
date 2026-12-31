program edit_smoke;

{ Headless double-click-path smoke test: load a file into the real
  Treeview1, then call Form_DFMAdd.EditDFM(eaEditProperty, node) for
  every property node (what TreeView1DblClick -> TB_EditClick does).
  A timer closes the modal dialog so each call returns.
  Usage: edit_smoke <input.lfm|dfm|rst>   Exit 0 = all nodes edited. }

{$mode objfpc}{$H+}

uses
  Interfaces, Forms, ComCtrls, ExtCtrls, SysUtils, Classes,
  main_u, preview_u, addproperty_u, about_u, chooseRes_u, options_u,
  inspector_u, palette_u, dfmparse_u, Classes_u, log_u;

var
  InFile: string;
  CloseTimer: TTimer;
  Failures: Integer;
  Nodes: TList;
  Node: TTreeNode;
  N: TTreeNode;
  i: Integer;
  M: TMethod;

procedure OnCloseTimer(Sender: TObject);
begin
  CloseTimer.Enabled := False;
  if Assigned(Form_DFMAdd) and Form_DFMAdd.Visible then
    Form_DFMAdd.Close;
end;

begin
  if ParamCount < 1 then
  begin
    WriteLn('usage: edit_smoke <file>');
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
  Application.ProcessMessages;

  CloseTimer := TTimer.Create(nil);
  CloseTimer.Interval := 100;
  M.Data := nil;
  M.Code := @OnCloseTimer;
  CloseTimer.OnTimer := TNotifyEvent(M);
  CloseTimer.Enabled := False;

  Failures := 0;
  try
    dfmparse_u.LoadDFMFile(InFile, Form_DFMMain.Memo_Source.Lines);
    if Form_DFMMain.Memo_Source.Lines.Text <> '' then
      dfmparse_u.LoadDfm(Form_DFMMain.Treeview1, Form_DFMMain.Memo_Source.Lines,
        Form_DFMMain.CB_Objects.Items, nil);
    if Form_DFMMain.Treeview1.Items.Count = 0 then
    begin
      LogMsg('EDIT_SMOKE: tree empty for ' + InFile);
      Halt(1);
    end;
    Nodes := TList.Create;
    try
      Node := Form_DFMMain.Treeview1.Items.GetFirstNode;
      while Assigned(Node) do
      begin
        if Node.ImageIndex = iiProperty then
          Nodes.Add(Node);
        Node := Node.GetNext;
      end;
      LogMsg('EDIT_SMOKE: ' + IntToStr(Nodes.Count) + ' property nodes in ' + InFile);
      for i := 0 to Nodes.Count - 1 do
      begin
        N := TTreeNode(Nodes[i]);
        if not Assigned(N) or (N.TreeView <> Form_DFMMain.Treeview1) then
          Continue;
        LogMsg('EDIT_SMOKE: editing "' + N.Text + '"');
        Form_DFMMain.Treeview1.Selected := N;
        CloseTimer.Enabled := True;
        try
          Form_DFMAdd.EditDFM(eaEditProperty, N);
        except
          on E: Exception do
          begin
            LogMsg('EDIT_SMOKE: FAILED "' + N.Text + '": ' + E.ClassName + ': ' + E.Message);
            Inc(Failures);
          end;
        end;
        CloseTimer.Enabled := False;
        Application.ProcessMessages;
      end;
    finally
      Nodes.Free;
    end;
    if Failures = 0 then
      LogMsg('EDIT_SMOKE: OK ' + InFile)
    else
      LogMsg('EDIT_SMOKE: ' + IntToStr(Failures) + ' failures for ' + InFile);
    if Failures > 0 then Halt(1);
  except
    on E: Exception do
    begin
      LogException(E);
      Halt(1);
    end;
  end;
end.
