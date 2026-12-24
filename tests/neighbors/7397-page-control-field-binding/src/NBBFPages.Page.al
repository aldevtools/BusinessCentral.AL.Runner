#pragma warning disable AL0604
page 77312 "NB BF Wizard"
{
    PageType = NavigatePage;
    SourceTable = "NB BF Row";
    ApplicationArea = All;
    UsageCategory = None;
    SourceTableTemporary = true;

    layout
    {
        area(Content)
        {
            field(AmountCtl; Amount)
            {
                CaptionClass = GetAmountCaption();

                trigger OnValidate()
                begin
                    Seen.Set(Format(Amount) + '/' + Format(Rec.Amount));
                end;
            }
        }
    }

    var
        Seen: Codeunit "NB BF Seen";
        Amount: Decimal;

    local procedure GetAmountCaption(): Text
    begin
        exit('3,' + Rec.FieldCaption(Amount));
    end;

    trigger OnOpenPage()
    begin
        Rec."No." := 'T1';
        Rec.Insert(true);
    end;
}

page 77313 "NB BF List"
{
    PageType = List;
    SourceTable = "NB BF Row";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(DescCtl; Description) { }
            }
        }
    }

    var
        Description: Text[50];
}

page 77314 "NB BF Other App Table"
{
    PageType = Card;
    SourceTable = "NB BF Other Row";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            field(AmountCtl; Amount) { }
        }
    }

    var
        Amount: Decimal;
}

page 77319 "NB BF Card"
{
    PageType = Card;
    SourceTable = "NB BF Row";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            field(AmountCtl; Amount) { }
            field(UnitCtl; "Unit Code") { }
        }
    }

    var
        Amount: Decimal;
        "Unit Code": Code[10];
}

page 77334 "NB BF Group"
{
    PageType = Card;
    SourceTable = "NB BF Row";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(G) { field(AmountCtl; Amount) { } }
        }
    }

    var
        Amount: Decimal;
}

page 77335 "NB BF No Page Type"
{
    SourceTable = "NB BF Row";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            field(AmountCtl; Amount) { }
        }
    }

    var
        Amount: Decimal;
}

page 77336 "NB BF Nested Temp"
{
    PageType = Card;
    SourceTable = "NB BF Row";
    ApplicationArea = All;
    UsageCategory = None;
    SourceTableTemporary = true;

    layout
    {
        area(Content)
        {
            group(G) { group(Inner) { field(AmountCtl; Amount) { } } }
        }
    }

    var
        Amount: Decimal;
}

page 77337 "NB BF Grid"
{
    PageType = Card;
    SourceTable = "NB BF Row";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            grid(G) { field(AmountCtl; Amount) { } }
        }
    }

    var
        Amount: Decimal;
}

page 77315 "NB BF No Clash"
{
    PageType = Card;
    SourceTable = "NB BF Row";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            field(AmountCtl; Amount) { }
        }
    }

    var
        Other: Decimal;
}

page 77320 "NB BF Boolean"
{
    PageType = Card;
    SourceTable = "NB BF Row";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            field(ActiveCtl; Active) { }
        }
    }

    var
        Active: Boolean;
}

page 77321 "NB BF Date"
{
    PageType = Card;
    SourceTable = "NB BF Row";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            field(DateCtl; "Due Date") { }
        }
    }

    var
        "Due Date": Date;
}

page 77322 "NB BF Integer"
{
    PageType = Card;
    SourceTable = "NB BF Row";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            field(QtyCtl; Qty) { }
        }
    }

    var
        Qty: Integer;
}

page 77323 "NB BF Text Var"
{
    PageType = Card;
    SourceTable = "NB BF Row";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            field(AmountCtl; Amount) { }
        }
    }

    var
        Amount: Text[30];
}

page 77324 "NB BF Array Var"
{
    PageType = Card;
    SourceTable = "NB BF Row";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            field(AmountCtl; Amount) { }
        }
    }

    var
        Amount: array[2] of Decimal;
}

