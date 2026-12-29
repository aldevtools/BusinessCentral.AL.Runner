/// <summary>Moves after an action left Rec on a stored row or blank, the xRec of OnInsertRecord when New() or a move saves the
/// line, and a table trigger on a page in another sort order (refused, runs last).</summary>
table 50120 "ANA Row"
{
    fields
    {
        field(1; "Head Code"; Code[10]) { }
        field(2; "Line No."; Integer) { }
        field(3; Name; Text[30]) { }
    }
    keys
    {
        key(PK; "Head Code", "Line No.") { }
    }
}

table 50121 "ANA Head"
{
    fields
    {
        field(1; Code; Code[10]) { }
    }
    keys
    {
        key(PK; Code) { }
    }
}

table 50122 "ANA Trigger Row"
{
    fields
    {
        field(1; "Head Code"; Code[10]) { }
        field(2; "Line No."; Integer) { }
        field(3; Name; Text[30]) { }
    }
    keys
    {
        key(PK; "Head Code", "Line No.") { }
    }

    trigger OnInsert()
    begin
    end;
}

codeunit 50120 "ANA Log"
{
    SingleInstance = true;

    var
        Entries: Text;

    procedure Clear()
    begin
        Entries := '';
    end;

    procedure Add(Number: Integer; XNumber: Integer; XName: Text; Below: Boolean)
    begin
        Entries += StrSubstNo('%1 x%2%3 %4;', Format(Number, 0, 9), Format(XNumber, 0, 9), XName, Format(Below, 0, 9));
    end;

    procedure Get(): Text
    begin
        exit(Entries);
    end;
}

page 50120 "ANA List"
{
    PageType = List;
    SourceTable = "ANA Row";
    AutoSplitKey = true;
    ApplicationArea = All;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field("Line No."; Rec."Line No.") { }
                field(Name; Rec.Name) { }
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(ToSecond)
            {
                trigger OnAction()
                begin
                    Rec.Get(Rec."Head Code", 30000);
                end;
            }
            action(Refresh)
            {
                trigger OnAction()
                begin
                    CurrPage.Update(false);
                end;
            }
        }
    }
}

page 50121 "ANA Part"
{
    PageType = ListPart;
    SourceTable = "ANA Row";
    AutoSplitKey = true;
    ApplicationArea = All;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field("Line No."; Rec."Line No.") { }
                field(Name; Rec.Name) { }
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(ToSecond)
            {
                trigger OnAction()
                begin
                    Rec.Get(Rec."Head Code", 30000);
                end;
            }
            action(Refresh)
            {
                trigger OnAction()
                begin
                    CurrPage.Update(false);
                end;
            }
        }
    }
}

page 50122 "ANA Card"
{
    PageType = Card;
    SourceTable = "ANA Head";
    ApplicationArea = All;

    layout
    {
        area(Content)
        {
            field(Code; Rec.Code) { }
            part(Lines; "ANA Part") { SubPageLink = "Head Code" = field(Code); }
        }
    }
}

page 50123 "ANA Insert List"
{
    PageType = List;
    SourceTable = "ANA Row";
    AutoSplitKey = true;
    DelayedInsert = true;
    ApplicationArea = All;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field("Line No."; Rec."Line No.") { }
                field(Name; Rec.Name) { }
            }
        }
    }

    trigger OnInsertRecord(BelowxRec: Boolean): Boolean
    var
        Log: Codeunit "ANA Log";
    begin
        Log.Add(Rec."Line No.", xRec."Line No.", xRec.Name, BelowxRec);
    end;
}

page 50124 "ANA Insert Part"
{
    PageType = ListPart;
    SourceTable = "ANA Row";
    AutoSplitKey = true;
    DelayedInsert = true;
    ApplicationArea = All;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field("Line No."; Rec."Line No.") { }
                field(Name; Rec.Name) { }
            }
        }
    }

    trigger OnInsertRecord(BelowxRec: Boolean): Boolean
    var
        Log: Codeunit "ANA Log";
    begin
        Log.Add(Rec."Line No.", xRec."Line No.", xRec.Name, BelowxRec);
    end;
}

page 50125 "ANA Insert Card"
{
    PageType = Card;
    SourceTable = "ANA Head";
    ApplicationArea = All;

    layout
    {
        area(Content)
        {
            field(Code; Rec.Code) { }
            part(Lines; "ANA Insert Part") { SubPageLink = "Head Code" = field(Code); }
        }
    }
}

