program findclass_test;

{$mode objfpc}{$H+}

uses
  Interfaces, Forms, SysUtils, Classes,
  preview_u;

var
  OutF: TextFile;

procedure Log(const S: string);
begin
  WriteLn(OutF, S);
  Flush(OutF);
end;

begin
  AssignFile(OutF, 'findclass_test.out');
  Rewrite(OutF);
  try
    Log('before init');
    Application.Initialize;
    Log('after init');
    Application.CreateForm(TForm_DFMPreview, Form_DFMPreview);
    Log('after createform');
    Log('calling FindClass(TForm)');
    Log('FindClass(TForm)=' + BoolToStr(Assigned(FindClass('TForm')), true));
    Log('calling FindClass(TForm_DFMPreview)');
    Log('FindClass(TForm_DFMPreview)=' + BoolToStr(Assigned(FindClass('TForm_DFMPreview')), true));
    Log('done');
  finally
    CloseFile(OutF);
  end;
end.
