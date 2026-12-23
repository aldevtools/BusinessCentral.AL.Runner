// One table per shape of an install row; every install codeunit of this app writes some of them.
table 50300 "IC Checked"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; Day; Date) { }
        field(3; Work; Date) { }
    }
    keys { key(PK; Id) { } }
}
table 50301 "IC Plain"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; Day; Date) { }
        field(3; Work; Date) { }
    }
    keys { key(PK; Id) { } }
}
table 50302 "IC Insert Args"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; Day; Date) { }
        field(3; Work; Date) { }
    }
    keys { key(PK; Id) { } }
}
table 50303 "IC Through Ref"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; Day; Date) { }
        field(3; Work; Date) { }
    }
    keys { key(PK; Id) { } }
}
table 50304 "IC Pair One"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; Day; Date) { }
        field(3; Work; Date) { }
    }
    keys { key(PK; Id) { } }
}
table 50305 "IC Pair Two"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; Day; Date) { }
        field(3; Work; Date) { }
    }
    keys { key(PK; Id) { } }
}
table 50306 "IC Other Part"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; Day; Date) { }
        field(3; Work; Date) { }
    }
    keys { key(PK; Id) { } }
}
table 50307 "IC Open Written"
{
    fields
    {
        field(1; Id; Integer) { }
    }
    keys { key(PK; Id) { } }
}
table 50308 "IC Copy Source"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; Day; Date) { }
        field(3; Work; Date) { }
    }
    keys { key(PK; Id) { } }
}
table 50309 "IC Second Table"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; Day; Date) { }
        field(3; Work; Date) { }
    }
    keys { key(PK; Id) { } }
}
