// The objects of another app that the neighbors of pages/get_field_cells.rs extend.
table 77352 "NB GF Base Row"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; "No."; Code[20]) { DataClassification = SystemMetadata; }
        field(2; Name; Text[50]) { DataClassification = SystemMetadata; }
        field(3; Qty; Integer) { DataClassification = SystemMetadata; }
    }
    keys
    {
        key(PK; "No.") { Clustered = true; }
    }
}

page 77350 "NB GF Base Role"
{
    PageType = RoleCenter;
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(RoleCenter)
        {
        }
    }
}

page 77351 "NB GF Base Card Part"
{
    PageType = CardPart;
    SourceTable = "NB GF Base Row";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(Inner)
            {
                field(PartName; Rec.Name) { ApplicationArea = All; }
            }
        }
    }
}
