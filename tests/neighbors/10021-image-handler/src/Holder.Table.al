// The Blob holder of the neighbor tests (in place of Temp Blob, so the app needs no Microsoft dependency).
table 72990 "NB10021 Holder"
{
    TableType = Temporary;

    fields
    {
        field(1; "Key"; Integer) { }
        field(2; Data; Blob) { }
    }

    keys
    {
        key(PK; "Key") { Clustered = true; }
    }
}
