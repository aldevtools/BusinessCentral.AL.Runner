// BC Documentation: https://learn.microsoft.com/en-us/dynamics365/business-central/dev-itpro/developer/triggers-auto/page/devenv-onopenpage-page-trigger
// Scope: in-scope
// Fixtures used: Probe Observer (69160); own tables, a walker and a tests codeunit, and pages of this app (ids 709xx)
// local object: what a moved-Rec ListPart reads and logs after the host's and the part's own moves in a sequence, after a host
//   action that calls CurrPage.Update(true) or CurrPage.Update() on an asking host, and when a host update comes from outside an
//   action.
// Probe (al-runner issue 10534, review of runner PR 10543, round 8d): round 8 and 8c measured single moves and single host
//   actions. This file measures, with a ListPart over a temporary source without a link (rows 1 to 30, Seq = No., its OnOpenPage
//   gets row 2) on a ListPlus host opened by OpenEdit (host rows A, B, C), unless stated:
//   - C1 on a plain host the host's Next, Next, then Previous; C2 on a plain host the part's Next, then the host's Next;
//   - C3 and C4 the same two sequences on a host whose OnAfterGetRecord asks the part's Update(false) through a procedure of
//     the part (log U(G));
//   - D1 on the asking host an action that logs A and calls CurrPage.Update(true); D2 the same with CurrPage.Update() (no
//     argument);
//   - F1 rows 1 to 10, Rec on row 2: a stored ListPart linked to the host's Code (SubPageLink; lines 1 to 10 of A, its
//     OnOpenPage gets line 2 of A), on a host whose Note field has an OnValidate that calls CurrPage.Update(true): a value
//     typed into the Note, then Close;
//   - F2 the same with the temporary unlinked ListPart (rows 1 to 10, Rec on row 2);
//   - F3 the temporary unlinked ListPart (rows 1 to 10, Rec on row 2) on a host whose action logs A and calls
//     CurrPage.Update(false) twice, then Close.
//   Log: O<n> where the part's OnOpenPage left Rec, P<n> for each OnAfterGetRecord of the part, A for the host's action, U(G)
//   for the host's ask. Each test opens the host once and closes it (a warm open), then observes the part's row and the log of
//   the second open, the result, the host's row, the part's row and the log of each call, and the log of Close.
// Result (the same on 27.5, 28.5 and 29.0): on the plain host the host's moves read nothing of the part, a part Next moves it
//   to row 3 and reads nothing, and the close reads the part's row (P2, or P3 after the part's Next). On the asking host each
//   host move reads the ask, P<row>, then the part's window again from its row (P2 to P21 and back to P1, or from P3 after the
//   part's Next, which itself reads nothing); the close reads the part's row. A host action on the asking host with
//   CurrPage.Update(true) or CurrPage.Update() logs P2;U(G);A;U(G);P2;U(G); then the window again from row 2, as with
//   Update(false); the close reads P2. With 10 rows and Rec on row 2, a host field whose OnValidate calls CurrPage.Update(true)
//   reads P2, then the window again (P2 to P10, then P2, P1), for the stored linked part and for the temporary unlinked part
//   alike; a host action that calls CurrPage.Update(false) twice reads P2, A, then the window once. The close reads P2.
// Not measured: a CardPart, a part with a link over a temporary source, other row counts or targets, a sort order other than the
//   primary key ascending, other host types, OpenView, a host with two parts, a host field with an OnValidate that calls
//   CurrPage.Update(false), a page or table extension.
// BC versions: 27-29

// Rows numbered by No. with a second key on Seq (Seq = No.).
table 70910 "NB534S Seq Row"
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

// The host's rows; Note has an OnValidate on the update hosts.
table 70911 "NB534S Host Row"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; Code; Code[10]) { }
        field(2; Note; Text[30]) { }
    }

    keys
    {
        key(PK; Code) { Clustered = true; }
    }
}

