// SessionSettings.Init when the session changes its own User Personalization row, and in a session StartSession started.
// Expected values: BC 28.5, standalone app, unless a test says otherwise. Every test starts from the row 1033/1033/UTC.
table 50100 "NB SR Log"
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

codeunit 50100 "NB SR Tool"
{
    procedure Now(): Text
    var
        SS: SessionSettings;
    begin
        SS.Init();
        exit(Format(SS.LanguageId()) + '/' + Format(SS.LocaleId()) + '/' + SS.TimeZone());
    end;

    procedure SetRow(Lang: Integer; Loc: Integer; Zone: Text)
    var
        Pers: Record "User Personalization";
    begin
        if not Pers.Get(UserSecurityId()) then begin
            Pers.Init();
            Pers."User SID" := UserSecurityId();
            Pers.Insert();
        end;
        Pers."Language ID" := Lang;
        Pers."Locale ID" := Loc;
        Pers."Time Zone" := CopyStr(Zone, 1, MaxStrLen(Pers."Time Zone"));
        Pers.Modify();
    end;

    procedure Check(Actual: Text; Expected: Text)
    begin
        if Actual <> Expected then
            Error('expected <%1>, got <%2>', Expected, Actual);
    end;
}

codeunit 50101 "NB SR Change Fail"
{
    trigger OnRun()
    var
        Tool: Codeunit "NB SR Tool";
    begin
        Tool.SetRow(1031, 1031, 'Tokyo Standard Time');
        if Tool.Now() <> '' then
            Error('planned');
    end;
}

codeunit 50102 "NB SR Ran"
{
    trigger OnRun()
    var
        Log: Record "NB SR Log";
        Tool: Codeunit "NB SR Tool";
        T: Text;
    begin
        T := Tool.Now();
        if Codeunit.Run(Codeunit::"NB SR Change Fail") then;
        T += ' ' + Tool.Now();
        Tool.SetRow(1031, 1031, 'Tokyo Standard Time');
        T += ' ' + Tool.Now();
        Commit();
        T += ' ' + Tool.Now();
        Log.PK := 'RAN';
        Log.Txt := CopyStr(T, 1, MaxStrLen(Log.Txt));
        Log.Insert();
    end;
}

codeunit 50110 "NB SR Disabled Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Disabled;

    var
        Tool: Codeunit "NB SR Tool";
        German: Label '1031/1031/Tokyo Standard Time', Locked = true;
        English: Label '1033/1033/UTC', Locked = true;

    local procedure Start()
    begin
        Tool.SetRow(1033, 1033, 'UTC');
        Commit();
    end;

    [Test]
    procedure Uncommitted_And_Committed()
    begin
        Start();
        Tool.SetRow(1031, 1031, 'Tokyo Standard Time');
        Tool.Check(Tool.Now(), German);
        Commit();
        Tool.Check(Tool.Now(), German);
        Start();
        Tool.Check(Tool.Now(), English);
    end;

    [Test]
    procedure RolledBack_AssertError()
    begin
        Start();
        Tool.SetRow(1031, 1031, 'Tokyo Standard Time');
        Tool.Check(Tool.Now(), German);
        asserterror Error('planned');
        Tool.Check(Tool.Now(), English);
    end;

    [Test]
    procedure RolledBack_CodeunitRun()
    begin
        Start();
        if Codeunit.Run(Codeunit::"NB SR Change Fail") then;
        Tool.Check(Tool.Now(), English);
    end;

    [Test]
    procedure One_Field()
    begin
        Start();
        Tool.SetRow(1031, 1033, 'UTC');
        Tool.Check(Tool.Now(), '1031/1033/UTC');
        Tool.SetRow(1033, 1031, 'UTC');
        Tool.Check(Tool.Now(), '1033/1031/UTC');
        Tool.SetRow(1033, 1033, 'Tokyo Standard Time');
        Tool.Check(Tool.Now(), '1033/1033/Tokyo Standard Time');
        Start();
    end;

    [Test]
    procedure Blank_Values()
    begin
        Start();
        Tool.SetRow(0, 0, '');
        Commit();
        Tool.Check(Tool.Now(), '0/0/');
        Start();
    end;

    [Test]
    procedure No_Row()
    var
        Pers: Record "User Personalization";
        Old: Integer;
        T: Text;
    begin
        Start();
        Old := GlobalLanguage();
        GlobalLanguage(1030);
        Pers.Get(UserSecurityId());
        Pers.Delete();
        T := Tool.Now();
        GlobalLanguage(Old);
        Start();
        Tool.Check(T, '1030/1033/UTC');
    end;

    [Test]
    procedure GlobalLanguage_Other_Than_Row()
    var
        Old: Integer;
        T: Text;
    begin
        Start();
        Old := GlobalLanguage();
        GlobalLanguage(1030);
        T := Tool.Now();
        GlobalLanguage(Old);
        Tool.Check(T, English);
    end;

    [Test]
    procedure Started_Session_Own_Change()
    var
        Log: Record "NB SR Log";
        Id: Integer;
    begin
        Log.DeleteAll();
        Start();
        StartSession(Id, Codeunit::"NB SR Ran");
        Sleep(1500);
        SelectLatestVersion();
        Log.Get('RAN');
        Start();
        Tool.Check(Log.Txt, English + ' ' + English + ' ' + German + ' ' + German);
    end;
}

