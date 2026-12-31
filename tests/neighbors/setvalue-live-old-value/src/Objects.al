enum 78750 "SVO Kind"
{
    value(0; Alpha) { }
    value(1; Beta) { }
}

table 78750 "SVO Line"
{
    fields
    {
        field(1; "No."; Integer) { }
        field(2; Name; Text[30]) { }
    }
    keys { key(PK; "No.") { } }
}

table 78751 "SVO Buffer"
{
    fields
    {
        field(1; "No."; Integer) { }
        field(2; Amount; Decimal) { }
        field(3; Label; Text[10]) { }
        field(4; Choice; Option) { OptionMembers = First,Second; }
        field(5; Kind; Enum "SVO Kind") { }
        field(6; Done; Boolean) { }
    }
    keys { key(PK; "No.") { } }
}

page 78750 "SVO Lines"
{
    PageType = List;
    SourceTable = "SVO Line";

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field("No."; Rec."No.") { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
            }
            field(Plain; Buf.Amount) { ApplicationArea = All; }
            field(PlainText; Buf.Label) { ApplicationArea = All; }
            field(Choice; Buf.Choice) { ApplicationArea = All; }
            field(Kind; Buf.Kind) { ApplicationArea = All; }
            field(Done; Buf.Done) { ApplicationArea = All; }
            field(Checked; Buf.Amount)
            {
                ApplicationArea = All;
                trigger OnValidate()
                begin
                    if Buf.Amount < 0 then
                        Error('no negative amount');
                    Seen := Buf.Amount;
                end;
            }
            field(Seen; Seen) { ApplicationArea = All; }
        }
    }

    actions
    {
        area(Processing)
        {
            action(DoIt)
            {
                ApplicationArea = All;
                trigger OnAction()
                begin
                    Log.Add('A;');
                end;
            }
        }
    }

    trigger OnInsertRecord(BelowxRec: Boolean): Boolean
    begin
        Log.Add('I;');
        exit(true);
    end;

    trigger OnModifyRecord(): Boolean
    begin
        Log.Add('M;');
        exit(true);
    end;

    var
        Buf: Record "SVO Buffer";
        Log: Codeunit "SVO Log";
        Seen: Decimal;
}

codeunit 78753 "SVO Log"
{
    SingleInstance = true;

    procedure Clear()
    begin
        Lines := '';
    end;

    procedure Add(Step: Text)
    begin
        Lines += Step;
    end;

    procedure Assert(Expected: Text)
    begin
        if Lines <> Expected then
            Error('log: %1, expected %2', Lines, Expected);
    end;

    var
        Lines: Text;
}

page 78752 "SVO Card"
{
    PageType = Card;
    SourceTable = "SVO Line";

    layout
    {
        area(Content)
        {
            field("No."; Rec."No.") { ApplicationArea = All; }
            field(Name; Rec.Name) { ApplicationArea = All; }
            field(Plain; Buf.Amount) { ApplicationArea = All; }
        }
    }

    var
        Buf: Record "SVO Buffer";
}

