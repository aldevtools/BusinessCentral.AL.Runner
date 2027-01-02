// A temporary ListPart below its first row, rebuilt by the host's control OnValidate, and a host action whose body the test
// names. Every trace is Business Central's, unless a comment says that the test holds the answer the runner gave before and what
// Business Central gives (al-runner issue 13038). A test whose name ends in _Refused holds a shape of that issue it refuses.
codeunit 50110 "NRA Log"
{
    SingleInstance = true;

    var
        Entries: Text;
        ActionBody: Text;
        RowCount: Integer;
        StandOn: Integer;
        Updates: Text;

    /// <summary>The next fill of the part: its rows, the row it leaves Rec on, and its CurrPage.Update calls ('F' and 'T').</summary>
    procedure Plan(NewRowCount: Integer; NewStandOn: Integer; NewUpdates: Text)
    begin
        RowCount := NewRowCount;
        StandOn := NewStandOn;
        Updates := NewUpdates;
    end;

    procedure PlanBody(NewBody: Text)
    begin
        ActionBody := NewBody;
    end;

    procedure Body(): Text
    begin
        exit(ActionBody);
    end;

    procedure Rows(): Integer
    begin
        exit(RowCount);
    end;

    procedure Stand(): Integer
    begin
        exit(StandOn);
    end;

    procedure UpdateCalls(): Text
    begin
        exit(Updates);
    end;

    procedure Add(Entry: Text)
    begin
        Entries += Entry + ';';
    end;

    procedure Take() Result: Text
    begin
        Result := Entries;
        Entries := '';
    end;
}

table 50110 "NRA Head"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; "No."; Code[10]) { }
    }

    keys
    {
        key(PK; "No.") { Clustered = true; }
    }
}

table 50111 "NRA Row"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; "Line No."; Integer) { }
        field(2; Figure; Integer) { }
    }

    keys
    {
        key(PK; "Line No.") { Clustered = true; }
    }
}

page 50110 "NRA Part"
{
    PageType = ListPart;
    SourceTable = "NRA Row";
    SourceTableTemporary = true;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field("Line No."; Rec."Line No.") { ApplicationArea = All; }
                field(Figure; Rec.Figure) { ApplicationArea = All; }
            }
        }
    }

    var
        Log: Codeunit "NRA Log";
        Factor: Integer;

    trigger OnAfterGetRecord()
    begin
        Rec.Figure := Factor * 100 + Rec."Line No.";
        Log.Add('R' + Format(Rec."Line No."));
    end;

    procedure Build(NewFactor: Integer)
    var
        i: Integer;
    begin
        Factor := NewFactor;
        Log.Add('B');
        Rec.DeleteAll();
        for i := 1 to Log.Rows() do begin
            Rec.Init();
            Rec."Line No." := i;
            Rec.Insert();
        end;
        if Rec.Get(Log.Stand()) then;
        AskUpdates();
        Log.Add('b');
    end;

    procedure AskUpdates()
    var
        i: Integer;
    begin
        for i := 1 to StrLen(Log.UpdateCalls()) do
            CurrPage.Update(Log.UpdateCalls() [i] = 'T');
    end;

    procedure FilterRows()
    begin
        Rec.SetFilter("Line No.", '<=%1', 2);
    end;

    procedure Remove(LineNo: Integer)
    begin
        Rec.Get(LineNo);
        Rec.Delete();
        if Rec.Get(Log.Stand()) then;
    end;
}

