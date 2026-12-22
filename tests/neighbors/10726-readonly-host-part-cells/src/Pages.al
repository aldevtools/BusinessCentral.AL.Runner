table 51300 "N26 Line"
{
    fields
    {
        field(1; "No."; Code[20]) { }
        field(2; Qty; Decimal) { }
        field(3; Head; Code[10]) { }
    }
    keys { key(PK; "No.") { Clustered = true; } }
}

table 51301 "N26 Head"
{
    fields { field(1; "No."; Code[10]) { } }
    keys { key(PK; "No.") { Clustered = true; } }
}

page 51302 "N26 Cells"
{
    PageType = ListPart;
    SourceTable = "N26 Line";
    InsertAllowed = false;
    DeleteAllowed = false;
    layout { area(Content) { repeater(Rows) {
                field("No."; Rec."No.") { Editable = false; }
                field(Qty; Rec.Qty) { }
                field(Plain; PlainCell) { }
                field(PlainOwnOn; PlainOnCell) { Editable = true; }
                field(Cell1; CellData[1]) { }
                field(TimeCell; TimeData[1]) { }
                field(ExprCell; Format(PlainCell)) { }
                field(PlainEnOff; PlainCell) { Enabled = false; }
            } } }
    var
        PlainCell: Decimal;
        PlainOnCell: Decimal;
        CellData: array[3] of Decimal;
        TimeData: array[3] of Time;
}

page 51303 "N26 Card Cells"
{
    PageType = CardPart;
    SourceTable = "N26 Line";
    InsertAllowed = false;
    DeleteAllowed = false;
    layout { area(Content) { group(Fields) {
                field("No."; Rec."No.") { Editable = false; }
                field(Qty; Rec.Qty) { }
                field(Plain; PlainCell) { }
                field(PlainOwnOn; PlainOnCell) { Editable = true; }
                field(Cell1; CellData[1]) { }
                field(TimeCell; TimeData[1]) { }
                field(ExprCell; Format(PlainCell)) { }
                field(PlainEnOff; PlainCell) { Enabled = false; }
            } } }
    var
        PlainCell: Decimal;
        PlainOnCell: Decimal;
        CellData: array[3] of Decimal;
        TimeData: array[3] of Time;
}

page 51304 "N26 Ed Cells"
{
    PageType = ListPart;
    SourceTable = "N26 Line";
    InsertAllowed = false;
    DeleteAllowed = false;
    Editable = true;
    layout { area(Content) { repeater(Rows) {
                field("No."; Rec."No.") { Editable = false; }
                field(Qty; Rec.Qty) { }
                field(Plain; PlainCell) { }
                field(PlainOwnOn; PlainOnCell) { Editable = true; }
                field(Cell1; CellData[1]) { }
                field(TimeCell; TimeData[1]) { }
                field(ExprCell; Format(PlainCell)) { }
                field(PlainEnOff; PlainCell) { Enabled = false; }
            } } }
    var
        PlainCell: Decimal;
        PlainOnCell: Decimal;
        CellData: array[3] of Decimal;
        TimeData: array[3] of Time;
}

page 51305 "N26 Ext Cells"
{
    PageType = ListPart;
    SourceTable = "N26 Line";
    InsertAllowed = false;
    DeleteAllowed = false;
    layout { area(Content) { repeater(Rows) {
                field("No."; Rec."No.") { Editable = false; }
                field(Qty; Rec.Qty) { }
                field(Plain; PlainCell) { }
                field(PlainOwnOn; PlainOnCell) { Editable = true; }
                field(Cell1; CellData[1]) { }
                field(TimeCell; TimeData[1]) { }
                field(ExprCell; Format(PlainCell)) { }
                field(PlainEnOff; PlainCell) { Enabled = false; }
            } } }
    var
        PlainCell: Decimal;
        PlainOnCell: Decimal;
        CellData: array[3] of Decimal;
        TimeData: array[3] of Time;
}

page 51322 "N26 RO Cells"
{
    PageType = ListPart;
    SourceTable = "N26 Line";
    InsertAllowed = false;
    DeleteAllowed = false;
    Editable = false;
    layout { area(Content) { repeater(Rows) {
                field("No."; Rec."No.") { Editable = false; }
                field(Qty; Rec.Qty) { }
                field(Plain; PlainCell) { }
                field(PlainOwnOn; PlainOnCell) { Editable = true; }
                field(Cell1; CellData[1]) { }
                field(TimeCell; TimeData[1]) { }
                field(ExprCell; Format(PlainCell)) { }
                field(PlainEnOff; PlainCell) { Enabled = false; }
            } } }
    var
        PlainCell: Decimal;
        PlainOnCell: Decimal;
        CellData: array[3] of Decimal;
        TimeData: array[3] of Time;
}

