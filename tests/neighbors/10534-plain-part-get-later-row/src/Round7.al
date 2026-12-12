// The shapes of review round 6 of runner PR 10543 that keep main's answer: no probe measured them, so the head reads them as
// main and refuses nothing (round 6, HIGH 4).
// - HIGH 1: a part whose SourceTableView sorts by Seq descending and whose host's OnOpenPage sets an order on the part's Rec
//   before its open (Seq descending, Seq ascending, the primary key descending).
// - HIGH 2: a value typed into a host field without OnValidate, then the close, on a host that declares OnModifyRecord, on a
//   host whose table runs OnModify, and on a host whose field is the part's SubPageLink source.
// - HIGH 3: a ListPart over Seq ascending left on row 25 of 30: its Last, then its First; and the host's Next on a host that
//   asks the part's Update(false), the part over Seq ascending.
// - HIGH 4: a host whose OnAfterGetRecord asks the part's Update(false) twice: the round-6 head refused it at the open; the
//   head runs main's refresh of the part from the row it opened on.
// Round 7 of the review (HIGH 5): three parts that opened on their moved Rec on a ListPlus host, and two on a Card host:
//   probe PR 2173 measured two such parts on a ListPlus host only; the head reads both as main past the open.
// Each test expects the head's values. Where the part opens on the row its OnOpenPage left Rec on (HIGH 2 on the hosts
// without a link, HIGH 3), the open is the one probe PRs 2071, 2150 and 2167 measured, under the assumption
// plain-part-get-later-row; every other value is main's: the same reads main gives from that open (main's path), none
// measured on BC yet.

// A host row whose table runs OnModify.
table 70690 "NB534S Trig Host Row"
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

    trigger OnModify()
    var
        Walker: Codeunit "NB534A Walker";
    begin
        Walker.Add('T');
    end;
}

// A ListPlus host of part 70660 that declares OnModifyRecord.
page 70690 "NB534S Modify Host"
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
            part(Lines; "NB534A List Part") { ApplicationArea = All; }
        }
    }

    trigger OnModifyRecord(): Boolean
    var
        Walker: Codeunit "NB534A Walker";
    begin
        Walker.Add('M');
        exit(true);
    end;
}

// A ListPlus host of part 70660 on table 70690.
page 70691 "NB534S Trig Host"
{
    PageType = ListPlus;
    SourceTable = "NB534S Trig Host Row";
    InsertAllowed = false;
    DeleteAllowed = false;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            field(Code; Rec.Code) { ApplicationArea = All; }
            field(Note; Rec.Note) { ApplicationArea = All; }
            part(Lines; "NB534A List Part") { ApplicationArea = All; }
        }
    }
}

// A ListPlus host of part 70660 linked by the host's Note.
page 70692 "NB534S Link Host"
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
            part(Lines; "NB534A List Part") { ApplicationArea = All; SubPageLink = Note = field(Note); }
        }
    }
}

// A ListPart whose SourceTableView sorts by Seq descending and whose host's code can set the walker's order on its Rec.
page 70693 "NB534S Code View List Part"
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

    // The host's code sets the walker's order on the part's Rec.
    procedure SetOrder()
    begin
        Walker.Add('K');
        Walker.ApplyOrder(Rec);
    end;
}

// A ListPlus host of part 70693 whose OnOpenPage sets the part's order.
page 70694 "NB534S Code View List Host"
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
            part(Lines; "NB534S Code View List Part") { ApplicationArea = All; }
        }
    }

    trigger OnOpenPage()
    begin
        CurrPage.Lines.Page.SetOrder();
    end;
}

// A ListPlus host of part 70660 whose OnAfterGetRecord asks the part's Update(false) twice.
page 70695 "NB534S Twice Ask Host"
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
        CurrPage.Lines.Page.Ask('H');
    end;
}

