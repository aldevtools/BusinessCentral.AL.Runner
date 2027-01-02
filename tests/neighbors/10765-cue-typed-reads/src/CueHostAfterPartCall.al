// BC Documentation: https://learn.microsoft.com/en-us/dynamics365/business-central/
//   dev-itpro/developer/methods-auto/testfield/testfield-assertequals-method (and Value, AsInteger, AsDecimal, AsBoolean, AsDate, AsTime)
// Scope: in-scope (Cloud-compatible)
// Fixtures used: Assert; BC versions: 27.5+
//
// Area: what a cue of a Card and of a List that show no row answers after the test read or changed a ListPart of the page: the host opened
// on an empty table, or a filter of the test took its row.
// Result: no call on the part changes an answer. On the empty table every control holds 0, after the filter an Integer and a Decimal hold
// an empty text. A List opened with OpenEdit shows a new row: 0, and 0.00 for a Decimal.
// local object: a host and its part with rows of their own are what is under test
table 70258 "TP Cue Host Row"
{
    DataClassification = CustomerContent;

    fields
    {
        field(1; "No."; Code[20]) { }
        field(2; IntValue; Integer) { }
        field(3; TextValue; Text[30]) { }
        field(4; DecValue; Decimal) { }
        field(5; BoolValue; Boolean) { }
    }

    keys
    {
        key(PK; "No.") { Clustered = true; }
    }
}

page 70258 "TP Cue Host Part"
{
    PageType = ListPart;
    SourceTable = "TP Cue Read Row";
    ApplicationArea = All;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(LineNo; Rec."No.") { }
                field(LineInt; Rec.IntValue) { }
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(DoNothing)
            {
                trigger OnAction()
                begin
                end;
            }
        }
    }
}

page 70276 "TP Cue Host Box"
{
    PageType = CardPart;
    SourceTable = "TP Cue Read Row";
    ApplicationArea = All;

    layout
    {
        area(Content)
        {
            field(BoxNo; Rec."No.") { }
            field(BoxInt; Rec.IntValue) { }
        }
    }
}

page 70259 "TP Cue Host Card"
{
    PageType = Card;
    SourceTable = "TP Cue Host Row";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            cuegroup(Cues)
            {
                field(CueInt; Rec.IntValue) { }
                field(CueText; Rec.TextValue) { }
                field(CueDec; Rec.DecValue) { }
                field(CueBool; Rec.BoolValue) { }
            }
            part(Lines; "TP Cue Host Part") { }
            part(Box; "TP Cue Host Box") { }
        }
    }
}

page 70277 "TP Cue Host Document"
{
    PageType = Document;
    SourceTable = "TP Cue Host Row";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            cuegroup(Cues)
            {
                field(CueInt; Rec.IntValue) { }
                field(CueText; Rec.TextValue) { }
                field(CueDec; Rec.DecValue) { }
                field(CueBool; Rec.BoolValue) { }
            }
            part(Lines; "TP Cue Host Part") { }
            part(Box; "TP Cue Host Box") { }
        }
    }
}

