// The shapes of review round 8 of runner PR 10543 (corpus probe PR 2186, pages/parts/PartOpenMovedRec*.al) that keep main's
// answer, and the one-fact-away neighbors of the cells the head serves: no probe measured them, so the head reads them as main
// and refuses nothing. Each test expects main's values (the head's, the same) or, where a differences.tsv entry names a probe
// cell, BC's. Fixtures of its own on the tables and the walkers of the other files of this app.

// ---- The order the host's code sets on the part's Rec before it opens (HIGH 1).

// A ListPart without SourceTableView whose OnOpenPage fills rows 1 to Rows and gets row Target; the host's code sets an order.
page 70700 "NB534E Code Part"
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

    procedure SetOrder()
    begin
        Walker.Add('K');
        Walker.ApplyOrder(Rec);
    end;
}

// Part 70700 as a CardPart.
page 70701 "NB534E Code Card Part"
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

    procedure SetOrder()
    begin
        Walker.Add('K');
        Walker.ApplyOrder(Rec);
    end;
}

// A stored part over the lines of A, linked by Code, whose OnOpenPage gets line 12; the host's code sets its order descending.
page 70702 "NB534E Code Linked Part"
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
                field("No."; Rec."No.") { ApplicationArea = All; }
            }
        }
    }

    trigger OnOpenPage()
    begin
        Rec.Get('A', 12);
        Walker.Add('O12');
    end;

    trigger OnAfterGetRecord()
    begin
        Walker.Add('P' + Format(Rec."No."));
    end;

    var
        Walker: Codeunit "NB534A Walker";

    procedure SetOrder()
    begin
        Walker.Add('K');
        Rec.Ascending(false);
    end;
}

// A ListPlus host of part 70700 whose OnOpenPage sets the part's order.
page 70703 "NB534E Code Host"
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
            part(Lines; "NB534E Code Part") { ApplicationArea = All; }
        }
    }

    trigger OnOpenPage()
    begin
        CurrPage.Lines.Page.SetOrder();
    end;
}

// A ListPlus host of part 70701.
page 70704 "NB534E Code Card Host"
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
            part(Lines; "NB534E Code Card Part") { ApplicationArea = All; }
        }
    }

    trigger OnOpenPage()
    begin
        CurrPage.Lines.Page.SetOrder();
    end;
}

// A Card host of part 70700.
page 70705 "NB534E Code Card Page Host"
{
    PageType = Card;
    SourceTable = "NB534M Host Row";
    InsertAllowed = false;
    DeleteAllowed = false;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            field(Code; Rec.Code) { ApplicationArea = All; }
            part(Lines; "NB534E Code Part") { ApplicationArea = All; }
        }
    }

    trigger OnOpenPage()
    begin
        CurrPage.Lines.Page.SetOrder();
    end;
}

// A ListPlus host of part 70702 linked by Code.
page 70706 "NB534E Code Linked Host"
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
            part(Lines; "NB534E Code Linked Part") { ApplicationArea = All; SubPageLink = Code = field(Code); }
        }
    }

    trigger OnOpenPage()
    begin
        CurrPage.Lines.Page.SetOrder();
    end;
}

// ---- Sets of parts (HIGH 5).

// A Card host of parts 70660, 70663 and 70696.
page 70707 "NB534E Three Part Card Host"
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
            part(Lines3; "NB534S Third Part") { ApplicationArea = All; }
        }
    }
}

// A ListPlus host of parts 70660 and 70663 whose OnAfterGetRecord asks Update(true) of the first and Update(false) of the second.
page 70708 "NB534E TF Ask Host"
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
        CurrPage.Lines.Page.AskTrue('G');
        CurrPage.Lines2.Page.Ask('H');
    end;
}

// A Card host of a ListPart (70660) and a CardPart (70661).
page 70709 "NB534E Card Mixed Host"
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
            part(Lines2; "NB534A Card Part") { ApplicationArea = All; }
        }
    }
}

// ---- Actions (HIGH 4).

// A ListPlus host of a CardPart (70661) with a custom action.
page 70710 "NB534E Card Part Action Host"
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

// A ListPlus host of two parts (70660 and 70663) with a custom action.
page 70711 "NB534E Two Part Action Host"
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

// A Card host of part 70660 with a custom action.
page 70712 "NB534E Card Page Action Host"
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

// A ListPart over rows 1 to Rows with a custom action of its own, a field without OnValidate and three fields whose OnValidate
// hold nothing, Update(false) and a log entry.
page 70713 "NB534E Validate Part"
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
                field(Note4; Rec.Note4)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                    end;
                }
                field(Note2; Rec.Note2)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        CurrPage.Update(false);
                    end;
                }
                field(Note3; Rec.Note3)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        Walker.Add('V');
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
        Walker: Codeunit "NB534A Walker";
}

// A ListPlus host of part 70713.
page 70714 "NB534E Validate Host"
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
            part(Lines; "NB534E Validate Part") { ApplicationArea = All; }
        }
    }
}

