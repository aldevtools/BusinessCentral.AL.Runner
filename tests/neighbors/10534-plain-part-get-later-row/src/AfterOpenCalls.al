// Probe PR 2173 (corpus pages/parts/PartOpenOnMovedRecCalls.al, codeunit "LT OPR Call Tests"), copied with names and ids of
// its own: what a part opened on the row its OnOpenPage left Rec on reads, and what its host's close reads, after the test's
// calls on the host and on the part (review of runner PR 10543, round 5, HIGH 1, 2, 3, 4, 6 and 7). Each test expects BC's
// values, the same on each supported major (run 48854318583); the checker 70576 stands in for the corpus Probe Observer and
// takes the expected values before the test's calls. Main reads each part from its first row; the head opens it on the row
// its OnOpenPage left Rec on and serves the calls after it as BC did, but for the shapes differences.tsv names.

// Rows numbered by No. with a second key on Seq (Seq = No.) and a note.
table 70660 "NB534A Seq Row"
{
    TableType = Temporary;

    fields
    {
        field(1; "No."; Integer) { }
        field(2; Seq; Integer) { }
        field(3; Note; Text[30]) { }
        field(4; Note2; Text[30]) { }
        field(5; Note3; Text[30]) { }
        field(6; Note4; Text[30]) { }
    }

    keys
    {
        key(PK; "No.") { Clustered = true; }
        key(BySeq; Seq) { }
    }
}

// The host's rows; Note has no OnValidate, the page's controls of Move, Upd and AskPart have one.
table 70661 "NB534A Host Row"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; Code; Code[10]) { }
        field(2; Note; Text[30]) { }
        field(3; Move; Text[30]) { }
        field(4; Upd; Text[30]) { }
        field(5; AskPart; Text[30]) { }
    }

    keys
    {
        key(PK; Code) { Clustered = true; }
    }
}

// Stored lines of a host row.
table 70662 "NB534A Line"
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

// The log (Add, Take) and the setup a test sets for its parts: Rows (N), Target (K) and AskKind (1 asks Update(false)).
codeunit 70660 "NB534A Walker"
{
    SingleInstance = true;

    var
        Entries: Text;
        RowCount: Integer;
        TargetNo: Integer;
        Kind: Integer;

    procedure Add(Entry: Text)
    begin
        Entries += Entry + ';';
    end;

    procedure Take() Result: Text
    begin
        Result := Entries;
        Entries := '';
    end;

    procedure Setup(NewRows: Integer; NewTarget: Integer; NewKind: Integer)
    begin
        RowCount := NewRows;
        TargetNo := NewTarget;
        Kind := NewKind;
    end;

    // Fills rows 1 to Rows and gets row Target; logs Prefix and the row.
    procedure Fill(var Row: Record "NB534A Seq Row"; Prefix: Text)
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

    // Whether the walker's AskKind asks an Update.
    procedure Asks(): Boolean
    begin
        exit(Kind <> 0);
    end;
}

// A ListPart whose OnOpenPage fills rows 1 to Rows and gets row Target.
page 70660 "NB534A List Part"
{
    PageType = ListPart;
    SourceTable = "NB534A Seq Row";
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
        Walker: Codeunit "NB534A Walker";

    procedure MoveRec()
    begin
        Rec.Get(4);
        Walker.Add('M' + Format(Rec."No."));
    end;

    procedure Ask(Who: Text)
    begin
        Walker.Add('U(' + Who + ')');
        if Walker.Asks() then
            CurrPage.Update(false);
    end;

    procedure AskTrue(Who: Text)
    begin
        Walker.Add('U(' + Who + ')');
        if Walker.Asks() then
            CurrPage.Update(true);
    end;

    procedure GoToRow(No: Integer)
    begin
        if Rec.Get(No) then
            Walker.Add('G' + Format(Rec."No."));
    end;
}

// Part 70660 as a CardPart.
page 70661 "NB534A Card Part"
{
    PageType = CardPart;
    SourceTable = "NB534A Seq Row";
    SourceTableTemporary = true;
    Editable = false;
    InsertAllowed = false;
    DeleteAllowed = false;

    layout
    {
        area(Content)
        {
            field("No."; Rec."No.") { ApplicationArea = All; Editable = false; }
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
        Walker: Codeunit "NB534A Walker";

    procedure Ask(Who: Text)
    begin
        Walker.Add('U(' + Who + ')');
        if Walker.Asks() then
            CurrPage.Update(false);
    end;

    procedure GoToRow(No: Integer)
    begin
        if Rec.Get(No) then
            Walker.Add('G' + Format(Rec."No."));
    end;
}

// Part 70660 with an editable Note.
page 70662 "NB534A Edit Part"
{
    PageType = ListPart;
    SourceTable = "NB534A Seq Row";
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
                field(Note; Rec.Note) { ApplicationArea = All; }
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
        Walker: Codeunit "NB534A Walker";

    procedure Ask(Who: Text)
    begin
        Walker.Add('U(' + Who + ')');
        if Walker.Asks() then
            CurrPage.Update(false);
    end;

    procedure GoToRow(No: Integer)
    begin
        if Rec.Get(No) then
            Walker.Add('G' + Format(Rec."No."));
    end;
}

// A second ListPart as part 70660 that logs R<n> and Q<n>.
page 70663 "NB534A Second Part"
{
    PageType = ListPart;
    SourceTable = "NB534A Seq Row";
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
        Walker.Fill(Rec, 'R');
    end;

    trigger OnAfterGetRecord()
    begin
        Walker.Add('Q' + Format(Rec."No."));
    end;

    var
        Walker: Codeunit "NB534A Walker";

    procedure Ask(Who: Text)
    begin
        Walker.Add('U(' + Who + ')');
        if Walker.Asks() then
            CurrPage.Update(false);
    end;

    procedure AskTrue(Who: Text)
    begin
        Walker.Add('U(' + Who + ')');
        if Walker.Asks() then
            CurrPage.Update(true);
    end;

    procedure GoToRow(No: Integer)
    begin
        if Rec.Get(No) then
            Walker.Add('G' + Format(Rec."No."));
    end;
}

// A ListPart over the stored lines whose OnOpenPage gets line 12 of A.
page 70664 "NB534A Linked Part"
{
    PageType = ListPart;
    SourceTable = "NB534A Line";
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
        Rec.Get('A', 12);
        Walker.Add('O' + Format(Rec."No."));
    end;

    trigger OnAfterGetRecord()
    begin
        Walker.Add('P' + Format(Rec."No."));
    end;

    var
        Walker: Codeunit "NB534A Walker";

    procedure Ask(Who: Text)
    begin
        Walker.Add('U(' + Who + ')');
        if Walker.Asks() then
            CurrPage.Update(false);
    end;

    procedure AskTrue(Who: Text)
    begin
        Walker.Add('U(' + Who + ')');
        if Walker.Asks() then
            CurrPage.Update(true);
    end;

    procedure GoToRow(No: Integer)
    begin
        if Rec.Get(Rec.Code, No) then
            Walker.Add('G' + Format(Rec."No."));
    end;
}

// Part 70664 as a CardPart.
page 70665 "NB534A Linked Card Part"
{
    PageType = CardPart;
    SourceTable = "NB534A Line";
    Editable = false;
    InsertAllowed = false;
    DeleteAllowed = false;

    layout
    {
        area(Content)
        {
            field("No."; Rec."No.") { ApplicationArea = All; Editable = false; }
        }
    }

    trigger OnOpenPage()
    begin
        Rec.Get('A', 12);
        Walker.Add('O' + Format(Rec."No."));
    end;

    trigger OnAfterGetRecord()
    begin
        Walker.Add('P' + Format(Rec."No."));
    end;

    var
        Walker: Codeunit "NB534A Walker";

    procedure Ask(Who: Text)
    begin
        Walker.Add('U(' + Who + ')');
        if Walker.Asks() then
            CurrPage.Update(false);
    end;

    procedure GoToRow(No: Integer)
    begin
        if Rec.Get(Rec.Code, No) then
            Walker.Add('G' + Format(Rec."No."));
    end;
}

// A ListPlus host of part 70660 that asks nothing; the OnValidate of Move, Upd and AskPart, and the action Ping.
page 70666 "NB534A List Host"
{
    PageType = ListPlus;
    SourceTable = "NB534A Host Row";
    InsertAllowed = false;
    DeleteAllowed = false;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            field(Code; Rec.Code) { ApplicationArea = All; }
            field(Note; Rec.Note) { ApplicationArea = All; }
            field(Move; Rec.Move)
            {
                ApplicationArea = All;

                trigger OnValidate()
                begin
                    CurrPage.Lines.Page.GoToRow(4);
                end;
            }
            field(Upd; Rec.Upd)
            {
                ApplicationArea = All;

                trigger OnValidate()
                begin
                    CurrPage.Update(false);
                end;
            }
            field(AskPart; Rec.AskPart)
            {
                ApplicationArea = All;

                trigger OnValidate()
                begin
                    CurrPage.Lines.Page.Ask('V');
                end;
            }
            part(Lines; "NB534A List Part") { ApplicationArea = All; }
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
                    Walker: Codeunit "NB534A Walker";
                begin
                    Walker.Add('A');
                end;
            }
        }
    }
}

