table 69612 "AOX D1 Log"
{
    fields
    {
        field(1; "Code"; Code[20]) { }
        field(2; Value; Text[250]) { }
    }
    keys { key(PK; "Code") { Clustered = true; } }
}

table 69613 "AOX D1 Count Log"
{
    fields
    {
        field(1; "Code"; Code[20]) { }
        field(2; Value; Text[250]) { }
    }
    keys { key(PK; "Code") { Clustered = true; } }
}

codeunit 69611 "AOX D1 Install"
{
    Subtype = Install;

    local procedure Put(Code: Code[20]; Value: Text)
    var
        Log: Record "AOX D1 Log";
    begin
        Log."Code" := Code;
        Log.Value := Value;
        if Log.Insert() then;
    end;

    trigger OnInstallAppPerCompany()
    var
        O: Record AllObj;
        Own: Record AllObj;
        C: Record AllObj;
        CountLog: Record "AOX D1 Count Log";
    begin
        // The own Table row (RetenPolAllowedTblImpl.ModuleOwnsTable's shape), in the same log table as the read below.
        if Own.Get(Own."Object Type"::Table, 69612) then
            Put('NAME', Own."Object Name");
        // The Table row of AOX D2, an app with no dependency path to this one.
        Put('OTHER', Format(O.Get(O."Object Type"::Table, 69622)));
        // A Count of AOX D2's rows (its id range), in a log table of its own.
        C.SetRange("Object ID", 69620, 69629);
        CountLog."Code" := 'COUNT';
        CountLog.Value := Format(C.Count());
        if CountLog.Insert() then;
    end;
}