// A Card host of part 70713.
page 70715 "NB534E Validate Card Page Host"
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
            field(Upd; Rec.Upd)
            {
                ApplicationArea = All;

                trigger OnValidate()
                begin
                    CurrPage.Update(false);
                end;
            }
            part(Lines; "NB534E Validate Part") { ApplicationArea = All; }
        }
    }
}

// A ListPlus host of part 70660 (no OnValidate Update beyond the fields below) with host fields whose OnValidate hold
// CurrPage.Update(false) and CurrPage.Update(true).
page 70716 "NB534E Update Host"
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
            field(Upd; Rec.Upd)
            {
                ApplicationArea = All;

                trigger OnValidate()
                begin
                    CurrPage.Update(true);
                end;
            }
            part(Lines; "NB534A List Part") { ApplicationArea = All; }
        }
    }
}

// A ListPlus host of the part with an action (70713).
page 70717 "NB534E Part Action Host"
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
            part(Lines; "NB534E Validate Part") { ApplicationArea = All; }
        }
    }
}

// ---- The stored linked part on a host that asks (HIGH 4).

// A ListPlus host of part 70664 linked by Code that asks the part's Update(false).
page 70718 "NB534E Linked Ask List Host"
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
            part(Lines; "NB534A Linked Part") { ApplicationArea = All; SubPageLink = Code = field(Code); }
        }
    }

    trigger OnAfterGetRecord()
    begin
        CurrPage.Lines.Page.Ask('G');
    end;
}

// A ListPlus host of part 70664 linked by Code that asks nothing.
page 70719 "NB534E Linked List Host"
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
            part(Lines; "NB534A Linked Part") { ApplicationArea = All; SubPageLink = Code = field(Code); }
        }
    }
}

