// Neighbor: SessionSettings.Init in a session that StartSession started after RequestSessionUpdate(false) of the same test is not
// measured in BC and keeps main's answer.
table 50100 "NB SU Log"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; PK; Code[20]) { }
        field(2; Txt; Text[500]) { }
    }
    keys
    {
        key(PK; PK) { Clustered = true; }
    }
}

codeunit 50100 "NB SU Reads"
{
    trigger OnRun()
    var
        Log: Record "NB SU Log";
        SS: SessionSettings;
    begin
        SS.Init();
        Log.PK := 'READS';
        Log.Txt := Format(SS.LanguageId()) + '/' + Format(SS.LocaleId());
        Log.Insert();
    end;
}

codeunit 50101 "NB SU Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    [HandlerFunctions('Settings')]
    procedure Session_Started_After_Request()
    var
        Log: Record "NB SU Log";
        SS: SessionSettings;
        Id: Integer;
    begin
        Log.DeleteAll();
        Commit();
        GlobalLanguage(1031);
        SS.Init();
        SS.RequestSessionUpdate(false);
        StartSession(Id, Codeunit::"NB SU Reads");
        GlobalLanguage(1033);
        Sleep(1500);
        SelectLatestVersion();
        Log.Get('READS');
        if Log.Txt <> '1031/1033' then
            Error('expected <1031/1033>, got <%1>', Log.Txt);
    end;

    [SessionSettingsHandler]
    procedure Settings(var SS: SessionSettings): Boolean
    begin
        exit(false);
    end;
}
