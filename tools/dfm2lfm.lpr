program dfm2lfm;

{ One-time converter: binary .dfm -> text .lfm.
  Delphi binary DFM = prefix string ($FF + length + class name + ...)
  followed by a 'TPF0' resource body. FPC's ObjectBinaryToText only
  accepts the TPF0 body, so the prefix is skipped first.
  Usage: dfm2lfm <in.dfm> <out.lfm> }

{$mode objfpc}{$H+}

uses
  SysUtils, Classes;

function ConvertBinaryDfmToLfm(const InFile, OutFile: string): Boolean;
var
  Data: array of Byte;
  I, TpfPos: Integer;
  InS: TFileStream;
  Sub: TMemoryStream;
  OutS: TFileStream;
begin
  Result := False;
  InS := TFileStream.Create(InFile, fmOpenRead);
  try
    SetLength(Data, InS.Size);
    if InS.Size > 0 then
      InS.ReadBuffer(Data[0], InS.Size);
  finally
    InS.Free;
  end;
  TpfPos := -1;
  for I := 0 to High(Data) - 3 do
    if (Data[I] = Ord('T')) and (Data[I + 1] = Ord('P')) and
       (Data[I + 2] = Ord('F')) and (Data[I + 3] = Ord('0')) then
    begin
      TpfPos := I;
      Break;
    end;
  if TpfPos < 0 then
  begin
    WriteLn('No TPF0 body found in ', InFile);
    Exit;
  end;
  Sub := TMemoryStream.Create;
  try
    Sub.WriteBuffer(Data[TpfPos], Length(Data) - TpfPos);
    Sub.Position := 0;
    OutS := TFileStream.Create(OutFile, fmCreate);
    try
      ObjectBinaryToText(Sub, OutS, oteLFM);
    finally
      OutS.Free;
    end;
    Result := True;
  finally
    Sub.Free;
  end;
end;

begin
  if ParamCount < 2 then
  begin
    WriteLn('Usage: dfm2lfm <in.dfm> <out.lfm>');
    Halt(1);
  end;
  if not ConvertBinaryDfmToLfm(ParamStr(1), ParamStr(2)) then
    Halt(2);
  WriteLn('OK ', ParamStr(1), ' -> ', ParamStr(2));
end.
