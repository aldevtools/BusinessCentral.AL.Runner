table 50200 "NB Dep Row"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; Name; Text[30]) { }
    }
    keys
    {
        key(PK; Id) { Clustered = true; }
    }
}

// A List page of another app, which the main app's extension and customization add views to.
page 50201 "NB Dep Views List"
{
    PageType = List;
    SourceTable = "NB Dep Row";

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(Id; Rec.Id) { }
                field(Name; Rec.Name) { }
            }
        }
    }
}
