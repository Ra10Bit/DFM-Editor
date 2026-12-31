program convert_tests;

{$mode objfpc}{$H+}

uses
  SysUtils, Classes,
  fpcunit, testregistry, consoletestrunner,
  convert_u;

type
  TConvertTests = class(TTestCase)
  published
    procedure TestTextToBinaryAndBack;
    procedure TestTextToResourceAndBack;
  end;

procedure LoadFixture(out InStream: TMemoryStream);
var
  SL: TStringList;
  Fixture: string;
begin
  Fixture := 'tests\fixtures\form_one.lfm';
  if not FileExists(Fixture) then
    Fixture := 'fixtures\form_one.lfm';
  if not FileExists(Fixture) then
    raise Exception.Create('fixture missing: ' + Fixture);
  SL := TStringList.Create;
  try
    SL.LoadFromFile(Fixture);
    InStream := TMemoryStream.Create;
    SL.SaveToStream(InStream);
    InStream.Position := 0;
  finally
    SL.Free;
  end;
end;

procedure TConvertTests.TestTextToBinaryAndBack;
var
  InStream, BinStream, OutStream: TMemoryStream;
  SL: TStringList;
begin
  LoadFixture(InStream);
  BinStream := TMemoryStream.Create;
  OutStream := TMemoryStream.Create;
  SL := TStringList.Create;
  try
    CheckTrue(convertForm(ct_oTxt2Bin, InStream, BinStream));
    CheckTrue(BinStream.Size > 0);
    BinStream.Position := 0;
    CheckTrue(convertForm(ct_oBin2Txt, BinStream, OutStream));
    OutStream.Position := 0;
    SL.LoadFromStream(OutStream);
    CheckTrue(Pos('object Form1: TForm1', SL.Text) = 1);
    CheckTrue(Pos('Caption = ''Main Form''', SL.Text) > 0);
  finally
    InStream.Free; BinStream.Free; OutStream.Free; SL.Free;
  end;
end;

procedure TConvertTests.TestTextToResourceAndBack;
var
  InStream, ResStream, OutStream: TMemoryStream;
  SL: TStringList;
begin
  LoadFixture(InStream);
  ResStream := TMemoryStream.Create;
  OutStream := TMemoryStream.Create;
  SL := TStringList.Create;
  try
    CheckTrue(convertForm(ct_oTxt2Res, InStream, ResStream));
    CheckTrue(ResStream.Size > 0);
    ResStream.Position := 0;
    CheckTrue(convertForm(ct_oRes2Txt, ResStream, OutStream));
    OutStream.Position := 0;
    SL.LoadFromStream(OutStream);
    CheckTrue(Pos('object Form1: TForm1', SL.Text) = 1);
  finally
    InStream.Free; ResStream.Free; OutStream.Free; SL.Free;
  end;
end;

begin
  RegisterTest(TConvertTests);
  with TTestRunner.Create(nil) do
    try
      Initialize;
      Run;
    finally
      Free;
    end;
end.
