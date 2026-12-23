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

// ---- Round 8b, HIGH 1: the part's view, its triggers and its OnOpenPage against the order the host's code sets.

// SourceTableView with a where only (the cells measured none, sorting of the primary key ascending and sorting of the second key descending).
page 70720 "NB534E ViewWhere Part"
{
    PageType = ListPart;
    SourceTable = "NB534M Seq Row";
    SourceTableTemporary = true;
    SourceTableView = where(Seq = filter(>0));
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

// SourceTableView sorting(Seq) order(ascending): the second key ascending.
page 70721 "NB534E ViewSeqAsc Part"
{
    PageType = ListPart;
    SourceTable = "NB534M Seq Row";
    SourceTableTemporary = true;
    SourceTableView = sorting(Seq) order(ascending);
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

// SourceTableView sorting("No.") order(descending): the primary key descending.
page 70722 "NB534E ViewPkDesc Part"
{
    PageType = ListPart;
    SourceTable = "NB534M Seq Row";
    SourceTableTemporary = true;
    SourceTableView = sorting("No.") order(descending);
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

// SourceTableView sorting("No.") order(ascending), as a ListPart (the cells measured it with the second key descending set by the host).
page 70723 "NB534E ViewPkAsc Part"
{
    PageType = ListPart;
    SourceTable = "NB534M Seq Row";
    SourceTableTemporary = true;
    SourceTableView = sorting("No.") order(ascending);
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

// SourceTableView sorting(Seq) order(descending), as a ListPart (the cells measured it with the second key descending set by the host).
page 70724 "NB534E ViewSeqDesc Part"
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
                field("No."; Rec."No.") { ApplicationArea = All; Editable = false; }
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

// SourceTableView sorting(Seq) order(descending), as a CardPart (the cells measured no CardPart with that view).
page 70725 "NB534E ViewSeqDesc Card Part"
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
            field("No."; Rec."No.") { ApplicationArea = All; Editable = false; }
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

// A part with OnFindRecord.
page 70726 "NB534E OnFind Part"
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
                field("No."; Rec."No.") { ApplicationArea = All; Editable = false; }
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

    trigger OnFindRecord(Which: Text): Boolean
    begin
        exit(Rec.Find(Which));
    end;

    var
        Walker: Codeunit "NB534M Walker";

    procedure SetOrder()
    begin
        Walker.Add('K');
        Walker.ApplyOrder(Rec);
    end;
}

// A part with OnNextRecord.
page 70727 "NB534E OnNext Part"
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
                field("No."; Rec."No.") { ApplicationArea = All; Editable = false; }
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

    trigger OnNextRecord(Steps: Integer): Integer
    begin
        exit(Rec.Next(Steps));
    end;

    var
        Walker: Codeunit "NB534M Walker";

    procedure SetOrder()
    begin
        Walker.Add('K');
        Walker.ApplyOrder(Rec);
    end;
}

// A part whose OnOpenPage gets row 1 (Rec stays on the first row).
page 70728 "NB534E OpenFirst Part"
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
                field("No."; Rec."No.") { ApplicationArea = All; Editable = false; }
            }
        }
    }

    trigger OnOpenPage()
    begin
        Walker.FillGet(Rec, 1, false);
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

// A part whose OnOpenPage gets row 5 and deletes it (Rec stands on a row no longer there).
page 70729 "NB534E DeleteRow Part"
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
                field("No."; Rec."No.") { ApplicationArea = All; Editable = false; }
            }
        }
    }

    trigger OnOpenPage()
    begin
        Walker.FillGet(Rec, 5, true);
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

// A part that a page extension gives an OnAfterGetCurrRecord.
page 70730 "NB534E Ext Part"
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
                field("No."; Rec."No.") { ApplicationArea = All; Editable = false; }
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

// Page extension of part 70730 that declares OnAfterGetCurrRecord.
pageextension 70731 "NB534E Ext Part Ext" extends "NB534E Ext Part"
{
    trigger OnAfterGetCurrRecord()
    begin
        Walker.Add('C' + Format(Rec."No."));
    end;

    var
        Walker: Codeunit "NB534M Walker";
}

// A ListPlus host of part "NB534E ViewWhere Part" whose OnOpenPage sets the part's order.
page 70740 "NB534E ViewWhere Host"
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
            part(Lines; "NB534E ViewWhere Part") { ApplicationArea = All; }
        }
    }

    trigger OnOpenPage()
    begin
        CurrPage.Lines.Page.SetOrder();
    end;
}

// A ListPlus host of part "NB534E ViewSeqAsc Part" whose OnOpenPage sets the part's order.
page 70741 "NB534E ViewSeqAsc Host"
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
            part(Lines; "NB534E ViewSeqAsc Part") { ApplicationArea = All; }
        }
    }

    trigger OnOpenPage()
    begin
        CurrPage.Lines.Page.SetOrder();
    end;
}

// A ListPlus host of part "NB534E ViewPkDesc Part" whose OnOpenPage sets the part's order.
page 70742 "NB534E ViewPkDesc Host"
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
            part(Lines; "NB534E ViewPkDesc Part") { ApplicationArea = All; }
        }
    }

    trigger OnOpenPage()
    begin
        CurrPage.Lines.Page.SetOrder();
    end;
}

// A ListPlus host of part "NB534E ViewPkAsc Part" whose OnOpenPage sets the part's order.
page 70743 "NB534E ViewPkAsc Host"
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
            part(Lines; "NB534E ViewPkAsc Part") { ApplicationArea = All; }
        }
    }

    trigger OnOpenPage()
    begin
        CurrPage.Lines.Page.SetOrder();
    end;
}

// A ListPlus host of part "NB534E ViewSeqDesc Part" whose OnOpenPage sets the part's order.
page 70744 "NB534E ViewSeqDesc Host"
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
            part(Lines; "NB534E ViewSeqDesc Part") { ApplicationArea = All; }
        }
    }

    trigger OnOpenPage()
    begin
        CurrPage.Lines.Page.SetOrder();
    end;
}

// A ListPlus host of part "NB534E ViewSeqDesc Card Part" whose OnOpenPage sets the part's order.
page 70745 "NB534E ViewSeqDescCard Host"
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
            part(Lines; "NB534E ViewSeqDesc Card Part") { ApplicationArea = All; }
        }
    }

    trigger OnOpenPage()
    begin
        CurrPage.Lines.Page.SetOrder();
    end;
}

// A ListPlus host of part "NB534E OnFind Part" whose OnOpenPage sets the part's order.
page 70746 "NB534E OnFind Host"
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
            part(Lines; "NB534E OnFind Part") { ApplicationArea = All; }
        }
    }

    trigger OnOpenPage()
    begin
        CurrPage.Lines.Page.SetOrder();
    end;
}

// A ListPlus host of part "NB534E OnNext Part" whose OnOpenPage sets the part's order.
page 70747 "NB534E OnNext Host"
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
            part(Lines; "NB534E OnNext Part") { ApplicationArea = All; }
        }
    }

    trigger OnOpenPage()
    begin
        CurrPage.Lines.Page.SetOrder();
    end;
}

// A ListPlus host of part "NB534E OpenFirst Part" whose OnOpenPage sets the part's order.
page 70748 "NB534E OpenFirst Host"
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
            part(Lines; "NB534E OpenFirst Part") { ApplicationArea = All; }
        }
    }

    trigger OnOpenPage()
    begin
        CurrPage.Lines.Page.SetOrder();
    end;
}

// A ListPlus host of part "NB534E DeleteRow Part" whose OnOpenPage sets the part's order.
page 70749 "NB534E DeleteRow Host"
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
            part(Lines; "NB534E DeleteRow Part") { ApplicationArea = All; }
        }
    }

    trigger OnOpenPage()
    begin
        CurrPage.Lines.Page.SetOrder();
    end;
}

// A ListPlus host of part "NB534E Ext Part" whose OnOpenPage sets the part's order.
page 70750 "NB534E Ext Host"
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
            part(Lines; "NB534E Ext Part") { ApplicationArea = All; }
        }
    }

    trigger OnOpenPage()
    begin
        CurrPage.Lines.Page.SetOrder();
    end;
}

// A ListPlus host of part 70700 whose part control has a SubPageView.
page 70751 "NB534E SubView Host"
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
            part(Lines; "NB534E Code Part") { ApplicationArea = All; SubPageView = sorting(Seq); }
        }
    }

    trigger OnOpenPage()
    begin
        CurrPage.Lines.Page.SetOrder();
    end;
}

// ---- Round 8b, HIGH 4: sets of parts.

// A ListPart that logs T and S (the third part of the cells).
page 70760 "NB534E Third Part"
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

    procedure Ask(Who: Text)
    begin
        Walker.Add('U(' + Who + ')');
        if Walker.Asks() then
            CurrPage.Update(false);
    end;
}

// A ListPart that logs W and V (the fourth part of the cells).
page 70761 "NB534E Fourth Part"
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
        Walker.Fill(Rec, 'W');
    end;

    trigger OnAfterGetRecord()
    begin
        Walker.Add('V' + Format(Rec."No."));
    end;

    var
        Walker: Codeunit "NB534A Walker";

    procedure Ask(Who: Text)
    begin
        Walker.Add('U(' + Who + ')');
        if Walker.Asks() then
            CurrPage.Update(false);
    end;
}

// A ListPart with OnAfterGetCurrRecord that logs R, Q and C.
page 70769 "NB534E Curr Part"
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

    trigger OnAfterGetCurrRecord()
    begin
        Walker.Add('C' + Format(Rec."No."));
    end;

    var
        Walker: Codeunit "NB534A Walker";

    procedure Ask(Who: Text)
    begin
        Walker.Add('U(' + Who + ')');
        if Walker.Asks() then
            CurrPage.Update(false);
    end;
}

// A ListPlus host of three ListParts that asks nothing.
page 70762 "NB534E Three Part Host"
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
            part(Lines3; "NB534E Third Part") { ApplicationArea = All; }
        }
    }
}

// A ListPlus host of four ListParts that asks nothing.
page 70763 "NB534E Four Part Host"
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
            part(Lines3; "NB534E Third Part") { ApplicationArea = All; }
            part(Lines4; "NB534E Fourth Part") { ApplicationArea = All; }
        }
    }
}

// A Card host of two ListParts that asks nothing.
page 70764 "NB534E Two Part Card Host"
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

// A Document host of two ListParts that asks nothing.
page 70765 "NB534E Two Part Doc Host"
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
            part(Lines2; "NB534A Second Part") { ApplicationArea = All; }
        }
    }
}

// A Worksheet host of two ListParts that asks both Update(false).
page 70766 "NB534E Two Part Sheet Ask Host"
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
            part(Lines2; "NB534A Second Part") { ApplicationArea = All; }
        }
    }

    trigger OnAfterGetRecord()
    begin
        CurrPage.Lines.Page.Ask('G1');
        CurrPage.Lines2.Page.Ask('G2');
    end;
}

// A ListPlus host of two ListParts whose OnAfterGetRecord asks each part twice.
page 70767 "NB534E Ask Twice Host"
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
        CurrPage.Lines.Page.Ask('G1');
        CurrPage.Lines2.Page.Ask('G2');
        CurrPage.Lines.Page.Ask('G1');
        CurrPage.Lines2.Page.Ask('G2');
    end;
}

// A ListPlus host of a ListPart and a ListPart with OnAfterGetCurrRecord that asks nothing.
page 70770 "NB534E Curr Two Part Host"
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
            part(Lines2; "NB534E Curr Part") { ApplicationArea = All; }
        }
    }
}

// A ListPlus host of a CardPart and then a ListPart, asking both Update(false).
page 70771 "NB534E Card Then List Host"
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
            part(Lines2; "NB534A Second Part") { ApplicationArea = All; }
        }
    }

    trigger OnAfterGetRecord()
    begin
        CurrPage.Lines.Page.Ask('G1');
        CurrPage.Lines2.Page.Ask('G2');
    end;
}

// A ListPlus host of a ListPart and then a stored linked ListPart, asking both Update(false).
page 70772 "NB534E List Then Linked Host"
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
            part(Lines2; "NB534A Linked Part") { ApplicationArea = All; SubPageLink = Code = field(Code); }
        }
    }

    trigger OnAfterGetRecord()
    begin
        CurrPage.Lines.Page.Ask('G1');
        CurrPage.Lines2.Page.Ask('G2');
    end;
}

// A ListPlus host of two stored linked ListParts asking the first Update(false) and the second Update(true).
page 70773 "NB534E Two Linked TF Host"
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
            part(Lines2; "NB534A Linked Part") { ApplicationArea = All; SubPageLink = Code = field(Code); }
        }
    }

    trigger OnAfterGetRecord()
    begin
        CurrPage.Lines.Page.Ask('G1');
        CurrPage.Lines2.Page.AskTrue('G2');
    end;
}

// A ListPlus host of two stored linked ListParts asking both Update(false).
page 70752 "NB534E Two Linked Host"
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
            part(Lines2; "NB534A Linked Part") { ApplicationArea = All; SubPageLink = Code = field(Code); }
        }
    }

    trigger OnAfterGetRecord()
    begin
        CurrPage.Lines.Page.Ask('G1');
        CurrPage.Lines2.Page.Ask('G2');
    end;
}

// ---- Round 8b, HIGH 2: the part's order and position against the actions, writes and Cancel the cells measured.

// A ListPart whose OnOpenPage sets the second key before it fills and gets its row.
page 70774 "NB534E Key Part"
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
        Rec.SetCurrentKey(Seq);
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
}

