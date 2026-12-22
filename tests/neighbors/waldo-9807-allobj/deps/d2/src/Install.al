table 69822 "AO D2 Log"
{
    fields
    {
        field(1; "Code"; Code[20]) { }
        field(2; Value; Text[250]) { }
    }
    keys { key(PK; "Code") { Clustered = true; } }
}

codeunit 69821 "AO D2 Install"
{
    Subtype = Install;

    local procedure Put(Code: Code[20]; Value: Text)
    var
        Log: Record "AO D2 Log";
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
        // RetenPolAllowedTblImpl.IsAllowedTable's shape (al-runner issue 9807): AllObjWithCaption.Get(Table, id), presence only.
        Put('CAPOWN', Format(Cap.Get(Cap."Object Type"::Table, 69822)));
        // A Get of the own table's Table row and its App Package ID (corpus PR 1608 AllObjRow).
        if Own.Get(Own."Object Type"::Table, 69822) then
            Put('PKG', Format(Own."App Package ID"))
        else
            Put('PKG', 'No');
        // The test app's table: the test app installs after this app.
        Put('LATER', Format(O.Get(O."Object Type"::Table, 69891)));
        // The rows of the own package (TryCounts).
        O.Reset();
        O.SetRange("App Package ID", Own."App Package ID");
        Put('COUNT', Format(O.Count()));
    end;
}