codeunit 70700 "NB534E Round8 Tests"
{
    Subtype = Test;

    var
        Observer: Codeunit "NB534L Check";

    // The order tests: host row A; the walker's rows, target and order; an empty log.
    local procedure InitM(Rows: Integer; Target: Integer; OrderKind: Integer)
    var
        HostRow: Record "NB534M Host Row";
        Walker: Codeunit "NB534M Walker";
    begin
        HostRow.DeleteAll();
        HostRow.Code := 'A';
        HostRow.Insert();
        Walker.Setup(Rows, Target, OrderKind, false);
        Walker.Take();
    end;

    // Host rows A, B and C; lines 11 to 15 of A and 21 to 25 of B; the parts' setup; an empty log.
    local procedure InitA(Rows: Integer; Target: Integer; AskKind: Integer)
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

    local procedure Cleanup()
    var
        HostRow: Record "NB534A Host Row";
        Line: Record "NB534A Line";
        MHostRow: Record "NB534M Host Row";
    begin
        HostRow.DeleteAll();
        Line.DeleteAll();
        MHostRow.DeleteAll();
    end;

    // HIGH 1, cell A1: the host sets Seq descending on a ListPart without SourceTableView, row 5 of rows 1 to 7.
    [Test]
    procedure OpenEdit_CodeHost_NoView_SeqDesc()
    var
        Walker: Codeunit "NB534M Walker";
        Host: TestPage "NB534E Code Host";
    begin
        Observer.Start();
        Observer.Expect('open', '5|K;O5;P5;P6;P7;P5;P4;P3;P2;P1;');
        Observer.Expect('close', 'P5;');
        InitM(7, 5, 2);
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

    // HIGH 1, cell A4b: the host sets the primary key descending, no SourceTableView.
    [Test]
    procedure OpenEdit_CodeHost_NoView_PkDesc()
    var
        Walker: Codeunit "NB534M Walker";
        Host: TestPage "NB534E Code Host";
    begin
        Observer.Start();
        Observer.Expect('open', '5|K;O5;P5;P6;P7;P5;P4;P3;P2;P1;');
        Observer.Expect('close', 'P5;');
        InitM(7, 5, 4);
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

    // HIGH 1, cell A8: as the first as a CardPart.
    [Test]
    procedure OpenEdit_CodeCardHost_NoView_SeqDesc()
    var
        Walker: Codeunit "NB534M Walker";
        Host: TestPage "NB534E Code Card Host";
    begin
        Observer.Start();
        Observer.Expect('open', '5|K;O5;P5;');
        Observer.Expect('close', '');
        InitM(7, 5, 2);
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

    // HIGH 1: the host sets Seq ascending (no cell measured an ascending order set by the host): main.
    [Test]
    procedure OpenEdit_CodeHost_NoView_SeqAsc()
    var
        Walker: Codeunit "NB534M Walker";
        Host: TestPage "NB534E Code Host";
    begin
        Observer.Start();
        Observer.Expect('open', '1|K;O5;P1;P2;P3;P4;P5;P6;P7;P1;');
        Observer.Expect('close', '');
        InitM(7, 5, 1);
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

    // HIGH 1: the host is a Card page (the cells measured ListPlus hosts): main.
    [Test]
    procedure OpenEdit_CodeCardPageHost_NoView_SeqDesc()
    var
        Walker: Codeunit "NB534M Walker";
        Host: TestPage "NB534E Code Card Page Host";
    begin
        Observer.Start();
        Observer.Expect('open', '7|K;O5;P7;P6;P5;P4;P3;P2;P1;P7;');
        Observer.Expect('close', '');
        InitM(7, 5, 2);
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

    // HIGH 1: the host is opened with OpenView (the cells measured OpenEdit): main.
    [Test]
    procedure OpenView_CodeHost_NoView_SeqDesc()
    var
        Walker: Codeunit "NB534M Walker";
        Host: TestPage "NB534E Code Host";
    begin
        Observer.Start();
        Observer.Expect('open', '7|K;O5;P7;P6;P5;P4;P3;P2;P1;P7;');
        Observer.Expect('close', '');
        InitM(7, 5, 2);
        Host.OpenView();
        Host.Close();
        Walker.Take();
        Host.OpenView();
        Observer.Observe('open', Host.Lines."No.".Value() + '|' + Walker.Take());
        Host.Close();
        Observer.Observe('close', Walker.Take());
        Cleanup();
        Observer.Finish();
    end;

    // HIGH 1: the part is stored and linked by Code (the cells measured temporary parts without a link): main.
    [Test]
    procedure OpenEdit_CodeLinkedHost_SeqDesc()
    var
        Walker: Codeunit "NB534A Walker";
        Host: TestPage "NB534E Code Linked Host";
    begin
        Observer.Start();
        Observer.Expect('open', '15|K;O12;P15;P14;P13;P12;P11;P15;');
        Observer.Expect('close', '');
        InitA(30, 2, 0);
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

    // HIGH 5: three ListParts on a Card page (probe PR 2186 measured two on Card, three on ListPlus): the host's Next, then Close.
    [Test]
    procedure OpenEdit_ThreePartCardHost_NoAsk_HostNext_ThenClose()
    var
        Walker: Codeunit "NB534A Walker";
        Host: TestPage "NB534E Three Part Card Host";
    begin
        Observer.Start();
        Observer.Expect('open', '2/2/2|O2;R2;T2;P2;P3;P4;P5;P6;P7;P8;P9;P10;P11;P12;P13;P14;P15;P16;P17;P18;P19;P20;P21;P2;P1;Q2;Q3;Q4;Q5;Q6;Q7;Q8;Q9;Q10;Q11;Q12;Q13;Q14;Q15;Q16;Q17;Q18;Q19;Q20;Q21;Q2;Q1;S2;S3;S4;S5;S6;S7;S8;S9;S10;S11;S12;S13;S14;S15;S16;S17;S18;S19;S20;S21;S2;S1;');
        Observer.Expect('next', 'Yes|B|2|');
        Observer.Expect('close', '');
        InitA(30, 2, 0);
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

    // HIGH 5: two ListParts whose Update the host asks as true, then false (probe PR 2186 measured false/false, true/true and false/true): the host's Next, then Close.
    [Test]
    procedure OpenEdit_TFAskHost_HostNext_ThenClose()
    var
        Walker: Codeunit "NB534A Walker";
        Host: TestPage "NB534E TF Ask Host";
    begin
        Observer.Start();
        Observer.Expect('open', '2/2|O2;R2;U(G);U(H);P2;P3;P4;P5;P6;P7;P8;P9;P10;P11;P12;P13;P14;P15;P16;P17;P18;P19;P20;P21;P2;P1;Q2;Q3;Q4;Q5;Q6;Q7;Q8;Q9;Q10;Q11;Q12;Q13;Q14;Q15;Q16;Q17;Q18;Q19;Q20;Q21;Q2;Q1;');
        Observer.Expect('next', 'Yes|B|1|U(G);U(H);P1;P2;P3;P4;P5;P6;P7;P8;P9;P10;P11;P12;P13;P14;P15;P16;P17;P18;P19;P20;P1;Q1;Q2;Q3;Q4;Q5;Q6;Q7;Q8;Q9;Q10;Q11;Q12;Q13;Q14;Q15;Q16;Q17;Q18;Q19;Q20;Q1;');
        Observer.Expect('close', '');
        InitA(30, 2, 1);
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

    // HIGH 5: a ListPart and a CardPart on a Card page (probe PR 2186 measured that pair on ListPlus only): the host's Next, then Close.
    [Test]
    procedure OpenEdit_CardPageMixedHost_NoAsk_HostNext_ThenClose()
    var
        Walker: Codeunit "NB534A Walker";
        Host: TestPage "NB534E Card Mixed Host";
    begin
        Observer.Start();
        Observer.Expect('open', '2/2|O2;O2;P2;P3;P4;P5;P6;P7;P8;P9;P10;P11;P12;P13;P14;P15;P16;P17;P18;P19;P20;P21;P2;P1;P2;');
        Observer.Expect('next', 'Yes|B|2|');
        Observer.Expect('close', '');
        InitA(30, 2, 0);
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

    // HIGH 5: two ListParts, the first part's Next, then the host's Next, then Close (probe PR 2186 measured the host's Next alone).
    [Test]
    procedure OpenEdit_TwoParts_PartNextThenHostNext_ThenClose()
    var
        Walker: Codeunit "NB534A Walker";
        Host: TestPage "NB534A Two Part Host";
    begin
        Observer.Start();
        Observer.Expect('open', '2/2|O2;R2;P2;P3;P4;P5;P6;P7;P8;P9;P10;P11;P12;P13;P14;P15;P16;P17;P18;P19;P20;P21;P2;P1;Q2;Q3;Q4;Q5;Q6;Q7;Q8;Q9;Q10;Q11;Q12;Q13;Q14;Q15;Q16;Q17;Q18;Q19;Q20;Q21;Q2;Q1;');
        Observer.Expect('partnext', 'Yes|3|');
        Observer.Expect('next', 'Yes|B|3|');
        Observer.Expect('close', '');
        InitA(30, 2, 0);
        Host.OpenEdit();
        Host.Close();
        Walker.Take();
        Host.OpenEdit();
        Observer.Observe('open', Host.Lines."No.".Value() + '/' + Host.Lines2."No.".Value() + '|' + Walker.Take());
        Observer.Observe('partnext', Format(Host.Lines.Next()) + '|' + Host.Lines."No.".Value() + '|' + Walker.Take());
        Observer.Observe('next', Format(Host.Next()) + '|' + Host.Code.Value() + '|' + Host.Lines."No.".Value() + '|' + Walker.Take());
        Host.Close();
        Observer.Observe('close', Walker.Take());
        Cleanup();
        Observer.Finish();
    end;

    // HIGH 4: the host's custom action on a ListPlus host of a CardPart (probe PR 2186 measured a ListPart).
    [Test]
    procedure OpenEdit_CardPartHost_HostAction_ThenClose()
    var
        Walker: Codeunit "NB534A Walker";
        Host: TestPage "NB534E Card Part Action Host";
    begin
        Observer.Start();
        Observer.Expect('open', '2|O2;P2;');
        Observer.Expect('action', '1|A;P1;');
        Observer.Expect('close', '');
        InitA(30, 2, 0);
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

    // HIGH 4: the host's custom action with two parts (probe PR 2186 measured one).
    [Test]
    procedure OpenEdit_TwoPartHost_HostAction_ThenClose()
    var
        Walker: Codeunit "NB534A Walker";
        Host: TestPage "NB534E Two Part Action Host";
    begin
        Observer.Start();
        Observer.Expect('open', '2/2|O2;R2;P2;P3;P4;P5;P6;P7;P8;P9;P10;P11;P12;P13;P14;P15;P16;P17;P18;P19;P20;P21;P2;P1;Q2;Q3;Q4;Q5;Q6;Q7;Q8;Q9;Q10;Q11;Q12;Q13;Q14;Q15;Q16;Q17;Q18;Q19;Q20;Q21;Q2;Q1;');
        Observer.Expect('action', '1|A;P1;P2;P3;P4;P5;P6;P7;P8;P9;P10;P11;P12;P13;P14;P15;P16;P17;P18;P19;P20;P1;Q1;Q2;Q3;Q4;Q5;Q6;Q7;Q8;Q9;Q10;Q11;Q12;Q13;Q14;Q15;Q16;Q17;Q18;Q19;Q20;Q1;');
        Observer.Expect('close', '');
        InitA(30, 2, 0);
        Host.OpenEdit();
        Host.Close();
        Walker.Take();
        Host.OpenEdit();
        Observer.Observe('open', Host.Lines."No.".Value() + '/' + Host.Lines2."No.".Value() + '|' + Walker.Take());
        Host.Ping.Invoke();
        Observer.Observe('action', Host.Lines."No.".Value() + '|' + Walker.Take());
        Host.Close();
        Observer.Observe('close', Walker.Take());
        Cleanup();
        Observer.Finish();
    end;

    // HIGH 4: the host's custom action on a Card page (probe PR 2186 measured a ListPlus host).
    [Test]
    procedure OpenEdit_CardPageHost_HostAction_ThenClose()
    var
        Walker: Codeunit "NB534A Walker";
        Host: TestPage "NB534E Card Page Action Host";
    begin
        Observer.Start();
        Observer.Expect('open', '2|O2;P2;P3;P4;P5;P6;P7;P8;P9;P10;P11;P12;P13;P14;P15;P16;P17;P18;P19;P20;P21;P2;P1;');
        Observer.Expect('action', '1|A;P1;P2;P3;P4;P5;P6;P7;P8;P9;P10;P11;P12;P13;P14;P15;P16;P17;P18;P19;P20;P1;');
        Observer.Expect('close', '');
        InitA(30, 2, 0);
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

    // HIGH 4: the host's Next, then its custom action (probe PR 2186 measured the action as the first call).
    [Test]
    procedure OpenEdit_ListHost_HostNextThenAction_ThenClose()
    var
        Walker: Codeunit "NB534A Walker";
        Host: TestPage "NB534A List Host";
    begin
        Observer.Start();
        Observer.Expect('open', '2|O2;P2;P3;P4;P5;P6;P7;P8;P9;P10;P11;P12;P13;P14;P15;P16;P17;P18;P19;P20;P21;P2;P1;');
        Observer.Expect('next', 'Yes|B|2|');
        Observer.Expect('action', '1|A;P1;P2;P3;P4;P5;P6;P7;P8;P9;P10;P11;P12;P13;P14;P15;P16;P17;P18;P19;P20;P1;');
        Observer.Expect('close', '');
        InitA(30, 2, 0);
        Host.OpenEdit();
        Host.Close();
        Walker.Take();
        Host.OpenEdit();
        Observer.Observe('open', Host.Lines."No.".Value() + '|' + Walker.Take());
        Observer.Observe('next', Format(Host.Next()) + '|' + Host.Code.Value() + '|' + Host.Lines."No.".Value() + '|' + Walker.Take());
        Host.Ping.Invoke();
        Observer.Observe('action', Host.Lines."No.".Value() + '|' + Walker.Take());
        Host.Close();
        Observer.Observe('close', Walker.Take());
        Cleanup();
        Observer.Finish();
    end;

    // HIGH 4: the host's Next, then the part's custom action (probe PR 2186 measured the part's action as the first call).
    [Test]
    procedure OpenEdit_PartActionHost_HostNextThenPartAction_ThenClose()
    var
        Walker: Codeunit "NB534A Walker";
        Host: TestPage "NB534E Part Action Host";
    begin
        Observer.Start();
        Observer.Expect('open', '2|O2;P2;P3;P4;P5;P6;P7;P8;P9;P10;P11;P12;P13;P14;P15;P16;P17;P18;P19;P20;P21;P2;P1;');
        Observer.Expect('next', 'Yes|B|2|');
        Observer.Expect('partaction', '2|P2;B;P2;');
        Observer.Expect('close', '');
        InitA(30, 2, 0);
        Host.OpenEdit();
        Host.Close();
        Walker.Take();
        Host.OpenEdit();
        Observer.Observe('open', Host.Lines."No.".Value() + '|' + Walker.Take());
        Observer.Observe('next', Format(Host.Next()) + '|' + Host.Code.Value() + '|' + Host.Lines."No.".Value() + '|' + Walker.Take());
        Host.Lines.PartPing.Invoke();
        Observer.Observe('partaction', Host.Lines."No.".Value() + '|' + Walker.Take());
        Host.Close();
        Observer.Observe('close', Walker.Take());
        Cleanup();
        Observer.Finish();
    end;

    // HIGH 4: Cancel on a host that has no such action, a CardPart on it (probe PR 2173 measured a ListPart).
    [Test]
    procedure OpenEdit_CardPartHost_HostCancel_ThenClose()
    var
        Walker: Codeunit "NB534A Walker";
        Host: TestPage "NB534A Card Part Host";
    begin
        Observer.Start();
        Observer.Expect('open', '2|O2;P2;');
        Observer.Expect('cancel', 'The built-in action = Cancel is not found on the page.|2|');
        Observer.Expect('close', '');
        InitA(30, 2, 0);
        Host.OpenEdit();
        Host.Close();
        Walker.Take();
        Host.OpenEdit();
        Observer.Observe('open', Host.Lines."No.".Value() + '|' + Walker.Take());
        asserterror Host.Cancel().Invoke();
        Observer.Observe('cancel', GetLastErrorText() + '|' + Host.Lines."No.".Value() + '|' + Walker.Take());
        Host.Close();
        Observer.Observe('close', Walker.Take());
        Cleanup();
        Observer.Finish();
    end;

    // HIGH 4: a value typed into a part field whose OnValidate logs (probe PR 2186 measured an empty OnValidate and Update(false) alone).
    [Test]
    procedure OpenEdit_ValidatePart_PartCodeOnValidate_ThenClose()
    var
        Walker: Codeunit "NB534A Walker";
        Host: TestPage "NB534E Validate Host";
    begin
        Observer.Start();
        Observer.Expect('open', '2|O2;P2;P3;P4;P5;P6;P7;P8;P9;P10;P11;P12;P13;P14;P15;P16;P17;P18;P19;P20;P21;P2;P1;');
        Observer.Expect('setvalue', '2|V;');
        Observer.Expect('close', '');
        InitA(30, 2, 0);
        Host.OpenEdit();
        Host.Close();
        Walker.Take();
        Host.OpenEdit();
        Observer.Observe('open', Host.Lines."No.".Value() + '|' + Walker.Take());
        Host.Lines.Note3.SetValue('X');
        Observer.Observe('setvalue', Host.Lines."No.".Value() + '|' + Walker.Take());
        Host.Close();
        Observer.Observe('close', Walker.Take());
        Cleanup();
        Observer.Finish();
    end;

    // HIGH 4: a value typed into a part field with an empty OnValidate on a Card page host (probe PR 2186 measured a ListPlus host).
    [Test]
    procedure OpenEdit_ValidateCardPageHost_PartEmptyOnValidate_ThenClose()
    var
        Walker: Codeunit "NB534A Walker";
        Host: TestPage "NB534E Validate Card Page Host";
    begin
        Observer.Start();
        Observer.Expect('open', '2|O2;P2;P3;P4;P5;P6;P7;P8;P9;P10;P11;P12;P13;P14;P15;P16;P17;P18;P19;P20;P21;P2;P1;');
        Observer.Expect('setvalue', '2|');
        Observer.Expect('close', '');
        InitA(30, 2, 0);
        Host.OpenEdit();
        Host.Close();
        Walker.Take();
        Host.OpenEdit();
        Observer.Observe('open', Host.Lines."No.".Value() + '|' + Walker.Take());
        Host.Lines.Note4.SetValue('X');
        Observer.Observe('setvalue', Host.Lines."No.".Value() + '|' + Walker.Take());
        Host.Close();
        Observer.Observe('close', Walker.Take());
        Cleanup();
        Observer.Finish();
    end;

    // HIGH 4: the host's Next, then a value typed into the part field with an empty OnValidate (probe PR 2186 measured it as the first call).
    [Test]
    procedure OpenEdit_ValidateHost_HostNextThenPartEmptyOnValidate_ThenClose()
    var
        Walker: Codeunit "NB534A Walker";
        Host: TestPage "NB534E Validate Host";
    begin
        Observer.Start();
        Observer.Expect('open', '2|O2;P2;P3;P4;P5;P6;P7;P8;P9;P10;P11;P12;P13;P14;P15;P16;P17;P18;P19;P20;P21;P2;P1;');
        Observer.Expect('next', 'Yes|B|2|');
        Observer.Expect('setvalue', '2|');
        Observer.Expect('close', '');
        InitA(30, 2, 0);
        Host.OpenEdit();
        Host.Close();
        Walker.Take();
        Host.OpenEdit();
        Observer.Observe('open', Host.Lines."No.".Value() + '|' + Walker.Take());
        Observer.Observe('next', Format(Host.Next()) + '|' + Host.Code.Value() + '|' + Host.Lines."No.".Value() + '|' + Walker.Take());
        Host.Lines.Note4.SetValue('X');
        Observer.Observe('setvalue', Host.Lines."No.".Value() + '|' + Walker.Take());
        Host.Close();
        Observer.Observe('close', Walker.Take());
        Cleanup();
        Observer.Finish();
    end;

    // HIGH 4: a value typed into a host field whose OnValidate holds CurrPage.Update(false) on a Card page (probe PR 2173 measured a ListPlus host).
    [Test]
    procedure OpenEdit_ValidateCardPageHost_HostUpdateOnValidate_ThenClose()
    var
        Walker: Codeunit "NB534A Walker";
        Host: TestPage "NB534E Validate Card Page Host";
    begin
        Observer.Start();
        Observer.Expect('open', '2|O2;P2;P3;P4;P5;P6;P7;P8;P9;P10;P11;P12;P13;P14;P15;P16;P17;P18;P19;P20;P21;P2;P1;');
        Observer.Expect('setvalue', '1|P1;P2;P3;P4;P5;P6;P7;P8;P9;P10;P11;P12;P13;P14;P15;P16;P17;P18;P19;P20;P1;');
        Observer.Expect('close', '');
        InitA(30, 2, 0);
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

    // HIGH 4: a value typed into a host field whose OnValidate holds CurrPage.Update(true).
    [Test]
    procedure OpenEdit_UpdateHost_HostUpdateTrueOnValidate_ThenClose()
    var
        Walker: Codeunit "NB534A Walker";
        Host: TestPage "NB534E Update Host";
    begin
        Observer.Start();
        Observer.Expect('open', '2|O2;P2;P3;P4;P5;P6;P7;P8;P9;P10;P11;P12;P13;P14;P15;P16;P17;P18;P19;P20;P21;P2;P1;');
        Observer.Expect('setvalue', '1|P1;P2;P3;P4;P5;P6;P7;P8;P9;P10;P11;P12;P13;P14;P15;P16;P17;P18;P19;P20;P1;');
        Observer.Expect('close', '');
        InitA(30, 2, 0);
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

    // HIGH 4, probe PR 2186 cell E8: the stored linked part (Rec on line 12 of A) on a ListPlus host that asks its Update(false): the host's Next, then its Previous; then Close.
    [Test]
    procedure OpenEdit_LinkedAskListHost_HostNextThenPrevious_ThenClose()
    var
        Walker: Codeunit "NB534A Walker";
        Host: TestPage "NB534E Linked Ask List Host";
    begin
        Observer.Start();
        Observer.Expect('open', '12|O12;U(G);P12;P13;P14;P15;P12;P11;P12;P12;P13;P14;P15;P12;P11;');
        Observer.Expect('hostnext', 'Yes|B|21|U(G);P21;P22;P23;P24;P25;P21;');
        Observer.Expect('hostprevious', 'Yes|A|15|U(G);P15;P14;P13;P12;P11;');
        Observer.Expect('close', 'P15;');
        InitA(30, 2, 1);
        Host.OpenEdit();
        Host.Close();
        Walker.Take();
        Host.OpenEdit();
        Observer.Observe('open', Host.Lines."No.".Value() + '|' + Walker.Take());
        Observer.Observe('hostnext', Format(Host.Next()) + '|' + Host.Code.Value() + '|' + Host.Lines."No.".Value() + '|' + Walker.Take());
        Observer.Observe('hostprevious', Format(Host.Previous()) + '|' + Host.Code.Value() + '|' + Host.Lines."No.".Value() + '|' + Walker.Take());
        Host.Close();
        Observer.Observe('close', Walker.Take());
        Cleanup();
        Observer.Finish();
    end;

    // HIGH 4, probe PR 2186 cell E8: as the last, the host's First in place of its Previous.
    [Test]
    procedure OpenEdit_LinkedAskListHost_HostNextThenFirst_ThenClose()
    var
        Walker: Codeunit "NB534A Walker";
        Host: TestPage "NB534E Linked Ask List Host";
    begin
        Observer.Start();
        Observer.Expect('open', '12|O12;U(G);P12;P13;P14;P15;P12;P11;P12;P12;P13;P14;P15;P12;P11;');
        Observer.Expect('hostnext', 'Yes|B|21|U(G);P21;P22;P23;P24;P25;P21;');
        Observer.Expect('hostfirst', 'Yes|A|15|U(G);P15;P14;P13;P12;P11;');
        Observer.Expect('close', 'P15;');
        InitA(30, 2, 1);
        Host.OpenEdit();
        Host.Close();
        Walker.Take();
        Host.OpenEdit();
        Observer.Observe('open', Host.Lines."No.".Value() + '|' + Walker.Take());
        Observer.Observe('hostnext', Format(Host.Next()) + '|' + Host.Code.Value() + '|' + Host.Lines."No.".Value() + '|' + Walker.Take());
        Observer.Observe('hostfirst', Format(Host.First()) + '|' + Host.Code.Value() + '|' + Host.Lines."No.".Value() + '|' + Walker.Take());
        Host.Close();
        Observer.Observe('close', Walker.Take());
        Cleanup();
        Observer.Finish();
    end;

    // HIGH 4: the stored linked part on a ListPlus host that asks nothing: the host's Next, then its Previous.
    [Test]
    procedure OpenEdit_LinkedListHost_NoAsk_HostNextThenPrevious_ThenClose()
    var
        Walker: Codeunit "NB534A Walker";
        Host: TestPage "NB534E Linked List Host";
    begin
        Observer.Start();
        Observer.Expect('open', '12|O12;P12;P13;P14;P15;P12;P11;');
        Observer.Expect('hostnext', 'Yes|B|21|P21;P22;P23;P24;P25;P21;');
        Observer.Expect('hostprevious', 'Yes|A|11|P11;P12;P13;P14;P15;P11;');
        Observer.Expect('close', '');
        InitA(30, 2, 0);
        Host.OpenEdit();
        Host.Close();
        Walker.Take();
        Host.OpenEdit();
        Observer.Observe('open', Host.Lines."No.".Value() + '|' + Walker.Take());
        Observer.Observe('hostnext', Format(Host.Next()) + '|' + Host.Code.Value() + '|' + Host.Lines."No.".Value() + '|' + Walker.Take());
        Observer.Observe('hostprevious', Format(Host.Previous()) + '|' + Host.Code.Value() + '|' + Host.Lines."No.".Value() + '|' + Walker.Take());
        Host.Close();
        Observer.Observe('close', Walker.Take());
        Cleanup();
        Observer.Finish();
    end;

    // HIGH 4: the stored linked part on a Document host that asks its Update(false) (probe PR 2186 measured a ListPlus host).
    [Test]
    procedure OpenEdit_LinkedAskDocHost_HostNextThenPrevious_ThenClose()
    var
        Walker: Codeunit "NB534A Walker";
        Host: TestPage "NB534A Linked Ask Host";
    begin
        Observer.Start();
        Observer.Expect('open', '12|O12;U(G);P12;P13;P14;P15;P12;P11;P12;P12;P13;P14;P15;P12;P11;');
        Observer.Expect('hostnext', 'Yes|B|21|U(G);P21;P22;P23;P24;P25;P21;');
        Observer.Expect('hostprevious', 'Yes|A|11|U(G);P11;P12;P13;P14;P15;P11;');
        Observer.Expect('close', '');
        InitA(30, 2, 1);
        Host.OpenEdit();
        Host.Close();
        Walker.Take();
        Host.OpenEdit();
        Observer.Observe('open', Host.Lines."No.".Value() + '|' + Walker.Take());
        Observer.Observe('hostnext', Format(Host.Next()) + '|' + Host.Code.Value() + '|' + Host.Lines."No.".Value() + '|' + Walker.Take());
        Observer.Observe('hostprevious', Format(Host.Previous()) + '|' + Host.Code.Value() + '|' + Host.Lines."No.".Value() + '|' + Walker.Take());
        Host.Close();
        Observer.Observe('close', Walker.Take());
        Cleanup();
        Observer.Finish();
    end;

    // HIGH 4: the stored linked part on the asking ListPlus host: the host's Next, Previous and Next again (probe PR 2186 measured two moves).
    [Test]
    procedure OpenEdit_LinkedAskListHost_HostNextPreviousNext_ThenClose()
    var
        Walker: Codeunit "NB534A Walker";
        Host: TestPage "NB534E Linked Ask List Host";
    begin
        Observer.Start();
        Observer.Expect('open', '12|O12;U(G);P12;P13;P14;P15;P12;P11;P12;P12;P13;P14;P15;P12;P11;');
        Observer.Expect('hostnext', 'Yes|B|21|U(G);P21;P22;P23;P24;P25;P21;');
        Observer.Expect('hostprevious', 'Yes|A|15|U(G);P15;P14;P13;P12;P11;');
        Observer.Expect('hostnext2', 'Yes|B|21|U(G);P21;P22;P23;P24;P25;P21;');
        Observer.Expect('close', '');
        InitA(30, 2, 1);
        Host.OpenEdit();
        Host.Close();
        Walker.Take();
        Host.OpenEdit();
        Observer.Observe('open', Host.Lines."No.".Value() + '|' + Walker.Take());
        Observer.Observe('hostnext', Format(Host.Next()) + '|' + Host.Code.Value() + '|' + Host.Lines."No.".Value() + '|' + Walker.Take());
        Observer.Observe('hostprevious', Format(Host.Previous()) + '|' + Host.Code.Value() + '|' + Host.Lines."No.".Value() + '|' + Walker.Take());
        Observer.Observe('hostnext2', Format(Host.Next()) + '|' + Host.Code.Value() + '|' + Host.Lines."No.".Value() + '|' + Walker.Take());
        Host.Close();
        Observer.Observe('close', Walker.Take());
        Cleanup();
        Observer.Finish();
    end;

    // HIGH 4: the stored linked part on the asking ListPlus host: the host's Last, then its Previous.
    [Test]
    procedure OpenEdit_LinkedAskListHost_HostLastThenPrevious_ThenClose()
    var
        Walker: Codeunit "NB534A Walker";
        Host: TestPage "NB534E Linked Ask List Host";
    begin
        Observer.Start();
        Observer.Expect('open', '12|O12;U(G);P12;P13;P14;P15;P12;P11;P12;P12;P13;P14;P15;P12;P11;');
        Observer.Expect('hostlast', 'Yes|C||U(G);');
        Observer.Expect('hostprevious', 'Yes|B|21|U(G);P21;P22;P23;P24;P25;P21;');
        Observer.Expect('close', '');
        InitA(30, 2, 1);
        Host.OpenEdit();
        Host.Close();
        Walker.Take();
        Host.OpenEdit();
        Observer.Observe('open', Host.Lines."No.".Value() + '|' + Walker.Take());
        Observer.Observe('hostlast', Format(Host.Last()) + '|' + Host.Code.Value() + '|' + Host.Lines."No.".Value() + '|' + Walker.Take());
        Observer.Observe('hostprevious', Format(Host.Previous()) + '|' + Host.Code.Value() + '|' + Host.Lines."No.".Value() + '|' + Walker.Take());
        Host.Close();
        Observer.Observe('close', Walker.Take());
        Cleanup();
        Observer.Finish();
    end;
}

