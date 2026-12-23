// BC Documentation: https://learn.microsoft.com/en-us/dynamics365/business-central/dev-itpro/developer/triggers-auto/page/devenv-onopenpage-page-trigger
// Scope: in-scope
// Fixtures used: Probe Observer (69160); own tables, a walker and a tests codeunit, and pages of this app (ids 709xx)
// local object: what a moved-Rec ListPart reads and logs after a call on its host or on itself at other positions and row counts
//   than 2 of 30, and what a stored linked part reads when its host returns to its first row over other line counts.
// Probe (al-runner issue 10534, review of runner PR 10543, round 8d): round 8 measured a host action, a part action, a host
//   action that calls CurrPage.Update(false) and a validated write only with Rec on row 2 of 30, and the host's return to a
//   stored linked part only with 5 lines and the part on line 2. This file measures the same calls, with a ListPart over a
//   temporary source without a link (rows 1 to N, Seq = No., an editable Note) on a ListPlus host opened by OpenEdit (host
//   rows A, B, C) whose part's OnOpenPage gets row R, at (N, R) = (10, 2), (60, 25) and (60, 58):
//   - A1 a host action that only logs A;
//   - A2 an action of the part that only logs B;
//   - A3 a host action that logs A and calls CurrPage.Update(false);
//   - A4 a value typed (SetValue) into the part's Note, whose OnValidate logs V<n>;
//   and the host's Next then Previous on a ListPlus host whose OnAfterGetRecord asks the part's Update(false), over a ListPart
//   over stored lines linked to the host's Code (SubPageLink; lines 11 to 10 + L of A and 21 to 20 + L of B, the part's
//   OnOpenPage gets line 10 + K of A):
//   - B1 L = 3, K = 2; B2 L = 8, K = 2; B3 L = 8, K = 7.
//   Log: O<n> where the part's OnOpenPage left Rec, P<n> for each OnAfterGetRecord of the part, A for the host's action, B for
//   the part's action, V<n> for the part's OnValidate, U(G) when the host asks the part's Update. Each test opens the host
//   once and closes it (a warm open), then observes the part's row and the log of the second open, the part's row and the log
//   of each call ("<part row>|<log>"; the host's moves add their result and the host's row), and the log of Close.
// Result (the same on 27.5, 28.5 and 29.0): the open reads the part's window from R on to R + 19 (or the last row), then R and
//   back to R - 20 (or row 1), at each of (N, R) = (10, 2), (60, 25) and (60, 58). A host action that only logs reads P<R>, runs
//   (A), then reads the window again as the open did; the same with CurrPage.Update(false) after the log. A part action reads
//   P<R> twice, runs (B), reads P<R>, then the window again. The close reads P<R> after each action. A validated write on the
//   part's field reads P<R>, runs OnValidate (V<R>), and the close reads nothing. With the stored linked part on the asking host
//   (lines 3 or 8 of host A, Rec on line 2 or 7), the open reads the ask, A's lines from Rec's on and back to the first, then
//   Rec's line and the same lines again; the host's Next reads the ask
//   and B's lines from the first, then the first again; the host's Previous reads the ask and A's lines from the last down to
//   the first, and the part stays on A's last line, which the close reads.
// Not measured: a CardPart, a part with a link over a temporary source, a sort order other than the primary key ascending, other
//   host types, OpenView, other (N, R) or (L, K) than the six and three above, the part's own moves, a page or table extension,
//   a host with two parts.
// BC versions: 27-29

// Rows numbered by No. with a second key on Seq (Seq = No.) and a Note.
table 70900 "NB534P Seq Row"
{
    TableType = Temporary;

    fields
    {
        field(1; "No."; Integer) { }
        field(2; Seq; Integer) { }
        field(3; Note; Text[30]) { }
    }

    keys
    {
        key(PK; "No.") { Clustered = true; }
        key(BySeq; Seq) { }
    }
}

// The host's rows.
table 70901 "NB534P Host Row"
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

// Stored lines of a host row.
table 70902 "NB534P Line"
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

// The log (Add, Take) and the setup a test sets for its parts: Rows (N) and Target (R, or K for the linked part).
codeunit 70950 "NB534P Walker"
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
    procedure Fill(var Row: Record "NB534P Seq Row"; Prefix: Text)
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

