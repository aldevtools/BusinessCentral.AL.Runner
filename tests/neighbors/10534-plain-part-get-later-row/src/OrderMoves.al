// Probe PR 2167 (corpus pages/parts/PartOpenOnMovedRecOrderMoves.al, codeunit "LT OPM Order Tests"), copied with names and
// ids of its own: a part opened on the row its OnOpenPage left Rec on, in a sort order other than the primary key ascending,
// with OnAfterGetCurrRecord, sorted by its SourceTableView, and its First, Last, Next and Previous before the host's close
// (review of runner PR 10543, round 4b, HIGH 3 and 4). Each test expects BC's values, the same on each supported major; the
// checker 70576 stands in for the corpus Probe Observer. Main reads each part from its first row; the head opens it on the
// row its OnOpenPage left Rec on and serves the moves as BC did. The probe's cell whose host's code sets the part's order
// is left out: BC drops that order, on main's path too (a bug of its own).

// Rows numbered by No. with a second key on Seq (Seq = No.).
table 70620 "NB534M Seq Row"
{
    TableType = Temporary;

    fields
    {
        field(1; "No."; Integer) { }
        field(2; Seq; Integer) { }
        field(3; Third; Integer) { }
    }

    keys
    {
        key(PK; "No.") { Clustered = true; }
        key(BySeq; Seq) { }
        key(ByThird; Third) { }
    }
}

// The host's rows.
table 70621 "NB534M Host Row"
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

// The log (Add, Take) and the setup a test sets for its part: Rows (N), Target (K), Order (0 none, 1 Seq ascending, 2 Seq
// descending, 3 MarkedOnly on rows 2, 4, 5 and 6, 4 the primary key descending, 5 the third key descending) and whether the part's OnOpenPage sets it.
codeunit 70622 "NB534M Walker"
{
    SingleInstance = true;

    var
        Entries: Text;
        RowCount: Integer;
        TargetNo: Integer;
        OrderKind: Integer;
        OrderInOpen: Boolean;

    procedure Add(Entry: Text)
    begin
        Entries += Entry + ';';
    end;

    procedure Take() Result: Text
    begin
        Result := Entries;
        Entries := '';
    end;

    procedure Setup(NewRows: Integer; NewTarget: Integer; NewOrder: Integer; NewOrderInOpen: Boolean)
    begin
        RowCount := NewRows;
        TargetNo := NewTarget;
        OrderKind := NewOrder;
        OrderInOpen := NewOrderInOpen;
    end;

    // Sets the walker's key and order on Row (not its marks).
    procedure ApplyOrder(var Row: Record "NB534M Seq Row")
    begin
        case OrderKind of
            1:
                Row.SetCurrentKey(Seq);
            2:
                begin
                    Row.SetCurrentKey(Seq);
                    Row.Ascending(false);
                end;
            4:
                Row.Ascending(false);
            5:
                begin
                    Row.SetCurrentKey(Third);
                    Row.Ascending(false);
                end;
        end;
    end;

    // Fills rows 1 to Rows and gets row GetNo, which it deletes when Remove (Rec then stands on a row no longer there).
    procedure FillGet(var Row: Record "NB534M Seq Row"; GetNo: Integer; Remove: Boolean)
    var
        No: Integer;
    begin
        for No := 1 to RowCount do begin
            Row.Init();
            Row."No." := No;
            Row.Seq := No;
            Row.Insert();
        end;
        Row.Get(GetNo);
        Add('O' + Format(Row."No."));
        if Remove then
            Row.Delete();
    end;

    // Sets the order on Rec when the part's OnOpenPage sets it, fills rows 1 to Rows, marks them for MarkedOnly, and gets
    // row Target.
    procedure Fill(var Row: Record "NB534M Seq Row")
    var
        No: Integer;
    begin
        if OrderInOpen then
            ApplyOrder(Row);
        for No := 1 to RowCount do begin
            Row.Init();
            Row."No." := No;
            Row.Seq := No;
            Row.Insert();
            if (OrderKind = 3) and (No in [2, 4, 5, 6]) then
                Row.Mark(true);
        end;
        if OrderKind = 3 then
            Row.MarkedOnly(true);
        Row.Get(TargetNo);
        Add('O' + Format(Row."No."));
    end;
}

// A ListPart whose OnOpenPage sets the walker's order, fills rows 1 to Rows and gets row Target.
page 70624 "NB534M List Part"
{
    PageType = ListPart;
    SourceTable = "NB534M Seq Row";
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
        Walker: Codeunit "NB534M Walker";
}

// Part 70624 as a CardPart.
page 70625 "NB534M Card Part"
{
    PageType = CardPart;
    SourceTable = "NB534M Seq Row";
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
        Walker: Codeunit "NB534M Walker";
}

// Part 70624 with OnAfterGetCurrRecord.
page 70626 "NB534M Curr List Part"
{
    PageType = ListPart;
    SourceTable = "NB534M Seq Row";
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

    trigger OnAfterGetCurrRecord()
    begin
        Walker.Add('C' + Format(Rec."No."));
    end;

    var
        Walker: Codeunit "NB534M Walker";
}

// Part 70625 with OnAfterGetCurrRecord.
page 70627 "NB534M Curr Card Part"
{
    PageType = CardPart;
    SourceTable = "NB534M Seq Row";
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

    trigger OnAfterGetCurrRecord()
    begin
        Walker.Add('C' + Format(Rec."No."));
    end;

    var
        Walker: Codeunit "NB534M Walker";
}

// A ListPart whose SourceTableView sorts by Seq descending; its OnOpenPage sets no order.
page 70628 "NB534M View List Part"
{
    PageType = ListPart;
    SourceTable = "NB534M Seq Row";
    SourceTableTemporary = true;
    SourceTableView = sorting(Seq) order(descending);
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
        Walker: Codeunit "NB534M Walker";
}

// Part 70628 as a CardPart.
page 70629 "NB534M View Card Part"
{
    PageType = CardPart;
    SourceTable = "NB534M Seq Row";
    SourceTableTemporary = true;
    SourceTableView = sorting(Seq) order(descending);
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
        Walker: Codeunit "NB534M Walker";
}

// A ListPlus host of part 70624.
page 70631 "NB534M List Host"
{
    PageType = ListPlus;
    SourceTable = "NB534M Host Row";
    InsertAllowed = false;
    DeleteAllowed = false;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            field(Code; Rec.Code) { ApplicationArea = All; }
            part(Lines; "NB534M List Part") { ApplicationArea = All; }
        }
    }
}

