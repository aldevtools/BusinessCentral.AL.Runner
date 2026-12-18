// Shapes that keep compiling on head: a name that finds a Moved table the check does not judge (a MovedTo that names a
// loaded app, a missing ObsoleteReason, another obsolete state, a name inside an object that is itself Moved), and a
// name that finds a table that is not moved. The shapes that give AL0797 cannot sit in this app (a compile error fails
// the whole app): they are Rust tests in crates/al-sema/src/alcodes/tests/moved_table_references.rs.
table 50100 "NB Moved To Self"
{
    ObsoleteState = Moved;
    ObsoleteReason = 'Moved to another app.';
    ObsoleteTag = '1.0';
    MovedTo = '6f1d5c2e-7a3b-4d8e-9c10-2b4a6c8e0f13';
    fields { field(1; "Code"; Code[20]) { } }
    keys { key(PK; "Code") { Clustered = true; } }
}

table 50101 "NB Moved To Dependency"
{
    ObsoleteState = Moved;
    ObsoleteReason = 'Moved to the library.';
    ObsoleteTag = '1.0';
    MovedTo = '0b8e7d6c-5a49-4382-a1f0-e9d8c7b6a594';
    fields { field(1; "Code"; Code[20]) { } }
    keys { key(PK; "Code") { Clustered = true; } }
}

table 50102 "NB Moved No Reason"
{
    ObsoleteState = Moved;
    ObsoleteTag = '1.0';
    MovedTo = '5c6d7e8f-1a2b-4c3d-9e0f-a1b2c3d4e5f8';
    fields { field(1; "Code"; Code[20]) { } }
    keys { key(PK; "Code") { Clustered = true; } }
}

table 50103 "NB Pending"
{
    ObsoleteState = Pending;
    ObsoleteReason = 'Will move.';
    ObsoleteTag = '1.0';
    fields { field(1; "Code"; Code[20]) { } }
    keys { key(PK; "Code") { Clustered = true; } }
}

table 50104 "NB Plain"
{
    fields { field(1; "Code"; Code[20]) { } }
    keys { key(PK; "Code") { Clustered = true; } }
}

table 50105 "NB Moved Target"
{
    ObsoleteState = Moved;
    ObsoleteReason = 'Moved to another app.';
    ObsoleteTag = '1.0';
    MovedTo = '5c6d7e8f-1a2b-4c3d-9e0f-a1b2c3d4e5f8';
    fields { field(1; "Code"; Code[20]) { } }
    keys { key(PK; "Code") { Clustered = true; } }
}

// The relation sits in a table that is itself Moved.
table 50106 "NB Moved Source"
{
    ObsoleteState = Moved;
    ObsoleteReason = 'Moved to another app.';
    ObsoleteTag = '1.0';
    MovedTo = '5c6d7e8f-1a2b-4c3d-9e0f-a1b2c3d4e5f8';
    fields
    {
        field(1; Id; Integer) { }
        field(2; Rel; Code[20]) { TableRelation = "NB Moved Target"; }
    }
    keys { key(PK; Id) { Clustered = true; } }
}

table 50107 "NB Source"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; ToPlain; Code[20]) { TableRelation = "NB Plain"; }
        field(3; ToSelfMoved; Code[20]) { TableRelation = "NB Moved To Self"; }
        field(4; ToDependencyMoved; Code[20]) { TableRelation = "NB Moved To Dependency"; }
        field(5; ToNoReason; Code[20]) { TableRelation = "NB Moved No Reason"; }
        field(6; ToPending; Code[20]) { TableRelation = "NB Pending"; }
        field(7; TotalSelf; Integer) { FieldClass = FlowField; CalcFormula = count("NB Moved To Self"); }
    }
    keys { key(PK; Id) { Clustered = true; } }
}
