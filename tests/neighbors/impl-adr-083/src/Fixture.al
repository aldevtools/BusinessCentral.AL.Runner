table 58300 "ARS Row"
{
    DataClassification = SystemMetadata;
    fields { field(1; Code; Code[10]) { } }
    keys { key(PK; Code) { Clustered = true; } }
}

table 58301 "ARS Other"
{
    DataClassification = SystemMetadata;
    fields { field(1; Code; Code[10]) { } }
    keys { key(PK; Code) { Clustered = true; } }
}

// Install code that writes ARS Row and is then refused (ADR-083 decision 2): `Evaluate` of `1D` into a Date is not pinned.
codeunit 58300 "ARS Install"
{
    Subtype = Install;

    trigger OnInstallAppPerCompany()
    var
        Row: Record "ARS Row";
        D: Date;
    begin
        Row.Code := 'INST';
        Row.Insert();
        Evaluate(D, '1D');
    end;
}
