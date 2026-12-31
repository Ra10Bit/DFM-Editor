unit cli_u;

{ Headless command-line mode (FPC/LCL only), for scripted verification:

    dfmedit.exe --json <in.dfm|lfm|rst> <out.json>
        Parse the file (binary DFM is converted to text first) and write
        a JSON tree: objects with name/class and children, properties
        with name/value, string lists and binary blocks as raw lines.

    dfmedit.exe --preview-text <in> <out.lfm>
        Load the file into the editor tree and generate the preview
        text (root class replaced by TForm_DFMPreview, unknown classes
        replaced/dropped) into <out.lfm>. No preview form is shown.

    dfmedit.exe --preview <in> <out.bmp>
        Same as --preview-text, then actually builds the preview form
        (AssignDFMToForm) and saves a bitmap capture of it to <out.bmp>.
        The generated preview text goes to <out>.lfm.

  Returns -1 when the arguments are not a CLI invocation, otherwise
  the process exit code (0 = ok, 1 = error, message on stderr). }

{$mode objfpc}{$H+}

interface

function RunCLI: Integer;

implementation

uses
  Classes, SysUtils, Forms, Graphics, Controls,
  dfmparse_u, dfmtext_u, Classes_u, main_u, preview_u, log_u
  {$IFDEF WIN32}, Windows{$ENDIF};

function JsonEscape(const S: string): string;
var
  I: Integer;
begin
  Result := '';
  for I := 1 to Length(S) do
    case S[I] of
      '\': Result := Result + '\\';
      '"': Result := Result + '\"';
      #8: Result := Result + '\b';
      #9: Result := Result + '\t';
      #10: Result := Result + '\n';
      #12: Result := Result + '\f';
      #13: Result := Result + '\r';
    else
      if Ord(S[I]) < 32 then
        Result := Result + Format('\u%04x', [Ord(S[I])])
      else
        Result := Result + S[I];
    end;
end;

procedure WriteJsonNode(Node: TDFMNode; Dst: TStringList; Indent: Integer);
var
  I: Integer;
  Pad: string;
begin
  Pad := StringOfChar(' ', Indent * 2);
  case Node.Kind of
    nkObject:
      begin
        Dst.Add(Pad + '{"type": "object", "name": "' + JsonEscape(Node.ObjectName) +
          '", "class": "' + JsonEscape(Node.ObjectClass) + '", "children": [');
        for I := 0 to Node.ChildCount - 1 do
        begin
          WriteJsonNode(Node.Child(I), Dst, Indent + 1);
          if I < Node.ChildCount - 1 then
            Dst[Dst.Count - 1] := Dst[Dst.Count - 1] + ',';
        end;
        Dst.Add(Pad + ']}');
      end;
    nkStringList, nkBinary:
      begin
        if Node.Kind = nkStringList then
          Dst.Add(Pad + '{"type": "stringlist", "header": "' + JsonEscape(Node.Header) + '", "lines": [')
        else
          Dst.Add(Pad + '{"type": "binary", "header": "' + JsonEscape(Node.Header) + '", "lines": [');
        for I := 0 to Node.Lines.Count - 1 do
        begin
          if I < Node.Lines.Count - 1 then
            Dst.Add(Pad + '  "' + JsonEscape(Node.Lines[I]) + '",')
          else
            Dst.Add(Pad + '  "' + JsonEscape(Node.Lines[I]) + '"');
        end;
        Dst.Add(Pad + ']}');
      end;
  nkCollection:
    begin
      Dst.Add(Pad + '{"type": "collection", "name": "' + JsonEscape(Node.PropertyName) +
        '", "children": [');
      for I := 0 to Node.ChildCount - 1 do
      begin
        WriteJsonNode(Node.Child(I), Dst, Indent + 1);
        if I < Node.ChildCount - 1 then
          Dst[Dst.Count - 1] := Dst[Dst.Count - 1] + ',';
      end;
      Dst.Add(Pad + ']}');
    end;
  else
    // nkProperty: plain property line
    Dst.Add(Pad + '{"type": "property", "name": "' + JsonEscape(Node.PropertyName) +
      '", "value": "' + JsonEscape(Node.PropertyValue) + '"}');
  end;
end;

function DoJson(const InFile, OutFile: string): Integer;
var
  Src, Out: TStringList;
  Root: TDFMNode;
