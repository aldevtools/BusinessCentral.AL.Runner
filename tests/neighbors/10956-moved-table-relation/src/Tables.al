// Shapes that keep compiling and give the same result on main and on head: a name that finds a Moved table the check
// does not judge. The shapes that give AL0797 cannot sit in this app (a compile error fails the whole app): they are
// Rust tests in crates/al-sema/src/alcodes/tests/moved_table_references.rs and must-not-compile cases 5527 to 5585.

// The Moved table of the same name as a live table of the dependency: the name finds the live table (5584).
table 50100 "NB Twin"
{
    ObsoleteState = Moved;
    ObsoleteReason = 'Moved to the library.';
    ObsoleteTag = '1.0';
    MovedTo = '0b8e7d6c-5a49-4382-a1f0-e9d8c7b6a594';
    fields { field(1; "Code"; Code[20]) { } }
    keys { key(PK; "Code") { Clustered = true; } }
}

table 50101 "NB Moved Target"
{
    ObsoleteState = Moved;
    ObsoleteReason = 'Moved to another app.';
    ObsoleteTag = '1.0';
    MovedTo = '5c6d7e8f-1a2b-4c3d-9e0f-a1b2c3d4e5f8';
    fields { field(1; "Code"; Code[20]) { } }
    keys { key(PK; "Code") { Clustered = true; } }
}

// The name sits in a table that is itself Moved (5581).
table 50102 "NB Moved Host"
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

// A Moved table without a MovedTo (the compiler also gives AL0834) and a Pending table (AL0432): main's result.
table 50103 "NB No MovedTo"
{
    ObsoleteState = Moved;
    ObsoleteReason = 'Moved to another app.';
    ObsoleteTag = '1.0';
    fields { field(1; "Code"; Code[20]) { } }
    keys { key(PK; "Code") { Clustered = true; } }
}

table 50104 "NB Pending"
{
    ObsoleteState = Pending;
    ObsoleteReason = 'Will move.';
    ObsoleteTag = '1.0';
    fields { field(1; "Code"; Code[20]) { } }
    keys { key(PK; "Code") { Clustered = true; } }
}

table 50105 "NB Source"
{
    fields
    {
        field(1; Id; Integer) { }
        // A Moved field names the Moved table (5581).
        field(2; MovedField; Code[20])
        {
            ObsoleteState = Moved;
            ObsoleteReason = 'Moved to another app.';
            ObsoleteTag = '1.0';
            MovedTo = '5c6d7e8f-1a2b-4c3d-9e0f-a1b2c3d4e5f8';
            TableRelation = "NB Moved Target";
        }
        field(3; ToTwin; Code[20]) { TableRelation = "NB Twin"; }
        field(4; ToNoMovedTo; Code[20]) { TableRelation = "NB No MovedTo"; }
        field(5; ToPending; Code[20]) { TableRelation = "NB Pending"; }
        field(6; ToQualified; Code[20]) { TableRelation = NbNs."NB Moved Qualified"; }
        field(7; TwinCount; Integer) { FieldClass = FlowField; CalcFormula = count("NB Twin"); }
    }
    keys { key(PK; Id) { Clustered = true; } }
}
