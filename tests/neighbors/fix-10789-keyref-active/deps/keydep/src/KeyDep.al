table 71120 "Chk Dep Row"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; DepOff; Integer) { }
    }
    keys
    {
        key(PK; Id) { Clustered = true; }
        key(DepOffKey; DepOff) { Enabled = false; }
    }
}

table 71121 "Chk Dep Plain"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; Live; Integer) { }
    }
    keys
    {
        key(PK; Id) { Clustered = true; }
        key(LiveKey; Live) { }
    }
}