// The refused test runs in a codeunit of its own: a refusal makes the tests after it of the same codeunit ran-after-refused-step.
codeunit 70701 "NB534E Round8 Limit Tests"
{
    Subtype = Test;

    var
        Observer: Codeunit "NB534L Check";

    // Host rows A, B and C; the parts' setup; an empty log.
    local procedure InitA(Rows: Integer; Target: Integer; AskKind: Integer)
    var
        HostRow: Record "NB534A Host Row";
        Walker: Codeunit "NB534A Walker";
    begin
        HostRow.DeleteAll();
        HostRow.Code := 'A';
        HostRow.Insert();
        Walker.Setup(Rows, Target, AskKind);
        Walker.Take();
    end;

    local procedure Cleanup()
    var
        HostRow: Record "NB534A Host Row";
    begin
        HostRow.DeleteAll();
    end;

    // HIGH 3: the part left on row 2 of rows 1 to 44 (22 rows unread past its window; probe PR 2186 measured up to 21): its Last, then Close.
    [Test]
    procedure OpenEdit_ListPart_Last_Unread22_ThenClose()
    var
        Walker: Codeunit "NB534A Walker";
        Host: TestPage "NB534A List Host";
    begin
        Observer.Start();
        Observer.Expect('open', '2|O2;P2;P3;P4;P5;P6;P7;P8;P9;P10;P11;P12;P13;P14;P15;P16;P17;P18;P19;P20;P21;P2;P1;');
        Observer.Expect('last', '(not measured)');
        Observer.Expect('close', '(not measured)');
        InitA(44, 2, 0);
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
}
