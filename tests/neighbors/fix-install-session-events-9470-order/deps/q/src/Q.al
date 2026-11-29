// Q: per-company install code that writes a row of its own table; no dependency path to P.
table 52973 "IS Order Q Row"
{
    fields
    {
        field(1; "Code"; Code[20]) { }
    }
    keys { key(PK; "Code") { Clustered = true; } }
}

codeunit 52974 "IS Q Install"
{
    Subtype = Install;

    trigger OnInstallAppPerCompany()
    var
        Row: Record "IS Order Q Row";
    begin
        Row."Code" := 'Q';
        Row.Insert();
    end;
}
