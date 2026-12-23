namespace NbTwin.Own;

enum 79120 "NB Kind"
{
    value(0; Other) { }
    value(1; Service) { }
}

table 79121 "NB Item"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; Kind; Enum "NB Kind") { }
    }
    keys
    {
        key(PK; Id) { }
    }
}

page 79122 "NB Item Card"
{
    PageType = Card;
    SourceTable = "NB Item";
}

report 79123 "NB Item List"
{
    ProcessingOnly = true;
    UseRequestPage = false;

    dataset
    {
        dataitem(Item; "NB Item") { }
    }
}

table 79124 "NB Global Row"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; Kind; Enum "NB Kind") { }
    }
    keys
    {
        key(PK; Id) { }
    }
}
