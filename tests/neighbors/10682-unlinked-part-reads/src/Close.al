// The objects of corpus PR 2182 tests/al-language/pages/onopenpage-moves-rec/NoRowHostClose.al (84181 - 84184 and 84188 as
// 80623 - 80627, over the table 80600), and the host's Close, OK and the end of the test after a served open and the part's
// calls (al-runner issue 10682).
codeunit 80623 "NB NCL Log"
{
    SingleInstance = true;

    var
        Entries: Text;

    procedure Clear()
    begin
        Entries := '';
    end;

    procedure Add(Entry: Text)
    begin
        Entries += Entry + ';';
    end;

    procedure Take() Taken: Text
    begin
        Taken := Entries;
        Entries := '';
    end;

    procedure Fill(var Row: Record "NB NRH Row")
    begin
        InsertRows(Row);
        Row.FindFirst();
    end;

    procedure InsertRows(var Row: Record "NB NRH Row")
    begin
        Insert(Row, 'R1', 'alpha');
        Insert(Row, 'R2', 'bravo');
        Insert(Row, 'R3', 'charlie');
    end;

    local procedure Insert(var Row: Record "NB NRH Row"; No: Code[10]; RowName: Text[30])
    begin
        Row.Init();
        Row."No." := No;
        Row.Name := RowName;
        Row.Insert();
    end;

    procedure Find(var Row: Record "NB NRH Row"; Which: Text) Found: Boolean
    begin
        Found := Row.Find(Which);
        Add('F:' + Which + '=' + Format(Found));
    end;

    procedure Next(var Row: Record "NB NRH Row"; Steps: Integer) Moved: Integer
    begin
        Moved := Row.Next(Steps);
        Add('N:' + Format(Steps) + '=' + Format(Moved));
    end;
}

page 80624 "NB NCL Part"
{
    PageType = ListPart;
    SourceTable = "NB NRH Row";
    SourceTableTemporary = true;
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(NoCtl; Rec."No.") { ApplicationArea = All; }
                field(NameCtl; Rec.Name) { ApplicationArea = All; }
            }
        }
    }

    trigger OnOpenPage()
    var
        Log: Codeunit "NB NCL Log";
    begin
        Log.Fill(Rec);
    end;

    trigger OnFindRecord(Which: Text): Boolean
    var
        Log: Codeunit "NB NCL Log";
    begin
        exit(Log.Find(Rec, Which));
    end;

    trigger OnNextRecord(Steps: Integer): Integer
    var
        Log: Codeunit "NB NCL Log";
    begin
        exit(Log.Next(Rec, Steps));
    end;

    trigger OnAfterGetRecord()
    var
        Log: Codeunit "NB NCL Log";
    begin
        Log.Add('R:' + Rec."No.");
    end;
}

page 80625 "NB NCL Card No Row"
{
    PageType = Card;
    SourceTable = "NB NRH Row";
    SourceTableTemporary = true;
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            field(HostNo; Rec."No.") { ApplicationArea = All; }
            part(Lines; "NB NCL Part") { ApplicationArea = All; }
        }
    }
}

page 80626 "NB NCL Stored Part"
{
    PageType = ListPart;
    SourceTable = "NB NRH Row";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(NoCtl; Rec."No.") { ApplicationArea = All; }
                field(NameCtl; Rec.Name) { ApplicationArea = All; }
            }
        }
    }

    trigger OnFindRecord(Which: Text): Boolean
    var
        Log: Codeunit "NB NCL Log";
    begin
        exit(Log.Find(Rec, Which));
    end;

    trigger OnNextRecord(Steps: Integer): Integer
    var
        Log: Codeunit "NB NCL Log";
    begin
        exit(Log.Next(Rec, Steps));
    end;

    trigger OnAfterGetRecord()
    var
        Log: Codeunit "NB NCL Log";
    begin
        Log.Add('R:' + Rec."No.");
    end;

    trigger OnNewRecord(BelowxRec: Boolean)
    var
        Log: Codeunit "NB NCL Log";
    begin
        Log.Add('W');
    end;
}

page 80627 "NB NCL Card Stored"
{
    PageType = Card;
    SourceTable = "NB NRH Row";
    SourceTableTemporary = true;
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            field(HostNo; Rec."No.") { ApplicationArea = All; }
            part(Lines; "NB NCL Stored Part") { ApplicationArea = All; }
        }
    }
}

