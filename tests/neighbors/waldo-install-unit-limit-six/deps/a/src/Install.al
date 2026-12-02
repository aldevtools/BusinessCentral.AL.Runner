table 51210 "Unit Limit Feature 8006"
{
    fields
    {
        field(1; "Code"; Code[20]) { }
    }
    keys { key(PK; "Code") { Clustered = true; } }
}

codeunit 51211 "Unit Limit A Install 8006"
{
    Subtype = Install;

    // meets each B app through its subscriber: A's install reads from 6 apps
    trigger OnInstallAppPerCompany()
    var
        Events: Codeunit "Unit Limit Events 8006";
        Feature: Record "Unit Limit Feature 8006";
    begin
        Events.InitializeMappings();
        Feature."Code" := 'A-FEATURE';
        if Feature.Insert() then;
    end;
}
