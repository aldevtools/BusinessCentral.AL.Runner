table 58300 "ARC Row"
{
    DataClassification = SystemMetadata;
    fields { field(1; Code; Code[10]) { } }
    keys { key(PK; Code) { Clustered = true; } }
}

table 58301 "ARC Other"
{
    DataClassification = SystemMetadata;
    fields { field(1; Code; Code[10]) { } }
    keys { key(PK; Code) { Clustered = true; } }
}

table 58302 "ARC Copy"
{
    DataClassification = SystemMetadata;
    fields { field(1; Code; Code[10]) { } }
    keys { key(PK; Code) { Clustered = true; } }
}

table 58303 "ARC Refused Out"
{
    DataClassification = SystemMetadata;
    fields { field(1; Code; Code[10]) { } }
    keys { key(PK; Code) { Clustered = true; } }
}

// Install code that writes ARC Row and is then refused: `Evaluate` of `1D` into a Date is not pinned.
codeunit 58300 "ARC Install"
{
    Subtype = Install;

    trigger OnInstallAppPerCompany()
    var
        Row: Record "ARC Row";
        D: Date;
    begin
        Row.Code := 'INST';
        Row.Insert();
        Evaluate(D, '1D');
    end;
}
