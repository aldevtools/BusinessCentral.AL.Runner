// The observations a test makes, checked against the cells of probe PR 2201 (pages/parts/PartOpenMovedRecWalksUpdate.al).
codeunit 70809 "NB534F Check"
{
    SingleInstance = true;

    var
        Expected: Dictionary of [Text, Text];
        Seen: Dictionary of [Text, Text];

    procedure Start()
    begin
        Clear(Expected);
        Clear(Seen);
    end;

    procedure Observe(Name: Text; Value: Text)
    begin
        Seen.Set(Name, Value);
    end;

    procedure ObserveError(Name: Text)
    begin
        Seen.Set(Name, GetLastErrorText());
    end;

    procedure Expect(Name: Text; Value: Text)
    begin
        Expected.Set(Name, Value);
    end;

    procedure Verify()
    var
        Name: Text;
    begin
        foreach Name in Expected.Keys() do
            if not Seen.ContainsKey(Name) then
                Error('%1: not observed', Name)
            else if Seen.Get(Name) <> Expected.Get(Name) then
                Error('%1: expected [%2] but was [%3]', Name, Expected.Get(Name), Seen.Get(Name));
        foreach Name in Seen.Keys() do
            if not Expected.ContainsKey(Name) then
                Error('%1: BC observed no such value, got [%2]', Name, Seen.Get(Name));
    end;
}

// Rows numbered by No. with a second key on Seq (Seq = No.).
table 70800 "NB534F Seq Row"
{
    TableType = Temporary;

    fields
    {
        field(1; "No."; Integer) { }
        field(2; Seq; Integer) { }
    }

    keys
    {
        key(PK; "No.") { Clustered = true; }
        key(BySeq; Seq) { }
    }
}

// The host's rows.
table 70801 "NB534F Host Row"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; Code; Code[10]) { }
    }

    keys
    {
        key(PK; Code) { Clustered = true; }
    }
}

// The log (Add, Take) and the setup a test sets for its parts: Rows (N) and Target (R).
codeunit 70807 "NB534F Walker"
{
    SingleInstance = true;

    var
        Entries: Text;
        RowCount: Integer;
        TargetNo: Integer;

    procedure Add(Entry: Text)
    begin
        Entries += Entry + ';';
    end;

    procedure Take() Result: Text
    begin
        Result := Entries;
        Entries := '';
    end;

    procedure Setup(NewRows: Integer; NewTarget: Integer)
    begin
        RowCount := NewRows;
        TargetNo := NewTarget;
    end;

    // Fills rows 1 to Rows and gets row Target; logs Prefix and the row.
    procedure Fill(var Row: Record "NB534F Seq Row"; Prefix: Text)
    var
        No: Integer;
    begin
        for No := 1 to RowCount do begin
            Row.Init();
            Row."No." := No;
            Row.Seq := No;
            Row.Insert();
        end;
        Row.Get(TargetNo);
        Add(Prefix + Format(Row."No."));
    end;

    // Fills rows 1 to Rows and finds the first row (Rec stays on row 1); logs Prefix and the row.
    procedure FillStay(var Row: Record "NB534F Seq Row"; Prefix: Text)
    var
        No: Integer;
    begin
        for No := 1 to RowCount do begin
            Row.Init();
            Row."No." := No;
            Row.Seq := No;
            Row.Insert();
        end;
        Row.FindFirst();
        Add(Prefix + Format(Row."No."));
    end;
}

// A ListPart whose OnOpenPage fills rows 1 to Rows and gets row Target.
page 70802 "NB534F Moving Part"
{
    PageType = ListPart;
    SourceTable = "NB534F Seq Row";
    SourceTableTemporary = true;
    Editable = false;
    InsertAllowed = false;
    DeleteAllowed = false;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field("No."; Rec."No.") { ApplicationArea = All; Editable = false; }
            }
        }
    }

    trigger OnOpenPage()
    begin
        Walker.Fill(Rec, 'O');
    end;

    trigger OnAfterGetRecord()
    begin
        Walker.Add('P' + Format(Rec."No."));
    end;

    var
        Walker: Codeunit "NB534F Walker";

    procedure Ask(Who: Text; Save: Boolean)
    begin
        Walker.Add('U(' + Who + ')');
        CurrPage.Update(Save);
    end;
}