codeunit 70277 "TP Cue Host Card Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Assert: Codeunit Assert;

    local procedure Initialize(Stored: Boolean)
    var
        Row: Record "TP Cue Host Row";
        Line: Record "TP Cue Read Row";
    begin
        Row.DeleteAll();
        Line.DeleteAll();
        Line."No." := 'L1';
        Line.Insert();
        Line."No." := 'L2';
        Line.Insert();
        if not Stored then
            exit;
        Row."No." := 'R1';
        Row.IntValue := 5;
        Row.TextValue := 'Alpha';
        Row.DecValue := 1.5;
        Row.BoolValue := true;
        Row.Insert();
    end;

    // The host opened on an empty table; then First on the part; then each read.
    [Test]
    procedure Card_NoRow_OpenView_First()
    var
        Pg: TestPage "TP Cue Host Card";
    begin
        Initialize(false);
        Pg.OpenView();
        if Pg.Lines.First() then;
        Assert.AreEqual(
            'Int=0; ' +
            'Text=0; ' +
            'Dec=0; ' +
            'Bool=0; ' +
            'IntAsInteger=0; ' +
            'TextAsInteger=0; ' +
            'BoolAsBoolean=error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.; ' +
            'IntEqualsZero=equal; ' +
            'IntEqualsEmpty=error TestAssertEquals: AssertEquals for Field: CueInt Expected = '''', Actual = ''0''; ' +
            'TextEqualsZero=equal; ' +
            'TextEqualsEmpty=error TestAssertEquals: AssertEquals for Field: CueText Expected = '''', Actual = ''0''; ',
            ReadAll(Pg), 'Each read');
        Pg.Close();
    end;

    // The host opened on an empty table; then GoToKey on the part; then each read.
    [Test]
    procedure Card_NoRow_OpenView_GoToKey()
    var
        Pg: TestPage "TP Cue Host Card";
    begin
        Initialize(false);
        Pg.OpenView();
        if Pg.Lines.GoToKey('L2') then;
        Assert.AreEqual(
            'Int=0; ' +
            'Text=0; ' +
            'Dec=0; ' +
            'Bool=0; ' +
            'IntAsInteger=0; ' +
            'TextAsInteger=0; ' +
            'BoolAsBoolean=error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.; ' +
            'IntEqualsZero=equal; ' +
            'IntEqualsEmpty=error TestAssertEquals: AssertEquals for Field: CueInt Expected = '''', Actual = ''0''; ' +
            'TextEqualsZero=equal; ' +
            'TextEqualsEmpty=error TestAssertEquals: AssertEquals for Field: CueText Expected = '''', Actual = ''0''; ',
            ReadAll(Pg), 'Each read');
        Pg.Close();
    end;

    // The host opened on an empty table; then Action on the part; then each read.
    [Test]
    procedure Card_NoRow_OpenView_Action()
    var
        Pg: TestPage "TP Cue Host Card";
    begin
        Initialize(false);
        Pg.OpenView();
        Pg.Lines.DoNothing.Invoke();
        Assert.AreEqual(
            'Int=0; ' +
            'Text=0; ' +
            'Dec=0; ' +
            'Bool=0; ' +
            'IntAsInteger=0; ' +
            'TextAsInteger=0; ' +
            'BoolAsBoolean=error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.; ' +
            'IntEqualsZero=equal; ' +
            'IntEqualsEmpty=error TestAssertEquals: AssertEquals for Field: CueInt Expected = '''', Actual = ''0''; ' +
            'TextEqualsZero=equal; ' +
            'TextEqualsEmpty=error TestAssertEquals: AssertEquals for Field: CueText Expected = '''', Actual = ''0''; ',
            ReadAll(Pg), 'Each read');
        Pg.Close();
    end;

    // The host opened on an empty table; then Filter on the part; then each read.
    [Test]
    procedure Card_NoRow_OpenView_Filter()
    var
        Pg: TestPage "TP Cue Host Card";
    begin
        Initialize(false);
        Pg.OpenView();
        Pg.Lines.Filter.SetFilter("No.", 'L2');
        Assert.AreEqual(
            'Int=0; ' +
            'Text=0; ' +
            'Dec=0; ' +
            'Bool=0; ' +
            'IntAsInteger=0; ' +
            'TextAsInteger=0; ' +
            'BoolAsBoolean=error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.; ' +
            'IntEqualsZero=equal; ' +
            'IntEqualsEmpty=error TestAssertEquals: AssertEquals for Field: CueInt Expected = '''', Actual = ''0''; ' +
            'TextEqualsZero=equal; ' +
            'TextEqualsEmpty=error TestAssertEquals: AssertEquals for Field: CueText Expected = '''', Actual = ''0''; ',
            ReadAll(Pg), 'Each read');
        Pg.Close();
    end;

    // The host opened on an empty table; then BoxNext on the part; then each read.
    [Test]
    procedure Card_NoRow_OpenView_BoxNext()
    var
        Pg: TestPage "TP Cue Host Card";
    begin
        Initialize(false);
        Pg.OpenView();
        if Pg.Box.Next() then;
        Assert.AreEqual(
            'Int=0; ' +
            'Text=0; ' +
            'Dec=0; ' +
            'Bool=0; ' +
            'IntAsInteger=0; ' +
            'TextAsInteger=0; ' +
            'BoolAsBoolean=error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.; ' +
            'IntEqualsZero=equal; ' +
            'IntEqualsEmpty=error TestAssertEquals: AssertEquals for Field: CueInt Expected = '''', Actual = ''0''; ' +
            'TextEqualsZero=equal; ' +
            'TextEqualsEmpty=error TestAssertEquals: AssertEquals for Field: CueText Expected = '''', Actual = ''0''; ',
            ReadAll(Pg), 'Each read');
        Pg.Close();
    end;

    // A filter took the row of the host; then First on the part; then each read.
    [Test]
    procedure Card_FilterWithoutMatch_OpenView_First()
    var
        Pg: TestPage "TP Cue Host Card";
    begin
        Initialize(true);
        Pg.OpenView();
        Pg.Filter.SetFilter("No.", 'X');
        if Pg.Lines.First() then;
        Assert.AreEqual(
            'Int=; ' +
            'Text=0; ' +
            'Dec=; ' +
            'Bool=0; ' +
            'IntAsInteger=error Argument: Invalid Conversion. Source: String, Destination: NavInteger.; ' +
            'TextAsInteger=0; ' +
            'BoolAsBoolean=error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.; ' +
            'IntEqualsZero=error TestAssertEquals: AssertEquals for Field: CueInt Expected = ''0'', Actual = ''''; ' +
            'IntEqualsEmpty=equal; ' +
            'TextEqualsZero=equal; ' +
            'TextEqualsEmpty=error TestAssertEquals: AssertEquals for Field: CueText Expected = '''', Actual = ''0''; ',
            ReadAll(Pg), 'Each read');
        Pg.Close();
    end;

    // A filter took the row of the host; then GoToKey on the part; then each read.
    [Test]
    procedure Card_FilterWithoutMatch_OpenView_GoToKey()
    var
        Pg: TestPage "TP Cue Host Card";
    begin
        Initialize(true);
        Pg.OpenView();
        Pg.Filter.SetFilter("No.", 'X');
        if Pg.Lines.GoToKey('L2') then;
        Assert.AreEqual(
            'Int=; ' +
            'Text=0; ' +
            'Dec=; ' +
            'Bool=0; ' +
            'IntAsInteger=error Argument: Invalid Conversion. Source: String, Destination: NavInteger.; ' +
            'TextAsInteger=0; ' +
            'BoolAsBoolean=error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.; ' +
            'IntEqualsZero=error TestAssertEquals: AssertEquals for Field: CueInt Expected = ''0'', Actual = ''''; ' +
            'IntEqualsEmpty=equal; ' +
            'TextEqualsZero=equal; ' +
            'TextEqualsEmpty=error TestAssertEquals: AssertEquals for Field: CueText Expected = '''', Actual = ''0''; ',
            ReadAll(Pg), 'Each read');
        Pg.Close();
    end;

    // A filter took the row of the host; then Action on the part; then each read.
    [Test]
    procedure Card_FilterWithoutMatch_OpenView_Action()
    var
        Pg: TestPage "TP Cue Host Card";
    begin
        Initialize(true);
        Pg.OpenView();
        Pg.Filter.SetFilter("No.", 'X');
        Pg.Lines.DoNothing.Invoke();
        Assert.AreEqual(
            'Int=; ' +
            'Text=0; ' +
            'Dec=; ' +
            'Bool=0; ' +
            'IntAsInteger=error Argument: Invalid Conversion. Source: String, Destination: NavInteger.; ' +
            'TextAsInteger=0; ' +
            'BoolAsBoolean=error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.; ' +
            'IntEqualsZero=error TestAssertEquals: AssertEquals for Field: CueInt Expected = ''0'', Actual = ''''; ' +
            'IntEqualsEmpty=equal; ' +
            'TextEqualsZero=equal; ' +
            'TextEqualsEmpty=error TestAssertEquals: AssertEquals for Field: CueText Expected = '''', Actual = ''0''; ',
            ReadAll(Pg), 'Each read');
        Pg.Close();
    end;

    // A filter took the row of the host; then Filter on the part; then each read.
    [Test]
    procedure Card_FilterWithoutMatch_OpenView_Filter()
    var
        Pg: TestPage "TP Cue Host Card";
    begin
        Initialize(true);
        Pg.OpenView();
        Pg.Filter.SetFilter("No.", 'X');
        Pg.Lines.Filter.SetFilter("No.", 'L2');
        Assert.AreEqual(
            'Int=; ' +
            'Text=0; ' +
            'Dec=; ' +
            'Bool=0; ' +
            'IntAsInteger=error Argument: Invalid Conversion. Source: String, Destination: NavInteger.; ' +
            'TextAsInteger=0; ' +
            'BoolAsBoolean=error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.; ' +
            'IntEqualsZero=error TestAssertEquals: AssertEquals for Field: CueInt Expected = ''0'', Actual = ''''; ' +
            'IntEqualsEmpty=equal; ' +
            'TextEqualsZero=equal; ' +
            'TextEqualsEmpty=error TestAssertEquals: AssertEquals for Field: CueText Expected = '''', Actual = ''0''; ',
            ReadAll(Pg), 'Each read');
        Pg.Close();
    end;

    // A filter took the row of the host; then BoxNext on the part; then each read.
    [Test]
    procedure Card_FilterWithoutMatch_OpenView_BoxNext()
    var
        Pg: TestPage "TP Cue Host Card";
    begin
        Initialize(true);
        Pg.OpenView();
        Pg.Filter.SetFilter("No.", 'X');
        if Pg.Box.Next() then;
        Assert.AreEqual(
            'Int=; ' +
            'Text=0; ' +
            'Dec=; ' +
            'Bool=0; ' +
            'IntAsInteger=error Argument: Invalid Conversion. Source: String, Destination: NavInteger.; ' +
            'TextAsInteger=0; ' +
            'BoolAsBoolean=error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.; ' +
            'IntEqualsZero=error TestAssertEquals: AssertEquals for Field: CueInt Expected = ''0'', Actual = ''''; ' +
            'IntEqualsEmpty=equal; ' +
            'TextEqualsZero=equal; ' +
            'TextEqualsEmpty=error TestAssertEquals: AssertEquals for Field: CueText Expected = '''', Actual = ''0''; ',
            ReadAll(Pg), 'Each read');
        Pg.Close();
    end;

    local procedure ReadAll(var Pg: TestPage "TP Cue Host Card") Shown: Text
    begin
        Shown += 'Int=' + Read(Pg, 1) + '; ';
        Shown += 'Text=' + Read(Pg, 2) + '; ';
        Shown += 'Dec=' + Read(Pg, 3) + '; ';
        Shown += 'Bool=' + Read(Pg, 4) + '; ';
        Shown += 'IntAsInteger=' + Read(Pg, 5) + '; ';
        Shown += 'TextAsInteger=' + Read(Pg, 6) + '; ';
        Shown += 'BoolAsBoolean=' + Read(Pg, 7) + '; ';
        Shown += 'IntEqualsZero=' + Read(Pg, 8) + '; ';
        Shown += 'IntEqualsEmpty=' + Read(Pg, 9) + '; ';
        Shown += 'TextEqualsZero=' + Read(Pg, 10) + '; ';
        Shown += 'TextEqualsEmpty=' + Read(Pg, 11) + '; ';
    end;

    local procedure Read(var Pg: TestPage "TP Cue Host Card"; Cell: Integer): Text
    var
        Shown: Text;
        Done: Boolean;
    begin
        ClearLastError();
        case (Cell - 1) div 40 of
            0:
                Done := Try1(Pg, Cell, Shown);
        end;
        if Done then
            exit(Shown);
        exit('error ' + GetLastErrorCode() + ': ' + GetLastErrorText());
    end;

    [TryFunction]
    local procedure Try1(var Pg: TestPage "TP Cue Host Card"; Cell: Integer; var Shown: Text)
    begin
        Shown := 'equal';
        case Cell of
            1:
                Shown := Pg.CueInt.Value();
            2:
                Shown := Pg.CueText.Value();
            3:
                Shown := Pg.CueDec.Value();
            4:
                Shown := Pg.CueBool.Value();
            5:
                Shown := Format(Pg.CueInt.AsInteger(), 0, 9);
            6:
                Shown := Format(Pg.CueText.AsInteger(), 0, 9);
            7:
                Shown := Format(Pg.CueBool.AsBoolean(), 0, 9);
            8:
                Pg.CueInt.AssertEquals('0');
            9:
                Pg.CueInt.AssertEquals('');
            10:
                Pg.CueText.AssertEquals('0');
            11:
                Pg.CueText.AssertEquals('');
        end;
    end;
}

