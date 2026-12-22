table 51110 "Unit Limit Feature 8005"
{
    fields
    {
        field(1; "Code"; Code[20]) { }
    }
    keys { key(PK; "Code") { Clustered = true; } }
}

codeunit 51111 "Unit Limit A Install 8005"
{
    Subtype = Install;

    // meets each B app through its subscriber: A's install reads from 5 apps
    trigger OnInstallAppPerCompany()
    var
        Events: Codeunit "Unit Limit Events 8005";
        Feature: Record "Unit Limit Feature 8005";
    begin
        Events.InitializeMappings();
        Feature."Code" := 'A-FEATURE';
        if Feature.Insert() then;
    end;
}
