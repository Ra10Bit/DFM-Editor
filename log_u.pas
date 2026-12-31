unit log_u;

{ Debug log: appends timestamped lines to dfmedit.log next to the exe.
  No dialogs, no network reporting. Append-only via TFileStream,
  never throws. GUI lines go to an internal buffer; the main form
  flushes it into its log pane on a timer (writing straight to
  TMemo.Lines from deep inside Generate crashed in the widgetset). }

{$mode objfpc}{$H+}

interface

uses
  SysUtils, Classes, StdCtrls;

procedure LogMsg(const Msg: string);
procedure LogException(E: Exception);
procedure FlushLogToMemo(Memo: TMemo);

implementation

var
  LogBuffer: TStringList = nil;

procedure LogMsg(const Msg: string);
var
  Path, Line: string;
  Stream: TFileStream;
  Bytes: TBytes;
begin
  try
    Path := ExtractFilePath(ParamStr(0)) + 'dfmedit.log';
    Line := FormatDateTime('yyyy-mm-dd hh:mm:ss', Now) + ' ' + Msg + #13#10;
    Bytes := TEncoding.UTF8.GetBytes(Line);
    if FileExists(Path) then
      Stream := TFileStream.Create(Path, fmOpenReadWrite)
    else
      Stream := TFileStream.Create(Path, fmCreate);
    try
      Stream.Seek(0, soFromEnd);
      Stream.WriteBuffer(Bytes[0], Length(Bytes));
    finally
      Stream.Free;
    end;
    if LogBuffer = nil then
      LogBuffer := TStringList.Create;
    LogBuffer.Add(FormatDateTime('yyyy-mm-dd hh:mm:ss', Now) + ' ' + Msg);
    while LogBuffer.Count > 5000 do
      LogBuffer.Delete(0);
  except
    // logging must never crash the app
  end;
end;

procedure LogException(E: Exception);
begin
  if E <> nil then
    LogMsg('EXCEPTION ' + E.ClassName + ': ' + E.Message);
end;

procedure FlushLogToMemo(Memo: TMemo);
begin
  if (Memo = nil) or (LogBuffer = nil) or (LogBuffer.Count = 0) then
    Exit;
  try
    Memo.Lines.BeginUpdate;
    try
      Memo.Lines.Text := LogBuffer.Text;
    finally
      Memo.Lines.EndUpdate;
    end;
    Memo.SelStart := Length(Memo.Text);
  except
    // flush is best-effort; the file log is the source of truth
  end;
end;

end.
