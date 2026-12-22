// Objects of the neighbor app for al-runner issue 10797: parts in the FactBoxes area of a host, in the shapes the cells of
// corpus PRs 2211 and 2229 measure (FbBase, FbList) and in the shapes next to them that the gate leaves to the earlier answer.

table 50100 "NB FB Head"
{
    fields
    {
        field(1; "No."; Code[10]) { }
    }
    keys
    {
        key(PK; "No.") { Clustered = true; }
    }
}

table 50101 "NB FB Line"
{
    fields
    {
        field(1; "No."; Code[10]) { }
        field(2; Head; Code[10]) { }
        field(3; Quantity; Decimal) { }
    }
    keys
    {
        key(PK; "No.") { Clustered = true; }
    }
}

// The CardPart of the cells.
page 50100 "NB FB Line Card"
{
    PageType = CardPart;
    SourceTable = "NB FB Line";
    layout
    {
        area(Content)
        {
            field(Quantity; Rec.Quantity) { ApplicationArea = All; }
            field(NoteField; Note) { ApplicationArea = All; }
            field(Twice; Rec.Quantity * 2) { ApplicationArea = All; }
        }
    }
    var
        Note: Text[30];
}

// The ListPart of the cells.
page 50101 "NB FB Lines"
{
    PageType = ListPart;
    SourceTable = "NB FB Line";
    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(Quantity; Rec.Quantity) { ApplicationArea = All; }
                field(NoteField; Note) { ApplicationArea = All; }
            }
        }
    }
    var
        Note: Text[30];
}

// A CardPart whose OnOpenPage sets CurrPage.Editable(true): no cell.
page 50102 "NB FB Line Card Code"
{
    PageType = CardPart;
    SourceTable = "NB FB Line";
    layout
    {
        area(Content)
        {
            field(Quantity; Rec.Quantity) { ApplicationArea = All; }
            field(NoteField; Note) { ApplicationArea = All; }
        }
    }
    var
        Note: Text[30];

    trigger OnOpenPage()
    begin
        CurrPage.Editable(true);
    end;
}

// A page of type Card shown as a part: no cell.
page 50103 "NB FB Line Card Page"
{
    PageType = Card;
    SourceTable = "NB FB Line";
    layout
    {
        area(Content)
        {
            field(Quantity; Rec.Quantity) { ApplicationArea = All; }
            field(NoteField; Note) { ApplicationArea = All; }
        }
    }
    var
        Note: Text[30];
}

// A CardPart without a source table: no cell here.
page 50106 "NB FB Note Card"
{
    PageType = CardPart;
    layout
    {
        area(Content)
        {
            field(NoteField; Note) { ApplicationArea = All; }
        }
    }
    var
        Note: Text[30];
}

// A Card with a source table and FactBoxes.
page 50104 "NB FB Card"
{
    PageType = Card;
    SourceTable = "NB FB Head";
    layout
    {
        area(Content)
        {
            field("No."; Rec."No.") { ApplicationArea = All; }
        }
        area(FactBoxes)
        {
            // The measured shapes.
            part(FbBase; "NB FB Line Card")
            {
                ApplicationArea = All;
                SubPageLink = Head = field("No.");
            }
            part(FbList; "NB FB Lines")
            {
                ApplicationArea = All;
                SubPageLink = Head = field("No.");
            }
            // No cell: a SubPageView, a const link, another property of the part control.
            part(FbView; "NB FB Line Card")
            {
                ApplicationArea = All;
                SubPageLink = Head = field("No.");
                SubPageView = where(Quantity = filter(> 0));
            }
            part(FbConst; "NB FB Line Card")
            {
                ApplicationArea = All;
                SubPageLink = Head = const('H1');
            }
            part(FbUpdate; "NB FB Line Card")
            {
                ApplicationArea = All;
                SubPageLink = Head = field("No.");
                UpdatePropagation = Both;
            }
            // No cell: part code that sets its Editable, a Card page as a part.
            part(FbCode; "NB FB Line Card Code")
            {
                ApplicationArea = All;
                SubPageLink = Head = field("No.");
            }
            part(FbCardPage; "NB FB Line Card Page")
            {
                ApplicationArea = All;
                SubPageLink = Head = field("No.");
            }
            part(FbNoSrc; "NB FB Note Card")
            {
                ApplicationArea = All;
            }
            // A CardPart behind a part control that says Editable = true (review round 4).
            part(FbTrue; "NB FB Line Card")
            {
                ApplicationArea = All;
                SubPageLink = Head = field("No.");
                Editable = true;
            }
            // A ListPart behind a part control that says Editable = true: no cell has a literal on a ListPart; main's answer stays.
            part(FbListTrue; "NB FB Lines")
            {
                ApplicationArea = All;
                SubPageLink = Head = field("No.");
                Editable = true;
            }
            // A CardPart and a ListPart behind a part control that says Editable = false: main's pinned gate answers a field No.
            part(FbCardFalse; "NB FB Line Card")
            {
                ApplicationArea = All;
                SubPageLink = Head = field("No.");
                Editable = false;
            }
            part(FbListFalse; "NB FB Lines")
            {
                ApplicationArea = All;
                SubPageLink = Head = field("No.");
                Editable = false;
            }
        }
    }
}