// The host's Close and OK after the part's calls, and Previous right after the open. Served.
codeunit 80628 "NB NCL Tests"
{
    Subtype = Test;
    TestIsolation = Codeunit;

    var
        Log: Codeunit "NB NCL Log";

    local procedure Initialize(Stored: Boolean)
    var
        Row: Record "NB NRH Row";
    begin
        Row.DeleteAll();
        if Stored then
            Log.InsertRows(Row);
        Log.Clear();
    end;

    local procedure Check(Got: Text; Want: Text)
    begin
        if Got <> Want then
            Error('got %1; want %2', Got, Want);
    end;

    // Next, then Close: OnAfterGetRecord ran for R1 last, the part stands on R2 (:2489 `R:R2;`).
    [Test]
    procedure Card_NoRow_ThenNextThenClose_Reads()
    var
        H: TestPage "NB NCL Card No Row";
        Got: Text;
    begin
        Initialize(false);
        H.OpenView();
        H.Close();
        Log.Clear();
        H.OpenView();
        // The first Which, unmasked (corpus PR 2182's parts).
        Got := Log.Take();
        if not Got.StartsWith('F:=>=') then
            Error('open %1', Got);
        Got := Format(H.Lines.Next()) + '|' + Log.Take() + '|';
        H.Close();
        Check(Got + Log.Take(), 'Yes||R:R2;');
    end;

    // The part's filter, a second one that clears it, First, then the OK action (:1783 with OK, :2705: `R:R1;`).
    [Test]
    procedure Card_NoRow_ThenFilterClearedFirstThenOK_Reads()
    var
        H: TestPage "NB NCL Card No Row";
        Got: Text;
    begin
        Initialize(false);
        H.OpenView();
        H.Close();
        H.OpenView();
        H.Lines.Filter.SetFilter("No.", 'R2..R3');
        H.Lines.Filter.SetFilter("No.", '');
        Log.Clear();
        Got := Format(H.Lines.First()) + '|' + H.Lines.NoCtl.Value() + '|';
        H.OK().Invoke();
        Check(Got + Log.Take(), 'Yes|R1|R:R1;');
    end;

    // The part's filter, then Last: the part stands on the row it read last (:4129 `''`).
    [Test]
    procedure Card_NoRow_ThenFilterLastThenClose_ReadsNothing()
    var
        H: TestPage "NB NCL Card No Row";
        Got: Text;
    begin
        Initialize(false);
        H.OpenView();
        H.Close();
        H.OpenView();
        H.Lines.Filter.SetFilter("No.", 'R2..R3');
        Log.Clear();
        Got := Format(H.Lines.Last()) + '|' + H.Lines.NoCtl.Value() + '|';
        H.Close();
        Check(Got + Log.Take(), 'Yes|R3|');
    end;

    // Previous right after the open, on the first row: No, and it reads nothing; Close reads nothing (:1899).
    [Test]
    procedure Card_NoRow_PreviousAtOpen_ReadsNothing()
    var
        H: TestPage "NB NCL Card No Row";
        Got: Text;
    begin
        Initialize(false);
        H.OpenView();
        H.Close();
        H.OpenView();
        Log.Clear();
        Got := Format(H.Lines.Previous()) + '|' + Log.Take() + '|' + H.Lines.NoCtl.Value() + '|';
        H.Close();
        Check(Got + Log.Take(), 'No||R1|');
    end;

    // The part 80602 (the kind of corpus PR 2107, its Close not measured): Previous right after the open, on the first row,
    // answers No and reads nothing as well (corpus PR 2179 NoRowHostCalls.al:2921). The test ends with the host open.
    [Test]
    procedure Nrh_Card_NoRow_PreviousAtOpen_ReadsNothing()
    var
        H: TestPage "NB NRH Card Host No Row";
        NrhLog: Codeunit "NB NRH Log";
    begin
        Initialize(false);
        H.OpenView();
        H.Close();
        H.OpenView();
        NrhLog.Clear();
        Check(Format(H.Lines.Previous()) + '|' + NrhLog.Take() + '|' + H.Lines.NoCtl.Value(), 'No||R1');
    end;

    // The stored part over R1, R2, R3: Last, then Close (:3850 `R:R3;`).
    [Test]
    procedure Stored_NoRow_ThenLastThenClose_Reads()
    var
        H: TestPage "NB NCL Card Stored";
        Got: Text;
    begin
        Initialize(true);
        H.OpenView();
        H.Close();
        H.OpenView();
        Log.Clear();
        Got := Format(H.Lines.Last()) + '|' + Log.Take() + '|';
        H.Close();
        Check(Got + Log.Take(), 'Yes||R:R3;');
    end;
}

// The end of the test that leaves the host open after the part's filter (:4208 A1, read by :4224 B1, which carries no
// assumption id of its own and so no entry here) and after no call, read by the next test (:4247 B2).
codeunit 80629 "NB NCL Scope Tests"
{
    Subtype = Test;

    var
        Log: Codeunit "NB NCL Log";

    [Test]
    procedure A1_ServedOpen_PartFilter_LeftOpen()
    var
        H: TestPage "NB NCL Card No Row";
    begin
        Log.Clear();
        H.OpenView();
        H.Close();
        H.OpenView();
        H.Lines.Filter.SetFilter("No.", 'R2..R3');
        Log.Clear();
        Log.Add('A1:end');
    end;

    [Test]
    procedure A2_ServedOpen_LeftOpen()
    var
        H: TestPage "NB NCL Card No Row";
    begin
        Log.Clear();
        H.OpenView();
        H.Close();
        H.OpenView();
        Log.Clear();
        Log.Add('A2:end');
    end;

    [Test]
    procedure B2_LogAfterA2()
    var
        Got: Text;
    begin
        Got := Log.Take();
        if Got <> 'A2:end;' then
            Error('got %1; want A2:end;', Got);
    end;
}
