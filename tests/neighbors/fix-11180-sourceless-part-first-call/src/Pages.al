table 79900 "NSF Row"
{
    fields
    {
        field(1; "No."; Integer) { }
        field(2; Note; Text[30]) { }
    }
    keys { key(PK; "No.") { Clustered = true; } }
}

table 79901 "NSF Log"
{
    fields
    {
        field(1; "No."; Integer) { AutoIncrement = true; }
        field(2; Entry; Text[30]) { }
    }
    keys { key(PK; "No.") { Clustered = true; } }
}

page 79902 "NSF Part"
{
    PageType = CardPart;

    layout { area(Content) { field(PartNote; PartNote) { ApplicationArea = All; } } }

    trigger OnOpenPage()
    begin
        PartNote := 'note';
    end;

    var
        PartNote: Text;
}

page 79903 "NSF Card"
{
    PageType = Card;
    SourceTable = "NSF Row";

    layout { area(Content) { group(General) { field(Note; Rec.Note) { ApplicationArea = All; } } part(Sub; "NSF Part") { ApplicationArea = All; } } }

    trigger OnModifyRecord(): Boolean
    var
        Log: Record "NSF Log";
    begin
        Log.Entry := CopyStr('OnModify:' + Rec.Note, 1, 30);
        Log.Insert();
    end;
}

page 79904 "NSF Card FactBox"
{
    PageType = Card;
    SourceTable = "NSF Row";

    layout { area(Content) { group(General) { field(Note; Rec.Note) { ApplicationArea = All; } } } area(FactBoxes) { part(Sub; "NSF Part") { ApplicationArea = All; } } }

    trigger OnModifyRecord(): Boolean
    var
        Log: Record "NSF Log";
    begin
        Log.Entry := CopyStr('OnModify:' + Rec.Note, 1, 30);
        Log.Insert();
    end;
}

page 79905 "NSF ListPlus"
{
    PageType = ListPlus;
    SourceTable = "NSF Row";

    layout { area(Content) { group(General) { field(Note; Rec.Note) { ApplicationArea = All; } } part(Sub; "NSF Part") { ApplicationArea = All; } } }

    trigger OnModifyRecord(): Boolean
    var
        Log: Record "NSF Log";
    begin
        Log.Entry := CopyStr('OnModify:' + Rec.Note, 1, 30);
        Log.Insert();
    end;
}

page 79906 "NSF Document"
{
    PageType = Document;
    SourceTable = "NSF Row";

    layout { area(Content) { group(General) { field(Note; Rec.Note) { ApplicationArea = All; } } } area(FactBoxes) { part(Sub; "NSF Part") { ApplicationArea = All; } } }

    trigger OnModifyRecord(): Boolean
    var
        Log: Record "NSF Log";
    begin
        Log.Entry := CopyStr('OnModify:' + Rec.Note, 1, 30);
        Log.Insert();
    end;
}

page 79907 "NSF Worksheet"
{
    PageType = Worksheet;
    SourceTable = "NSF Row";

    layout { area(Content) { group(General) { field(Note; Rec.Note) { ApplicationArea = All; } } } area(FactBoxes) { part(Sub; "NSF Part") { ApplicationArea = All; } } }

    trigger OnModifyRecord(): Boolean
    var
        Log: Record "NSF Log";
    begin
        Log.Entry := CopyStr('OnModify:' + Rec.Note, 1, 30);
        Log.Insert();
    end;
}

page 79908 "NSF Two Parts"
{
    PageType = Card;
    SourceTable = "NSF Row";

    layout { area(Content) { group(General) { field(Note; Rec.Note) { ApplicationArea = All; } } part(Sub; "NSF Part") { ApplicationArea = All; }
            part(Other; "NSF Part") { ApplicationArea = All; } } }

    trigger OnModifyRecord(): Boolean
    var
        Log: Record "NSF Log";
    begin
        Log.Entry := CopyStr('OnModify:' + Rec.Note, 1, 30);
        Log.Insert();
    end;
}

page 79909 "NSF Card OnOpen"
{
    PageType = Card;
    SourceTable = "NSF Row";

    layout { area(Content) { group(General) { field(Note; Rec.Note) { ApplicationArea = All; } } part(Sub; "NSF Part") { ApplicationArea = All; } } }

    trigger OnModifyRecord(): Boolean
    var
        Log: Record "NSF Log";
    begin
        Log.Entry := CopyStr('OnModify:' + Rec.Note, 1, 30);
        Log.Insert();
    end;

    trigger OnOpenPage()
    begin
    end;
}