// A ListPart whose OnOpenPage fills rows 1 to Rows and finds row 1 (Rec does not move).
page 70803 "NB534F Staying Part"
{
    PageType = ListPart;
    SourceTable = "NB534F Seq Row";
    SourceTableTemporary = true;
    Editable = false;
    InsertAllowed = false;
    DeleteAllowed = false;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field("No."; Rec."No.") { ApplicationArea = All; Editable = false; }
            }
        }
    }

    trigger OnOpenPage()
    begin
        Walker.FillStay(Rec, 'O');
    end;

    trigger OnAfterGetRecord()
    begin
        Walker.Add('P' + Format(Rec."No."));
    end;

    var
        Walker: Codeunit "NB534F Walker";
}

// A ListPlus host of the moving part with the actions UpdFalse, UpdTrue and UpdNone, each logs A and calls CurrPage.Update.
page 70804 "NB534F Moving Host"
{
    PageType = ListPlus;
    SourceTable = "NB534F Host Row";
    InsertAllowed = false;
    DeleteAllowed = false;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            field(Code; Rec.Code) { ApplicationArea = All; }
            part(Lines; "NB534F Moving Part") { ApplicationArea = All; }
        }
    }

    actions
    {
        area(Processing)
        {
            action(UpdFalse)
            {
                ApplicationArea = All;

                trigger OnAction()
                var
                    Walker: Codeunit "NB534F Walker";
                begin
                    Walker.Add('A');
                    CurrPage.Update(false);
                end;
            }
            action(UpdTrue)
            {
                ApplicationArea = All;

                trigger OnAction()
                var
                    Walker: Codeunit "NB534F Walker";
                begin
                    Walker.Add('A');
                    CurrPage.Update(true);
                end;
            }
            action(UpdNone)
            {
                ApplicationArea = All;

                trigger OnAction()
                var
                    Walker: Codeunit "NB534F Walker";
                begin
                    Walker.Add('A');
                    CurrPage.Update();
                end;
            }
        }
    }
}

// A ListPlus host of the staying part with the actions UpdFalse and UpdTrue.
page 70805 "NB534F Staying Host"
{
    PageType = ListPlus;
    SourceTable = "NB534F Host Row";
    InsertAllowed = false;
    DeleteAllowed = false;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            field(Code; Rec.Code) { ApplicationArea = All; }
            part(Lines; "NB534F Staying Part") { ApplicationArea = All; }
        }
    }

    actions
    {
        area(Processing)
        {
            action(UpdFalse)
            {
                ApplicationArea = All;

                trigger OnAction()
                var
                    Walker: Codeunit "NB534F Walker";
                begin
                    Walker.Add('A');
                    CurrPage.Update(false);
                end;
            }
            action(UpdTrue)
            {
                ApplicationArea = All;

                trigger OnAction()
                var
                    Walker: Codeunit "NB534F Walker";
                begin
                    Walker.Add('A');
                    CurrPage.Update(true);
                end;
            }
        }
    }
}

// A ListPlus host of the moving part whose OnAfterGetRecord asks the part's Update(false); the action UpdFalse logs A and calls
// CurrPage.Update(false).
page 70806 "NB534F Ask Host"
{
    PageType = ListPlus;
    SourceTable = "NB534F Host Row";
    InsertAllowed = false;
    DeleteAllowed = false;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            field(Code; Rec.Code) { ApplicationArea = All; }
            part(Lines; "NB534F Moving Part") { ApplicationArea = All; }
        }
    }

    actions
    {
        area(Processing)
        {
            action(UpdFalse)
            {
                ApplicationArea = All;

                trigger OnAction()
                var
                    Walker: Codeunit "NB534F Walker";
                begin
                    Walker.Add('A');
                    CurrPage.Update(false);
                end;
            }
        }
    }

    trigger OnAfterGetRecord()
    begin
        CurrPage.Lines.Page.Ask('G', false);
    end;
}

