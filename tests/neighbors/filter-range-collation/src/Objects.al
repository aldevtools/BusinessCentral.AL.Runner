table 79700 "FRC Row"
{
    fields
    {
        field(1; "Code"; Code[20]) { }
        field(2; C; Code[20]) { }
        field(3; T; Text[50]) { }
        field(4; LookupC; Code[20]) { FieldClass = FlowField; CalcFormula = lookup("FRC Look".C where("Code" = field("Code"))); }
    }
    keys
    {
        key(PK; "Code") { }
        key(KC; C) { }
        key(KT; T) { }
    }
}

table 79701 "FRC Look"
{
    fields
    {
        field(1; "Code"; Code[20]) { }
        field(2; C; Code[20]) { }
    }
    keys
    {
        key(PK; "Code") { }
    }
}

table 79702 "FRC Head"
{
    fields
    {
        field(1; "Code"; Code[20]) { }
        field(2; FlowFilterC; Code[20]) { FieldClass = FlowFilter; }
        field(4; CntFlow; Integer) { FieldClass = FlowField; CalcFormula = count("FRC Row" where(C = field(FlowFilterC))); }
    }
    keys
    {
        key(PK; "Code") { }
    }
}

query 79700 "FRC Query"
{
    elements
    {
        dataitem(R; "FRC Row")
        {
            column(C; C) { }
            column(T; T) { }
            filter(FC; C) { }
            filter(FT; T) { }
        }
    }
}