// A ListPart whose OnOpenPage sets the primary key descending before it fills and gets its row.
page 70776 "NB534E PkDesc Part"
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
        Rec.Ascending(false);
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
}

// A ListPart whose OnOpenPage fills, marks every row, sets MarkedOnly and gets its row.
page 70778 "NB534E Marked Part"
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
        if Rec.FindSet() then
            repeat
                Rec.Mark(true);
            until Rec.Next() = 0;
        Rec.MarkedOnly(true);
        Rec.Get(2);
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
}

// A ListPlus host of part "NB534E Key Part" with a custom action that logs A.
page 70775 "NB534E Key Part Host"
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
            part(Lines; "NB534E Key Part") { ApplicationArea = All; }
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

// A ListPlus host of part "NB534E PkDesc Part" with a custom action that logs A.
page 70777 "NB534E PkDesc Part Host"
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
            part(Lines; "NB534E PkDesc Part") { ApplicationArea = All; }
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

// A ListPlus host of part "NB534E Marked Part" with a custom action that logs A.
page 70779 "NB534E Marked Part Host"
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
            part(Lines; "NB534E Marked Part") { ApplicationArea = All; }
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

// ---- Round 8b, HIGH 3: the bodies of actions (the cells measured a log, and a log then the part's Ask(false)).

// A page whose procedure an action calls.
page 70781 "NB534E Dummy Page"
{
    PageType = Card;
    UsageCategory = None;

    procedure Touch()
    begin
    end;
}

// A ListPlus host of part 70660 with actions of other bodies than the cells'.
page 70780 "NB534E Body Host"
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

    actions
    {
        area(Processing)
        {
            action(UpdateTrue)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    CurrPage.Update(true);
                end;
            }
            action(UpdateFalse)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    CurrPage.Update(false);
                end;
            }
            action(ModifyHost)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Rec.Note := 'X';
                    Rec.Modify();
                end;
            }
            action(Fail)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Error('Fail');
                end;
            }
            action(CloseIt)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    CurrPage.Close();
                end;
            }
            action(MovePart)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    CurrPage.Lines.Page.MoveRec();
                end;
            }
            action(OtherPage)
            {
                ApplicationArea = All;

                trigger OnAction()
                var
                    Other: Page "NB534E Dummy Page";
                begin
                    Other.Touch();
                end;
            }
            action(LogTwice)
            {
                ApplicationArea = All;

                trigger OnAction()
                var
                    Walker: Codeunit "NB534A Walker";
                begin
                    Walker.Add('A');
                    Walker.Add('A');
                end;
            }
            action(AskTrue)
            {
                ApplicationArea = All;

                trigger OnAction()
                var
                    Walker: Codeunit "NB534A Walker";
                begin
                    Walker.Add('A');
                    CurrPage.Lines.Page.AskTrue('Z');
                end;
            }
        }
    }
}

// A ListPart over rows 1 to Rows whose custom action calls CurrPage.Update(true).
page 70782 "NB534E Update Action Part"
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

    actions
    {
        area(Processing)
        {
            action(PartPing)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    CurrPage.Update(true);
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

// A ListPlus host of part 70782.
page 70783 "NB534E Update Action Host"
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
            part(Lines; "NB534E Update Action Part") { ApplicationArea = All; }
        }
    }
}

// ---- Round 8b, MED 2: a part field with an empty OnValidate on other hosts and with two parts.

// A ListPlus host of the validating part and a second ListPart.
page 70785 "NB534E Empty Val Two Host"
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
            part(Lines2; "NB534A Second Part") { ApplicationArea = All; }
        }
    }
}

// A Card host of the validating part.
page 70786 "NB534E Empty Val Card Host"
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
            part(Lines; "NB534E Validate Part") { ApplicationArea = All; }
        }
    }
}

// A Document host of the validating part.
page 70787 "NB534E Empty Val Doc Host"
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
            part(Lines; "NB534E Validate Part") { ApplicationArea = All; }
        }
    }
}

// A Worksheet host of the validating part.
page 70788 "NB534E Empty Val Sheet Host"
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
            part(Lines; "NB534E Validate Part") { ApplicationArea = All; }
        }
    }
}

// A ListPlus host of two parts that set the second key.
page 70753 "NB534E Two Key Host"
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
            part(Lines; "NB534E Key Part") { ApplicationArea = All; }
            part(Lines2; "NB534E Key Part") { ApplicationArea = All; }
        }
    }
}

// ---- Round 8b, MED 3: the Provider cells of probe PR 2186 (PartOpenMovedRecProvider.al), a part with sibling parts that name it their Provider.

// Rows the sibling shows: Note blank on rows 1 and 2, X on rows 3 and 4.
table 70797 "NB534E Dep Row"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; "No."; Integer) { }
        field(2; Note; Text[30]) { }
    }

    keys
    {
        key(PK; "No.") { Clustered = true; }
    }
}

// A ListPart over rows 1 to Rows with an editable Note; its OnOpenPage gets row Target.
page 70790 "NB534E Prov Part"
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
}

// A ListPart over the Dep rows that the part 70790 provides the link of.
page 70791 "NB534E Dep Part"
{
    PageType = ListPart;
    SourceTable = "NB534E Dep Row";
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
                field(Note; Rec.Note) { ApplicationArea = All; }
            }
        }
    }

    trigger OnOpenPage()
    begin
        Walker.Add('DO');
    end;

    trigger OnAfterGetRecord()
    begin
        Walker.Add('D' + Format(Rec."No."));
    end;

    var
        Walker: Codeunit "NB534A Walker";
}

// A host of part 70790 without a sibling (control).
page 70792 "NB534E Prov NoDep Host"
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
            part(Lines; "NB534E Prov Part") { ApplicationArea = All; }
        }
    }
}

// A host of part 70790 with Dep linked on Note through Provider = Lines.
page 70793 "NB534E Prov DepNote Host"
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
            part(Lines; "NB534E Prov Part") { ApplicationArea = All; }
            part(Dep; "NB534E Dep Part") { ApplicationArea = All; SubPageLink = Note = field(Note); Provider = Lines; }
        }
    }
}

// A host of part 70790 with Dep linked on "No." through Provider = Lines.
page 70794 "NB534E Prov DepNo Host"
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
            part(Lines; "NB534E Prov Part") { ApplicationArea = All; }
            part(Dep; "NB534E Dep Part") { ApplicationArea = All; SubPageLink = "No." = field("No."); Provider = Lines; }
        }
    }
}

// A host of part 70790 with Dep linked on Note through Provider = Lines, Visible = false.
page 70795 "NB534E Prov DepHidden Host"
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
            part(Lines; "NB534E Prov Part") { ApplicationArea = All; }
            part(Dep; "NB534E Dep Part") { ApplicationArea = All; SubPageLink = Note = field(Note); Provider = Lines; Visible = false; }
        }
    }
}

// A host of part 70790 with Dep linked on Note through Provider = Lines, Visible = DepVisible (false).
page 70796 "NB534E Prov DepExpr Host"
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
            part(Lines; "NB534E Prov Part") { ApplicationArea = All; }
            part(Dep; "NB534E Dep Part") { ApplicationArea = All; SubPageLink = Note = field(Note); Provider = Lines; Visible = DepVisible; }
        }
    }

    var
        DepVisible: Boolean;
}

// ---- Round 8b, HIGH 5: the stored linked part against the facts of the cell.

// A ListPart over the stored lines whose OnOpenPage gets line 22 of B.
page 70798 "NB534E Linked B Part"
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
        Rec.Get('B', 22);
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
}

// A ListPlus host of part 70798 linked by Code that asks the part's Update(false); its OnOpenPage stands on row B.
page 70799 "NB534E Linked Open B Host"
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
            part(Lines; "NB534E Linked B Part") { ApplicationArea = All; SubPageLink = Code = field(Code); }
        }
    }

    trigger OnOpenPage()
    begin
        Rec.Get('B');
    end;

    trigger OnAfterGetRecord()
    begin
        CurrPage.Lines.Page.Ask('G');
    end;
}

// A ListPart over the stored lines whose OnOpenPage gets line 11 of A.
page 70754 "NB534E Linked First Part"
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
        Rec.Get('A', 11);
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
}

// A ListPlus host of the part opened on line 11 of A, asking its Update(false).
page 70756 "NB534E Linked First Host"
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
            part(Lines; "NB534E Linked First Part") { ApplicationArea = All; SubPageLink = Code = field(Code); }
        }
    }

    trigger OnAfterGetRecord()
    begin
        CurrPage.Lines.Page.Ask('G');
    end;
}

// A ListPart over the stored lines whose OnOpenPage gets line 13 of A.
page 70755 "NB534E Linked Third Part"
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
        Rec.Get('A', 13);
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
}

