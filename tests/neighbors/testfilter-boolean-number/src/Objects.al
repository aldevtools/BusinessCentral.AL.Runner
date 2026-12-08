table 50830 "TFB Row"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; Open; Boolean) { }
        field(3; Kind; Option) { OptionMembers = First,Second,Third; }
        field(4; Code; Code[10]) { }
    }
    keys
    {
        key(PK; Id) { Clustered = true; }
    }
}

page 50831 "TFB Rows"
{
    PageType = List;
    SourceTable = "TFB Row";
    ApplicationArea = All;
    UsageCategory = Lists;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(Id; Rec.Id) { }
                field(Open; Rec.Open) { }
                field(Kind; Rec.Kind) { }
                field(Code; Rec.Code) { }
            }
        }
    }
}
