// Probe PR 2150 (corpus pages/parts/PartOpenOnMovedRecLimits.al, codeunit "LT OPL Limit Tests"), copied with names and ids
// of its own: the limits of the states probe PRs 2071 and 2119 measured (review of runner PR 10543, round 3, HIGH 1, 2, 3, 6
// and 7). Each test expects BC's values, the same on each supported major (run 48766124596); the checker 70576 stands in for
// the corpus Probe Observer. Main reads each part from its first row. The head opens it on the row its OnOpenPage (or the
// subscriber) left Rec on, but over a key read descending, where main's refusal of a temporary list in another key stays.
// The last tests are HIGH 4's: the part's asked procedure changes its rows, their values or its view before Update(false).
// The ask runs before the part's open read (BC logs U(G) before the part's first P), so the open read and the second read read
// the rows as the ask left them, as the editable part's cell measured for a modified row (U(G);M2;P2;...). The head keeps the
// rows of the open read and refuses a second read over others. Nothing is asserted: BC's logs of these rows are not measured.

// The days of host row A the stored parts show (a copy of the corpus table "LT OPF Stored Day").
table 70572 "NB534L Stored Day"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; Code; Code[10]) { }
        field(2; Day; Date) { }
        field(3; "Day No."; Integer) { }
    }

    keys
    {
        key(PK; Code, Day) { Clustered = true; }
    }
}

// Expect the values of a test (Start, Expect), then Observe each: an error names the value that differs; Finish fails on an
// expected value the test did not observe.
codeunit 70576 "NB534L Check"
{
    var
        Expected: Dictionary of [Text, Text];
        Seen: List of [Text];

    procedure Start()
    begin
        Clear(Expected);
        Clear(Seen);
    end;

    procedure Expect(Name: Text; Value: Text)
    begin
        Expected.Set(Name, Value);
    end;

    procedure Observe(Name: Text; Value: Text)
    var
        Want: Text;
    begin
        if not Expected.Get(Name, Want) then
            Error('%1: BC observed no such value, got [%2]', Name, Value);
        if Value <> Want then
            Error('%1: expected [%2] but was [%3]', Name, Want, Value);
        Seen.Add(Name);
    end;

    procedure ObserveError(Name: Text)
    begin
        Observe(Name, GetLastErrorText());
    end;

    procedure Finish()
    var
        Name: Text;
    begin
        foreach Name in Expected.Keys() do
            if not Seen.Contains(Name) then
                Error('%1: not observed', Name);
    end;
}

// Rows numbered by No. with a secondary key on Seq (Seq = No): a view over Seq read descending puts the higher numbers first.
table 70570 "NB534L Seq Row"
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

// Days with a note; OnModify logs M<day>.
table 70571 "NB534L Logged Day"
{
    TableType = Temporary;

    fields
    {
        field(1; Day; Date) { }
        field(2; "Day No."; Integer) { }
        field(3; Note; Text[30]) { }
    }

    keys
    {
        key(PK; Day) { Clustered = true; }
    }

    trigger OnModify()
    var
        Walker: Codeunit "NB534L Walker";
    begin
        Walker.Add('M' + Format(Walker.DayNo(Day)));
    end;
}

// The log (Add, Take), the days (DayNo, DayOf) and the setup a test sets for its parts: Rows (N), Target (K) and AskKind (1 asks
// Update(false), 2 asks Update(true)).
codeunit 70573 "NB534L Walker"
{
    SingleInstance = true;

    var
        Entries: Text;
        RowCount: Integer;
        TargetNo: Integer;
        Kind: Integer;
        ChangeKind: Integer;

    procedure Add(Entry: Text)
    begin
        Entries += Entry + ';';
    end;

    procedure Take() Result: Text
    begin
        Result := Entries;
        Entries := '';
    end;

    procedure DayNo(Day: Date): Integer
    begin
        exit(Day - DMY2Date(1, 1, 2030) + 1);
    end;

    procedure DayOf(No: Integer): Date
    begin
        exit(DMY2Date(1, 1, 2030) + No - 1);
    end;

    procedure Setup(NewRows: Integer; NewTarget: Integer; NewKind: Integer)
    begin
        RowCount := NewRows;
        TargetNo := NewTarget;
        Kind := NewKind;
    end;

    procedure Rows(): Integer
    begin
        exit(RowCount);
    end;

    procedure Target(): Integer
    begin
        exit(TargetNo);
    end;

    procedure AskKind(): Integer
    begin
        exit(Kind);
    end;

    // Host row A; the stored days 1 to 30 of row A; the parts' setup; an empty log.
    procedure Prepare(Rows: Integer; Target: Integer; AskKind: Integer)
    var
        HostRow: Record "NB534 Day Host";
        Stored: Record "NB534L Stored Day";
        No: Integer;
    begin
        HostRow.DeleteAll();
        HostRow.Code := 'A';
        HostRow.Insert();
        Stored.DeleteAll();
        for No := 1 to 30 do begin
            Stored.Init();
            Stored.Code := 'A';
            Stored.Day := DayOf(No);
            Stored."Day No." := No;
            Stored.Insert();
        end;
        Setup(Rows, Target, AskKind);
        SetChange(0);
        Take();
    end;

    // The rows the other tests of this app use stay as they were: no host row, no stored day.
    procedure Clean()
    var
        HostRow: Record "NB534 Day Host";
        Stored: Record "NB534L Stored Day";
    begin
        HostRow.DeleteAll();
        Stored.DeleteAll();
    end;

    // What the asked procedure of part 70598 changes before its Update(false) (`NB534L Change Part`); 0: nothing.
    procedure SetChange(NewChange: Integer)
    begin
        ChangeKind := NewChange;
    end;

    procedure Change(): Integer
    begin
        exit(ChangeKind);
    end;

    // The Update the walker's AskKind asks of a part.
    procedure Ask(var Save: Boolean): Boolean
    begin
        Save := Kind = 2;
        exit(Kind <> 0);
    end;
}

// OnOpenPageEvent of part 70586: fills days 1 to 30 and gets day 2 through the event's Rec (the part has no OnOpenPage).
codeunit 70574 "NB534L Open Subscriber"
{
    [EventSubscriber(ObjectType::Page, Page::"NB534L Event Part", 'OnOpenPageEvent', '', false, false)]
    local procedure FillAndGet(var Rec: Record "NB534 Day Row")
    var
        Walker: Codeunit "NB534L Walker";
        No: Integer;
    begin
        for No := 1 to 30 do begin
            Rec.Init();
            Rec.Day := Walker.DayOf(No);
            Rec."Day No." := No;
            Rec.Insert();
        end;
        Rec.Get(Walker.DayOf(2));
        Walker.Add('O' + Format(Walker.DayNo(Rec.Day)));
    end;
}

// A ListPart whose OnOpenPage fills days 1 to Rows and gets day Target (the walker's setup).
page 70577 "NB534L Count Part"
{
    PageType = ListPart;
    SourceTable = "NB534 Day Row";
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
                field("Day No."; Rec."Day No.") { ApplicationArea = All; }
            }
        }
    }

    trigger OnOpenPage()
    var
        No: Integer;
    begin
        for No := 1 to Walker.Rows() do begin
            Rec.Init();
            Rec.Day := Walker.DayOf(No);
            Rec."Day No." := No;
            Rec.Insert();
        end;
        Rec.Get(Walker.DayOf(Walker.Target()));
        Walker.Add('O' + Format(Walker.DayNo(Rec.Day)));
    end;

    trigger OnAfterGetRecord()
    begin
        Walker.Add('P' + Format(Walker.DayNo(Rec.Day)));
    end;

    var
        Walker: Codeunit "NB534L Walker";

    procedure Ask(Who: Text)
    var
        Save: Boolean;
    begin
        Walker.Add('U(' + Who + ')');
        if Walker.Ask(Save) then
            CurrPage.Update(Save);
    end;
}

// A ListPlus host that asks nothing of its part.
page 70578 "NB534L Count Host"
{
    PageType = ListPlus;
    SourceTable = "NB534 Day Host";
    InsertAllowed = false;
    DeleteAllowed = false;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            field(Code; Rec.Code) { ApplicationArea = All; }
            part(Lines; "NB534L Count Part") { ApplicationArea = All; }
        }
    }
}

// A ListPlus host whose OnAfterGetRecord calls the part's procedure.
page 70579 "NB534L Count Ask Host"
{
    PageType = ListPlus;
    SourceTable = "NB534 Day Host";
    InsertAllowed = false;
    DeleteAllowed = false;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            field(Code; Rec.Code) { ApplicationArea = All; }
            part(Lines; "NB534L Count Part") { ApplicationArea = All; }
        }
    }

    trigger OnAfterGetRecord()
    begin
        CurrPage.Lines.Page.Ask('G');
    end;
}