// A ListPlus host of part 70625.
page 70632 "NB534M Card Host"
{
    PageType = ListPlus;
    SourceTable = "NB534M Host Row";
    InsertAllowed = false;
    DeleteAllowed = false;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            field(Code; Rec.Code) { ApplicationArea = All; }
            part(Lines; "NB534M Card Part") { ApplicationArea = All; }
        }
    }
}

// A ListPlus host of part 70626.
page 70633 "NB534M Curr List Host"
{
    PageType = ListPlus;
    SourceTable = "NB534M Host Row";
    InsertAllowed = false;
    DeleteAllowed = false;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            field(Code; Rec.Code) { ApplicationArea = All; }
            part(Lines; "NB534M Curr List Part") { ApplicationArea = All; }
        }
    }
}

// A ListPlus host of part 70627.
page 70634 "NB534M Curr Card Host"
{
    PageType = ListPlus;
    SourceTable = "NB534M Host Row";
    InsertAllowed = false;
    DeleteAllowed = false;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            field(Code; Rec.Code) { ApplicationArea = All; }
            part(Lines; "NB534M Curr Card Part") { ApplicationArea = All; }
        }
    }
}

// A ListPlus host of part 70628.
page 70635 "NB534M View List Host"
{
    PageType = ListPlus;
    SourceTable = "NB534M Host Row";
    InsertAllowed = false;
    DeleteAllowed = false;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            field(Code; Rec.Code) { ApplicationArea = All; }
            part(Lines; "NB534M View List Part") { ApplicationArea = All; }
        }
    }
}

// A ListPlus host of part 70629.
page 70636 "NB534M View Card Host"
{
    PageType = ListPlus;
    SourceTable = "NB534M Host Row";
    InsertAllowed = false;
    DeleteAllowed = false;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            field(Code; Rec.Code) { ApplicationArea = All; }
            part(Lines; "NB534M View Card Part") { ApplicationArea = All; }
        }
    }
}

