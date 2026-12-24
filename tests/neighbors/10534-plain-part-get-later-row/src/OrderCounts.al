// Probe PR 2173 (corpus pages/parts/PartOpenOnMovedRecCounts.al, codeunit "LT OPN Count Tests"), copied with names and ids of
// its own: a part opened on the row its OnOpenPage left Rec on, in the second key ascending, the primary key descending and
// MarkedOnly, with 0 to 21 rows before that row and after it (review of runner PR 10543, round 5, HIGH 8). Each test expects
// BC's values, the same on each supported major (run 48854318583); the checker 70576 stands in for the corpus Probe Observer
// and takes the expected values before the test's calls. Main reads each part from its first row; the head opens it on
// the row its OnOpenPage left Rec on, but for the shapes differences.tsv names.

// Rows numbered by No. with a second key on Seq (Seq = No.).
table 70681 "NB534N Seq Row"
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
table 70682 "NB534N Host Row"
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

// The log (Add, Take) and the setup a test sets for its part: Rows (N), Target (K) and Order (1 Seq ascending, 3 MarkedOnly on
// every row, 4 the primary key descending).
codeunit 70681 "NB534N Walker"
{
    SingleInstance = true;

    var
        Entries: Text;
        RowCount: Integer;
        TargetNo: Integer;
        OrderKind: Integer;

    procedure Add(Entry: Text)
    begin
        Entries += Entry + ';';
    end;

    procedure Take() Result: Text
    begin
        Result := Entries;
        Entries := '';
    end;

    procedure Setup(NewRows: Integer; NewTarget: Integer; NewOrder: Integer)
    begin
        RowCount := NewRows;
        TargetNo := NewTarget;
        OrderKind := NewOrder;
    end;

    // Sets the order on Rec, fills rows 1 to Rows, marks them for MarkedOnly, and gets row Target.
    procedure Fill(var Row: Record "NB534N Seq Row")
    var
        No: Integer;
    begin
        case OrderKind of
            1:
                Row.SetCurrentKey(Seq);
            4:
                Row.Ascending(false);
        end;
        for No := 1 to RowCount do begin
            Row.Init();
            Row."No." := No;
            Row.Seq := No;
            Row.Insert();
            if OrderKind = 3 then
                Row.Mark(true);
        end;
        if OrderKind = 3 then
            Row.MarkedOnly(true);
        Row.Get(TargetNo);
        Add('O' + Format(Row."No."));
    end;
}

// A ListPart whose OnOpenPage sets the walker's order, fills rows 1 to Rows and gets row Target.
page 70681 "NB534N List Part"
{
    PageType = ListPart;
    SourceTable = "NB534N Seq Row";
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
    begin
        Walker.Fill(Rec);
    end;

    trigger OnAfterGetRecord()
    begin
        Walker.Add('P' + Format(Rec."No."));
    end;

    var
        Walker: Codeunit "NB534N Walker";
}

// Part 70681 as a CardPart.
page 70682 "NB534N Card Part"
{
    PageType = CardPart;
    SourceTable = "NB534N Seq Row";
    SourceTableTemporary = true;
    Editable = false;
    InsertAllowed = false;
    DeleteAllowed = false;

    layout
    {
        area(Content)
        {
            field("No."; Rec."No.") { ApplicationArea = All; }
        }
    }

    trigger OnOpenPage()
    begin
        Walker.Fill(Rec);
    end;

    trigger OnAfterGetRecord()
    begin
        Walker.Add('P' + Format(Rec."No."));
    end;

    var
        Walker: Codeunit "NB534N Walker";
}

// A ListPlus host of part 70681 that asks nothing.
page 70683 "NB534N List Host"
{
    PageType = ListPlus;
    SourceTable = "NB534N Host Row";
    InsertAllowed = false;
    DeleteAllowed = false;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            field(Code; Rec.Code) { ApplicationArea = All; }
            part(Lines; "NB534N List Part") { ApplicationArea = All; }
        }
    }
}

