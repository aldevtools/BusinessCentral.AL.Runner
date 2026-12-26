table 79900 "PN Head" { fields { field(1; Id; Integer) { } } keys { key(PK; Id) { Clustered = true; } } }
table 79903 "PN Note Head" { fields { field(1; Id; Integer) { } field(2; Note; Blob) { } } keys { key(PK; Id) { Clustered = true; } } }
table 79901 "PN Line"
{
    fields { field(1; Doc; Code[20]) { } field(2; "Line No."; Integer) { } field(3; Cust; Integer) { } }
    keys { key(PK; Doc, "Line No.") { Clustered = true; } key(Link; Cust) { } }
}
table 79902 "PN Seen" { fields { field(1; Id; Integer) { } } keys { key(PK; Id) { Clustered = true; } } }
codeunit 79900 "PN Log"
{
    SingleInstance = true;
    var L: Text;
    procedure Add(E: Text) begin if L <> '' then L += ' | '; L += E; end;
    procedure Take(): Text var R: Text; begin R := L; L := ''; exit(R); end;
}
