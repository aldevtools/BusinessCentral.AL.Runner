// Pages for the neighbors of al-runner issue 10710: Editable() of a control bound to an element of a page array.
table 51240 "NAE Row"
{
    fields { field(1; "No."; Code[20]) { } }
    keys { key(PK; "No.") { Clustered = true; } }
}

enum 51241 "NAE Kind" { value(0; First) { } value(1; Second) { } }

// The reported part, with an element of each type: the measured ones and some the probe did not measure.
page 51242 "NAE Cells"
{
    PageType = ListPart;
    SourceTable = "NAE Row";
    InsertAllowed = false;
    DeleteAllowed = false;
    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field("No."; Rec."No.") { Editable = false; }
                field(Plain; PlainCell) { }
                field(Dec; DecData[1]) { }
                field(Int; IntData[2]) { }
                field(Txt; TextData[2]) { }
                field(Cod; CodeData[2]) { }
                field(Bool; BoolData[2]) { }
                field(Dat; DateData[2]) { }
                field(Opt; OptData[2]) { }
                field(Tim; TimeData[2]) { }
                field(Gid; GuidData[2]) { }
                field(Dtm; DateTimeData[2]) { }
                field(Enm; EnumData[2]) { }
                field(OwnOff; DecData[2]) { Editable = false; }
                field(OwnOn; DecData[3]) { Editable = true; }
                field(ByIndex; DecData[Column]) { }
                field(Grid; GridData[1, 2]) { }
            }
        }
    }
    trigger OnAfterGetRecord()
    begin
        Column := 1;
        DecData[1] := 8;
    end;
    var
        DecData: array[12] of Decimal;
        IntData: array[3] of Integer;
        TextData: array[3] of Text[30];
        CodeData: array[3] of Code[20];
        BoolData: array[3] of Boolean;
        DateData: array[3] of Date;
        OptData: array[3] of Option A,B,C;
        TimeData: array[3] of Time;
        GuidData: array[3] of Guid;
        DateTimeData: array[3] of DateTime;
        EnumData: array[3] of Enum "NAE Kind";
        GridData: array[2, 3] of Decimal;
        PlainCell: Decimal;
        Column: Integer;
}

page 51243 "NAE Card Host"
{
    PageType = Card;
    layout { area(Content) { group(G) { field(Reason; ReasonText) { } } part(Cells; "NAE Cells") { } } }
    var ReasonText: Text[100];
}

page 51244 "NAE RO Card Host"
{
    PageType = Card;
    Editable = false;
    layout { area(Content) { part(Cells; "NAE Cells") { } } }
}

page 51245 "NAE Document Host"
{
    PageType = Document;
    SourceTable = "NAE Row";
    layout { area(Content) { group(G) { field("No."; Rec."No.") { } } part(Cells; "NAE Cells") { } } }
}

page 51246 "NAE Var Part Host"
{
    PageType = Card;
    layout { area(Content) { part(Cells; "NAE Cells") { Editable = PartEditable; } } }
    trigger OnOpenPage()
    begin
        PartEditable := true;
    end;
    var PartEditable: Boolean;
}

page 51247 "NAE Card Cells"
{
    PageType = CardPart;
    SourceTable = "NAE Row";
    layout { area(Content) { group(G) { field(Dec; DecData[1]) { } } } }
    var DecData: array[3] of Decimal;
}

page 51248 "NAE Card Part Host"
{
    PageType = Card;
    layout { area(Content) { part(Cells; "NAE Card Cells") { } } }
}

page 51249 "NAE Own Card"
{
    PageType = Card;
    layout
    {
        area(Content)
        {
            group(G) { field(Dec; DecData[1]) { } field(Tim; TimeData[1]) { } }
            group(Locked) { Editable = false; field(LockedDec; DecData[2]) { } }
        }
    }
    var DecData: array[3] of Decimal; TimeData: array[3] of Time;
}

page 51250 "NAE Locked Card"
{
    PageType = Card;
    layout { area(Content) { group(G) { field(Dec; DecData[1]) { } } } }
    trigger OnOpenPage()
    begin
        CurrPage.Editable(false);
    end;
    var DecData: array[3] of Decimal;
}

page 51251 "NAE List"
{
    PageType = List;
    SourceTable = "NAE Row";
    layout { area(Content) { repeater(R) { field("No."; Rec."No.") { } field(Dec; DecData[1]) { } } } }
    var DecData: array[3] of Decimal;
}

page 51252 "NAE RO List"
{
    PageType = List;
    SourceTable = "NAE Row";
    Editable = false;
    layout { area(Content) { repeater(R) { field("No."; Rec."No.") { } field(Dec; DecData[1]) { } } } }
    var DecData: array[3] of Decimal;
}

page 51253 "NAE Sheet"
{
    PageType = Worksheet;
    SourceTable = "NAE Row";
    layout { area(Content) { repeater(R) { field("No."; Rec."No.") { } field(Dec; DecData[1]) { } } } }
    var DecData: array[3] of Decimal;
}

