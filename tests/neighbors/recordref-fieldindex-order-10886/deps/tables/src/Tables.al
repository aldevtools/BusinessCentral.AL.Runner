table 50840 "NFI Base One Ext"
{
    fields
    {
        field(5; E; Integer) { }
        field(1; A; Integer) { }
        field(3; C; Integer) { }
    }

    keys
    {
        key(PK; C) { }
    }
}

table 50841 "NFI Base Two Exts"
{
    fields
    {
        field(5; E; Integer) { }
        field(1; A; Integer) { }
        field(3; C; Integer) { }
    }

    keys
    {
        key(PK; C) { }
    }
}

// Extended twice by the test app (al-runner pull request 10899, review round 1, HIGH 1).
table 50842 "NFI Dep Two Own"
{
    fields
    {
        field(5; E; Integer) { }
        field(1; A; Integer) { }
        field(3; C; Integer) { }
    }

    keys
    {
        key(PK; C) { }
    }
}