page 77325 "NB BF Label Var"
{
    PageType = Card;
    SourceTable = "NB BF Row";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            field(DescCtl; Description) { }
        }
    }

    var
        Description: Label 'lbl';
}

page 77326 "NB BF Flow Field"
{
    PageType = Card;
    SourceTable = "NB BF Row";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            field(TotalCtl; Total) { }
        }
    }

    var
        Total: Decimal;
}

page 77327 "NB BF Ext Field"
{
    PageType = Card;
    SourceTable = "NB BF Row";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            field(ExtCtl; "Ext Amount") { }
        }
    }

    var
        "Ext Amount": Decimal;
}

page 77328 "NB BF Protected"
{
    PageType = Card;
    SourceTable = "NB BF Row";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            field(AmountCtl; Amount) { }
        }
    }

    protected var
        Amount: Decimal;
}

page 77329 "NB BF Ext Own Var"
{
    PageType = Card;
    SourceTable = "NB BF Row";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(G) { }
        }
    }
}

page 77330 "NB BF Ext Base Var"
{
    PageType = Card;
    SourceTable = "NB BF Row";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(G) { }
        }
    }

    protected var
        Amount: Decimal;
}

pageextension 77331 "NB BF Ext Own Var Ext" extends "NB BF Ext Own Var"
{
    layout
    {
        addlast(G)
        {
            field(AmountCtl; Amount) { ApplicationArea = All; }
        }
    }

    var
        Amount: Decimal;
}

pageextension 77332 "NB BF Ext Base Var Ext" extends "NB BF Ext Base Var"
{
    layout
    {
        addlast(G)
        {
            field(AmountCtl; Amount) { ApplicationArea = All; }
        }
    }
}
page 77338 "NB BF Table Ext Proc"
{
    PageType = Card;
    SourceTable = "NB BF Proc Row";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            field(AmountCtl; Amount) { }
        }
    }

    var
        Amount: Decimal;
}

page 77339 "NB BF Page Ext Proc"
{
    PageType = Card;
    SourceTable = "NB BF Row";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            field(AmountCtl; Amount) { }
        }
    }

    var
        Amount: Decimal;
}

page 77340 "NB BF Other Ext Proc"
{
    PageType = Card;
    SourceTable = "NB BF Row";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(G) { }
        }
    }

    protected var
        Amount: Decimal;
}

pageextension 77341 "NB BF Page Ext Proc Ext" extends "NB BF Page Ext Proc"
{
    procedure Amount(): Decimal
    begin
        exit(1);
    end;
}

pageextension 77342 "NB BF Other Ext Proc Ctl" extends "NB BF Other Ext Proc"
{
    layout
    {
        addlast(G)
        {
            field(AmountCtl; Amount) { ApplicationArea = All; }
        }
    }
}

pageextension 77343 "NB BF Other Ext Proc Ext" extends "NB BF Other Ext Proc"
{
    procedure Amount(): Decimal
    begin
        exit(1);
    end;
}

page 77346 "NB BF Page Ext Var"
{
    PageType = Card;
    SourceTable = "NB BF Row";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            field(AmountCtl; Amount) { }
        }
    }

    var
        Amount: Decimal;
}

page 77347 "NB BF Other Ext Var"
{
    PageType = Card;
    SourceTable = "NB BF Row";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(G) { }
        }
    }
}

pageextension 77348 "NB BF Page Ext Var Ext" extends "NB BF Page Ext Var"
{
    var
        Amount: Decimal;
}

pageextension 77349 "NB BF Other Ext Var Ctl" extends "NB BF Other Ext Var"
{
    layout
    {
        addlast(G)
        {
            field(UnitCtl; "Unit Code") { ApplicationArea = All; }
        }
    }

    var
        "Unit Code": Code[10];
}

pageextension 77316 "NB BF Other Ext Var Ext" extends "NB BF Other Ext Var"
{
    var
        "Unit Code": Code[10];
}
#pragma warning restore AL0604
