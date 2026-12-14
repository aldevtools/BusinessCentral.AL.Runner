table 50630 "NDD Row"
{
    fields
    {
        field(1; Code; Code[20]) { }
        field(2; Name; Text[50]) { }
        field(3; Day; Date) { }
    }
    keys { key(PK; Code) { Clustered = true; } }
}
