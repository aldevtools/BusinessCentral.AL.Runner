using System.Reflection;

table 69986 "REC Mixed Header"
{
    DataClassification = SystemMetadata;
    fields
    {
        field(1; Id; Code[20]) { }
        field(2; Active; Boolean) { }
    }
    keys { key(PK; Id) { Clustered = true; } }
}

table 69987 "REC Mixed Line"
{
    DataClassification = SystemMetadata;
    fields
    {
        field(1; Parent; Code[20]) { }
        field(5; Token; Code[20]) { }
        field(2; Id; Integer) { }
        field(11; Base1; Decimal) { CaptionClass = 'MixLine,Cell1'; }
        field(12; Base2; Decimal) { CaptionClass = 'MixLine,Cell2'; }
        field(13; Base3; Decimal) { CaptionClass = 'MixLine,Cell3'; }
        field(14; Base4; Decimal) { CaptionClass = 'MixLine,Cell4'; }
        field(15; Base5; Decimal) { CaptionClass = 'MixLine,Cell5'; }
        field(16; Base6; Decimal) { CaptionClass = 'MixLine,Cell6'; }
        field(21; Entry1; Decimal) { CaptionClass = 'MixLine,Cell1,Edited'; }
        field(22; Entry2; Decimal) { CaptionClass = 'MixLine,Cell2,Edited'; }
        field(23; Entry3; Decimal) { CaptionClass = 'MixLine,Cell3,Edited'; }
        field(24; Entry4; Decimal) { CaptionClass = 'MixLine,Cell4,Edited'; }
        field(25; Entry5; Decimal) { CaptionClass = 'MixLine,Cell5,Edited'; }
        field(26; Entry6; Decimal) { CaptionClass = 'MixLine,Cell6,Edited'; }
        field(31; Flag1; Boolean) { CaptionClass = 'MixLine,Cell1,Flag'; }
        field(32; Flag2; Boolean) { CaptionClass = 'MixLine,Cell2,Flag'; }
        field(33; Flag3; Boolean) { CaptionClass = 'MixLine,Cell3,Flag'; }
        field(34; Flag4; Boolean) { CaptionClass = 'MixLine,Cell4,Flag'; }
        field(35; Flag5; Boolean) { CaptionClass = 'MixLine,Cell5,Flag'; }
        field(36; Flag6; Boolean) { CaptionClass = 'MixLine,Cell6,Flag'; }
    }
    keys { key(PK; Parent, Id) { Clustered = true; } }
}

page 69987 "REC Mixed Lines"
{
    PageType = ListPart;
    SourceTable = "REC Mixed Line";
    DelayedInsert = true;
    AutoSplitKey = true;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(Token; Rec.Token) { ApplicationArea = All; }
                field(Base1; Rec.Base1) { ApplicationArea = All; }
                field(Base2; Rec.Base2) { ApplicationArea = All; }
                field(Base3; Rec.Base3) { ApplicationArea = All; }
                field(Base4; Rec.Base4) { ApplicationArea = All; }
                field(Base5; Rec.Base5) { ApplicationArea = All; }
                field(Base6; Rec.Base6) { ApplicationArea = All; }
                field(Entry1; Rec.Entry1) { ApplicationArea = All; }
                field(Entry2; Rec.Entry2) { ApplicationArea = All; }
                field(Entry3; Rec.Entry3) { ApplicationArea = All; }
                field(Entry4; Rec.Entry4) { ApplicationArea = All; }
                field(Entry5; Rec.Entry5) { ApplicationArea = All; }
                field(Entry6; Rec.Entry6) { ApplicationArea = All; }
                field(Flag1; Rec.Flag1) { ApplicationArea = All; }
                field(Flag2; Rec.Flag2) { ApplicationArea = All; }
                field(Flag3; Rec.Flag3) { ApplicationArea = All; }
                field(Flag4; Rec.Flag4) { ApplicationArea = All; }
                field(Flag5; Rec.Flag5) { ApplicationArea = All; }
                field(Flag6; Rec.Flag6) { ApplicationArea = All; }
            }
        }
    }
}