codeunit 70623 "NB534M Order Tests"
{
    Subtype = Test;

    var
        Observer: Codeunit "NB534L Check";

    // Host row A; the part's setup; an empty log.
    local procedure Initialize(OrderKind: Integer; OrderInOpen: Boolean)
    var
        HostRow: Record "NB534M Host Row";
        Walker: Codeunit "NB534M Walker";
    begin
        HostRow.DeleteAll();
        HostRow.Code := 'A';
        HostRow.Insert();
        Walker.Setup(7, 5, OrderKind, OrderInOpen);
        Walker.Take();
    end;

    // No host row stays for other files.
    local procedure Cleanup()
    var
        HostRow: Record "NB534M Host Row";
    begin
        HostRow.DeleteAll();
    end;

    // A ListPart with OnAfterGetCurrRecord over Seq ascending, row 5 of rows 1 to 7.
    [Test]
    procedure OpenEdit_CurrListPart_SecondKeyAsc_GetRow5()
    var
        Walker: Codeunit "NB534M Walker";
        Host: TestPage "NB534M Curr List Host";
    begin
        Observer.Start();
        Observer.Expect('open', '5|O5;P5;P5;P6;P7;P5;P4;P3;P2;P1;P5;P5;P5;C5;');
        Observer.Expect('close', '');
        Initialize(1, true);
        Host.OpenEdit();
        Host.Close();
        Walker.Take();
        Host.OpenEdit();
        Observer.Observe('open', Host.Lines."No.".Value() + '|' + Walker.Take());
        Host.Close();
        Observer.Observe('close', Walker.Take());
        Cleanup();
        Observer.Finish();
    end;

    // A ListPart with OnAfterGetCurrRecord over Seq descending, row 5 of rows 1 to 7.
    [Test]
    procedure OpenEdit_CurrListPart_SecondKeyDesc_GetRow5()
    var
        Walker: Codeunit "NB534M Walker";
        Host: TestPage "NB534M Curr List Host";
    begin
        Observer.Start();
        Observer.Expect('open', '5|O5;P5;P5;P4;P3;P2;P1;P5;P6;P7;P5;P5;P5;C5;');
        Observer.Expect('close', '');
        Initialize(2, true);
        Host.OpenEdit();
        Host.Close();
        Walker.Take();
        Host.OpenEdit();
        Observer.Observe('open', Host.Lines."No.".Value() + '|' + Walker.Take());
        Host.Close();
        Observer.Observe('close', Walker.Take());
        Cleanup();
        Observer.Finish();
    end;

    // A ListPart with OnAfterGetCurrRecord over MarkedOnly on rows 2, 4, 5 and 6, row 5 of rows 1 to 7.
    [Test]
    procedure OpenEdit_CurrListPart_MarkedOnly_GetRow5()
    var
        Walker: Codeunit "NB534M Walker";
        Host: TestPage "NB534M Curr List Host";
    begin
        Observer.Start();
        Observer.Expect('open', '5|O5;P5;P6;P5;P4;P2;P5;P5;C5;');
        Observer.Expect('close', '');
        Initialize(3, true);
        Host.OpenEdit();
        Host.Close();
        Walker.Take();
        Host.OpenEdit();
        Observer.Observe('open', Host.Lines."No.".Value() + '|' + Walker.Take());
        Host.Close();
        Observer.Observe('close', Walker.Take());
        Cleanup();
        Observer.Finish();
    end;

    // A ListPart with OnAfterGetCurrRecord over the primary key descending, row 5 of rows 1 to 7.
    [Test]
    procedure OpenEdit_CurrListPart_PrimaryKeyDesc_GetRow5()
    var
        Walker: Codeunit "NB534M Walker";
        Host: TestPage "NB534M Curr List Host";
    begin
        Observer.Start();
        Observer.Expect('open', '5|O5;P5;P4;P3;P2;P1;P5;P6;P7;P5;P5;C5;');
        Observer.Expect('close', '');
        Initialize(4, true);
        Host.OpenEdit();
        Host.Close();
        Walker.Take();
        Host.OpenEdit();
        Observer.Observe('open', Host.Lines."No.".Value() + '|' + Walker.Take());
        Host.Close();
        Observer.Observe('close', Walker.Take());
        Cleanup();
        Observer.Finish();
    end;

    // A CardPart with OnAfterGetCurrRecord over Seq ascending, row 5 of rows 1 to 7.
    [Test]
    procedure OpenEdit_CurrCardPart_SecondKeyAsc_GetRow5()
    var
        Walker: Codeunit "NB534M Walker";
        Host: TestPage "NB534M Curr Card Host";
    begin
        Observer.Start();
        Observer.Expect('open', '5|O5;P5;P5;C5;');
        Observer.Expect('close', '');
        Initialize(1, true);
        Host.OpenEdit();
        Host.Close();
        Walker.Take();
        Host.OpenEdit();
        Observer.Observe('open', Host.Lines."No.".Value() + '|' + Walker.Take());
        Host.Close();
        Observer.Observe('close', Walker.Take());
        Cleanup();
        Observer.Finish();
    end;

    // A CardPart with OnAfterGetCurrRecord over Seq descending, row 5 of rows 1 to 7.
    [Test]
    procedure OpenEdit_CurrCardPart_SecondKeyDesc_GetRow5()
    var
        Walker: Codeunit "NB534M Walker";
        Host: TestPage "NB534M Curr Card Host";
    begin
        Observer.Start();
        Observer.Expect('open', '5|O5;P5;P5;C5;');
        Observer.Expect('close', '');
        Initialize(2, true);
        Host.OpenEdit();
        Host.Close();
        Walker.Take();
        Host.OpenEdit();
        Observer.Observe('open', Host.Lines."No.".Value() + '|' + Walker.Take());
        Host.Close();
        Observer.Observe('close', Walker.Take());
        Cleanup();
        Observer.Finish();
    end;

    // A CardPart with OnAfterGetCurrRecord over MarkedOnly on rows 2, 4, 5 and 6, row 5 of rows 1 to 7.
    [Test]
    procedure OpenEdit_CurrCardPart_MarkedOnly_GetRow5()
    var
        Walker: Codeunit "NB534M Walker";
        Host: TestPage "NB534M Curr Card Host";
    begin
        Observer.Start();
        Observer.Expect('open', '5|O5;P5;C5;');
        Observer.Expect('close', '');
        Initialize(3, true);
        Host.OpenEdit();
        Host.Close();
        Walker.Take();
        Host.OpenEdit();
        Observer.Observe('open', Host.Lines."No.".Value() + '|' + Walker.Take());
        Host.Close();
        Observer.Observe('close', Walker.Take());
        Cleanup();
        Observer.Finish();
    end;

    // A ListPart sorted by its SourceTableView (Seq descending), row 5 of rows 1 to 7.
    [Test]
    procedure OpenEdit_ViewListPart_SecondKeyDesc_GetRow5()
    var
        Walker: Codeunit "NB534M Walker";
        Host: TestPage "NB534M View List Host";
    begin
        Observer.Start();
        Observer.Expect('open', '5|O5;P5;P5;P4;P3;P2;P1;P5;P6;P7;');
        Observer.Expect('close', 'P5;');
        Initialize(0, false);
        Host.OpenEdit();
        Host.Close();
        Walker.Take();
        Host.OpenEdit();
        Observer.Observe('open', Host.Lines."No.".Value() + '|' + Walker.Take());
        Host.Close();
        Observer.Observe('close', Walker.Take());
        Cleanup();
        Observer.Finish();
    end;

    // A CardPart sorted by its SourceTableView (Seq descending), row 5 of rows 1 to 7.
    [Test]
    procedure OpenEdit_ViewCardPart_SecondKeyDesc_GetRow5()
    var
        Walker: Codeunit "NB534M Walker";
        Host: TestPage "NB534M View Card Host";
    begin
        Observer.Start();
        Observer.Expect('open', '5|O5;P5;P5;');
        Observer.Expect('close', '');
        Initialize(0, false);
        Host.OpenEdit();
        Host.Close();
        Walker.Take();
        Host.OpenEdit();
        Observer.Observe('open', Host.Lines."No.".Value() + '|' + Walker.Take());
        Host.Close();
        Observer.Observe('close', Walker.Take());
        Cleanup();
        Observer.Finish();
    end;

    // A ListPart over Seq ascending, row 5 of rows 1 to 7: the part's First, then Close.
    [Test]
    procedure OpenEdit_ListPart_SecondKeyAsc_PartFirst_ThenClose()
    var
        Walker: Codeunit "NB534M Walker";
        Host: TestPage "NB534M List Host";
        Result: Text;
    begin
        Observer.Start();
        Observer.Expect('open', '5|O5;P5;P5;P6;P7;P5;P4;P3;P2;P1;');
        Observer.Expect('first', 'Yes|1|');
        Observer.Expect('close', '');
        Initialize(1, true);
        Host.OpenEdit();
        Host.Close();
        Walker.Take();
        Host.OpenEdit();
        Observer.Observe('open', Host.Lines."No.".Value() + '|' + Walker.Take());
        if TryFirstListHost(Host, Result) then
            Observer.Observe('first', Result + '|' + Walker.Take())
        else begin
            Observer.ObserveError('first error');
            Observer.Observe('first', Walker.Take());
        end;
        Host.Close();
        Observer.Observe('close', Walker.Take());
        Cleanup();
        Observer.Finish();
    end;

    // A ListPart over Seq ascending, row 5 of rows 1 to 7: the part's Last, then Close.
    [Test]
    procedure OpenEdit_ListPart_SecondKeyAsc_PartLast_ThenClose()
    var
        Walker: Codeunit "NB534M Walker";
        Host: TestPage "NB534M List Host";
        Result: Text;
    begin
        Observer.Start();
        Observer.Expect('open', '5|O5;P5;P5;P6;P7;P5;P4;P3;P2;P1;');
        Observer.Expect('last', 'Yes|7|');
        Observer.Expect('close', 'P7;');
        Initialize(1, true);
        Host.OpenEdit();
        Host.Close();
        Walker.Take();
        Host.OpenEdit();
        Observer.Observe('open', Host.Lines."No.".Value() + '|' + Walker.Take());
        if TryLastListHost(Host, Result) then
            Observer.Observe('last', Result + '|' + Walker.Take())
        else begin
            Observer.ObserveError('last error');
            Observer.Observe('last', Walker.Take());
        end;
        Host.Close();
        Observer.Observe('close', Walker.Take());
        Cleanup();
        Observer.Finish();
    end;

    // A ListPart over Seq ascending, row 5 of rows 1 to 7: the part's Next, then Close.
    [Test]
    procedure OpenEdit_ListPart_SecondKeyAsc_PartNext_ThenClose()
    var
        Walker: Codeunit "NB534M Walker";
        Host: TestPage "NB534M List Host";
        Result: Text;
    begin
        Observer.Start();
        Observer.Expect('open', '5|O5;P5;P5;P6;P7;P5;P4;P3;P2;P1;');
        Observer.Expect('next', 'Yes|6|');
        Observer.Expect('close', 'P6;');
        Initialize(1, true);
        Host.OpenEdit();
        Host.Close();
        Walker.Take();
        Host.OpenEdit();
        Observer.Observe('open', Host.Lines."No.".Value() + '|' + Walker.Take());
        if TryNextListHost(Host, Result) then
            Observer.Observe('next', Result + '|' + Walker.Take())
        else begin
            Observer.ObserveError('next error');
            Observer.Observe('next', Walker.Take());
        end;
        Host.Close();
        Observer.Observe('close', Walker.Take());
        Cleanup();
        Observer.Finish();
    end;

    // A ListPart over Seq ascending, row 5 of rows 1 to 7: the part's Previous, then Close.
    [Test]
    procedure OpenEdit_ListPart_SecondKeyAsc_PartPrevious_ThenClose()
    var
        Walker: Codeunit "NB534M Walker";
        Host: TestPage "NB534M List Host";
        Result: Text;
    begin
        Observer.Start();
        Observer.Expect('open', '5|O5;P5;P5;P6;P7;P5;P4;P3;P2;P1;');
        Observer.Expect('previous', 'Yes|4|');
        Observer.Expect('close', 'P4;');
        Initialize(1, true);
        Host.OpenEdit();
        Host.Close();
        Walker.Take();
        Host.OpenEdit();
        Observer.Observe('open', Host.Lines."No.".Value() + '|' + Walker.Take());
        if TryPreviousListHost(Host, Result) then
            Observer.Observe('previous', Result + '|' + Walker.Take())
        else begin
            Observer.ObserveError('previous error');
            Observer.Observe('previous', Walker.Take());
        end;
        Host.Close();
        Observer.Observe('close', Walker.Take());
        Cleanup();
        Observer.Finish();
    end;

    // A ListPart over Seq descending, row 5 of rows 1 to 7: the part's First, then Close.
    [Test]
    procedure OpenEdit_ListPart_SecondKeyDesc_PartFirst_ThenClose()
    var
        Walker: Codeunit "NB534M Walker";
        Host: TestPage "NB534M List Host";
        Result: Text;
    begin
        Observer.Start();
        Observer.Expect('open', '5|O5;P5;P5;P4;P3;P2;P1;P5;P6;P7;');
        Observer.Expect('first', 'Yes|7|');
        Observer.Expect('close', '');
        Initialize(2, true);
        Host.OpenEdit();
        Host.Close();
        Walker.Take();
        Host.OpenEdit();
        Observer.Observe('open', Host.Lines."No.".Value() + '|' + Walker.Take());
        if TryFirstListHost(Host, Result) then
            Observer.Observe('first', Result + '|' + Walker.Take())
        else begin
            Observer.ObserveError('first error');
            Observer.Observe('first', Walker.Take());
        end;
        Host.Close();
        Observer.Observe('close', Walker.Take());
        Cleanup();
        Observer.Finish();
    end;

    // A ListPart over Seq descending, row 5 of rows 1 to 7: the part's Last, then Close.
    [Test]
    procedure OpenEdit_ListPart_SecondKeyDesc_PartLast_ThenClose()
    var
        Walker: Codeunit "NB534M Walker";
        Host: TestPage "NB534M List Host";
        Result: Text;
    begin
        Observer.Start();
        Observer.Expect('open', '5|O5;P5;P5;P4;P3;P2;P1;P5;P6;P7;');
        Observer.Expect('last', 'Yes|1|');
        Observer.Expect('close', 'P1;');
        Initialize(2, true);
        Host.OpenEdit();
        Host.Close();
        Walker.Take();
        Host.OpenEdit();
        Observer.Observe('open', Host.Lines."No.".Value() + '|' + Walker.Take());
        if TryLastListHost(Host, Result) then
            Observer.Observe('last', Result + '|' + Walker.Take())
        else begin
            Observer.ObserveError('last error');
            Observer.Observe('last', Walker.Take());
        end;
        Host.Close();
        Observer.Observe('close', Walker.Take());
        Cleanup();
        Observer.Finish();
    end;

    // A ListPart over Seq descending, row 5 of rows 1 to 7: the part's Next, then Close.
    [Test]
    procedure OpenEdit_ListPart_SecondKeyDesc_PartNext_ThenClose()
    var
        Walker: Codeunit "NB534M Walker";
        Host: TestPage "NB534M List Host";
        Result: Text;
    begin
        Observer.Start();
        Observer.Expect('open', '5|O5;P5;P5;P4;P3;P2;P1;P5;P6;P7;');
        Observer.Expect('next', 'Yes|4|');
        Observer.Expect('close', 'P4;');
        Initialize(2, true);
        Host.OpenEdit();
        Host.Close();
        Walker.Take();
        Host.OpenEdit();
        Observer.Observe('open', Host.Lines."No.".Value() + '|' + Walker.Take());
        if TryNextListHost(Host, Result) then
            Observer.Observe('next', Result + '|' + Walker.Take())
        else begin
            Observer.ObserveError('next error');
            Observer.Observe('next', Walker.Take());
        end;
        Host.Close();
        Observer.Observe('close', Walker.Take());
        Cleanup();
        Observer.Finish();
    end;

    // A ListPart over Seq descending, row 5 of rows 1 to 7: the part's Previous, then Close.
    [Test]
    procedure OpenEdit_ListPart_SecondKeyDesc_PartPrevious_ThenClose()
    var
        Walker: Codeunit "NB534M Walker";
        Host: TestPage "NB534M List Host";
        Result: Text;
    begin
        Observer.Start();
        Observer.Expect('open', '5|O5;P5;P5;P4;P3;P2;P1;P5;P6;P7;');
        Observer.Expect('previous', 'Yes|6|');
        Observer.Expect('close', 'P6;');
        Initialize(2, true);
        Host.OpenEdit();
        Host.Close();
        Walker.Take();
        Host.OpenEdit();
        Observer.Observe('open', Host.Lines."No.".Value() + '|' + Walker.Take());
        if TryPreviousListHost(Host, Result) then
            Observer.Observe('previous', Result + '|' + Walker.Take())
        else begin
            Observer.ObserveError('previous error');
            Observer.Observe('previous', Walker.Take());
        end;
        Host.Close();
        Observer.Observe('close', Walker.Take());
        Cleanup();
        Observer.Finish();
    end;

    // A ListPart over MarkedOnly on rows 2, 4, 5 and 6, row 5 of rows 1 to 7: the part's First, then Close.
    [Test]
    procedure OpenEdit_ListPart_MarkedOnly_PartFirst_ThenClose()
    var
        Walker: Codeunit "NB534M Walker";
        Host: TestPage "NB534M List Host";
        Result: Text;
    begin
        Observer.Start();
        Observer.Expect('open', '5|O5;P5;P6;P5;P4;P2;');
        Observer.Expect('first', 'Yes|2|');
        Observer.Expect('close', '');
        Initialize(3, true);
        Host.OpenEdit();
        Host.Close();
        Walker.Take();
        Host.OpenEdit();
        Observer.Observe('open', Host.Lines."No.".Value() + '|' + Walker.Take());
        if TryFirstListHost(Host, Result) then
            Observer.Observe('first', Result + '|' + Walker.Take())
        else begin
            Observer.ObserveError('first error');
            Observer.Observe('first', Walker.Take());
        end;
        Host.Close();
        Observer.Observe('close', Walker.Take());
        Cleanup();
        Observer.Finish();
    end;

    // A ListPart over MarkedOnly on rows 2, 4, 5 and 6, row 5 of rows 1 to 7: the part's Last, then Close.
    [Test]
    procedure OpenEdit_ListPart_MarkedOnly_PartLast_ThenClose()
    var
        Walker: Codeunit "NB534M Walker";
        Host: TestPage "NB534M List Host";
        Result: Text;
    begin
        Observer.Start();
        Observer.Expect('open', '5|O5;P5;P6;P5;P4;P2;');
        Observer.Expect('last', 'Yes|6|');
        Observer.Expect('close', 'P6;');
        Initialize(3, true);
        Host.OpenEdit();
        Host.Close();
        Walker.Take();
        Host.OpenEdit();
        Observer.Observe('open', Host.Lines."No.".Value() + '|' + Walker.Take());
        if TryLastListHost(Host, Result) then
            Observer.Observe('last', Result + '|' + Walker.Take())
        else begin
            Observer.ObserveError('last error');
            Observer.Observe('last', Walker.Take());
        end;
        Host.Close();
        Observer.Observe('close', Walker.Take());
        Cleanup();
        Observer.Finish();
    end;

    // A ListPart over MarkedOnly on rows 2, 4, 5 and 6, row 5 of rows 1 to 7: the part's Next, then Close.
    [Test]
    procedure OpenEdit_ListPart_MarkedOnly_PartNext_ThenClose()
    var
        Walker: Codeunit "NB534M Walker";
        Host: TestPage "NB534M List Host";
        Result: Text;
    begin
        Observer.Start();
        Observer.Expect('open', '5|O5;P5;P6;P5;P4;P2;');
        Observer.Expect('next', 'Yes|6|');
        Observer.Expect('close', 'P6;');
        Initialize(3, true);
        Host.OpenEdit();
        Host.Close();
        Walker.Take();
        Host.OpenEdit();
        Observer.Observe('open', Host.Lines."No.".Value() + '|' + Walker.Take());
        if TryNextListHost(Host, Result) then
            Observer.Observe('next', Result + '|' + Walker.Take())
        else begin
            Observer.ObserveError('next error');
            Observer.Observe('next', Walker.Take());
        end;
        Host.Close();
        Observer.Observe('close', Walker.Take());
        Cleanup();
        Observer.Finish();
    end;

    // A ListPart over MarkedOnly on rows 2, 4, 5 and 6, row 5 of rows 1 to 7: the part's Previous, then Close.
    [Test]
    procedure OpenEdit_ListPart_MarkedOnly_PartPrevious_ThenClose()
    var
        Walker: Codeunit "NB534M Walker";
        Host: TestPage "NB534M List Host";
        Result: Text;
    begin
        Observer.Start();
        Observer.Expect('open', '5|O5;P5;P6;P5;P4;P2;');
        Observer.Expect('previous', 'Yes|4|');
        Observer.Expect('close', 'P4;');
        Initialize(3, true);
        Host.OpenEdit();
        Host.Close();
        Walker.Take();
        Host.OpenEdit();
        Observer.Observe('open', Host.Lines."No.".Value() + '|' + Walker.Take());
        if TryPreviousListHost(Host, Result) then
            Observer.Observe('previous', Result + '|' + Walker.Take())
        else begin
            Observer.ObserveError('previous error');
            Observer.Observe('previous', Walker.Take());
        end;
        Host.Close();
        Observer.Observe('close', Walker.Take());
        Cleanup();
        Observer.Finish();
    end;

    // A ListPart over the primary key descending, row 5 of rows 1 to 7: the part's First, then Close.
    [Test]
    procedure OpenEdit_ListPart_PrimaryKeyDesc_PartFirst_ThenClose()
    var
        Walker: Codeunit "NB534M Walker";
        Host: TestPage "NB534M List Host";
        Result: Text;
    begin
        Observer.Start();
        Observer.Expect('open', '5|O5;P5;P4;P3;P2;P1;P5;P6;P7;');
        Observer.Expect('first', 'Yes|7|');
        Observer.Expect('close', '');
        Initialize(4, true);
        Host.OpenEdit();
        Host.Close();
        Walker.Take();
        Host.OpenEdit();
        Observer.Observe('open', Host.Lines."No.".Value() + '|' + Walker.Take());
        if TryFirstListHost(Host, Result) then
            Observer.Observe('first', Result + '|' + Walker.Take())
        else begin
            Observer.ObserveError('first error');
            Observer.Observe('first', Walker.Take());
        end;
        Host.Close();
        Observer.Observe('close', Walker.Take());
        Cleanup();
        Observer.Finish();
    end;

    // A ListPart over the primary key descending, row 5 of rows 1 to 7: the part's Last, then Close.
    [Test]
    procedure OpenEdit_ListPart_PrimaryKeyDesc_PartLast_ThenClose()
    var
        Walker: Codeunit "NB534M Walker";
        Host: TestPage "NB534M List Host";
        Result: Text;
    begin
        Observer.Start();
        Observer.Expect('open', '5|O5;P5;P4;P3;P2;P1;P5;P6;P7;');
        Observer.Expect('last', 'Yes|1|');
        Observer.Expect('close', 'P1;');
        Initialize(4, true);
        Host.OpenEdit();
        Host.Close();
        Walker.Take();
        Host.OpenEdit();
        Observer.Observe('open', Host.Lines."No.".Value() + '|' + Walker.Take());
        if TryLastListHost(Host, Result) then
            Observer.Observe('last', Result + '|' + Walker.Take())
        else begin
            Observer.ObserveError('last error');
            Observer.Observe('last', Walker.Take());
        end;
        Host.Close();
        Observer.Observe('close', Walker.Take());
        Cleanup();
        Observer.Finish();
    end;

    // A ListPart over the primary key descending, row 5 of rows 1 to 7: the part's Next, then Close.
    [Test]
    procedure OpenEdit_ListPart_PrimaryKeyDesc_PartNext_ThenClose()
    var
        Walker: Codeunit "NB534M Walker";
        Host: TestPage "NB534M List Host";
        Result: Text;
    begin
        Observer.Start();
        Observer.Expect('open', '5|O5;P5;P4;P3;P2;P1;P5;P6;P7;');
        Observer.Expect('next', 'Yes|4|');
        Observer.Expect('close', 'P4;');
        Initialize(4, true);
        Host.OpenEdit();
        Host.Close();
        Walker.Take();
        Host.OpenEdit();
        Observer.Observe('open', Host.Lines."No.".Value() + '|' + Walker.Take());
        if TryNextListHost(Host, Result) then
            Observer.Observe('next', Result + '|' + Walker.Take())
        else begin
            Observer.ObserveError('next error');
            Observer.Observe('next', Walker.Take());
        end;
        Host.Close();
        Observer.Observe('close', Walker.Take());
        Cleanup();
        Observer.Finish();
    end;

    // A ListPart over the primary key descending, row 5 of rows 1 to 7: the part's Previous, then Close.
    [Test]
    procedure OpenEdit_ListPart_PrimaryKeyDesc_PartPrevious_ThenClose()
    var
        Walker: Codeunit "NB534M Walker";
        Host: TestPage "NB534M List Host";
        Result: Text;
    begin
        Observer.Start();
        Observer.Expect('open', '5|O5;P5;P4;P3;P2;P1;P5;P6;P7;');
        Observer.Expect('previous', 'Yes|6|');
        Observer.Expect('close', 'P6;');
        Initialize(4, true);
        Host.OpenEdit();
        Host.Close();
        Walker.Take();
        Host.OpenEdit();
        Observer.Observe('open', Host.Lines."No.".Value() + '|' + Walker.Take());
        if TryPreviousListHost(Host, Result) then
            Observer.Observe('previous', Result + '|' + Walker.Take())
        else begin
            Observer.ObserveError('previous error');
            Observer.Observe('previous', Walker.Take());
        end;
        Host.Close();
        Observer.Observe('close', Walker.Take());
        Cleanup();
        Observer.Finish();
    end;

    // A CardPart over Seq ascending, row 5 of rows 1 to 7: the part's First, then Close.
    [Test]
    procedure OpenEdit_CardPart_SecondKeyAsc_PartFirst_ThenClose()
    var
        Walker: Codeunit "NB534M Walker";
        Host: TestPage "NB534M Card Host";
        Result: Text;
    begin
        Observer.Start();
        Observer.Expect('open', '5|O5;P5;P5;');
        Observer.Expect('first', 'Yes|1|P1;');
        Observer.Expect('close', '');
        Initialize(1, true);
        Host.OpenEdit();
        Host.Close();
        Walker.Take();
        Host.OpenEdit();
        Observer.Observe('open', Host.Lines."No.".Value() + '|' + Walker.Take());
        if TryFirstCardHost(Host, Result) then
            Observer.Observe('first', Result + '|' + Walker.Take())
        else begin
            Observer.ObserveError('first error');
            Observer.Observe('first', Walker.Take());
        end;
        Host.Close();
        Observer.Observe('close', Walker.Take());
        Cleanup();
        Observer.Finish();
    end;

    // A CardPart over Seq ascending, row 5 of rows 1 to 7: the part's Last, then Close.
    [Test]
    procedure OpenEdit_CardPart_SecondKeyAsc_PartLast_ThenClose()
    var
        Walker: Codeunit "NB534M Walker";
        Host: TestPage "NB534M Card Host";
        Result: Text;
    begin
        Observer.Start();
        Observer.Expect('open', '5|O5;P5;P5;');
        Observer.Expect('last', 'No|5|');
        Observer.Expect('close', '');
        Initialize(1, true);
        Host.OpenEdit();
        Host.Close();
        Walker.Take();
        Host.OpenEdit();
        Observer.Observe('open', Host.Lines."No.".Value() + '|' + Walker.Take());
        if TryLastCardHost(Host, Result) then
            Observer.Observe('last', Result + '|' + Walker.Take())
        else begin
            Observer.ObserveError('last error');
            Observer.Observe('last', Walker.Take());
        end;
        Host.Close();
        Observer.Observe('close', Walker.Take());
        Cleanup();
        Observer.Finish();
    end;

    // A CardPart over Seq ascending, row 5 of rows 1 to 7: the part's Next, then Close.
    [Test]
    procedure OpenEdit_CardPart_SecondKeyAsc_PartNext_ThenClose()
    var
        Walker: Codeunit "NB534M Walker";
        Host: TestPage "NB534M Card Host";
        Result: Text;
    begin
        Observer.Start();
        Observer.Expect('open', '5|O5;P5;P5;');
        Observer.Expect('next', 'Yes|6|P6;');
        Observer.Expect('close', '');
        Initialize(1, true);
        Host.OpenEdit();
        Host.Close();
        Walker.Take();
        Host.OpenEdit();
        Observer.Observe('open', Host.Lines."No.".Value() + '|' + Walker.Take());
        if TryNextCardHost(Host, Result) then
            Observer.Observe('next', Result + '|' + Walker.Take())
        else begin
            Observer.ObserveError('next error');
            Observer.Observe('next', Walker.Take());
        end;
        Host.Close();
        Observer.Observe('close', Walker.Take());
        Cleanup();
        Observer.Finish();
    end;

    // A CardPart over Seq ascending, row 5 of rows 1 to 7: the part's Previous, then Close.
    [Test]
    procedure OpenEdit_CardPart_SecondKeyAsc_PartPrevious_ThenClose()
    var
        Walker: Codeunit "NB534M Walker";
        Host: TestPage "NB534M Card Host";
        Result: Text;
    begin
        Observer.Start();
        Observer.Expect('open', '5|O5;P5;P5;');
        Observer.Expect('previous', 'Yes|4|P4;');
        Observer.Expect('close', '');
        Initialize(1, true);
        Host.OpenEdit();
        Host.Close();
        Walker.Take();
        Host.OpenEdit();
        Observer.Observe('open', Host.Lines."No.".Value() + '|' + Walker.Take());
        if TryPreviousCardHost(Host, Result) then
            Observer.Observe('previous', Result + '|' + Walker.Take())
        else begin
            Observer.ObserveError('previous error');
            Observer.Observe('previous', Walker.Take());
        end;
        Host.Close();
        Observer.Observe('close', Walker.Take());
        Cleanup();
        Observer.Finish();
    end;

    // A CardPart over Seq descending, row 5 of rows 1 to 7: the part's First, then Close.
    [Test]
    procedure OpenEdit_CardPart_SecondKeyDesc_PartFirst_ThenClose()
    var
        Walker: Codeunit "NB534M Walker";
        Host: TestPage "NB534M Card Host";
        Result: Text;
    begin
        Observer.Start();
        Observer.Expect('open', '5|O5;P5;P5;');
        Observer.Expect('first', 'Yes|7|P7;');
        Observer.Expect('close', '');
        Initialize(2, true);
        Host.OpenEdit();
        Host.Close();
        Walker.Take();
        Host.OpenEdit();
        Observer.Observe('open', Host.Lines."No.".Value() + '|' + Walker.Take());
        if TryFirstCardHost(Host, Result) then
            Observer.Observe('first', Result + '|' + Walker.Take())
        else begin
            Observer.ObserveError('first error');
            Observer.Observe('first', Walker.Take());
        end;
        Host.Close();
        Observer.Observe('close', Walker.Take());
        Cleanup();
        Observer.Finish();
    end;

    // A CardPart over Seq descending, row 5 of rows 1 to 7: the part's Last, then Close.
    [Test]
    procedure OpenEdit_CardPart_SecondKeyDesc_PartLast_ThenClose()
    var
        Walker: Codeunit "NB534M Walker";
        Host: TestPage "NB534M Card Host";
        Result: Text;
    begin
        Observer.Start();
        Observer.Expect('open', '5|O5;P5;P5;');
        Observer.Expect('last', 'No|5|');
        Observer.Expect('close', '');
        Initialize(2, true);
        Host.OpenEdit();
        Host.Close();
        Walker.Take();
        Host.OpenEdit();
        Observer.Observe('open', Host.Lines."No.".Value() + '|' + Walker.Take());
        if TryLastCardHost(Host, Result) then
            Observer.Observe('last', Result + '|' + Walker.Take())
        else begin
            Observer.ObserveError('last error');
            Observer.Observe('last', Walker.Take());
        end;
        Host.Close();
        Observer.Observe('close', Walker.Take());
        Cleanup();
        Observer.Finish();
    end;

    // A CardPart over Seq descending, row 5 of rows 1 to 7: the part's Next, then Close.
    [Test]
    procedure OpenEdit_CardPart_SecondKeyDesc_PartNext_ThenClose()
    var
        Walker: Codeunit "NB534M Walker";
        Host: TestPage "NB534M Card Host";
        Result: Text;
    begin
        Observer.Start();
        Observer.Expect('open', '5|O5;P5;P5;');
        Observer.Expect('next', 'Yes|4|P4;');
        Observer.Expect('close', '');
        Initialize(2, true);
        Host.OpenEdit();
        Host.Close();
        Walker.Take();
        Host.OpenEdit();
        Observer.Observe('open', Host.Lines."No.".Value() + '|' + Walker.Take());
        if TryNextCardHost(Host, Result) then
            Observer.Observe('next', Result + '|' + Walker.Take())
        else begin
            Observer.ObserveError('next error');
            Observer.Observe('next', Walker.Take());
        end;
        Host.Close();
        Observer.Observe('close', Walker.Take());
        Cleanup();
        Observer.Finish();
    end;

    // A CardPart over Seq descending, row 5 of rows 1 to 7: the part's Previous, then Close.
    [Test]
    procedure OpenEdit_CardPart_SecondKeyDesc_PartPrevious_ThenClose()
    var
        Walker: Codeunit "NB534M Walker";
        Host: TestPage "NB534M Card Host";
        Result: Text;
    begin
        Observer.Start();
        Observer.Expect('open', '5|O5;P5;P5;');
        Observer.Expect('previous', 'Yes|6|P6;');
        Observer.Expect('close', '');
        Initialize(2, true);
        Host.OpenEdit();
        Host.Close();
        Walker.Take();
        Host.OpenEdit();
        Observer.Observe('open', Host.Lines."No.".Value() + '|' + Walker.Take());
        if TryPreviousCardHost(Host, Result) then
            Observer.Observe('previous', Result + '|' + Walker.Take())
        else begin
            Observer.ObserveError('previous error');
            Observer.Observe('previous', Walker.Take());
        end;
        Host.Close();
        Observer.Observe('close', Walker.Take());
        Cleanup();
        Observer.Finish();
    end;

    // A CardPart over MarkedOnly on rows 2, 4, 5 and 6, row 5 of rows 1 to 7: the part's First, then Close.
    [Test]
    procedure OpenEdit_CardPart_MarkedOnly_PartFirst_ThenClose()
    var
        Walker: Codeunit "NB534M Walker";
        Host: TestPage "NB534M Card Host";
        Result: Text;
    begin
        Observer.Start();
        Observer.Expect('open', '5|O5;P5;');
        Observer.Expect('first', 'Yes|2|P2;');
        Observer.Expect('close', '');
        Initialize(3, true);
        Host.OpenEdit();
        Host.Close();
        Walker.Take();
        Host.OpenEdit();
        Observer.Observe('open', Host.Lines."No.".Value() + '|' + Walker.Take());
        if TryFirstCardHost(Host, Result) then
            Observer.Observe('first', Result + '|' + Walker.Take())
        else begin
            Observer.ObserveError('first error');
            Observer.Observe('first', Walker.Take());
        end;
        Host.Close();
        Observer.Observe('close', Walker.Take());
        Cleanup();
        Observer.Finish();
    end;

    // A CardPart over MarkedOnly on rows 2, 4, 5 and 6, row 5 of rows 1 to 7: the part's Last, then Close.
    [Test]
    procedure OpenEdit_CardPart_MarkedOnly_PartLast_ThenClose()
    var
        Walker: Codeunit "NB534M Walker";
        Host: TestPage "NB534M Card Host";
        Result: Text;
    begin
        Observer.Start();
        Observer.Expect('open', '5|O5;P5;');
        Observer.Expect('last', 'No|5|');
        Observer.Expect('close', '');
        Initialize(3, true);
        Host.OpenEdit();
        Host.Close();
        Walker.Take();
        Host.OpenEdit();
        Observer.Observe('open', Host.Lines."No.".Value() + '|' + Walker.Take());
        if TryLastCardHost(Host, Result) then
            Observer.Observe('last', Result + '|' + Walker.Take())
        else begin
            Observer.ObserveError('last error');
            Observer.Observe('last', Walker.Take());
        end;
        Host.Close();
        Observer.Observe('close', Walker.Take());
        Cleanup();
        Observer.Finish();
    end;

    // A CardPart over MarkedOnly on rows 2, 4, 5 and 6, row 5 of rows 1 to 7: the part's Next, then Close.
    [Test]
    procedure OpenEdit_CardPart_MarkedOnly_PartNext_ThenClose()
    var
        Walker: Codeunit "NB534M Walker";
        Host: TestPage "NB534M Card Host";
        Result: Text;
    begin
        Observer.Start();
        Observer.Expect('open', '5|O5;P5;');
        Observer.Expect('next', 'Yes|6|P6;');
        Observer.Expect('close', '');
        Initialize(3, true);
        Host.OpenEdit();
        Host.Close();
        Walker.Take();
        Host.OpenEdit();
        Observer.Observe('open', Host.Lines."No.".Value() + '|' + Walker.Take());
        if TryNextCardHost(Host, Result) then
            Observer.Observe('next', Result + '|' + Walker.Take())
        else begin
            Observer.ObserveError('next error');
            Observer.Observe('next', Walker.Take());
        end;
        Host.Close();
        Observer.Observe('close', Walker.Take());
        Cleanup();
        Observer.Finish();
    end;

    // A CardPart over MarkedOnly on rows 2, 4, 5 and 6, row 5 of rows 1 to 7: the part's Previous, then Close.
    [Test]
    procedure OpenEdit_CardPart_MarkedOnly_PartPrevious_ThenClose()
    var
        Walker: Codeunit "NB534M Walker";
        Host: TestPage "NB534M Card Host";
        Result: Text;
    begin
        Observer.Start();
        Observer.Expect('open', '5|O5;P5;');
        Observer.Expect('previous', 'Yes|4|P4;');
        Observer.Expect('close', '');
        Initialize(3, true);
        Host.OpenEdit();
        Host.Close();
        Walker.Take();
        Host.OpenEdit();
        Observer.Observe('open', Host.Lines."No.".Value() + '|' + Walker.Take());
        if TryPreviousCardHost(Host, Result) then
            Observer.Observe('previous', Result + '|' + Walker.Take())
        else begin
            Observer.ObserveError('previous error');
            Observer.Observe('previous', Walker.Take());
        end;
        Host.Close();
        Observer.Observe('close', Walker.Take());
        Cleanup();
        Observer.Finish();
    end;

    // The part's First; false when it raises (the test records the error and goes on).
    [TryFunction]
    local procedure TryFirstListHost(var Host: TestPage "NB534M List Host"; var Result: Text)
    begin
        Result := Format(Host.Lines.First()) + '|' + Host.Lines."No.".Value();
    end;

    // The part's Last; false when it raises (the test records the error and goes on).
    [TryFunction]
    local procedure TryLastListHost(var Host: TestPage "NB534M List Host"; var Result: Text)
    begin
        Result := Format(Host.Lines.Last()) + '|' + Host.Lines."No.".Value();
    end;

    // The part's Next; false when it raises (the test records the error and goes on).
    [TryFunction]
    local procedure TryNextListHost(var Host: TestPage "NB534M List Host"; var Result: Text)
    begin
        Result := Format(Host.Lines.Next()) + '|' + Host.Lines."No.".Value();
    end;

    // The part's Previous; false when it raises (the test records the error and goes on).
    [TryFunction]
    local procedure TryPreviousListHost(var Host: TestPage "NB534M List Host"; var Result: Text)
    begin
        Result := Format(Host.Lines.Previous()) + '|' + Host.Lines."No.".Value();
    end;

    // The part's First; false when it raises (the test records the error and goes on).
    [TryFunction]
    local procedure TryFirstCardHost(var Host: TestPage "NB534M Card Host"; var Result: Text)
    begin
        Result := Format(Host.Lines.First()) + '|' + Host.Lines."No.".Value();
    end;

    // The part's Last; false when it raises (the test records the error and goes on).
    [TryFunction]
    local procedure TryLastCardHost(var Host: TestPage "NB534M Card Host"; var Result: Text)
    begin
        Result := Format(Host.Lines.Last()) + '|' + Host.Lines."No.".Value();
    end;

    // The part's Next; false when it raises (the test records the error and goes on).
    [TryFunction]
    local procedure TryNextCardHost(var Host: TestPage "NB534M Card Host"; var Result: Text)
    begin
        Result := Format(Host.Lines.Next()) + '|' + Host.Lines."No.".Value();
    end;

    // The part's Previous; false when it raises (the test records the error and goes on).
    [TryFunction]
    local procedure TryPreviousCardHost(var Host: TestPage "NB534M Card Host"; var Result: Text)
    begin
        Result := Format(Host.Lines.Previous()) + '|' + Host.Lines."No.".Value();
    end;
}
