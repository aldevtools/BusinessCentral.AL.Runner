table 69712 "AON D1 Log"
{
    fields
    {
        field(1; "Code"; Code[20]) { }
        field(2; Value; Text[250]) { }
    }
    keys { key(PK; "Code") { Clustered = true; } }
}

codeunit 69711 "AON D1 Install"
{
    Subtype = Install;

    local procedure Put(Code: Code[20]; Value: Text)
    var
        Log: Record "AON D1 Log";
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
        // Served (corpus PR 1608): a Get of a table of the test app, which installs after this app.
        Put('LATER', Format(O.Get(O."Object Type"::Table, 69791)));
        // Not measured: a Get of a page of the test app (only Table, TableData and Codeunit rows are).
        Put('LATERPAGE', Format(O.Get(O."Object Type"::Page, 69792)));
        // Not measured: Object Name of the own table (RetenPolAllowedTblImpl.ModuleOwnsTable reads it).
        if Own.Get(Own."Object Type"::Table, 69712) then
            Put('NAME', Own."Object Name");
        // Not measured: a filter on Object Name.
        O.Reset();
        O.SetRange("Object Name", 'AON D1 Log');
        Put('BYNAME', Format(O.Count()));
        // Not measured: a platform row.
        Put('PLATFORM', Format(Cap.Get(Cap."Object Type"::Table, 2000000038)));
    end;
}