// A ListPart over Seq descending whose OnOpenPage fills rows 1 to Rows (Seq = No.) and gets row Target.
page 70580 "NB534L Desc Part"
{
    PageType = ListPart;
    SourceTable = "NB534L Seq Row";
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
                field("No."; Rec."No.") { ApplicationArea = All; }
            }
        }
    }

    trigger OnOpenPage()
    var
        No: Integer;
    begin
        Rec.SetCurrentKey(Seq);
        Rec.Ascending(false);
        for No := 1 to Walker.Rows() do begin
            Rec.Init();
            Rec."No." := No;
            Rec.Seq := No;
            Rec.Insert();
        end;
        Rec.Get(Walker.Target());
        Walker.Add('O' + Format(Rec."No."));
    end;

    trigger OnAfterGetRecord()
    begin
        Walker.Add('P' + Format(Rec."No."));
    end;

    var
        Walker: Codeunit "NB534L Walker";
}

page 70581 "NB534L Desc Host"
{
    PageType = ListPlus;
    SourceTable = "NB534 Day Host";
    InsertAllowed = false;
    DeleteAllowed = false;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            field(Code; Rec.Code) { ApplicationArea = All; }
            part(Lines; "NB534L Desc Part") { ApplicationArea = All; }
        }
    }
}

// A ListPart over the stored days of its host's row; OnOpenPage gets day 2 of row A.
page 70582 "NB534L Stored Part"
{
    PageType = ListPart;
    SourceTable = "NB534L Stored Day";
    Editable = false;
    InsertAllowed = false;
    DeleteAllowed = false;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field("Day No."; Rec."Day No.") { ApplicationArea = All; }
            }
        }
    }

    trigger OnOpenPage()
    begin
        Rec.Get('A', Walker.DayOf(2));
        Walker.Add('O' + Format(Walker.DayNo(Rec.Day)));
    end;

    trigger OnAfterGetRecord()
    begin
        Walker.Add('P' + Format(Walker.DayNo(Rec.Day)));
    end;

    var
        Walker: Codeunit "NB534L Walker";

    procedure Ask(Who: Text)
    var
        Save: Boolean;
    begin
        Walker.Add('U(' + Who + ')');
        if Walker.Ask(Save) then
            CurrPage.Update(Save);
    end;
}

// Part 70582 as a CardPart.
page 70583 "NB534L Stored Card Part"
{
    PageType = CardPart;
    SourceTable = "NB534L Stored Day";
    Editable = false;
    InsertAllowed = false;
    DeleteAllowed = false;

    layout
    {
        area(Content)
        {
            field("Day No."; Rec."Day No.") { ApplicationArea = All; }
        }
    }

    trigger OnOpenPage()
    begin
        Rec.Get('A', Walker.DayOf(2));
        Walker.Add('O' + Format(Walker.DayNo(Rec.Day)));
    end;

    trigger OnAfterGetRecord()
    begin
        Walker.Add('P' + Format(Walker.DayNo(Rec.Day)));
    end;

    var
        Walker: Codeunit "NB534L Walker";

    procedure Ask(Who: Text)
    var
        Save: Boolean;
    begin
        Walker.Add('U(' + Who + ')');
        if Walker.Ask(Save) then
            CurrPage.Update(Save);
    end;
}

// A Document host linked to part 70582 by Code, whose OnAfterGetRecord calls the part's procedure.
page 70584 "NB534L Stored Doc Host"
{
    PageType = Document;
    SourceTable = "NB534 Day Host";
    InsertAllowed = false;
    DeleteAllowed = false;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            field(Code; Rec.Code) { ApplicationArea = All; }
            part(Lines; "NB534L Stored Part") { ApplicationArea = All; SubPageLink = Code = field(Code); }
        }
    }

    trigger OnAfterGetRecord()
    begin
        CurrPage.Lines.Page.Ask('G');
    end;
}

// Host 70584 with the CardPart 70583.
page 70585 "NB534L Stored Card Doc Host"
{
    PageType = Document;
    SourceTable = "NB534 Day Host";
    InsertAllowed = false;
    DeleteAllowed = false;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            field(Code; Rec.Code) { ApplicationArea = All; }
            part(Lines; "NB534L Stored Card Part") { ApplicationArea = All; SubPageLink = Code = field(Code); }
        }
    }

    trigger OnAfterGetRecord()
    begin
        CurrPage.Lines.Page.Ask('G');
    end;
}

// A ListPart without OnOpenPage: the subscriber 70574 fills it and gets day 2.
page 70586 "NB534L Event Part"
{
    PageType = ListPart;
    SourceTable = "NB534 Day Row";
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
                field("Day No."; Rec."Day No.") { ApplicationArea = All; }
            }
        }
    }

    trigger OnAfterGetRecord()
    begin
        Walker.Add('P' + Format(Walker.DayNo(Rec.Day)));
    end;

    var
        Walker: Codeunit "NB534L Walker";
}

page 70587 "NB534L Event Host"
{
    PageType = ListPlus;
    SourceTable = "NB534 Day Host";
    InsertAllowed = false;
    DeleteAllowed = false;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            field(Code; Rec.Code) { ApplicationArea = All; }
            part(Lines; "NB534L Event Part") { ApplicationArea = All; }
        }
    }
}

// A second ListPart whose OnOpenPage fills days 1 to 5 and finds the first; it logs Q<day>.
page 70588 "NB534L Second Part"
{
    PageType = ListPart;
    SourceTable = "NB534 Day Row";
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
                field("Day No."; Rec."Day No.") { ApplicationArea = All; }
            }
        }
    }

    trigger OnOpenPage()
    var
        No: Integer;
    begin
        for No := 1 to 5 do begin
            Rec.Init();
            Rec.Day := Walker.DayOf(No);
            Rec."Day No." := No;
            Rec.Insert();
        end;
        Rec.FindFirst();
    end;

    trigger OnAfterGetRecord()
    begin
        Walker.Add('Q' + Format(Walker.DayNo(Rec.Day)));
    end;

    var
        Walker: Codeunit "NB534L Walker";
}

// Host 70579 with the second part 70588 after the first.
page 70589 "NB534L Two Part Host"
{
    PageType = ListPlus;
    SourceTable = "NB534 Day Host";
    InsertAllowed = false;
    DeleteAllowed = false;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            field(Code; Rec.Code) { ApplicationArea = All; }
            part(Lines; "NB534L Count Part") { ApplicationArea = All; }
            part(Other; "NB534L Second Part") { ApplicationArea = All; }
        }
    }

    trigger OnAfterGetRecord()
    begin
        CurrPage.Lines.Page.Ask('G');
    end;
}

// An editable ListPart over table 70571: OnOpenPage fills days 1 to 30 and gets day 2; its procedure modifies the row (the
// table's OnModify runs) before it asks Update(false).
page 70590 "NB534L Edit Part"
{
    PageType = ListPart;
    SourceTable = "NB534L Logged Day";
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
                field("Day No."; Rec."Day No.") { ApplicationArea = All; }
                field(Note; Rec.Note) { ApplicationArea = All; }
            }
        }
    }

    trigger OnOpenPage()
    var
        No: Integer;
    begin
        for No := 1 to 30 do begin
            Rec.Init();
            Rec.Day := Walker.DayOf(No);
            Rec."Day No." := No;
            Rec.Insert();
        end;
        Rec.Get(Walker.DayOf(2));
        Walker.Add('O' + Format(Walker.DayNo(Rec.Day)));
    end;

    trigger OnAfterGetRecord()
    begin
        Walker.Add('P' + Format(Walker.DayNo(Rec.Day)));
    end;

    var
        Walker: Codeunit "NB534L Walker";

    procedure Ask(Who: Text)
    begin
        Walker.Add('U(' + Who + ')');
        Rec.Note := 'Asked';
        if not TryModify() then begin
            Walker.Add('E(' + GetLastErrorText() + ')');
            ClearLastError();
        end;
        CurrPage.Update(false);
    end;

    // Modify(true) of the row the part stands on; false when it raises (the procedure logs E(<error>) and goes on).
    [TryFunction]
    local procedure TryModify()
    begin
        Rec.Modify(true);
    end;
}

page 70591 "NB534L Edit Host"
{
    PageType = ListPlus;
    SourceTable = "NB534 Day Host";
    InsertAllowed = false;
    DeleteAllowed = false;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            field(Code; Rec.Code) { ApplicationArea = All; }
            part(Lines; "NB534L Edit Part") { ApplicationArea = All; }
        }
    }

    trigger OnAfterGetRecord()
    begin
        CurrPage.Lines.Page.Ask('G');
    end;
}