// A ListPlus host of the part opened on line 13 of A, asking its Update(false).
page 70757 "NB534E Linked Third Host"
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
            part(Lines; "NB534E Linked Third Part") { ApplicationArea = All; SubPageLink = Code = field(Code); }
        }
    }

    trigger OnAfterGetRecord()
    begin
        CurrPage.Lines.Page.Ask('G');
    end;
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

    // As InitA with ALines lines of A (11 up), BLines of B (21 up) and CLines of C (31 up), and the asking walker.
    local procedure InitLinked(ALines: Integer; BLines: Integer; CLines: Integer)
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
        for No := 1 to ALines do begin
            Line.Code := 'A';
            Line."No." := 10 + No;
            Line.Insert();
        end;
        for No := 1 to BLines do begin
            Line.Code := 'B';
            Line."No." := 20 + No;
            Line.Insert();
        end;
        for No := 1 to CLines do begin
            Line.Code := 'C';
            Line."No." := 30 + No;
            Line.Insert();
        end;
        Walker.Setup(30, 2, 1);
        Walker.Take();
    end;

    // As InitA, and the Dep rows 1 and 2 (Note blank) and 3 and 4 (Note X) of the Provider tests.
    local procedure InitDep(Rows: Integer; Target: Integer)
    var
        Dep: Record "NB534E Dep Row";
        No: Integer;
    begin
        InitA(Rows, Target, 0);
        Dep.DeleteAll();
        for No := 1 to 4 do begin
            Dep."No." := No;
            if No > 2 then
                Dep.Note := 'X'
            else
                Dep.Note := '';
            Dep.Insert();
        end;
    end;

    local procedure Cleanup()
    var
        HostRow: Record "NB534A Host Row";
        Line: Record "NB534A Line";
        MHostRow: Record "NB534M Host Row";
        Dep: Record "NB534E Dep Row";
    begin
        HostRow.DeleteAll();
        Line.DeleteAll();
        MHostRow.DeleteAll();
        Dep.DeleteAll();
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
        Observer.Expect('close', 'Q2;P3;');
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
        Observer.Expect('setvalue', '2|P2;P2;P3;P4;P5;P6;P7;P8;P9;P10;P11;P12;P13;P14;P15;P16;P17;P18;P19;P20;P21;P2;P1;');
        Observer.Expect('close', 'P2;');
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

    // HIGH 1: host sets the order (kind 2) before a part where the part's SourceTableView has a where only: main.
    [Test]
    procedure OpenEdit_ViewWhereHost_HostOrderKind2()
    var
        Walker: Codeunit "NB534M Walker";
        Host: TestPage "NB534E ViewWhere Host";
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

    // HIGH 1: host sets the order (kind 2) before a part where the part's SourceTableView is sorting(Seq) order(ascending): main.
    [Test]
    procedure OpenEdit_ViewSeqAscHost_HostOrderKind2()
    var
        Walker: Codeunit "NB534M Walker";
        Host: TestPage "NB534E ViewSeqAsc Host";
    begin
        Observer.Start();
        Observer.Expect('open', '1|K;O5;P1;P2;P3;P4;P5;P6;P7;P1;');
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

    // HIGH 1: host sets the order (kind 2) before a part where the part's SourceTableView is sorting("No.") order(descending): main.
    [Test]
    procedure OpenEdit_ViewPkDescHost_HostOrderKind2()
    var
        Walker: Codeunit "NB534M Walker";
        Host: TestPage "NB534E ViewPkDesc Host";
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

    // HIGH 1: host sets the order (kind 2) before a part where a CardPart with SourceTableView sorting(Seq) order(descending): main.
    [Test]
    procedure OpenEdit_ViewSeqDescCardHost_HostOrderKind2()
    var
        Walker: Codeunit "NB534M Walker";
        Host: TestPage "NB534E ViewSeqDescCard Host";
    begin
        Observer.Start();
        Observer.Expect('open', '7|K;O5;P7;');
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

    // HIGH 1: host sets the order (kind 2) before a part where the part declares OnFindRecord: main.
    [Test]
    procedure OpenEdit_OnFindHost_HostOrderKind2()
    var
        Walker: Codeunit "NB534M Walker";
        Host: TestPage "NB534E OnFind Host";
    begin
        Observer.Start();
        Observer.Expect('open', '5|K;O5;P5;P4;P3;P2;P1;P5;');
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

    // HIGH 1: host sets the order (kind 2) before a part where the part declares OnNextRecord: main.
    [Test]
    procedure OpenEdit_OnNextHost_HostOrderKind2()
    var
        Walker: Codeunit "NB534M Walker";
        Host: TestPage "NB534E OnNext Host";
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

    // HIGH 1: host sets the order (kind 2) before a part where the part's OnOpenPage gets row 1 (Rec stays on the first row): the OnOpenPage starts in the primary key ascending (probe PR 2516).
    [Test]
    procedure OpenEdit_OpenFirstHost_HostOrderKind2()
    var
        Walker: Codeunit "NB534M Walker";
        Host: TestPage "NB534E OpenFirst Host";
    begin
        Observer.Start();
        Observer.Expect('open', '1|K;O1;P1;P2;P3;P4;P5;P6;P7;P1;');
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

    // HIGH 1: host sets the order (kind 2) before a part where the part's OnOpenPage gets row 5 and deletes it: the OnOpenPage starts in the primary key ascending (probe PR 2516).
    [Test]
    procedure OpenEdit_DeleteRowHost_HostOrderKind2()
    var
        Walker: Codeunit "NB534M Walker";
        Host: TestPage "NB534E DeleteRow Host";
    begin
        Observer.Start();
        Observer.Expect('open', '1|K;O5;P1;P2;P3;P4;P6;P7;P1;');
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

    // HIGH 1: host sets the order (kind 2) before a part where a page extension gives the part an OnAfterGetCurrRecord: main.
    [Test]
    procedure OpenEdit_ExtHost_HostOrderKind2()
    var
        Walker: Codeunit "NB534M Walker";
        Host: TestPage "NB534E Ext Host";
    begin
        Observer.Start();
        Observer.Expect('open', '7|K;O5;P7;P6;P5;P4;P3;P2;P1;P7;C7;');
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

    // HIGH 1: host sets the order (kind 4) before a part where the host sets the primary key descending, the part view is sorting("No.") order(ascending): main.
    [Test]
    procedure OpenEdit_ViewPkAscHost_HostOrderKind4()
    var
        Walker: Codeunit "NB534M Walker";
        Host: TestPage "NB534E ViewPkAsc Host";
    begin
        Observer.Start();
        Observer.Expect('open', '1|K;O5;P1;P2;P3;P4;P5;P6;P7;P1;');
        Observer.Expect('close', '');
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

    // HIGH 1: host sets the order (kind 4) before a part where the host sets the primary key descending, the part view is sorting(Seq) order(descending): main.
    [Test]
    procedure OpenEdit_ViewSeqDescHost_HostOrderKind4()
    var
        Walker: Codeunit "NB534M Walker";
        Host: TestPage "NB534E ViewSeqDesc Host";
    begin
        Observer.Start();
        Observer.Expect('open', '7|K;O5;P7;P6;P5;P4;P3;P2;P1;P7;');
        Observer.Expect('close', '');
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

    // HIGH 1: the host sets a third key descending (the cells measured the second key and the primary key): main.
    [Test]
    procedure OpenEdit_CodeHost_ThirdKeyDesc()
    var
        Walker: Codeunit "NB534M Walker";
        Host: TestPage "NB534E Code Host";
    begin
        Observer.Start();
        Observer.Expect('open', '7|K;O5;P7;P6;P5;P4;P3;P2;P1;P7;');
        Observer.Expect('close', '');
        InitM(7, 5, 5);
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

    // HIGH 1: the part control of the host has a SubPageView: main.
    [Test]
    procedure OpenEdit_SubViewHost_SeqDesc()
    var
        Walker: Codeunit "NB534M Walker";
        Host: TestPage "NB534E SubView Host";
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

    // HIGH 2: the host's custom action over a part that left Rec on row 2 with Key (the cells measured the primary key ascending without marks).
    [Test]
    procedure OpenEdit_KeyPartHost_HostAction_ThenClose()
    var
        Walker: Codeunit "NB534A Walker";
        Host: TestPage "NB534E Key Part Host";
    begin
        Observer.Start();
        Observer.Expect('open', '2|O2;P2;P2;P3;P4;P5;P6;P7;P8;P9;P10;P11;P12;P13;P14;P15;P16;P17;P18;P19;P20;P21;P2;P1;');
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

    // HIGH 2: the host's custom action over a part that left Rec on row 2 with PkDesc (the cells measured the primary key ascending without marks).
    [Test]
    procedure OpenEdit_PkDescPartHost_HostAction_ThenClose()
    var
        Walker: Codeunit "NB534A Walker";
        Host: TestPage "NB534E PkDesc Part Host";
    begin
        Observer.Start();
        Observer.Expect('open', '2|O2;P2;P1;P2;P3;P4;P5;P6;P7;P8;P9;P10;P11;P12;P13;P14;P15;P16;P17;P18;P19;P20;P21;P22;');
        Observer.Expect('action', '30|A;P30;P29;P28;P27;P26;P25;P24;P23;P22;P21;P20;P19;P18;P17;P16;P15;P14;P13;P12;P11;P30;');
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

    // HIGH 2: the host's custom action over a part that left Rec on row 2 with Marked (the cells measured the primary key ascending without marks).
    [Test]
    procedure OpenEdit_MarkedPartHost_HostAction_ThenClose()
    var
        Walker: Codeunit "NB534A Walker";
        Host: TestPage "NB534E Marked Part Host";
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

    // HIGH 2: the host's action with the part on row 25 of 60: a cell of probe PR 2239 (PartOpenMovedRecPositions.al OpenEdit_N60R25_HostAction_LogsA).
    [Test]
    procedure OpenEdit_ListHost_Rows60_Row25_HostAction_ThenClose()
    var
        Walker: Codeunit "NB534A Walker";
        Host: TestPage "NB534A List Host";
    begin
        Observer.Start();
        Observer.Expect('open', '25|O25;P25;P26;P27;P28;P29;P30;P31;P32;P33;P34;P35;P36;P37;P38;P39;P40;P41;P42;P43;P44;P25;P24;P23;P22;P21;P20;P19;P18;P17;P16;P15;P14;P13;P12;P11;P10;P9;P8;P7;P6;P5;');
        Observer.Expect('action', '25|P25;A;P25;P26;P27;P28;P29;P30;P31;P32;P33;P34;P35;P36;P37;P38;P39;P40;P41;P42;P43;P44;P25;P24;P23;P22;P21;P20;P19;P18;P17;P16;P15;P14;P13;P12;P11;P10;P9;P8;P7;P6;P5;');
        Observer.Expect('close', 'P25;');
        InitA(60, 25, 0);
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

    // HIGH 2: a value typed into the part field with row 25 of 60 (probe PR 2516: the row and the row count do not change these reads).
    [Test]
    procedure OpenEdit_ValidateHost_Rows60_Row25_PartEmptyOnValidate_ThenClose()
    var
        Walker: Codeunit "NB534A Walker";
        Host: TestPage "NB534E Validate Host";
    begin
        Observer.Start();
        Observer.Expect('open', '25|O25;P25;P26;P27;P28;P29;P30;P31;P32;P33;P34;P35;P36;P37;P38;P39;P40;P41;P42;P43;P44;P25;P24;P23;P22;P21;P20;P19;P18;P17;P16;P15;P14;P13;P12;P11;P10;P9;P8;P7;P6;P5;');
        Observer.Expect('setvalue', '25|P25;');
        Observer.Expect('close', '');
        InitA(60, 25, 0);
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

    // HIGH 2: Cancel with the part on row 25 of 60: the close reads that row, as on row 2 (probe PR 2516).
    [Test]
    procedure OpenEdit_ListHost_Rows60_Row25_HostCancel_ThenClose()
    var
        Walker: Codeunit "NB534A Walker";
        Host: TestPage "NB534A List Host";
    begin
        Observer.Start();
        Observer.Expect('open', '25|O25;P25;P26;P27;P28;P29;P30;P31;P32;P33;P34;P35;P36;P37;P38;P39;P40;P41;P42;P43;P44;P25;P24;P23;P22;P21;P20;P19;P18;P17;P16;P15;P14;P13;P12;P11;P10;P9;P8;P7;P6;P5;');
        Observer.Expect('cancel', 'The built-in action = Cancel is not found on the page.|25|');
        Observer.Expect('close', 'P25;');
        InitA(60, 25, 0);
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

    // HIGH 2: the host's action with the part on row 3 of 30: no cell (the cells measured it on the second of 30, the second of 10, the 25th and the 58th of 60); it reads on the window state as they do.
    [Test]
    procedure OpenEdit_ListHost_Rows30_Row3_HostAction_ThenClose()
    var
        Walker: Codeunit "NB534A Walker";
        Host: TestPage "NB534A List Host";
    begin
        Observer.Start();
        Observer.Expect('open', '3|O3;P3;P4;P5;P6;P7;P8;P9;P10;P11;P12;P13;P14;P15;P16;P17;P18;P19;P20;P21;P22;P3;P2;P1;');
        Observer.Expect('action', '3|P3;A;P3;P4;P5;P6;P7;P8;P9;P10;P11;P12;P13;P14;P15;P16;P17;P18;P19;P20;P21;P22;P3;P2;P1;');
        Observer.Expect('close', 'P3;');
        InitA(30, 3, 0);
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

    // HIGH 2: a value typed into the part field with row 3 of 30 (probe PR 2516: the row and the row count do not change these reads).
    [Test]
    procedure OpenEdit_ValidateHost_Rows30_Row3_PartEmptyOnValidate_ThenClose()
    var
        Walker: Codeunit "NB534A Walker";
        Host: TestPage "NB534E Validate Host";
    begin
        Observer.Start();
        Observer.Expect('open', '3|O3;P3;P4;P5;P6;P7;P8;P9;P10;P11;P12;P13;P14;P15;P16;P17;P18;P19;P20;P21;P22;P3;P2;P1;');
        Observer.Expect('setvalue', '3|P3;');
        Observer.Expect('close', '');
        InitA(30, 3, 0);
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

    // HIGH 2: Cancel with the part on row 3 of 30: main.
    [Test]
    procedure OpenEdit_ListHost_Rows30_Row3_HostCancel_ThenClose()
    var
        Walker: Codeunit "NB534A Walker";
        Host: TestPage "NB534A List Host";
    begin
        Observer.Start();
        Observer.Expect('open', '3|O3;P3;P4;P5;P6;P7;P8;P9;P10;P11;P12;P13;P14;P15;P16;P17;P18;P19;P20;P21;P22;P3;P2;P1;');
        Observer.Expect('cancel', 'The built-in action = Cancel is not found on the page.|3|');
        Observer.Expect('close', 'P3;');
        InitA(30, 3, 0);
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

    // HIGH 2: the host's action with the part on row 2 of 10: a cell of probe PR 2239 (PartOpenMovedRecPositions.al OpenEdit_N10R2_HostAction_LogsA).
    [Test]
    procedure OpenEdit_ListHost_Rows10_Row2_HostAction_ThenClose()
    var
        Walker: Codeunit "NB534A Walker";
        Host: TestPage "NB534A List Host";
    begin
        Observer.Start();
        Observer.Expect('open', '2|O2;P2;P3;P4;P5;P6;P7;P8;P9;P10;P2;P1;');
        Observer.Expect('action', '2|P2;A;P2;P3;P4;P5;P6;P7;P8;P9;P10;P2;P1;');
        Observer.Expect('close', 'P2;');
        InitA(10, 2, 0);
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

    // HIGH 2: a value typed into the part field with row 2 of 10 (probe PR 2516: the row and the row count do not change these reads).
    [Test]
    procedure OpenEdit_ValidateHost_Rows10_Row2_PartEmptyOnValidate_ThenClose()
    var
        Walker: Codeunit "NB534A Walker";
        Host: TestPage "NB534E Validate Host";
    begin
        Observer.Start();
        Observer.Expect('open', '2|O2;P2;P3;P4;P5;P6;P7;P8;P9;P10;P2;P1;');
        Observer.Expect('setvalue', '2|P2;');
        Observer.Expect('close', '');
        InitA(10, 2, 0);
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

    // HIGH 2: Cancel with the part on row 2 of 10: main.
    [Test]
    procedure OpenEdit_ListHost_Rows10_Row2_HostCancel_ThenClose()
    var
        Walker: Codeunit "NB534A Walker";
        Host: TestPage "NB534A List Host";
    begin
        Observer.Start();
        Observer.Expect('open', '2|O2;P2;P3;P4;P5;P6;P7;P8;P9;P10;P2;P1;');
        Observer.Expect('cancel', 'The built-in action = Cancel is not found on the page.|2|');
        Observer.Expect('close', 'P2;');
        InitA(10, 2, 0);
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

    // HIGH 2: Cancel over a part with Key: main.
    [Test]
    procedure OpenEdit_KeyPartHost_HostCancel_ThenClose()
    var
        Walker: Codeunit "NB534A Walker";
        Host: TestPage "NB534E Key Part Host";
    begin
        Observer.Start();
        Observer.Expect('open', '2|O2;P2;P2;P3;P4;P5;P6;P7;P8;P9;P10;P11;P12;P13;P14;P15;P16;P17;P18;P19;P20;P21;P2;P1;');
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

    // HIGH 2: Cancel over a part with PkDesc: main.
    [Test]
    procedure OpenEdit_PkDescPartHost_HostCancel_ThenClose()
    var
        Walker: Codeunit "NB534A Walker";
        Host: TestPage "NB534E PkDesc Part Host";
    begin
        Observer.Start();
        Observer.Expect('open', '2|O2;P2;P1;P2;P3;P4;P5;P6;P7;P8;P9;P10;P11;P12;P13;P14;P15;P16;P17;P18;P19;P20;P21;P22;');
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

    // HIGH 2: Cancel over a part with Marked: main.
    [Test]
    procedure OpenEdit_MarkedPartHost_HostCancel_ThenClose()
    var
        Walker: Codeunit "NB534A Walker";
        Host: TestPage "NB534E Marked Part Host";
    begin
        Observer.Start();
        Observer.Expect('open', '2|O2;P2;P3;P4;P5;P6;P7;P8;P9;P10;P11;P12;P13;P14;P15;P16;P17;P18;P19;P20;P21;P2;P1;');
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

    // HIGH 3: the host's action ModifyHost (the cells measured a body that logs, and one that logs and asks the part's Update(false)): main.
    [Test]
    procedure OpenEdit_BodyHost_ModifyHost_ThenClose()
    var
        Walker: Codeunit "NB534A Walker";
        Host: TestPage "NB534E Body Host";
    begin
        Observer.Start();
        Observer.Expect('open', '2|O2;P2;P3;P4;P5;P6;P7;P8;P9;P10;P11;P12;P13;P14;P15;P16;P17;P18;P19;P20;P21;P2;P1;');
        Observer.Expect('action', '1|P1;P2;P3;P4;P5;P6;P7;P8;P9;P10;P11;P12;P13;P14;P15;P16;P17;P18;P19;P20;P1;');
        Observer.Expect('close', '');
        InitA(30, 2, 0);
        Host.OpenEdit();
        Host.Close();
        Walker.Take();
        Host.OpenEdit();
        Observer.Observe('open', Host.Lines."No.".Value() + '|' + Walker.Take());
        Host.ModifyHost.Invoke();
        Observer.Observe('action', Host.Lines."No.".Value() + '|' + Walker.Take());
        Host.Close();
        Observer.Observe('close', Walker.Take());
        Cleanup();
        Observer.Finish();
    end;

    // HIGH 3: the host's action LogTwice (the cells measured a body that logs, and one that logs and asks the part's Update(false)): main.
    [Test]
    procedure OpenEdit_BodyHost_LogTwice_ThenClose()
    var
        Walker: Codeunit "NB534A Walker";
        Host: TestPage "NB534E Body Host";
    begin
        Observer.Start();
        Observer.Expect('open', '2|O2;P2;P3;P4;P5;P6;P7;P8;P9;P10;P11;P12;P13;P14;P15;P16;P17;P18;P19;P20;P21;P2;P1;');
        Observer.Expect('action', '1|A;A;P1;P2;P3;P4;P5;P6;P7;P8;P9;P10;P11;P12;P13;P14;P15;P16;P17;P18;P19;P20;P1;');
        Observer.Expect('close', '');
        InitA(30, 2, 0);
        Host.OpenEdit();
        Host.Close();
        Walker.Take();
        Host.OpenEdit();
        Observer.Observe('open', Host.Lines."No.".Value() + '|' + Walker.Take());
        Host.LogTwice.Invoke();
        Observer.Observe('action', Host.Lines."No.".Value() + '|' + Walker.Take());
        Host.Close();
        Observer.Observe('close', Walker.Take());
        Cleanup();
        Observer.Finish();
    end;

    // HIGH 3: the host's action AskTrue (the cells measured a body that logs, and one that logs and asks the part's Update(false)): main.
    [Test]
    procedure OpenEdit_BodyHost_AskTrue_ThenClose()
    var
        Walker: Codeunit "NB534A Walker";
        Host: TestPage "NB534E Body Host";
    begin
        Observer.Start();
        Observer.Expect('open', '2|O2;P2;P3;P4;P5;P6;P7;P8;P9;P10;P11;P12;P13;P14;P15;P16;P17;P18;P19;P20;P21;P2;P1;');
        Observer.Expect('action', '1|A;U(Z);P1;P2;P3;P4;P5;P6;P7;P8;P9;P10;P11;P12;P13;P14;P15;P16;P17;P18;P19;P20;P1;');
        Observer.Expect('close', '');
        InitA(30, 2, 1);
        Host.OpenEdit();
        Host.Close();
        Walker.Take();
        Host.OpenEdit();
        Observer.Observe('open', Host.Lines."No.".Value() + '|' + Walker.Take());
        Host.AskTrue.Invoke();
        Observer.Observe('action', Host.Lines."No.".Value() + '|' + Walker.Take());
        Host.Close();
        Observer.Observe('close', Walker.Take());
        Cleanup();
        Observer.Finish();
    end;

    // HIGH 3: the host's action OtherPage (the cells measured a body that logs, and one that logs and asks the part's Update(false)): main.
    [Test]
    procedure OpenEdit_BodyHost_OtherPage_ThenClose()
    var
        Walker: Codeunit "NB534A Walker";
        Host: TestPage "NB534E Body Host";
    begin
        Observer.Start();
        Observer.Expect('open', '2|O2;P2;P3;P4;P5;P6;P7;P8;P9;P10;P11;P12;P13;P14;P15;P16;P17;P18;P19;P20;P21;P2;P1;');
        Observer.Expect('action', '1|P1;P2;P3;P4;P5;P6;P7;P8;P9;P10;P11;P12;P13;P14;P15;P16;P17;P18;P19;P20;P1;');
        Observer.Expect('close', '');
        InitA(30, 2, 0);
        Host.OpenEdit();
        Host.Close();
        Walker.Take();
        Host.OpenEdit();
        Observer.Observe('open', Host.Lines."No.".Value() + '|' + Walker.Take());
        Host.OtherPage.Invoke();
        Observer.Observe('action', Host.Lines."No.".Value() + '|' + Walker.Take());
        Host.Close();
        Observer.Observe('close', Walker.Take());
        Cleanup();
        Observer.Finish();
    end;

    // HIGH 3: the host's action MovePart (the cells measured a body that logs, and one that logs and asks the part's Update(false)): main.
    [Test]
    procedure OpenEdit_BodyHost_MovePart_ThenClose()
    var
        Walker: Codeunit "NB534A Walker";
        Host: TestPage "NB534E Body Host";
    begin
        Observer.Start();
        Observer.Expect('open', '2|O2;P2;P3;P4;P5;P6;P7;P8;P9;P10;P11;P12;P13;P14;P15;P16;P17;P18;P19;P20;P21;P2;P1;');
        Observer.Expect('action', '1|M4;P1;P2;P3;P4;P5;P6;P7;P8;P9;P10;P11;P12;P13;P14;P15;P16;P17;P18;P19;P20;P1;');
        Observer.Expect('close', '');
        InitA(30, 2, 0);
        Host.OpenEdit();
        Host.Close();
        Walker.Take();
        Host.OpenEdit();
        Observer.Observe('open', Host.Lines."No.".Value() + '|' + Walker.Take());
        Host.MovePart.Invoke();
        Observer.Observe('action', Host.Lines."No.".Value() + '|' + Walker.Take());
        Host.Close();
        Observer.Observe('close', Walker.Take());
        Cleanup();
        Observer.Finish();
    end;

    // HIGH 3: the host's action Fail (Error): main.
    [Test]
    procedure OpenEdit_BodyHost_Fail_ThenClose()
    var
        Walker: Codeunit "NB534A Walker";
        Host: TestPage "NB534E Body Host";
    begin
        Observer.Start();
        Observer.Expect('open', '2|O2;P2;P3;P4;P5;P6;P7;P8;P9;P10;P11;P12;P13;P14;P15;P16;P17;P18;P19;P20;P21;P2;P1;');
        Observer.Expect('err', 'Fail|2|');
        Observer.Expect('close', '');
        InitA(30, 2, 0);
        Host.OpenEdit();
        Host.Close();
        Walker.Take();
        Host.OpenEdit();
        Observer.Observe('open', Host.Lines."No.".Value() + '|' + Walker.Take());
        asserterror Host.Fail.Invoke();
        Observer.Observe('err', GetLastErrorText() + '|' + Host.Lines."No.".Value() + '|' + Walker.Take());
        Host.Close();
        Observer.Observe('close', Walker.Take());
        Cleanup();
        Observer.Finish();
    end;

    // HIGH 3: the host's action that closes the page: main.
    [Test]
    procedure OpenEdit_BodyHost_CloseIt()
    var
        Walker: Codeunit "NB534A Walker";
        Host: TestPage "NB534E Body Host";
    begin
        Observer.Start();
        Observer.Expect('open', '2|O2;P2;P3;P4;P5;P6;P7;P8;P9;P10;P11;P12;P13;P14;P15;P16;P17;P18;P19;P20;P21;P2;P1;');
        Observer.Expect('action', 'closed|');
        InitA(30, 2, 0);
        Host.OpenEdit();
        Host.Close();
        Walker.Take();
        Host.OpenEdit();
        Observer.Observe('open', Host.Lines."No.".Value() + '|' + Walker.Take());
        Host.CloseIt.Invoke();
        Observer.Observe('action', 'closed' + '|' + Walker.Take());
        Cleanup();
        Observer.Finish();
    end;

    // HIGH 3 and MED 4: a host action CurrPage.Update(false) over a part that did not move Rec (row 1): main.
    [Test]
    procedure OpenEdit_BodyHost_UpdateFalse_NoMove_ThenClose()
    var
        Walker: Codeunit "NB534A Walker";
        Host: TestPage "NB534E Body Host";
    begin
        Observer.Start();
        Observer.Expect('open', '1|O1;P1;P2;P3;P4;P5;P6;P7;P8;P9;P10;P11;P12;P13;P14;P15;P16;P17;P18;P19;P20;P1;');
        Observer.Expect('action', '1|P1;P2;P3;P4;P5;P6;P7;P8;P9;P10;P11;P12;P13;P14;P15;P16;P17;P18;P19;P20;P1;');
        Observer.Expect('close', '');
        InitA(30, 1, 0);
        Host.OpenEdit();
        Host.Close();
        Walker.Take();
        Host.OpenEdit();
        Observer.Observe('open', Host.Lines."No.".Value() + '|' + Walker.Take());
        Host.UpdateFalse.Invoke();
        Observer.Observe('action', Host.Lines."No.".Value() + '|' + Walker.Take());
        Host.Close();
        Observer.Observe('close', Walker.Take());
        Cleanup();
        Observer.Finish();
    end;

    // MED 4: a host action CurrPage.Close over a part that did not move Rec (row 1): main.
    [Test]
    procedure OpenEdit_BodyHost_CloseIt_NoMove()
    var
        Walker: Codeunit "NB534A Walker";
        Host: TestPage "NB534E Body Host";
    begin
        Observer.Start();
        Observer.Expect('open', '1|O1;P1;P2;P3;P4;P5;P6;P7;P8;P9;P10;P11;P12;P13;P14;P15;P16;P17;P18;P19;P20;P1;');
        Observer.Expect('action', 'closed|');
        InitA(30, 1, 0);
        Host.OpenEdit();
        Host.Close();
        Walker.Take();
        Host.OpenEdit();
        Observer.Observe('open', Host.Lines."No.".Value() + '|' + Walker.Take());
        Host.CloseIt.Invoke();
        Observer.Observe('action', 'closed' + '|' + Walker.Take());
        Cleanup();
        Observer.Finish();
    end;

    // HIGH 3: the part's action CurrPage.Update(true): main.
    [Test]
    procedure OpenEdit_UpdateActionHost_PartActionUpdateTrue_ThenClose()
    var
        Walker: Codeunit "NB534A Walker";
        Host: TestPage "NB534E Update Action Host";
    begin
        Observer.Start();
        Observer.Expect('open', '2|O2;P2;P3;P4;P5;P6;P7;P8;P9;P10;P11;P12;P13;P14;P15;P16;P17;P18;P19;P20;P21;P2;P1;');
        Observer.Expect('partaction', '2|P2;P2;');
        Observer.Expect('close', '');
        InitA(30, 2, 0);
        Host.OpenEdit();
        Host.Close();
        Walker.Take();
        Host.OpenEdit();
        Observer.Observe('open', Host.Lines."No.".Value() + '|' + Walker.Take());
        Host.Lines.PartPing.Invoke();
        Observer.Observe('partaction', Host.Lines."No.".Value() + '|' + Walker.Take());
        Host.Close();
        Observer.Observe('close', Walker.Take());
        Cleanup();
        Observer.Finish();
    end;

    // HIGH 4: three ListParts on a ListPlus host: the host's Next, then Close.
    [Test]
    procedure OpenEdit_ThreePartHost_NoAsk_HostNext_ThenClose()
    var
        Walker: Codeunit "NB534A Walker";
        Host: TestPage "NB534E Three Part Host";
    begin
        Observer.Start();
        Observer.Expect('open', '2/2/2|O2;R2;T2;P2;P3;P4;P5;P6;P7;P8;P9;P10;P11;P12;P13;P14;P15;P16;P17;P18;P19;P20;P21;P2;P1;Q2;Q3;Q4;Q5;Q6;Q7;Q8;Q9;Q10;Q11;Q12;Q13;Q14;Q15;Q16;Q17;Q18;Q19;Q20;Q21;Q2;Q1;S2;S3;S4;S5;S6;S7;S8;S9;S10;S11;S12;S13;S14;S15;S16;S17;S18;S19;S20;S21;S2;S1;');
        Observer.Expect('next', 'Yes|B|2|');
        Observer.Expect('close', 'S2;Q2;P2;');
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

    // HIGH 4: four ListParts on a ListPlus host: the host's Next, then Close.
    [Test]
    procedure OpenEdit_FourPartHost_NoAsk_HostNext_ThenClose()
    var
        Walker: Codeunit "NB534A Walker";
        Host: TestPage "NB534E Four Part Host";
    begin
        Observer.Start();
        Observer.Expect('open', '2/2/2/2|O2;R2;T2;W2;P2;P3;P4;P5;P6;P7;P8;P9;P10;P11;P12;P13;P14;P15;P16;P17;P18;P19;P20;P21;P2;P1;Q2;Q3;Q4;Q5;Q6;Q7;Q8;Q9;Q10;Q11;Q12;Q13;Q14;Q15;Q16;Q17;Q18;Q19;Q20;Q21;Q2;Q1;S2;S3;S4;S5;S6;S7;S8;S9;S10;S11;S12;S13;S14;S15;S16;S17;S18;S19;S20;S21;S2;S1;V2;V3;V4;V5;V6;V7;V8;V9;V10;V11;V12;V13;V14;V15;V16;V17;V18;V19;V20;V21;V2;V1;');
        Observer.Expect('next', 'Yes|B|2|');
        Observer.Expect('close', 'V2;S2;Q2;P2;');
        InitA(30, 2, 0);
        Host.OpenEdit();
        Host.Close();
        Walker.Take();
        Host.OpenEdit();
        Observer.Observe('open', Host.Lines."No.".Value() + '/' + Host.Lines2."No.".Value() + '/' + Host.Lines3."No.".Value() + '/' + Host.Lines4."No.".Value() + '|' + Walker.Take());
        Observer.Observe('next', Format(Host.Next()) + '|' + Host.Code.Value() + '|' + Host.Lines."No.".Value() + '|' + Walker.Take());
        Host.Close();
        Observer.Observe('close', Walker.Take());
        Cleanup();
        Observer.Finish();
    end;

    // HIGH 4: two ListParts on a Card page: the host's Next, then Close.
    [Test]
    procedure OpenEdit_TwoPartCardHost_NoAsk_HostNext_ThenClose()
    var
        Walker: Codeunit "NB534A Walker";
        Host: TestPage "NB534E Two Part Card Host";
    begin
        Observer.Start();
        Observer.Expect('open', '2/2|O2;R2;P2;P3;P4;P5;P6;P7;P8;P9;P10;P11;P12;P13;P14;P15;P16;P17;P18;P19;P20;P21;P2;P1;Q2;Q3;Q4;Q5;Q6;Q7;Q8;Q9;Q10;Q11;Q12;Q13;Q14;Q15;Q16;Q17;Q18;Q19;Q20;Q21;Q2;Q1;');
        Observer.Expect('next', 'Yes|B|2|');
        Observer.Expect('close', 'Q2;P2;');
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

    // HIGH 4: two ListParts on a Document page: the host's Next, then Close.
    [Test]
    procedure OpenEdit_TwoPartDocHost_NoAsk_HostNext_ThenClose()
    var
        Walker: Codeunit "NB534A Walker";
        Host: TestPage "NB534E Two Part Doc Host";
    begin
        Observer.Start();
        Observer.Expect('open', '2/2|O2;R2;P2;P3;P4;P5;P6;P7;P8;P9;P10;P11;P12;P13;P14;P15;P16;P17;P18;P19;P20;P21;P2;P1;Q2;Q3;Q4;Q5;Q6;Q7;Q8;Q9;Q10;Q11;Q12;Q13;Q14;Q15;Q16;Q17;Q18;Q19;Q20;Q21;Q2;Q1;');
        Observer.Expect('next', 'Yes|B|2|');
        Observer.Expect('close', 'Q2;P2;');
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

    // HIGH 4: two ListParts on a Worksheet page that asks both Update(false): the host's Next, then Close.
    [Test]
    procedure OpenEdit_TwoPartSheetAskHost_HostNext_ThenClose()
    var
        Walker: Codeunit "NB534A Walker";
        Host: TestPage "NB534E Two Part Sheet Ask Host";
    begin
        Observer.Start();
        Observer.Expect('open', '2/2|O2;R2;U(G1);U(G2);U(G1);U(G2);U(G1);U(G2);U(G1);U(G2);P2;P3;P4;P5;P6;P7;P8;P9;P10;P11;P12;P13;P14;P15;P16;P17;P18;P19;P20;P21;P2;P1;Q2;Q3;Q4;Q5;Q6;Q7;Q8;Q9;Q10;Q11;Q12;Q13;Q14;Q15;Q16;Q17;Q18;Q19;Q20;Q21;Q2;Q1;P2;P2;P3;P4;P5;P6;P7;P8;P9;P10;P11;P12;P13;P14;P15;P16;P17;P18;P19;P20;P21;P2;P1;Q2;Q2;Q3;Q4;Q5;Q6;Q7;Q8;Q9;Q10;Q11;Q12;Q13;Q14;Q15;Q16;Q17;Q18;Q19;Q20;Q21;Q2;Q1;');
        Observer.Expect('next', 'Yes|B|2|');
        Observer.Expect('close', 'Q2;P2;U(G1);U(G2);');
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

    // HIGH 4: a host that asks each of two parts twice: the host's Next, then Close.
    [Test]
    procedure OpenEdit_AskTwiceHost_HostNext_ThenClose()
    var
        Walker: Codeunit "NB534A Walker";
        Host: TestPage "NB534E Ask Twice Host";
    begin
        Observer.Start();
        Observer.Expect('open', '2/2|O2;R2;U(G1);U(G2);U(G1);U(G2);P2;P3;P4;P5;P6;P7;P8;P9;P10;P11;P12;P13;P14;P15;P16;P17;P18;P19;P20;P21;P2;P1;Q2;Q3;Q4;Q5;Q6;Q7;Q8;Q9;Q10;Q11;Q12;Q13;Q14;Q15;Q16;Q17;Q18;Q19;Q20;Q21;Q2;Q1;');
        Observer.Expect('next', 'Yes|B|1|U(G1);U(G2);U(G1);U(G2);P1;P2;P3;P4;P5;P6;P7;P8;P9;P10;P11;P12;P13;P14;P15;P16;P17;P18;P19;P20;P1;Q1;Q2;Q3;Q4;Q5;Q6;Q7;Q8;Q9;Q10;Q11;Q12;Q13;Q14;Q15;Q16;Q17;Q18;Q19;Q20;Q1;');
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

    // HIGH 4: three ListParts, no call, then Close.
    [Test]
    procedure OpenEdit_ThreePartHost_NoCall_ThenClose()
    var
        Walker: Codeunit "NB534A Walker";
        Host: TestPage "NB534E Three Part Host";
    begin
        Observer.Start();
        Observer.Expect('open', '2/2/2|O2;R2;T2;P2;P3;P4;P5;P6;P7;P8;P9;P10;P11;P12;P13;P14;P15;P16;P17;P18;P19;P20;P21;P2;P1;Q2;Q3;Q4;Q5;Q6;Q7;Q8;Q9;Q10;Q11;Q12;Q13;Q14;Q15;Q16;Q17;Q18;Q19;Q20;Q21;Q2;Q1;S2;S3;S4;S5;S6;S7;S8;S9;S10;S11;S12;S13;S14;S15;S16;S17;S18;S19;S20;S21;S2;S1;');
        Observer.Expect('close', 'S2;Q2;P2;');
        InitA(30, 2, 0);
        Host.OpenEdit();
        Host.Close();
        Walker.Take();
        Host.OpenEdit();
        Observer.Observe('open', Host.Lines."No.".Value() + '/' + Host.Lines2."No.".Value() + '/' + Host.Lines3."No.".Value() + '|' + Walker.Take());
        Host.Close();
        Observer.Observe('close', Walker.Take());
        Cleanup();
        Observer.Finish();
    end;

    // HIGH 4: four ListParts, no call, then Close.
    [Test]
    procedure OpenEdit_FourPartHost_NoCall_ThenClose()
    var
        Walker: Codeunit "NB534A Walker";
        Host: TestPage "NB534E Four Part Host";
    begin
        Observer.Start();
        Observer.Expect('open', '2/2/2/2|O2;R2;T2;W2;P2;P3;P4;P5;P6;P7;P8;P9;P10;P11;P12;P13;P14;P15;P16;P17;P18;P19;P20;P21;P2;P1;Q2;Q3;Q4;Q5;Q6;Q7;Q8;Q9;Q10;Q11;Q12;Q13;Q14;Q15;Q16;Q17;Q18;Q19;Q20;Q21;Q2;Q1;S2;S3;S4;S5;S6;S7;S8;S9;S10;S11;S12;S13;S14;S15;S16;S17;S18;S19;S20;S21;S2;S1;V2;V3;V4;V5;V6;V7;V8;V9;V10;V11;V12;V13;V14;V15;V16;V17;V18;V19;V20;V21;V2;V1;');
        Observer.Expect('close', '');
        InitA(30, 2, 0);
        Host.OpenEdit();
        Host.Close();
        Walker.Take();
        Host.OpenEdit();
        Observer.Observe('open', Host.Lines."No.".Value() + '/' + Host.Lines2."No.".Value() + '/' + Host.Lines3."No.".Value() + '/' + Host.Lines4."No.".Value() + '|' + Walker.Take());
        Host.Close();
        Observer.Observe('close', Walker.Take());
        Cleanup();
        Observer.Finish();
    end;

    // Round 11: the third part's Next is no measured step.
    [Test]
    procedure OpenEdit_ThreePartHost_Part3Next_HostNext_ThenClose()
    var
        Walker: Codeunit "NB534A Walker";
        Host: TestPage "NB534E Three Part Host";
    begin
        Observer.Start();
        Observer.Expect('open', '2|O2;R2;T2;P2;P3;P4;P5;P6;P7;P8;P9;P10;P11;P12;P13;P14;P15;P16;P17;P18;P19;P20;P21;P2;P1;Q2;Q3;Q4;Q5;Q6;Q7;Q8;Q9;Q10;Q11;Q12;Q13;Q14;Q15;Q16;Q17;Q18;Q19;Q20;Q21;Q2;Q1;S2;S3;S4;S5;S6;S7;S8;S9;S10;S11;S12;S13;S14;S15;S16;S17;S18;S19;S20;S21;S2;S1;');
        Observer.Expect('partnext', 'Yes|');
        Observer.Expect('hostnext', 'Yes|');
        Observer.Expect('close', '');
        InitA(30, 2, 0);
        Host.OpenEdit();
        Host.Close();
        Walker.Take();
        Host.OpenEdit();
        Observer.Observe('open', Host.Lines."No.".Value() + '|' + Walker.Take());
        Observer.Observe('partnext', Format(Host.Lines3.Next()) + '|' + Walker.Take());
        Observer.Observe('hostnext', Format(Host.Next()) + '|' + Walker.Take());
        Host.Close();
        Observer.Observe('close', Walker.Take());
        Cleanup();
        Observer.Finish();
    end;

    // Round 11: the second part's Previous is no measured step.
    [Test]
    procedure OpenEdit_TwoPartHost_Part2Previous_HostNext_ThenClose()
    var
        Walker: Codeunit "NB534A Walker";
        Host: TestPage "NB534A Two Part Host";
    begin
        Observer.Start();
        Observer.Expect('open', '2|O2;R2;P2;P3;P4;P5;P6;P7;P8;P9;P10;P11;P12;P13;P14;P15;P16;P17;P18;P19;P20;P21;P2;P1;Q2;Q3;Q4;Q5;Q6;Q7;Q8;Q9;Q10;Q11;Q12;Q13;Q14;Q15;Q16;Q17;Q18;Q19;Q20;Q21;Q2;Q1;');
        Observer.Expect('partprevious', 'Yes|');
        Observer.Expect('hostnext', 'Yes|');
        Observer.Expect('close', '');
        InitA(30, 2, 0);
        Host.OpenEdit();
        Host.Close();
        Walker.Take();
        Host.OpenEdit();
        Observer.Observe('open', Host.Lines."No.".Value() + '|' + Walker.Take());
        Observer.Observe('partprevious', Format(Host.Lines2.Previous()) + '|' + Walker.Take());
        Observer.Observe('hostnext', Format(Host.Next()) + '|' + Walker.Take());
        Host.Close();
        Observer.Observe('close', Walker.Take());
        Cleanup();
        Observer.Finish();
    end;

    // Round 11: four parts were measured on one host Next only.
    [Test]
    procedure OpenEdit_FourPartHost_HostNextTwice_ThenClose()
    var
        Walker: Codeunit "NB534A Walker";
        Host: TestPage "NB534E Four Part Host";
    begin
        Observer.Start();
        Observer.Expect('open', '2|O2;R2;T2;W2;P2;P3;P4;P5;P6;P7;P8;P9;P10;P11;P12;P13;P14;P15;P16;P17;P18;P19;P20;P21;P2;P1;Q2;Q3;Q4;Q5;Q6;Q7;Q8;Q9;Q10;Q11;Q12;Q13;Q14;Q15;Q16;Q17;Q18;Q19;Q20;Q21;Q2;Q1;S2;S3;S4;S5;S6;S7;S8;S9;S10;S11;S12;S13;S14;S15;S16;S17;S18;S19;S20;S21;S2;S1;V2;V3;V4;V5;V6;V7;V8;V9;V10;V11;V12;V13;V14;V15;V16;V17;V18;V19;V20;V21;V2;V1;');
        Observer.Expect('hostnext1', 'Yes|');
        Observer.Expect('hostnext2', 'Yes|');
        Observer.Expect('close', '');
        InitA(30, 2, 0);
        Host.OpenEdit();
        Host.Close();
        Walker.Take();
        Host.OpenEdit();
        Observer.Observe('open', Host.Lines."No.".Value() + '|' + Walker.Take());
        Observer.Observe('hostnext1', Format(Host.Next()) + '|' + Walker.Take());
        Observer.Observe('hostnext2', Format(Host.Next()) + '|' + Walker.Take());
        Host.Close();
        Observer.Observe('close', Walker.Take());
        Cleanup();
        Observer.Finish();
    end;

    // HIGH 4: two ListParts on a Card page, no call, then Close.
    [Test]
    procedure OpenEdit_TwoPartCardHost_NoCall_ThenClose()
    var
        Walker: Codeunit "NB534A Walker";
        Host: TestPage "NB534E Two Part Card Host";
    begin
        Observer.Start();
        Observer.Expect('open', '2/2|O2;R2;P2;P3;P4;P5;P6;P7;P8;P9;P10;P11;P12;P13;P14;P15;P16;P17;P18;P19;P20;P21;P2;P1;Q2;Q3;Q4;Q5;Q6;Q7;Q8;Q9;Q10;Q11;Q12;Q13;Q14;Q15;Q16;Q17;Q18;Q19;Q20;Q21;Q2;Q1;');
        Observer.Expect('close', '');
        InitA(30, 2, 0);
        Host.OpenEdit();
        Host.Close();
        Walker.Take();
        Host.OpenEdit();
        Observer.Observe('open', Host.Lines."No.".Value() + '/' + Host.Lines2."No.".Value() + '|' + Walker.Take());
        Host.Close();
        Observer.Observe('close', Walker.Take());
        Cleanup();
        Observer.Finish();
    end;

    // HIGH 4: two ListParts on a Document page, no call, then Close.
    [Test]
    procedure OpenEdit_TwoPartDocHost_NoCall_ThenClose()
    var
        Walker: Codeunit "NB534A Walker";
        Host: TestPage "NB534E Two Part Doc Host";
    begin
        Observer.Start();
        Observer.Expect('open', '2/2|O2;R2;P2;P3;P4;P5;P6;P7;P8;P9;P10;P11;P12;P13;P14;P15;P16;P17;P18;P19;P20;P21;P2;P1;Q2;Q3;Q4;Q5;Q6;Q7;Q8;Q9;Q10;Q11;Q12;Q13;Q14;Q15;Q16;Q17;Q18;Q19;Q20;Q21;Q2;Q1;');
        Observer.Expect('close', '');
        InitA(30, 2, 0);
        Host.OpenEdit();
        Host.Close();
        Walker.Take();
        Host.OpenEdit();
        Observer.Observe('open', Host.Lines."No.".Value() + '/' + Host.Lines2."No.".Value() + '|' + Walker.Take());
        Host.Close();
        Observer.Observe('close', Walker.Take());
        Cleanup();
        Observer.Finish();
    end;

    // HIGH 4: two ListParts on a Worksheet page, no call, then Close.
    [Test]
    procedure OpenEdit_TwoPartSheetAskHost_NoCall_ThenClose()
    var
        Walker: Codeunit "NB534A Walker";
        Host: TestPage "NB534E Two Part Sheet Ask Host";
    begin
        Observer.Start();
        Observer.Expect('open', '2/2|O2;R2;U(G1);U(G2);U(G1);U(G2);U(G1);U(G2);U(G1);U(G2);P2;P3;P4;P5;P6;P7;P8;P9;P10;P11;P12;P13;P14;P15;P16;P17;P18;P19;P20;P21;P2;P1;Q2;Q3;Q4;Q5;Q6;Q7;Q8;Q9;Q10;Q11;Q12;Q13;Q14;Q15;Q16;Q17;Q18;Q19;Q20;Q21;Q2;Q1;P2;P2;P3;P4;P5;P6;P7;P8;P9;P10;P11;P12;P13;P14;P15;P16;P17;P18;P19;P20;P21;P2;P1;Q2;Q2;Q3;Q4;Q5;Q6;Q7;Q8;Q9;Q10;Q11;Q12;Q13;Q14;Q15;Q16;Q17;Q18;Q19;Q20;Q21;Q2;Q1;');
        Observer.Expect('close', '');
        InitA(30, 2, 1);
        Host.OpenEdit();
        Host.Close();
        Walker.Take();
        Host.OpenEdit();
        Observer.Observe('open', Host.Lines."No.".Value() + '/' + Host.Lines2."No.".Value() + '|' + Walker.Take());
        Host.Close();
        Observer.Observe('close', Walker.Take());
        Cleanup();
        Observer.Finish();
    end;

    // HIGH 4: three ListParts, the host's First, then Close.
    [Test]
    procedure OpenEdit_ThreePartHost_HostFirst_ThenClose()
    var
        Walker: Codeunit "NB534A Walker";
        Host: TestPage "NB534E Three Part Host";
    begin
        Observer.Start();
        Observer.Expect('open', '2/2/2|O2;R2;T2;P2;P3;P4;P5;P6;P7;P8;P9;P10;P11;P12;P13;P14;P15;P16;P17;P18;P19;P20;P21;P2;P1;Q2;Q3;Q4;Q5;Q6;Q7;Q8;Q9;Q10;Q11;Q12;Q13;Q14;Q15;Q16;Q17;Q18;Q19;Q20;Q21;Q2;Q1;S2;S3;S4;S5;S6;S7;S8;S9;S10;S11;S12;S13;S14;S15;S16;S17;S18;S19;S20;S21;S2;S1;');
        Observer.Expect('first', 'Yes|A|2|');
        Observer.Expect('close', 'S2;Q2;P2;');
        InitA(30, 2, 0);
        Host.OpenEdit();
        Host.Close();
        Walker.Take();
        Host.OpenEdit();
        Observer.Observe('open', Host.Lines."No.".Value() + '/' + Host.Lines2."No.".Value() + '/' + Host.Lines3."No.".Value() + '|' + Walker.Take());
        Observer.Observe('first', Format(Host.First()) + '|' + Host.Code.Value() + '|' + Host.Lines."No.".Value() + '|' + Walker.Take());
        Host.Close();
        Observer.Observe('close', Walker.Take());
        Cleanup();
        Observer.Finish();
    end;

    // HIGH 4: three ListParts, the host's Last, then Close.
    [Test]
    procedure OpenEdit_ThreePartHost_HostLast_ThenClose()
    var
        Walker: Codeunit "NB534A Walker";
        Host: TestPage "NB534E Three Part Host";
    begin
        Observer.Start();
        Observer.Expect('open', '2/2/2|O2;R2;T2;P2;P3;P4;P5;P6;P7;P8;P9;P10;P11;P12;P13;P14;P15;P16;P17;P18;P19;P20;P21;P2;P1;Q2;Q3;Q4;Q5;Q6;Q7;Q8;Q9;Q10;Q11;Q12;Q13;Q14;Q15;Q16;Q17;Q18;Q19;Q20;Q21;Q2;Q1;S2;S3;S4;S5;S6;S7;S8;S9;S10;S11;S12;S13;S14;S15;S16;S17;S18;S19;S20;S21;S2;S1;');
        Observer.Expect('last', 'Yes|C|2|');
        Observer.Expect('close', 'S2;Q2;P2;');
        InitA(30, 2, 0);
        Host.OpenEdit();
        Host.Close();
        Walker.Take();
        Host.OpenEdit();
        Observer.Observe('open', Host.Lines."No.".Value() + '/' + Host.Lines2."No.".Value() + '/' + Host.Lines3."No.".Value() + '|' + Walker.Take());
        Observer.Observe('last', Format(Host.Last()) + '|' + Host.Code.Value() + '|' + Host.Lines."No.".Value() + '|' + Walker.Take());
        Host.Close();
        Observer.Observe('close', Walker.Take());
        Cleanup();
        Observer.Finish();
    end;

    // HIGH 4: three ListParts, the host's GoToKey of the row it stands on, then Close.
    [Test]
    procedure OpenEdit_ThreePartHost_GoToKey_ThenClose()
    var
        Walker: Codeunit "NB534A Walker";
        Host: TestPage "NB534E Three Part Host";
    begin
        Observer.Start();
        Observer.Expect('open', '2/2/2|O2;R2;T2;P2;P3;P4;P5;P6;P7;P8;P9;P10;P11;P12;P13;P14;P15;P16;P17;P18;P19;P20;P21;P2;P1;Q2;Q3;Q4;Q5;Q6;Q7;Q8;Q9;Q10;Q11;Q12;Q13;Q14;Q15;Q16;Q17;Q18;Q19;Q20;Q21;Q2;Q1;S2;S3;S4;S5;S6;S7;S8;S9;S10;S11;S12;S13;S14;S15;S16;S17;S18;S19;S20;S21;S2;S1;');
        Observer.Expect('gotokey', 'Yes|A|2|');
        Observer.Expect('close', '');
        InitA(30, 2, 0);
        Host.OpenEdit();
        Host.Close();
        Walker.Take();
        Host.OpenEdit();
        Observer.Observe('open', Host.Lines."No.".Value() + '/' + Host.Lines2."No.".Value() + '/' + Host.Lines3."No.".Value() + '|' + Walker.Take());
        Observer.Observe('gotokey', Format(Host.GoToKey('A')) + '|' + Host.Code.Value() + '|' + Host.Lines."No.".Value() + '|' + Walker.Take());
        Host.Close();
        Observer.Observe('close', Walker.Take());
        Cleanup();
        Observer.Finish();
    end;

    // HIGH 4: two ListParts, the host's First, then Close.
    [Test]
    procedure OpenEdit_TwoPartHost_HostFirst_ThenClose()
    var
        Walker: Codeunit "NB534A Walker";
        Host: TestPage "NB534A Two Part Host";
    begin
        Observer.Start();
        Observer.Expect('open', '2/2|O2;R2;P2;P3;P4;P5;P6;P7;P8;P9;P10;P11;P12;P13;P14;P15;P16;P17;P18;P19;P20;P21;P2;P1;Q2;Q3;Q4;Q5;Q6;Q7;Q8;Q9;Q10;Q11;Q12;Q13;Q14;Q15;Q16;Q17;Q18;Q19;Q20;Q21;Q2;Q1;');
        Observer.Expect('first', 'Yes|A|2|');
        Observer.Expect('close', 'Q2;P2;');
        InitA(30, 2, 0);
        Host.OpenEdit();
        Host.Close();
        Walker.Take();
        Host.OpenEdit();
        Observer.Observe('open', Host.Lines."No.".Value() + '/' + Host.Lines2."No.".Value() + '|' + Walker.Take());
        Observer.Observe('first', Format(Host.First()) + '|' + Host.Code.Value() + '|' + Host.Lines."No.".Value() + '|' + Walker.Take());
        Host.Close();
        Observer.Observe('close', Walker.Take());
        Cleanup();
        Observer.Finish();
    end;

    // HIGH 4: two ListParts, the host's Last, then Close.
    [Test]
    procedure OpenEdit_TwoPartHost_HostLast_ThenClose()
    var
        Walker: Codeunit "NB534A Walker";
        Host: TestPage "NB534A Two Part Host";
    begin
        Observer.Start();
        Observer.Expect('open', '2/2|O2;R2;P2;P3;P4;P5;P6;P7;P8;P9;P10;P11;P12;P13;P14;P15;P16;P17;P18;P19;P20;P21;P2;P1;Q2;Q3;Q4;Q5;Q6;Q7;Q8;Q9;Q10;Q11;Q12;Q13;Q14;Q15;Q16;Q17;Q18;Q19;Q20;Q21;Q2;Q1;');
        Observer.Expect('last', 'Yes|C|2|');
        Observer.Expect('close', 'Q2;P2;');
        InitA(30, 2, 0);
        Host.OpenEdit();
        Host.Close();
        Walker.Take();
        Host.OpenEdit();
        Observer.Observe('open', Host.Lines."No.".Value() + '/' + Host.Lines2."No.".Value() + '|' + Walker.Take());
        Observer.Observe('last', Format(Host.Last()) + '|' + Host.Code.Value() + '|' + Host.Lines."No.".Value() + '|' + Walker.Take());
        Host.Close();
        Observer.Observe('close', Walker.Take());
        Cleanup();
        Observer.Finish();
    end;

    // HIGH 4: two ListParts, the host's GoToKey of the row it stands on, then Close.
    [Test]
    procedure OpenEdit_TwoPartHost_GoToKey_ThenClose()
    var
        Walker: Codeunit "NB534A Walker";
        Host: TestPage "NB534A Two Part Host";
    begin
        Observer.Start();
        Observer.Expect('open', '2/2|O2;R2;P2;P3;P4;P5;P6;P7;P8;P9;P10;P11;P12;P13;P14;P15;P16;P17;P18;P19;P20;P21;P2;P1;Q2;Q3;Q4;Q5;Q6;Q7;Q8;Q9;Q10;Q11;Q12;Q13;Q14;Q15;Q16;Q17;Q18;Q19;Q20;Q21;Q2;Q1;');
        Observer.Expect('gotokey', 'Yes|A|2|');
        Observer.Expect('close', '');
        InitA(30, 2, 0);
        Host.OpenEdit();
        Host.Close();
        Walker.Take();
        Host.OpenEdit();
        Observer.Observe('open', Host.Lines."No.".Value() + '/' + Host.Lines2."No.".Value() + '|' + Walker.Take());
        Observer.Observe('gotokey', Format(Host.GoToKey('A')) + '|' + Host.Code.Value() + '|' + Host.Lines."No.".Value() + '|' + Walker.Take());
        Host.Close();
        Observer.Observe('close', Walker.Take());
        Cleanup();
        Observer.Finish();
    end;

    // HIGH 4: a ListPart and a ListPart with OnAfterGetCurrRecord: the host's Next, then Close.
    [Test]
    procedure OpenEdit_CurrTwoPartHost_NoAsk_HostNext_ThenClose()
    var
        Walker: Codeunit "NB534A Walker";
        Host: TestPage "NB534E Curr Two Part Host";
    begin
        Observer.Start();
        Observer.Expect('open', '2/2|O2;R2;P2;P3;P4;P5;P6;P7;P8;P9;P10;P11;P12;P13;P14;P15;P16;P17;P18;P19;P20;P21;P2;P1;Q2;Q3;Q4;Q5;Q6;Q7;Q8;Q9;Q10;Q11;Q12;Q13;Q14;Q15;Q16;Q17;Q18;Q19;Q20;Q21;Q2;Q1;Q2;Q2;C2;');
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

    // HIGH 4: a ListPart and a ListPart with OnAfterGetCurrRecord, no call, then Close.
    [Test]
    procedure OpenEdit_CurrTwoPartHost_NoCall_ThenClose()
    var
        Walker: Codeunit "NB534A Walker";
        Host: TestPage "NB534E Curr Two Part Host";
    begin
        Observer.Start();
        Observer.Expect('open', '2/2|O2;R2;P2;P3;P4;P5;P6;P7;P8;P9;P10;P11;P12;P13;P14;P15;P16;P17;P18;P19;P20;P21;P2;P1;Q2;Q3;Q4;Q5;Q6;Q7;Q8;Q9;Q10;Q11;Q12;Q13;Q14;Q15;Q16;Q17;Q18;Q19;Q20;Q21;Q2;Q1;Q2;Q2;C2;');
        Observer.Expect('close', '');
        InitA(30, 2, 0);
        Host.OpenEdit();
        Host.Close();
        Walker.Take();
        Host.OpenEdit();
        Observer.Observe('open', Host.Lines."No.".Value() + '/' + Host.Lines2."No.".Value() + '|' + Walker.Take());
        Host.Close();
        Observer.Observe('close', Walker.Take());
        Cleanup();
        Observer.Finish();
    end;

    // HIGH 4: a CardPart then a ListPart, both asked Update(false): the host's Next, then Close.
    [Test]
    procedure OpenEdit_CardThenListHost_HostNext_ThenClose()
    var
        Walker: Codeunit "NB534A Walker";
        Host: TestPage "NB534E Card Then List Host";
    begin
        Observer.Start();
        Observer.Expect('open', '2/2|O2;R2;U(G1);U(G2);P2;Q2;Q3;Q4;Q5;Q6;Q7;Q8;Q9;Q10;Q11;Q12;Q13;Q14;Q15;Q16;Q17;Q18;Q19;Q20;Q21;Q2;Q1;');
        Observer.Expect('next', 'Yes|B|1|U(G1);U(G2);P1;Q1;Q2;Q3;Q4;Q5;Q6;Q7;Q8;Q9;Q10;Q11;Q12;Q13;Q14;Q15;Q16;Q17;Q18;Q19;Q20;Q1;');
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

    // HIGH 4: a ListPart then a stored linked ListPart, both asked: the host's Next, then Close.
    [Test]
    procedure OpenEdit_ListThenLinkedHost_HostNext_ThenClose()
    var
        Walker: Codeunit "NB534A Walker";
        Host: TestPage "NB534E List Then Linked Host";
    begin
        Observer.Start();
        Observer.Expect('open', '2/12|O2;O12;U(G1);U(G2);P2;P3;P4;P5;P6;P7;P8;P9;P10;P11;P12;P13;P14;P15;P16;P17;P18;P19;P20;P21;P2;P1;P12;P13;P14;P15;P12;P11;');
        Observer.Expect('next', 'Yes|B|1|U(G1);U(G2);P21;P22;P23;P24;P25;P21;P1;P2;P3;P4;P5;P6;P7;P8;P9;P10;P11;P12;P13;P14;P15;P16;P17;P18;P19;P20;P1;');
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

    // HIGH 4: two stored linked ListParts, both asked Update(false): the host's Next, then Close.
    [Test]
    procedure OpenEdit_TwoLinkedHost_HostNext_ThenClose()
    var
        Walker: Codeunit "NB534A Walker";
        Host: TestPage "NB534E Two Linked Host";
    begin
        Observer.Start();
        Observer.Expect('open', '12/12|O12;O12;U(G1);U(G2);P12;P13;P14;P15;P12;P11;P12;P13;P14;P15;P12;P11;P12;P12;P13;P14;P15;P12;P11;P12;P12;P13;P14;P15;P12;P11;');
        Observer.Expect('next', 'Yes|B|21|U(G1);U(G2);P21;P22;P23;P24;P25;P21;P21;P22;P23;P24;P25;P21;');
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

    // HIGH 4: two stored linked ListParts, asked Update(false) and Update(true): the host's Next, then Close.
    [Test]
    procedure OpenEdit_TwoLinkedTFHost_HostNext_ThenClose()
    var
        Walker: Codeunit "NB534A Walker";
        Host: TestPage "NB534E Two Linked TF Host";
    begin
        Observer.Start();
        Observer.Expect('open', '12/12|O12;O12;U(G1);U(G2);P12;P13;P14;P15;P12;P11;P12;P13;P14;P15;P12;P11;');
        Observer.Expect('next', 'Yes|B|21|U(G1);U(G2);P21;P22;P23;P24;P25;P21;P21;P22;P23;P24;P25;P21;');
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

    // HIGH 4: two ListParts that set the second key: the host's Next, then Close.
    [Test]
    procedure OpenEdit_TwoKeyHost_HostNext_ThenClose()
    var
        Walker: Codeunit "NB534A Walker";
        Host: TestPage "NB534E Two Key Host";
    begin
        Observer.Start();
        Observer.Expect('open', '2/2|O2;O2;P2;P2;P3;P4;P5;P6;P7;P8;P9;P10;P11;P12;P13;P14;P15;P16;P17;P18;P19;P20;P21;P2;P1;P2;P2;P3;P4;P5;P6;P7;P8;P9;P10;P11;P12;P13;P14;P15;P16;P17;P18;P19;P20;P21;P2;P1;');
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

    // MED 1: an asking host of two parts, a GoToKey that stays on the row, then Close.
    [Test]
    procedure OpenEdit_TwoPartAskHost_GoToKeyStay_ThenClose()
    var
        Walker: Codeunit "NB534A Walker";
        Host: TestPage "NB534A Two Part Ask Host";
    begin
        Observer.Start();
        Observer.Expect('open', '2/2|O2;R2;U(G);U(G);P2;P3;P4;P5;P6;P7;P8;P9;P10;P11;P12;P13;P14;P15;P16;P17;P18;P19;P20;P21;P2;P1;Q2;Q3;Q4;Q5;Q6;Q7;Q8;Q9;Q10;Q11;Q12;Q13;Q14;Q15;Q16;Q17;Q18;Q19;Q20;Q21;Q2;Q1;P2;P2;P3;P4;P5;P6;P7;P8;P9;P10;P11;P12;P13;P14;P15;P16;P17;P18;P19;P20;P21;P2;P1;Q2;Q2;Q3;Q4;Q5;Q6;Q7;Q8;Q9;Q10;Q11;Q12;Q13;Q14;Q15;Q16;Q17;Q18;Q19;Q20;Q21;Q2;Q1;');
        Observer.Expect('gotokey', 'Yes|A|2|U(G);U(G);');
        Observer.Expect('close', '');
        InitA(30, 2, 1);
        Host.OpenEdit();
        Host.Close();
        Walker.Take();
        Host.OpenEdit();
        Observer.Observe('open', Host.Lines."No.".Value() + '/' + Host.Lines2."No.".Value() + '|' + Walker.Take());
        Observer.Observe('gotokey', Format(Host.GoToKey('A')) + '|' + Host.Code.Value() + '|' + Host.Lines."No.".Value() + '|' + Walker.Take());
        Host.Close();
        Observer.Observe('close', Walker.Take());
        Cleanup();
        Observer.Finish();
    end;

    // MED 1: an asking host of one part, a GoToKey that stays on the row, then Close.
    [Test]
    procedure OpenEdit_ListAskHost_GoToKeyStay_ThenClose()
    var
        Walker: Codeunit "NB534A Walker";
        Host: TestPage "NB534A List Ask Host";
    begin
        Observer.Start();
        Observer.Expect('open', '2|O2;U(G);P2;P3;P4;P5;P6;P7;P8;P9;P10;P11;P12;P13;P14;P15;P16;P17;P18;P19;P20;P21;P2;P1;P2;P2;P3;P4;P5;P6;P7;P8;P9;P10;P11;P12;P13;P14;P15;P16;P17;P18;P19;P20;P21;P2;P1;');
        Observer.Expect('gotokey', 'Yes|A|2|U(G);P2;P2;P3;P4;P5;P6;P7;P8;P9;P10;P11;P12;P13;P14;P15;P16;P17;P18;P19;P20;P21;P2;P1;');
        Observer.Expect('close', 'P2;');
        InitA(30, 2, 1);
        Host.OpenEdit();
        Host.Close();
        Walker.Take();
        Host.OpenEdit();
        Observer.Observe('open', Host.Lines."No.".Value() + '|' + Walker.Take());
        Observer.Observe('gotokey', Format(Host.GoToKey('A')) + '|' + Host.Code.Value() + '|' + Host.Lines."No.".Value() + '|' + Walker.Take());
        Host.Close();
        Observer.Observe('close', Walker.Take());
        Cleanup();
        Observer.Finish();
    end;

    // MED 2: a value typed into the part field with an empty OnValidate on the Two host.
    [Test]
    procedure OpenEdit_EmptyValTwoHost_PartEmptyOnValidate_ThenClose()
    var
        Walker: Codeunit "NB534A Walker";
        Host: TestPage "NB534E Empty Val Two Host";
    begin
        Observer.Start();
        Observer.Expect('open', '2/2|O2;R2;P2;P3;P4;P5;P6;P7;P8;P9;P10;P11;P12;P13;P14;P15;P16;P17;P18;P19;P20;P21;P2;P1;Q2;Q3;Q4;Q5;Q6;Q7;Q8;Q9;Q10;Q11;Q12;Q13;Q14;Q15;Q16;Q17;Q18;Q19;Q20;Q21;Q2;Q1;');
        Observer.Expect('setvalue', '2|');
        Observer.Expect('close', '');
        InitA(30, 2, 0);
        Host.OpenEdit();
        Host.Close();
        Walker.Take();
        Host.OpenEdit();
        Observer.Observe('open', Host.Lines."No.".Value() + '/' + Host.Lines2."No.".Value() + '|' + Walker.Take());
        Host.Lines.Note4.SetValue('X');
        Observer.Observe('setvalue', Host.Lines."No.".Value() + '|' + Walker.Take());
        Host.Close();
        Observer.Observe('close', Walker.Take());
        Cleanup();
        Observer.Finish();
    end;

    // MED 2: a value typed into the part field with an empty OnValidate on the Card host.
    [Test]
    procedure OpenEdit_EmptyValCardHost_PartEmptyOnValidate_ThenClose()
    var
        Walker: Codeunit "NB534A Walker";
        Host: TestPage "NB534E Empty Val Card Host";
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

    // MED 2: a value typed into the part field with an empty OnValidate on the Doc host.
    [Test]
    procedure OpenEdit_EmptyValDocHost_PartEmptyOnValidate_ThenClose()
    var
        Walker: Codeunit "NB534A Walker";
        Host: TestPage "NB534E Empty Val Doc Host";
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

    // MED 2: a value typed into the part field with an empty OnValidate on the Sheet host.
    [Test]
    procedure OpenEdit_EmptyValSheetHost_PartEmptyOnValidate_ThenClose()
    var
        Walker: Codeunit "NB534A Walker";
        Host: TestPage "NB534E Empty Val Sheet Host";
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

    // MED 3: a part with an editable Note and no sibling, a value typed into the Note.
    [Test]
    procedure OpenEdit_ProvNoDepHost_PartNote_ThenClose()
    var
        Walker: Codeunit "NB534A Walker";
        Host: TestPage "NB534E Prov NoDep Host";
    begin
        Observer.Start();
        Observer.Expect('open', '2|O2;P2;P3;P4;P5;P6;P7;P8;P9;P10;P11;P12;P13;P14;P15;P16;P17;P18;P19;P20;P21;P2;P1;');
        Observer.Expect('setvalue', '2|');
        Observer.Expect('close', 'P2;');
        InitDep(30, 2);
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

    // MED 3: a part with an editable Note and a sibling linked on Note, a value typed into the Note.
    [Test]
    procedure OpenEdit_ProvDepNoteHost_PartNote_ThenClose()
    var
        Walker: Codeunit "NB534A Walker";
        Host: TestPage "NB534E Prov DepNote Host";
    begin
        Observer.Start();
        Observer.Expect('open', '2|O2;DO;P2;P3;P4;P5;P6;P7;P8;P9;P10;P11;P12;P13;P14;P15;P16;P17;P18;P19;P20;P21;P2;P1;D1;D2;D1;');
        Observer.Expect('setvalue', '2|D3;D4;D3;');
        Observer.Expect('close', 'P2;');
        InitDep(30, 2);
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

    // MED 3: a part with an editable Note and a sibling linked on "No.", a value typed into the Note.
    [Test]
    procedure OpenEdit_ProvDepNoHost_PartNote_ThenClose()
    var
        Walker: Codeunit "NB534A Walker";
        Host: TestPage "NB534E Prov DepNo Host";
    begin
        Observer.Start();
        Observer.Expect('open', '2|O2;DO;P2;P3;P4;P5;P6;P7;P8;P9;P10;P11;P12;P13;P14;P15;P16;P17;P18;P19;P20;P21;P2;P1;D2;');
        Observer.Expect('setvalue', '2|');
        Observer.Expect('close', 'P2;');
        InitDep(30, 2);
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

    // MED 3: a part with an editable Note and a hidden sibling linked on Note, a value typed into the Note.
    [Test]
    procedure OpenEdit_ProvDepHiddenHost_PartNote_ThenClose()
    var
        Walker: Codeunit "NB534A Walker";
        Host: TestPage "NB534E Prov DepHidden Host";
    begin
        Observer.Start();
        Observer.Expect('open', '2|O2;P2;P3;P4;P5;P6;P7;P8;P9;P10;P11;P12;P13;P14;P15;P16;P17;P18;P19;P20;P21;P2;P1;');
        Observer.Expect('setvalue', '2|');
        Observer.Expect('close', 'P2;');
        InitDep(30, 2);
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

    // MED 3: a part with an editable Note and a sibling linked on Note with Visible = a false expression, a value typed into the Note.
    [Test]
    procedure OpenEdit_ProvDepExprHost_PartNote_ThenClose()
    var
        Walker: Codeunit "NB534A Walker";
        Host: TestPage "NB534E Prov DepExpr Host";
    begin
        Observer.Start();
        Observer.Expect('open', '2|O2;DO;P2;P3;P4;P5;P6;P7;P8;P9;P10;P11;P12;P13;P14;P15;P16;P17;P18;P19;P20;P21;P2;P1;D1;D2;D1;');
        Observer.Expect('setvalue', '2|D3;D4;D3;');
        Observer.Expect('close', 'P2;');
        InitDep(30, 2);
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

    // HIGH 5: the stored part over 4 lines of A (the cell measured 5).
    [Test]
    procedure OpenEdit_LinkedAskListHost_ALines4_HostNextThenPrevious()
    var
        Walker: Codeunit "NB534A Walker";
        Host: TestPage "NB534E Linked Ask List Host";
    begin
        Observer.Start();
        Observer.Expect('open', '12|O12;U(G);P12;P13;P14;P12;P11;P12;P12;P13;P14;P12;P11;');
        Observer.Expect('hostnext', 'Yes|B|21|U(G);P21;P22;P23;P24;P25;P21;');
        Observer.Expect('hostprevious', 'Yes|A|11|U(G);P11;P12;P13;P14;P11;');
        Observer.Expect('close', '');
        InitLinked(4, 5, 5);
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

    // HIGH 5: the stored part over 6 lines of A.
    [Test]
    procedure OpenEdit_LinkedAskListHost_ALines6_HostNextThenPrevious()
    var
        Walker: Codeunit "NB534A Walker";
        Host: TestPage "NB534E Linked Ask List Host";
    begin
        Observer.Start();
        Observer.Expect('open', '12|O12;U(G);P12;P13;P14;P15;P16;P12;P11;P12;P12;P13;P14;P15;P16;P12;P11;');
        Observer.Expect('hostnext', 'Yes|B|21|U(G);P21;P22;P23;P24;P25;P21;');
        Observer.Expect('hostprevious', 'Yes|A|11|U(G);P11;P12;P13;P14;P15;P16;P11;');
        Observer.Expect('close', '');
        InitLinked(6, 5, 5);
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

    // HIGH 5: the stored part over 21 lines of A.
    [Test]
    procedure OpenEdit_LinkedAskListHost_ALines21_HostNextThenPrevious()
    var
        Walker: Codeunit "NB534A Walker";
        Host: TestPage "NB534E Linked Ask List Host";
    begin
        Observer.Start();
        Observer.Expect('open', '12|O12;U(G);P12;P13;P14;P15;P16;P17;P18;P19;P20;P21;P22;P23;P24;P25;P26;P27;P28;P29;P30;P31;P12;P11;P12;P12;P13;P14;P15;P16;P17;P18;P19;P20;P21;P22;P23;P24;P25;P26;P27;P28;P29;P30;P31;P12;P11;');
        Observer.Expect('hostnext', 'Yes|B|21|U(G);P21;P22;P23;P24;P25;P21;');
        Observer.Expect('hostprevious', 'Yes|A|11|U(G);P11;P12;P13;P14;P15;P16;P17;P18;P19;P20;P21;P22;P23;P24;P25;P26;P27;P28;P29;P30;P11;');
        Observer.Expect('close', '');
        InitLinked(21, 5, 5);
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

    // HIGH 5: B has no lines (the host's Next lands on a row without lines).
    [Test]
    procedure OpenEdit_LinkedAskListHost_BLines0_HostNextThenPrevious()
    var
        Walker: Codeunit "NB534A Walker";
        Host: TestPage "NB534E Linked Ask List Host";
    begin
        Observer.Start();
        Observer.Expect('open', '12|O12;U(G);P12;P13;P14;P15;P12;P11;P12;P12;P13;P14;P15;P12;P11;');
        Observer.Expect('hostnext', 'Yes|B||U(G);');
        Observer.Expect('hostprevious', 'Yes|A|11|U(G);P11;P12;P13;P14;P15;P11;');
        Observer.Expect('close', '');
        InitLinked(5, 0, 5);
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

    // HIGH 5: B has 3 lines.
    [Test]
    procedure OpenEdit_LinkedAskListHost_BLines3_HostNextThenPrevious()
    var
        Walker: Codeunit "NB534A Walker";
        Host: TestPage "NB534E Linked Ask List Host";
    begin
        Observer.Start();
        Observer.Expect('open', '12|O12;U(G);P12;P13;P14;P15;P12;P11;P12;P12;P13;P14;P15;P12;P11;');
        Observer.Expect('hostnext', 'Yes|B|21|U(G);P21;P22;P23;P21;');
        Observer.Expect('hostprevious', 'Yes|A|11|U(G);P11;P12;P13;P14;P15;P11;');
        Observer.Expect('close', '');
        InitLinked(5, 3, 5);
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

    // HIGH 5: the stored part opened on the first line of A (the cell: the second).
    [Test]
    procedure OpenEdit_LinkedFirstHost_HostNextThenPrevious()
    var
        Walker: Codeunit "NB534A Walker";
        Host: TestPage "NB534E Linked First Host";
    begin
        Observer.Start();
        Observer.Expect('open', '11|O11;U(G);P11;P12;P13;P14;P15;P11;');
        Observer.Expect('hostnext', 'Yes|B|21|U(G);P21;P22;P23;P24;P25;P21;');
        Observer.Expect('hostprevious', 'Yes|A|11|U(G);P11;P12;P13;P14;P15;P11;');
        Observer.Expect('close', '');
        InitLinked(5, 5, 5);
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

    // HIGH 5: the stored part opened on the third line of A: the cells of probe PR 2239 held 3 and 8 lines and the part on the second and the seventh; the third of 5 reads as they do.
    [Test]
    procedure OpenEdit_LinkedThirdHost_HostNextThenPrevious()
    var
        Walker: Codeunit "NB534A Walker";
        Host: TestPage "NB534E Linked Third Host";
    begin
        Observer.Start();
        Observer.Expect('open', '13|O13;U(G);P13;P14;P15;P13;P12;P11;P13;P13;P14;P15;P13;P12;P11;');
        Observer.Expect('hostnext', 'Yes|B|21|U(G);P21;P22;P23;P24;P25;P21;');
        Observer.Expect('hostprevious', 'Yes|A|15|U(G);P15;P14;P13;P12;P11;');
        Observer.Expect('close', 'P15;');
        InitLinked(5, 5, 5);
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

    // HIGH 5: the host's Next twice (it does not come back to the row the part opened on).
    [Test]
    procedure OpenEdit_LinkedAskListHost_HostNextThenNext()
    var
        Walker: Codeunit "NB534A Walker";
        Host: TestPage "NB534E Linked Ask List Host";
    begin
        Observer.Start();
        Observer.Expect('open', '12|O12;U(G);P12;P13;P14;P15;P12;P11;P12;P12;P13;P14;P15;P12;P11;');
        Observer.Expect('hostnext', 'Yes|B|21|U(G);P21;P22;P23;P24;P25;P21;');
        Observer.Expect('hostnext2', 'Yes|C|31|U(G);P31;P32;P33;P34;P35;P31;');
        Observer.Expect('close', '');
        InitLinked(5, 5, 5);
        Host.OpenEdit();
        Host.Close();
        Walker.Take();
        Host.OpenEdit();
        Observer.Observe('open', Host.Lines."No.".Value() + '|' + Walker.Take());
        Observer.Observe('hostnext', Format(Host.Next()) + '|' + Host.Code.Value() + '|' + Host.Lines."No.".Value() + '|' + Walker.Take());
        Observer.Observe('hostnext2', Format(Host.Next()) + '|' + Host.Code.Value() + '|' + Host.Lines."No.".Value() + '|' + Walker.Take());
        Host.Close();
        Observer.Observe('close', Walker.Take());
        Cleanup();
        Observer.Finish();
    end;

    // HIGH 5: the host's Last, then First (it comes back to the first row by First, not Previous).
    [Test]
    procedure OpenEdit_LinkedAskListHost_HostLastThenFirst()
    var
        Walker: Codeunit "NB534A Walker";
        Host: TestPage "NB534E Linked Ask List Host";
    begin
        Observer.Start();
        Observer.Expect('open', '12|O12;U(G);P12;P13;P14;P15;P12;P11;P12;P12;P13;P14;P15;P12;P11;');
        Observer.Expect('hostlast', 'Yes|C|31|U(G);P31;P32;P33;P34;P35;P31;');
        Observer.Expect('hostfirst', 'Yes|A|11|U(G);P11;P12;P13;P14;P15;P11;');
        Observer.Expect('close', '');
        InitLinked(5, 5, 5);
        Host.OpenEdit();
        Host.Close();
        Walker.Take();
        Host.OpenEdit();
        Observer.Observe('open', Host.Lines."No.".Value() + '|' + Walker.Take());
        Observer.Observe('hostlast', Format(Host.Last()) + '|' + Host.Code.Value() + '|' + Host.Lines."No.".Value() + '|' + Walker.Take());
        Observer.Observe('hostfirst', Format(Host.First()) + '|' + Host.Code.Value() + '|' + Host.Lines."No.".Value() + '|' + Walker.Take());
        Host.Close();
        Observer.Observe('close', Walker.Take());
        Cleanup();
        Observer.Finish();
    end;
}


