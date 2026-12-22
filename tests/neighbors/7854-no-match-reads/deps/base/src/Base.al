// A table of a dependency app, and code of that app that reads it.
table 78700 "NMN Dep"
{
    fields { field(1; "Code"; Code[10]) { } field(2; Active; Boolean) { } }
    keys { key(PK; "Code") { Clustered = true; } }
}

codeunit 78701 "NMN Dep Reader"
{
    Permissions = tabledata "NMN Dep" = rm;

    procedure CountActive(): Integer
    var
        R: Record "NMN Dep";
    begin
        R.SetRange(Active, true);
        exit(R.Count());
    end;

    procedure NoneActive(): Boolean
    var
        R: Record "NMN Dep";
    begin
        R.SetRange(Active, true);
        exit(R.IsEmpty());
    end;
}

// The table of the pinned shape (Cells.al, cell 29) in a dependency app, with a set of the same app.
table 78702 "NMN Dep Int" { fields { field(1; Id; Integer) { } } keys { key(PK; Id) { Clustered = true; } } }
table 78703 "NMN Dep Other" { fields { field(1; Id; Integer) { } } keys { key(PK; Id) { Clustered = true; } } }
permissionset 78704 "NMN Dep None" { Assignable = true; Permissions = tabledata "NMN Dep Other" = R; }
