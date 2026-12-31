program dfmtext_tests;

{$mode objfpc}{$H+}

uses
  SysUtils, Classes,
  fpcunit, testregistry, consoletestrunner,
  dfmtext_u;

type
  TDFMTextTests = class(TTestCase)
  published
    procedure TestMinimalForm;
    procedure TestNestedObjects;
    procedure TestInlineAndInherited;
    procedure TestStringList;
    procedure TestCollection;
    procedure TestCollectionEndGt;
    procedure TestSetAndDottedProperties;
    procedure TestBinaryBlock;
    procedure TestContinuationLines;
    procedure TestRoundTripStructural;
    procedure TestPropertyAccessors;
    procedure TestRealDfmFixture;
  end;

procedure TDFMTextTests.TestMinimalForm;
var
  Root: TDFMNode;
  Form: TDFMNode;
begin
  Root := TextToNode('object MainForm: TForm' + #13#10 +
    '  Caption = ''Main''' + #13#10 +
    '  Width = 320' + #13#10 +
    'end');
  try
    CheckEquals(1, Root.ChildCount);
    Form := Root.Child(0);
    CheckEquals(Ord(nkObject), Ord(Form.Kind));
    CheckEquals('MainForm', Form.ObjectName);
    CheckEquals('TForm', Form.ObjectClass);
    CheckEquals(2, Form.ChildCount);
    CheckEquals('Caption', Form.Child(0).PropertyName);
    CheckEquals('''Main''', Form.Child(0).PropertyValue);
  finally
    Root.Free;
  end;
end;

procedure TDFMTextTests.TestNestedObjects;
var
  Root, Form, Panel, Btn: TDFMNode;
begin
  Root := TextToNode(
    'object F: TForm' + #13#10 +
    '  object P: TPanel' + #13#10 +
    '    object B: TButton' + #13#10 +
    '      Caption = ''OK''' + #13#10 +
    '    end' + #13#10 +
    '  end' + #13#10 +
    'end');
  try
    Form := Root.Child(0);
    Panel := Form.Child(0);
    Btn := Panel.Child(0);
    CheckEquals('P', Panel.ObjectName);
    CheckEquals('TPanel', Panel.ObjectClass);
    CheckEquals('B', Btn.ObjectName);
    CheckEquals('''OK''', Btn.Child(0).PropertyValue);
  finally
    Root.Free;
  end;
end;

procedure TDFMTextTests.TestInlineAndInherited;
var
  Root, Form, Child: TDFMNode;
begin
  Root := TextToNode(
    'object F: TForm' + #13#10 +
    '  inline C: TControl' + #13#10 +
    '    Width = 10' + #13#10 +
    '  end' + #13#10 +
    '  inherited D: TEdit' + #13#10 +
    '    Text = ''x''' + #13#10 +
    '  end' + #13#10 +
    'end');
  try
    Form := Root.Child(0);
    CheckEquals(2, Form.ChildCount);
    Child := Form.Child(0);
    CheckEquals(Ord(nkObject), Ord(Child.Kind));
    CheckEquals('C', Child.ObjectName);
    CheckEquals('TControl', Child.ObjectClass);
    CheckEquals('D', Form.Child(1).ObjectName);
    CheckEquals('TEdit', Form.Child(1).ObjectClass);
  finally
    Root.Free;
  end;
end;

procedure TDFMTextTests.TestStringList;
var
  Root, Form, Lines: TDFMNode;
begin
  Root := TextToNode(
    'object F: TForm' + #13#10 +
    '  Lines.Strings = (' + #13#10 +
    '    ''first''' + #13#10 +
    '    ''second''' + #13#10 +
    '  )' + #13#10 +
    'end');
  try
    Form := Root.Child(0);
    Lines := Form.Child(0);
    CheckEquals(Ord(nkStringList), Ord(Lines.Kind));
    CheckEquals('Lines.Strings', Lines.PropertyName);
    CheckEquals(2, Lines.Lines.Count);
    CheckEquals('''first''', Lines.Lines[0]);
    CheckEquals('''second''', Lines.Lines[1]);
  finally
    Root.Free;
  end;