// Stored lines of a host row.
table 70912 "NB534S Line"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; Code; Code[10]) { }
        field(2; "No."; Integer) { }
    }

    keys
    {
        key(PK; Code, "No.") { Clustered = true; }
    }
}

// The log (Add, Take) and the setup a test sets for its parts: Rows (N) and Target (R).
codeunit 70952 "NB534S Walker"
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

    procedure Target(): Integer
    begin
        exit(TargetNo);
    end;

    // Fills rows 1 to Rows and gets row Target; logs Prefix and the row.
    procedure Fill(var Row: Record "NB534S Seq Row"; Prefix: Text)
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
}

// A ListPart whose OnOpenPage fills rows 1 to Rows and gets row Target.
page 70910 "NB534S Moving Part"
{
    PageType = ListPart;
    SourceTable = "NB534S Seq Row";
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
        Walker: Codeunit "NB534S Walker";

    procedure Ask(Who: Text; Save: Boolean)
    begin
        Walker.Add('U(' + Who + ')');
        CurrPage.Update(Save);
    end;
}

// A ListPart over the stored lines whose OnOpenPage gets line Target of A.
page 70911 "NB534S Linked Part"
{
    PageType = ListPart;
    SourceTable = "NB534S Line";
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
        Rec.Get('A', Walker.Target());
        Walker.Add('O' + Format(Rec."No."));
    end;

    trigger OnAfterGetRecord()
    begin
        Walker.Add('P' + Format(Rec."No."));
    end;

    var
        Walker: Codeunit "NB534S Walker";
}

// A ListPlus host of the moving part that asks nothing.
page 70912 "NB534S Plain Host"
{
    PageType = ListPlus;
    SourceTable = "NB534S Host Row";
    InsertAllowed = false;
    DeleteAllowed = false;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            field(Code; Rec.Code) { ApplicationArea = All; }
            part(Lines; "NB534S Moving Part") { ApplicationArea = All; }
        }
    }
}

// A ListPlus host of the moving part whose OnAfterGetRecord asks the part's Update(false); the actions UpdTrue and UpdNone log A and
// call CurrPage.Update(true) and CurrPage.Update().
page 70913 "NB534S Ask Host"
{
    PageType = ListPlus;
    SourceTable = "NB534S Host Row";
    InsertAllowed = false;
    DeleteAllowed = false;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            field(Code; Rec.Code) { ApplicationArea = All; }
            part(Lines; "NB534S Moving Part") { ApplicationArea = All; }
        }
    }

    actions
    {
        area(Processing)
        {
            action(UpdTrue)
            {
                ApplicationArea = All;

                trigger OnAction()
                var
                    Walker: Codeunit "NB534S Walker";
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
                    Walker: Codeunit "NB534S Walker";
                begin
                    Walker.Add('A');
                    CurrPage.Update();
                end;
            }
        }
    }

    trigger OnAfterGetRecord()
    begin
        CurrPage.Lines.Page.Ask('G', false);
    end;
}

// A ListPlus host of the stored linked part (SubPageLink Code = field(Code)) whose Note's OnValidate calls CurrPage.Update(true).
page 70914 "NB534S Linked Update Host"
{
    PageType = ListPlus;
    SourceTable = "NB534S Host Row";
    InsertAllowed = false;
    DeleteAllowed = false;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            field(Code; Rec.Code) { ApplicationArea = All; }
            field(Note; Rec.Note)
            {
                ApplicationArea = All;

                trigger OnValidate()
                begin
                    CurrPage.Update(true);
                end;
            }
            part(Lines; "NB534S Linked Part") { ApplicationArea = All; SubPageLink = Code = field(Code); }
        }
    }
}

// A ListPlus host of the moving part (no link) whose Note's OnValidate calls CurrPage.Update(true).
page 70915 "NB534S Moving Update Host"
{
    PageType = ListPlus;
    SourceTable = "NB534S Host Row";
    InsertAllowed = false;
    DeleteAllowed = false;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            field(Code; Rec.Code) { ApplicationArea = All; }
            field(Note; Rec.Note)
            {
                ApplicationArea = All;

                trigger OnValidate()
                begin
                    CurrPage.Update(true);
                end;
            }
            part(Lines; "NB534S Moving Part") { ApplicationArea = All; }
        }
    }
}

