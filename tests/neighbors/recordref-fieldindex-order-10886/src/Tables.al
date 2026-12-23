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

// The tables are of a dependency app.
tableextension 50867 "NFI Ext Of Other App" extends "NFI Base One Ext"
{
    fields
    {
        field(50872; "NFI Other B"; Integer) { }
        field(50871; "NFI Other A"; Integer) { }
    }
}

// Another app extends this table too.
tableextension 50868 "NFI Ext Of App Three" extends "NFI Base Two Exts"
{
    fields
    {
        field(50874; "NFI Three B"; Integer) { }
        field(50873; "NFI Three A"; Integer) { }
    }
}

table 50867 "NFI Ext Flow"
{
    fields
    {
        field(4; D; Integer) { }
        field(1; A; Integer) { }
    }

    keys
    {
        key(PK; A) { }
    }
}

tableextension 50869 "NFI Ext Flow Ext" extends "NFI Ext Flow"
{
    fields
    {
        field(50879; "NFI Rows B"; Integer) { FieldClass = FlowField; CalcFormula = count("NFI Key Last"); }
        field(50878; "NFI Filter B"; Integer) { FieldClass = FlowFilter; }
        field(50877; "NFI Rows A"; Integer) { FieldClass = FlowField; CalcFormula = count("NFI Key Last"); }
        field(50876; "NFI Filter A"; Integer) { FieldClass = FlowFilter; }
        field(50875; "NFI Plain"; Integer) { }
    }
}

// The extension adds a key; the primary key is not the first field.
table 50868 "NFI Ext Key"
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

tableextension 50870 "NFI Ext Key Ext" extends "NFI Ext Key"
{
    fields
    {
        field(50880; "NFI Keyed"; Integer) { }
    }

    keys
    {
        key(ByKeyed; "NFI Keyed") { }
    }
}

// Three extensions of this app: two in ExtensionsA.al, one in ExtensionsB.al.
table 50880 "NFI Several"
{
    fields
    {
        field(1; A; Integer) { }
    }

    keys
    {
        key(PK; A) { }
    }
}

// Its extensions are in the files a/Ext.al, Beta.al and gamma.al of the folder files.
table 50881 "NFI Files"
{
    fields
    {
        field(1; A; Integer) { }
    }

    keys
    {
        key(PK; A) { }
    }
}

// Its extensions are in the files N-a.al, N.al, Na.al, N_a.al and N/X.al of the folder names.
table 50890 "NFI Names"
{
    fields
    {
        field(1; A; Integer) { }
    }

    keys
    {
        key(PK; A) { }
    }
}

// TableType = Temporary, the key on its last field (Order_TableTypeTemporary of corpus PR 2415).
table 50869 "NFI Table Type Temp"
{
    TableType = Temporary;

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

// TableType = CRM (Order_TableTypeCRM of corpus PR 2415).
table 50870 "NFI Table Type CRM"
{
    TableType = CRM;
    ExternalName = 'nfi';

    fields
    {
        field(3; C; Integer) { }
        field(1; A; Integer) { }
        field(2; B; Integer) { }
    }

    keys
    {
        key(PK; B) { }
    }
}

// The same two tables, each with an extension that adds no field: no cell has one, so they keep the order of main.
table 50887 "NFI Temp Procedure"
{
    TableType = Temporary;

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

table 50888 "NFI CRM Procedure"
{
    TableType = CRM;
    ExternalName = 'nfi';

    fields
    {
        field(3; C; Integer) { }
        field(1; A; Integer) { }
        field(2; B; Integer) { }
    }

    keys
    {
        key(PK; B) { }
    }
}
