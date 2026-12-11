// The objects of the neighbors of al-runner issue 10709: the reporter's Card (no source table, a ListPart behind
// `Editable = Reason <> ''`) and hosts that each change one fact the gate (al-vm pages/part_field_gate.rs) reads.
table 50710 "NPX Line"
{
    DataClassification = SystemMetadata;
    fields
    {
        field(1; "No."; Code[20]) { }
        field(2; Quantity; Decimal) { }
        field(3; Head; Code[10]) { }
    }
    keys { key(PK; "No.") { Clustered = true; } }
}

table 50711 "NPX Head"
{
    DataClassification = SystemMetadata;
    fields
    {
        field(1; "No."; Code[10]) { }
        field(2; Flag; Boolean) { }
    }
    keys { key(PK; "No.") { Clustered = true; } }
}

page 50710 "NPX Lines"
{
    PageType = ListPart;
    SourceTable = "NPX Line";
    DeleteAllowed = false;
    InsertAllowed = false;
    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field("No."; Rec."No.") { Editable = false; }
                field(Quantity; Rec.Quantity) { }
            }
        }
    }
}

page 50711 "NPX Line Card"
{
    PageType = CardPart;
    SourceTable = "NPX Line";
    layout { area(Content) { field(Quantity; Rec.Quantity) { } } }
}

// The reporter's Card.
page 50712 "NPX Card"
{
    PageType = Card;
    layout
    {
        area(Content)
        {
            field(ReasonField; Reason) { }
            part(Lines; "NPX Lines") { Editable = Reason <> ''; }
        }
    }
    var Reason: Text[100];
}

page 50713 "NPX Card En Lit"
{
    PageType = Card;
    layout { area(Content) { part(Lines; "NPX Lines") { Enabled = false; } } }
}

page 50714 "NPX Card Ed Lit"
{
    PageType = Card;
    layout { area(Content) { part(Lines; "NPX Lines") { Editable = false; } } }
}

page 50715 "NPX Card Ed True"
{
    PageType = Card;
    layout { area(Content) { part(Lines; "NPX Lines") { Editable = true; } } }
}

page 50716 "NPX ListPlus"
{
    PageType = ListPlus;
    layout
    {
        area(Content)
        {
            field(ReasonField; Reason) { }
            part(Lines; "NPX Lines") { Editable = Reason <> ''; }
        }
    }
    var Reason: Text[100];
}

page 50717 "NPX Doc"
{
    PageType = Document;
    layout
    {
        area(Content)
        {
            field(ReasonField; Reason) { }
            part(Lines; "NPX Lines") { Editable = Reason <> ''; }
        }
    }
    var Reason: Text[100];
}

page 50718 "NPX Card CardPart"
{
    PageType = Card;
    layout
    {
        area(Content)
        {
            field(ReasonField; Reason) { }
            part(Lines; "NPX Line Card") { Editable = Reason <> ''; }
        }
    }
    var Reason: Text[100];
}

// The pinned shape: a Card with a source table and the pin's page properties, a linked ListPart, Editable = Flag set in
// OnAfterGetRecord.
page 50719 "NPX Head Card"
{
    PageType = Card;
    SourceTable = "NPX Head";
    ApplicationArea = All;
    UsageCategory = None;
    layout
    {
        area(Content)
        {
            field("No."; Rec."No.") { }
            part(Lines; "NPX Lines") { SubPageLink = Head = field("No."); Editable = LinesFlag; }
        }
    }
    trigger OnAfterGetRecord() begin LinesFlag := Rec.Flag; end;
    var LinesFlag: Boolean;
}

// The pinned shape with a SubPageView in place of nothing: a link no probe measures.
page 50720 "NPX Head Card View"
{
    PageType = Card;
    SourceTable = "NPX Head";
    layout
    {
        area(Content)
        {
            field("No."; Rec."No.") { }
            part(Lines; "NPX Lines") { SubPageLink = Head = field("No."); SubPageView = sorting("No."); Editable = LinesFlag; }
        }
    }
    trigger OnAfterGetRecord() begin LinesFlag := Rec.Flag; end;
    var LinesFlag: Boolean;
}

// The pinned shape with a const link: a link no probe measures.
page 50721 "NPX Head Card Const"
{
    PageType = Card;
    SourceTable = "NPX Head";
    layout
    {
        area(Content)
        {
            field("No."; Rec."No.") { }
            part(Lines; "NPX Lines") { SubPageLink = Head = const('H1'); Editable = LinesFlag; }
        }
    }
    trigger OnAfterGetRecord() begin LinesFlag := Rec.Flag; end;
    var LinesFlag: Boolean;
}

page 50722 "NPX Card OnOpen"
{
    PageType = Card;
    layout
    {
        area(Content)
        {
            field(ReasonField; Reason) { }
            part(Lines; "NPX Lines") { Editable = Reason <> ''; }
        }
    }
    trigger OnOpenPage() begin Reason := 'Winter break'; end;
    var Reason: Text[100];
}

codeunit 50712 "NPX Run"
{
    procedure RunCard()
    begin
        Page.Run(Page::"NPX Card");
    end;
}