// A ListPlus host of part 70660 whose OnAfterGetRecord asks the part's Update(false).
page 70667 "NB534A List Ask Host"
{
    PageType = ListPlus;
    SourceTable = "NB534A Host Row";
    InsertAllowed = false;
    DeleteAllowed = false;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            field(Code; Rec.Code) { ApplicationArea = All; }
            part(Lines; "NB534A List Part") { ApplicationArea = All; }
        }
    }

    trigger OnAfterGetRecord()
    begin
        CurrPage.Lines.Page.Ask('G');
    end;
}

// A ListPlus host of part 70661 that asks nothing.
page 70668 "NB534A Card Part Host"
{
    PageType = ListPlus;
    SourceTable = "NB534A Host Row";
    InsertAllowed = false;
    DeleteAllowed = false;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            field(Code; Rec.Code) { ApplicationArea = All; }
            part(Lines; "NB534A Card Part") { ApplicationArea = All; }
        }
    }
}

// A ListPlus host of part 70662 that asks nothing.
page 70669 "NB534A Edit Host"
{
    PageType = ListPlus;
    SourceTable = "NB534A Host Row";
    InsertAllowed = false;
    DeleteAllowed = false;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            field(Code; Rec.Code) { ApplicationArea = All; }
            part(Lines; "NB534A Edit Part") { ApplicationArea = All; }
        }
    }
}

// A Card host of part 70660 that asks nothing.
page 70670 "NB534A Card Host"
{
    PageType = Card;
    SourceTable = "NB534A Host Row";
    InsertAllowed = false;
    DeleteAllowed = false;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            field(Code; Rec.Code) { ApplicationArea = All; }
            part(Lines; "NB534A List Part") { ApplicationArea = All; }
        }
    }
}

// Host 70670 that asks the part's Update(false).
page 70671 "NB534A Card Ask Host"
{
    PageType = Card;
    SourceTable = "NB534A Host Row";
    InsertAllowed = false;
    DeleteAllowed = false;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            field(Code; Rec.Code) { ApplicationArea = All; }
            part(Lines; "NB534A List Part") { ApplicationArea = All; }
        }
    }

    trigger OnAfterGetRecord()
    begin
        CurrPage.Lines.Page.Ask('G');
    end;
}

// A Document host of part 70660 that asks nothing.
page 70672 "NB534A Doc Host"
{
    PageType = Document;
    SourceTable = "NB534A Host Row";
    InsertAllowed = false;
    DeleteAllowed = false;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            field(Code; Rec.Code) { ApplicationArea = All; }
            part(Lines; "NB534A List Part") { ApplicationArea = All; }
        }
    }
}

// Host 70672 that asks the part's Update(false).
page 70673 "NB534A Doc Ask Host"
{
    PageType = Document;
    SourceTable = "NB534A Host Row";
    InsertAllowed = false;
    DeleteAllowed = false;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            field(Code; Rec.Code) { ApplicationArea = All; }
            part(Lines; "NB534A List Part") { ApplicationArea = All; }
        }
    }

    trigger OnAfterGetRecord()
    begin
        CurrPage.Lines.Page.Ask('G');
    end;
}

// A Worksheet host of part 70660 that asks nothing.
page 70674 "NB534A Sheet Host"
{
    PageType = Worksheet;
    SourceTable = "NB534A Host Row";
    InsertAllowed = false;
    DeleteAllowed = false;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Hosts)
            {
                field(Code; Rec.Code) { ApplicationArea = All; }
            }
            part(Lines; "NB534A List Part") { ApplicationArea = All; }
        }
    }
}

// Host 70674 that asks the part's Update(false).
page 70675 "NB534A Sheet Ask Host"
{
    PageType = Worksheet;
    SourceTable = "NB534A Host Row";
    InsertAllowed = false;
    DeleteAllowed = false;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Hosts)
            {
                field(Code; Rec.Code) { ApplicationArea = All; }
            }
            part(Lines; "NB534A List Part") { ApplicationArea = All; }
        }
    }

    trigger OnAfterGetRecord()
    begin
        CurrPage.Lines.Page.Ask('G');
    end;
}

// A ListPlus host of parts 70660 and 70663 that asks nothing.
page 70676 "NB534A Two Part Host"
{
    PageType = ListPlus;
    SourceTable = "NB534A Host Row";
    InsertAllowed = false;
    DeleteAllowed = false;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            field(Code; Rec.Code) { ApplicationArea = All; }
            part(Lines; "NB534A List Part") { ApplicationArea = All; }
            part(Lines2; "NB534A Second Part") { ApplicationArea = All; }
        }
    }
}

// Host 70676 that asks both parts' Update(false).
page 70677 "NB534A Two Part Ask Host"
{
    PageType = ListPlus;
    SourceTable = "NB534A Host Row";
    InsertAllowed = false;
    DeleteAllowed = false;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            field(Code; Rec.Code) { ApplicationArea = All; }
            part(Lines; "NB534A List Part") { ApplicationArea = All; }
            part(Lines2; "NB534A Second Part") { ApplicationArea = All; }
        }
    }

    trigger OnAfterGetRecord()
    begin
        CurrPage.Lines.Page.Ask('G');
        CurrPage.Lines2.Page.Ask('G');
    end;
}