page 78753 "SVO Sheet"
{
    PageType = Worksheet;
    SourceTable = "SVO Line";

    layout
    {
        area(Content)
        {
            field(Plain; Buf.Amount) { ApplicationArea = All; }
            repeater(Rows)
            {
                field("No."; Rec."No.") { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
            }
        }
    }

    trigger OnInsertRecord(BelowxRec: Boolean): Boolean
    begin
        Log.Add('I;');
        exit(true);
    end;

    trigger OnModifyRecord(): Boolean
    begin
        Log.Add('M;');
        exit(true);
    end;

    var
        Buf: Record "SVO Buffer";
        Log: Codeunit "SVO Log";
}

codeunit 78752 "SVO Insert Tests"
{
    Subtype = Test;

    local procedure Init()
    var
        Line: Record "SVO Line";
        Log: Codeunit "SVO Log";
    begin
        Line.DeleteAll();
        Line."No." := 1;
        Line.Insert();
        Log.Clear();
    end;

    local procedure NewLine(var Lines: TestPage "SVO Lines")
    begin
        Init();
        Lines.OpenEdit();
        Lines.New();
        Lines."No.".SetValue(2);
        Lines.Plain.SetValue(5);
    end;

    [Test]
    procedure Close_ModifiesInsertedRow()
    var
        Lines: TestPage "SVO Lines";
        Log: Codeunit "SVO Log";
    begin
        NewLine(Lines);
        Log.Assert('I;');
        Lines.Close();
        Log.Assert('I;M;');
    end;

    [Test]
    procedure Action_ModifiesInsertedRow()
    var
        Lines: TestPage "SVO Lines";
        Log: Codeunit "SVO Log";
    begin
        NewLine(Lines);
        Lines.DoIt.Invoke();
        Log.Assert('I;M;A;');
        Lines.Close();
        Log.Assert('I;M;A;');
    end;

    [Test]
    procedure PartCall_ModifiesInsertedRow()
    var
        Host: TestPage "SVO Host";
        Log: Codeunit "SVO Log";
    begin
        Init();
        Host.OpenEdit();
        Host.Lines.New();
        Host.Lines."No.".SetValue(2);
        Host.Lines.Plain.SetValue(5);
        Host.Lines.First();
        Log.Assert('I;M;');
    end;

    [Test]
    [HandlerFunctions('SheetHandler')]
    procedure RunModalStatic_InsertsBeforeValidate()
    var
        Log: Codeunit "SVO Log";
    begin
        Init();
        Page.RunModal(Page::"SVO Sheet");
        Log.Assert('I;M;ok;');
    end;

    [Test]
    [HandlerFunctions('SheetHandler')]
    procedure RunModalVariable_InsertsBeforeValidate()
    var
        Sheet: Page "SVO Sheet";
        Log: Codeunit "SVO Log";
    begin
        Init();
        Sheet.RunModal();
        Log.Assert('I;M;ok;');
    end;

    [Test]
    procedure Card_KeyTyped_InsertsBeforeValidate()
    var
        Line: Record "SVO Line";
        Card: TestPage "SVO Card";
    begin
        Init();
        Card.OpenEdit();
        Card.New();
        Card."No.".SetValue(2);
        Card.Plain.SetValue(5);
        Line.Get(2);
    end;

    [Test]
    procedure Sheet_SameControlTwice()
    var
        Sheet: TestPage "SVO Sheet";
    begin
        Init();
        Sheet.OpenEdit();
        Sheet.New();
        Sheet.Name.SetValue('x');
        Sheet.Plain.SetValue(5);
        Sheet.Plain.SetValue(6);
    end;

    [ModalPageHandler]
    procedure SheetHandler(var Sheet: TestPage "SVO Sheet")
    var
        Log: Codeunit "SVO Log";
    begin
        Sheet.New();
        Sheet."No.".SetValue(2);
        Sheet.Plain.SetValue(5);
        Sheet.OK().Invoke();
        Log.Add('ok;');
    end;
}

page 78751 "SVO Host"
{
    PageType = Card;

    layout
    {
        area(Content)
        {
            part(Lines; "SVO Part Lines") { ApplicationArea = All; }
        }
    }
}

// The host's part. An expression control runs after New in a ListPart only.
page 78759 "SVO Part Lines"
{
    PageType = ListPart;
    SourceTable = "SVO Line";

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field("No."; Rec."No.") { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
            }
            field(Plain; Buf.Amount) { ApplicationArea = All; }
            field(Checked; Buf.Amount)
            {
                ApplicationArea = All;
                trigger OnValidate()
                begin
                    if Buf.Amount < 0 then
                        Error('no negative amount');
                    Seen := Buf.Amount;
                end;
            }
            field(Seen; Seen) { ApplicationArea = All; }
        }
    }

    trigger OnInsertRecord(BelowxRec: Boolean): Boolean
    begin
        Log.Add('I;');
        exit(true);
    end;

    trigger OnModifyRecord(): Boolean
    begin
        Log.Add('M;');
        exit(true);
    end;

    var
        Buf: Record "SVO Buffer";
        Log: Codeunit "SVO Log";
        Seen: Decimal;
}

