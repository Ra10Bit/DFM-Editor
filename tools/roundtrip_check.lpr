program roundtrip_check;
{ Parse every .lfm in the given directory (recursive) with dfmtext_u,
  generate text back, and report files that fail. Usage: roundtrip_check <dir> }
{$mode objfpc}{$H+}
uses SysUtils, Classes, dfmtext_u;

procedure CheckFile(const FName: string);
var
  Src, Gen: TStringList;
  Root: TDFMNode;
begin
  Src := TStringList.Create;
  Gen := TStringList.Create;
  try
    Src.LoadFromFile(FName);
    Root := ParseText(Src);
    try
      if Root.ChildCount = 0 then
        raise Exception.Create('no root object');
      if Root.Child(0).ObjectName = '' then
        raise Exception.Create('empty root object name');
      GenerateText(Root, Gen);
      if Gen.Count = 0 then
        raise Exception.Create('empty generated output');
      if Pos('object', LowerCase(Gen.Text)) = 0 then
        raise Exception.Create('generated output has no object');
    finally
      Root.Free;
    end;
  finally
    Src.Free;
    Gen.Free;
  end;
end;

var OkCount, FailCount: Integer;

procedure ScanDir(const Dir: string);
var
  SR: TSearchRec;
  Sub: string;
begin
  if FindFirst(IncludeTrailingPathDelimiter(Dir) + '*.lfm', faAnyFile, SR) = 0 then
  repeat
    try
      CheckFile(IncludeTrailingPathDelimiter(Dir) + SR.Name);
      Inc(OkCount);
    except
      on E: Exception do
      begin
        Inc(FailCount);
        WriteLn('FAIL ', Dir, SR.Name, ': ', E.Message);
      end;
    end;
  until FindNext(SR) <> 0;
  FindClose(SR);
  if FindFirst(IncludeTrailingPathDelimiter(Dir) + '*', faDirectory, SR) = 0 then
  repeat
    if (SR.Name <> '.') and (SR.Name <> '..') and (SR.Attr and faDirectory <> 0) then
    begin
      Sub := IncludeTrailingPathDelimiter(Dir) + SR.Name;
      ScanDir(Sub);
    end;
  until FindNext(SR) <> 0;
  FindClose(SR);
end;

begin
  OkCount := 0;
  FailCount := 0;
  if ParamCount < 1 then
  begin
    WriteLn('Usage: roundtrip_check <dir>');
    Halt(2);
  end;
  ScanDir(ParamStr(1));
  WriteLn('OK: ', OkCount, '  FAIL: ', FailCount);
  if FailCount > 0 then Halt(1);
end.