codeunit 70276 "TP Cue Host Document Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Assert: Codeunit Assert;

    local procedure Initialize(Stored: Boolean)
    var
        Row: Record "TP Cue Host Row";
        Line: Record "TP Cue Read Row";
    begin
        Row.DeleteAll();
        Line.DeleteAll();
        Line."No." := 'L1';
        Line.Insert();
        Line."No." := 'L2';
        Line.Insert();
        if not Stored then
            exit;
        Row."No." := 'R1';
        Row.IntValue := 5;
        Row.TextValue := 'Alpha';
        Row.DecValue := 1.5;
        Row.BoolValue := true;
        Row.Insert();
    end;

    // The host opened on an empty table; then First on the part; then each read.
    [Test]
    procedure Document_NoRow_OpenView_First()
    var
        Pg: TestPage "TP Cue Host Document";
    begin
        Initialize(false);
        Pg.OpenView();
        if Pg.Lines.First() then;
        Assert.AreEqual(
            'Int=0; ' +
            'Text=0; ' +
            'Dec=0; ' +
            'Bool=0; ' +
            'IntAsInteger=0; ' +
            'TextAsInteger=0; ' +
            'BoolAsBoolean=error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.; ' +
            'IntEqualsZero=equal; ' +
            'IntEqualsEmpty=error TestAssertEquals: AssertEquals for Field: CueInt Expected = '''', Actual = ''0''; ' +
            'TextEqualsZero=equal; ' +
            'TextEqualsEmpty=error TestAssertEquals: AssertEquals for Field: CueText Expected = '''', Actual = ''0''; ',
            ReadAll(Pg), 'Each read');
        Pg.Close();
    end;

    // The host opened on an empty table; then GoToKey on the part; then each read.
    [Test]
    procedure Document_NoRow_OpenView_GoToKey()
    var
        Pg: TestPage "TP Cue Host Document";
    begin
        Initialize(false);
        Pg.OpenView();
        if Pg.Lines.GoToKey('L2') then;
        Assert.AreEqual(
            'Int=0; ' +
            'Text=0; ' +
            'Dec=0; ' +
            'Bool=0; ' +
            'IntAsInteger=0; ' +
            'TextAsInteger=0; ' +
            'BoolAsBoolean=error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.; ' +
            'IntEqualsZero=equal; ' +
            'IntEqualsEmpty=error TestAssertEquals: AssertEquals for Field: CueInt Expected = '''', Actual = ''0''; ' +
            'TextEqualsZero=equal; ' +
            'TextEqualsEmpty=error TestAssertEquals: AssertEquals for Field: CueText Expected = '''', Actual = ''0''; ',
            ReadAll(Pg), 'Each read');
        Pg.Close();
    end;

    // The host opened on an empty table; then Action on the part; then each read.
    [Test]
    procedure Document_NoRow_OpenView_Action()
    var
        Pg: TestPage "TP Cue Host Document";
    begin
        Initialize(false);
        Pg.OpenView();
        Pg.Lines.DoNothing.Invoke();
        Assert.AreEqual(
            'Int=0; ' +
            'Text=0; ' +
            'Dec=0; ' +
            'Bool=0; ' +
            'IntAsInteger=0; ' +
            'TextAsInteger=0; ' +
            'BoolAsBoolean=error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.; ' +
            'IntEqualsZero=equal; ' +
            'IntEqualsEmpty=error TestAssertEquals: AssertEquals for Field: CueInt Expected = '''', Actual = ''0''; ' +
            'TextEqualsZero=equal; ' +
            'TextEqualsEmpty=error TestAssertEquals: AssertEquals for Field: CueText Expected = '''', Actual = ''0''; ',
            ReadAll(Pg), 'Each read');
        Pg.Close();
    end;

    // The host opened on an empty table; then Filter on the part; then each read.
    [Test]
    procedure Document_NoRow_OpenView_Filter()
    var
        Pg: TestPage "TP Cue Host Document";
    begin
        Initialize(false);
        Pg.OpenView();
        Pg.Lines.Filter.SetFilter("No.", 'L2');
        Assert.AreEqual(
            'Int=0; ' +
            'Text=0; ' +
            'Dec=0; ' +
            'Bool=0; ' +
            'IntAsInteger=0; ' +
            'TextAsInteger=0; ' +
            'BoolAsBoolean=error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.; ' +
            'IntEqualsZero=equal; ' +
            'IntEqualsEmpty=error TestAssertEquals: AssertEquals for Field: CueInt Expected = '''', Actual = ''0''; ' +
            'TextEqualsZero=equal; ' +
            'TextEqualsEmpty=error TestAssertEquals: AssertEquals for Field: CueText Expected = '''', Actual = ''0''; ',
            ReadAll(Pg), 'Each read');
        Pg.Close();
    end;

    // The host opened on an empty table; then BoxNext on the part; then each read.
    [Test]
    procedure Document_NoRow_OpenView_BoxNext()
    var
        Pg: TestPage "TP Cue Host Document";
    begin
        Initialize(false);
        Pg.OpenView();
        if Pg.Box.Next() then;
        Assert.AreEqual(
            'Int=0; ' +
            'Text=0; ' +
            'Dec=0; ' +
            'Bool=0; ' +
            'IntAsInteger=0; ' +
            'TextAsInteger=0; ' +
            'BoolAsBoolean=error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.; ' +
            'IntEqualsZero=equal; ' +
            'IntEqualsEmpty=error TestAssertEquals: AssertEquals for Field: CueInt Expected = '''', Actual = ''0''; ' +
            'TextEqualsZero=equal; ' +
            'TextEqualsEmpty=error TestAssertEquals: AssertEquals for Field: CueText Expected = '''', Actual = ''0''; ',
            ReadAll(Pg), 'Each read');
        Pg.Close();
    end;

    local procedure ReadAll(var Pg: TestPage "TP Cue Host Document") Shown: Text
    begin
        Shown += 'Int=' + Read(Pg, 1) + '; ';
        Shown += 'Text=' + Read(Pg, 2) + '; ';
        Shown += 'Dec=' + Read(Pg, 3) + '; ';
        Shown += 'Bool=' + Read(Pg, 4) + '; ';
        Shown += 'IntAsInteger=' + Read(Pg, 5) + '; ';
        Shown += 'TextAsInteger=' + Read(Pg, 6) + '; ';
        Shown += 'BoolAsBoolean=' + Read(Pg, 7) + '; ';
        Shown += 'IntEqualsZero=' + Read(Pg, 8) + '; ';
        Shown += 'IntEqualsEmpty=' + Read(Pg, 9) + '; ';
        Shown += 'TextEqualsZero=' + Read(Pg, 10) + '; ';
        Shown += 'TextEqualsEmpty=' + Read(Pg, 11) + '; ';
    end;

    local procedure Read(var Pg: TestPage "TP Cue Host Document"; Cell: Integer): Text
    var
        Shown: Text;
        Done: Boolean;
    begin
        ClearLastError();
        case (Cell - 1) div 40 of
            0:
                Done := Try1(Pg, Cell, Shown);
        end;
        if Done then
            exit(Shown);
        exit('error ' + GetLastErrorCode() + ': ' + GetLastErrorText());
    end;

    [TryFunction]
    local procedure Try1(var Pg: TestPage "TP Cue Host Document"; Cell: Integer; var Shown: Text)
    begin
        Shown := 'equal';
        case Cell of
            1:
                Shown := Pg.CueInt.Value();
            2:
                Shown := Pg.CueText.Value();
            3:
                Shown := Pg.CueDec.Value();
            4:
                Shown := Pg.CueBool.Value();
            5:
                Shown := Format(Pg.CueInt.AsInteger(), 0, 9);
            6:
                Shown := Format(Pg.CueText.AsInteger(), 0, 9);
            7:
                Shown := Format(Pg.CueBool.AsBoolean(), 0, 9);
            8:
                Pg.CueInt.AssertEquals('0');
            9:
                Pg.CueInt.AssertEquals('');
            10:
                Pg.CueText.AssertEquals('0');
            11:
                Pg.CueText.AssertEquals('');
        end;
    end;
}