// Part 70663 with a log of its own: its OnOpenPage logs T, its OnAfterGetRecord S.
page 70696 "NB534S Third Part"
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
        Walker.Fill(Rec, 'T');
    end;

    trigger OnAfterGetRecord()
    begin
        Walker.Add('S' + Format(Rec."No."));
    end;

    var
        Walker: Codeunit "NB534A Walker";
}

// A ListPlus host of parts 70660, 70663 and 70696 that asks nothing.
page 70697 "NB534S Three Part Host"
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
            part(Lines3; "NB534S Third Part") { ApplicationArea = All; }
        }
    }
}

// A Card host of parts 70660 and 70663 that asks nothing.
page 70698 "NB534S Two Part Card Host"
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
            part(Lines2; "NB534A Second Part") { ApplicationArea = All; }
        }
    }
}

codeunit 70690 "NB534S Round7 Tests"
{
    Subtype = Test;

    var
        Observer: Codeunit "NB534L Check";

    // HIGH 1: host row A of the order tests; the part's order set by the host's code only; an empty log.
    local procedure InitializeOrder(Rows: Integer; Target: Integer; OrderKind: Integer; OrderInOpen: Boolean)
    var
        HostRow: Record "NB534M Host Row";
        Walker: Codeunit "NB534M Walker";
    begin
        HostRow.DeleteAll();
        HostRow.Code := 'A';
        HostRow.Insert();
        Walker.Setup(Rows, Target, OrderKind, OrderInOpen);
        Walker.Take();
    end;

    // HIGH 2 and 4: host row A of each host table; row 2 of rows 1 to 30, the walker's AskKind; an empty log.
    local procedure InitializeWrite(AskKind: Integer)
    var
        HostRow: Record "NB534A Host Row";
        TrigRow: Record "NB534S Trig Host Row";
        Walker: Codeunit "NB534A Walker";
    begin
        HostRow.DeleteAll();
        HostRow.Code := 'A';
        HostRow.Insert();
        TrigRow.DeleteAll();
        TrigRow.Code := 'A';
        TrigRow.Insert();
        Walker.Setup(30, 2, AskKind);
        Walker.Take();
    end;

    // Round 7, HIGH 5: host rows A, B and C; row 2 of rows 1 to 30, asking nothing; an empty log.
    local procedure InitializeHostRows()
    var
        HostRow: Record "NB534A Host Row";
        Walker: Codeunit "NB534A Walker";
    begin
        HostRow.DeleteAll();
        HostRow.Code := 'A';
        HostRow.Insert();
        HostRow.Code := 'B';
        HostRow.Insert();
        HostRow.Code := 'C';
        HostRow.Insert();
        Walker.Setup(30, 2, 0);
        Walker.Take();
    end;

    // HIGH 3: host rows A and B of the close tests; the part's setup; an empty log.
    local procedure InitializeAsk(Rows: Integer; Target: Integer; AskKind: Integer; OrderKind: Integer)
    var
        HostRow: Record "NB534C Host Row";
        Walker: Codeunit "NB534C Walker";
    begin
        HostRow.DeleteAll();
        HostRow.Code := 'A';
        HostRow.Insert();
        HostRow.Code := 'B';
        HostRow.Insert();
        Walker.Setup(Rows, Target, AskKind, OrderKind);
        Walker.Take();
    end;

    // No host row stays for other files.
    local procedure Cleanup()
    var
        OrderRow: Record "NB534M Host Row";
        HostRow: Record "NB534A Host Row";
        TrigRow: Record "NB534S Trig Host Row";
        AskRow: Record "NB534C Host Row";
    begin
        OrderRow.DeleteAll();
        HostRow.DeleteAll();
        TrigRow.DeleteAll();
        AskRow.DeleteAll();
    end;

    // HIGH 1: the host's code sets Seq descending (the view's own order) on the part's Rec, row 5 of rows 1 to 7.
    [Test]
    procedure OpenEdit_CodeViewListPart_HostSetsSecondKeyDesc_GetRow5()
    var
        Walker: Codeunit "NB534M Walker";
        Host: TestPage "NB534S Code View List Host";
    begin
        Observer.Start();
        Observer.Expect('open', '5|K;O5;P5;P5;P4;P3;P2;P1;P5;P6;P7;');
        Observer.Expect('close', 'P5;');
        InitializeOrder(7, 5, 2, false);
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

    // HIGH 1: the host's code sets Seq ascending on the part's Rec, row 5 of rows 1 to 7.
    [Test]
    procedure OpenEdit_CodeViewListPart_HostSetsSecondKeyAsc_GetRow5()
    var
        Walker: Codeunit "NB534M Walker";
        Host: TestPage "NB534S Code View List Host";
    begin
        Observer.Start();
        Observer.Expect('open', '7|K;O5;P7;P6;P5;P4;P3;P2;P1;P7;');
        Observer.Expect('close', '');
        InitializeOrder(7, 5, 1, false);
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

    // HIGH 1: the host's code sets the primary key descending on the part's Rec, row 5 of rows 1 to 7.
    [Test]
    procedure OpenEdit_CodeViewListPart_HostSetsPrimaryKeyDesc_GetRow5()
    var
        Walker: Codeunit "NB534M Walker";
        Host: TestPage "NB534S Code View List Host";
    begin
        Observer.Start();
        Observer.Expect('open', '7|K;O5;P7;P6;P5;P4;P3;P2;P1;P7;');
        Observer.Expect('close', '');
        InitializeOrder(7, 5, 4, false);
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

    // HIGH 2: a value typed into the Note of a host that declares OnModifyRecord, then Close.
    [Test]
    procedure OpenEdit_ModifyRecordHost_SetValue_ThenClose()
    var
        Walker: Codeunit "NB534A Walker";
        Host: TestPage "NB534S Modify Host";
    begin
        Observer.Start();
        Observer.Expect('open', '2|O2;P2;P3;P4;P5;P6;P7;P8;P9;P10;P11;P12;P13;P14;P15;P16;P17;P18;P19;P20;P21;P2;P1;');
        Observer.Expect('setvalue', '2|');
        Observer.Expect('close', 'M;');
        InitializeWrite(0);
        Host.OpenEdit();
        Host.Close();
        Walker.Take();
        Host.OpenEdit();
        Observer.Observe('open', Host.Lines."No.".Value() + '|' + Walker.Take());
        Host.Note.SetValue('X');
        Observer.Observe('setvalue', Host.Lines."No.".Value() + '|' + Walker.Take());
        Host.Close();
        Observer.Observe('close', Walker.Take());
        Cleanup();
        Observer.Finish();
    end;

    // HIGH 2: a value typed into the Note of a host whose table runs OnModify, then Close.
    [Test]
    procedure OpenEdit_TableOnModifyHost_SetValue_ThenClose()
    var
        Walker: Codeunit "NB534A Walker";
        Host: TestPage "NB534S Trig Host";
    begin
        Observer.Start();
        Observer.Expect('open', '2|O2;P2;P3;P4;P5;P6;P7;P8;P9;P10;P11;P12;P13;P14;P15;P16;P17;P18;P19;P20;P21;P2;P1;');
        Observer.Expect('setvalue', '2|');
        Observer.Expect('close', 'T;');
        InitializeWrite(0);
        Host.OpenEdit();
        Host.Close();
        Walker.Take();
        Host.OpenEdit();
        Observer.Observe('open', Host.Lines."No.".Value() + '|' + Walker.Take());
        Host.Note.SetValue('X');
        Observer.Observe('setvalue', Host.Lines."No.".Value() + '|' + Walker.Take());
        Host.Close();
        Observer.Observe('close', Walker.Take());
        Cleanup();
        Observer.Finish();
    end;

    // HIGH 2: a value typed into the host's Note, the source of the part's SubPageLink, then Close.
    [Test]
    procedure OpenEdit_LinkSourceHost_SetValue_ThenClose()
    var
        Walker: Codeunit "NB534A Walker";
        Host: TestPage "NB534S Link Host";
    begin
        Observer.Start();
        Observer.Expect('open', '1|O2;P1;P2;P3;P4;P5;P6;P7;P8;P9;P10;P11;P12;P13;P14;P15;P16;P17;P18;P19;P20;P1;');
        Observer.Expect('setvalue', '|');
        Observer.Expect('close', '');
        InitializeWrite(0);
        Host.OpenEdit();
        Host.Close();
        Walker.Take();
        Host.OpenEdit();
        Observer.Observe('open', Host.Lines."No.".Value() + '|' + Walker.Take());
        Host.Note.SetValue('X');
        Observer.Observe('setvalue', Host.Lines."No.".Value() + '|' + Walker.Take());
        Host.Close();
        Observer.Observe('close', Walker.Take());
        Cleanup();
        Observer.Finish();
    end;

    // HIGH 3: a ListPart over Seq ascending, row 25 of rows 1 to 30: the part's Last, its First, then Close.
    [Test]
    procedure OpenEdit_ListPart_SecondKeyAsc_Row25_PartLastThenFirst_ThenClose()
    var
        Walker: Codeunit "NB534M Walker";
        Host: TestPage "NB534M List Host";
    begin
        Observer.Start();
        Observer.Expect('open', '25|O25;P25;P25;P26;P27;P28;P29;P30;P25;P24;P23;P22;P21;P20;P19;P18;P17;P16;P15;P14;P13;P12;P11;P10;P9;P8;P7;P6;P5;');
        Observer.Expect('last', 'Yes|30|');
        Observer.Expect('first', 'Yes|1|P5;P4;P3;P2;P1;P1;');
        Observer.Expect('close', '');
        InitializeOrder(30, 25, 1, true);
        Host.OpenEdit();
        Host.Close();
        Walker.Take();
        Host.OpenEdit();
        Observer.Observe('open', Host.Lines."No.".Value() + '|' + Walker.Take());
        Observer.Observe('last', Format(Host.Lines.Last()) + '|' + Host.Lines."No.".Value() + '|' + Walker.Take());
        Observer.Observe('first', Format(Host.Lines.First()) + '|' + Host.Lines."No.".Value() + '|' + Walker.Take());
        Host.Close();
        Observer.Observe('close', Walker.Take());
        Cleanup();
        Observer.Finish();
    end;

    // HIGH 3: the host's Next to row B on a host that asks the part's Update(false), the part over Seq ascending on row 2 of
    // rows 1 to 30, then Close.
    [Test]
    procedure OpenEdit_ListPart_UpdateFalse_SecondKeyAsc_HostNext_ThenClose()
    var
        Walker: Codeunit "NB534C Walker";
        Host: TestPage "NB534C List Ask Host";
    begin
        Observer.Start();
        Observer.Expect('open', '2|O2;U(G);P2;P2;P3;P4;P5;P6;P7;P8;P9;P10;P11;P12;P13;P14;P15;P16;P17;P18;P19;P20;P21;P2;P1;P2;P2;P3;P4;P5;P6;P7;P8;P9;P10;P11;P12;P13;P14;P15;P16;P17;P18;P19;P20;P21;P2;P1;');
        Observer.Expect('hostnext', 'Yes|1|U(G);P1;P2;P3;P4;P5;P6;P7;P8;P9;P10;P11;P12;P13;P14;P15;P16;P17;P18;P19;P20;P1;');
        Observer.Expect('close', '');
        InitializeAsk(30, 2, 1, 1);
        Host.OpenEdit();
        Host.Close();
        Walker.Take();
        Host.OpenEdit();
        Observer.Observe('open', Host.Lines."No.".Value() + '|' + Walker.Take());
        Observer.Observe('hostnext', Format(Host.Next()) + '|' + Host.Lines."No.".Value() + '|' + Walker.Take());
        Host.Close();
        Observer.Observe('close', Walker.Take());
        Cleanup();
        Observer.Finish();
    end;

    // HIGH 4: the host's OnAfterGetRecord asks the part's Update(false) twice at the open, then Close.
    [Test]
    procedure OpenEdit_TwiceAskHost_ThenClose()
    var
        Walker: Codeunit "NB534A Walker";
        Host: TestPage "NB534S Twice Ask Host";
    begin
        Observer.Start();
        Observer.Expect('open', '2|O2;U(G);U(H);P2;P3;P4;P5;P6;P7;P8;P9;P10;P11;P12;P13;P14;P15;P16;P17;P18;P19;P20;P21;P2;P1;');
        Observer.Expect('close', 'P2;');
        InitializeWrite(1);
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

    // Round 7, HIGH 5: three parts on a ListPlus host, each on row 2: the host's Next, then Close.
    [Test]
    procedure OpenEdit_ThreeParts_NoAsk_HostNext_ThenClose()
    var
        Walker: Codeunit "NB534A Walker";
        Host: TestPage "NB534S Three Part Host";
    begin
        Observer.Start();
        Observer.Expect('open', '2/2/2|O2;R2;T2;P2;P3;P4;P5;P6;P7;P8;P9;P10;P11;P12;P13;P14;P15;P16;P17;P18;P19;P20;P21;P2;P1;Q2;Q3;Q4;Q5;Q6;Q7;Q8;Q9;Q10;Q11;Q12;Q13;Q14;Q15;Q16;Q17;Q18;Q19;Q20;Q21;Q2;Q1;S2;S3;S4;S5;S6;S7;S8;S9;S10;S11;S12;S13;S14;S15;S16;S17;S18;S19;S20;S21;S2;S1;');
        Observer.Expect('next', 'Yes|B|2|');
        Observer.Expect('close', 'S2;Q2;P2;');
        InitializeHostRows();
        Host.OpenEdit();
        Host.Close();
        Walker.Take();
        Host.OpenEdit();
        Observer.Observe('open', Host.Lines."No.".Value() + '/' + Host.Lines2."No.".Value() + '/' + Host.Lines3."No.".Value() + '|' + Walker.Take());
        Observer.Observe('next', Format(Host.Next()) + '|' + Host.Code.Value() + '|' + Host.Lines."No.".Value() + '|' + Walker.Take());
        Host.Close();
        Observer.Observe('close', Walker.Take());
        Cleanup();
        Observer.Finish();
    end;

    // Round 7, HIGH 5: two parts on a Card host, each on row 2: the host's Next, then Close.
    [Test]
    procedure OpenEdit_CardHost_TwoParts_NoAsk_HostNext_ThenClose()
    var
        Walker: Codeunit "NB534A Walker";
        Host: TestPage "NB534S Two Part Card Host";
    begin
        Observer.Start();
        Observer.Expect('open', '2/2|O2;R2;P2;P3;P4;P5;P6;P7;P8;P9;P10;P11;P12;P13;P14;P15;P16;P17;P18;P19;P20;P21;P2;P1;Q2;Q3;Q4;Q5;Q6;Q7;Q8;Q9;Q10;Q11;Q12;Q13;Q14;Q15;Q16;Q17;Q18;Q19;Q20;Q21;Q2;Q1;');
        Observer.Expect('next', 'Yes|B|2|');
        Observer.Expect('close', 'Q2;P2;');
        InitializeHostRows();
        Host.OpenEdit();
        Host.Close();
        Walker.Take();
        Host.OpenEdit();
        Observer.Observe('open', Host.Lines."No.".Value() + '/' + Host.Lines2."No.".Value() + '|' + Walker.Take());
        Observer.Observe('next', Format(Host.Next()) + '|' + Host.Code.Value() + '|' + Host.Lines."No.".Value() + '|' + Walker.Take());
        Host.Close();
        Observer.Observe('close', Walker.Take());
        Cleanup();
        Observer.Finish();
    end;
}