// Part 70577 fixed to days 1 to 30 and day 2, whose OnAfterGetRecord sets the global ShownNo the page shows.
page 70592 "NB534L Global Part"
{
    PageType = ListPart;
    SourceTable = "NB534 Day Row";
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
                field("Day No."; Rec."Day No.") { ApplicationArea = All; }
                field(Shown; ShownNo) { ApplicationArea = All; }
            }
        }
    }

    trigger OnOpenPage()
    var
        No: Integer;
    begin
        for No := 1 to 30 do begin
            Rec.Init();
            Rec.Day := Walker.DayOf(No);
            Rec."Day No." := No;
            Rec.Insert();
        end;
        Rec.Get(Walker.DayOf(2));
        Walker.Add('O' + Format(Walker.DayNo(Rec.Day)));
    end;

    trigger OnAfterGetRecord()
    begin
        ShownNo := Walker.DayNo(Rec.Day);
        Walker.Add('P' + Format(ShownNo));
    end;

    var
        Walker: Codeunit "NB534L Walker";
        ShownNo: Integer;

    procedure Ask(Who: Text)
    begin
        Walker.Add('U(' + Who + ')');
        CurrPage.Update(false);
    end;
}

page 70593 "NB534L Global Host"
{
    PageType = ListPlus;
    SourceTable = "NB534 Day Host";
    InsertAllowed = false;
    DeleteAllowed = false;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            field(Code; Rec.Code) { ApplicationArea = All; }
            part(Lines; "NB534L Global Part") { ApplicationArea = All; }
        }
    }

    trigger OnAfterGetRecord()
    begin
        CurrPage.Lines.Page.Ask('G');
    end;
}

// A Worksheet host that asks nothing of part 70577.
page 70594 "NB534L Sheet Host"
{
    PageType = Worksheet;
    SourceTable = "NB534 Day Host";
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
            part(Lines; "NB534L Count Part") { ApplicationArea = All; }
        }
    }
}

// Host 70594 whose OnAfterGetRecord calls the part's procedure.
page 70595 "NB534L Sheet Ask Host"
{
    PageType = Worksheet;
    SourceTable = "NB534 Day Host";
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
            part(Lines; "NB534L Count Part") { ApplicationArea = All; }
        }
    }

    trigger OnAfterGetRecord()
    begin
        CurrPage.Lines.Page.Ask('G');
    end;
}

// A ListPart whose OnOpenPage fills days 1 and 2 and gets day 2; it logs OnAfterGetCurrRecord as C<day>.
page 70596 "NB534L Current Part"
{
    PageType = ListPart;
    SourceTable = "NB534 Day Row";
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
                field("Day No."; Rec."Day No.") { ApplicationArea = All; }
            }
        }
    }

    trigger OnOpenPage()
    var
        No: Integer;
    begin
        for No := 1 to 2 do begin
            Rec.Init();
            Rec.Day := Walker.DayOf(No);
            Rec."Day No." := No;
            Rec.Insert();
        end;
        Rec.Get(Walker.DayOf(2));
        Walker.Add('O' + Format(Walker.DayNo(Rec.Day)));
    end;

    trigger OnAfterGetRecord()
    begin
        Walker.Add('P' + Format(Walker.DayNo(Rec.Day)));
    end;

    trigger OnAfterGetCurrRecord()
    begin
        Walker.Add('C' + Format(Walker.DayNo(Rec.Day)));
    end;

    var
        Walker: Codeunit "NB534L Walker";
}

// A Card host that asks nothing of part 70596; the tests open it by OpenView.
page 70597 "NB534L Current Card Host"
{
    PageType = Card;
    SourceTable = "NB534 Day Host";
    InsertAllowed = false;
    DeleteAllowed = false;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            field(Code; Rec.Code) { ApplicationArea = All; }
            part(Lines; "NB534L Current Part") { ApplicationArea = All; }
        }
    }
}

