table 78900 "NFO Head"
{
    fields { field(1; "Code"; Code[10]) { } }
    keys { key(PK; "Code") { Clustered = true; } }
}

table 78901 "NFO Line"
{
    fields
    {
        field(1; "Head Code"; Code[10])
        {
            trigger OnValidate()
            begin
                Error('The link value %1 is refused.', "Head Code");
            end;
        }
        field(2; "Line No."; Integer) { }
        field(3; Descr; Text[30]) { }
    }
    keys { key(PK; "Head Code", "Line No.") { Clustered = true; } }
}

page 78902 "NFO Part Both"
{
    PageType = ListPart;
    SourceTable = "NFO Line";
    AutoSplitKey = true;
    DelayedInsert = true;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(Descr; Rec.Descr) { }
            }
        }
    }

    trigger OnNewRecord(BelowxRec: Boolean)
    begin
    end;

    trigger OnAfterGetCurrRecord()
    begin
    end;
}

page 78903 "NFO Card Both"
{
    PageType = Card;
    SourceTable = "NFO Head";

    layout
    {
        area(Content)
        {
            field("Key"; Rec."Code") { }
            part(Lines; "NFO Part Both")
            {
                SubPageLink = "Head Code" = field("Code");
                UpdatePropagation = Both;
            }
        }
    }
}
