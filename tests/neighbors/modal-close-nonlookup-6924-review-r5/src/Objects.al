// Round 5 neighbors of the close after a handler's error (al-runner issue 6924, pages/modal_close_outside_lookup.rs): the
// shapes no cell holds keep main's answer. A close trigger that raises on a page without parts, two extensions that split the
// two close triggers, and the run forms of a List host without a cell.
table 69600 "NB R5 Row"
{
    fields { field(1; Code; Code[10]) { } }
    keys { key(PK; Code) { Clustered = true; } }
}

page 69601 "NB R5 Card QueryRaises"
{
    PageType = Card;
    layout { area(Content) { } }
    trigger OnQueryClosePage(CloseAction: Action): Boolean
    begin
        Error('r5 query');
    end;

    trigger OnClosePage()
    begin
    end;
}

page 69602 "NB R5 List CloseRaises"
{
    PageType = List;
    SourceTable = "NB R5 Row";
    layout { area(Content) { repeater(Rows) { field(Code; Rec.Code) { ApplicationArea = All; } } } }
    trigger OnQueryClosePage(CloseAction: Action): Boolean
    begin
        exit(true);
    end;

    trigger OnClosePage()
    begin
        Error('r5 close');
    end;
}

page 69603 "NB R5 Card Split"
{
    PageType = Card;
    layout { area(Content) { } }
}

pageextension 69604 "NB R5 Split Query" extends "NB R5 Card Split"
{
    trigger OnQueryClosePage(CloseAction: Action): Boolean
    begin
        exit(false);
    end;
}

pageextension 69605 "NB R5 Split Close" extends "NB R5 Card Split"
{
    trigger OnClosePage()
    begin
    end;
}

page 69606 "NB R5 List Refuses"
{
    PageType = List;
    SourceTable = "NB R5 Row";
    layout { area(Content) { repeater(Rows) { field(Code; Rec.Code) { ApplicationArea = All; } } } }
    trigger OnQueryClosePage(CloseAction: Action): Boolean
    begin
        exit(false);
    end;
}

page 69607 "NB R5 Part"
{
    PageType = ListPart;
    layout { area(Content) { } }
    trigger OnQueryClosePage(CloseAction: Action): Boolean
    begin
        exit(true);
    end;
}

page 69608 "NB R5 List OnePart"
{
    PageType = List;
    SourceTable = "NB R5 Row";
    layout
    {
        area(Content)
        {
            repeater(Rows) { field(Code; Rec.Code) { ApplicationArea = All; } }
            part(Lines; "NB R5 Part") { ApplicationArea = All; }
        }
    }
}