codeunit 70575 "NB534L Limit Tests"
{
    Subtype = Test;

    var
        Observer: Codeunit "NB534L Check";

    // The stored, linked Document cell by OpenView.
    [Test]
    procedure OpenView_Document_StoredListPart_UpdateFalse()
    var
        Walker: Codeunit "NB534L Walker";
        Host: TestPage "NB534L Stored Doc Host";
    begin
        Observer.Start();
        Observer.Expect('open', '2|O2;U(G);P2;P3;P4;P5;P6;P7;P8;P9;P10;P11;P12;P13;P14;P15;P16;P17;P18;P19;P20;P21;P2;P1;P2;P2;P3;P4;P5;P6;P7;P8;P9;P10;P11;P12;P13;P14;P15;P16;P17;P18;P19;P20;P21;P2;P1;');
        Observer.Expect('close', 'P2;');
        Walker.Prepare(30, 2, 1);
        Host.OpenView();
        Host.Close();
        Walker.Take();
        Host.OpenView();
        Observer.Observe('open', Host.Lines."Day No.".Value() + '|' + Walker.Take());
        Host.Close();
        Observer.Observe('close', Walker.Take());
        Walker.Clean();
        Observer.Finish();
    end;

    // The stored, linked Document cell with a CardPart.
    [Test]
    procedure OpenEdit_Document_StoredCardPart_UpdateFalse()
    var
        Walker: Codeunit "NB534L Walker";
        Host: TestPage "NB534L Stored Card Doc Host";
    begin
        Observer.Start();
        Observer.Expect('open', '2|O2;U(G);P2;P2;');
        Observer.Expect('close', '');
        Walker.Prepare(30, 2, 1);
        Host.OpenEdit();
        Host.Close();
        Walker.Take();
        Host.OpenEdit();
        Observer.Observe('open', Host.Lines."Day No.".Value() + '|' + Walker.Take());
        Host.Close();
        Observer.Observe('close', Walker.Take());
        Walker.Clean();
        Observer.Finish();
    end;

    // The stored, linked Document cell asking Update(true).
    [Test]
    procedure OpenEdit_Document_StoredListPart_UpdateTrue()
    var
        Walker: Codeunit "NB534L Walker";
        Host: TestPage "NB534L Stored Doc Host";
    begin
        Observer.Start();
        Observer.Expect('open', '2|O2;U(G);P2;P3;P4;P5;P6;P7;P8;P9;P10;P11;P12;P13;P14;P15;P16;P17;P18;P19;P20;P21;P2;P1;P2;P2;P3;P4;P5;P6;P7;P8;P9;P10;P11;P12;P13;P14;P15;P16;P17;P18;P19;P20;P21;P2;P1;');
        Observer.Expect('close', 'P2;');
        Walker.Prepare(30, 2, 2);
        Host.OpenEdit();
        Host.Close();
        Walker.Take();
        Host.OpenEdit();
        Observer.Observe('open', Host.Lines."Day No.".Value() + '|' + Walker.Take());
        Host.Close();
        Observer.Observe('close', Walker.Take());
        Walker.Clean();
        Observer.Finish();
    end;

    // All three flips together: OpenView, a CardPart, Update(true).
    [Test]
    procedure OpenView_Document_StoredCardPart_UpdateTrue()
    var
        Walker: Codeunit "NB534L Walker";
        Host: TestPage "NB534L Stored Card Doc Host";
    begin
        Observer.Start();
        Observer.Expect('open', '2|O2;U(G);P2;P2;');
        Observer.Expect('close', '');
        Walker.Prepare(30, 2, 2);
        Host.OpenView();
        Host.Close();
        Walker.Take();
        Host.OpenView();
        Observer.Observe('open', Host.Lines."Day No.".Value() + '|' + Walker.Take());
        Host.Close();
        Observer.Observe('close', Walker.Take());
        Walker.Clean();
        Observer.Finish();
    end;

    // 1 rows above day 2, 5 below; nothing asks.
    [Test]
    procedure OpenEdit_ListPlus_NoAsk_Above1_Below5()
    var
        Walker: Codeunit "NB534L Walker";
        Host: TestPage "NB534L Count Host";
    begin
        Observer.Start();
        Observer.Expect('open', '2|O2;P2;P3;P4;P5;P6;P7;P2;P1;');
        Observer.Expect('close', 'P2;');
        Walker.Prepare(7, 2, 0);
        Host.OpenEdit();
        Host.Close();
        Walker.Take();
        Host.OpenEdit();
        Observer.Observe('open', Host.Lines."Day No.".Value() + '|' + Walker.Take());
        Host.Close();
        Observer.Observe('close', Walker.Take());
        Walker.Clean();
        Observer.Finish();
    end;

    // 2 rows above day 3, 5 below; nothing asks.
    [Test]
    procedure OpenEdit_ListPlus_NoAsk_Above2_Below5()
    var
        Walker: Codeunit "NB534L Walker";
        Host: TestPage "NB534L Count Host";
    begin
        Observer.Start();
        Observer.Expect('open', '3|O3;P3;P4;P5;P6;P7;P8;P3;P2;P1;');
        Observer.Expect('close', 'P3;');
        Walker.Prepare(8, 3, 0);
        Host.OpenEdit();
        Host.Close();
        Walker.Take();
        Host.OpenEdit();
        Observer.Observe('open', Host.Lines."Day No.".Value() + '|' + Walker.Take());
        Host.Close();
        Observer.Observe('close', Walker.Take());
        Walker.Clean();
        Observer.Finish();
    end;

    // 10 rows above day 11, 5 below; nothing asks.
    [Test]
    procedure OpenEdit_ListPlus_NoAsk_Above10_Below5()
    var
        Walker: Codeunit "NB534L Walker";
        Host: TestPage "NB534L Count Host";
    begin
        Observer.Start();
        Observer.Expect('open', '11|O11;P11;P12;P13;P14;P15;P16;P11;P10;P9;P8;P7;P6;P5;P4;P3;P2;P1;');
        Observer.Expect('close', 'P11;');
        Walker.Prepare(16, 11, 0);
        Host.OpenEdit();
        Host.Close();
        Walker.Take();
        Host.OpenEdit();
        Observer.Observe('open', Host.Lines."Day No.".Value() + '|' + Walker.Take());
        Host.Close();
        Observer.Observe('close', Walker.Take());
        Walker.Clean();
        Observer.Finish();
    end;

    // 19 rows above day 20, 5 below; nothing asks.
    [Test]
    procedure OpenEdit_ListPlus_NoAsk_Above19_Below5()
    var
        Walker: Codeunit "NB534L Walker";
        Host: TestPage "NB534L Count Host";
    begin
        Observer.Start();
        Observer.Expect('open', '20|O20;P20;P21;P22;P23;P24;P25;P20;P19;P18;P17;P16;P15;P14;P13;P12;P11;P10;P9;P8;P7;P6;P5;P4;P3;P2;P1;');
        Observer.Expect('close', 'P20;');
        Walker.Prepare(25, 20, 0);
        Host.OpenEdit();
        Host.Close();
        Walker.Take();
        Host.OpenEdit();
        Observer.Observe('open', Host.Lines."Day No.".Value() + '|' + Walker.Take());
        Host.Close();
        Observer.Observe('close', Walker.Take());
        Walker.Clean();
        Observer.Finish();
    end;

    // 20 rows above day 21, 5 below; nothing asks.
    [Test]
    procedure OpenEdit_ListPlus_NoAsk_Above20_Below5()
    var
        Walker: Codeunit "NB534L Walker";
        Host: TestPage "NB534L Count Host";
    begin
        Observer.Start();
        Observer.Expect('open', '21|O21;P21;P22;P23;P24;P25;P26;P21;P20;P19;P18;P17;P16;P15;P14;P13;P12;P11;P10;P9;P8;P7;P6;P5;P4;P3;P2;P1;');
        Observer.Expect('close', 'P21;');
        Walker.Prepare(26, 21, 0);
        Host.OpenEdit();
        Host.Close();
        Walker.Take();
        Host.OpenEdit();
        Observer.Observe('open', Host.Lines."Day No.".Value() + '|' + Walker.Take());
        Host.Close();
        Observer.Observe('close', Walker.Take());
        Walker.Clean();
        Observer.Finish();
    end;

    // 21 rows above day 22, 5 below; nothing asks.
    [Test]
    procedure OpenEdit_ListPlus_NoAsk_Above21_Below5()
    var
        Walker: Codeunit "NB534L Walker";
        Host: TestPage "NB534L Count Host";
    begin
        Observer.Start();
        Observer.Expect('open', '22|O22;P22;P23;P24;P25;P26;P27;P22;P21;P20;P19;P18;P17;P16;P15;P14;P13;P12;P11;P10;P9;P8;P7;P6;P5;P4;P3;P2;');
        Observer.Expect('close', 'P22;');
        Walker.Prepare(27, 22, 0);
        Host.OpenEdit();
        Host.Close();
        Walker.Take();
        Host.OpenEdit();
        Observer.Observe('open', Host.Lines."Day No.".Value() + '|' + Walker.Take());
        Host.Close();
        Observer.Observe('close', Walker.Take());
        Walker.Clean();
        Observer.Finish();
    end;

    // 2 rows above day 3, 0 below; nothing asks.
    [Test]
    procedure OpenEdit_ListPlus_NoAsk_Above2_Below0()
    var
        Walker: Codeunit "NB534L Walker";
        Host: TestPage "NB534L Count Host";
    begin
        Observer.Start();
        Observer.Expect('open', '3|O3;P3;P2;P1;');
        Observer.Expect('close', 'P3;');
        Walker.Prepare(3, 3, 0);
        Host.OpenEdit();
        Host.Close();
        Walker.Take();
        Host.OpenEdit();
        Observer.Observe('open', Host.Lines."Day No.".Value() + '|' + Walker.Take());
        Host.Close();
        Observer.Observe('close', Walker.Take());
        Walker.Clean();
        Observer.Finish();
    end;

    // 2 rows above day 3, 1 below; nothing asks.
    [Test]
    procedure OpenEdit_ListPlus_NoAsk_Above2_Below1()
    var
        Walker: Codeunit "NB534L Walker";
        Host: TestPage "NB534L Count Host";
    begin
        Observer.Start();
        Observer.Expect('open', '3|O3;P3;P4;P3;P2;P1;');
        Observer.Expect('close', 'P3;');
        Walker.Prepare(4, 3, 0);
        Host.OpenEdit();
        Host.Close();
        Walker.Take();
        Host.OpenEdit();
        Observer.Observe('open', Host.Lines."Day No.".Value() + '|' + Walker.Take());
        Host.Close();
        Observer.Observe('close', Walker.Take());
        Walker.Clean();
        Observer.Finish();
    end;

    // 2 rows above day 3, 2 below; nothing asks.
    [Test]
    procedure OpenEdit_ListPlus_NoAsk_Above2_Below2()
    var
        Walker: Codeunit "NB534L Walker";
        Host: TestPage "NB534L Count Host";
    begin
        Observer.Start();
        Observer.Expect('open', '3|O3;P3;P4;P5;P3;P2;P1;');
        Observer.Expect('close', 'P3;');
        Walker.Prepare(5, 3, 0);
        Host.OpenEdit();
        Host.Close();
        Walker.Take();
        Host.OpenEdit();
        Observer.Observe('open', Host.Lines."Day No.".Value() + '|' + Walker.Take());
        Host.Close();
        Observer.Observe('close', Walker.Take());
        Walker.Clean();
        Observer.Finish();
    end;

    // 2 rows above day 3, 10 below; nothing asks.
    [Test]
    procedure OpenEdit_ListPlus_NoAsk_Above2_Below10()
    var
        Walker: Codeunit "NB534L Walker";
        Host: TestPage "NB534L Count Host";
    begin
        Observer.Start();
        Observer.Expect('open', '3|O3;P3;P4;P5;P6;P7;P8;P9;P10;P11;P12;P13;P3;P2;P1;');
        Observer.Expect('close', 'P3;');
        Walker.Prepare(13, 3, 0);
        Host.OpenEdit();
        Host.Close();
        Walker.Take();
        Host.OpenEdit();
        Observer.Observe('open', Host.Lines."Day No.".Value() + '|' + Walker.Take());
        Host.Close();
        Observer.Observe('close', Walker.Take());
        Walker.Clean();
        Observer.Finish();
    end;

    // 2 rows above day 3, 19 below; nothing asks.
    [Test]
    procedure OpenEdit_ListPlus_NoAsk_Above2_Below19()
    var
        Walker: Codeunit "NB534L Walker";
        Host: TestPage "NB534L Count Host";
    begin
        Observer.Start();
        Observer.Expect('open', '3|O3;P3;P4;P5;P6;P7;P8;P9;P10;P11;P12;P13;P14;P15;P16;P17;P18;P19;P20;P21;P22;P3;P2;P1;');
        Observer.Expect('close', 'P3;');
        Walker.Prepare(22, 3, 0);
        Host.OpenEdit();
        Host.Close();
        Walker.Take();
        Host.OpenEdit();
        Observer.Observe('open', Host.Lines."Day No.".Value() + '|' + Walker.Take());
        Host.Close();
        Observer.Observe('close', Walker.Take());
        Walker.Clean();
        Observer.Finish();
    end;

    // 2 rows above day 3, 20 below; nothing asks.
    [Test]
    procedure OpenEdit_ListPlus_NoAsk_Above2_Below20()
    var
        Walker: Codeunit "NB534L Walker";
        Host: TestPage "NB534L Count Host";
    begin
        Observer.Start();
        Observer.Expect('open', '3|O3;P3;P4;P5;P6;P7;P8;P9;P10;P11;P12;P13;P14;P15;P16;P17;P18;P19;P20;P21;P22;P3;P2;P1;');
        Observer.Expect('close', 'P3;');
        Walker.Prepare(23, 3, 0);
        Host.OpenEdit();
        Host.Close();
        Walker.Take();
        Host.OpenEdit();
        Observer.Observe('open', Host.Lines."Day No.".Value() + '|' + Walker.Take());
        Host.Close();
        Observer.Observe('close', Walker.Take());
        Walker.Clean();
        Observer.Finish();
    end;

    // 2 rows above day 3, 21 below; nothing asks.
    [Test]
    procedure OpenEdit_ListPlus_NoAsk_Above2_Below21()
    var
        Walker: Codeunit "NB534L Walker";
        Host: TestPage "NB534L Count Host";
    begin
        Observer.Start();
        Observer.Expect('open', '3|O3;P3;P4;P5;P6;P7;P8;P9;P10;P11;P12;P13;P14;P15;P16;P17;P18;P19;P20;P21;P22;P3;P2;P1;');
        Observer.Expect('close', 'P3;');
        Walker.Prepare(24, 3, 0);
        Host.OpenEdit();
        Host.Close();
        Walker.Take();
        Host.OpenEdit();
        Observer.Observe('open', Host.Lines."Day No.".Value() + '|' + Walker.Take());
        Host.Close();
        Observer.Observe('close', Walker.Take());
        Walker.Clean();
        Observer.Finish();
    end;

    // 21 rows above day 22, 5 below; the host asks Update(false).
    [Test]
    procedure OpenEdit_ListPlus_UpdateFalse_Above21_Below5()
    var
        Walker: Codeunit "NB534L Walker";
        Host: TestPage "NB534L Count Ask Host";
    begin
        Observer.Start();
        Observer.Expect('open', '22|O22;U(G);P22;P23;P24;P25;P26;P27;P22;P21;P20;P19;P18;P17;P16;P15;P14;P13;P12;P11;P10;P9;P8;P7;P6;P5;P4;P3;P2;P22;P22;P23;P24;P25;P26;P27;P22;P21;P20;P19;P18;P17;P16;P15;P14;P13;P12;P11;P10;P9;P8;P7;P6;P5;P4;P3;P2;');
        Observer.Expect('close', 'P22;');
        Walker.Prepare(27, 22, 1);
        Host.OpenEdit();
        Host.Close();
        Walker.Take();
        Host.OpenEdit();
        Observer.Observe('open', Host.Lines."Day No.".Value() + '|' + Walker.Take());
        Host.Close();
        Observer.Observe('close', Walker.Take());
        Walker.Clean();
        Observer.Finish();
    end;

    // 2 rows above day 3, 21 below; the host asks Update(false).
    [Test]
    procedure OpenEdit_ListPlus_UpdateFalse_Above2_Below21()
    var
        Walker: Codeunit "NB534L Walker";
        Host: TestPage "NB534L Count Ask Host";
    begin
        Observer.Start();
        Observer.Expect('open', '3|O3;U(G);P3;P4;P5;P6;P7;P8;P9;P10;P11;P12;P13;P14;P15;P16;P17;P18;P19;P20;P21;P22;P3;P2;P1;P3;P3;P4;P5;P6;P7;P8;P9;P10;P11;P12;P13;P14;P15;P16;P17;P18;P19;P20;P21;P22;P3;P2;P1;');
        Observer.Expect('close', 'P3;');
        Walker.Prepare(24, 3, 1);
        Host.OpenEdit();
        Host.Close();
        Walker.Take();
        Host.OpenEdit();
        Observer.Observe('open', Host.Lines."Day No.".Value() + '|' + Walker.Take());
        Host.Close();
        Observer.Observe('close', Walker.Take());
        Walker.Clean();
        Observer.Finish();
    end;

    // A subscriber of OnOpenPageEvent fills the part and gets day 2; nothing asks.
    [Test]
    procedure OpenEdit_ListPlus_NoAsk_SubscriberGetDay2()
    var
        Walker: Codeunit "NB534L Walker";
        Host: TestPage "NB534L Event Host";
    begin
        Observer.Start();
        Observer.Expect('open', '2|O2;P2;P3;P4;P5;P6;P7;P8;P9;P10;P11;P12;P13;P14;P15;P16;P17;P18;P19;P20;P21;P2;P1;');
        Observer.Expect('close', 'P2;');
        Walker.Prepare(30, 2, 0);
        Host.OpenEdit();
        Host.Close();
        Walker.Take();
        Host.OpenEdit();
        Observer.Observe('open', Host.Lines."Day No.".Value() + '|' + Walker.Take());
        Host.Close();
        Observer.Observe('close', Walker.Take());
        Walker.Clean();
        Observer.Finish();
    end;

    // A host with a second part; the host asks the first part Update(false).
    [Test]
    procedure OpenEdit_ListPlus_TwoParts_UpdateFalse()
    var
        Walker: Codeunit "NB534L Walker";
        Host: TestPage "NB534L Two Part Host";
    begin
        Observer.Start();
        Observer.Expect('open', '2/1|O2;U(G);P2;P3;P4;P5;P6;P7;P8;P9;P10;P11;P12;P13;P14;P15;P16;P17;P18;P19;P20;P21;P2;P1;Q1;Q2;Q3;Q4;Q5;Q1;P2;P2;P3;P4;P5;P6;P7;P8;P9;P10;P11;P12;P13;P14;P15;P16;P17;P18;P19;P20;P21;P2;P1;');
        Observer.Expect('close', 'P2;');
        Walker.Prepare(30, 2, 1);
        Host.OpenEdit();
        Host.Close();
        Walker.Take();
        Host.OpenEdit();
        Observer.Observe('open', Host.Lines."Day No.".Value() + '/' + Host.Other."Day No.".Value() + '|' + Walker.Take());
        Host.Close();
        Observer.Observe('close', Walker.Take());
        Walker.Clean();
        Observer.Finish();
    end;

    // An editable part whose procedure modifies day 2 (OnModify runs) before Update(false).
    [Test]
    procedure OpenEdit_ListPlus_EditablePart_ModifyThenUpdateFalse()
    var
        Walker: Codeunit "NB534L Walker";
        Host: TestPage "NB534L Edit Host";
    begin
        Observer.Start();
        Observer.Expect('open', '2|O2;U(G);M2;P2;P3;P4;P5;P6;P7;P8;P9;P10;P11;P12;P13;P14;P15;P16;P17;P18;P19;P20;P21;P2;P1;P2;P2;P3;P4;P5;P6;P7;P8;P9;P10;P11;P12;P13;P14;P15;P16;P17;P18;P19;P20;P21;P2;P1;');
        Observer.Expect('close', 'P2;');
        Walker.Prepare(30, 2, 0);
        Host.OpenEdit();
        Host.Close();
        Walker.Take();
        Host.OpenEdit();
        Observer.Observe('open', Host.Lines."Day No.".Value() + '|' + Walker.Take());
        Host.Close();
        Observer.Observe('close', Walker.Take());
        Walker.Clean();
        Observer.Finish();
    end;

    // A part whose OnAfterGetRecord sets the global it shows; the host asks Update(false).
    [Test]
    procedure OpenEdit_ListPlus_GlobalShown_UpdateFalse()
    var
        Walker: Codeunit "NB534L Walker";
        Host: TestPage "NB534L Global Host";
    begin
        Observer.Start();
        Observer.Expect('open', '2/2|O2;U(G);P2;P3;P4;P5;P6;P7;P8;P9;P10;P11;P12;P13;P14;P15;P16;P17;P18;P19;P20;P21;P2;P1;P2;P2;P3;P4;P5;P6;P7;P8;P9;P10;P11;P12;P13;P14;P15;P16;P17;P18;P19;P20;P21;P2;P1;');
        Observer.Expect('close', 'P2;');
        Walker.Prepare(30, 2, 0);
        Host.OpenEdit();
        Host.Close();
        Walker.Take();
        Host.OpenEdit();
        Observer.Observe('open', Host.Lines."Day No.".Value() + '/' + Host.Lines.Shown.Value() + '|' + Walker.Take());
        Host.Close();
        Observer.Observe('close', Walker.Take());
        Walker.Clean();
        Observer.Finish();
    end;

    // A Worksheet host that asks nothing; the part fills days 1 to 3 and gets day 2.
    [Test]
    procedure OpenEdit_Worksheet_NoAsk_Rows3GetDay2()
    var
        Walker: Codeunit "NB534L Walker";
        Host: TestPage "NB534L Sheet Host";
    begin
        Observer.Start();
        Observer.Expect('open', '2|O2;P2;P3;P2;P1;');
        Observer.Expect('close', 'P2;');
        Walker.Prepare(3, 2, 0);
        Host.OpenEdit();
        Host.Close();
        Walker.Take();
        Host.OpenEdit();
        Observer.Observe('open', Host.Lines."Day No.".Value() + '|' + Walker.Take());
        Host.Close();
        Observer.Observe('close', Walker.Take());
        Walker.Clean();
        Observer.Finish();
    end;

    // A Worksheet host that asks Update(false).
    [Test]
    procedure OpenEdit_Worksheet_UpdateFalse_GetDay2()
    var
        Walker: Codeunit "NB534L Walker";
        Host: TestPage "NB534L Sheet Ask Host";
    begin
        Observer.Start();
        Observer.Expect('open', '2|O2;U(G);P2;P3;P4;P5;P6;P7;P8;P9;P10;P11;P12;P13;P14;P15;P16;P17;P18;P19;P20;P21;P2;P1;P2;P2;P3;P4;P5;P6;P7;P8;P9;P10;P11;P12;P13;P14;P15;P16;P17;P18;P19;P20;P21;P2;P1;');
        Observer.Expect('close', 'P2;');
        Walker.Prepare(30, 2, 1);
        Host.OpenEdit();
        Host.Close();
        Walker.Take();
        Host.OpenEdit();
        Observer.Observe('open', Host.Lines."Day No.".Value() + '|' + Walker.Take());
        Host.Close();
        Observer.Observe('close', Walker.Take());
        Walker.Clean();
        Observer.Finish();
    end;

    // The part's First, then Close; nothing asks.
    [Test]
    procedure OpenEdit_ListPlus_NoAsk_PartFirst_ThenClose()
    var
        Walker: Codeunit "NB534L Walker";
        Host: TestPage "NB534L Count Host";
        Result: Text;
    begin
        Observer.Start();
        Observer.Expect('open', '2|O2;P2;P3;P4;P5;P6;P7;P8;P9;P10;P11;P12;P13;P14;P15;P16;P17;P18;P19;P20;P21;P2;P1;');
        Observer.Expect('first', 'Yes|1|');
        Observer.Expect('close', '');
        Walker.Prepare(30, 2, 0);
        Host.OpenEdit();
        Host.Close();
        Walker.Take();
        Host.OpenEdit();
        Observer.Observe('open', Host.Lines."Day No.".Value() + '|' + Walker.Take());
        if TryFirstCountHost(Host, Result) then
            Observer.Observe('first', Result + '|' + Walker.Take())
        else begin
            Observer.ObserveError('first error');
            Observer.Observe('first', Walker.Take());
        end;
        Host.Close();
        Observer.Observe('close', Walker.Take());
        Walker.Clean();
        Observer.Finish();
    end;

    // The part's Next, then Close; nothing asks.
    [Test]
    procedure OpenEdit_ListPlus_NoAsk_PartNext_ThenClose()
    var
        Walker: Codeunit "NB534L Walker";
        Host: TestPage "NB534L Count Host";
        Result: Text;
    begin
        Observer.Start();
        Observer.Expect('open', '2|O2;P2;P3;P4;P5;P6;P7;P8;P9;P10;P11;P12;P13;P14;P15;P16;P17;P18;P19;P20;P21;P2;P1;');
        Observer.Expect('next', 'Yes|3|');
        Observer.Expect('close', 'P3;');
        Walker.Prepare(30, 2, 0);
        Host.OpenEdit();
        Host.Close();
        Walker.Take();
        Host.OpenEdit();
        Observer.Observe('open', Host.Lines."Day No.".Value() + '|' + Walker.Take());
        if TryNextCountHost(Host, Result) then
            Observer.Observe('next', Result + '|' + Walker.Take())
        else begin
            Observer.ObserveError('next error');
            Observer.Observe('next', Walker.Take());
        end;
        Host.Close();
        Observer.Observe('close', Walker.Take());
        Walker.Clean();
        Observer.Finish();
    end;

    // The host's Next on its only row (No), then Close; nothing asks.
    [Test]
    procedure OpenEdit_ListPlus_NoAsk_HostNextNo_ThenClose()
    var
        Walker: Codeunit "NB534L Walker";
        Host: TestPage "NB534L Count Host";
        Result: Text;
    begin
        Observer.Start();
        Observer.Expect('open', '2|O2;P2;P3;P4;P5;P6;P7;P8;P9;P10;P11;P12;P13;P14;P15;P16;P17;P18;P19;P20;P21;P2;P1;');
        Observer.Expect('hostnext', 'No|2|');
        Observer.Expect('close', 'P2;');
        Walker.Prepare(30, 2, 0);
        Host.OpenEdit();
        Host.Close();
        Walker.Take();
        Host.OpenEdit();
        Observer.Observe('open', Host.Lines."Day No.".Value() + '|' + Walker.Take());
        if TryHostnextCountHost(Host, Result) then
            Observer.Observe('hostnext', Result + '|' + Walker.Take())
        else begin
            Observer.ObserveError('hostnext error');
            Observer.Observe('hostnext', Walker.Take());
        end;
        Host.Close();
        Observer.Observe('close', Walker.Take());
        Walker.Clean();
        Observer.Finish();
    end;

    // The part's Next, then Close; the host asks Update(false).
    [Test]
    procedure OpenEdit_ListPlus_UpdateFalse_PartNext_ThenClose()
    var
        Walker: Codeunit "NB534L Walker";
        Host: TestPage "NB534L Count Ask Host";
        Result: Text;
    begin
        Observer.Start();
        Observer.Expect('open', '2|O2;U(G);P2;P3;P4;P5;P6;P7;P8;P9;P10;P11;P12;P13;P14;P15;P16;P17;P18;P19;P20;P21;P2;P1;P2;P2;P3;P4;P5;P6;P7;P8;P9;P10;P11;P12;P13;P14;P15;P16;P17;P18;P19;P20;P21;P2;P1;');
        Observer.Expect('next', 'Yes|3|');
        Observer.Expect('close', 'P3;');
        Walker.Prepare(30, 2, 1);
        Host.OpenEdit();
        Host.Close();
        Walker.Take();
        Host.OpenEdit();
        Observer.Observe('open', Host.Lines."Day No.".Value() + '|' + Walker.Take());
        if TryNextCountAskHost(Host, Result) then
            Observer.Observe('next', Result + '|' + Walker.Take())
        else begin
            Observer.ObserveError('next error');
            Observer.Observe('next', Walker.Take());
        end;
        Host.Close();
        Observer.Observe('close', Walker.Take());
        Walker.Clean();
        Observer.Finish();
    end;

    // The host's Next on its only row (No), then Close; the host asks Update(false).
    [Test]
    procedure OpenEdit_ListPlus_UpdateFalse_HostNextNo_ThenClose()
    var
        Walker: Codeunit "NB534L Walker";
        Host: TestPage "NB534L Count Ask Host";
        Result: Text;
    begin
        Observer.Start();
        Observer.Expect('open', '2|O2;U(G);P2;P3;P4;P5;P6;P7;P8;P9;P10;P11;P12;P13;P14;P15;P16;P17;P18;P19;P20;P21;P2;P1;P2;P2;P3;P4;P5;P6;P7;P8;P9;P10;P11;P12;P13;P14;P15;P16;P17;P18;P19;P20;P21;P2;P1;');
        Observer.Expect('hostnext', 'No|2|');
        Observer.Expect('close', 'P2;');
        Walker.Prepare(30, 2, 1);
        Host.OpenEdit();
        Host.Close();
        Walker.Take();
        Host.OpenEdit();
        Observer.Observe('open', Host.Lines."Day No.".Value() + '|' + Walker.Take());
        if TryHostnextCountAskHost(Host, Result) then
            Observer.Observe('hostnext', Result + '|' + Walker.Take())
        else begin
            Observer.ObserveError('hostnext error');
            Observer.Observe('hostnext', Walker.Take());
        end;
        Host.Close();
        Observer.Observe('close', Walker.Take());
        Walker.Clean();
        Observer.Finish();
    end;

    // The part's First, then Close; a Card host by OpenView, the part logs OnAfterGetCurrRecord.
    [Test]
    procedure OpenView_Card_CurrRecord_PartFirst_ThenClose()
    var
        Walker: Codeunit "NB534L Walker";
        Host: TestPage "NB534L Current Card Host";
        Result: Text;
    begin
        Observer.Start();
        Observer.Expect('open', '2|O2;P2;P1;P2;P2;C2;');
        Observer.Expect('first', 'Yes|1|P1;P1;C1;');
        Observer.Expect('close', '');
        Walker.Prepare(30, 2, 0);
        Host.OpenView();
        Host.Close();
        Walker.Take();
        Host.OpenView();
        Observer.Observe('open', Host.Lines."Day No.".Value() + '|' + Walker.Take());
        if TryFirstCurrentCardHost(Host, Result) then
            Observer.Observe('first', Result + '|' + Walker.Take())
        else begin
            Observer.ObserveError('first error');
            Observer.Observe('first', Walker.Take());
        end;
        Host.Close();
        Observer.Observe('close', Walker.Take());
        Walker.Clean();
        Observer.Finish();
    end;

    // The host's Next on its only row (No), then Close; the same Card host.
    [Test]
    procedure OpenView_Card_CurrRecord_HostNextNo_ThenClose()
    var
        Walker: Codeunit "NB534L Walker";
        Host: TestPage "NB534L Current Card Host";
        Result: Text;
    begin
        Observer.Start();
        Observer.Expect('open', '2|O2;P2;P1;P2;P2;C2;');
        Observer.Expect('hostnext', 'No|2|');
        Observer.Expect('close', '');
        Walker.Prepare(30, 2, 0);
        Host.OpenView();
        Host.Close();
        Walker.Take();
        Host.OpenView();
        Observer.Observe('open', Host.Lines."Day No.".Value() + '|' + Walker.Take());
        if TryHostnextCurrentCardHost(Host, Result) then
            Observer.Observe('hostnext', Result + '|' + Walker.Take())
        else begin
            Observer.ObserveError('hostnext error');
            Observer.Observe('hostnext', Walker.Take());
        end;
        Host.Close();
        Observer.Observe('close', Walker.Take());
        Walker.Clean();
        Observer.Finish();
    end;

    // A call after the open; false when it raises (the test records the error and goes on).
    [TryFunction]
    local procedure TryFirstCountHost(var Host: TestPage "NB534L Count Host"; var Result: Text)
    begin
        Result := Format(Host.Lines.First()) + '|' + Host.Lines."Day No.".Value();
    end;

    // A call after the open; false when it raises (the test records the error and goes on).
    [TryFunction]
    local procedure TryNextCountHost(var Host: TestPage "NB534L Count Host"; var Result: Text)
    begin
        Result := Format(Host.Lines.Next()) + '|' + Host.Lines."Day No.".Value();
    end;

    // A call after the open; false when it raises (the test records the error and goes on).
    [TryFunction]
    local procedure TryHostnextCountHost(var Host: TestPage "NB534L Count Host"; var Result: Text)
    begin
        Result := Format(Host.Next()) + '|' + Host.Lines."Day No.".Value();
    end;

    // A call after the open; false when it raises (the test records the error and goes on).
    [TryFunction]
    local procedure TryNextCountAskHost(var Host: TestPage "NB534L Count Ask Host"; var Result: Text)
    begin
        Result := Format(Host.Lines.Next()) + '|' + Host.Lines."Day No.".Value();
    end;

    // A call after the open; false when it raises (the test records the error and goes on).
    [TryFunction]
    local procedure TryHostnextCountAskHost(var Host: TestPage "NB534L Count Ask Host"; var Result: Text)
    begin
        Result := Format(Host.Next()) + '|' + Host.Lines."Day No.".Value();
    end;

    // A call after the open; false when it raises (the test records the error and goes on).
    [TryFunction]
    local procedure TryFirstCurrentCardHost(var Host: TestPage "NB534L Current Card Host"; var Result: Text)
    begin
        Result := Format(Host.Lines.First()) + '|' + Host.Lines."Day No.".Value();
    end;

    // A call after the open; false when it raises (the test records the error and goes on).
    [TryFunction]
    local procedure TryHostnextCurrentCardHost(var Host: TestPage "NB534L Current Card Host"; var Result: Text)
    begin
        Result := Format(Host.Next()) + '|' + Host.Lines."Day No.".Value();
    end;

    // HIGH 4: the asked procedure replaces day 30 by day 31 (the same count) before Update(false).
    [Test]
    procedure OpenEdit_ChangeHost_SameCountReplaced()
    begin
        RunChange(1);
    end;

    // HIGH 4: the asked procedure changes the values of day 5 only.
    [Test]
    procedure OpenEdit_ChangeHost_PayloadChanged()
    begin
        RunChange(2);
    end;

    // HIGH 4: the asked procedure adds day 31 and filters days 2 to 31: as many rows, day 2 in both views.
    [Test]
    procedure OpenEdit_ChangeHost_EqualRangeChanged()
    begin
        RunChange(3);
    end;

    // HIGH 4: the asked procedure reads the view descending.
    [Test]
    procedure OpenEdit_ChangeHost_OrderReversed()
    begin
        RunChange(4);
    end;

    // Opens host 70599 once on 30 days, day 2 got, its part asked Update(false) after the change; nothing is asserted.
    local procedure RunChange(Change: Integer)
    var
        Walker: Codeunit "NB534L Walker";
        Host: TestPage "NB534L Change Host";
    begin
        Walker.Prepare(30, 2, 1);
        Walker.SetChange(Change);
        Host.OpenEdit();
        Host.Close();
        Walker.Clean();
    end;
}