end;

procedure TDFMTextTests.TestCollection;
var
  Root, Form, Coll, Item1: TDFMNode;
begin
  Root := TextToNode(
    'object F: TForm' + #13#10 +
    '  Items = <' + #13#10 +
    '    item' + #13#10 +
    '      Caption = ''One''' + #13#10 +
    '    end' + #13#10 +
    '    item' + #13#10 +
    '      Caption = ''Two''' + #13#10 +
    '    end' + #13#10 +
    '  >' + #13#10 +
    'end');
  try
    Form := Root.Child(0);
    Coll := Form.Child(0);
    CheckEquals(Ord(nkCollection), Ord(Coll.Kind));
    CheckEquals('Items', Coll.PropertyName);
    CheckEquals(2, Coll.ChildCount);
    Item1 := Coll.Child(0);
    CheckEquals('item', Item1.Header);
    CheckEquals('''One''', Item1.Child(0).PropertyValue);
    CheckEquals('''Two''', Coll.Child(1).Child(0).PropertyValue);
  finally
    Root.Free;
  end;
end;

procedure TDFMTextTests.TestCollectionEndGt;
var
  Root, Form, Panels, Item1, Item2: TDFMNode;
begin
  // LFM generator writes the last item end and the collection close on
  // one line: 'end>' (found in main_u.lfm, Panels).
  Root := TextToNode(
    'object F: TForm' + #13#10 +
    '  Panels = <' + #13#10 +
    '    item' + #13#10 +
    '      Width = 300' + #13#10 +
    '    end' + #13#10 +
    '    item' + #13#10 +
    '      Width = 50' + #13#10 +
    '    end>' + #13#10 +
    '  ParentShowHint = False' + #13#10 +
    'end');
  try
    Form := Root.Child(0);
    CheckEquals(2, Form.ChildCount);
    Panels := Form.Child(0);
    CheckEquals(2, Panels.ChildCount);
    Item1 := Panels.Child(0);
    Item2 := Panels.Child(1);
    CheckEquals('300', Item1.Child(0).PropertyValue);
    CheckEquals('50', Item2.Child(0).PropertyValue);
    CheckEquals('False', Form.Child(1).PropertyValue);
  finally
    Root.Free;
  end;
end;

procedure TDFMTextTests.TestSetAndDottedProperties;
var
  Root, Form: TDFMNode;
begin
  Root := TextToNode(
    'object F: TForm' + #13#10 +
    '  Font.Name = ''Courier New''' + #13#10 +
    '  Options = [oOne, oTwo]' + #13#10 +
    '  Anchors = [akTop, akLeft]' + #13#10 +
    'end');
  try
    Form := Root.Child(0);
    CheckEquals(3, Form.ChildCount);
    CheckEquals('Font.Name', Form.Child(0).PropertyName);
    CheckEquals('''Courier New''', Form.Child(0).PropertyValue);
    CheckEquals('[oOne, oTwo]', Form.Child(1).PropertyValue);
    CheckEquals('[akTop, akLeft]', Form.Child(2).PropertyValue);
  finally
    Root.Free;
  end;
end;

procedure TDFMTextTests.TestBinaryBlock;
var
  Root, Form, Pic: TDFMNode;
begin
  Root := TextToNode(
    'object F: TForm' + #13#10 +
    '  Picture.Data = {' + #13#10 +
    '    <REDACTED:pii>' + #13#10 +
    '    05060708' + #13#10 +
    '  }' + #13#10 +
    'end');
  try
    Form := Root.Child(0);
    Pic := Form.Child(0);
    CheckEquals(Ord(nkBinary), Ord(Pic.Kind));
    CheckEquals('Picture.Data', Pic.PropertyName);
    CheckEquals(2, Pic.Lines.Count);
    CheckEquals('<REDACTED:pii>', Pic.Lines[0]);
  finally
    Root.Free;
  end;