page 51323 "N26 Code Cells"
{
    PageType = ListPart;
    SourceTable = "N26 Line";
    InsertAllowed = false;
    DeleteAllowed = false;
    layout { area(Content) { repeater(Rows) {
                field("No."; Rec."No.") { Editable = false; }
                field(Qty; Rec.Qty) { }
                field(Plain; PlainCell) { }
                field(PlainOwnOn; PlainOnCell) { Editable = true; }
                field(Cell1; CellData[1]) { }
                field(TimeCell; TimeData[1]) { }
                field(ExprCell; Format(PlainCell)) { }
                field(PlainEnOff; PlainCell) { Enabled = false; }
            } } }
    trigger OnOpenPage() begin CurrPage.Editable(true); end;

    var
        PlainCell: Decimal;
        PlainOnCell: Decimal;
        CellData: array[3] of Decimal;
        TimeData: array[3] of Time;
}

page 51324 "N26 RO Code Host"
{
    PageType = Card;
    Editable = false;
    layout
    {
        area(Content)
        {
            group(General)
            {
                field(HostPlain; HostPlainCell) { }
            }
            part(Cells; "N26 Cells") { }
        }
    }
    trigger OnOpenPage() begin CurrPage.Editable(true); end;

    var
        HostPlainCell: Decimal;
}

pageextension 51306 "N26 Ext Cells Ext" extends "N26 Ext Cells"
{
    layout { addlast(Rows) { field(ExtPlain; ExtCell) { } } }
    var ExtCell: Decimal;
}

page 51307 "N26 RO Host"
{
    PageType = Card;
    Editable = false;
    layout
    {
        area(Content)
        {
            group(General)
            {
                field(HostPlain; HostPlainCell) { }
            }
            part(Cells; "N26 Cells") { }
            part(CardCells; "N26 Card Cells") { }
            part(EdCells; "N26 Ed Cells") { }
            part(CellsEdOn; "N26 Cells") { Editable = true; }
            part(ExtCells; "N26 Ext Cells") { }
            part(EnOffCells; "N26 Cells") { Enabled = false; }
            part(EdVarCells; "N26 Cells") { Editable = HostTrue; }
            part(RoCells; "N26 RO Cells") { }
            part(CodeCells; "N26 Code Cells") { }
            part(EdOffCells; "N26 Cells") { Editable = false; }
            group(Inner) {
                part(GrpCells; "N26 Cells") { }
            }
        }
        area(FactBoxes) {
            part(FbCells; "N26 Cells") { }
        }
    }
    trigger OnInit() begin HostTrue := true; end;

    var
        HostPlainCell: Decimal;
        HostTrue: Boolean;
}

page 51308 "N26 RO Src Host"
{
    PageType = Card;
    SourceTable = "N26 Head";
    Editable = false;
    layout
    {
        area(Content)
        {
            group(General)
            {
                field(HostNo; Rec."No.") { }
                field(HostPlain; HostPlainCell) { }
            }
            part(Linked; "N26 Cells") { SubPageLink = Head = field("No."); }
        }
    }
    var
        HostPlainCell: Decimal;
}

page 51309 "N26 RO Doc Host"
{
    PageType = Document;
    SourceTable = "N26 Head";
    Editable = false;
    layout
    {
        area(Content)
        {
            group(General)
            {
                field(HostNo; Rec."No.") { }
                field(HostPlain; HostPlainCell) { }
            }
            part(Linked; "N26 Cells") { SubPageLink = Head = field("No."); }
        }
    }
    var
        HostPlainCell: Decimal;
}

page 51310 "N26 RO Plus Host"
{
    PageType = ListPlus;
    SourceTable = "N26 Head";
    Editable = false;
    layout
    {
        area(Content)
        {
            group(General)
            {
                field(HostNo; Rec."No.") { }
                field(HostPlain; HostPlainCell) { }
            }
            part(Linked; "N26 Cells") { SubPageLink = Head = field("No."); }
        }
    }
    var
        HostPlainCell: Decimal;
}

page 51311 "N26 Locked Host"
{
    PageType = Card;
    layout
    {
        area(Content)
        {
            group(General)
            {
                field(HostPlain; HostPlainCell) { }
            }
            part(Cells; "N26 Cells") { }
        }
    }
    trigger OnOpenPage() begin CurrPage.Editable(false); end;

    var
        HostPlainCell: Decimal;
}

page 51312 "N26 Host"
{
    PageType = Card;
    layout
    {
        area(Content)
        {
            group(General)
            {
                field(HostPlain; HostPlainCell) { }
            }
            part(Cells; "N26 Cells") { }
        }
    }
    var
        HostPlainCell: Decimal;
}

page 51313 "N26 RO Sheet Host"
{
    PageType = Worksheet;
    SourceTable = "N26 Head";
    Editable = false;
    layout
    {
        area(Content)
        {
            group(General)
            {
                field(HostNo; Rec."No.") { }
                field(HostPlain; HostPlainCell) { }
            }
            part(Linked; "N26 Cells") { SubPageLink = Head = field("No."); }
        }
    }
    var
        HostPlainCell: Decimal;
}