// A ListPlus host of the moving part whose action UpdTwice logs A and calls CurrPage.Update(false) twice.
page 70916 "NB534S Twice Host"
{
    PageType = ListPlus;
    SourceTable = "NB534S Host Row";
    InsertAllowed = false;
    DeleteAllowed = false;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            field(Code; Rec.Code) { ApplicationArea = All; }
            part(Lines; "NB534S Moving Part") { ApplicationArea = All; }
        }
    }

    actions
    {
        area(Processing)
        {
            action(UpdTwice)
            {
                ApplicationArea = All;

                trigger OnAction()
                var
                    Walker: Codeunit "NB534S Walker";
                begin
                    Walker.Add('A');
                    CurrPage.Update(false);
                    CurrPage.Update(false);
                end;
            }
        }
    }
}

codeunit 70953 "NB534S Sequence Tests"
{
    Subtype = Test;

    var
        Observer: Codeunit "Probe Observer";
        Walker: Codeunit "NB534S Walker";

    // Host rows A, B and C; lines 1 to Rows of A; rows 1 to Rows, the parts' OnOpenPage gets row Target; an empty log.
    local procedure Initialize(Rows: Integer; Target: Integer)
    var
        HostRow: Record "NB534S Host Row";
        Line: Record "NB534S Line";
        No: Integer;
    begin
        Cleanup();
        HostRow.Code := 'A';
        HostRow.Insert();
        HostRow.Code := 'B';
        HostRow.Insert();
        HostRow.Code := 'C';
        HostRow.Insert();
        for No := 1 to Rows do begin
            Line.Code := 'A';
            Line."No." := No;
            Line.Insert();
        end;
        Walker.Setup(Rows, Target);
        Walker.Take();
    end;

    // No host row or line stays for other files.
    local procedure Cleanup()
    var
        HostRow: Record "NB534S Host Row";
        Line: Record "NB534S Line";
    begin
        HostRow.DeleteAll();
        Line.DeleteAll();
    end;

    // One call of the test on the plain host (1 Next, 2 Previous, 3 the part's Next); false when it raises (the test records the error and goes on).
    [TryFunction]
    local procedure TryPlainHost(var Host: TestPage "NB534S Plain Host"; Op: Integer; var Result: Text)
    begin
        case Op of
            1:
                Result := Format(Host.Next()) + '|' + Host.Code.Value() + '|' + Host.Lines."No.".Value();
            2:
                Result := Format(Host.Previous()) + '|' + Host.Code.Value() + '|' + Host.Lines."No.".Value();
            3:
                Result := Format(Host.Lines.Next()) + '|' + Host.Code.Value() + '|' + Host.Lines."No.".Value();
        end;
    end;

    local procedure ObservePlainHost(var Host: TestPage "NB534S Plain Host"; Name: Text; Op: Integer)
    var
        Result: Text;
    begin
        if TryPlainHost(Host, Op, Result) then
            Observer.Observe(Name, Result + '|' + Walker.Take())
        else begin
            Observer.ObserveError(Name + ' error');
            Observer.Observe(Name, Walker.Take());
        end;
    end;

    // One call of the test on the asking host (1 Next, 2 Previous, 3 the part's Next, 4 UpdTrue, 5 UpdNone); false when it raises (the test records the error and goes on).
    [TryFunction]
    local procedure TryAskingHost(var Host: TestPage "NB534S Ask Host"; Op: Integer; var Result: Text)
    begin
        case Op of
            1:
                Result := Format(Host.Next()) + '|' + Host.Code.Value() + '|' + Host.Lines."No.".Value();
            2:
                Result := Format(Host.Previous()) + '|' + Host.Code.Value() + '|' + Host.Lines."No.".Value();
            3:
                Result := Format(Host.Lines.Next()) + '|' + Host.Code.Value() + '|' + Host.Lines."No.".Value();
            4:
                begin
                    Host.UpdTrue.Invoke();
                    Result := Host.Code.Value() + '|' + Host.Lines."No.".Value();
                end;
            5:
                begin
                    Host.UpdNone.Invoke();
                    Result := Host.Code.Value() + '|' + Host.Lines."No.".Value();
                end;
        end;
    end;

    local procedure ObserveAskingHost(var Host: TestPage "NB534S Ask Host"; Name: Text; Op: Integer)
    var
        Result: Text;
    begin
        if TryAskingHost(Host, Op, Result) then
            Observer.Observe(Name, Result + '|' + Walker.Take())
        else begin
            Observer.ObserveError(Name + ' error');
            Observer.Observe(Name, Walker.Take());
        end;
    end;

    // The UpdTwice action of the twice host.
    [TryFunction]
    local procedure TryTwice(var Host: TestPage "NB534S Twice Host"; var Result: Text)
    begin
        Host.UpdTwice.Invoke();
        Result := Host.Code.Value() + '|' + Host.Lines."No.".Value();
    end;

    local procedure ObserveTwice(var Host: TestPage "NB534S Twice Host"; Name: Text)
    var
        Result: Text;
    begin
        if TryTwice(Host, Result) then
            Observer.Observe(Name, Result + '|' + Walker.Take())
        else begin
            Observer.ObserveError(Name + ' error');
            Observer.Observe(Name, Walker.Take());
        end;
    end;

    // Cell C1: the plain host's Next twice, then its Previous (rows 1 to 30, Rec on row 2); then Close.
    [Test]
    procedure OpenEdit_PlainHost_NextNextPrevious()
    var
        Host: TestPage "NB534S Plain Host";
    begin
        Initialize(30, 2);
        Host.OpenEdit();
        Host.Close();
        Walker.Take();
        Host.OpenEdit();
        Observer.Observe('open', Host.Lines."No.".Value() + '|' + Walker.Take());
        ObservePlainHost(Host, 'next1', 1);
        ObservePlainHost(Host, 'next2', 1);
        ObservePlainHost(Host, 'previous', 2);
        Host.Close();
        Observer.Observe('close', Walker.Take());
        Cleanup();
        Observer.Expect('open', '2|O2;' + Reads('P', 2, 21) + 'P2;P1;');
        Observer.Expect('next1', 'Yes|B|2|');
        Observer.Expect('next2', 'Yes|C|2|');
        Observer.Expect('previous', 'Yes|B|2|');
        Observer.Expect('close', 'P2;');
        Observer.Verify();
    end;

    // Cell C2: the plain host: the part's Next, then the host's Next (rows 1 to 30, Rec on row 2); then Close.
    [Test]
    procedure OpenEdit_PlainHost_PartNextHostNext()
    var
        Host: TestPage "NB534S Plain Host";
    begin
        Initialize(30, 2);
        Host.OpenEdit();
        Host.Close();
        Walker.Take();
        Host.OpenEdit();
        Observer.Observe('open', Host.Lines."No.".Value() + '|' + Walker.Take());
        ObservePlainHost(Host, 'partnext', 3);
        ObservePlainHost(Host, 'hostnext', 1);
        Host.Close();
        Observer.Observe('close', Walker.Take());
        Cleanup();
        Observer.Expect('open', '2|O2;' + Reads('P', 2, 21) + 'P2;P1;');
        Observer.Expect('partnext', 'Yes|A|3|');
        Observer.Expect('hostnext', 'Yes|B|3|');
        Observer.Expect('close', 'P3;');
        Observer.Verify();
    end;

    // Cell C3: the asking host's Next twice, then its Previous (rows 1 to 30, Rec on row 2); then Close.
    [Test]
    procedure OpenEdit_AskHost_NextNextPrevious()
    var
        Host: TestPage "NB534S Ask Host";
    begin
        Initialize(30, 2);
        Host.OpenEdit();
        Host.Close();
        Walker.Take();
        Host.OpenEdit();
        Observer.Observe('open', Host.Lines."No.".Value() + '|' + Walker.Take());
        ObserveAskingHost(Host, 'next1', 1);
        ObserveAskingHost(Host, 'next2', 1);
        ObserveAskingHost(Host, 'previous', 2);
        Host.Close();
        Observer.Observe('close', Walker.Take());
        Cleanup();
        Observer.Expect('open', '2|O2;U(G);' + Reads('P', 2, 21) + 'P2;P1;P2;' + Reads('P', 2, 21) + 'P2;P1;');
        Observer.Expect('next1', 'Yes|B|2|U(G);P2;' + Reads('P', 2, 21) + 'P2;P1;');
        Observer.Expect('next2', 'Yes|C|2|U(G);P2;' + Reads('P', 2, 21) + 'P2;P1;');
        Observer.Expect('previous', 'Yes|B|2|U(G);P2;' + Reads('P', 2, 21) + 'P2;P1;');
        Observer.Expect('close', 'P2;');
        Observer.Verify();
    end;

    // Cell C4: the asking host: the part's Next, then the host's Next (rows 1 to 30, Rec on row 2); then Close.
    [Test]
    procedure OpenEdit_AskHost_PartNextHostNext()
    var
        Host: TestPage "NB534S Ask Host";
    begin
        Initialize(30, 2);
        Host.OpenEdit();
        Host.Close();
        Walker.Take();
        Host.OpenEdit();
        Observer.Observe('open', Host.Lines."No.".Value() + '|' + Walker.Take());
        ObserveAskingHost(Host, 'partnext', 3);
        ObserveAskingHost(Host, 'hostnext', 1);
        Host.Close();
        Observer.Observe('close', Walker.Take());
        Cleanup();
        Observer.Expect('open', '2|O2;U(G);' + Reads('P', 2, 21) + 'P2;P1;P2;' + Reads('P', 2, 21) + 'P2;P1;');
        Observer.Expect('partnext', 'Yes|A|3|');
        Observer.Expect('hostnext', 'Yes|B|3|U(G);P3;' + Reads('P', 3, 22) + 'P3;P2;P1;');
        Observer.Expect('close', 'P3;');
        Observer.Verify();
    end;

    // Cell D1: the asking host's action that logs A and calls CurrPage.Update(true) (rows 1 to 30, Rec on row 2); then Close.
    [Test]
    procedure OpenEdit_AskHost_Action_UpdateTrue()
    var
        Host: TestPage "NB534S Ask Host";
    begin
        Initialize(30, 2);
        Host.OpenEdit();
        Host.Close();
        Walker.Take();
        Host.OpenEdit();
        Observer.Observe('open', Host.Lines."No.".Value() + '|' + Walker.Take());
        ObserveAskingHost(Host, 'action', 4);
        Host.Close();
        Observer.Observe('close', Walker.Take());
        Cleanup();
        Observer.Expect('open', '2|O2;U(G);' + Reads('P', 2, 21) + 'P2;P1;P2;' + Reads('P', 2, 21) + 'P2;P1;');
        Observer.Expect('action', 'A|2|P2;U(G);A;U(G);P2;U(G);' + Reads('P', 2, 21) + 'P2;P1;');
        Observer.Expect('close', 'P2;');
        Observer.Verify();
    end;

    // Cell D2: the asking host's action that logs A and calls CurrPage.Update() (rows 1 to 30, Rec on row 2); then Close.
    [Test]
    procedure OpenEdit_AskHost_Action_UpdateNoArgument()
    var
        Host: TestPage "NB534S Ask Host";
    begin
        Initialize(30, 2);
        Host.OpenEdit();
        Host.Close();
        Walker.Take();
        Host.OpenEdit();
        Observer.Observe('open', Host.Lines."No.".Value() + '|' + Walker.Take());
        ObserveAskingHost(Host, 'action', 5);
        Host.Close();
        Observer.Observe('close', Walker.Take());
        Cleanup();
        Observer.Expect('open', '2|O2;U(G);' + Reads('P', 2, 21) + 'P2;P1;P2;' + Reads('P', 2, 21) + 'P2;P1;');
        Observer.Expect('action', 'A|2|P2;U(G);A;U(G);P2;U(G);' + Reads('P', 2, 21) + 'P2;P1;');
        Observer.Expect('close', 'P2;');
        Observer.Verify();
    end;

    // Cell F1: the stored linked ListPart (lines 1 to 10 of A, Rec on line 2) under a host whose Note's OnValidate calls CurrPage.Update(true): a value typed into the Note; then Close.
    [Test]
    procedure OpenEdit_LinkedStoredPart_HostNoteValidateUpdateTrue()
    var
        Host: TestPage "NB534S Linked Update Host";
    begin
        Initialize(10, 2);
        Host.OpenEdit();
        Host.Close();
        Walker.Take();
        Host.OpenEdit();
        Observer.Observe('open', Host.Lines."No.".Value() + '|' + Walker.Take());
        Host.Note.SetValue('X');
        Observer.Observe('setvalue', Host.Code.Value() + '|' + Host.Lines."No.".Value() + '|' + Walker.Take());
        Host.Close();
        Observer.Observe('close', Walker.Take());
        Cleanup();
        Observer.Expect('open', '2|O2;' + Reads('P', 2, 10) + 'P2;P1;');
        Observer.Expect('setvalue', 'A|2|P2;' + Reads('P', 2, 10) + 'P2;P1;');
        Observer.Expect('close', 'P2;');
        Observer.Verify();
    end;

    // Cell F2: the temporary unlinked ListPart (rows 1 to 10, Rec on row 2) under a host whose Note's OnValidate calls CurrPage.Update(true): a value typed into the Note; then Close.
    [Test]
    procedure OpenEdit_MovingPart_HostNoteValidateUpdateTrue()
    var
        Host: TestPage "NB534S Moving Update Host";
    begin
        Initialize(10, 2);
        Host.OpenEdit();
        Host.Close();
        Walker.Take();
        Host.OpenEdit();
        Observer.Observe('open', Host.Lines."No.".Value() + '|' + Walker.Take());
        Host.Note.SetValue('X');
        Observer.Observe('setvalue', Host.Code.Value() + '|' + Host.Lines."No.".Value() + '|' + Walker.Take());
        Host.Close();
        Observer.Observe('close', Walker.Take());
        Cleanup();
        Observer.Expect('open', '2|O2;' + Reads('P', 2, 10) + 'P2;P1;');
        Observer.Expect('setvalue', 'A|2|P2;' + Reads('P', 2, 10) + 'P2;P1;');
        Observer.Expect('close', 'P2;');
        Observer.Verify();
    end;

    // Cell F3: the temporary unlinked ListPart (rows 1 to 10, Rec on row 2) on a host whose action logs A and calls CurrPage.Update(false) twice; then Close.
    [Test]
    procedure OpenEdit_MovingPart_HostActionUpdateFalseTwice()
    var
        Host: TestPage "NB534S Twice Host";
    begin
        Initialize(10, 2);
        Host.OpenEdit();
        Host.Close();
        Walker.Take();
        Host.OpenEdit();
        Observer.Observe('open', Host.Lines."No.".Value() + '|' + Walker.Take());
        ObserveTwice(Host, 'action');
        Host.Close();
        Observer.Observe('close', Walker.Take());
        Cleanup();
        Observer.Expect('open', '2|O2;' + Reads('P', 2, 10) + 'P2;P1;');
        Observer.Expect('action', 'A|2|P2;A;' + Reads('P', 2, 10) + 'P2;P1;');
        Observer.Expect('close', 'P2;');
        Observer.Verify();
    end;

    // The log of reads of the rows FromNo to ToNo, in that order (P<n>; for each).
    local procedure Reads(Prefix: Text; FromNo: Integer; ToNo: Integer) Log: Text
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