// A Document host of part 70664 linked by Code that asks nothing.
page 70678 "NB534A Linked Host"
{
    PageType = Document;
    SourceTable = "NB534A Host Row";
    InsertAllowed = false;
    DeleteAllowed = false;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            field(Code; Rec.Code) { ApplicationArea = All; }
            part(Lines; "NB534A Linked Part") { ApplicationArea = All; SubPageLink = Code = field(Code); }
        }
    }
}

// Host 70678 that asks the part's Update(false).
page 70679 "NB534A Linked Ask Host"
{
    PageType = Document;
    SourceTable = "NB534A Host Row";
    InsertAllowed = false;
    DeleteAllowed = false;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            field(Code; Rec.Code) { ApplicationArea = All; }
            part(Lines; "NB534A Linked Part") { ApplicationArea = All; SubPageLink = Code = field(Code); }
        }
    }

    trigger OnAfterGetRecord()
    begin
        CurrPage.Lines.Page.Ask('G');
    end;
}

// A Document host of part 70665 linked by Code that asks nothing.
page 70680 "NB534A Linked Card Host"
{
    PageType = Document;
    SourceTable = "NB534A Host Row";
    InsertAllowed = false;
    DeleteAllowed = false;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            field(Code; Rec.Code) { ApplicationArea = All; }
            part(Lines; "NB534A Linked Card Part") { ApplicationArea = All; SubPageLink = Code = field(Code); }
        }
    }
}

