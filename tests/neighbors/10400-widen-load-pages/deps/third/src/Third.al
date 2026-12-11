// A third app, neither the host's nor its extension's: the plain ListPart of corpus PR 2006 (no code, fields of Rec with only
// ApplicationArea), which the neighbor app's host extension adds as a part.
page 51120 "N10470 Third Chart"
{
    PageType = ListPart;
    SourceTable = "N10470 Line";

    layout
    {
        area(Content)
        {
            repeater(Rows) { field(Capacity; Rec.Capacity) { ApplicationArea = All; } }
        }
    }
}