// A ListPart whose OnOpenPage fills rows 1 to Rows and gets row Target; an editable Note whose OnValidate logs V<n>, and an
// action that logs B.
page 70900 "NB534P Moving Part"
{
    PageType = ListPart;
    SourceTable = "NB534P Seq Row";
    SourceTableTemporary = true;
    Editable = true;
    InsertAllowed = false;
    DeleteAllowed = false;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field("No."; Rec."No.") { ApplicationArea = All; Editable = false; }
                field(Note; Rec.Note)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        Walker.Add('V' + Format(Rec."No."));
                    end;
                }
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(PartPing)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Walker.Add('B');
                end;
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
        Walker: Codeunit "NB534P Walker";
}

// A ListPlus host of the moving part with the actions Ping (logs A) and PingUpdate (logs A, calls CurrPage.Update(false)).
page 70901 "NB534P Moving Host"
{
    PageType = ListPlus;
    SourceTable = "NB534P Host Row";
    InsertAllowed = false;
    DeleteAllowed = false;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            field(Code; Rec.Code) { ApplicationArea = All; }
            part(Lines; "NB534P Moving Part") { ApplicationArea = All; }
        }
    }

    actions
    {
        area(Processing)
        {
            action(Ping)
            {
                ApplicationArea = All;

                trigger OnAction()
                var
                    Walker: Codeunit "NB534P Walker";
                begin
                    Walker.Add('A');
                end;
            }
            action(PingUpdate)
            {
                ApplicationArea = All;

                trigger OnAction()
                var
                    Walker: Codeunit "NB534P Walker";
                begin
                    Walker.Add('A');
                    CurrPage.Update(false);
                end;
            }
        }
    }
}

// A ListPart over the stored lines whose OnOpenPage gets line 10 + Target of A.
page 70902 "NB534P Linked Part"
{
    PageType = ListPart;
    SourceTable = "NB534P Line";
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
        Rec.Get('A', 10 + Walker.Target());
        Walker.Add('O' + Format(Rec."No."));
    end;

    trigger OnAfterGetRecord()
    begin
        Walker.Add('P' + Format(Rec."No."));
    end;

    var
        Walker: Codeunit "NB534P Walker";

    procedure Ask(Who: Text; Save: Boolean)
    begin
        Walker.Add('U(' + Who + ')');
        CurrPage.Update(Save);
    end;
}

// A ListPlus host of the stored linked part (SubPageLink Code = field(Code)) whose OnAfterGetRecord asks the part's Update(false).
page 70903 "NB534P Linked Host"
{
    PageType = ListPlus;
    SourceTable = "NB534P Host Row";
    InsertAllowed = false;
    DeleteAllowed = false;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            field(Code; Rec.Code) { ApplicationArea = All; }
            part(Lines; "NB534P Linked Part") { ApplicationArea = All; SubPageLink = Code = field(Code); }
        }
    }

    trigger OnAfterGetRecord()
    begin
        CurrPage.Lines.Page.Ask('G', false);
    end;
}