// A ListPlus host of part 70682 that asks nothing.
page 70684 "NB534N Card Host"
{
    PageType = ListPlus;
    SourceTable = "NB534N Host Row";
    InsertAllowed = false;
    DeleteAllowed = false;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            field(Code; Rec.Code) { ApplicationArea = All; }
            part(Lines; "NB534N Card Part") { ApplicationArea = All; }
        }
    }
}

codeunit 70682 "NB534N Count Tests"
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

    // Host row A; the part's setup; an empty log.
    local procedure Initialize(Rows: Integer; Target: Integer; OrderKind: Integer)
    var
        HostRow: Record "NB534N Host Row";
        Walker: Codeunit "NB534N Walker";
    begin
        HostRow.DeleteAll();
        HostRow.Code := 'A';
        HostRow.Insert();
        Walker.Setup(Rows, Target, OrderKind);
        Walker.Take();
    end;

    // No host row stays for other files.
    local procedure Cleanup()
    var
        HostRow: Record "NB534N Host Row";
    begin
        HostRow.DeleteAll();
    end;

    // The ListPart host, opened warm: the part's row and log at the open, the log of Close.
    local procedure ObserveListPart()
    var
        Walker: Codeunit "NB534N Walker";
        Host: TestPage "NB534N List Host";
    begin
        Host.OpenEdit();
        Host.Close();
        Walker.Take();
        Host.OpenEdit();
        Observer.Observe('open', Host.Lines."No.".Value() + '|' + Walker.Take());
        Host.Close();
        Observer.Observe('close', Walker.Take());
        Cleanup();
    end;

    // The CardPart host, opened warm: the part's row and log at the open, the log of Close.
    local procedure ObserveCardPart()
    var
        Walker: Codeunit "NB534N Walker";
        Host: TestPage "NB534N Card Host";
    begin
        Host.OpenEdit();
        Host.Close();
        Walker.Take();
        Host.OpenEdit();
        Observer.Observe('open', Host.Lines."No.".Value() + '|' + Walker.Take());
        Host.Close();
        Observer.Observe('close', Walker.Take());
        Cleanup();
    end;

    // A ListPart over Seq ascending: 0 rows before the row its OnOpenPage gets and 5 after it (rows 1 to 6, row 1).
    [Test]
    procedure OpenEdit_ListPart_SecondKeyAsc_Above0_Below5()
    begin
        Observer.Start();
        Observer.Expect('open', '1|O1;P1;' + Reads('P', 1, 6) + 'P1;');
        Observer.Expect('close', '');
        Initialize(6, 1, 1);
        ObserveListPart();
        Observer.Finish();
    end;

    // A ListPart over Seq ascending: 1 rows before the row its OnOpenPage gets and 5 after it (rows 1 to 7, row 2).
    [Test]
    procedure OpenEdit_ListPart_SecondKeyAsc_Above1_Below5()
    begin
        Observer.Start();
        Observer.Expect('open', '2|O2;P2;' + Reads('P', 2, 7) + 'P2;P1;');
        Observer.Expect('close', 'P2;');
        Initialize(7, 2, 1);
        ObserveListPart();
        Observer.Finish();
    end;

    // A ListPart over Seq ascending: 19 rows before the row its OnOpenPage gets and 5 after it (rows 1 to 25, row 20).
    [Test]
    procedure OpenEdit_ListPart_SecondKeyAsc_Above19_Below5()
    begin
        Observer.Start();
        Observer.Expect('open', '20|O20;P20;' + Reads('P', 20, 25) + Reads('P', 20, 1));
        Observer.Expect('close', 'P20;');
        Initialize(25, 20, 1);
        ObserveListPart();
        Observer.Finish();
    end;

    // A ListPart over Seq ascending: 20 rows before the row its OnOpenPage gets and 5 after it (rows 1 to 26, row 21).
    [Test]
    procedure OpenEdit_ListPart_SecondKeyAsc_Above20_Below5()
    begin
        Observer.Start();
        Observer.Expect('open', '21|O21;P21;' + Reads('P', 21, 26) + Reads('P', 21, 1));
        Observer.Expect('close', 'P21;');
        Initialize(26, 21, 1);
        ObserveListPart();
        Observer.Finish();
    end;

    // A ListPart over Seq ascending: 21 rows before the row its OnOpenPage gets and 5 after it (rows 1 to 27, row 22).
    [Test]
    procedure OpenEdit_ListPart_SecondKeyAsc_Above21_Below5()
    begin
        Observer.Start();
        Observer.Expect('open', '22|O22;P22;' + Reads('P', 22, 27) + Reads('P', 22, 2));
        Observer.Expect('close', 'P22;');
        Initialize(27, 22, 1);
        ObserveListPart();
        Observer.Finish();
    end;

    // A ListPart over Seq ascending: 2 rows before the row its OnOpenPage gets and 0 after it (rows 1 to 3, row 3).
    [Test]
    procedure OpenEdit_ListPart_SecondKeyAsc_Above2_Below0()
    begin
        Observer.Start();
        Observer.Expect('open', '3|O3;P3;P3;P2;P1;');
        Observer.Expect('close', 'P3;');
        Initialize(3, 3, 1);
        ObserveListPart();
        Observer.Finish();
    end;

    // A ListPart over Seq ascending: 2 rows before the row its OnOpenPage gets and 1 after it (rows 1 to 4, row 3).
    [Test]
    procedure OpenEdit_ListPart_SecondKeyAsc_Above2_Below1()
    begin
        Observer.Start();
        Observer.Expect('open', '3|O3;P3;P3;' + Reads('P', 4, 1));
        Observer.Expect('close', 'P3;');
        Initialize(4, 3, 1);
        ObserveListPart();
        Observer.Finish();
    end;

    // A ListPart over Seq ascending: 2 rows before the row its OnOpenPage gets and 19 after it (rows 1 to 22, row 3).
    [Test]
    procedure OpenEdit_ListPart_SecondKeyAsc_Above2_Below19()
    begin
        Observer.Start();
        Observer.Expect('open', '3|O3;P3;' + Reads('P', 3, 22) + 'P3;P2;P1;');
        Observer.Expect('close', 'P3;');
        Initialize(22, 3, 1);
        ObserveListPart();
        Observer.Finish();
    end;

    // A ListPart over Seq ascending: 2 rows before the row its OnOpenPage gets and 20 after it (rows 1 to 23, row 3).
    [Test]
    procedure OpenEdit_ListPart_SecondKeyAsc_Above2_Below20()
    begin
        Observer.Start();
        Observer.Expect('open', '3|O3;P3;' + Reads('P', 3, 22) + 'P3;P2;P1;');
        Observer.Expect('close', 'P3;');
        Initialize(23, 3, 1);
        ObserveListPart();
        Observer.Finish();
    end;

    // A ListPart over Seq ascending: 2 rows before the row its OnOpenPage gets and 21 after it (rows 1 to 24, row 3).
    [Test]
    procedure OpenEdit_ListPart_SecondKeyAsc_Above2_Below21()
    begin
        Observer.Start();
        Observer.Expect('open', '3|O3;P3;' + Reads('P', 3, 22) + 'P3;P2;P1;');
        Observer.Expect('close', 'P3;');
        Initialize(24, 3, 1);
        ObserveListPart();
        Observer.Finish();
    end;

    // A CardPart over Seq ascending: 1 rows before the row its OnOpenPage gets and 0 after it (rows 1 to 2, row 2).
    [Test]
    procedure OpenEdit_CardPart_SecondKeyAsc_Above1_Below0()
    begin
        Observer.Start();
        Observer.Expect('open', '2|O2;P2;P2;');
        Observer.Expect('close', '');
        Initialize(2, 2, 1);
        ObserveCardPart();
        Observer.Finish();
    end;

    // A CardPart over Seq ascending: 21 rows before the row its OnOpenPage gets and 21 after it (rows 1 to 43, row 22).
    [Test]
    procedure OpenEdit_CardPart_SecondKeyAsc_Above21_Below21()
    begin
        Observer.Start();
        Observer.Expect('open', '22|O22;P22;P22;');
        Observer.Expect('close', '');
        Initialize(43, 22, 1);
        ObserveCardPart();
        Observer.Finish();
    end;

    // A ListPart over MarkedOnly on every row: 0 rows before the row its OnOpenPage gets and 5 after it (rows 1 to 6, row 1).
    [Test]
    procedure OpenEdit_ListPart_MarkedOnly_Above0_Below5()
    begin
        Observer.Start();
        Observer.Expect('open', '1|O1;' + Reads('P', 1, 6) + 'P1;');
        Observer.Expect('close', '');
        Initialize(6, 1, 3);
        ObserveListPart();
        Observer.Finish();
    end;

    // A ListPart over MarkedOnly on every row: 1 rows before the row its OnOpenPage gets and 5 after it (rows 1 to 7, row 2).
    [Test]
    procedure OpenEdit_ListPart_MarkedOnly_Above1_Below5()
    begin
        Observer.Start();
        Observer.Expect('open', '2|O2;' + Reads('P', 2, 7) + 'P2;P1;');
        Observer.Expect('close', 'P2;');
        Initialize(7, 2, 3);
        ObserveListPart();
        Observer.Finish();
    end;

    // A ListPart over MarkedOnly on every row: 19 rows before the row its OnOpenPage gets and 5 after it (rows 1 to 25, row 20).
    [Test]
    procedure OpenEdit_ListPart_MarkedOnly_Above19_Below5()
    begin
        Observer.Start();
        Observer.Expect('open', '20|O20;' + Reads('P', 20, 25) + Reads('P', 20, 1));
        Observer.Expect('close', 'P20;');
        Initialize(25, 20, 3);
        ObserveListPart();
        Observer.Finish();
    end;

    // A ListPart over MarkedOnly on every row: 20 rows before the row its OnOpenPage gets and 5 after it (rows 1 to 26, row 21).
    [Test]
    procedure OpenEdit_ListPart_MarkedOnly_Above20_Below5()
    begin
        Observer.Start();
        Observer.Expect('open', '21|O21;' + Reads('P', 21, 26) + Reads('P', 21, 1));
        Observer.Expect('close', 'P21;');
        Initialize(26, 21, 3);
        ObserveListPart();
        Observer.Finish();
    end;

    // A ListPart over MarkedOnly on every row: 21 rows before the row its OnOpenPage gets and 5 after it (rows 1 to 27, row 22).
    [Test]
    procedure OpenEdit_ListPart_MarkedOnly_Above21_Below5()
    begin
        Observer.Start();
        Observer.Expect('open', '22|O22;' + Reads('P', 22, 27) + Reads('P', 22, 2));
        Observer.Expect('close', 'P22;');
        Initialize(27, 22, 3);
        ObserveListPart();
        Observer.Finish();
    end;

    // A ListPart over MarkedOnly on every row: 2 rows before the row its OnOpenPage gets and 0 after it (rows 1 to 3, row 3).
    [Test]
    procedure OpenEdit_ListPart_MarkedOnly_Above2_Below0()
    begin
        Observer.Start();
        Observer.Expect('open', '3|O3;P3;P2;P1;');
        Observer.Expect('close', 'P3;');
        Initialize(3, 3, 3);
        ObserveListPart();
        Observer.Finish();
    end;

    // A ListPart over MarkedOnly on every row: 2 rows before the row its OnOpenPage gets and 1 after it (rows 1 to 4, row 3).
    [Test]
    procedure OpenEdit_ListPart_MarkedOnly_Above2_Below1()
    begin
        Observer.Start();
        Observer.Expect('open', '3|O3;P3;' + Reads('P', 4, 1));
        Observer.Expect('close', 'P3;');
        Initialize(4, 3, 3);
        ObserveListPart();
        Observer.Finish();
    end;

    // A ListPart over MarkedOnly on every row: 2 rows before the row its OnOpenPage gets and 19 after it (rows 1 to 22, row 3).
    [Test]
    procedure OpenEdit_ListPart_MarkedOnly_Above2_Below19()
    begin
        Observer.Start();
        Observer.Expect('open', '3|O3;' + Reads('P', 3, 22) + 'P3;P2;P1;');
        Observer.Expect('close', 'P3;');
        Initialize(22, 3, 3);
        ObserveListPart();
        Observer.Finish();
    end;

    // A ListPart over MarkedOnly on every row: 2 rows before the row its OnOpenPage gets and 20 after it (rows 1 to 23, row 3).
    [Test]
    procedure OpenEdit_ListPart_MarkedOnly_Above2_Below20()
    begin
        Observer.Start();
        Observer.Expect('open', '3|O3;' + Reads('P', 3, 22) + 'P3;P2;P1;');
        Observer.Expect('close', 'P3;');
        Initialize(23, 3, 3);
        ObserveListPart();
        Observer.Finish();
    end;

    // A ListPart over MarkedOnly on every row: 2 rows before the row its OnOpenPage gets and 21 after it (rows 1 to 24, row 3).
    [Test]
    procedure OpenEdit_ListPart_MarkedOnly_Above2_Below21()
    begin
        Observer.Start();
        Observer.Expect('open', '3|O3;' + Reads('P', 3, 22) + 'P3;P2;P1;');
        Observer.Expect('close', 'P3;');
        Initialize(24, 3, 3);
        ObserveListPart();
        Observer.Finish();
    end;

    // A CardPart over MarkedOnly on every row: 1 rows before the row its OnOpenPage gets and 0 after it (rows 1 to 2, row 2).
    [Test]
    procedure OpenEdit_CardPart_MarkedOnly_Above1_Below0()
    begin
        Observer.Start();
        Observer.Expect('open', '2|O2;P2;');
        Observer.Expect('close', '');
        Initialize(2, 2, 3);
        ObserveCardPart();
        Observer.Finish();
    end;

    // A CardPart over MarkedOnly on every row: 21 rows before the row its OnOpenPage gets and 21 after it (rows 1 to 43, row 22).
    [Test]
    procedure OpenEdit_CardPart_MarkedOnly_Above21_Below21()
    begin
        Observer.Start();
        Observer.Expect('open', '22|O22;P22;');
        Observer.Expect('close', '');
        Initialize(43, 22, 3);
        ObserveCardPart();
        Observer.Finish();
    end;

    // A ListPart over the primary key descending: 0 rows before the row its OnOpenPage gets and 5 after it (rows 1 to 6, row 6).
    [Test]
    procedure OpenEdit_ListPart_PrimaryKeyDesc_Above0_Below5()
    begin
        Observer.Start();
        Observer.Expect('open', '6|O6;' + Reads('P', 6, 1) + 'P6;');
        Observer.Expect('close', '');
        Initialize(6, 6, 4);
        ObserveListPart();
        Observer.Finish();
    end;

    // A ListPart over the primary key descending: 1 rows before the row its OnOpenPage gets and 5 after it (rows 1 to 7, row 6).
    [Test]
    procedure OpenEdit_ListPart_PrimaryKeyDesc_Above1_Below5()
    begin
        Observer.Start();
        Observer.Expect('open', '6|O6;' + Reads('P', 6, 1) + 'P6;P7;');
        Observer.Expect('close', 'P6;');
        Initialize(7, 6, 4);
        ObserveListPart();
        Observer.Finish();
    end;

    // A ListPart over the primary key descending: 19 rows before the row its OnOpenPage gets and 5 after it (rows 1 to 25, row 6).
    [Test]
    procedure OpenEdit_ListPart_PrimaryKeyDesc_Above19_Below5()
    begin
        Observer.Start();
        Observer.Expect('open', '6|O6;' + Reads('P', 6, 1) + Reads('P', 6, 25));
        Observer.Expect('close', 'P6;');
        Initialize(25, 6, 4);
        ObserveListPart();
        Observer.Finish();
    end;

    // A ListPart over the primary key descending: 20 rows before the row its OnOpenPage gets and 5 after it (rows 1 to 26, row 6).
    [Test]
    procedure OpenEdit_ListPart_PrimaryKeyDesc_Above20_Below5()
    begin
        Observer.Start();
        Observer.Expect('open', '6|O6;' + Reads('P', 6, 1) + Reads('P', 6, 26));
        Observer.Expect('close', 'P6;');
        Initialize(26, 6, 4);
        ObserveListPart();
        Observer.Finish();
    end;

    // A ListPart over the primary key descending: 21 rows before the row its OnOpenPage gets and 5 after it (rows 1 to 27, row 6).
    [Test]
    procedure OpenEdit_ListPart_PrimaryKeyDesc_Above21_Below5()
    begin
        Observer.Start();
        Observer.Expect('open', '6|O6;' + Reads('P', 6, 1) + Reads('P', 6, 26));
        Observer.Expect('close', 'P6;');
        Initialize(27, 6, 4);
        ObserveListPart();
        Observer.Finish();
    end;

    // A ListPart over the primary key descending: 2 rows before the row its OnOpenPage gets and 0 after it (rows 1 to 3, row 1).
    [Test]
    procedure OpenEdit_ListPart_PrimaryKeyDesc_Above2_Below0()
    begin
        Observer.Start();
        Observer.Expect('open', '1|O1;P1;P2;P3;');
        Observer.Expect('close', 'P1;');
        Initialize(3, 1, 4);
        ObserveListPart();
        Observer.Finish();
    end;

    // A ListPart over the primary key descending: 2 rows before the row its OnOpenPage gets and 1 after it (rows 1 to 4, row 2).
    [Test]
    procedure OpenEdit_ListPart_PrimaryKeyDesc_Above2_Below1()
    begin
        Observer.Start();
        Observer.Expect('open', '2|O2;P2;' + Reads('P', 1, 4));
        Observer.Expect('close', 'P2;');
        Initialize(4, 2, 4);
        ObserveListPart();
        Observer.Finish();
    end;

    // A ListPart over the primary key descending: 2 rows before the row its OnOpenPage gets and 19 after it (rows 1 to 22, row 20).
    [Test]
    procedure OpenEdit_ListPart_PrimaryKeyDesc_Above2_Below19()
    begin
        Observer.Start();
        Observer.Expect('open', '20|O20;' + Reads('P', 20, 1) + 'P20;P21;P22;');
        Observer.Expect('close', 'P20;');
        Initialize(22, 20, 4);
        ObserveListPart();
        Observer.Finish();
    end;

    // A ListPart over the primary key descending: 2 rows before the row its OnOpenPage gets and 20 after it (rows 1 to 23, row 21).
    [Test]
    procedure OpenEdit_ListPart_PrimaryKeyDesc_Above2_Below20()
    begin
        Observer.Start();
        Observer.Expect('open', '21|O21;' + Reads('P', 21, 2) + 'P21;P22;P23;');
        Observer.Expect('close', 'P21;');
        Initialize(23, 21, 4);
        ObserveListPart();
        Observer.Finish();
    end;

    // A ListPart over the primary key descending: 2 rows before the row its OnOpenPage gets and 21 after it (rows 1 to 24, row 22).
    [Test]
    procedure OpenEdit_ListPart_PrimaryKeyDesc_Above2_Below21()
    begin
        Observer.Start();
        Observer.Expect('open', '22|O22;' + Reads('P', 22, 3) + 'P22;P23;P24;');
        Observer.Expect('close', 'P22;');
        Initialize(24, 22, 4);
        ObserveListPart();
        Observer.Finish();
    end;

    // A CardPart over the primary key descending: 1 rows before the row its OnOpenPage gets and 0 after it (rows 1 to 2, row 1).
    [Test]
    procedure OpenEdit_CardPart_PrimaryKeyDesc_Above1_Below0()
    begin
        Observer.Start();
        Observer.Expect('open', '1|O1;P1;');
        Observer.Expect('close', '');
        Initialize(2, 1, 4);
        ObserveCardPart();
        Observer.Finish();
    end;

    // A CardPart over the primary key descending: 21 rows before the row its OnOpenPage gets and 21 after it (rows 1 to 43, row 22).
    [Test]
    procedure OpenEdit_CardPart_PrimaryKeyDesc_Above21_Below21()
    begin
        Observer.Start();
        Observer.Expect('open', '22|O22;P22;');
        Observer.Expect('close', '');
        Initialize(43, 22, 4);
        ObserveCardPart();
        Observer.Finish();
    end;
}