codeunit 70702 "NB534E Round8 Upd1 Tests"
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

    // HIGH 3: the host's action UpdateTrue, a body of the call alone (the cells of probe PR 2201 measured a body that logs and then calls it): main.
    [Test]
    procedure OpenEdit_BodyHost_UpdateTrue_ThenClose()
    var
        Walker: Codeunit "NB534A Walker";
        Host: TestPage "NB534E Body Host";
    begin
        Observer.Start();
        Observer.Expect('open', '2|O2;P2;P3;P4;P5;P6;P7;P8;P9;P10;P11;P12;P13;P14;P15;P16;P17;P18;P19;P20;P21;P2;P1;');
        Observer.Expect('action', '1|P1;P2;P3;P4;P5;P6;P7;P8;P9;P10;P11;P12;P13;P14;P15;P16;P17;P18;P19;P20;P1;');
        Observer.Expect('close', '');
        InitA(30, 2, 0);
        Host.OpenEdit();
        Host.Close();
        Walker.Take();
        Host.OpenEdit();
        Observer.Observe('open', Host.Lines."No.".Value() + '|' + Walker.Take());
        Host.UpdateTrue.Invoke();
        Observer.Observe('action', Host.Lines."No.".Value() + '|' + Walker.Take());
        Host.Close();
        Observer.Observe('close', Walker.Take());
        Cleanup();
        Observer.Finish();
    end;
}