codeunit 70951 "NB534P Position Tests"
{
    Subtype = Test;

    var
        Observer: Codeunit "Probe Observer";
        Walker: Codeunit "NB534P Walker";

    // Host rows A, B and C; rows 1 to Rows, the part's OnOpenPage gets row Target; an empty log.
    local procedure Initialize(Rows: Integer; Target: Integer)
    var
        HostRow: Record "NB534P Host Row";
    begin
        Cleanup();
        HostRow.Code := 'A';
        HostRow.Insert();
        HostRow.Code := 'B';
        HostRow.Insert();
        HostRow.Code := 'C';
        HostRow.Insert();
        Walker.Setup(Rows, Target);
        Walker.Take();
    end;

    // Host rows A, B and C; Lines lines of A (11 up) and of B (21 up); the linked part's OnOpenPage gets line 10 + Target of A.
    local procedure InitializeLinked(Lines: Integer; Target: Integer)
    var
        HostRow: Record "NB534P Host Row";
        Line: Record "NB534P Line";
        No: Integer;
    begin
        Cleanup();
        HostRow.Code := 'A';
        HostRow.Insert();
        HostRow.Code := 'B';
        HostRow.Insert();
        HostRow.Code := 'C';
        HostRow.Insert();
        for No := 1 to Lines do begin
            Line.Code := 'A';
            Line."No." := 10 + No;
            Line.Insert();
            Line.Code := 'B';
            Line."No." := 20 + No;
            Line.Insert();
        end;
        Walker.Setup(Lines, Target);
        Walker.Take();
    end;

    // No host row or line stays for other files.
    local procedure Cleanup()
    var
        HostRow: Record "NB534P Host Row";
        Line: Record "NB534P Line";
    begin
        HostRow.DeleteAll();
        Line.DeleteAll();
    end;

    // One action (1 Ping, 2 the part's PartPing, 3 PingUpdate); false when it raises (the test records the error and goes on).
    [TryFunction]
    local procedure TryAction(var Host: TestPage "NB534P Moving Host"; Op: Integer; var Result: Text)
    begin
        case Op of
            1:
                Host.Ping.Invoke();
            2:
                Host.Lines.PartPing.Invoke();
            3:
                Host.PingUpdate.Invoke();
        end;
        Result := Host.Lines."No.".Value();
    end;

    local procedure ObserveAction(var Host: TestPage "NB534P Moving Host"; Name: Text; Op: Integer)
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

    // One move of the linked host (1 Next, 2 Previous).
    [TryFunction]
    local procedure TryMove(var Host: TestPage "NB534P Linked Host"; Op: Integer; var Result: Text)
    begin
        case Op of
            1:
                Result := Format(Host.Next()) + '|' + Host.Code.Value() + '|' + Host.Lines."No.".Value();
            2:
                Result := Format(Host.Previous()) + '|' + Host.Code.Value() + '|' + Host.Lines."No.".Value();
        end;
    end;

    local procedure ObserveMove(var Host: TestPage "NB534P Linked Host"; Name: Text; Op: Integer)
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

    // Cell A1: a host action that only logs A, rows 1 to 10, Rec on row 2; then Close.
    [Test]
    procedure OpenEdit_N10R2_HostAction_LogsA()
    var
        Host: TestPage "NB534P Moving Host";
    begin
        Initialize(10, 2);
        Host.OpenEdit();
        Host.Close();
        Walker.Take();
        Host.OpenEdit();
        Observer.Observe('open', Host.Lines."No.".Value() + '|' + Walker.Take());
        ObserveAction(Host, 'call', 1);
        Host.Close();
        Observer.Observe('close', Walker.Take());
        Cleanup();
        Observer.Expect('open', '2|O2;' + Reads('P', 2, 10) + 'P2;P1;');
        Observer.Expect('call', '2|P2;A;' + Reads('P', 2, 10) + 'P2;P1;');
        Observer.Expect('close', 'P2;');
        Observer.Verify();
    end;

    // Cell A2: an action of the part that only logs B, rows 1 to 10, Rec on row 2; then Close.
    [Test]
    procedure OpenEdit_N10R2_PartAction_LogsB()
    var
        Host: TestPage "NB534P Moving Host";
    begin
        Initialize(10, 2);
        Host.OpenEdit();
        Host.Close();
        Walker.Take();
        Host.OpenEdit();
        Observer.Observe('open', Host.Lines."No.".Value() + '|' + Walker.Take());
        ObserveAction(Host, 'call', 2);
        Host.Close();
        Observer.Observe('close', Walker.Take());
        Cleanup();
        Observer.Expect('open', '2|O2;' + Reads('P', 2, 10) + 'P2;P1;');
        Observer.Expect('call', '2|P2;P2;B;P2;' + Reads('P', 2, 10) + 'P2;P1;');
        Observer.Expect('close', 'P2;');
        Observer.Verify();
    end;

    // Cell A3: a host action that logs A and calls CurrPage.Update(false), rows 1 to 10, Rec on row 2; then Close.
    [Test]
    procedure OpenEdit_N10R2_HostAction_LogsAThenUpdateFalse()
    var
        Host: TestPage "NB534P Moving Host";
    begin
        Initialize(10, 2);
        Host.OpenEdit();
        Host.Close();
        Walker.Take();
        Host.OpenEdit();
        Observer.Observe('open', Host.Lines."No.".Value() + '|' + Walker.Take());
        ObserveAction(Host, 'call', 3);
        Host.Close();
        Observer.Observe('close', Walker.Take());
        Cleanup();
        Observer.Expect('open', '2|O2;' + Reads('P', 2, 10) + 'P2;P1;');
        Observer.Expect('call', '2|P2;A;' + Reads('P', 2, 10) + 'P2;P1;');
        Observer.Expect('close', 'P2;');
        Observer.Verify();
    end;

    // Cell A4: a value typed into the part's Note, whose OnValidate logs V<n>, rows 1 to 10, Rec on row 2; then Close.
    [Test]
    procedure OpenEdit_N10R2_PartField_ValidatedWrite()
    var
        Host: TestPage "NB534P Moving Host";
    begin
        Initialize(10, 2);
        Host.OpenEdit();
        Host.Close();
        Walker.Take();
        Host.OpenEdit();
        Observer.Observe('open', Host.Lines."No.".Value() + '|' + Walker.Take());
        Host.Lines.Note.SetValue('X');
        Observer.Observe('call', Host.Lines."No.".Value() + '|' + Walker.Take());
        Host.Close();
        Observer.Observe('close', Walker.Take());
        Cleanup();
        Observer.Expect('open', '2|O2;' + Reads('P', 2, 10) + 'P2;P1;');
        Observer.Expect('call', '2|P2;V2;');
        Observer.Expect('close', '');
        Observer.Verify();
    end;

    // Cell A1: a host action that only logs A, rows 1 to 60, Rec on row 25; then Close.
    [Test]
    procedure OpenEdit_N60R25_HostAction_LogsA()
    var
        Host: TestPage "NB534P Moving Host";
    begin
        Initialize(60, 25);
        Host.OpenEdit();
        Host.Close();
        Walker.Take();
        Host.OpenEdit();
        Observer.Observe('open', Host.Lines."No.".Value() + '|' + Walker.Take());
        ObserveAction(Host, 'call', 1);
        Host.Close();
        Observer.Observe('close', Walker.Take());
        Cleanup();
        Observer.Expect('open', '25|O25;' + Reads('P', 25, 44) + Reads('P', 25, 5));
        Observer.Expect('call', '25|P25;A;' + Reads('P', 25, 44) + Reads('P', 25, 5));
        Observer.Expect('close', 'P25;');
        Observer.Verify();
    end;

    // Cell A2: an action of the part that only logs B, rows 1 to 60, Rec on row 25; then Close.
    [Test]
    procedure OpenEdit_N60R25_PartAction_LogsB()
    var
        Host: TestPage "NB534P Moving Host";
    begin
        Initialize(60, 25);
        Host.OpenEdit();
        Host.Close();
        Walker.Take();
        Host.OpenEdit();
        Observer.Observe('open', Host.Lines."No.".Value() + '|' + Walker.Take());
        ObserveAction(Host, 'call', 2);
        Host.Close();
        Observer.Observe('close', Walker.Take());
        Cleanup();
        Observer.Expect('open', '25|O25;' + Reads('P', 25, 44) + Reads('P', 25, 5));
        Observer.Expect('call', '25|P25;P25;B;P25;' + Reads('P', 25, 44) + Reads('P', 25, 5));
        Observer.Expect('close', 'P25;');
        Observer.Verify();
    end;

    // Cell A3: a host action that logs A and calls CurrPage.Update(false), rows 1 to 60, Rec on row 25; then Close.
    [Test]
    procedure OpenEdit_N60R25_HostAction_LogsAThenUpdateFalse()
    var
        Host: TestPage "NB534P Moving Host";
    begin
        Initialize(60, 25);
        Host.OpenEdit();
        Host.Close();
        Walker.Take();
        Host.OpenEdit();
        Observer.Observe('open', Host.Lines."No.".Value() + '|' + Walker.Take());
        ObserveAction(Host, 'call', 3);
        Host.Close();
        Observer.Observe('close', Walker.Take());
        Cleanup();
        Observer.Expect('open', '25|O25;' + Reads('P', 25, 44) + Reads('P', 25, 5));
        Observer.Expect('call', '25|P25;A;' + Reads('P', 25, 44) + Reads('P', 25, 5));
        Observer.Expect('close', 'P25;');
        Observer.Verify();
    end;

    // Cell A4: a value typed into the part's Note, whose OnValidate logs V<n>, rows 1 to 60, Rec on row 25; then Close.
    [Test]
    procedure OpenEdit_N60R25_PartField_ValidatedWrite()
    var
        Host: TestPage "NB534P Moving Host";
    begin
        Initialize(60, 25);
        Host.OpenEdit();
        Host.Close();
        Walker.Take();
        Host.OpenEdit();
        Observer.Observe('open', Host.Lines."No.".Value() + '|' + Walker.Take());
        Host.Lines.Note.SetValue('X');
        Observer.Observe('call', Host.Lines."No.".Value() + '|' + Walker.Take());
        Host.Close();
        Observer.Observe('close', Walker.Take());
        Cleanup();
        Observer.Expect('open', '25|O25;' + Reads('P', 25, 44) + Reads('P', 25, 5));
        Observer.Expect('call', '25|P25;V25;');
        Observer.Expect('close', '');
        Observer.Verify();
    end;

    // Cell A1: a host action that only logs A, rows 1 to 60, Rec on row 58; then Close.
    [Test]
    procedure OpenEdit_N60R58_HostAction_LogsA()
    var
        Host: TestPage "NB534P Moving Host";
    begin
        Initialize(60, 58);
        Host.OpenEdit();
        Host.Close();
        Walker.Take();
        Host.OpenEdit();
        Observer.Observe('open', Host.Lines."No.".Value() + '|' + Walker.Take());
        ObserveAction(Host, 'call', 1);
        Host.Close();
        Observer.Observe('close', Walker.Take());
        Cleanup();
        Observer.Expect('open', '58|O58;P58;P59;P60;' + Reads('P', 58, 38));
        Observer.Expect('call', '58|P58;A;P58;P59;P60;' + Reads('P', 58, 38));
        Observer.Expect('close', 'P58;');
        Observer.Verify();
    end;

    // Cell A2: an action of the part that only logs B, rows 1 to 60, Rec on row 58; then Close.
    [Test]
    procedure OpenEdit_N60R58_PartAction_LogsB()
    var
        Host: TestPage "NB534P Moving Host";
    begin
        Initialize(60, 58);
        Host.OpenEdit();
        Host.Close();
        Walker.Take();
        Host.OpenEdit();
        Observer.Observe('open', Host.Lines."No.".Value() + '|' + Walker.Take());
        ObserveAction(Host, 'call', 2);
        Host.Close();
        Observer.Observe('close', Walker.Take());
        Cleanup();
        Observer.Expect('open', '58|O58;P58;P59;P60;' + Reads('P', 58, 38));
        Observer.Expect('call', '58|P58;P58;B;P58;P58;P59;P60;' + Reads('P', 58, 38));
        Observer.Expect('close', 'P58;');
        Observer.Verify();
    end;

    // Cell A3: a host action that logs A and calls CurrPage.Update(false), rows 1 to 60, Rec on row 58; then Close.
    [Test]
    procedure OpenEdit_N60R58_HostAction_LogsAThenUpdateFalse()
    var
        Host: TestPage "NB534P Moving Host";
    begin
        Initialize(60, 58);
        Host.OpenEdit();
        Host.Close();
        Walker.Take();
        Host.OpenEdit();
        Observer.Observe('open', Host.Lines."No.".Value() + '|' + Walker.Take());
        ObserveAction(Host, 'call', 3);
        Host.Close();
        Observer.Observe('close', Walker.Take());
        Cleanup();
        Observer.Expect('open', '58|O58;P58;P59;P60;' + Reads('P', 58, 38));
        Observer.Expect('call', '58|P58;A;P58;P59;P60;' + Reads('P', 58, 38));
        Observer.Expect('close', 'P58;');
        Observer.Verify();
    end;

    // Cell A4 at (60, 58) is no cell: BC 29.0.54011.55816 gave two results for its open (probe PR 2239 dropped it). The head
    // opens as the other cells at (60, 58) and takes the path of a part on its first row for the write.
    [Test]
    procedure OpenEdit_N60R58_PartField_ValidatedWrite()
    var
        Host: TestPage "NB534P Moving Host";
    begin
        Initialize(60, 58);
        Host.OpenEdit();
        Host.Close();
        Walker.Take();
        Host.OpenEdit();
        Observer.Observe('open', Host.Lines."No.".Value() + '|' + Walker.Take());
        Host.Lines.Note.SetValue('X');
        Observer.Observe('call', Host.Lines."No.".Value() + '|' + Walker.Take());
        Host.Close();
        Observer.Observe('close', Walker.Take());
        Cleanup();
        Observer.Expect('open', '58|O58;P58;P59;P60;P58;P57;P56;P55;P54;P53;P52;P51;P50;P49;P48;P47;P46;P45;P44;P43;P42;P41;P40;P39;P38;');
        Observer.Expect('call', '58|P58;V58;');
        Observer.Expect('close', '');
        Observer.Verify();
    end;

    // Cell B1: the stored linked part over 3 lines of A, Rec on line 12 (the line 2); the asking host's Next, then its Previous; then Close.
    [Test]
    procedure OpenEdit_LinkedAsk_Lines3_Part2_NextThenPrevious()
    var
        Host: TestPage "NB534P Linked Host";
    begin
        InitializeLinked(3, 2);
        Host.OpenEdit();
        Host.Close();
        Walker.Take();
        Host.OpenEdit();
        Observer.Observe('open', Host.Lines."No.".Value() + '|' + Walker.Take());
        ObserveMove(Host, 'hostnext', 1);
        ObserveMove(Host, 'hostprevious', 2);
        Host.Close();
        Observer.Observe('close', Walker.Take());
        Cleanup();
        Observer.Expect('open', '12|O12;U(G);P12;P13;P12;P11;P12;P12;P13;P12;P11;');
        Observer.Expect('hostnext', 'Yes|B|21|U(G);P21;P22;P23;P21;');
        Observer.Expect('hostprevious', 'Yes|A|13|U(G);P13;P12;P11;');
        Observer.Expect('close', 'P13;');
        Observer.Verify();
    end;

    // Cell B2: the stored linked part over 8 lines of A, Rec on line 12 (the line 2); the asking host's Next, then its Previous; then Close.
    [Test]
    procedure OpenEdit_LinkedAsk_Lines8_Part2_NextThenPrevious()
    var
        Host: TestPage "NB534P Linked Host";
    begin
        InitializeLinked(8, 2);
        Host.OpenEdit();
        Host.Close();
        Walker.Take();
        Host.OpenEdit();
        Observer.Observe('open', Host.Lines."No.".Value() + '|' + Walker.Take());
        ObserveMove(Host, 'hostnext', 1);
        ObserveMove(Host, 'hostprevious', 2);
        Host.Close();
        Observer.Observe('close', Walker.Take());
        Cleanup();
        Observer.Expect('open', '12|O12;U(G);' + Reads('P', 12, 18) + 'P12;P11;P12;' + Reads('P', 12, 18) + 'P12;P11;');
        Observer.Expect('hostnext', 'Yes|B|21|U(G);' + Reads('P', 21, 28) + 'P21;');
        Observer.Expect('hostprevious', 'Yes|A|18|U(G);' + Reads('P', 18, 11));
        Observer.Expect('close', 'P18;');
        Observer.Verify();
    end;

    // Cell B3: the stored linked part over 8 lines of A, Rec on line 17 (the line 7); the asking host's Next, then its Previous; then Close.
    [Test]
    procedure OpenEdit_LinkedAsk_Lines8_Part7_NextThenPrevious()
    var
        Host: TestPage "NB534P Linked Host";
    begin
        InitializeLinked(8, 7);
        Host.OpenEdit();
        Host.Close();
        Walker.Take();
        Host.OpenEdit();
        Observer.Observe('open', Host.Lines."No.".Value() + '|' + Walker.Take());
        ObserveMove(Host, 'hostnext', 1);
        ObserveMove(Host, 'hostprevious', 2);
        Host.Close();
        Observer.Observe('close', Walker.Take());
        Cleanup();
        Observer.Expect('open', '17|O17;U(G);P17;' + Reads('P', 18, 11) + 'P17;P17;' + Reads('P', 18, 11));
        Observer.Expect('hostnext', 'Yes|B|21|U(G);' + Reads('P', 21, 28) + 'P21;');
        Observer.Expect('hostprevious', 'Yes|A|18|U(G);' + Reads('P', 18, 11));
        Observer.Expect('close', 'P18;');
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
