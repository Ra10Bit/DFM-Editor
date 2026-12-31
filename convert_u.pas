unit convert_u;

{*
Program: DFMEdit
Unit: convert_u
Copyright: (C) 2006-2007 Frank Wunderlich (<REDACTED:pii>)
functions for mapping convert-dll

Under FPC/Lazarus the external conv_del.dll is not used: the FPC RTL
provides ObjectTextToBinary / ObjectTextToResource / ObjectResourceToText /
ObjectBinaryToText (Classes unit), which cover the same conversions.

License: GPL ( http://gnu.org/licenses/gpl.html )
*}

{$I dfmedit.inc}

interface

uses
{$IFDEF FPC}
  SysUtils, Classes;
{$ELSE}
  Windows, Messages, SysUtils, Classes, Graphics, Controls, Dialogs,
  StdCtrls,classes_u;
{$ENDIF}

type
  TConvertType=(ct_oTxt2Bin,ct_oBin2Txt,ct_oTxt2Res,ct_oRes2Txt);
{$IFNDEF FPC}
  TConvertFunction=function (ct:TConvertType;InData:Pointer;inLen:integer;var OutData:Pointer;var outLen:integer):boolean;stdcall;
  TInit=procedure;

const
  conv_dll='conv_del.dll';
  conv_laz_dll='conv_laz.dll';

function initdll(dll:string):THandle;
function finaldll(handle:THandle):boolean;
{$ENDIF}
function convertForm(ct:TConvertType;inStream,OutStream:TCustomMemoryStream):boolean;

implementation

{$IFNDEF FPC}
uses localize_u;

function initdll(dll:string):THandle;
var hDll:Thandle;
    i:TInit;
    dName:string;
begin
  {$IFDEF DEBUGSYMBOLS}
  outputDebugString(PCHAR('init conv.dll'));
  {$ENDIF}
  dName:=ExtractfilePath(paramstr(0))+dll;
  hDll:=LoadLibrary(PChar(dName));
  if hDll<>0 then
  begin
    @i:=getProcAddress(hDll,'createStream');
    if assigned(i) then i;
  end else showmessage(format(LocalizeString('Msg_CannotLoad'),[dName]));//showmessage('cannot load dll!');
  result:=hDll;
end;

function finaldll(handle:THandle):boolean;
var i:TInit;
begin
  {$IFDEF DEBUGSYMBOLS}
  outputDebugString(PCHAR('final conv.dll'));
  {$ENDIF}
  @i:=getProcAddress(handle,'freeStream');
  if assigned(i) then i;
  freelibrary(handle);
  result:=true;
end;
{$ENDIF}

function convertForm(ct:TConvertType;inStream,OutStream:TCustomMemoryStream):boolean;
{$IFNDEF FPC}
var hDll:Thandle;
    f:TConvertFunction;
    p:Pointer;
    mss:integer;
    fName:string;
{$ENDIF}
begin
  {$IFDEF DEBUGSYMBOLS}
  {$IFNDEF FPC}
  outputDebugString(PCHAR('convert Form'));
  {$ENDIF}
  {$ENDIF}
  result:=false;
  try
{$IFDEF FPC}
    // FPC RTL conversions; no external DLL needed.
    case ct of
      ct_oTxt2Bin: ObjectTextToBinary(InStream,OutStream);
      ct_oBin2Txt: ObjectBinaryToText(InStream,OutStream,oteDFM);
      ct_oTxt2Res: ObjectTextToResource(InStream,OutStream);
      ct_oRes2Txt: ObjectResourceToText(InStream,OutStream);
    end;
    OutStream.Position:=0;
    result:=true;
{$ELSE}
    if cfg.UseDllForSaving or (ct in [ct_oBin2Txt,ct_oRes2Txt]) then
    begin
      fName:='ConvertForm';
      hDll:=initDll(conv_dll);//conv_laz_dll
      if hDll<>0 then
      begin
        @f:=getProcAddress(hDll,PChar(fName));
        if assigned(f) then
        begin
          f(ct,inStream.memory,inStream.size,p,mss);
          outStream.write(p^,mss);
          outStream.Position:=0;
          result:=true;
        end else
          showmessage(format(LocalizeString('Msg_FunctionNotFound'),[fName]));
        finalDll(hDll);
      end;
    end else
    begin
      case ct of
        ct_oTxt2Bin: ObjectTextToBinary(InStream,OutStream);
        ct_oTxt2Res: ObjectTextToResource(InStream,OutStream);
      end;
    end;
{$ENDIF}
  except
{$IFNDEF FPC}
    showmessage(localizeString('Msg_ConvertError'));
{$ENDIF}
  end;
end;

end.