page 50111 "NRA Card"
{
    PageType = Card;
    SourceTable = "NRA Head";

    layout
    {
        area(Content)
        {
            field(Factor; Factor)
            {
                ApplicationArea = All;

                trigger OnValidate()
                begin
                    CurrPage.Lines.Page.Build(Factor);
                end;
            }
            part(Lines; "NRA Part") { ApplicationArea = All; }
        }
    }

    actions
    {
        area(Processing)
        {
            action(Act)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Log.Add('A');
                    case Log.Body() of
                        'HostUpdate':
                            CurrPage.Update(false);
                        'HostUpdateTwice':
                            begin
                                CurrPage.Update(false);
                                CurrPage.Update(false);
                            end;
                        'HostUpdateThenRefill':
                            begin
                                CurrPage.Update(false);
                                CurrPage.Lines.Page.Build(7);
                            end;
                        'RefillThenHostUpdate':
                            begin
                                CurrPage.Lines.Page.Build(7);
                                CurrPage.Update(false);
                            end;
                        'FilterThenHostUpdate':
                            begin
                                CurrPage.Lines.Page.FilterRows();
                                CurrPage.Update(false);
                            end;
                        'HostUpdateThenRemove':
                            begin
                                CurrPage.Update(false);
                                CurrPage.Lines.Page.Remove(2);
                            end;
                        'PartUpdateThenHostUpdate':
                            begin
                                CurrPage.Lines.Page.AskUpdates();
                                CurrPage.Update(false);
                            end;
                        'HostUpdateThenError':
                            begin
                                CurrPage.Update(false);
                                Error('stop');
                            end;
                        'HostUpdateTrueThenRefill':
                            begin
                                CurrPage.Update(true);
                                CurrPage.Lines.Page.Build(7);
                            end;
                        'RemoveThenHostUpdate':
                            begin
                                CurrPage.Lines.Page.Remove(2);
                                CurrPage.Lines.Page.AskUpdates();
                                CurrPage.Update(false);
                            end;
                        'Refill':
                            CurrPage.Lines.Page.Build(7);
                        'RemoveFirst':
                            CurrPage.Lines.Page.Remove(1);
                    end;
                end;
            }
        }
    }

    var
        Log: Codeunit "NRA Log";
        Factor: Integer;

    trigger OnOpenPage()
    begin
        Factor := 1;
        CurrPage.Lines.Page.Build(Factor);
    end;
}