codeunit 70661 "NB534A Call Tests"
{
    Subtype = Test;

    var
        Observer: Codeunit "NB534L Check";

    // The log of OnAfterGetRecord (P<n>) from row FromNo to row ToNo, either way.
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

    // Host rows A, B and C; lines 11 to 15 of A and 21 to 25 of B; the parts' setup; an empty log.
    local procedure Initialize(Rows: Integer; Target: Integer; AskKind: Integer)
    var
        HostRow: Record "NB534A Host Row";
        Line: Record "NB534A Line";
        Walker: Codeunit "NB534A Walker";
        No: Integer;
    begin
        Cleanup();
        HostRow.Code := 'A';
        HostRow.Insert();
        HostRow.Code := 'B';
        HostRow.Insert();
        HostRow.Code := 'C';
        HostRow.Insert();
        for No := 1 to 5 do begin
            Line.Code := 'A';
            Line."No." := 10 + No;
            Line.Insert();
            Line.Code := 'B';
            Line."No." := 20 + No;
            Line.Insert();
        end;
        Walker.Setup(Rows, Target, AskKind);
        Walker.Take();
    end;

    // No host row or line stays for other files.
    local procedure Cleanup()
    var
        HostRow: Record "NB534A Host Row";
        Line: Record "NB534A Line";
    begin
        HostRow.DeleteAll();
        Line.DeleteAll();
    end;

    // The host that asks nothing: its Last (A to C), then Close.
    [Test]
    procedure OpenEdit_NoAsk_HostLast_ThenClose()
    var
        Walker: Codeunit "NB534A Walker";
        Host: TestPage "NB534A List Host";
    begin
        Observer.Start();
        Observer.Expect('open', '2|O2;' + Reads('P', 2, 21) + 'P2;P1;');
        Observer.Expect('last', 'Yes|C|2|');
        Observer.Expect('close', 'P2;');
        Initialize(30, 2, 0);
        Host.OpenEdit();
        Host.Close();
        Walker.Take();
        Host.OpenEdit();
        Observer.Observe('open', Host.Lines."No.".Value() + '|' + Walker.Take());
        Observer.Observe('last', Format(Host.Last()) + '|' + Host.Code.Value() + '|' + Host.Lines."No.".Value() + '|' + Walker.Take());
        Host.Close();
        Observer.Observe('close', Walker.Take());
        Cleanup();
        Observer.Finish();
    end;

    // The host that asks nothing: its Next (A to B), its Previous (B to A), then Close.
    [Test]
    procedure OpenEdit_NoAsk_HostNextThenPrevious_ThenClose()
    var
        Walker: Codeunit "NB534A Walker";
        Host: TestPage "NB534A List Host";
    begin
        Observer.Start();
        Observer.Expect('open', '2|O2;' + Reads('P', 2, 21) + 'P2;P1;');
        Observer.Expect('next', 'Yes|B|2|');
        Observer.Expect('previous', 'Yes|A|2|');
        Observer.Expect('close', 'P2;');
        Initialize(30, 2, 0);
        Host.OpenEdit();
        Host.Close();
        Walker.Take();
        Host.OpenEdit();
        Observer.Observe('open', Host.Lines."No.".Value() + '|' + Walker.Take());
        Observer.Observe('next', Format(Host.Next()) + '|' + Host.Code.Value() + '|' + Host.Lines."No.".Value() + '|' + Walker.Take());
        Observer.Observe('previous', Format(Host.Previous()) + '|' + Host.Code.Value() + '|' + Host.Lines."No.".Value() + '|' + Walker.Take());
        Host.Close();
        Observer.Observe('close', Walker.Take());
        Cleanup();
        Observer.Finish();
    end;

    // The host that asks nothing: its Next (A to B), its First (B to A), then Close.
    [Test]
    procedure OpenEdit_NoAsk_HostNextThenFirst_ThenClose()
    var
        Walker: Codeunit "NB534A Walker";
        Host: TestPage "NB534A List Host";
    begin
        Observer.Start();
        Observer.Expect('open', '2|O2;' + Reads('P', 2, 21) + 'P2;P1;');
        Observer.Expect('next', 'Yes|B|2|');
        Observer.Expect('first', 'Yes|A|2|');
        Observer.Expect('close', 'P2;');
        Initialize(30, 2, 0);
        Host.OpenEdit();
        Host.Close();
        Walker.Take();
        Host.OpenEdit();
        Observer.Observe('open', Host.Lines."No.".Value() + '|' + Walker.Take());
        Observer.Observe('next', Format(Host.Next()) + '|' + Host.Code.Value() + '|' + Host.Lines."No.".Value() + '|' + Walker.Take());
        Observer.Observe('first', Format(Host.First()) + '|' + Host.Code.Value() + '|' + Host.Lines."No.".Value() + '|' + Walker.Take());
        Host.Close();
        Observer.Observe('close', Walker.Take());
        Cleanup();
        Observer.Finish();
    end;

    // The host that asks nothing: its GoToKey('C'), then Close.
    [Test]
    procedure OpenEdit_NoAsk_HostGoToKeyC_ThenClose()
    var
        Walker: Codeunit "NB534A Walker";
        Host: TestPage "NB534A List Host";
    begin
        Observer.Start();
        Observer.Expect('open', '2|O2;' + Reads('P', 2, 21) + 'P2;P1;');
        Observer.Expect('gotokey', 'Yes|C|2|');
        Observer.Expect('close', 'P2;');
        Initialize(30, 2, 0);
        Host.OpenEdit();
        Host.Close();
        Walker.Take();
        Host.OpenEdit();
        Observer.Observe('open', Host.Lines."No.".Value() + '|' + Walker.Take());
        Observer.Observe('gotokey', Format(Host.GoToKey('C')) + '|' + Host.Code.Value() + '|' + Host.Lines."No.".Value() + '|' + Walker.Take());
        Host.Close();
        Observer.Observe('close', Walker.Take());
        Cleanup();
        Observer.Finish();
    end;

    // The host that asks the part's Update(false): its Last (A to C), then Close.
    [Test]
    procedure OpenEdit_UpdateFalse_HostLast_ThenClose()
    var
        Walker: Codeunit "NB534A Walker";
        Host: TestPage "NB534A List Ask Host";
    begin
        Observer.Start();
        Observer.Expect('open', '2|O2;U(G);' + Reads('P', 2, 21) + 'P2;P1;P2;' + Reads('P', 2, 21) + 'P2;P1;');
        Observer.Expect('last', 'Yes|C|2|U(G);P2;' + Reads('P', 2, 21) + 'P2;P1;');
        Observer.Expect('close', 'P2;');
        Initialize(30, 2, 1);
        Host.OpenEdit();
        Host.Close();
        Walker.Take();
        Host.OpenEdit();
        Observer.Observe('open', Host.Lines."No.".Value() + '|' + Walker.Take());
        Observer.Observe('last', Format(Host.Last()) + '|' + Host.Code.Value() + '|' + Host.Lines."No.".Value() + '|' + Walker.Take());
        Host.Close();
        Observer.Observe('close', Walker.Take());
        Cleanup();
        Observer.Finish();
    end;

    // The host that asks the part's Update(false): its Next (A to B), its Previous (B to A), then Close.
    [Test]
    procedure OpenEdit_UpdateFalse_HostNextThenPrevious_ThenClose()
    var
        Walker: Codeunit "NB534A Walker";
        Host: TestPage "NB534A List Ask Host";
    begin
        Observer.Start();
        Observer.Expect('open', '2|O2;U(G);' + Reads('P', 2, 21) + 'P2;P1;P2;' + Reads('P', 2, 21) + 'P2;P1;');
        Observer.Expect('next', 'Yes|B|2|U(G);P2;' + Reads('P', 2, 21) + 'P2;P1;');
        Observer.Expect('previous', 'Yes|A|2|U(G);P2;' + Reads('P', 2, 21) + 'P2;P1;');
        Observer.Expect('close', 'P2;');
        Initialize(30, 2, 1);
        Host.OpenEdit();
        Host.Close();
        Walker.Take();
        Host.OpenEdit();
        Observer.Observe('open', Host.Lines."No.".Value() + '|' + Walker.Take());
        Observer.Observe('next', Format(Host.Next()) + '|' + Host.Code.Value() + '|' + Host.Lines."No.".Value() + '|' + Walker.Take());
        Observer.Observe('previous', Format(Host.Previous()) + '|' + Host.Code.Value() + '|' + Host.Lines."No.".Value() + '|' + Walker.Take());
        Host.Close();
        Observer.Observe('close', Walker.Take());
        Cleanup();
        Observer.Finish();
    end;

    // The host that asks the part's Update(false): its Next (A to B), its First (B to A), then Close.
    [Test]
    procedure OpenEdit_UpdateFalse_HostNextThenFirst_ThenClose()
    var
        Walker: Codeunit "NB534A Walker";
        Host: TestPage "NB534A List Ask Host";
    begin
        Observer.Start();
        Observer.Expect('open', '2|O2;U(G);' + Reads('P', 2, 21) + 'P2;P1;P2;' + Reads('P', 2, 21) + 'P2;P1;');
        Observer.Expect('next', 'Yes|B|2|U(G);P2;' + Reads('P', 2, 21) + 'P2;P1;');
        Observer.Expect('first', 'Yes|A|2|U(G);P2;' + Reads('P', 2, 21) + 'P2;P1;');
        Observer.Expect('close', 'P2;');
        Initialize(30, 2, 1);
        Host.OpenEdit();
        Host.Close();
        Walker.Take();
        Host.OpenEdit();
        Observer.Observe('open', Host.Lines."No.".Value() + '|' + Walker.Take());
        Observer.Observe('next', Format(Host.Next()) + '|' + Host.Code.Value() + '|' + Host.Lines."No.".Value() + '|' + Walker.Take());
        Observer.Observe('first', Format(Host.First()) + '|' + Host.Code.Value() + '|' + Host.Lines."No.".Value() + '|' + Walker.Take());
        Host.Close();
        Observer.Observe('close', Walker.Take());
        Cleanup();
        Observer.Finish();
    end;

    // The host that asks the part's Update(false): its GoToKey('C'), then Close.
    [Test]
    procedure OpenEdit_UpdateFalse_HostGoToKeyC_ThenClose()
    var
        Walker: Codeunit "NB534A Walker";
        Host: TestPage "NB534A List Ask Host";
    begin
        Observer.Start();
        Observer.Expect('open', '2|O2;U(G);' + Reads('P', 2, 21) + 'P2;P1;P2;' + Reads('P', 2, 21) + 'P2;P1;');
        Observer.Expect('gotokey', 'Yes|C|2|U(G);P2;' + Reads('P', 2, 21) + 'P2;P1;U(G);P2;' + Reads('P', 2, 21) + 'P2;P1;U(G);P2;' + Reads('P', 2, 21) + 'P2;P1;');
        Observer.Expect('close', 'P2;');
        Initialize(30, 2, 1);
        Host.OpenEdit();
        Host.Close();
        Walker.Take();
        Host.OpenEdit();
        Observer.Observe('open', Host.Lines."No.".Value() + '|' + Walker.Take());
        Observer.Observe('gotokey', Format(Host.GoToKey('C')) + '|' + Host.Code.Value() + '|' + Host.Lines."No.".Value() + '|' + Walker.Take());
        Host.Close();
        Observer.Observe('close', Walker.Take());
        Cleanup();
        Observer.Finish();
    end;

    // LT OPR Card Host: its Next (A to B), then Close.
    [Test]
    procedure OpenEdit_CardHost_NoAsk_HostNext_ThenClose()
    var
        Walker: Codeunit "NB534A Walker";
        Host: TestPage "NB534A Card Host";
    begin
        Observer.Start();
        Observer.Expect('open', '2|O2;' + Reads('P', 2, 21) + 'P2;P1;');
        Observer.Expect('next', 'Yes|B|2|');
        Observer.Expect('close', 'P2;');
        Initialize(30, 2, 0);
        Host.OpenEdit();
        Host.Close();
        Walker.Take();
        Host.OpenEdit();
        Observer.Observe('open', Host.Lines."No.".Value() + '|' + Walker.Take());
        Observer.Observe('next', Format(Host.Next()) + '|' + Host.Code.Value() + '|' + Host.Lines."No.".Value() + '|' + Walker.Take());
        Host.Close();
        Observer.Observe('close', Walker.Take());
        Cleanup();
        Observer.Finish();
    end;

    // LT OPR Card Ask Host: its Next (A to B), then Close.
    [Test]
    procedure OpenEdit_CardHost_UpdateFalse_HostNext_ThenClose()
    var
        Walker: Codeunit "NB534A Walker";
        Host: TestPage "NB534A Card Ask Host";
    begin
        Observer.Start();
        Observer.Expect('open', '2|O2;U(G);' + Reads('P', 2, 21) + 'P2;P1;P2;' + Reads('P', 2, 21) + 'P2;P1;');
        Observer.Expect('next', 'Yes|B|2|U(G);P2;' + Reads('P', 2, 21) + 'P2;P1;');
        Observer.Expect('close', 'P2;');
        Initialize(30, 2, 1);
        Host.OpenEdit();
        Host.Close();
        Walker.Take();
        Host.OpenEdit();
        Observer.Observe('open', Host.Lines."No.".Value() + '|' + Walker.Take());
        Observer.Observe('next', Format(Host.Next()) + '|' + Host.Code.Value() + '|' + Host.Lines."No.".Value() + '|' + Walker.Take());
        Host.Close();
        Observer.Observe('close', Walker.Take());
        Cleanup();
        Observer.Finish();
    end;

    // LT OPR Doc Host: its Next (A to B), then Close.
    [Test]
    procedure OpenEdit_DocHost_NoAsk_HostNext_ThenClose()
    var
        Walker: Codeunit "NB534A Walker";
        Host: TestPage "NB534A Doc Host";
    begin
        Observer.Start();
        Observer.Expect('open', '2|O2;' + Reads('P', 2, 21) + 'P2;P1;');
        Observer.Expect('next', 'Yes|B|2|');
        Observer.Expect('close', 'P2;');
        Initialize(30, 2, 0);
        Host.OpenEdit();
        Host.Close();
        Walker.Take();
        Host.OpenEdit();
        Observer.Observe('open', Host.Lines."No.".Value() + '|' + Walker.Take());
        Observer.Observe('next', Format(Host.Next()) + '|' + Host.Code.Value() + '|' + Host.Lines."No.".Value() + '|' + Walker.Take());
        Host.Close();
        Observer.Observe('close', Walker.Take());
        Cleanup();
        Observer.Finish();
    end;

    // LT OPR Doc Ask Host: its Next (A to B), then Close.
    [Test]
    procedure OpenEdit_DocHost_UpdateFalse_HostNext_ThenClose()
    var
        Walker: Codeunit "NB534A Walker";
        Host: TestPage "NB534A Doc Ask Host";
    begin
        Observer.Start();
        Observer.Expect('open', '2|O2;U(G);' + Reads('P', 2, 21) + 'P2;P1;P2;' + Reads('P', 2, 21) + 'P2;P1;');
        Observer.Expect('next', 'Yes|B|2|U(G);P2;' + Reads('P', 2, 21) + 'P2;P1;');
        Observer.Expect('close', 'P2;');
        Initialize(30, 2, 1);
        Host.OpenEdit();
        Host.Close();
        Walker.Take();
        Host.OpenEdit();
        Observer.Observe('open', Host.Lines."No.".Value() + '|' + Walker.Take());
        Observer.Observe('next', Format(Host.Next()) + '|' + Host.Code.Value() + '|' + Host.Lines."No.".Value() + '|' + Walker.Take());
        Host.Close();
        Observer.Observe('close', Walker.Take());
        Cleanup();
        Observer.Finish();
    end;

    // LT OPR Sheet Host: its Next (A to B), then Close.
    [Test]
    procedure OpenEdit_SheetHost_NoAsk_HostNext_ThenClose()
    var
        Walker: Codeunit "NB534A Walker";
        Host: TestPage "NB534A Sheet Host";
    begin
        Observer.Start();
        Observer.Expect('open', '2|O2;' + Reads('P', 2, 21) + 'P2;P1;');
        Observer.Expect('next', 'Yes|B|2|');
        Observer.Expect('close', 'P2;');
        Initialize(30, 2, 0);
        Host.OpenEdit();
        Host.Close();
        Walker.Take();
        Host.OpenEdit();
        Observer.Observe('open', Host.Lines."No.".Value() + '|' + Walker.Take());
        Observer.Observe('next', Format(Host.Next()) + '|' + Host.Code.Value() + '|' + Host.Lines."No.".Value() + '|' + Walker.Take());
        Host.Close();
        Observer.Observe('close', Walker.Take());
        Cleanup();
        Observer.Finish();
    end;

    // LT OPR Sheet Ask Host: its Next (A to B), then Close.
    [Test]
    procedure OpenEdit_SheetHost_UpdateFalse_HostNext_ThenClose()
    var
        Walker: Codeunit "NB534A Walker";
        Host: TestPage "NB534A Sheet Ask Host";
    begin
        Observer.Start();
        Observer.Expect('open', '2|O2;U(G);U(G);U(G);U(G);' + Reads('P', 2, 21) + 'P2;P1;P2;' + Reads('P', 2, 21) + 'P2;P1;');
        Observer.Expect('next', 'Yes|B|2|');
        Observer.Expect('close', 'P2;U(G);');
        Initialize(30, 2, 1);
        Host.OpenEdit();
        Host.Close();
        Walker.Take();
        Host.OpenEdit();
        Observer.Observe('open', Host.Lines."No.".Value() + '|' + Walker.Take());
        Observer.Observe('next', Format(Host.Next()) + '|' + Host.Code.Value() + '|' + Host.Lines."No.".Value() + '|' + Walker.Take());
        Host.Close();
        Observer.Observe('close', Walker.Take());
        Cleanup();
        Observer.Finish();
    end;

    // LT OPR List Host opened by OpenView: its Next, then Close.
    [Test]
    procedure OpenView_ListPlus_NoAsk_HostNext_ThenClose()
    var
        Walker: Codeunit "NB534A Walker";
        Host: TestPage "NB534A List Host";
    begin
        Observer.Start();
        Observer.Expect('open', '2|O2;' + Reads('P', 2, 21) + 'P2;P1;');
        Observer.Expect('next', 'Yes|B|2|');
        Observer.Expect('close', 'P2;');
        Initialize(30, 2, 0);
        Host.OpenView();
        Host.Close();
        Walker.Take();
        Host.OpenView();
        Observer.Observe('open', Host.Lines."No.".Value() + '|' + Walker.Take());
        Observer.Observe('next', Format(Host.Next()) + '|' + Host.Code.Value() + '|' + Host.Lines."No.".Value() + '|' + Walker.Take());
        Host.Close();
        Observer.Observe('close', Walker.Take());
        Cleanup();
        Observer.Finish();
    end;

    // LT OPR List Ask Host opened by OpenView: its Next, then Close.
    [Test]
    procedure OpenView_ListPlus_UpdateFalse_HostNext_ThenClose()
    var
        Walker: Codeunit "NB534A Walker";
        Host: TestPage "NB534A List Ask Host";
    begin
        Observer.Start();
        Observer.Expect('open', '2|O2;U(G);' + Reads('P', 2, 21) + 'P2;P1;P2;' + Reads('P', 2, 21) + 'P2;P1;');
        Observer.Expect('next', 'Yes|B|2|U(G);P2;' + Reads('P', 2, 21) + 'P2;P1;');
        Observer.Expect('close', 'P2;');
        Initialize(30, 2, 1);
        Host.OpenView();
        Host.Close();
        Walker.Take();
        Host.OpenView();
        Observer.Observe('open', Host.Lines."No.".Value() + '|' + Walker.Take());
        Observer.Observe('next', Format(Host.Next()) + '|' + Host.Code.Value() + '|' + Host.Lines."No.".Value() + '|' + Walker.Take());
        Host.Close();
        Observer.Observe('close', Walker.Take());
        Cleanup();
        Observer.Finish();
    end;

    // LT OPR Two Part Host, two parts each on row 2: the host's Next, then Close.
    [Test]
    procedure OpenEdit_TwoParts_NoAsk_HostNext_ThenClose()
    var
        Walker: Codeunit "NB534A Walker";
        Host: TestPage "NB534A Two Part Host";
    begin
        Observer.Start();
        Observer.Expect('open', '2|O2;R2;' + Reads('P', 2, 21) + 'P2;P1;' + Reads('Q', 2, 21) + 'Q2;Q1;');
        Observer.Expect('second', '2');
        Observer.Expect('next', 'Yes|B|2|');
        Observer.Expect('second after next', '2');
        Observer.Expect('close', 'Q2;P2;');
        Initialize(30, 2, 0);
        Host.OpenEdit();
        Host.Close();
        Walker.Take();
        Host.OpenEdit();
        Observer.Observe('open', Host.Lines."No.".Value() + '|' + Walker.Take());
        Observer.Observe('second', Host.Lines2."No.".Value());
        Observer.Observe('next', Format(Host.Next()) + '|' + Host.Code.Value() + '|' + Host.Lines."No.".Value() + '|' + Walker.Take());
        Observer.Observe('second after next', Host.Lines2."No.".Value());
        Host.Close();
        Observer.Observe('close', Walker.Take());
        Cleanup();
        Observer.Finish();
    end;

    // LT OPR Two Part Ask Host, two parts each on row 2: the host's Next, then Close.
    [Test]
    procedure OpenEdit_TwoParts_UpdateFalse_HostNext_ThenClose()
    var
        Walker: Codeunit "NB534A Walker";
        Host: TestPage "NB534A Two Part Ask Host";
    begin
        Observer.Start();
        Observer.Expect('open', '2|O2;R2;U(G);U(G);' + Reads('P', 2, 21) + 'P2;P1;' + Reads('Q', 2, 21) + 'Q2;Q1;P2;' + Reads('P', 2, 21) + 'P2;P1;Q2;' + Reads('Q', 2, 21) + 'Q2;Q1;');
        Observer.Expect('second', '2');
        Observer.Expect('next', 'Yes|B|2|U(G);U(G);P2;' + Reads('P', 2, 21) + 'P2;P1;Q2;' + Reads('Q', 2, 21) + 'Q2;Q1;');
        Observer.Expect('second after next', '2');
        Observer.Expect('close', 'Q2;P2;');
        Initialize(30, 2, 1);
        Host.OpenEdit();
        Host.Close();
        Walker.Take();
        Host.OpenEdit();
        Observer.Observe('open', Host.Lines."No.".Value() + '|' + Walker.Take());
        Observer.Observe('second', Host.Lines2."No.".Value());
        Observer.Observe('next', Format(Host.Next()) + '|' + Host.Code.Value() + '|' + Host.Lines."No.".Value() + '|' + Walker.Take());
        Observer.Observe('second after next', Host.Lines2."No.".Value());
        Host.Close();
        Observer.Observe('close', Walker.Take());
        Cleanup();
        Observer.Finish();
    end;

    // LT OPR Linked Host, the part on line 12 of A: the host's Next (A to B), then Close.
    [Test]
    procedure OpenEdit_Linked_NoAsk_HostNext_ThenClose()
    var
        Walker: Codeunit "NB534A Walker";
        Host: TestPage "NB534A Linked Host";
    begin
        Observer.Start();
        Observer.Expect('open', '12|O12;' + Reads('P', 12, 15) + 'P12;P11;');
        Observer.Expect('next', 'Yes|B|21|P21;' + Reads('P', 22, 25) + 'P21;');
        Observer.Expect('close', '');
        Initialize(30, 2, 0);
        Host.OpenEdit();
        Host.Close();
        Walker.Take();
        Host.OpenEdit();
        Observer.Observe('open', Host.Lines."No.".Value() + '|' + Walker.Take());
        Observer.Observe('next', Format(Host.Next()) + '|' + Host.Code.Value() + '|' + Host.Lines."No.".Value() + '|' + Walker.Take());
        Host.Close();
        Observer.Observe('close', Walker.Take());
        Cleanup();
        Observer.Finish();
    end;

    // LT OPR Linked Host, the part on line 12 of A: the host's GoToRecord to B, then Close.
    [Test]
    procedure OpenEdit_Linked_NoAsk_HostGoToRecordB_ThenClose()
    var
        Walker: Codeunit "NB534A Walker";
        Host: TestPage "NB534A Linked Host";
        HostRow: Record "NB534A Host Row";
    begin
        Observer.Start();
        Observer.Expect('open', '12|O12;' + Reads('P', 12, 15) + 'P12;P11;');
        Observer.Expect('gotorecord', 'Yes|B|21|P21;' + Reads('P', 22, 25) + 'P21;');
        Observer.Expect('close', '');
        Initialize(30, 2, 0);
        Host.OpenEdit();
        Host.Close();
        Walker.Take();
        Host.OpenEdit();
        Observer.Observe('open', Host.Lines."No.".Value() + '|' + Walker.Take());
        HostRow.Get('B');
        Observer.Observe('gotorecord', Format(Host.GoToRecord(HostRow)) + '|' + Host.Code.Value() + '|' + Host.Lines."No.".Value() + '|' + Walker.Take());
        Host.Close();
        Observer.Observe('close', Walker.Take());
        Cleanup();
        Observer.Finish();
    end;

    // LT OPR Linked Ask Host, the part on line 12 of A: the host's Next (A to B), then Close.
    [Test]
    procedure OpenEdit_Linked_UpdateFalse_HostNext_ThenClose()
    var
        Walker: Codeunit "NB534A Walker";
        Host: TestPage "NB534A Linked Ask Host";
    begin
        Observer.Start();
        Observer.Expect('open', '12|O12;U(G);' + Reads('P', 12, 15) + 'P12;P11;P12;' + Reads('P', 12, 15) + 'P12;P11;');
        Observer.Expect('next', 'Yes|B|21|U(G);' + Reads('P', 21, 25) + 'P21;');
        Observer.Expect('close', '');
        Initialize(30, 2, 1);
        Host.OpenEdit();
        Host.Close();
        Walker.Take();
        Host.OpenEdit();
        Observer.Observe('open', Host.Lines."No.".Value() + '|' + Walker.Take());
        Observer.Observe('next', Format(Host.Next()) + '|' + Host.Code.Value() + '|' + Host.Lines."No.".Value() + '|' + Walker.Take());
        Host.Close();
        Observer.Observe('close', Walker.Take());
        Cleanup();
        Observer.Finish();
    end;

    // LT OPR Linked Ask Host, the part on line 12 of A: the host's GoToRecord to B, then Close.
    [Test]
    procedure OpenEdit_Linked_UpdateFalse_HostGoToRecordB_ThenClose()
    var
        Walker: Codeunit "NB534A Walker";
        Host: TestPage "NB534A Linked Ask Host";
        HostRow: Record "NB534A Host Row";
    begin
        Observer.Start();
        Observer.Expect('open', '12|O12;U(G);' + Reads('P', 12, 15) + 'P12;P11;P12;' + Reads('P', 12, 15) + 'P12;P11;');
        Observer.Expect('gotorecord', 'Yes|B|21|U(G);P12;' + Reads('P', 12, 15) + 'P12;P11;U(G);' + Reads('P', 21, 25) + 'P21;');
        Observer.Expect('close', '');
        Initialize(30, 2, 1);
        Host.OpenEdit();
        Host.Close();
        Walker.Take();
        Host.OpenEdit();
        Observer.Observe('open', Host.Lines."No.".Value() + '|' + Walker.Take());
        HostRow.Get('B');
        Observer.Observe('gotorecord', Format(Host.GoToRecord(HostRow)) + '|' + Host.Code.Value() + '|' + Host.Lines."No.".Value() + '|' + Walker.Take());
        Host.Close();
        Observer.Observe('close', Walker.Take());
        Cleanup();
        Observer.Finish();
    end;

    // LT OPR List Host, the part on row 25 of 30: its First, then Close.
    [Test]
    procedure OpenEdit_NoAsk_Row25_PartFirst_ThenClose()
    var
        Walker: Codeunit "NB534A Walker";
        Host: TestPage "NB534A List Host";
    begin
        Observer.Start();
        Observer.Expect('open', '25|O25;' + Reads('P', 25, 30) + Reads('P', 25, 5));
        Observer.Expect('first', 'Yes|1|P25;' + Reads('P', 5, 1));
        Observer.Expect('close', '');
        Initialize(30, 25, 0);
        Host.OpenEdit();
        Host.Close();
        Walker.Take();
        Host.OpenEdit();
        Observer.Observe('open', Host.Lines."No.".Value() + '|' + Walker.Take());
        Observer.Observe('first', Format(Host.Lines.First()) + '|' + Host.Lines."No.".Value() + '|' + Walker.Take());
        Host.Close();
        Observer.Observe('close', Walker.Take());
        Cleanup();
        Observer.Finish();
    end;

    // LT OPR List Ask Host, the part on row 25 of 30: its First, then Close.
    [Test]
    procedure OpenEdit_UpdateFalse_Row25_PartFirst_ThenClose()
    var
        Walker: Codeunit "NB534A Walker";
        Host: TestPage "NB534A List Ask Host";
    begin
        Observer.Start();
        Observer.Expect('open', '25|O25;U(G);' + Reads('P', 25, 30) + Reads('P', 25, 5) + 'P25;' + Reads('P', 25, 30) + Reads('P', 25, 5));
        Observer.Expect('first', 'Yes|1|P25;' + Reads('P', 5, 1));
        Observer.Expect('close', '');
        Initialize(30, 25, 1);
        Host.OpenEdit();
        Host.Close();
        Walker.Take();
        Host.OpenEdit();
        Observer.Observe('open', Host.Lines."No.".Value() + '|' + Walker.Take());
        Observer.Observe('first', Format(Host.Lines.First()) + '|' + Host.Lines."No.".Value() + '|' + Walker.Take());
        Host.Close();
        Observer.Observe('close', Walker.Take());
        Cleanup();
        Observer.Finish();
    end;

    // The host that asks nothing: the part's Next, its Last, then Close.
    [Test]
    procedure OpenEdit_NoAsk_PartNextThenLast_ThenClose()
    var
        Walker: Codeunit "NB534A Walker";
        Host: TestPage "NB534A List Host";
    begin
        Observer.Start();
        Observer.Expect('open', '2|O2;' + Reads('P', 2, 21) + 'P2;P1;');
        Observer.Expect('next', 'Yes|3|');
        Observer.Expect('last', 'Yes|30|P3;' + Reads('P', 21, 30));
        Observer.Expect('close', '');
        Initialize(30, 2, 0);
        Host.OpenEdit();
        Host.Close();
        Walker.Take();
        Host.OpenEdit();
        Observer.Observe('open', Host.Lines."No.".Value() + '|' + Walker.Take());
        Observer.Observe('next', Format(Host.Lines.Next()) + '|' + Host.Lines."No.".Value() + '|' + Walker.Take());
        Observer.Observe('last', Format(Host.Lines.Last()) + '|' + Host.Lines."No.".Value() + '|' + Walker.Take());
        Host.Close();
        Observer.Observe('close', Walker.Take());
        Cleanup();
        Observer.Finish();
    end;

    // A CardPart over the stored lines linked to A, on line 12: its Last, then Close.
    [Test]
    procedure OpenEdit_LinkedCardPart_NoAsk_PartLast_ThenClose()
    var
        Walker: Codeunit "NB534A Walker";
        Host: TestPage "NB534A Linked Card Host";
    begin
        Observer.Start();
        Observer.Expect('open', '12|O12;P12;');
        Observer.Expect('last', 'No|12|');
        Observer.Expect('close', '');
        Initialize(30, 2, 0);
        Host.OpenEdit();
        Host.Close();
        Walker.Take();
        Host.OpenEdit();
        Observer.Observe('open', Host.Lines."No.".Value() + '|' + Walker.Take());
        Observer.Observe('last', Format(Host.Lines.Last()) + '|' + Host.Lines."No.".Value() + '|' + Walker.Take());
        Host.Close();
        Observer.Observe('close', Walker.Take());
        Cleanup();
        Observer.Finish();
    end;

    // A CardPart on row 2 of 30: its Next, Previous and Last, then Close.
    [Test]
    procedure OpenEdit_CardPart_NoAsk_PartNextPreviousLast_ThenClose()
    var
        Walker: Codeunit "NB534A Walker";
        Host: TestPage "NB534A Card Part Host";
    begin
        Observer.Start();
        Observer.Expect('open', '2|O2;P2;');
        Observer.Expect('next', 'Yes|3|P3;');
        Observer.Expect('previous', 'Yes|2|P2;');
        Observer.Expect('last', 'No|2|');
        Observer.Expect('close', '');
        Initialize(30, 2, 0);
        Host.OpenEdit();
        Host.Close();
        Walker.Take();
        Host.OpenEdit();
        Observer.Observe('open', Host.Lines."No.".Value() + '|' + Walker.Take());
        Observer.Observe('next', Format(Host.Lines.Next()) + '|' + Host.Lines."No.".Value() + '|' + Walker.Take());
        Observer.Observe('previous', Format(Host.Lines.Previous()) + '|' + Host.Lines."No.".Value() + '|' + Walker.Take());
        Observer.Observe('last', Format(Host.Lines.Last()) + '|' + Host.Lines."No.".Value() + '|' + Walker.Take());
        Host.Close();
        Observer.Observe('close', Walker.Take());
        Cleanup();
        Observer.Finish();
    end;

    // A value typed into the host field whose OnValidate moves the part's Rec to row 4, then Close.
    [Test]
    procedure OpenEdit_NoAsk_HostValidateMovesPart_ThenClose()
    var
        Walker: Codeunit "NB534A Walker";
        Host: TestPage "NB534A List Host";
    begin
        Observer.Start();
        Observer.Expect('open', '2|O2;' + Reads('P', 2, 21) + 'P2;P1;');
        Observer.Expect('setvalue', '2|G4;');
        Observer.Expect('close', 'P2;');
        Initialize(30, 2, 1);
        Host.OpenEdit();
        Host.Close();
        Walker.Take();
        Host.OpenEdit();
        Observer.Observe('open', Host.Lines."No.".Value() + '|' + Walker.Take());
        Host.Move.SetValue('X');
        Observer.Observe('setvalue', Host.Lines."No.".Value() + '|' + Walker.Take());
        Host.Close();
        Observer.Observe('close', Walker.Take());
        Cleanup();
        Observer.Finish();
    end;

    // A value typed into the host field whose OnValidate calls CurrPage.Update(false), then Close.
    [Test]
    procedure OpenEdit_NoAsk_HostValidateUpdatesHost_ThenClose()
    var
        Walker: Codeunit "NB534A Walker";
        Host: TestPage "NB534A List Host";
    begin
        Observer.Start();
        Observer.Expect('open', '2|O2;' + Reads('P', 2, 21) + 'P2;P1;');
        Observer.Expect('setvalue', '2|P2;' + Reads('P', 2, 21) + 'P2;P1;');
        Observer.Expect('close', 'P2;');
        Initialize(30, 2, 1);
        Host.OpenEdit();
        Host.Close();
        Walker.Take();
        Host.OpenEdit();
        Observer.Observe('open', Host.Lines."No.".Value() + '|' + Walker.Take());
        Host.Upd.SetValue('X');
        Observer.Observe('setvalue', Host.Lines."No.".Value() + '|' + Walker.Take());
        Host.Close();
        Observer.Observe('close', Walker.Take());
        Cleanup();
        Observer.Finish();
    end;

    // A value typed into the host field whose OnValidate asks the part's Update(false), then Close.
    [Test]
    procedure OpenEdit_NoAsk_HostValidateAsksPart_ThenClose()
    var
        Walker: Codeunit "NB534A Walker";
        Host: TestPage "NB534A List Host";
    begin
        Observer.Start();
        Observer.Expect('open', '2|O2;' + Reads('P', 2, 21) + 'P2;P1;');
        Observer.Expect('setvalue', '2|U(V);P2;' + Reads('P', 2, 21) + 'P2;P1;');
        Observer.Expect('close', 'P2;');
        Initialize(30, 2, 1);
        Host.OpenEdit();
        Host.Close();
        Walker.Take();
        Host.OpenEdit();
        Observer.Observe('open', Host.Lines."No.".Value() + '|' + Walker.Take());
        Host.AskPart.SetValue('X');
        Observer.Observe('setvalue', Host.Lines."No.".Value() + '|' + Walker.Take());
        Host.Close();
        Observer.Observe('close', Walker.Take());
        Cleanup();
        Observer.Finish();
    end;

    // A value typed into the editable part's Note, then Close.
    [Test]
    procedure OpenEdit_NoAsk_PartSetValue_ThenClose()
    var
        Walker: Codeunit "NB534A Walker";
        Host: TestPage "NB534A Edit Host";
    begin
        Observer.Start();
        Observer.Expect('open', '2|O2;' + Reads('P', 2, 21) + 'P2;P1;');
        Observer.Expect('setvalue', '2|');
        Observer.Expect('close', 'P2;');
        Initialize(30, 2, 0);
        Host.OpenEdit();
        Host.Close();
        Walker.Take();
        Host.OpenEdit();
        Observer.Observe('open', Host.Lines."No.".Value() + '|' + Walker.Take());
        Host.Lines.Note.SetValue('X');
        Observer.Observe('setvalue', Host.Lines."No.".Value() + '|' + Walker.Take());
        Host.Close();
        Observer.Observe('close', Walker.Take());
        Cleanup();
        Observer.Finish();
    end;

    // The host's custom action, then Close.
    [Test]
    procedure OpenEdit_NoAsk_HostAction_ThenClose()
    var
        Walker: Codeunit "NB534A Walker";
        Host: TestPage "NB534A List Host";
    begin
        Observer.Start();
        Observer.Expect('open', '2|O2;' + Reads('P', 2, 21) + 'P2;P1;');
        Observer.Expect('action', '2|P2;A;' + Reads('P', 2, 21) + 'P2;P1;');
        Observer.Expect('close', 'P2;');
        Initialize(30, 2, 0);
        Host.OpenEdit();
        Host.Close();
        Walker.Take();
        Host.OpenEdit();
        Observer.Observe('open', Host.Lines."No.".Value() + '|' + Walker.Take());
        Host.Ping.Invoke();
        Observer.Observe('action', Host.Lines."No.".Value() + '|' + Walker.Take());
        Host.Close();
        Observer.Observe('close', Walker.Take());
        Cleanup();
        Observer.Finish();
    end;

    // The part's GoToKey(4), then Close.
    [Test]
    procedure OpenEdit_NoAsk_PartGoToKey4_ThenClose()
    var
        Walker: Codeunit "NB534A Walker";
        Host: TestPage "NB534A List Host";
    begin
        Observer.Start();
        Observer.Expect('open', '2|O2;' + Reads('P', 2, 21) + 'P2;P1;');
        Observer.Expect('gotokey', 'Yes|4|');
        Observer.Expect('close', 'P4;');
        Initialize(30, 2, 0);
        Host.OpenEdit();
        Host.Close();
        Walker.Take();
        Host.OpenEdit();
        Observer.Observe('open', Host.Lines."No.".Value() + '|' + Walker.Take());
        Observer.Observe('gotokey', Format(Host.Lines.GoToKey(4)) + '|' + Host.Lines."No.".Value() + '|' + Walker.Take());
        Host.Close();
        Observer.Observe('close', Walker.Take());
        Cleanup();
        Observer.Finish();
    end;

    // The host's Cancel action (an error is observed), then Close.
    [Test]
    procedure OpenEdit_NoAsk_HostCancel_ThenClose()
    var
        Walker: Codeunit "NB534A Walker";
        Host: TestPage "NB534A List Host";
    begin
        Observer.Start();
        Observer.Expect('open', '2|O2;' + Reads('P', 2, 21) + 'P2;P1;');
        Observer.Expect('cancel error|text', 'The built-in action = Cancel is not found on the page.');
        Observer.Expect('cancel error|code', 'TestActionNotFound');
        Observer.Expect('cancel', '2|');
        Observer.Expect('close', 'P2;');
        Initialize(30, 2, 0);
        Host.OpenEdit();
        Host.Close();
        Walker.Take();
        Host.OpenEdit();
        Observer.Observe('open', Host.Lines."No.".Value() + '|' + Walker.Take());
        asserterror Host.Cancel().Invoke();
        Observer.Observe('cancel error|text', GetLastErrorText());
        Observer.Observe('cancel error|code', GetLastErrorCode());
        Observer.Observe('cancel', Host.Lines."No.".Value() + '|' + Walker.Take());
        Host.Close();
        Observer.Observe('close', Walker.Take());
        Cleanup();
        Observer.Finish();
    end;

    // The host's GoToKey('Z'), a row it does not have, then Close.
    [Test]
    procedure OpenEdit_NoAsk_HostGoToKeyMissing_ThenClose()
    var
        Walker: Codeunit "NB534A Walker";
        Host: TestPage "NB534A List Host";
    begin
        Observer.Start();
        Observer.Expect('open', '2|O2;' + Reads('P', 2, 21) + 'P2;P1;');
        Observer.Expect('gotokey', 'No|A|2|');
        Observer.Expect('close', 'P2;');
        Initialize(30, 2, 0);
        Host.OpenEdit();
        Host.Close();
        Walker.Take();
        Host.OpenEdit();
        Observer.Observe('open', Host.Lines."No.".Value() + '|' + Walker.Take());
        Observer.Observe('gotokey', Format(Host.GoToKey('Z')) + '|' + Host.Code.Value() + '|' + Host.Lines."No.".Value() + '|' + Walker.Take());
        Host.Close();
        Observer.Observe('close', Walker.Take());
        Cleanup();
        Observer.Finish();
    end;
}