page 50126 "ANA Trigger List"
{
    PageType = List;
    SourceTable = "ANA Trigger Row";
    SourceTableView = sorting("Head Code", "Line No.") order(descending);
    AutoSplitKey = true;
    ApplicationArea = All;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field("Line No."; Rec."Line No.") { }
                field(Name; Rec.Name) { }
            }
        }
    }
}

codeunit 50121 "ANA Tests"
{
    Subtype = Test;

    local procedure Seed(HeadCode: Code[10]; Numbers: List of [Integer])
    var
        Row: Record "ANA Row";
        Head: Record "ANA Head";
        Log: Codeunit "ANA Log";
        Number: Integer;
    begin
        Row.DeleteAll();
        Head.DeleteAll();
        Head.Code := 'H';
        Head.Insert();
        foreach Number in Numbers do begin
            Row.Init();
            Row."Head Code" := HeadCode;
            Row."Line No." := Number;
            Row.Name := 'r';
            Row.Insert();
        end;
        Log.Clear();
        Commit();
    end;

    local procedure SeedThree(HeadCode: Code[10])
    var
        Numbers: List of [Integer];
    begin
        Numbers.Add(10000);
        Numbers.Add(30000);
        Numbers.Add(50000);
        Seed(HeadCode, Numbers);
    end;

    local procedure Stored(Expected: Text)
    var
        Row: Record "ANA Row";
        Found: Text;
    begin
        if Row.FindSet() then
            repeat
                Found += Format(Row."Line No.", 0, 9) + Row.Name + ' ';
            until Row.Next() = 0;
        if Found.TrimEnd() <> Expected then
            Error('Stored: %1, expected: %2', Found, Expected);
    end;

    local procedure Logged(Expected: Text)
    var
        Log: Codeunit "ANA Log";
    begin
        if Log.Get() <> Expected then
            Error('Logged: %1, expected: %2', Log.Get(), Expected);
    end;

    local procedure Answer(Found: Boolean; Expected: Boolean)
    begin
        if Found <> Expected then
            Error('The move answered %1', Found);
    end;

    [Test]
    procedure List_ActionToRow_Next_New()
    var
        P: TestPage "ANA List";
    begin
        SeedThree('');
        P.OpenEdit();
        P.First();
        P.New();
        P.ToSecond.Invoke();
        Answer(P.Next(), true);
        P.New();
        P.Name.SetValue('n');
        P.Close();
        Stored('10000r 30000r 50000r 60000n');
    end;

    [Test]
    procedure List_ActionToRow_Previous_New()
    var
        P: TestPage "ANA List";
    begin
        SeedThree('');
        P.OpenEdit();
        P.First();
        P.New();
        P.ToSecond.Invoke();
        Answer(P.Previous(), true);
        P.New();
        P.Name.SetValue('n');
        P.Close();
        Stored('10000r 20000n 30000r 50000r');
    end;

    [Test]
    procedure List_ActionToRow_FindNext()
    var
        P: TestPage "ANA List";
    begin
        SeedThree('');
        P.OpenEdit();
        P.First();
        P.New();
        P.ToSecond.Invoke();
        Answer(P.FindNextField(P."Line No.", 50000), true);
        P.New();
        P.Name.SetValue('n');
        P.Close();
        Stored('10000r 30000r 50000r 60000n');
    end;

    [Test]
    procedure List_ActionBlankWithUpdate_Next_New()
    var
        P: TestPage "ANA List";
    begin
        SeedThree('');
        P.OpenEdit();
        P.First();
        P.New();
        P.Refresh.Invoke();
        Answer(P.Next(), false);
        P.New();
        P.Name.SetValue('n');
        P.Close();
        Stored('10000r 30000r 50000r 70000n');
    end;

    [Test]
    procedure Part_ActionToRow_Next_New()
    var
        P: TestPage "ANA Card";
    begin
        SeedThree('H');
        P.OpenEdit();
        P.Lines.First();
        P.Lines.New();
        P.Lines.ToSecond.Invoke();
        Answer(P.Lines.Next(), true);
        P.Lines.New();
        P.Lines.Name.SetValue('n');
        P.Close();
        Stored('10000r 30000r 50000r 60000n');
    end;

    [Test]
    procedure Part_ActionToRow_Previous_New()
    var
        P: TestPage "ANA Card";
    begin
        SeedThree('H');
        P.OpenEdit();
        P.Lines.First();
        P.Lines.New();
        P.Lines.ToSecond.Invoke();
        Answer(P.Lines.Previous(), true);
        P.Lines.New();
        P.Lines.Name.SetValue('n');
        P.Close();
        Stored('10000r 20000n 30000r 50000r');
    end;

    [Test]
    procedure List_XRecOfTheLineAMoveSaves()
    var
        P: TestPage "ANA Insert List";
    begin
        SeedThree('');
        P.OpenEdit();
        P.First();
        P.New();
        P.Name.SetValue('n');
        P.Next();
        P.Close();
        Logged('20000 x10000r true;');
    end;

    [Test]
    procedure Part_XRecOfTheLineAMoveSaves()
    var
        P: TestPage "ANA Insert Card";
    begin
        SeedThree('H');
        P.OpenEdit();
        P.Lines.First();
        P.Lines.New();
        P.Lines.Name.SetValue('n');
        P.Lines.Next();
        P.Close();
        Logged('20000 x10000r true;');
    end;

    [Test]
    procedure List_XRecAboveTheFirstRow()
    var
        P: TestPage "ANA Insert List";
        Empty: List of [Integer];
    begin
        Seed('', Empty);
        P.OpenEdit();
        P.New();
        P.Name.SetValue('a');
        Answer(P.Previous(), true);
        P.New();
        P.Name.SetValue('b');
        P.Close();
        Logged('20000 x0 true;13332 x20000a false;');
    end;

    // Corpus pull request 2824, cells X_*_LnModBefore_*: the row as it was when the move started the line.
    [Test]
    procedure List_XRecOfALineAMoveStarted_LastRowChanged()
    var
        Row: Record "ANA Row";
        P: TestPage "ANA Insert List";
    begin
        SeedThree('');
        P.OpenEdit();
        P.Last();
        Answer(P.Next(), true);
        Row.Get('', 50000);
        Row.Name := 'changed';
        Row.Modify();
        P.Name.SetValue('n');
        Answer(P.Previous(), true);
        P.Close();
        Logged('60000 x50000r true;');
    end;

    // The four sequences of issue 11899.
    [Test]
    procedure List_LineLeftWithoutAValueStays()
    begin
        LeftLine('new previous new', '10000r 14000r 19333n 30000r');
        LeftLine('new previous next', '10000r 14000r 22000n 30000r');
        LeftLine('new new previous', '10000r 14000r 19333n 30000r');
        LeftLine('new previous new new', '10000r 14000r 22000n 30000r');
    end;

    local procedure LeftLine(Steps: Text; Expected: Text)
    var
        P: TestPage "ANA List";
        Numbers: List of [Integer];
        Step: Text;
    begin
        Numbers.Add(10000);
        Numbers.Add(14000);
        Numbers.Add(30000);
        Seed('', Numbers);
        P.OpenEdit();
        P.First();
        P.Next();
        foreach Step in Steps.Split(' ') do
            case Step of
                'new':
                    P.New();
                'previous':
                    P.Previous();
                'next':
                    P.Next();
            end;
        P.Name.SetValue('n');
        P.Close();
        Stored(Expected);
    end;

    // Issue 11948: New() goes to the row the test stored where the line would start.
    [Test]
    procedure List_NewGoesToTheRowTheTestStored()
    var
        Row: Record "ANA Row";
        P: TestPage "ANA List";
        Numbers: List of [Integer];
    begin
        Numbers.Add(10);
        Numbers.Add(20);
        Seed('', Numbers);
        P.OpenEdit();
        P.First();
        P.New();
        P.Name.SetValue('n1');
        Row."Line No." := 17;
        Row.Insert();
        P.New();
        P.Name.SetValue('n2');
        P.Close();
        Stored('10r 15n1 17n2 20r');
    end;

    [Test]
    procedure List_OtherOrderTableOnInsert_Refused()
    var
        P: TestPage "ANA Trigger List";
    begin
        P.OpenEdit();
        P.New();
        P.Name.SetValue('n');
        P.Close();
    end;
}
