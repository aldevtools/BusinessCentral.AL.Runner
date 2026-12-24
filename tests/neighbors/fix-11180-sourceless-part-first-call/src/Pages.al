table 79900 "NSF Row"
{
    fields
    {
        field(1; "No."; Integer) { }
        field(2; Note; Text[100]) { }
        field(3; Picture; Blob) { }
    }
    keys { key(PK; "No.") { Clustered = true; } }
}

table 79901 "NSF Trace Entry"
{
    fields
    {
        field(1; Seq; Integer) { AutoIncrement = true; }
        field(2; Line; Text[250]) { }
    }
    keys { key(PK; Seq) { Clustered = true; } }
}

codeunit 79911 "NSF Trace"
{
    SingleInstance = true;

    var
        Lines: List of [Text];
        AlsoToTable: Boolean;

    procedure Add(Line: Text)
    var
        Entry: Record "NSF Trace Entry";
    begin
        Lines.Add(Line);
        if AlsoToTable then begin
            Entry.Line := CopyStr(Line, 1, MaxStrLen(Entry.Line));
            Entry.Insert();
        end;
    end;

    procedure Take() Result: Text
    var
        Line: Text;
    begin
        foreach Line in Lines do
            Result += Line + ';';
        if Lines.Count() > 0 then
            Lines.RemoveRange(1, Lines.Count());
    end;
}

page 79902 "NSF Part"
{
    PageType = CardPart;
    ApplicationArea = All;
    UsageCategory = None;

    layout { area(Content) { field(PartNote; PartNote) { ApplicationArea = All; } } }

    trigger OnOpenPage()
    begin
        PartNote := 'note';
    end;

    var
        PartNote: Text;
}

page 79903 "NSF Card Content"
{
    PageType = Card;
    SourceTable = "NSF Row";
    ApplicationArea = All;
    UsageCategory = None;

    layout { area(Content) { group(General) { field(Note; Rec.Note) { ApplicationArea = All; } } part(Sub; "NSF Part") { ApplicationArea = All; } } }

    trigger OnModifyRecord(): Boolean
    var
        Log: Codeunit "NSF Trace";
    begin
        Log.Add('OnModify:' + Rec.Note);
    end;
}

page 79904 "NSF Card FactBox"
{
    PageType = Card;
    SourceTable = "NSF Row";
    ApplicationArea = All;
    UsageCategory = None;

    layout { area(Content) { group(General) { field(Note; Rec.Note) { ApplicationArea = All; } } } area(FactBoxes) { part(Sub; "NSF Part") { ApplicationArea = All; } } }

    trigger OnModifyRecord(): Boolean
    var
        Log: Codeunit "NSF Trace";
    begin
        Log.Add('OnModify:' + Rec.Note);
    end;
}

page 79905 "NSF ListPlus Content"
{
    PageType = ListPlus;
    SourceTable = "NSF Row";
    ApplicationArea = All;
    UsageCategory = None;

    layout { area(Content) { group(General) { field(Note; Rec.Note) { ApplicationArea = All; } } part(Sub; "NSF Part") { ApplicationArea = All; } } }

    trigger OnModifyRecord(): Boolean
    var
        Log: Codeunit "NSF Trace";
    begin
        Log.Add('OnModify:' + Rec.Note);
    end;
}

page 79906 "NSF ListPlus FactBox"
{
    PageType = ListPlus;
    SourceTable = "NSF Row";
    ApplicationArea = All;
    UsageCategory = None;

    layout { area(Content) { group(General) { field(Note; Rec.Note) { ApplicationArea = All; } } } area(FactBoxes) { part(Sub; "NSF Part") { ApplicationArea = All; } } }

    trigger OnModifyRecord(): Boolean
    var
        Log: Codeunit "NSF Trace";
    begin
        Log.Add('OnModify:' + Rec.Note);
    end;
}

page 79907 "NSF Document Content"
{
    PageType = Document;
    SourceTable = "NSF Row";
    ApplicationArea = All;
    UsageCategory = None;

    layout { area(Content) { group(General) { field(Note; Rec.Note) { ApplicationArea = All; } } part(Sub; "NSF Part") { ApplicationArea = All; } } }

    trigger OnModifyRecord(): Boolean
    var
        Log: Codeunit "NSF Trace";
    begin
        Log.Add('OnModify:' + Rec.Note);
    end;
}

page 79908 "NSF Document FactBox"
{
    PageType = Document;
    SourceTable = "NSF Row";
    ApplicationArea = All;
    UsageCategory = None;

    layout { area(Content) { group(General) { field(Note; Rec.Note) { ApplicationArea = All; } } } area(FactBoxes) { part(Sub; "NSF Part") { ApplicationArea = All; } } }

    trigger OnModifyRecord(): Boolean
    var
        Log: Codeunit "NSF Trace";
    begin
        Log.Add('OnModify:' + Rec.Note);
    end;
}

page 79909 "NSF Veto"
{
    PageType = Card;
    SourceTable = "NSF Row";
    ApplicationArea = All;
    UsageCategory = None;

    layout { area(Content) { group(General) { field(Note; Rec.Note) { ApplicationArea = All; } } part(Sub; "NSF Part") { ApplicationArea = All; } } }

    trigger OnModifyRecord(): Boolean
    var
        Log: Codeunit "NSF Trace";
    begin
        Log.Add('OnModify:' + Rec.Note);
        exit(false);
    end;
}

