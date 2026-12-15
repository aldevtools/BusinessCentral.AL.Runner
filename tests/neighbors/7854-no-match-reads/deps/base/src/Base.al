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
