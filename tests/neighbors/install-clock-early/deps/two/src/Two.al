// A dependency app with two install routines that write one table.
table 50360 "ICT Two Routines"
{
    fields
    {
        field(1; Id; Integer) { }
    }
    keys { key(PK; Id) { } }
}
codeunit 50361 "ICT Install One"
{
    Subtype = Install;

    trigger OnInstallAppPerCompany()
    var
        Row: Record "ICT Two Routines";
    begin
        Row.Id := 1;
        if Row.Insert() then;
    end;
}
codeunit 50362 "ICT Install Two"
{
    Subtype = Install;

    trigger OnInstallAppPerCompany()
    var
        Row: Record "ICT Two Routines";
    begin
        Row.Id := 2;
        if Row.Insert() then;
    end;
}
