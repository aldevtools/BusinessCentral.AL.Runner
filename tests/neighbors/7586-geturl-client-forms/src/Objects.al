table 50200 "N7586 Row"
{
    fields
    {
        field(1; Id; Code[20]) { }
        field(2; Tag; Text[30]) { }
    }
    keys { key(PK; Id) { Clustered = true; } }
}

page 50200 "N7586 Card"
{
    PageType = Card;
    SourceTable = "N7586 Row";
}

query 50200 "N7586 Query"
{
    elements
    {
        dataitem(Row; "N7586 Row")
        {
            column(Id; Id) { }
        }
    }
}

codeunit 50200 "N7586 Code"
{
}