// A Worksheet host: no cell.
page 50105 "NB FB Worksheet"
{
    PageType = Worksheet;
    SourceTable = "NB FB Head";
    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field("No."; Rec."No.") { ApplicationArea = All; }
            }
        }
        area(FactBoxes)
        {
            part(FbBase; "NB FB Line Card")
            {
                ApplicationArea = All;
                SubPageLink = Head = field("No.");
            }
        }
    }
}

// A List host: no cell opens it with OpenNew.
page 50107 "NB FB List"
{
    PageType = List;
    SourceTable = "NB FB Head";
    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field("No."; Rec."No.") { ApplicationArea = All; }
            }
        }
        area(FactBoxes)
        {
            part(FbBase; "NB FB Line Card")
            {
                ApplicationArea = All;
                SubPageLink = Head = field("No.");
            }
            // A part control that says Editable = false: the cells read one only on a Card with a source table (review round 3).
            part(FbFalse; "NB FB Line Card")
            {
                ApplicationArea = All;
                SubPageLink = Head = field("No.");
                Editable = false;
            }
            // A CardPart behind a part control that says Editable = true (review round 4).
            part(FbTrue; "NB FB Line Card")
            {
                ApplicationArea = All;
                SubPageLink = Head = field("No.");
                Editable = true;
            }
        }
    }
}

// A CardPart on a temporary source table: no cell.
page 50108 "NB FB Temp Line Card"
{
    PageType = CardPart;
    SourceTable = "NB FB Line";
    SourceTableTemporary = true;
    layout
    {
        area(Content)
        {
            field(Quantity; Rec.Quantity) { ApplicationArea = All; }
            field(NoteField; Note) { ApplicationArea = All; }
        }
    }
    var
        Note: Text[30];
}

// The CardPart of the cells, but extended by a page extension (`NB FB Ext Line Card Ext`): no cell.
page 50109 "NB FB Ext Line Card"
{
    PageType = CardPart;
    SourceTable = "NB FB Line";
    layout
    {
        area(Content)
        {
            field(Quantity; Rec.Quantity) { ApplicationArea = All; }
        }
    }
}

pageextension 50100 "NB FB Ext Line Card Ext" extends "NB FB Ext Line Card"
{
    layout
    {
        addlast(Content)
        {
            field(ExtNote; ExtNote) { ApplicationArea = All; }
        }
    }
    var
        ExtNote: Text[30];
}

// A Card whose FactBoxes show the temporary and the extended CardPart.
page 50110 "NB FB Other Parts Card"
{
    PageType = Card;
    SourceTable = "NB FB Head";
    layout
    {
        area(Content)
        {
            field("No."; Rec."No.") { ApplicationArea = All; }
        }
        area(FactBoxes)
        {
            part(FbTemp; "NB FB Temp Line Card")
            {
                ApplicationArea = All;
                SubPageLink = Head = field("No.");
            }
            part(FbExtPart; "NB FB Ext Line Card")
            {
                ApplicationArea = All;
                SubPageLink = Head = field("No.");
            }
        }
    }
}

// A Card that says Editable = false, with the CardPart of the cells (review round 2).
page 50111 "NB FB RO Card"
{
    PageType = Card;
    SourceTable = "NB FB Head";
    Editable = false;
    layout
    {
        area(Content)
        {
            field("No."; Rec."No.") { ApplicationArea = All; }
        }
        area(FactBoxes)
        {
            part(FbBase; "NB FB Line Card")
            {
                ApplicationArea = All;
                SubPageLink = Head = field("No.");
            }
            // A part control that says Editable = false: the cells read one only on a Card with a source table (review round 3).
            part(FbFalse; "NB FB Line Card")
            {
                ApplicationArea = All;
                SubPageLink = Head = field("No.");
                Editable = false;
            }
            // A part control that says Editable = true on a Card that says Editable = false: no cell.
            part(FbTrue; "NB FB Line Card")
            {
                ApplicationArea = All;
                SubPageLink = Head = field("No.");
                Editable = true;
            }
        }
    }
}

// A Card without a source table that says Editable = false, with the CardPart of the cells, unlinked (review round 2).
page 50112 "NB FB RO NoSrc Card"
{
    PageType = Card;
    Editable = false;
    layout
    {
        area(FactBoxes)
        {
            part(FbBase; "NB FB Line Card")
            {
                ApplicationArea = All;
            }
        }
    }
}
