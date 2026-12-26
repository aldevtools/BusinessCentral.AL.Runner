table 78700 "NEB Row"
{
    fields
    {
        field(1; Key1; Integer) { }
        field(2; Data; Blob) { }
    }
    keys { key(PK; Key1) { } }
}

table 78701 "NEB Temp Row"
{
    TableType = Temporary;
    fields
    {
        field(1; Key1; Integer) { }
        field(2; Data; Blob) { }
    }
    keys { key(PK; Key1) { } }
}

table 78702 "NEB Code Row"
{
    fields
    {
        field(1; Key1; Code[20]) { }
        field(2; Data; Blob) { }
    }
    keys { key(PK; Key1) { } }
}

table 78703 "NEB Text Row"
{
    fields
    {
        field(1; Key1; Text[20]) { }
        field(2; Data; Blob) { }
    }
    keys { key(PK; Key1) { } }
}

table 78704 "NEB Code Integer Row"
{
    fields
    {
        field(1; Key1; Code[20]) { }
        field(2; Key2; Integer) { }
        field(3; Data; Blob) { }
    }
    keys { key(PK; Key1, Key2) { } }
}

table 78705 "NEB Two Integers Row"
{
    fields
    {
        field(1; Key1; Integer) { }
        field(2; Key2; Integer) { }
        field(3; Data; Blob) { }
    }
    keys { key(PK; Key1, Key2) { } }
}

table 78706 "NEB Two Blobs Row"
{
    fields
    {
        field(1; Key1; Integer) { }
        field(2; Data; Blob) { }
        field(3; Other; Blob) { }
    }
    keys { key(PK; Key1) { } }
}
