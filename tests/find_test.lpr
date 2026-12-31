program find_test;

{$mode objfpc}{$H+}

uses
  Interfaces, Forms, SysUtils, Classes, Math, LResources,
  preview_u;

var
  OutF: TextFile;

procedure Log(const S: string);
begin
  WriteLn(OutF, S);
  Flush(OutF);
end;

procedure OnFind(Reader: TReader; const ClassName: string;
  var ComponentClass: TComponentClass);
var
  cl: TPersistentClass;
begin
  Log('OnFind ClassName=[' + ClassName + '] Reader=' + BoolToStr(Assigned(Reader), true));
  cl := FindClass(ClassName);
  if Assigned(cl) then Log('  FindClass -> ' + cl.ClassName) else Log('  FindClass -> nil');
  if Assigned(cl) and cl.InheritsFrom(TComponent) then
    ComponentClass := TComponentClass(cl);
end;

var
  InStream, BinStream: TMemoryStream;
  Root: TComponent;
  OnFindEv: TFindComponentClassEvent;
  IsInh: Boolean;
  i: Integer;
  Hex: string;
begin
  AssignFile(OutF, 'find_test.out');
  Rewrite(OutF);
  try
    Log('start');
    Application.Initialize;
    Application.CreateForm(TForm_DFMPreview, Form_DFMPreview);
    Log('form created');
    Log('FindClass(TForm_DFMPreview) assigned=' + BoolToStr(Assigned(FindClass('TForm_DFMPreview')), true));
    Log('FindClass(TForm) assigned=' + BoolToStr(Assigned(FindClass('TForm')), true));
    InStream := TMemoryStream.Create;
    BinStream := TMemoryStream.Create;
    try
      InStream.LoadFromFile(ParamStr(1));
      InStream.Position := 0;
      LRSObjectTextToBinary(InStream, BinStream);
      Log('bin size=' + IntToStr(BinStream.Size));
      Hex := '';
      for i := 0 to Min(31, BinStream.Size - 1) do
        Hex := Hex + IntToHex(PByte(BinStream.Memory)[i], 2) + ' ';
      Log('first bytes: ' + Hex);
      BinStream.Position := 0;
      Log('GetClassNameFromLRSStream=[' + GetClassNameFromLRSStream(BinStream, IsInh) + '] inherited=' + BoolToStr(IsInh, true));
      BinStream.Position := 0;
      Log('second GetClassName=[' + GetClassNameFromLRSStream(BinStream, IsInh) + '] pos=' + IntToStr(BinStream.Position));
      BinStream.Position := 0;
      Log('before ReadComponentFromBinaryStream pos=' + IntToStr(BinStream.Position) + ' size=' + IntToStr(BinStream.Size));
      TMethod(OnFindEv).Data := nil;
      TMethod(OnFindEv).Code := @OnFind;
      Root := nil;
      try
        ReadComponentFromBinaryStream(BinStream, Root, OnFindEv, nil, nil, nil);
        Log('OK Root assigned=' + BoolToStr(Assigned(Root), true) + ' class=' + Root.ClassName);
      except
        on E: Exception do
          Log('EXCEPTION ' + E.ClassName + ': ' + E.Message);
      end;
    finally
      InStream.Free;
      BinStream.Free;
    end;
  finally
    CloseFile(OutF);
  end;
end.
