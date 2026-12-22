table 69622 "AOX D2 Log"
{
    fields
    {
        field(1; "Code"; Code[20]) { }
        field(2; Value; Text[250]) { }
    }
    keys { key(PK; "Code") { Clustered = true; } }
}

codeunit 69621 "AOX D2 Install"
{
    Subtype = Install;

    local procedure Put(Code: Code[20]; Value: Text)
    var
        Log: Record "AOX D2 Log";
    begin
        Log."Code" := Code;
        Log.Value := Value;
        if Log.Insert() then;
    end;

    trigger OnInstallAppPerCompany()
    var
        O: Record AllObj;
        Cap: Record AllObjWithCaption;
        Own: Record AllObj;
    begin
        // RetenPolAllowedTblImpl.ModuleOwnsTable's shape: Get(Table, id), then Object Name (not measured by corpus PR 1608).
        if Own.Get(Own."Object Type"::Table, 69622) then
            Put('NAME', Own."Object Name");
    end;
}