// Part 70577 whose asked procedure first changes its rows, their values or its view (the walker's Change).
page 70598 "NB534L Change Part"
{
    PageType = ListPart;
    SourceTable = "NB534 Day Row";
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
                field("Day No."; Rec."Day No.") { ApplicationArea = All; }
            }
        }
    }

    trigger OnOpenPage()
    var
        No: Integer;
    begin
        for No := 1 to Walker.Rows() do begin
            Rec.Init();
            Rec.Day := Walker.DayOf(No);
            Rec."Day No." := No;
            Rec.Insert();
        end;
        Rec.Get(Walker.DayOf(Walker.Target()));
        Walker.Add('O' + Format(Walker.DayNo(Rec.Day)));
    end;

    trigger OnAfterGetRecord()
    begin
        Walker.Add('P' + Format(Walker.DayNo(Rec.Day)));
    end;

    var
        Walker: Codeunit "NB534L Walker";

    procedure Ask(Who: Text)
    var
        Other: Record "NB534 Day Row";
    begin
        Walker.Add('U(' + Who + ')');
        Other.Copy(Rec, true);
        case Walker.Change() of
            1:
                begin
                    Other.Get(Walker.DayOf(30));
                    Other.Delete();
                    AddDay(Other, 31);
                end;
            2:
                begin
                    Other.Get(Walker.DayOf(5));
                    Other."Day No." := 105;
                    Other.Modify();
                end;
            3:
                begin
                    AddDay(Other, 31);
                    Rec.SetRange(Day, Walker.DayOf(2), Walker.DayOf(31));
                end;
            4:
                Rec.Ascending(false);
        end;
        CurrPage.Update(false);
    end;

    local procedure AddDay(var Other: Record "NB534 Day Row"; No: Integer)
    begin
        Other.Init();
        Other.Day := Walker.DayOf(No);
        Other."Day No." := No;
        Other.Insert();
    end;
}