codeunit 50112 T
{
    Subtype = Test;

    var
        Log: Codeunit "NRA Log";

    // A host Update beside an Update of the part, with Rec left on another row, and with more than twenty rows.
    [Test]
    procedure UpdateTrueThenHostUpdate()
    begin
        Act(3, 2, 'RefillThenHostUpdate', 3, 2, 'T', 'R2;A;B;b;R2;R2;R3;R2;R1;|R2;');
    end;

    [Test]
    procedure HostUpdateThenUpdateTrue()
    begin
        Act(3, 2, 'HostUpdateThenRefill', 3, 2, 'T', 'R2;A;B;b;R2;R2;R3;R2;R1;|R2;');
    end;

    [Test]
    procedure TwoUpdatesThenHostUpdate()
    begin
        Act(3, 2, 'RefillThenHostUpdate', 3, 2, 'TF', 'R2;A;B;b;R2;R2;R3;R2;R1;|R2;');
    end;

    [Test]
    procedure UpdateTrueOnFirstThenHostUpdate()
    begin
        Act(3, 2, 'RefillThenHostUpdate', 3, 1, 'T', 'R2;A;B;b;R2;R2;R3;R2;R1;|R2;');
    end;

    [Test]
    procedure UpdateFalseOnFirstThenHostUpdate()
    begin
        Act(3, 2, 'RefillThenHostUpdate', 3, 1, 'F', 'R2;A;B;b;R2;R2;R2;R3;R2;R1;|R2;');
    end;

    [Test]
    procedure HostUpdateTrueThenRefillOnFirst()
    begin
        Act(3, 2, 'HostUpdateTrueThenRefill', 3, 1, '', 'R2;A;B;b;R2;R2;R3;R2;R1;|R2;');
    end;

    [Test]
    procedure TwentyFiveRowsThenHostUpdate()
    begin
        Act(25, 3, 'RefillThenHostUpdate', 25, 3, '',
            'R3;A;B;b;R3;R4;R5;R6;R7;R8;R9;R10;R11;R12;R13;R14;R15;R16;R17;R18;R19;R20;R21;R22;R3;R2;R1;|R3;');
    end;

    [Test]
    procedure TwentyFiveRowsUpdateTrueThenHostUpdate()
    begin
        Act(25, 3, 'RefillThenHostUpdate', 25, 3, 'T',
            'R3;A;B;b;R3;R3;R4;R5;R6;R7;R8;R9;R10;R11;R12;R13;R14;R15;R16;R17;R18;R19;R20;R21;R22;R3;R2;R1;|R3;');
    end;

    [Test]
    procedure TwentyFiveRowsOnFirstUpdateFalse()
    begin
        Act(25, 3, 'Refill', 25, 1, 'F',
            'R3;A;B;b;R3;R3;R3;R4;R5;R6;R7;R8;R9;R10;R11;R12;R13;R14;R15;R16;R17;R18;R19;R20;R21;R22;R3;R2;R1;|R3;');
    end;

    // The client's row gone beside a host Update: read from row one, with Rec left there and no Update of the part.
    [Test]
    procedure OneRowLeftThenHostUpdate()
    begin
        Act(3, 2, 'RefillThenHostUpdate', 1, 1, '', 'R2;A;B;b;R1;|');
    end;

    [Test]
    procedure NoRowLeftThenHostUpdate()
    begin
        Act(3, 2, 'RefillThenHostUpdate', 0, 1, '', 'R2;A;B;b;|');
    end;

    // A host CurrPage.Update in the action changes nothing in the reads of the part.
    [Test]
    procedure HostUpdateAlone()
    begin
        Act(3, 2, 'HostUpdate', 3, 2, '', 'R2;A;R2;R3;R2;R1;|R2;');
    end;

    [Test]
    procedure HostUpdateTwice()
    begin
        Act(3, 2, 'HostUpdateTwice', 3, 2, '', 'R2;A;R2;R3;R2;R1;|R2;');
    end;

    [Test]
    procedure HostUpdateThenRefill()
    begin
        Act(3, 2, 'HostUpdateThenRefill', 3, 2, '', 'R2;A;B;b;R2;R3;R2;R1;|R2;');
    end;

    [Test]
    procedure RefillThenHostUpdate()
    begin
        Act(3, 2, 'RefillThenHostUpdate', 3, 2, '', 'R2;A;B;b;R2;R3;R2;R1;|R2;');
    end;

    // Issue 13038: Business Central gives R2;A;R2;R3;R2;R1;|R2; (its client does not take the filter over).
    [Test]
    procedure FilterThenHostUpdate_Refused()
    begin
        Act(3, 2, 'FilterThenHostUpdate', 3, 2, '', '');
    end;

    // The host's Update, then the client's row removed.
    [Test]
    procedure HostUpdateThenRemove()
    begin
        Act(3, 2, 'HostUpdateThenRemove', 3, 1, '', 'R2;A;R1;R3;R1;|');
    end;

    [Test]
    procedure PartUpdateThenHostUpdate()
    begin
        Act(3, 2, 'PartUpdateThenHostUpdate', 3, 2, 'F', 'R2;A;R2;R2;R3;R2;R1;|R2;');
    end;

    [Test]
    procedure RefillOnFirstThenHostUpdate()
    begin
        Act(3, 2, 'RefillThenHostUpdate', 3, 1, '', 'R2;A;B;b;R2;R2;R3;R2;R1;|R2;');
    end;

    // The part after the action: from the row kept only while the rows down to it are the same.
    [Test]
    procedure RefillKeepsTheRow()
    begin
        Act(3, 2, 'Refill', 3, 2, '', 'R2;A;B;b;R2;R3;R2;R1;|R2;');
    end;

    [Test]
    procedure FirstRowRemoved()
    begin
        Act(3, 2, 'RemoveFirst', 3, 2, '', 'R2;A;R2;R3;R2;|');
    end;

    [Test]
    procedure TwentyFiveRowsFilledAgain()
    begin
        Act(25, 3, 'Refill', 25, 3, '',
            'R3;A;B;b;R3;R4;R5;R6;R7;R8;R9;R10;R11;R12;R13;R14;R15;R16;R17;R18;R19;R20;R21;R22;R3;R2;R1;|R3;');
    end;

    [Test]
    procedure TwentyFiveRowsBecomeThree()
    begin
        Act(25, 3, 'Refill', 3, 3, '', 'R3;A;B;b;R3;R2;R1;|R3;');
    end;

    [Test]
    procedure UpdateTrueTwice()
    begin
        Act(3, 2, 'Refill', 3, 2, 'TT', 'R2;A;B;b;R2;R2;R3;R2;R1;|R2;');
    end;

    [Test]
    procedure UpdateTrueThenFalse()
    begin
        Act(3, 2, 'Refill', 3, 2, 'TF', 'R2;A;B;b;R2;R2;R3;R2;R1;|R2;');
    end;

    [Test]
    procedure UpdateFalseThenTrue()
    begin
        Act(3, 2, 'Refill', 3, 2, 'FT', 'R2;A;B;b;R2;R2;R3;R2;R1;|R2;');
    end;

    // Not measured with Rec left off the client's row: the answer the runner gave before.
    [Test]
    procedure UpdateTrueTwiceOnTheFirstRow()
    begin
        Act(3, 2, 'Refill', 3, 1, 'TT', 'R2;A;B;b;R1;R2;R3;R1;|');
    end;

    // The control set without an action, the code leaving Rec off the client's row.
    [Test]
    procedure FirstSetWithoutUpdate()
    begin
        Set(false, '', 3, 1, '', 'B;b;R2;R2;R3;R2;R1;|R2;');
    end;

    [Test]
    procedure LaterSetWithoutUpdate()
    begin
        Set(true, '', 3, 1, '', 'B;b;R2;R2;R3;R2;R1;|R2;');
    end;

    [Test]
    procedure LaterSetWithTwoUpdates()
    begin
        Set(true, '', 3, 1, 'FF', 'B;b;R2;R2;R3;R2;R1;|R2;');
    end;

    [Test]
    procedure LaterSetBelowWithoutUpdate()
    begin
        Set(true, '', 3, 3, '', 'B;b;R2;R2;R3;R2;R1;|R2;');
    end;

    [Test]
    procedure LaterSetBelowWithUpdateTrue()
    begin
        Set(true, '', 3, 3, 'T', 'B;b;R2;R2;R3;R2;R1;|R2;');
    end;

    [Test]
    procedure LaterSetAfterAnActionOnTheFirstRow()
    begin
        Set(true, 'First', 3, 1, '', 'B;b;R2;R2;R3;R2;R1;|R2;');
    end;

    // Issue 13038: Business Central gives B;b;R2;R3;R2;R1;|R2;
    [Test]
    procedure SetAfterActionWithoutUpdateOnTheClientsRow()
    begin
        Set(true, 'Second', 3, 2, '', 'B;b;|');
    end;

    // Issue 13038: Business Central gives B;b;R3;R2;R1;|R3; The client stands on row three, where the earlier answer had row two.
    [Test]
    procedure NextAfterActionWithoutUpdateOnTheClientsRow()
    begin
        Set(true, 'SecondThenNext', 3, 3, '', 'B;b;R3;R3;R2;R1;|R3;');
    end;

    // No cell has an action before the first set: the answer given before.
    [Test]
    procedure ActionBeforeTheFirstSet()
    begin
        Set(true, 'BeforeSets', 3, 2, '', 'B;b;|');
    end;

    // Issue 13038: Business Central gives B;b;R1;R1;R2;R3;R1;|
    [Test]
    procedure ActionOnTheFirstRowThenSet()
    begin
        Set(true, 'FirstOnly', 3, 3, 'F', 'B;b;|');
    end;

    // Issue 13038: Business Central gives B;b;R1;R1;R2;R3;R1;|
    [Test]
    procedure PreviousAfterActionThenSet()
    begin
        Set(true, 'SecondThenPrevious', 3, 3, 'F', 'B;b;|');
    end;

    // Issue 13038: Business Central gives B;b;R3;R3;R2;R1;|R3;
    [Test]
    procedure LastAfterActionThenSet()
    begin
        Set(true, 'SecondThenLast', 3, 1, 'F', 'B;b;|');
    end;

    // After an action the part is left with one row, its own gone.
    [Test]
    procedure OneRowLeftWithUpdateFalse()
    begin
        Set(true, 'Second', 1, 1, 'F', 'B;b;R1;|');
    end;

    [Test]
    procedure OneRowLeftWithoutUpdate()
    begin
        Set(true, 'Second', 1, 1, '', 'B;b;R1;|');
    end;

    [Test]
    procedure OneRowLeftWithUpdateTrue()
    begin
        Set(true, 'Second', 1, 1, 'T', 'B;b;R1;|');
    end;

    // A move in the part between the action and the set.
    [Test]
    procedure NextAfterActionThenSet()
    begin
        Set(true, 'SecondThenNext', 3, 1, '', 'B;b;R3;R3;R2;R1;|R3;');
    end;

    [Test]
    procedure NextAfterActionThenSetWithUpdateFalse()
    begin
        Set(true, 'SecondThenNext', 3, 1, 'F', 'B;b;R3;R3;R2;R1;|R3;');
    end;

    [Test]
    procedure NextAfterActionThenSetWithTwoUpdates()
    begin
        Set(true, 'SecondThenNext', 3, 1, 'TT', 'B;b;R3;R3;R2;R1;|R3;');
    end;

    [Test]
    procedure FirstAfterActionThenSet()
    begin
        Set(true, 'SecondThenFirst', 3, 2, '', 'B;b;R1;R1;R2;R3;R1;|');
    end;

    [Test]
    procedure NextAfterActionThenOneRowLeft()
    begin
        Set(true, 'SecondThenNext', 1, 1, 'F', 'B;b;R1;|');
    end;

    // Issue 13038: Business Central gives the error, and reads the part again at the test's next step on the page.
    [Test]
    procedure HostUpdateThenError_Refused()
    begin
        asserterror Act(3, 2, 'HostUpdateThenError', 3, 2, '', '');
    end;

    // The answer given before. Issue 13038: Business Central reads the first row once more, R2;A;R1;R1;R3;R1;|, for an Update of
    // the part, and also for Rec left below the first row, where the host Update is refused.
    [Test]
    procedure RowRemovedUpdateThenHostUpdate()
    begin
        Act(3, 2, 'RemoveThenHostUpdate', 3, 1, 'F', 'R2;A;R1;R3;R1;|');
    end;

    [Test]
    procedure RowRemovedOnLastThenHostUpdate_Refused()
    begin
        Act(3, 2, 'RemoveThenHostUpdate', 3, 3, '', '');
    end;

    /// The client stands on row Row of a part of Rows rows; then an action of this body, whose fill is the one planned.
    local procedure Act(Rows: Integer; Row: Integer; Body: Text; NewRows: Integer; NewRow: Integer; Updates: Text; Expected: Text)
    var
        Card: TestPage "NRA Card";
        Trace: Text;
    begin
        Open(Card, Rows, Row);
        Card.Factor.SetValue(2);
        Log.PlanBody(Body);
        Log.Plan(NewRows, NewRow, Updates);
        if Log.Take() <> '' then;
        Card.Act.Invoke();
        Trace := Log.Take();
        Card.Close();
        Compare(Trace + '|' + Log.Take(), Expected);
    end;

    /// The client stands on row 2 of 3; the control is set (Later: a second time), after an action on the row ActionOn names.
    local procedure Set(Later: Boolean; ActionOn: Text; NewRows: Integer; NewRow: Integer; Updates: Text; Expected: Text)
    var
        Card: TestPage "NRA Card";
        Trace: Text;
    begin
        Open(Card, 3, 2);
        Log.PlanBody('');
        if ActionOn = 'BeforeSets' then
            Card.Act.Invoke();
        if Later then
            Card.Factor.SetValue(2);
        if ActionOn in ['First', 'FirstOnly'] then
            Card.Lines.First();
        if not (ActionOn in ['', 'BeforeSets']) then
            Card.Act.Invoke();
        if ActionOn in ['First', 'SecondThenNext'] then
            Card.Lines.Next();
        if ActionOn = 'SecondThenFirst' then
            Card.Lines.First();
        if ActionOn = 'SecondThenPrevious' then
            Card.Lines.Previous();
        if ActionOn = 'SecondThenLast' then
            Card.Lines.Last();
        Log.Plan(NewRows, NewRow, Updates);
        if Log.Take() <> '' then;
        Card.Factor.SetValue(3);
        Trace := Log.Take();
        Card.Close();
        Compare(Trace + '|' + Log.Take(), Expected);
    end;

    local procedure Open(var Card: TestPage "NRA Card"; Rows: Integer; Row: Integer)
    var
        Head: Record "NRA Head";
        i: Integer;
    begin
        Head.DeleteAll();
        Head."No." := 'H1';
        Head.Insert();
        Commit();
        Log.Plan(Rows, 1, 'F');
        Card.OpenEdit();
        for i := 2 to Row do
            Card.Lines.Next();
    end;

    local procedure Compare(Trace: Text; Expected: Text)
    begin
        if Trace <> Expected then
            Error('GOT<%1>', Trace);
    end;
}