// Page code that sets CurrPage.Editable where the probe did not measure it, and page extensions: the head refuses these.
page 51254 "NAE Init Card"
{
    PageType = Card;
    layout { area(Content) { group(G) { field(Dec; DecData[1]) { } } } }
    trigger OnInit()
    begin
        CurrPage.Editable(false);
    end;
    var DecData: array[3] of Decimal;
}

page 51255 "NAE Current Card"
{
    PageType = Card;
    SourceTable = "NAE Row";
    layout { area(Content) { group(G) { field("No."; Rec."No.") { } field(Dec; DecData[1]) { } } } }
    trigger OnAfterGetCurrRecord()
    begin
        CurrPage.Editable(false);
    end;
    var DecData: array[3] of Decimal;
}

page 51256 "NAE Action Card"
{
    PageType = Card;
    layout { area(Content) { group(G) { field(Dec; DecData[1]) { } } } }
    actions
    {
        area(Processing)
        {
            action(Lock)
            {
                trigger OnAction()
                begin
                    CurrPage.Editable(false);
                end;
            }
        }
    }
    var DecData: array[3] of Decimal;
}

page 51257 "NAE Ext Cells"
{
    PageType = ListPart;
    SourceTable = "NAE Row";
    layout { area(Content) { repeater(R) { field("No."; Rec."No.") { } field(Dec; DecData[1]) { } } } }
    var DecData: array[3] of Decimal;
}

pageextension 51258 "NAE Ext Cells Ext" extends "NAE Ext Cells"
{
    layout { modify(Dec) { Editable = false; } }
}

page 51259 "NAE Ext Cells Host"
{
    PageType = Card;
    layout { area(Content) { part(Cells; "NAE Ext Cells") { } } }
}

// Round 2 of probe corpus PR 2144: a List and a Card over the table that allow insert, and part controls with a Visible.
page 51262 "NAE Insert List"
{
    PageType = List;
    SourceTable = "NAE Row";
    layout { area(Content) { repeater(R) { field("No."; Rec."No.") { } field(Dec; DecData[1]) { } } } }
    var DecData: array[3] of Decimal;
}

page 51263 "NAE Insert Card"
{
    PageType = Card;
    SourceTable = "NAE Row";
    layout { area(Content) { group(G) { field("No."; Rec."No.") { } field(Dec; DecData[1]) { } } } }
    var DecData: array[3] of Decimal;
}

page 51264 "NAE Visible Var Host"
{
    PageType = Card;
    layout { area(Content) { part(Cells; "NAE Cells") { Visible = ShowCells; } } }
    trigger OnOpenPage()
    begin
        ShowCells := true;
    end;
    var ShowCells: Boolean;
}

page 51265 "NAE Shown Host"
{
    PageType = Card;
    layout { area(Content) { part(Cells; "NAE Cells") { Visible = true; } } }
}

// Review round 2: shapes the head refuses. A part whose OnInit sets CurrPage.Editable, a Card that says Editable = false
// opened with OpenNew, and parts on a host with a SourceTable, with a SubPageLink, and inside a group.
page 51266 "NAE Init Cells"
{
    PageType = ListPart;
    SourceTable = "NAE Row";
    layout { area(Content) { repeater(R) { field("No."; Rec."No.") { } field(Dec; DecData[1]) { } } } }
    trigger OnInit()
    begin
        CurrPage.Editable(false);
    end;
    var DecData: array[3] of Decimal;
}

page 51267 "NAE Init Cells Host"
{
    PageType = Card;
    layout { area(Content) { part(Cells; "NAE Init Cells") { } } }
}

page 51268 "NAE RO Insert Card"
{
    PageType = Card;
    SourceTable = "NAE Row";
    Editable = false;
    layout { area(Content) { group(G) { field("No."; Rec."No.") { } field(Dec; DecData[1]) { } } } }
    var DecData: array[3] of Decimal;
}

page 51269 "NAE Other Hosts"
{
    PageType = Card;
    SourceTable = "NAE Row";
    layout
    {
        area(Content)
        {
            field("No."; Rec."No.") { }
            part(Cells; "NAE Cells") { }
            part(Linked; "NAE Cells") { SubPageLink = "No." = field("No."); }
            group(G) { part(Grouped; "NAE Cells") { } }
        }
    }
}

page 51270 "NAE Insert Cells"
{
    PageType = ListPart;
    SourceTable = "NAE Row";
    layout { area(Content) { repeater(R) { field("No."; Rec."No.") { } field(Dec; DecData[1]) { } } } }
    var DecData: array[3] of Decimal;
}

page 51271 "NAE Insert Cells Host"
{
    PageType = Card;
    layout { area(Content) { part(Cells; "NAE Insert Cells") { } } }
}

page 51272 "NAE FactBox Host"
{
    PageType = Card;
    layout { area(FactBoxes) { part(Cells; "NAE Cells") { } } }
}