// The steps the cells share: the setup, the calls of the part and of the host, and what they log.
codeunit 70811 "NB534F Steps"
{
    var
        Observer: Codeunit "NB534F Check";
        Walker: Codeunit "NB534F Walker";

    // Host rows A, B and C; rows 1 to Rows, the part's OnOpenPage gets row Target; an empty log.
    procedure Initialize(Rows: Integer; Target: Integer)
    var
        HostRow: Record "NB534F Host Row";
    begin
        Cleanup();
        Observer.Start();
        HostRow.Code := 'A';
        HostRow.Insert();
        HostRow.Code := 'B';
        HostRow.Insert();
        HostRow.Code := 'C';
        HostRow.Insert();
        Walker.Setup(Rows, Target);
        Walker.Take();
    end;

    // No host row stays for other files.
    procedure Cleanup()
    var
        HostRow: Record "NB534F Host Row";
    begin
        HostRow.DeleteAll();
    end;

    // One move of the part (1 First, 2 Last); false when it raises (the test records the error and goes on).
    [TryFunction]
    procedure TryMove(var Host: TestPage "NB534F Moving Host"; Op: Integer; var Result: Text)
    begin
        case Op of
            1:
                Result := Format(Host.Lines.First()) + '|' + Host.Lines."No.".Value();
            2:
                Result := Format(Host.Lines.Last()) + '|' + Host.Lines."No.".Value();
        end;
    end;

    procedure ObserveMove(var Host: TestPage "NB534F Moving Host"; Name: Text; Op: Integer)
    var
        Result: Text;
    begin
        if TryMove(Host, Op, Result) then
            Observer.Observe(Name, Result + '|' + Walker.Take())
        else begin
            Observer.ObserveError(Name + ' error');
            Observer.Observe(Name, Walker.Take());
        end;
    end;

    // One action of the moving host (1 UpdFalse, 2 UpdTrue, 3 UpdNone).
    [TryFunction]
    procedure TryAction(var Host: TestPage "NB534F Moving Host"; Op: Integer; var Result: Text)
    begin
        case Op of
            1:
                Host.UpdFalse.Invoke();
            2:
                Host.UpdTrue.Invoke();
            3:
                Host.UpdNone.Invoke();
        end;
        Result := Host.Lines."No.".Value();
    end;

    procedure ObserveAction(var Host: TestPage "NB534F Moving Host"; Name: Text; Op: Integer)
    var
        Result: Text;
    begin
        if TryAction(Host, Op, Result) then
            Observer.Observe(Name, Result + '|' + Walker.Take())
        else begin
            Observer.ObserveError(Name + ' error');
            Observer.Observe(Name, Walker.Take());
        end;
    end;

    // One action of the staying host (1 UpdFalse, 2 UpdTrue).
    [TryFunction]
    procedure TryStayAction(var Host: TestPage "NB534F Staying Host"; Op: Integer; var Result: Text)
    begin
        case Op of
            1:
                Host.UpdFalse.Invoke();
            2:
                Host.UpdTrue.Invoke();
        end;
        Result := Host.Lines."No.".Value();
    end;

    procedure ObserveStayAction(var Host: TestPage "NB534F Staying Host"; Name: Text; Op: Integer)
    var
        Result: Text;
    begin
        if TryStayAction(Host, Op, Result) then
            Observer.Observe(Name, Result + '|' + Walker.Take())
        else begin
            Observer.ObserveError(Name + ' error');
            Observer.Observe(Name, Walker.Take());
        end;
    end;

    // The UpdFalse action of the asking host.
    [TryFunction]
    procedure TryAskAction(var Host: TestPage "NB534F Ask Host"; var Result: Text)
    begin
        Host.UpdFalse.Invoke();
        Result := Host.Lines."No.".Value();
    end;

    procedure ObserveAskAction(var Host: TestPage "NB534F Ask Host"; Name: Text)
    var
        Result: Text;
    begin
        if TryAskAction(Host, Result) then
            Observer.Observe(Name, Result + '|' + Walker.Take())
        else begin
            Observer.ObserveError(Name + ' error');
            Observer.Observe(Name, Walker.Take());
        end;
    end;

    procedure Reads(Prefix: Text; FromNo: Integer; ToNo: Integer) Log: Text
    var
        No: Integer;
    begin
        if FromNo <= ToNo then
            for No := FromNo to ToNo do
                Log += Prefix + Format(No) + ';'
        else
            for No := FromNo downto ToNo do
                Log += Prefix + Format(No) + ';';
    end;
}

