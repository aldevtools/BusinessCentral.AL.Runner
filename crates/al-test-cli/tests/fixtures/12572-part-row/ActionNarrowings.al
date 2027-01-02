// A temporary ListPart below its first row, rebuilt by the host's control OnValidate, and a host action whose body the test
// names. A test whose name ends in _Refused holds a shape no cell measured and main refuses; every other one gives its trace.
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
                        'RemoveThenHostUpdate':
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

    // A host CurrPage.Update in the action: served only alone, with the part as it was before the action.
    [Test]
    procedure HostUpdateAlone()
    begin
        Act(3, 2, 'HostUpdate', 3, 2, '', 'R2;A;R2;R3;R2;R1;|R2;');
    end;

    [Test]
    procedure HostUpdateTwice_Refused()
    begin
        Act(3, 2, 'HostUpdateTwice', 3, 2, '', '');
    end;

    [Test]
    procedure HostUpdateThenRefill_Refused()
    begin
        Act(3, 2, 'HostUpdateThenRefill', 3, 2, '', '');
    end;

    [Test]
    procedure RefillThenHostUpdate_Refused()
    begin
        Act(3, 2, 'RefillThenHostUpdate', 3, 2, '', '');
    end;

    [Test]
    procedure FilterThenHostUpdate_Refused()
    begin
        Act(3, 2, 'FilterThenHostUpdate', 3, 2, '', '');
    end;

    [Test]
    procedure RemoveThenHostUpdate_Refused()
    begin
        Act(3, 2, 'RemoveThenHostUpdate', 3, 1, '', '');
    end;

    [Test]
    procedure PartUpdateThenHostUpdate_Refused()
    begin
        Act(3, 2, 'PartUpdateThenHostUpdate', 3, 2, 'F', '');
    end;

    [Test]
    procedure HostUpdateThenError_Refused()
    begin
        Act(3, 2, 'HostUpdateThenError', 3, 2, '', '');
    end;

    // main runs a host Update that finds the part's Rec on its first row, and its answer stays after the action.
    [Test]
    procedure RefillOnFirstThenHostUpdate()
    begin
        Act(3, 2, 'RefillThenHostUpdate', 3, 1, '', '?');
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
        Act(3, 2, 'RemoveFirst', 3, 2, '', '?');
    end;

    [Test]
    procedure TwentyFiveRowsFilledAgain()
    begin
        Act(25, 3, 'Refill', 25, 3, '', '?');
    end;

    [Test]
    procedure TwentyFiveRowsBecomeThree()
    begin
        Act(25, 3, 'Refill', 3, 3, '', '?');
    end;

    [Test]
    procedure UpdateTrueTwice()
    begin
        Act(3, 2, 'Refill', 3, 2, 'TT', '?');
    end;

    [Test]
    procedure UpdateTrueThenFalse()
    begin
        Act(3, 2, 'Refill', 3, 2, 'TF', '?');
    end;

    [Test]
    procedure UpdateFalseThenTrue()
    begin
        Act(3, 2, 'Refill', 3, 2, 'FT', '?');
    end;

    // The control set without an action, the code leaving Rec off the client's row.
    [Test]
    procedure FirstSetWithoutUpdate()
    begin
        Set(false, '', 3, 1, '', '?');
    end;

    [Test]
    procedure LaterSetWithoutUpdate()
    begin
        Set(true, '', 3, 1, '', 'B;b;R2;R2;R3;R2;R1;|R2;');
    end;

    [Test]
    procedure LaterSetWithTwoUpdates()
    begin
        Set(true, '', 3, 1, 'FF', '?');
    end;

    [Test]
    procedure LaterSetBelowWithoutUpdate()
    begin
        Set(true, '', 3, 3, '', '?');
    end;

    [Test]
    procedure LaterSetBelowWithUpdateTrue()
    begin
        Set(true, '', 3, 3, 'T', '?');
    end;

    [Test]
    procedure LaterSetAfterAnActionOnTheFirstRow()
    begin
        Set(true, 'First', 3, 1, '', '?');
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
        Set(true, 'Second', 1, 1, '', '?');
    end;

    [Test]
    procedure OneRowLeftWithUpdateTrue()
    begin
        Set(true, 'Second', 1, 1, 'T', '?');
    end;

    // A move in the part between the action and the set.
    [Test]
    procedure NextAfterActionThenSet()
    begin
        Set(true, 'SecondThenNext', 3, 1, '', '?');
    end;

    [Test]
    procedure NextAfterActionThenSetWithUpdateFalse()
    begin
        Set(true, 'SecondThenNext', 3, 1, 'F', '?');
    end;

    [Test]
    procedure NextAfterActionThenSetWithTwoUpdates()
    begin
        Set(true, 'SecondThenNext', 3, 1, 'TT', '?');
    end;

    [Test]
    procedure FirstAfterActionThenSet()
    begin
        Set(true, 'SecondThenFirst', 3, 2, '', '?');
    end;

    [Test]
    procedure NextAfterActionThenOneRowLeft()
    begin
        Set(true, 'SecondThenNext', 1, 1, 'F', '?');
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
        if Later then
            Card.Factor.SetValue(2);
        Log.PlanBody('');
        if ActionOn = 'First' then
            Card.Lines.First();
        if ActionOn <> '' then
            Card.Act.Invoke();
        if ActionOn in ['First', 'SecondThenNext'] then
            Card.Lines.Next();
        if ActionOn = 'SecondThenFirst' then
            Card.Lines.First();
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
        Log.Plan(Rows, Row, 'F');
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
