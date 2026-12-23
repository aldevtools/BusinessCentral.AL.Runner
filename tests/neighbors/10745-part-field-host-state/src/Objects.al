// The objects of the neighbor tests of al-runner issue 10745 (al-vm pages/part_host_state.rs): hosts whose groups, rows and
// open the probes vary, and the neighbors no probe measures (a FactBox, a locked host, a List host, a part of a part).
table 50740 "NPH Head"
{
    fields
    {
        field(1; "No."; Code[20]) { }
    }
    keys
    {
        key(PK; "No.") { Clustered = true; }
    }
}

table 50741 "NPH Line"
{
    fields
    {
        field(1; "No."; Code[20]) { }
        field(2; Head; Code[20]) { }
        field(3; Quantity; Decimal) { }
    }
    keys
    {
        key(PK; "No.") { Clustered = true; }
    }
}

page 50742 "NPH Lines"
{
    PageType = ListPart;
    SourceTable = "NPH Line";
    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(Quantity; Rec.Quantity) { }
                field(NoteField; Note) { }
                field(QtyTrue; Rec.Quantity) { Editable = true; Enabled = true; }
            }
        }
    }
    actions
    {
        area(Processing)
        {
            action(Mark) { trigger OnAction() begin end; }
        }
    }
    var
        Note: Text[30];
}

page 50743 "NPH Line Card"
{
    PageType = CardPart;
    SourceTable = "NPH Line";
    layout
    {
        area(Content)
        {
            field(Quantity; Rec.Quantity) { }
            field(NoteField; Note) { }
            field(QtyTrue; Rec.Quantity) { Editable = true; }
        }
    }
    var
        Note: Text[30];
}

page 50744 "NPH Card"
{
    PageType = Card;
    SourceTable = "NPH Head";
    layout
    {
        area(Content)
        {
            field(No; Rec."No.") { }
            part(Plain; "NPH Lines") { SubPageLink = Head = field("No."); }
            group(GrpOff)
            {
                Editable = false;
                part(Off; "NPH Lines") { SubPageLink = Head = field("No."); }
                part(OffCard; "NPH Line Card") { SubPageLink = Head = field("No."); }
            }
            group(GrpEnOff)
            {
                Enabled = false;
                part(EnOff; "NPH Lines") { SubPageLink = Head = field("No."); }
            }
            group(GrpOuter)
            {
                Editable = false;
                group(GrpInner)
                {
                    Editable = true;
                    part(OffInnerOn; "NPH Lines") { SubPageLink = Head = field("No."); }
                }
            }
            group(GrpCtl)
            {
                Editable = false;
                part(OffCtlTrue; "NPH Lines") { SubPageLink = Head = field("No."); Editable = true; }
            }
            group(GrpFlag)
            {
                Editable = Flag;
                part(FlagOff; "NPH Lines") { SubPageLink = Head = field("No."); }
            }
            part(CardP; "NPH Line Card") { SubPageLink = Head = field("No."); }
        }
        area(FactBoxes)
        {
            part(FactBox; "NPH Line Card") { SubPageLink = Head = field("No."); }
        }
    }
    actions
    {
        area(Processing)
        {
            action(Relock) { trigger OnAction() begin CurrPage.Editable(false); end; }
        }
    }
    trigger OnAfterGetRecord()
    begin
        Flag := false;
    end;

    var
        Flag: Boolean;
}

pageextension 50745 "NPH Card Ext" extends "NPH Card"
{
    layout
    {
        addlast(GrpOff)
        {
            part(ExtOff; "NPH Lines") { SubPageLink = Head = field("No."); }
        }
    }
}

page 50746 "NPH Card Locked"
{
    PageType = Card;
    SourceTable = "NPH Head";
    layout
    {
        area(Content)
        {
            field(No; Rec."No.") { }
            group(GrpOff)
            {
                Editable = false;
                part(Off; "NPH Lines") { SubPageLink = Head = field("No."); }
            }
            part(CardP; "NPH Line Card") { SubPageLink = Head = field("No."); }
        }
    }
    trigger OnOpenPage()
    begin
        CurrPage.Editable(false);
    end;
}

page 50747 "NPH ListPlus"
{
    PageType = ListPlus;
    SourceTable = "NPH Head";
    layout
    {
        area(Content)
        {
            repeater(Heads) { field(No; Rec."No.") { } }
            group(GrpOff)
            {
                Editable = false;
                part(Off; "NPH Lines") { SubPageLink = Head = field("No."); }
            }
        }
    }
}

