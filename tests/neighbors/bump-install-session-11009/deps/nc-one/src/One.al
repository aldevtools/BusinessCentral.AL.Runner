// One install routine in the company part writes this table: it is in no row order (an app with two install routines in
// one part has every table its routines write in it).
table 52950 "NC One Log"
{
    DataClassification = SystemMetadata;
    fields { field(1; "No."; Integer) { } }
    keys { key(PK; "No.") { Clustered = true; } }
}

codeunit 52951 "NC Install One"
{
    Subtype = Install;
    trigger OnInstallAppPerCompany()
    var
        Row: Record "NC One Log";
    begin
        Row."No." := 1;
        Row.Insert();
    end;
}