// The cell main refuses runs in a codeunit of its own: a refusal marks the tests after it of the same codeunit as ran-after-refused-step.
codeunit 70812 "NB534F Walk Last22 Tests"
{
    Subtype = Test;

    var
        Steps: Codeunit "NB534F Steps";
        Observer: Codeunit "NB534F Check";
        Walker: Codeunit "NB534F Walker";

    // Cell F1: the part's Last with 22 unread rows below the open's window (Rec on row 2 of 44); then Close.
    [Test]
    procedure OpenEdit_ListPart_Last_Unread22Below()
    var
        Host: TestPage "NB534F Moving Host";
    begin
        Steps.Initialize(44, 2);
        Host.OpenEdit();
        Host.Close();
        Walker.Take();
        Host.OpenEdit();
        Observer.Observe('open', Host.Lines."No.".Value() + '|' + Walker.Take());
        Steps.ObserveMove(Host, 'last', 2);
        Host.Close();
        Observer.Observe('close', Walker.Take());
        Steps.Cleanup();
        Observer.Expect('open', '2|O2;' + Steps.Reads('P', 2, 21) + 'P2;P1;');
        Observer.Expect('last', 'Yes|44|P2;' + Steps.Reads('P', 21, 44));
        Observer.Expect('close', '');
        Observer.Verify();
    end;
}

// The cell main refuses runs in a codeunit of its own: a refusal marks the tests after it of the same codeunit as ran-after-refused-step.
codeunit 70813 "NB534F Walk Last40 Tests"
{
    Subtype = Test;

    var
        Steps: Codeunit "NB534F Steps";
        Observer: Codeunit "NB534F Check";
        Walker: Codeunit "NB534F Walker";

    // Cell F1: the part's Last with 40 unread rows below the open's window (Rec on row 2 of 62); then Close.
    [Test]
    procedure OpenEdit_ListPart_Last_Unread40Below()
    var
        Host: TestPage "NB534F Moving Host";
    begin
        Steps.Initialize(62, 2);
        Host.OpenEdit();
        Host.Close();
        Walker.Take();
        Host.OpenEdit();
        Observer.Observe('open', Host.Lines."No.".Value() + '|' + Walker.Take());
        Steps.ObserveMove(Host, 'last', 2);
        Host.Close();
        Observer.Observe('close', Walker.Take());
        Steps.Cleanup();
        Observer.Expect('open', '2|O2;' + Steps.Reads('P', 2, 21) + 'P2;P1;');
        Observer.Expect('last', 'Yes|62|P2;' + Steps.Reads('P', 21, 62));
        Observer.Expect('close', '');
        Observer.Verify();
    end;
}

// The cell main refuses runs in a codeunit of its own: a refusal marks the tests after it of the same codeunit as ran-after-refused-step.
codeunit 70814 "NB534F Walk Last100 Tests"
{
    Subtype = Test;

    var
        Steps: Codeunit "NB534F Steps";
        Observer: Codeunit "NB534F Check";
        Walker: Codeunit "NB534F Walker";

    // Cell F1: the part's Last with 100 unread rows below the open's window (Rec on row 2 of 122); then Close.
    [Test]
    procedure OpenEdit_ListPart_Last_Unread100Below()
    var
        Host: TestPage "NB534F Moving Host";
    begin
        Steps.Initialize(122, 2);
        Host.OpenEdit();
        Host.Close();
        Walker.Take();
        Host.OpenEdit();
        Observer.Observe('open', Host.Lines."No.".Value() + '|' + Walker.Take());
        Steps.ObserveMove(Host, 'last', 2);
        Host.Close();
        Observer.Observe('close', Walker.Take());
        Steps.Cleanup();
        Observer.Expect('open', '2|O2;' + Steps.Reads('P', 2, 21) + 'P2;P1;');
        Observer.Expect('last', 'Yes|122|P2;' + Steps.Reads('P', 21, 122));
        Observer.Expect('close', '');
        Observer.Verify();
    end;
}