codeunit 70703 "NB534E Round8 Upd2 Tests"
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

    // HIGH 3: the host's action UpdateFalse, a body of the call alone (the cells of probe PR 2201 measured a body that logs and then calls it): main.
    [Test]
    procedure OpenEdit_BodyHost_UpdateFalse_ThenClose()
    var
        Walker: Codeunit "NB534A Walker";
        Host: TestPage "NB534E Body Host";
    begin
        Observer.Start();
        Observer.Expect('open', '2|O2;P2;P3;P4;P5;P6;P7;P8;P9;P10;P11;P12;P13;P14;P15;P16;P17;P18;P19;P20;P21;P2;P1;');
        Observer.Expect('action', '1|P1;P2;P3;P4;P5;P6;P7;P8;P9;P10;P11;P12;P13;P14;P15;P16;P17;P18;P19;P20;P1;');
        Observer.Expect('close', '');
        InitA(30, 2, 0);
        Host.OpenEdit();
        Host.Close();
        Walker.Take();
        Host.OpenEdit();
        Observer.Observe('open', Host.Lines."No.".Value() + '|' + Walker.Take());
        Host.UpdateFalse.Invoke();
        Observer.Observe('action', Host.Lines."No.".Value() + '|' + Walker.Take());
        Host.Close();
        Observer.Observe('close', Walker.Take());
        Cleanup();
        Observer.Finish();
    end;
}