page 69986 "REC Mixed Document"
{
    PageType = Document;
    PopulateAllFields = true;
    SourceTableView = where(Active = const(true));
    SourceTable = "REC Mixed Header";

    layout
    {
        area(Content)
        {
            group(General)
            {
                field(Id; Rec.Id) { ApplicationArea = All; }
            }
            part(Lines; "REC Mixed Lines")
            {
                ApplicationArea = All;
                SubPageLink = Parent = field(Id);
            }
        }
    }
}

page 69988 "REC Mixed Card"
{
    PageType = Card;
    PopulateAllFields = true;
    SourceTable = "REC Mixed Header";

    layout
    {
        area(Content)
        {
            group(General)
            {
                field(Id; Rec.Id) { ApplicationArea = All; }
            }
            part(Lines; "REC Mixed Lines")
            {
                ApplicationArea = All;
                SubPageLink = Parent = field(Id);
            }
        }
    }
}

codeunit 69986 "REC Mixed Log"
{
    SingleInstance = true;

    var
        Calls: Text;

    procedure Take(): Text
    var
        Snapshot: Text;
    begin
        Snapshot := Calls;
        Clear(Calls);
        exit(Snapshot);
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Caption Class", 'OnResolveCaptionClass', '', true, true)]
    local procedure OnResolve(CaptionArea: Text; CaptionExpr: Text; Language: Integer; var Caption: Text; var Resolved: Boolean)
    begin
        if CaptionArea <> 'MixLine' then
            exit;
        Calls += '[' + CaptionExpr + ']';
        Caption := CaptionExpr;
        Resolved := true;
    end;
}

