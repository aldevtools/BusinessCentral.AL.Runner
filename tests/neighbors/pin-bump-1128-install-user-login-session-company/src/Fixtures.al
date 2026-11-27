table 50070 "NB ULS Log"
{
    DataPerCompany = false;
    fields
    {
        field(1; Id; Integer) { AutoIncrement = true; }
        field(2; Company; Text[60]) { }
        field(3; Answer; Text[30]) { }
    }
    keys { key(PK; Id) { Clustered = true; } }
}

codeunit 50071 "NB ULS Subs"
{
    // Reads User Login in the install session of the session company only: decision 5 never applies there, so main and
    // head answer it from the store alike (install-upgrade/IsInstallSessionTests.al:88 measures that the answer does not
    // change; which row BC holds there is not measured, and this change does not touch that path).
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Extension Triggers", 'OnInstallAppPerCompany', '', false, false)]
    local procedure InstallPerCompany()
    var
        Log: Record "NB ULS Log";
        RecRef: RecordRef;
        SidRef: FieldRef;
    begin
        if CompanyName() = 'My Company' then
            exit;
        RecRef.Open(9008);
        SidRef := RecRef.Field(1);
        SidRef.SetRange(UserSecurityId());
        Log.Company := CopyStr(CompanyName(), 1, MaxStrLen(Log.Company));
        if RecRef.FindFirst() then
            Log.Answer := 'row'
        else
            Log.Answer := 'no row';
        Log.Insert();
    end;
}
