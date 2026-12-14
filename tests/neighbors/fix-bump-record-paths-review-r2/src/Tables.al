table 51030 "NR2 Item"
{
    fields
    {
        field(1; "No."; Code[10]) { }
        field(2; Kind; Code[10]) { }
        field(3; Amount; Decimal) { }
        field(4; Name2; Text[30]) { }
    }
    keys { key(PK; "No.") { Clustered = true; } }
}

table 51031 "NR2 Row"
{
    fields
    {
        field(1; "No."; Code[10]) { }
        field(2; Name; Text[30]) { }
    }
    keys { key(PK; "No.") { Clustered = true; } }
}

page 51032 "NR2 Row List"
{
    PageType = List;
    SourceTable = "NR2 Row";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field("No."; Rec."No.") { ApplicationArea = All; }
            }
        }
    }
}