codeunit 51883 "REC LiteralFieldCapti Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure ListPart_SetValue_MixedCaptionFields_ResolvesOnce()
    var
        Doc: TestPage "REC Mixed Document";
        Log: Codeunit "REC Mixed Log";
        Line: Record "REC Mixed Line";
        AfterHeader: Text;
        AtFirst: Text;
        AtSecond: Text;
        Value: Decimal;
    begin
        Initialize();
        Log.Take();
        Doc.OpenNew();
        Doc.Id.SetValue('D01');
        AfterHeader := Log.Take();
        Value := 10;
        Doc.Lines.Token.SetValue('ONE');
        Doc.Lines.Entry1.SetValue(Value);
        Doc.Lines.Entry2.SetValue(Value);
        AtFirst := Log.Take();
        Doc.Lines.New();
        Value := 20;
        Doc.Lines.Token.SetValue('TWO');
        Doc.Lines.Entry1.SetValue(Value);
        Doc.Lines.Entry2.SetValue(Value);
        AtSecond := Log.Take();
        Doc.Lines.New();
        Doc.Close();

        if (AfterHeader <>
                '[Cell1][Cell2][Cell3][Cell4][Cell5][Cell6]' +
                '[Cell1,Edited][Cell2,Edited][Cell3,Edited][Cell4,Edited][Cell5,Edited][Cell6,Edited]' +
                '[Cell1,Flag][Cell2,Flag][Cell3,Flag][Cell4,Flag][Cell5,Flag][Cell6,Flag]') or
           (AtFirst <> '') or (AtSecond <> '')
        then
            Error('Resolver after header [%1], first line [%2], second line [%3].', AfterHeader, AtFirst, AtSecond);
        Line.SetRange(Parent, 'D01');
        if Line.Count() <> 2 then
            Error('Expected two lines, got %1.', Line.Count());
        Line.FindFirst();
        if Line.Flag1 or Line.Flag2 or (Line.Entry1 <> 10) or (Line.Entry2 <> 10) then
            Error('First line amounts were %1 and %2.', Line.Entry1, Line.Entry2);
        Line.FindLast();
        if Line.Flag1 or Line.Flag2 or (Line.Entry1 <> 20) or (Line.Entry2 <> 20) then
            Error('Second line amounts were %1 and %2.', Line.Entry1, Line.Entry2);
    end;

    [Test]
    procedure CardHost()
    var
        Doc: TestPage "REC Mixed Card";
        Value: Decimal;
    begin
        Initialize();
        Doc.OpenNew();
        Doc.Id.SetValue('D01');
        Value := 10;
        Doc.Lines.Token.SetValue('ONE');
        Doc.Lines.Entry1.SetValue(Value);
        Doc.Lines.New();
        Doc.Lines.Token.SetValue('TWO');
        Doc.Lines.Entry1.SetValue(Value);
        Doc.Close();
    end;

    [Test]
    procedure WriteFromHelper()
    begin
        Initialize();
        EnterRows();
    end;

    local procedure EnterRows()
    var
        Doc: TestPage "REC Mixed Document";
        Value: Decimal;
    begin
        Doc.OpenNew();
        Doc.Id.SetValue('D01');
        Value := 10;
        Doc.Lines.Token.SetValue('ONE');
        Doc.Lines.Entry1.SetValue(Value);
        Doc.Lines.New();
        Doc.Lines.Token.SetValue('TWO');
        Doc.Lines.Entry1.SetValue(Value);
        Doc.Close();
    end;

    [Test]
    procedure TextInput()
    var
        Doc: TestPage "REC Mixed Document";
    begin
        Initialize();
        Doc.OpenNew();
        Doc.Id.SetValue('D01');
        Doc.Lines.Token.SetValue('ONE');
        Doc.Lines.Entry1.SetValue('10');
        Doc.Lines.New();
        Doc.Lines.Token.SetValue('TWO');
        Doc.Lines.Entry1.SetValue('10');
        Doc.Close();
    end;

    [Test]
    procedure VariantInput()
    var
        Doc: TestPage "REC Mixed Document";
        Value: Decimal;
        Boxed: Variant;
    begin
        Initialize();
        Doc.OpenNew();
        Doc.Id.SetValue('D01');
        Value := 10;
        Boxed := Value;
        Doc.Lines.Token.SetValue('ONE');
        Doc.Lines.Entry1.SetValue(Boxed);
        Doc.Lines.New();
        Doc.Lines.Token.SetValue('TWO');
        Doc.Lines.Entry1.SetValue(Boxed);
        Doc.Close();
    end;

    [Test]
    procedure BooleanInput()
    var
        Doc: TestPage "REC Mixed Document";
    begin
        Initialize();
        Doc.OpenNew();
        Doc.Id.SetValue('D01');
        Doc.Lines.Token.SetValue('ONE');
        Doc.Lines.Flag1.SetValue(true);
        Doc.Lines.New();
        Doc.Lines.Token.SetValue('TWO');
        Doc.Lines.Flag1.SetValue(true);
        Doc.Close();
    end;

    [Test]
    procedure BaseDecimal()
    var
        Doc: TestPage "REC Mixed Document";
        Value: Decimal;
    begin
        Initialize();
        Doc.OpenNew();
        Doc.Id.SetValue('D01');
        Value := 10;
        Doc.Lines.Token.SetValue('ONE');
        Doc.Lines.Base1.SetValue(Value);
        Doc.Lines.New();
        Doc.Lines.Token.SetValue('TWO');
        Doc.Lines.Base1.SetValue(Value);
        Doc.Close();
    end;

    [Test]
    procedure ThirdEdited()
    var
        Doc: TestPage "REC Mixed Document";
        Value: Decimal;
    begin
        Initialize();
        Doc.OpenNew();
        Doc.Id.SetValue('D01');
        Value := 10;
        Doc.Lines.Token.SetValue('ONE');
        Doc.Lines.Entry3.SetValue(Value);
        Doc.Lines.New();
        Doc.Lines.Token.SetValue('TWO');
        Doc.Lines.Entry3.SetValue(Value);
        Doc.Close();
    end;

    [Test]
    procedure ExplicitRead()
    var
        Doc: TestPage "REC Mixed Document";
        CaptionText: Text;
    begin
        Initialize();
        Doc.OpenNew();
        Doc.Id.SetValue('D01');
        Doc.Lines.Token.SetValue('ONE');
        CaptionText := Doc.Lines.Entry1.Caption();
        Doc.Lines.New();
        Doc.Lines.Token.SetValue('TWO');
        CaptionText := Doc.Lines.Entry1.Caption();
        Doc.Close();
    end;

    local procedure Initialize()
    var
        Header: Record "REC Mixed Header";
        Line: Record "REC Mixed Line";
    begin
        Line.DeleteAll();
        Header.DeleteAll();
    end;
}
