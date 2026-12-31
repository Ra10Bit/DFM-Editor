unit dfmtext_u;

{
Program: DFMEdit
Unit: dfmtext_u
GUI-independent text model for DFM/LFM files (same text syntax).

Parses a text DFM/LFM into a tree of TDFMNode and generates text back.
Semantics follow dfmparse_u.LoadDFM/Generate: object / inline / inherited,
string lists ( ... ), collections < item ... end >, binary blocks (braces),
and property lines continued with trailing '=' or '+'.

License: GPL ( http://gnu.org/licenses/gpl.html )
}

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils;

type
  TDFMNodeKind = (nkObject, nkProperty, nkStringList, nkCollection, nkBinary);

  TDFMNode = class
  private
    FKind: TDFMNodeKind;
    FHeader: string;       // raw header line, e.g. 'object Foo: TForm' or 'Prop = ('
    FItems: TList;         // TDFMNode children (object children or collection items)
    FLines: TStringList;   // raw lines for string lists / binary blocks
  public
    constructor Create(AKind: TDFMNodeKind; const AHeader: string);
    destructor Destroy; override;
    property Kind: TDFMNodeKind read FKind;
    property Header: string read FHeader;
    property Items: TList read FItems;
    property Lines: TStringList read FLines;
    function AddChild(const AHeader: string; AKind: TDFMNodeKind): TDFMNode;
    function ChildCount: Integer;
    function Child(Index: Integer): TDFMNode;
    // For nkObject: 'Name: TClass' part after the keyword.
    function ObjectName: string;
    function ObjectClass: string;
    // For property-like nodes: name before first '='.
    function PropertyName: string;
    // For property-like nodes: value after first '='.
    function PropertyValue: string;
  end;

function IsObjectHeader(const S: string): Boolean;
function ParseText(const Source: TStrings): TDFMNode;
procedure GenerateText(Root: TDFMNode; Dest: TStrings);
function TextToNode(const Text: string): TDFMNode;

implementation

function IsObjectHeader(const S: string): Boolean;
begin
  Result := (Copy(S, 1, 6) = 'object') or (Copy(S, 1, 6) = 'inline') or
            (Copy(S, 1, 9) = 'inherited');
end;

function FirstWord(const S: string): string;
var
  I: Integer;
begin
  I := 1;
  while (I <= Length(S)) and not (S[I] in [' ', #9]) do
    Inc(I);
  Result := Copy(S, 1, I - 1);
end;

function CharAfterEquals(const S: string): Char;
var
  P, I: Integer;
begin
  P := Pos('=', S);
  if P = 0 then
    Exit(#0);
  I := P + 1;
  while (I <= Length(S)) and (S[I] in [' ', #9]) do
    Inc(I);
  if I <= Length(S) then
    Result := S[I]
  else
    Result := #0;
end;

{ TDFMNode }

constructor TDFMNode.Create(AKind: TDFMNodeKind; const AHeader: string);
begin
  inherited Create;
  FKind := AKind;
  FHeader := AHeader;
  FItems := TList.Create;
  FLines := TStringList.Create;
end;

destructor TDFMNode.Destroy;
var
  I: Integer;
begin
  for I := 0 to FItems.Count - 1 do
    TDFMNode(FItems[I]).Free;
  FItems.Free;
  FLines.Free;
  inherited Destroy;
end;

function TDFMNode.AddChild(const AHeader: string; AKind: TDFMNodeKind): TDFMNode;
begin
  Result := TDFMNode.Create(AKind, AHeader);
  FItems.Add(Result);
end;

function TDFMNode.ChildCount: Integer;
begin
  Result := FItems.Count;
end;

function TDFMNode.Child(Index: Integer): TDFMNode;
begin
  Result := TDFMNode(FItems[Index]);
end;

function TDFMNode.ObjectName: string;
var
  P: Integer;
  Rest: string;
begin
  Rest := Trim(Copy(FHeader, Length(FirstWord(FHeader)) + 1, MaxInt));
  P := Pos(':', Rest);
  if P = 0 then
    Exit(Trim(Rest));
  Result := Trim(Copy(Rest, 1, P - 1));
end;

function TDFMNode.ObjectClass: string;
var
  P: Integer;
begin
  P := Pos(':', FHeader);
  if P = 0 then
    Exit('');
  Result := Trim(Copy(FHeader, P + 1, MaxInt));
end;

function TDFMNode.PropertyName: string;
var
  P: Integer;
begin
  P := Pos('=', FHeader);
  if P = 0 then
    Exit(Trim(FHeader));
  Result := Trim(Copy(FHeader, 1, P - 1));
end;

function TDFMNode.PropertyValue: string;
var
  P: Integer;
begin
  P := Pos('=', FHeader);
  if P = 0 then
    Exit('');
  Result := Trim(Copy(FHeader, P + 1, MaxInt));
end;

{ Parser }

type
  TParser = class
  private
    FLines: TStringList;
    FPos: Integer;
    function NextLine: string;
    function PeekLine: string;
    function JoinContinuations(S: string): string;
    function ParseBlock(Parent: TDFMNode): Boolean;
    procedure ParseStringList(Parent: TDFMNode; const Header: string);
    procedure ParseBinary(Parent: TDFMNode; const Header: string);
    procedure ParseCollection(Parent: TDFMNode; const Header: string);
    function ParseItem(Parent: TDFMNode): Boolean;
  end;

function TParser.NextLine: string;
begin
  Result := '';
  while FPos <= FLines.Count - 1 do
  begin
    Result := Trim(FLines[FPos]);
    Inc(FPos);
    if Result <> '' then
      Exit;
  end;
end;

function TParser.PeekLine: string;
var
  I: Integer;
begin
  I := FPos;
  Result := '';
  while I <= FLines.Count - 1 do
  begin
    Result := Trim(FLines[I]);
    if Result <> '' then
      Exit;
    Inc(I);
  end;
end;

function TParser.JoinContinuations(S: string): string;
begin
  Result := S;
  while (Result <> '') and (Result[Length(Result)] in ['=', '+']) do
  begin
    if FPos > FLines.Count - 1 then
      Exit;
    Result := Result + ' ' + Trim(FLines[FPos]);
    Inc(FPos);
  end;
end;

function TParser.ParseBlock(Parent: TDFMNode): Boolean;
var
  S: string;
  Node: TDFMNode;
begin
  Result := True;
  while True do
  begin
    S := NextLine;
    if S = '' then
      Exit;
    if S = 'end' then
      Exit;
    if IsObjectHeader(S) then
    begin
      Node := Parent.AddChild(S, nkObject);
      ParseBlock(Node);
    end
    else
    begin
      S := JoinContinuations(S);
      case CharAfterEquals(S) of
        '(': ParseStringList(Parent, S);
        '<': ParseCollection(Parent, S);
        '{': ParseBinary(Parent, S);
      else
        Parent.AddChild(S, nkProperty);
      end;
    end;
  end;
end;

procedure TParser.ParseStringList(Parent: TDFMNode; const Header: string);
var
  S: string;
  Node: TDFMNode;
begin
  Node := Parent.AddChild(Header, nkStringList);
  while True do
  begin
    S := NextLine;
    if S = '' then
      Exit;
    if S = ')' then
      Exit;
    Node.Lines.Add(S);
  end;
end;

procedure TParser.ParseBinary(Parent: TDFMNode; const Header: string);
var
  S: string;
  Node: TDFMNode;
begin
  Node := Parent.AddChild(Header, nkBinary);
  while True do
  begin
    S := NextLine;
    if S = '' then
      Exit;
    if S = '}' then
      Exit;
    Node.Lines.Add(S);
  end;
end;

procedure TParser.ParseCollection(Parent: TDFMNode; const Header: string);
var
  S: string;
  Node: TDFMNode;
begin
  Node := Parent.AddChild(Header, nkCollection);
  while True do
  begin
    S := NextLine;
    if S = '' then
      Exit;
    if S = '>' then
      Exit;
    if S = 'item' then
    begin
      if ParseItem(Node) then
        Exit;
    end;
  end;
end;

function TParser.ParseItem(Parent: TDFMNode): Boolean;
var
  S: string;
  Node: TDFMNode;
begin
  Result := False;
  Node := Parent.AddChild('item', nkObject);
  while True do
  begin
    S := NextLine;
    if S = '' then
      Exit;
    if S = 'end' then
      Exit
    else if S = 'end>' then
    begin
      // item end and collection close on one line
      Result := True;
      Exit;
    end;
    S := JoinContinuations(S);
    case CharAfterEquals(S) of
      '(': ParseStringList(Node, S);
      '<': ParseCollection(Node, S);
      '{': ParseBinary(Node, S);
    else
      Node.AddChild(S, nkProperty);
    end;
  end;
end;

function ParseText(const Source: TStrings): TDFMNode;
var
  Parser: TParser;
  Root: TDFMNode;
begin
  Root := TDFMNode.Create(nkObject, '');
  Parser := TParser.Create;
  try
    Parser.FLines := TStringList.Create;
    Parser.FLines.Assign(Source);
    Parser.FPos := 0;
    Parser.ParseBlock(Root);
  finally
    Parser.FLines.Free;
    Parser.Free;
  end;
  Result := Root;
end;

{ Generator }

procedure WriteIndented(Dest: TStrings; Level: Integer; const S: string);
begin
  Dest.Add(StringOfChar(' ', Level * 2) + S);
end;

procedure WriteNode(Dest: TStrings; Node: TDFMNode; Level: Integer);
var
  I: Integer;
begin
  case Node.Kind of
    nkObject:
      begin
        WriteIndented(Dest, Level, Node.Header);
        for I := 0 to Node.ChildCount - 1 do
          WriteNode(Dest, Node.Child(I), Level + 1);
        WriteIndented(Dest, Level, 'end');
      end;
    nkProperty:
      WriteIndented(Dest, Level, Node.Header);
    nkStringList:
      begin
        WriteIndented(Dest, Level, Node.Header);
        for I := 0 to Node.Lines.Count - 1 do
          WriteIndented(Dest, Level + 1, Node.Lines[I]);
        WriteIndented(Dest, Level, ')');
      end;
    nkCollection:
      begin
        WriteIndented(Dest, Level, Node.Header);
        for I := 0 to Node.ChildCount - 1 do
          WriteNode(Dest, Node.Child(I), Level + 1);
        WriteIndented(Dest, Level, '>');
      end;
    nkBinary:
      begin
        WriteIndented(Dest, Level, Node.Header);
        for I := 0 to Node.Lines.Count - 1 do
          WriteIndented(Dest, Level + 1, Node.Lines[I]);
        WriteIndented(Dest, Level, '}');
      end;
  end;
end;

procedure GenerateText(Root: TDFMNode; Dest: TStrings);
var
  I: Integer;
begin
  Dest.Clear;
  for I := 0 to Root.ChildCount - 1 do
    WriteNode(Dest, Root.Child(I), 0);
end;

function TextToNode(const Text: string): TDFMNode;
var
  SL: TStringList;
begin
  SL := TStringList.Create;
  try
    SL.Text := Text;
    Result := ParseText(SL);
  finally
    SL.Free;
  end;
end;

end.
