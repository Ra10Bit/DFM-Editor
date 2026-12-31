program probe;
uses SysUtils, Windows;
var h: THandle; p: Pointer;
begin
  WriteLn('before load'); Flush(Output);
  h := LoadLibrary('tools\conv_del.dll');
  WriteLn('loaded h=', h); Flush(Output);
  p := GetProcAddress(h, 'ConvertForm');
  WriteLn('ConvertForm=', Integer(p)); Flush(Output);
  p := GetProcAddress(h, 'createStream');
  WriteLn('createStream=', Integer(p)); Flush(Output);
  FreeLibrary(h);
  WriteLn('done');
end.
