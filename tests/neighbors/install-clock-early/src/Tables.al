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
table 50310 "IC Subscriber Rows"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; Day; Date) { }
        field(3; Work; Date) { }
    }
    keys { key(PK; Id) { } }
}
table 50311 "IC Trigger"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; Day; Date) { }
        field(3; Work; Date) { }
    }
    keys { key(PK; Id) { } }
}
table 50312 "IC Open Ref"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; Day; Date) { }
        field(3; Work; Date) { }
    }
    keys { key(PK; Id) { } }
}
table 50313 "IC Open Copy"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; Day; Date) { }
        field(3; Work; Date) { }
    }
    keys { key(PK; Id) { } }
}
table 50314 "IC Flow Host"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; Day; Date) { }
        field(3; Work; Date) { }
        field(4; MaxCreated; DateTime)
        {
            FieldClass = FlowField;
            CalcFormula = max("IC Checked".SystemCreatedAt);
        }
    }
    keys { key(PK; Id) { } }
}
query 50340 "IC Max Created"
{
    QueryType = Normal;

    elements
    {
        dataitem(Checked; "IC Checked")
        {
            column(MaxCreated; SystemCreatedAt) { }
        }
    }
}

// The login the install code read from the three tables that show it.
table 50342 "IC Login Seen"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; "Active Session Login"; DateTime) { }
        field(3; "Session Login"; DateTime) { }
        field(4; "Server Active"; DateTime) { }
    }
    keys { key(PK; Id) { } }
}
