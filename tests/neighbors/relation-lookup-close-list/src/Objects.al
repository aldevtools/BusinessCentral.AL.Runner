// "RLC Code" looks up through a List with Editable = false (the measured lookup page), "RLC Free" through an
// editable List; "RLC Row" refers to both and is shown by a List and by a Card.
table 50840 "RLC Code"
{
    LookupPageId = "RLC Codes";
    fields { field(1; Code; Code[10]) { } }
    keys { key(PK; Code) { } }
}

table 50841 "RLC Free"
{
    LookupPageId = "RLC Free Codes";
    fields { field(1; Code; Code[10]) { } }
    keys { key(PK; Code) { } }
}

table 50842 "RLC Row"
{
    fields
    {
        field(1; No; Code[10]) { }
        field(2; Ref; Code[10]) { TableRelation = "RLC Code"; }
        field(3; FreeRef; Code[10]) { TableRelation = "RLC Free"; }
    }
    keys { key(PK; No) { } }
}

codeunit 50843 "RLC Cfg"
{
    SingleInstance = true;

    var
        M: Integer;

    procedure Set(NewM: Integer)
    begin
        M := NewM;
    end;

    procedure Mode(): Integer
    begin
        exit(M);
    end;
}

page 50844 "RLC Codes"
{
    PageType = List;
    SourceTable = "RLC Code";
    ApplicationArea = All;
    UsageCategory = None;
    Editable = false;

    layout { area(Content) { repeater(R) { field(Code; Rec.Code) { } } } }
    actions { area(Processing) { action(Noop) { ApplicationArea = All; trigger OnAction() begin end; } } }

    trigger OnOpenPage()
    begin
    end;
}

page 50845 "RLC Free Codes"
{
    PageType = List;
    SourceTable = "RLC Free";
    ApplicationArea = All;
    UsageCategory = None;

    layout { area(Content) { repeater(R) { field(Code; Rec.Code) { } } } }
}

page 50846 "RLC Rows"
{
    PageType = List;
    SourceTable = "RLC Row";
    ApplicationArea = All;
    UsageCategory = None;

    layout { area(Content) { repeater(R) { field(No; Rec.No) { } field(Ref; Rec.Ref) { } field(FreeRef; Rec.FreeRef) { } } } }
}

page 50847 "RLC Row Card"
{
    PageType = Card;
    SourceTable = "RLC Row";
    ApplicationArea = All;
    UsageCategory = None;

    layout { area(Content) { group(G) { field(No; Rec.No) { } field(Ref; Rec.Ref) { } } } }
}