codeunit 70808 "NB534F Walk Update Tests"
{
    Subtype = Test;

    var
        Steps: Codeunit "NB534F Steps";
        Observer: Codeunit "NB534F Check";
        Walker: Codeunit "NB534F Walker";

    // Cell F2: the part's First with 22 unread rows above the open's window (Rec on row 43 of 48); then Close.
    [Test]
    procedure OpenEdit_ListPart_First_Unread22Above()
    var
        Host: TestPage "NB534F Moving Host";
    begin
        Steps.Initialize(48, 43);
        Host.OpenEdit();
        Host.Close();
        Walker.Take();
        Host.OpenEdit();
        Observer.Observe('open', Host.Lines."No.".Value() + '|' + Walker.Take());
        Steps.ObserveMove(Host, 'first', 1);
        Host.Close();
        Observer.Observe('close', Walker.Take());
        Steps.Cleanup();
        Observer.Expect('open', '43|O43;' + Steps.Reads('P', 43, 48) + Steps.Reads('P', 43, 23));
        Observer.Expect('first', 'Yes|1|P43;' + Steps.Reads('P', 23, 1));
        Observer.Expect('close', '');
        Observer.Verify();
    end;

    // Cell F2: the part's First with 40 unread rows above the open's window (Rec on row 61 of 66); then Close.
    [Test]
    procedure OpenEdit_ListPart_First_Unread40Above()
    var
        Host: TestPage "NB534F Moving Host";
    begin
        Steps.Initialize(66, 61);
        Host.OpenEdit();
        Host.Close();
        Walker.Take();
        Host.OpenEdit();
        Observer.Observe('open', Host.Lines."No.".Value() + '|' + Walker.Take());
        Steps.ObserveMove(Host, 'first', 1);
        Host.Close();
        Observer.Observe('close', Walker.Take());
        Steps.Cleanup();
        Observer.Expect('open', '61|O61;' + Steps.Reads('P', 61, 66) + Steps.Reads('P', 61, 41));
        Observer.Expect('first', 'Yes|1|P61;' + Steps.Reads('P', 41, 1));
        Observer.Expect('close', '');
        Observer.Verify();
    end;

    // Cell F2: the part's First with 100 unread rows above the open's window (Rec on row 121 of 126); then Close.
    [Test]
    procedure OpenEdit_ListPart_First_Unread100Above()
    var
        Host: TestPage "NB534F Moving Host";
    begin
        Steps.Initialize(126, 121);
        Host.OpenEdit();
        Host.Close();
        Walker.Take();
        Host.OpenEdit();
        Observer.Observe('open', Host.Lines."No.".Value() + '|' + Walker.Take());
        Steps.ObserveMove(Host, 'first', 1);
        Host.Close();
        Observer.Observe('close', Walker.Take());
        Steps.Cleanup();
        Observer.Expect('open', '121|O121;' + Steps.Reads('P', 121, 126) + Steps.Reads('P', 121, 101));
        Observer.Expect('first', 'Yes|1|P121;' + Steps.Reads('P', 101, 1));
        Observer.Expect('close', '');
        Observer.Verify();
    end;

    // Cell G1_HostAction_UpdateFalse: the host action that logs A and calls CurrPage.Update(false) (rows 1 to 30, Rec on row 2); then Close.
    [Test]
    procedure OpenEdit_G1_HostAction_UpdateFalse()
    var
        Host: TestPage "NB534F Moving Host";
    begin
        Steps.Initialize(30, 2);
        Host.OpenEdit();
        Host.Close();
        Walker.Take();
        Host.OpenEdit();
        Observer.Observe('open', Host.Lines."No.".Value() + '|' + Walker.Take());
        Steps.ObserveAction(Host, 'action', 1);
        Host.Close();
        Observer.Observe('close', Walker.Take());
        Steps.Cleanup();
        Observer.Expect('open', '2|O2;' + Steps.Reads('P', 2, 21) + 'P2;P1;');
        Observer.Expect('action', '2|P2;A;' + Steps.Reads('P', 2, 21) + 'P2;P1;');
        Observer.Expect('close', 'P2;');
        Observer.Verify();
    end;

    // Cell G2_HostAction_UpdateTrue: the host action that logs A and calls CurrPage.Update(true) (rows 1 to 30, Rec on row 2); then Close.
    [Test]
    procedure OpenEdit_G2_HostAction_UpdateTrue()
    var
        Host: TestPage "NB534F Moving Host";
    begin
        Steps.Initialize(30, 2);
        Host.OpenEdit();
        Host.Close();
        Walker.Take();
        Host.OpenEdit();
        Observer.Observe('open', Host.Lines."No.".Value() + '|' + Walker.Take());
        Steps.ObserveAction(Host, 'action', 2);
        Host.Close();
        Observer.Observe('close', Walker.Take());
        Steps.Cleanup();
        Observer.Expect('open', '2|O2;' + Steps.Reads('P', 2, 21) + 'P2;P1;');
        Observer.Expect('action', '2|P2;A;' + Steps.Reads('P', 2, 21) + 'P2;P1;');
        Observer.Expect('close', 'P2;');
        Observer.Verify();
    end;

    // Cell G3_HostAction_UpdateNoArgument: the host action that logs A and calls CurrPage.Update() (rows 1 to 30, Rec on row 2); then Close.
    [Test]
    procedure OpenEdit_G3_HostAction_UpdateNoArgument()
    var
        Host: TestPage "NB534F Moving Host";
    begin
        Steps.Initialize(30, 2);
        Host.OpenEdit();
        Host.Close();
        Walker.Take();
        Host.OpenEdit();
        Observer.Observe('open', Host.Lines."No.".Value() + '|' + Walker.Take());
        Steps.ObserveAction(Host, 'action', 3);
        Host.Close();
        Observer.Observe('close', Walker.Take());
        Steps.Cleanup();
        Observer.Expect('open', '2|O2;' + Steps.Reads('P', 2, 21) + 'P2;P1;');
        Observer.Expect('action', '2|P2;A;' + Steps.Reads('P', 2, 21) + 'P2;P1;');
        Observer.Expect('close', 'P2;');
        Observer.Verify();
    end;

    // Cell G4_StayingPart_UpdateFalse: control, the Update(false) action on a host whose part stays on row 1 (rows 1 to 30, Rec on row 1); then Close.
    [Test]
    procedure OpenEdit_G4_StayingPart_UpdateFalse()
    var
        Host: TestPage "NB534F Staying Host";
    begin
        Steps.Initialize(30, 1);
        Host.OpenEdit();
        Host.Close();
        Walker.Take();
        Host.OpenEdit();
        Observer.Observe('open', Host.Lines."No.".Value() + '|' + Walker.Take());
        Steps.ObserveStayAction(Host, 'action', 1);
        Host.Close();
        Observer.Observe('close', Walker.Take());
        Steps.Cleanup();
        Observer.Expect('open', '1|O1;' + Steps.Reads('P', 1, 20) + 'P1;');
        Observer.Expect('action', '1|A;' + Steps.Reads('P', 1, 20) + 'P1;');
        Observer.Expect('close', '');
        Observer.Verify();
    end;

    // Cell G5_StayingPart_UpdateTrue: control, the Update(true) action on a host whose part stays on row 1 (rows 1 to 30, Rec on row 1); then Close.
    [Test]
    procedure OpenEdit_G5_StayingPart_UpdateTrue()
    var
        Host: TestPage "NB534F Staying Host";
    begin
        Steps.Initialize(30, 1);
        Host.OpenEdit();
        Host.Close();
        Walker.Take();
        Host.OpenEdit();
        Observer.Observe('open', Host.Lines."No.".Value() + '|' + Walker.Take());
        Steps.ObserveStayAction(Host, 'action', 2);
        Host.Close();
        Observer.Observe('close', Walker.Take());
        Steps.Cleanup();
        Observer.Expect('open', '1|O1;' + Steps.Reads('P', 1, 20) + 'P1;');
        Observer.Expect('action', '1|A;' + Steps.Reads('P', 1, 20) + 'P1;');
        Observer.Expect('close', '');
        Observer.Verify();
    end;

    // Cell G6_AskingHost_UpdateFalse: the Update(false) action on a host whose OnAfterGetRecord asks the part's Update(false) (rows 1 to 30, Rec on row 2); then Close.
    [Test]
    procedure OpenEdit_G6_AskingHost_UpdateFalse()
    var
        Host: TestPage "NB534F Ask Host";
    begin
        Steps.Initialize(30, 2);
        Host.OpenEdit();
        Host.Close();
        Walker.Take();
        Host.OpenEdit();
        Observer.Observe('open', Host.Lines."No.".Value() + '|' + Walker.Take());
        Steps.ObserveAskAction(Host, 'action');
        Host.Close();
        Observer.Observe('close', Walker.Take());
        Steps.Cleanup();
        Observer.Expect('open', '2|O2;U(G);' + Steps.Reads('P', 2, 21) + 'P2;P1;P2;' + Steps.Reads('P', 2, 21) + 'P2;P1;');
        Observer.Expect('action', '2|P2;U(G);A;U(G);P2;U(G);' + Steps.Reads('P', 2, 21) + 'P2;P1;');
        Observer.Expect('close', 'P2;');
        Observer.Verify();
    end;
}