// A ListPlus host whose OnAfterGetRecord calls the procedure of part 70598.
page 70599 "NB534L Change Host"
{
    PageType = ListPlus;
    SourceTable = "NB534 Day Host";
    InsertAllowed = false;
    DeleteAllowed = false;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            field(Code; Rec.Code) { ApplicationArea = All; }
            part(Lines; "NB534L Change Part") { ApplicationArea = All; }
        }
    }

    trigger OnAfterGetRecord()
    begin
        CurrPage.Lines.Page.Ask('G');
    end;
}

// The cells over a key read descending: main's refusal of a temporary list in another key stays on the head. A codeunit of
// their own, run after the others: the tests after a refused one are flagged.
codeunit 70577 "NB534L Desc Tests"
{
    Subtype = Test;

    var
        Observer: Codeunit "NB534L Check";

    // Over Seq descending: 1 rows above row 6, 5 below.
    [Test]
    procedure OpenEdit_ListPlus_Desc_Above1_Below5()
    var
        Walker: Codeunit "NB534L Walker";
        Host: TestPage "NB534L Desc Host";
    begin
        Observer.Start();
        Observer.Expect('open', '6|O6;P6;P6;P5;P4;P3;P2;P1;P6;P7;');
        Observer.Expect('close', 'P6;');
        Walker.Prepare(7, 6, 0);
        Host.OpenEdit();
        Host.Close();
        Walker.Take();
        Host.OpenEdit();
        Observer.Observe('open', Host.Lines."No.".Value() + '|' + Walker.Take());
        Host.Close();
        Observer.Observe('close', Walker.Take());
        Walker.Clean();
        Observer.Finish();
    end;

    // Over Seq descending: 2 rows above row 6, 5 below.
    [Test]
    procedure OpenEdit_ListPlus_Desc_Above2_Below5()
    var
        Walker: Codeunit "NB534L Walker";
        Host: TestPage "NB534L Desc Host";
    begin
        Observer.Start();
        Observer.Expect('open', '6|O6;P6;P6;P5;P4;P3;P2;P1;P6;P7;P8;');
        Observer.Expect('close', 'P6;');
        Walker.Prepare(8, 6, 0);
        Host.OpenEdit();
        Host.Close();
        Walker.Take();
        Host.OpenEdit();
        Observer.Observe('open', Host.Lines."No.".Value() + '|' + Walker.Take());
        Host.Close();
        Observer.Observe('close', Walker.Take());
        Walker.Clean();
        Observer.Finish();
    end;

    // Over Seq descending: 10 rows above row 6, 5 below.
    [Test]
    procedure OpenEdit_ListPlus_Desc_Above10_Below5()
    var
        Walker: Codeunit "NB534L Walker";
        Host: TestPage "NB534L Desc Host";
    begin
        Observer.Start();
        Observer.Expect('open', '6|O6;P6;P6;P5;P4;P3;P2;P1;P6;P7;P8;P9;P10;P11;P12;P13;P14;P15;P16;');
        Observer.Expect('close', 'P6;');
        Walker.Prepare(16, 6, 0);
        Host.OpenEdit();
        Host.Close();
        Walker.Take();
        Host.OpenEdit();
        Observer.Observe('open', Host.Lines."No.".Value() + '|' + Walker.Take());
        Host.Close();
        Observer.Observe('close', Walker.Take());
        Walker.Clean();
        Observer.Finish();
    end;

    // Over Seq descending: 19 rows above row 6, 5 below.
    [Test]
    procedure OpenEdit_ListPlus_Desc_Above19_Below5()
    var
        Walker: Codeunit "NB534L Walker";
        Host: TestPage "NB534L Desc Host";
    begin
        Observer.Start();
        Observer.Expect('open', '6|O6;P6;P6;P5;P4;P3;P2;P1;P6;P7;P8;P9;P10;P11;P12;P13;P14;P15;P16;P17;P18;P19;P20;P21;P22;P23;P24;P25;');
        Observer.Expect('close', 'P6;');
        Walker.Prepare(25, 6, 0);
        Host.OpenEdit();
        Host.Close();
        Walker.Take();
        Host.OpenEdit();
        Observer.Observe('open', Host.Lines."No.".Value() + '|' + Walker.Take());
        Host.Close();
        Observer.Observe('close', Walker.Take());
        Walker.Clean();
        Observer.Finish();
    end;

    // Over Seq descending: 20 rows above row 6, 5 below.
    [Test]
    procedure OpenEdit_ListPlus_Desc_Above20_Below5()
    var
        Walker: Codeunit "NB534L Walker";
        Host: TestPage "NB534L Desc Host";
    begin
        Observer.Start();
        Observer.Expect('open', '6|O6;P6;P6;P5;P4;P3;P2;P1;P6;P7;P8;P9;P10;P11;P12;P13;P14;P15;P16;P17;P18;P19;P20;P21;P22;P23;P24;P25;P26;');
        Observer.Expect('close', 'P6;');
        Walker.Prepare(26, 6, 0);
        Host.OpenEdit();
        Host.Close();
        Walker.Take();
        Host.OpenEdit();
        Observer.Observe('open', Host.Lines."No.".Value() + '|' + Walker.Take());
        Host.Close();
        Observer.Observe('close', Walker.Take());
        Walker.Clean();
        Observer.Finish();
    end;

    // Over Seq descending: 21 rows above row 6, 5 below.
    [Test]
    procedure OpenEdit_ListPlus_Desc_Above21_Below5()
    var
        Walker: Codeunit "NB534L Walker";
        Host: TestPage "NB534L Desc Host";
    begin
        Observer.Start();
        Observer.Expect('open', '6|O6;P6;P6;P5;P4;P3;P2;P1;P6;P7;P8;P9;P10;P11;P12;P13;P14;P15;P16;P17;P18;P19;P20;P21;P22;P23;P24;P25;P26;');
        Observer.Expect('close', 'P6;');
        Walker.Prepare(27, 6, 0);
        Host.OpenEdit();
        Host.Close();
        Walker.Take();
        Host.OpenEdit();
        Observer.Observe('open', Host.Lines."No.".Value() + '|' + Walker.Take());
        Host.Close();
        Observer.Observe('close', Walker.Take());
        Walker.Clean();
        Observer.Finish();
    end;

    // Over Seq descending: 2 rows above row 1, 0 below.
    [Test]
    procedure OpenEdit_ListPlus_Desc_Above2_Below0()
    var
        Walker: Codeunit "NB534L Walker";
        Host: TestPage "NB534L Desc Host";
    begin
        Observer.Start();
        Observer.Expect('open', '1|O1;P1;P1;P2;P3;');
        Observer.Expect('close', 'P1;');
        Walker.Prepare(3, 1, 0);
        Host.OpenEdit();
        Host.Close();
        Walker.Take();
        Host.OpenEdit();
        Observer.Observe('open', Host.Lines."No.".Value() + '|' + Walker.Take());
        Host.Close();
        Observer.Observe('close', Walker.Take());
        Walker.Clean();
        Observer.Finish();
    end;

    // Over Seq descending: 2 rows above row 2, 1 below.
    [Test]
    procedure OpenEdit_ListPlus_Desc_Above2_Below1()
    var
        Walker: Codeunit "NB534L Walker";
        Host: TestPage "NB534L Desc Host";
    begin
        Observer.Start();
        Observer.Expect('open', '2|O2;P2;P2;P1;P2;P3;P4;');
        Observer.Expect('close', 'P2;');
        Walker.Prepare(4, 2, 0);
        Host.OpenEdit();
        Host.Close();
        Walker.Take();
        Host.OpenEdit();
        Observer.Observe('open', Host.Lines."No.".Value() + '|' + Walker.Take());
        Host.Close();
        Observer.Observe('close', Walker.Take());
        Walker.Clean();
        Observer.Finish();
    end;

    // Over Seq descending: 2 rows above row 3, 2 below.
    [Test]
    procedure OpenEdit_ListPlus_Desc_Above2_Below2()
    var
        Walker: Codeunit "NB534L Walker";
        Host: TestPage "NB534L Desc Host";
    begin
        Observer.Start();
        Observer.Expect('open', '3|O3;P3;P3;P2;P1;P3;P4;P5;');
        Observer.Expect('close', 'P3;');
        Walker.Prepare(5, 3, 0);
        Host.OpenEdit();
        Host.Close();
        Walker.Take();
        Host.OpenEdit();
        Observer.Observe('open', Host.Lines."No.".Value() + '|' + Walker.Take());
        Host.Close();
        Observer.Observe('close', Walker.Take());
        Walker.Clean();
        Observer.Finish();
    end;

    // Over Seq descending: 2 rows above row 11, 10 below.
    [Test]
    procedure OpenEdit_ListPlus_Desc_Above2_Below10()
    var
        Walker: Codeunit "NB534L Walker";
        Host: TestPage "NB534L Desc Host";
    begin
        Observer.Start();
        Observer.Expect('open', '11|O11;P11;P11;P10;P9;P8;P7;P6;P5;P4;P3;P2;P1;P11;P12;P13;');
        Observer.Expect('close', 'P11;');
        Walker.Prepare(13, 11, 0);
        Host.OpenEdit();
        Host.Close();
        Walker.Take();
        Host.OpenEdit();
        Observer.Observe('open', Host.Lines."No.".Value() + '|' + Walker.Take());
        Host.Close();
        Observer.Observe('close', Walker.Take());
        Walker.Clean();
        Observer.Finish();
    end;

    // Over Seq descending: 2 rows above row 20, 19 below.
    [Test]
    procedure OpenEdit_ListPlus_Desc_Above2_Below19()
    var
        Walker: Codeunit "NB534L Walker";
        Host: TestPage "NB534L Desc Host";
    begin
        Observer.Start();
        Observer.Expect('open', '20|O20;P20;P20;P19;P18;P17;P16;P15;P14;P13;P12;P11;P10;P9;P8;P7;P6;P5;P4;P3;P2;P1;P20;P21;P22;');
        Observer.Expect('close', 'P20;');
        Walker.Prepare(22, 20, 0);
        Host.OpenEdit();
        Host.Close();
        Walker.Take();
        Host.OpenEdit();
        Observer.Observe('open', Host.Lines."No.".Value() + '|' + Walker.Take());
        Host.Close();
        Observer.Observe('close', Walker.Take());
        Walker.Clean();
        Observer.Finish();
    end;

    // Over Seq descending: 2 rows above row 21, 20 below.
    [Test]
    procedure OpenEdit_ListPlus_Desc_Above2_Below20()
    var
        Walker: Codeunit "NB534L Walker";
        Host: TestPage "NB534L Desc Host";
    begin
        Observer.Start();
        Observer.Expect('open', '21|O21;P21;P21;P20;P19;P18;P17;P16;P15;P14;P13;P12;P11;P10;P9;P8;P7;P6;P5;P4;P3;P2;P21;P22;P23;');
        Observer.Expect('close', 'P21;');
        Walker.Prepare(23, 21, 0);
        Host.OpenEdit();
        Host.Close();
        Walker.Take();
        Host.OpenEdit();
        Observer.Observe('open', Host.Lines."No.".Value() + '|' + Walker.Take());
        Host.Close();
        Observer.Observe('close', Walker.Take());
        Walker.Clean();
        Observer.Finish();
    end;

    // Over Seq descending: 2 rows above row 22, 21 below.
    [Test]
    procedure OpenEdit_ListPlus_Desc_Above2_Below21()
    var
        Walker: Codeunit "NB534L Walker";
        Host: TestPage "NB534L Desc Host";
    begin
        Observer.Start();
        Observer.Expect('open', '22|O22;P22;P22;P21;P20;P19;P18;P17;P16;P15;P14;P13;P12;P11;P10;P9;P8;P7;P6;P5;P4;P3;P22;P23;P24;');
        Observer.Expect('close', 'P22;');
        Walker.Prepare(24, 22, 0);
        Host.OpenEdit();
        Host.Close();
        Walker.Take();
        Host.OpenEdit();
        Observer.Observe('open', Host.Lines."No.".Value() + '|' + Walker.Take());
        Host.Close();
        Observer.Observe('close', Walker.Take());
        Walker.Clean();
        Observer.Finish();
    end;
}