// Shapes that run. No test here follows a refused one, so a pass stays clean.
codeunit 78750 "SVO Served Tests"
{
    Subtype = Test;

    local procedure Init()
    var
        Line: Record "SVO Line";
    begin
        Line.DeleteAll();
        Line."No." := 1;
        Line.Insert();
    end;

    local procedure NewLine(var Lines: TestPage "SVO Lines")
    begin
        Init();
        Lines.OpenEdit();
        Lines.New();
        Lines."No.".SetValue(2);
    end;

    local procedure FirstLine(var Lines: TestPage "SVO Lines")
    begin
        Init();
        Lines.OpenEdit();
        Lines.First();
    end;

    [Test]
    procedure ExistingRow_Decimal()
    var
        Lines: TestPage "SVO Lines";
    begin
        FirstLine(Lines);
        Lines.Plain.SetValue(5);
        Lines.Plain.AssertEquals(5);
    end;

    [Test]
    procedure ExistingRow_Text()
    var
        Lines: TestPage "SVO Lines";
    begin
        FirstLine(Lines);
        Lines.PlainText.SetValue('abc');
    end;

    [Test]
    procedure ExistingRow_Boolean()
    var
        Lines: TestPage "SVO Lines";
    begin
        FirstLine(Lines);
        Lines.Done.SetValue(true);
    end;

    [Test]
    procedure ExistingRow_OnValidateRaises()
    var
        Lines: TestPage "SVO Lines";
    begin
        FirstLine(Lines);
        Lines.Checked.SetValue(3);
        asserterror Lines.Checked.SetValue(-1);
        Lines.Checked.AssertEquals(3);
    end;

    [Test]
    procedure New_Text()
    var
        Lines: TestPage "SVO Lines";
    begin
        NewLine(Lines);
        Lines.PlainText.SetValue('abc');
    end;

    [Test]
    procedure New_Boolean()
    var
        Lines: TestPage "SVO Lines";
    begin
        NewLine(Lines);
        Lines.Done.SetValue(true);
    end;

    [Test]
    procedure New_OnValidateRuns()
    var
        Lines: TestPage "SVO Lines";
    begin
        NewLine(Lines);
        Lines.Checked.SetValue(7);
        Lines.Seen.AssertEquals(7);
    end;

    [Test]
    procedure Previous_AfterNext()
    var
        Line: Record "SVO Line";
        Lines: TestPage "SVO Lines";
    begin
        Init();
        Line."No." := 2;
        Line.Insert();
        Lines.OpenEdit();
        Lines.Next();
        Lines.Previous();
        Lines.Plain.SetValue(5);
    end;
}

// Shapes that stay not run.
codeunit 78751 "SVO Refused Tests"
{
    Subtype = Test;

    local procedure Init()
    var
        Line: Record "SVO Line";
    begin
        Line.DeleteAll();
        Line."No." := 1;
        Line.Insert();
    end;

    local procedure NewLine(var Lines: TestPage "SVO Lines")
    begin
        Init();
        Lines.OpenEdit();
        Lines.New();
        Lines."No.".SetValue(2);
    end;

    // A second, different expression control after New.
    [Test]
    procedure New_TwoExpressionControls()
    var
        Lines: TestPage "SVO Lines";
    begin
        Init();
        Lines.OpenEdit();
        Lines.New();
        Lines.Name.SetValue('x');
        Lines.Plain.SetValue(5);
        Lines.PlainText.SetValue('abc');
    end;

    [Test]
    procedure Part_New_TwoExpressionControls()
    var
        Host: TestPage "SVO Host";
    begin
        Init();
        Host.OpenEdit();
        Host.Lines.New();
        Host.Lines."No.".SetValue(2);
        Host.Lines.Plain.SetValue(5);
        Host.Lines.Checked.SetValue(7);
        Host.Lines.Seen.AssertEquals(7);
    end;

    // A Card without DelayedInsert with only a field outside the key typed: BC inserts while the field is typed.
    [Test]
    procedure Card_NonKeyTypedOnly()
    var
        Card: TestPage "SVO Card";
    begin
        Init();
        Card.OpenEdit();
        Card.New();
        Card.Name.SetValue('x');
        Card.Plain.SetValue(5);
    end;

    // The test's own read is still refused.
    [Test]
    procedure New_ReadBack()
    var
        Lines: TestPage "SVO Lines";
    begin
        NewLine(Lines);
        Lines.Plain.SetValue(5);
        Lines.Plain.AssertEquals(5);
    end;

    [Test]
    procedure New_OnValidateRaises()
    var
        Lines: TestPage "SVO Lines";
    begin
        NewLine(Lines);
        asserterror Lines.Checked.SetValue(-1);
    end;

    [Test]
    procedure New_UnconvertibleEntry()
    var
        Lines: TestPage "SVO Lines";
    begin
        NewLine(Lines);
        asserterror Lines.Plain.SetValue('not a number');
    end;

    [Test]
    procedure Part_New_OnValidateRaises()
    var
        Host: TestPage "SVO Host";
    begin
        Init();
        Host.OpenEdit();
        Host.Lines.New();
        Host.Lines."No.".SetValue(2);
        asserterror Host.Lines.Checked.SetValue(-1);
    end;

    // Option and Enum fields of a global record on a page with a source table: not run on an existing row either.
    [Test]
    procedure ExistingRow_Option()
    var
        Lines: TestPage "SVO Lines";
    begin
        Init();
        Lines.OpenEdit();
        Lines.First();
        Lines.Choice.SetValue('Second');
    end;

    [Test]
    procedure New_Enum()
    var
        Lines: TestPage "SVO Lines";
    begin
        NewLine(Lines);
        Lines.Kind.SetValue('Beta');
    end;
}