end;

procedure TDFMTextTests.TestContinuationLines;
var
  Root, Form: TDFMNode;
begin
  Root := TextToNode(
    'object F: TForm' + #13#10 +
    '  Text = ''part1'' +' + #13#10 +
    '    ''part2''' + #13#10 +
    'end');
  try
    Form := Root.Child(0);
    CheckEquals(1, Form.ChildCount);
    CheckEquals('Text', Form.Child(0).PropertyName);
    CheckEquals('''part1'' + ''part2''', Form.Child(0).PropertyValue);
  finally
    Root.Free;
  end;
end;

procedure TDFMTextTests.TestRoundTripStructural;
var
  Src, Out1, Out2: TStringList;
  Root: TDFMNode;
begin
  Src := TStringList.Create;
  Out1 := TStringList.Create;
  Out2 := TStringList.Create;
  try
    Src.Text :=
      'object F: TForm' + #13#10 +
      '  Caption = ''Test''' + #13#10 +
      '  object P: TPanel' + #13#10 +
      '    Lines.Strings = (' + #13#10 +
      '      ''a''' + #13#10 +
      '      ''b''' + #13#10 +
      '    )' + #13#10 +
      '    Items = <' + #13#10 +
      '      item' + #13#10 +
      '        Caption = ''x''' + #13#10 +
      '      end' + #13#10 +
      '    >' + #13#10 +
      '  end' + #13#10 +
      'end';
    Root := ParseText(Src);
    try
      GenerateText(Root, Out1);
      Root.Free;
      Root := ParseText(Out1);
      GenerateText(Root, Out2);
      CheckEquals(Out1.Text, Out2.Text);
      CheckTrue(Pos('object F: TForm', Out1.Text) > 0);
      CheckTrue(Pos('''a''', Out1.Text) > 0);
      CheckTrue(Pos('item', Out1.Text) > 0);
    finally
      Root.Free;
    end;
  finally
    Src.Free; Out1.Free; Out2.Free;
  end;
end;

procedure TDFMTextTests.TestPropertyAccessors;
var
  Root, Form: TDFMNode;
begin
  Root := TextToNode('object F: TForm' + #13#10 + '  Width = 640' + #13#10 + 'end');
  try
    Form := Root.Child(0);
    CheckEquals('Width', Form.Child(0).PropertyName);
    CheckEquals('640', Form.Child(0).PropertyValue);
    CheckEquals(Ord(nkProperty), Ord(Form.Child(0).Kind));
  finally
    Root.Free;
  end;
end;

procedure TDFMTextTests.TestRealDfmFixture;
var
  SL, Out: TStringList;
  Root, Form: TDFMNode;
  Fixture: string;
begin
  Fixture := 'tests\fixtures\form_one.lfm';
  if not FileExists(Fixture) then
    Fixture := 'fixtures\form_one.lfm';
  CheckTrue(FileExists(Fixture), 'fixture missing: ' + Fixture);
  SL := TStringList.Create;
  Out := TStringList.Create;
  try
    SL.LoadFromFile(Fixture);
    Root := ParseText(SL);
    try
      CheckEquals(1, Root.ChildCount);
      Form := Root.Child(0);
      CheckEquals(Ord(nkObject), Ord(Form.Kind));
      CheckEquals('Form1', Form.ObjectName);
      CheckEquals('TForm1', Form.ObjectClass);
      CheckEquals(7, Form.ChildCount);
      CheckEquals('Caption', Form.Child(4).PropertyName);
      GenerateText(Root, Out);
      CheckTrue(Out.Count > 5);
      CheckTrue(Pos('object Form1: TForm1', Out.Text) = 1);
    finally
      Root.Free;
    end;
  finally
    SL.Free; Out.Free;
  end;
end;

begin
  RegisterTest(TDFMTextTests);
  with TTestRunner.Create(nil) do
    try
      Initialize;
      Run;
    finally
      Free;
    end;
end.
