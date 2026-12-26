// The start of the reading of the test's filters at an Enum filter (corpus PR 2713 G3_*, G5_*) and the shapes next to it.
table 50170 "ES Line"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; Id; Integer) { }
        field(2; DocType; Enum "EA Doc") { }
        field(3; Other; Enum "EA Doc") { }
        field(4; Flag; Boolean) { }
        field(5; Choice; Option) { OptionMembers = Alpha,Beta; }
    }

    keys
    {
        key(PK; Id) { Clustered = true; }
    }
}

page 50170 "ES LD"
{
    PageType = List;
    SourceTable = "ES Line";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(IdCtl; Rec.Id) { ApplicationArea = All; }
                field(DocTypeCtl; Rec.DocType) { ApplicationArea = All; }
                field(OtherCtl; Rec.Other) { ApplicationArea = All; }
                field(FlagCtl; Rec.Flag) { ApplicationArea = All; }
                field(ChoiceCtl; Rec.Choice) { ApplicationArea = All; }
            }
        }
    }
}

page 50171 "ES WT"
{
    PageType = Worksheet;
    SourceTable = "ES Line";
    ApplicationArea = All;
    UsageCategory = None;
    SourceTableTemporary = true;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(IdCtl; Rec.Id) { ApplicationArea = All; }
                field(DocTypeCtl; Rec.DocType) { ApplicationArea = All; }
                field(OtherCtl; Rec.Other) { ApplicationArea = All; }
                field(FlagCtl; Rec.Flag) { ApplicationArea = All; }
                field(ChoiceCtl; Rec.Choice) { ApplicationArea = All; }
            }
        }
    }
}

page 50172 "ES LD Find"
{
    PageType = List;
    SourceTable = "ES Line";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(IdCtl; Rec.Id) { ApplicationArea = All; }
                field(DocTypeCtl; Rec.DocType) { ApplicationArea = All; }
                field(OtherCtl; Rec.Other) { ApplicationArea = All; }
                field(FlagCtl; Rec.Flag) { ApplicationArea = All; }
                field(ChoiceCtl; Rec.Choice) { ApplicationArea = All; }
            }
        }
    }

    trigger OnFindRecord(Which: Text): Boolean
    begin
        exit(Rec.Find(Which));
    end;
}

page 50173 "ES Card"
{
    PageType = Card;
    SourceTable = "ES Line";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(IdCtl; Rec.Id) { ApplicationArea = All; }
                field(DocTypeCtl; Rec.DocType) { ApplicationArea = All; }
                field(OtherCtl; Rec.Other) { ApplicationArea = All; }
                field(FlagCtl; Rec.Flag) { ApplicationArea = All; }
                field(ChoiceCtl; Rec.Choice) { ApplicationArea = All; }
            }
        }
    }
}