page 51314 "N26 Nest"
{
    PageType = CardPart;
    layout { area(Content) { part(Inner; "N26 Cells") { } } }
}

page 51315 "N26 RO Nest Host"
{
    PageType = Card;
    Editable = false;
    layout
    {
        area(Content)
        {
            group(General)
            {
                field(HostPlain; HostPlainCell) { }
            }
            part(Nest; "N26 Nest") { }
        }
    }
    var
        HostPlainCell: Decimal;
}

page 51320 "N26 List Cells"
{
    PageType = List;
    SourceTable = "N26 Line";
    layout { area(Content) { repeater(Rows) { field(Plain; PlainCell) { } } } }
    var PlainCell: Decimal;
}

page 51321 "N26 RO List Part Host"
{
    PageType = Card;
    Editable = false;
    layout
    {
        area(Content)
        {
            group(General)
            {
                field(HostPlain; HostPlainCell) { }
            }
            part(Cells; "N26 List Cells") { }
        }
    }
    var
        HostPlainCell: Decimal;
}

page 51316 "N26 RO Ext Host"
{
    PageType = Card;
    Editable = false;
    layout
    {
        area(Content)
        {
            group(General)
            {
                field(HostPlain; HostPlainCell) { }
            }
            part(Cells; "N26 Cells") { }
        }
    }
    var
        HostPlainCell: Decimal;
}

pageextension 51317 "N26 RO Ext Host Ext" extends "N26 RO Ext Host"
{
    layout { addlast(General) { field(ExtHostPlain; ExtHostCell) { } } }
    var ExtHostCell: Decimal;
}

page 51328 "N26 Plain Cells"
{
    PageType = ListPart;
    SourceTable = "N26 Line";
    layout { area(Content) { repeater(Rows) {
                field("No."; Rec."No.") { Editable = false; }
                field(Qty; Rec.Qty) { }
                field(Plain; PlainCell) { }
            } } }
    var
        PlainCell: Decimal;
}

page 51329 "N26 Init Cells"
{
    PageType = ListPart;
    SourceTable = "N26 Line";
    InsertAllowed = false;
    DeleteAllowed = false;
    layout { area(Content) { repeater(Rows) {
                field("No."; Rec."No.") { Editable = false; }
                field(Qty; Rec.Qty) { }
                field(Plain; PlainCell) { }
            } } }
    trigger OnInit() begin CurrPage.Editable(true); end;

    var
        PlainCell: Decimal;
}

page 51330 "N26 Row Code Cells"
{
    PageType = ListPart;
    SourceTable = "N26 Line";
    InsertAllowed = false;
    DeleteAllowed = false;
    layout { area(Content) { repeater(Rows) {
                field("No."; Rec."No.") { Editable = false; }
                field(Qty; Rec.Qty) { }
                field(Plain; PlainCell) { }
            } } }
    trigger OnAfterGetCurrRecord() begin CurrPage.Editable(true); end;

    var
        PlainCell: Decimal;
}

page 51327 "N26 Var Off Cells"
{
    PageType = ListPart;
    SourceTable = "N26 Line";
    InsertAllowed = false;
    DeleteAllowed = false;
    layout { area(Content) { repeater(Rows) {
                field("No."; Rec."No.") { Editable = false; }
                field(Qty; Rec.Qty) { }
                field(Plain; PlainCell) { }
                field(PlainEnVarOff; PlainCell) { Enabled = IsFalse; }
            } } }
    var
        PlainCell: Decimal;
        IsFalse: Boolean;
}

page 51325 "N26 RO Mix Host"
{
    PageType = Card;
    Editable = false;
    layout
    {
        area(Content)
        {
            group(General)
            {
                field(HostPlain; HostPlainCell) { }
            }
            part(EnFalseCells; "N26 Cells") { Enabled = HostFalse; }
            part(VisLitCells; "N26 Cells") { Visible = true; }
            group(Locked)
            {
                Editable = false;
                part(LockedGrpCells; "N26 Cells") { }
            }
            part(PlainPageCells; "N26 Plain Cells") { }
            part(InitCells; "N26 Init Cells") { }
            part(RowCodeCells; "N26 Row Code Cells") { }
            part(VarOffCells; "N26 Var Off Cells") { }
        }
    }
    var
        HostPlainCell: Decimal;
        HostFalse: Boolean;
}

page 51326 "N26 RO Init Host"
{
    PageType = Card;
    Editable = false;
    layout { area(Content) { part(Cells; "N26 Cells") { } } }
    trigger OnInit() begin CurrPage.Editable(true); end;
}

page 51331 "N26 RO Row Host"
{
    PageType = Card;
    SourceTable = "N26 Head";
    Editable = false;
    layout { area(Content) { part(Cells; "N26 Cells") { } } }
}