// This codeunit and the next have lower ids than the Disabled one: on main its failed tests keep later codeunits from running.
codeunit 50109 "NB SR Codeunit Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Codeunit;

    [Test]
    procedure Uncommitted_And_Committed()
    var
        Tool: Codeunit "NB SR Tool";
    begin
        Tool.SetRow(1033, 1033, 'UTC');
        Commit();
        Tool.SetRow(1031, 1031, 'Tokyo Standard Time');
        Tool.Check(Tool.Now(), '1031/1031/Tokyo Standard Time');
        Commit();
        Tool.Check(Tool.Now(), '1031/1031/Tokyo Standard Time');
    end;
}

// Neighbor: Function isolation is not measured in BC. This shows only that the head keeps main's answer.
codeunit 50108 "NB SR Function Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Function;

    [Test]
    procedure Uncommitted()
    var
        Tool: Codeunit "NB SR Tool";
    begin
        Tool.SetRow(1033, 1033, 'UTC');
        Commit();
        Tool.SetRow(1031, 1031, 'Tokyo Standard Time');
        Tool.Check('Init answers ' + Tool.Now(), 'not measured');
    end;

    [Test]
    procedure GlobalLanguage_Other_Than_Row()
    var
        Tool: Codeunit "NB SR Tool";
        Old: Integer;
        T: Text;
    begin
        Tool.SetRow(1033, 1033, 'UTC');
        Commit();
        Old := GlobalLanguage();
        GlobalLanguage(1031);
        T := Tool.Now();
        GlobalLanguage(Old);
        Tool.Check(T, '1031/1033/UTC');
    end;
}

// Neighbor: Init after RequestSessionUpdate(false) of the same test is not measured in BC and keeps main's answer, here and in a
// session started after it. An Init in a later test reads the row
// (corpus:"W5 SessSettings Tests"/SessionSettings_Init_FollowsGlobalLanguage).
codeunit 50107 "NB SR Update Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Disabled;

    var
        Tool: Codeunit "NB SR Tool";

    local procedure Request(): Text
    var
        SS: SessionSettings;
        T: Text;
    begin
        Tool.SetRow(1033, 1033, 'UTC');
        Commit();
        GlobalLanguage(1031);
        SS.Init();
        SS.RequestSessionUpdate(false);
        T := Tool.Now();
        exit(T);
    end;

    [Test]
    [HandlerFunctions('Settings')]
    procedure A_Same_Test()
    var
        T: Text;
    begin
        T := Request();
        GlobalLanguage(1033);
        Tool.Check(T, '1031/1033/UTC');
    end;

    [Test]
    [HandlerFunctions('Settings')]
    procedure B_Session_Started_After()
    var
        Log: Record "NB SR Log";
        Id: Integer;
    begin
        Log.DeleteAll();
        if Request() = '' then;
        StartSession(Id, Codeunit::"NB SR Reads");
        GlobalLanguage(1033);
        Sleep(1500);
        SelectLatestVersion();
        Log.Get('READS');
        Tool.Check(Log.Txt, '1031/1033/UTC');
    end;

    [Test]
    procedure C_Later_Test()
    var
        T: Text;
    begin
        GlobalLanguage(1031);
        T := Tool.Now();
        GlobalLanguage(1033);
        Tool.Check(T, '1033/1033/UTC');
    end;

    [SessionSettingsHandler]
    procedure Settings(var SS: SessionSettings): Boolean
    begin
        exit(false);
    end;
}

codeunit 50103 "NB SR Reads"
{
    trigger OnRun()
    var
        Log: Record "NB SR Log";
        Tool: Codeunit "NB SR Tool";
    begin
        Log.PK := 'READS';
        Log.Txt := CopyStr(Tool.Now(), 1, MaxStrLen(Log.Txt));
        Log.Insert();
    end;
}
