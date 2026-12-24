table 77200 "NB RP Row"
{
    fields
    {
        field(1; Id; Integer) { }
    }

    keys
    {
        key(PK; Id) { Clustered = true; }
    }
}

table 77201 "NB RP Child"
{
    fields
    {
        field(1; ParentId; Integer) { }
        field(2; LineNo; Integer) { }
    }

    keys
    {
        key(PK; ParentId, LineNo) { Clustered = true; }
    }
}

table 77202 "NB RP Grand"
{
    fields
    {
        field(1; ParentId; Integer) { }
        field(2; ChildNo; Integer) { }
        field(3; LineNo; Integer) { }
    }

    keys
    {
        key(PK; ParentId, ChildNo, LineNo) { Clustered = true; }
    }
}

table 77203 "NB RP Side"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; Data; Blob) { }
    }

    keys
    {
        key(PK; Id) { Clustered = true; }
    }
}

