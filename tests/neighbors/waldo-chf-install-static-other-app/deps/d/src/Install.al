table 61940 "FP CHS TD"
{
    fields
    {
        field(1; "Code"; Code[20]) { }
        field(2; Description; Text[100]) { }
    }
    keys { key(PK; "Code") { Clustered = true; } }
}

codeunit 61942 "FP CHS D Install"
{
    Subtype = Install;

    trigger OnInstallAppPerCompany()
    var
        Row: Record "FP CHS TD";
    begin
        Row."Code" := 'D';
        Row.Description := 'install of d';
        Row.Insert();
    end;
}
