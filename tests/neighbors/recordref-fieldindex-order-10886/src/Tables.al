table 50860 "NFI Key Last"
{
    fields
    {
        field(1; A; Integer) { }
        field(2; B; Integer) { }
        field(3; C; Integer) { }
    }

    keys
    {
        key(PK; C) { }
    }
}

table 50861 "NFI Two Keys"
{
    fields
    {
        field(1; A; Integer) { }
        field(2; B; Integer) { }
        field(3; C; Integer) { }
        field(4; D; Integer) { }
    }

    keys
    {
        key(PK; D, B) { }
    }
}

table 50862 "NFI Declared"
{
    fields
    {
        field(5; E; Integer) { }
        field(1; A; Integer) { }
        field(3; C; Integer) { }
        field(2; B; Integer) { }
    }

    keys
    {
        key(PK; C) { }
    }
}

table 50863 "NFI Key First"
{
    fields
    {
        field(1; A; Integer) { }
        field(2; B; Integer) { }
        field(3; C; Integer) { }
    }

    keys
    {
        key(PK; A) { }
        key(ByC; C) { }
    }
}

table 50864 "NFI Gone"
{
    fields
    {
        field(4; D; Integer) { }
        field(2; B; Integer) { Enabled = false; }
        field(3; C; Integer) { }
        field(1; A; Integer) { ObsoleteState = Removed; ObsoleteReason = 'gone'; }
        field(5; E; Integer) { }
    }

    keys
    {
        key(PK; E) { }
    }
}

table 50865 "NFI Flow"
{
    fields
    {
        field(6; F; Integer) { }
        field(5; Rows2; Integer) { FieldClass = FlowField; CalcFormula = count("NFI Key Last"); }
        field(4; Filter2; Integer) { FieldClass = FlowFilter; }
        field(1; A; Integer) { }
        field(3; Rows1; Integer) { FieldClass = FlowField; CalcFormula = count("NFI Key Last"); }
        field(2; Filter1; Integer) { FieldClass = FlowFilter; }
    }

    keys
    {
        key(PK; A) { }
    }
}

table 50866 "NFI Extended"
{
    fields
    {
        field(1; A; Integer) { }
        field(50870; Z; Integer) { }
    }

    keys
    {
        key(PK; A) { }
    }
}

tableextension 50866 "NFI Extended Ext" extends "NFI Extended"
{
    fields
    {
        field(50868; "NFI Added2"; Integer) { }
        field(50867; "NFI Added1"; Integer) { }
    }
}
