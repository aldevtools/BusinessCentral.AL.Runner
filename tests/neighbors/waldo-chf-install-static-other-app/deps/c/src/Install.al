table 61930 "FP CHS TC"
{
    fields
    {
        field(1; "Code"; Code[20]) { }
        field(2; Description; Text[100]) { }
    }
    keys { key(PK; "Code") { Clustered = true; } }
}

codeunit 61932 "FP CHS C Install"
{
    Subtype = Install;

    trigger OnInstallAppPerCompany()
    var
        Row: Record "FP CHS TC";
    begin
        Row."Code" := 'C';
        Row.Description := 'install of c';
        Row.Insert();
    end;
}
