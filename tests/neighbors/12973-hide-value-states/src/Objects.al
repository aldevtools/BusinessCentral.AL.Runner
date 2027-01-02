table 79820 "NB HVS Row"
{
    fields
    {
        field(1; "No."; Code[10]) { }
        field(2; Flag; Boolean) { }
        field(3; Quantity; Integer) { }
    }
    keys { key(PK; "No.") { Clustered = true; } }
}

page 79821 "NB HVS List"
{
    PageType = List;
    SourceTable = "NB HVS Row";
    layout
    {
        area(Content)
        {
            repeater(Lines)
            {
                field(NoCtl; Rec."No.") { }
                field(Quantity; Rec.Quantity) { HideValue = not Rec.Flag; }
            }
        }
    }
}

page 79822 "NB HVS Card"
{
    PageType = Card;
    SourceTable = "NB HVS Row";
    layout
    {
        area(Content)
        {
            field(NoCtl; Rec."No.") { }
            field(Quantity; Rec.Quantity) { HideValue = not Rec.Flag; }
        }
    }
}