page 79910 "NSF No Modify"
{
    PageType = Card;
    SourceTable = "NSF Row";
    ApplicationArea = All;
    UsageCategory = None;
    ModifyAllowed = false;

    layout { area(Content) { group(General) { field(Note; Rec.Note) { ApplicationArea = All; } } part(Sub; "NSF Part") { ApplicationArea = All; } } }

    trigger OnModifyRecord(): Boolean
    var
        Log: Codeunit "NSF Trace";
    begin
        Log.Add('OnModify:' + Rec.Note);
    end;
}

page 79911 "NSF Part Shown"
{
    PageType = Card;
    SourceTable = "NSF Row";
    ApplicationArea = All;
    UsageCategory = None;

    layout { area(Content) { group(General) { field(Note; Rec.Note) { ApplicationArea = All; } } part(Sub; "NSF Part") { ApplicationArea = All; Visible = true; } } }

    trigger OnModifyRecord(): Boolean
    var
        Log: Codeunit "NSF Trace";
    begin
        Log.Add('OnModify:' + Rec.Note);
    end;
}

page 79921 "NSF Computed Part"
{
    PageType = CardPart;
    ApplicationArea = All;
    UsageCategory = None;

    layout { area(Content) { field(PartNote; Shown()) { ApplicationArea = All; } } }

    trigger OnOpenPage()
    begin
        PartNote := 'note';
    end;

    var
        PartNote: Text;

    local procedure Shown(): Text
    begin
        exit(PartNote);
    end;
}

page 79912 "NSF Computed"
{
    PageType = Card;
    SourceTable = "NSF Row";
    ApplicationArea = All;
    UsageCategory = None;

    layout { area(Content) { group(General) { field(Note; Rec.Note) { ApplicationArea = All; } } part(Sub; "NSF Computed Part") { ApplicationArea = All; } } }

    trigger OnModifyRecord(): Boolean
    var
        Log: Codeunit "NSF Trace";
    begin
        Log.Add('OnModify:' + Rec.Note);
    end;
}

page 79922 "NSF Counting Part"
{
    PageType = CardPart;
    ApplicationArea = All;
    UsageCategory = None;

    layout { area(Content) { field(PartNote; PartNote) { ApplicationArea = All; } } }

    trigger OnOpenPage()
    var
        Row: Record "NSF Trace Entry";
    begin
        PartNote := 'note';
        Row.DeleteAll();
    end;

    var
        PartNote: Text;
}

page 79913 "NSF Open Effect"
{
    PageType = Card;
    SourceTable = "NSF Row";
    ApplicationArea = All;
    UsageCategory = None;

    layout { area(Content) { group(General) { field(Note; Rec.Note) { ApplicationArea = All; } } part(Sub; "NSF Counting Part") { ApplicationArea = All; } } }

    trigger OnModifyRecord(): Boolean
    var
        Log: Codeunit "NSF Trace";
    begin
        Log.Add('OnModify:' + Rec.Note);
    end;
}

page 79914 "NSF Worksheet"
{
    PageType = Worksheet;
    SourceTable = "NSF Row";
    ApplicationArea = All;
    UsageCategory = None;

    layout { area(Content) { group(General) { field(Note; Rec.Note) { ApplicationArea = All; } } part(Sub; "NSF Part") { ApplicationArea = All; } } }

    trigger OnModifyRecord(): Boolean
    var
        Log: Codeunit "NSF Trace";
    begin
        Log.Add('OnModify:' + Rec.Note);
    end;
}

page 79915 "NSF Numbered"
{
    PageType = Card;
    SourceTable = "NSF Row";
    ApplicationArea = All;
    UsageCategory = None;

    layout { area(Content) { group(General) { field(No; Rec."No.") { ApplicationArea = All; } field(Note; Rec.Note) { ApplicationArea = All; } } part(Sub; "NSF Part") { ApplicationArea = All; } } }

    trigger OnModifyRecord(): Boolean
    var
        Log: Codeunit "NSF Trace";
    begin
        Log.Add('OnModify:' + Rec.Note);
    end;
}

page 79916 "NSF Two Parts"
{
    PageType = Card;
    SourceTable = "NSF Row";
    ApplicationArea = All;
    UsageCategory = None;

    layout { area(Content) { group(General) { field(Note; Rec.Note) { ApplicationArea = All; } } part(Sub; "NSF Part") { ApplicationArea = All; } part(Other; "NSF Part") { ApplicationArea = All; } } }

    trigger OnModifyRecord(): Boolean
    var
        Log: Codeunit "NSF Trace";
    begin
        Log.Add('OnModify:' + Rec.Note);
    end;
}

page 79925 "NSF Two Fields"
{
    PageType = Card;
    SourceTable = "NSF Row";
    ApplicationArea = All;
    UsageCategory = None;

    layout { area(Content) { group(General) { field(Note; Rec.Note) { ApplicationArea = All; } field(Number; Rec."No.") { ApplicationArea = All; } } part(Sub; "NSF Part") { ApplicationArea = All; } } }

    trigger OnModifyRecord(): Boolean
    var
        Log: Codeunit "NSF Trace";
    begin
        Log.Add('OnModify:' + Rec.Note);
    end;
}