begin
  Result := 1;
  Src := TStringList.Create;
  Out := TStringList.Create;
  try
    if not LoadDFMFile(InFile, Src) and (Src.Text = '') then
    begin
      LogMsg('dfmedit --json: cannot load ' + InFile);
      Exit;
    end;
    Root := ParseText(Src);
    try
      // ParseText wraps the real form in a synthetic node with an empty
      // header; unwrap it so the JSON root is the form itself.
      if (Root.ChildCount = 1) and (Root.Child(0).Kind = nkObject) then
      begin
        WriteJsonNode(Root.Child(0), Out, 0);
        Out.SaveToFile(OutFile);
        Result := 0;
      end
      else
      begin
        WriteJsonNode(Root, Out, 0);
        Out.SaveToFile(OutFile);
        Result := 0;
      end;
    finally
      Root.Free;
    end;
  finally
    Src.Free;
    Out.Free;
  end;
end;

function BuildPreviewText(const InFile, OutLfm: string): Integer;
var
  Src: TStringList;
  PreviewText: string;
begin
  Result := 1;
  Src := TStringList.Create;
  try
    LogMsg('preview: BuildPreviewText start ' + InFile);
    LoadDFMFile(InFile, Src);
    if Src.Count = 0 then
    begin
      LogMsg('dfmedit: empty file ' + InFile);
      Exit;
    end;
    LogMsg('preview: LoadDFM start');
    LoadDFM(Form_DFMMain.Treeview1, Src, Form_DFMMain.CB_Objects.Items, nil);
    LogMsg('preview: LoadDFM done, Generate start');
    PreviewText := Generate(Form_DFMMain.Treeview1, usg_preview, False, False, nil);
    LogMsg('preview: Generate done, len=' + IntToStr(Length(PreviewText)));
    if PreviewText = '' then
    begin
      LogMsg('dfmedit: preview generation produced no output for ' + InFile);
      Exit;
    end;
    with TStringList.Create do
    try
      Text := PreviewText;
      SaveToFile(OutLfm);
    finally
      Free;
    end;
    Result := 0;
  finally
    Src.Free;
  end;
end;

{$IFDEF WIN32}
function CaptureFormBitmap(Form: TForm; const OutFile: string): Boolean;
var
  Bmp: TBitmap;
  DC: HDC;
begin
  Result := False;
  if not Form.HandleAllocated then
    Form.Show;
  Application.ProcessMessages;
  Sleep(200);
  Application.ProcessMessages;
  Bmp := TBitmap.Create;
  try
    Bmp.Width := Form.Width;
    Bmp.Height := Form.Height;
    DC := GetDC(Form.Handle);
    try
      BitBlt(Bmp.Canvas.Handle, 0, 0, Form.Width, Form.Height,
        DC, 0, 0, SRCCOPY);
    finally
      ReleaseDC(Form.Handle, DC);
    end;
    Bmp.SaveToFile(OutFile);
    Result := True;
  finally
    Bmp.Free;
  end;
end;
{$ENDIF}

function DoPreview(const InFile, OutBmp: string): Integer;
var
  Src: TStringList;
  PreviewText: string;
begin
  Result := 1;
  if BuildPreviewText(InFile, OutBmp + '.lfm') <> 0 then
    Exit;
  Src := TStringList.Create;
  try
    Src.LoadFromFile(OutBmp + '.lfm');
    try
      AssignDFMToForm(Src, InFile);
    except
      on E: Exception do
      begin
        LogMsg('dfmedit --preview: ' + E.ClassName + ': ' + E.Message);
        Exit;
      end;
    end;
    Application.ProcessMessages;
    Sleep(200);
    {$IFDEF WIN32}
    if not CaptureFormBitmap(Form_DFMPreview, OutBmp) then
    begin
      LogMsg('dfmedit --preview: bitmap capture failed');
      Exit;
    end;
    {$ELSE}
    LogMsg('dfmedit --preview: bitmap capture only supported on Windows');
    Exit;
    {$ENDIF}
    Result := 0;
  finally
    Src.Free;
  end;
end;

function RunCLI: Integer;
begin
  Result := -1;
  if ParamCount < 3 then
    Exit;
  try
    if ParamStr(1) = '--json' then
      Result := DoJson(ParamStr(2), ParamStr(3))
    else if ParamStr(1) = '--preview-text' then
      Result := BuildPreviewText(ParamStr(2), ParamStr(3))
    else if ParamStr(1) = '--preview' then
      Result := DoPreview(ParamStr(2), ParamStr(3));
  except
    on E: Exception do
    begin
      LogException(E);
      LogMsg('dfmedit: ' + E.ClassName + ': ' + E.Message);
      Result := 1;
    end;
  end;
end;

end.