page 50748 "NPH Document"
{
    PageType = Document;
    SourceTable = "NPH Head";
    layout
    {
        area(Content)
        {
            field(No; Rec."No.") { }
            group(GrpOff)
            {
                Editable = false;
                part(Off; "NPH Lines") { SubPageLink = Head = field("No."); }
            }
            part(CardP; "NPH Line Card") { SubPageLink = Head = field("No."); }
        }
    }
}

page 50749 "NPH NoSrc"
{
    PageType = Card;
    layout
    {
        area(Content)
        {
            field(HostNote; Note) { }
            part(Lines; "NPH Lines") { }
            part(CardP; "NPH Line Card") { }
            group(GrpOff)
            {
                Editable = false;
                part(Off; "NPH Lines") { }
                part(OffConst; "NPH Lines") { SubPageLink = Head = const('H1'); }
                part(OffEdExpr; "NPH Lines") { Editable = Flag; }
            }
            part(LinesLocked; "NPH Lines Locked By Code") { }
            part(LinesView; "NPH Lines") { SubPageView = where(Quantity = filter(<> 99)); }
        }
        area(FactBoxes)
        {
            part(FactBox; "NPH Lines") { }
        }
    }
    actions
    {
        area(Processing)
        {
            action(Relock) { trigger OnAction() begin CurrPage.Editable(false); end; }
        }
    }
    trigger OnOpenPage()
    begin
        Flag := true;
    end;

    var
        Note: Text[30];
        Flag: Boolean;
}

page 50750 "NPH NoSrc Locked By Code"
{
    PageType = Card;
    layout
    {
        area(Content)
        {
            part(Lines; "NPH Lines") { }
        }
    }
    trigger OnOpenPage()
    begin
        CurrPage.Editable(false);
    end;
}

page 50751 "NPH NoSrc Ed False"
{
    PageType = Card;
    Editable = false;
    layout
    {
        area(Content)
        {
            part(Lines; "NPH Lines") { }
            part(CardP; "NPH Line Card") { }
        }
    }
}

page 50752 "NPH Src Ed False"
{
    PageType = Card;
    SourceTable = "NPH Head";
    Editable = false;
    layout
    {
        area(Content)
        {
            field(No; Rec."No.") { }
            part(Lines; "NPH Lines") { SubPageLink = Head = field("No."); }
        }
    }
}

page 50753 "NPH NoSrc List"
{
    PageType = List;
    layout
    {
        area(Content)
        {
            part(Lines; "NPH Lines") { }
        }
    }
}

// A ListPart whose own OnOpenPage calls CurrPage.Editable(false).
page 50754 "NPH Lines Locked By Code"
{
    PageType = ListPart;
    SourceTable = "NPH Line";
    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(Quantity; Rec.Quantity) { }
            }
        }
    }
    trigger OnOpenPage()
    begin
        CurrPage.Editable(false);
    end;
}

// The part controls and links the cells of each rule do not have (review round 1 of PR 10769).
page 50755 "NPH Card Shapes"
{
    PageType = Card;
    SourceTable = "NPH Head";
    layout
    {
        area(Content)
        {
            field(No; Rec."No.") { }
            group(GrpOffView)
            {
                Editable = false;
                part(OffView; "NPH Lines") { SubPageLink = Head = field("No."); SubPageView = where(Quantity = filter(<> 99)); }
                part(OffCardView; "NPH Line Card") { SubPageLink = Head = field("No."); SubPageView = where(Quantity = filter(<> 99)); }
            }
            group(GrpOffConst)
            {
                Editable = false;
                part(OffConst; "NPH Lines") { SubPageLink = Head = const('H1'); }
            }
            group(GrpOffEnTrue)
            {
                Editable = false;
                part(OffEnTrue; "NPH Lines") { SubPageLink = Head = field("No."); Enabled = true; }
            }
            group(GrpEnOffEdTrue)
            {
                Enabled = false;
                part(EnOffEdTrue; "NPH Lines") { SubPageLink = Head = field("No."); Editable = true; }
            }
            part(CardConst; "NPH Line Card") { SubPageLink = Head = const('H2'); }
        }
    }
}

pageextension 50756 "NPH Card Shapes Ext" extends "NPH Card Shapes"
{
    layout
    {
        addlast(Content)
        {
            part(ExtCard; "NPH Line Card") { SubPageLink = Head = field("No."); }
        }
    }
}

page 50757 "NPH Doc NoSrc Ed False"
{
    PageType = Document;
    Editable = false;
    layout
    {
        area(Content)
        {
            part(Lines; "NPH Lines") { }
        }
    }
}

pageextension 50758 "NPH NoSrc Ext" extends "NPH NoSrc"
{
    layout
    {
        addlast(Content)
        {
            part(ExtLines; "NPH Lines") { }
        }
    }
}
