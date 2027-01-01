// Issue 12177: StartSession into another company. Expected values: BC 28.5, standalone app
// (P77 Tests); the cells of the corpus are OTHERCOMP and VARCOMP of corpus PR 2924 and the order of corpus PR 2935.
table 50100 "NB OC Arm"
{
    DataPerCompany = false;
    fields { field(1; PK; Code[10]) { } field(2; Mode; Code[20]) { } field(3; Home; Text[30]) { } }
    keys { key(PK; PK) { } }
}

table 50101 "NB OC Log"
{
    DataPerCompany = false;
    fields { field(1; No; Integer) { AutoIncrement = true; } field(2; Txt; Text[250]) { } }
    keys { key(PK; No) { } }
}

table 50102 "NB OC Row"
{
    fields { field(1; PK; Integer) { } field(2; Txt; Text[100]) { } }
    keys { key(PK; PK) { } }
}

codeunit 50101 "NB OC State"
{
    SingleInstance = true;

    var
        N: Integer;

    procedure Next(): Integer
    begin
        N += 1;
        exit(N);
    end;
}

codeunit 50102 "NB OC Tools"
{
    procedure Log(Txt: Text)
    var
        L: Record "NB OC Log";
    begin
        L.Txt := CopyStr(Txt, 1, MaxStrLen(L.Txt));
        L.Insert();
    end;

    procedure Mode(): Code[20]
    var
        Arm: Record "NB OC Arm";
    begin
        if Arm.Get('A') then
            exit(Arm.Mode);
    end;

    procedure Rows(): Text
    var
        Row: Record "NB OC Row";
        T: Text;
    begin
        if Row.FindSet() then
            repeat
                T += Row.Txt + ';';
            until Row.Next() = 0;
        exit('[' + T + ']');
    end;
}

codeunit 50103 "NB OC Subs"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Company Triggers", 'OnCompanyOpen', '', false, false)]
    local procedure OnOpen()
    var
        Row: Record "NB OC Row";
        State: Codeunit "NB OC State";
        Tools: Codeunit "NB OC Tools";
    begin
        if Tools.Mode() = '' then
            exit;
        Tools.Log('open ' + CompanyName() + ' ' + Format(State.Next()));
        if Tools.Mode() = 'OPENERR' then begin
            Row.PK := 5;
            Row.Insert();
            Error('open error');
        end;
    end;
}

codeunit 50104 "NB OC Ran"
{
    trigger OnRun()
    var
        Row: Record "NB OC Row";
        State: Codeunit "NB OC State";
        Tools: Codeunit "NB OC Tools";
        Settings: SessionSettings;
        Id: Integer;
        Ok: Boolean;
    begin
        Settings.Init();
        Tools.Log('run ' + CompanyName() + ' ' + Row.CurrentCompany() + ' ' + Format(State.Next()) + ' ' + Tools.Rows() + ' settings ' + Settings.Company());
        Row.PK := 2;
        Row.Txt := 'session';
        Row.Insert();
        case Tools.Mode() of
            'ERR':
                Error('session error');
            'NEST':
                Ok := StartSession(Id, Codeunit::"NB OC Nothing");
            'NESTHOME':
                Ok := StartSession(Id, Codeunit::"NB OC Nothing", 'CRONUS International Ltd.');
            'DELHOME':
                DeleteTestCompany();
            'DELOWN':
                DeleteOwnCompanyThroughABlank();
        end;
    end;

    local procedure DeleteOwnCompanyThroughABlank()
    var
        Company: Record Company;
    begin
        Company.Name := 'NB Other Co ';
        Company.Delete();
    end;

    local procedure DeleteTestCompany()
    var
        Company: Record Company;
    begin
        Company.Get('CRONUS International Ltd.');
        Company.Delete();
    end;
}

codeunit 50105 "NB OC Nothing"
{
    trigger OnRun()
    begin
    end;
}

codeunit 50106 "NB OC Ran Rec"
{
    TableNo = "NB OC Row";

    trigger OnRun()
    begin
    end;
}

codeunit 50108 "NB OC Values"
{
    trigger OnRun()
    var
        Row: Record "NB OC Row";
        Tools: Codeunit "NB OC Tools";
    begin
        case Tools.Mode() of
            'AREA':
                Tools.Log('area [' + ApplicationArea() + ']');
            'GERMAN':
                begin
                    GlobalLanguage(1031);
                    asserterror Row.Get(99);
                end;
        end;
    end;
}

codeunit 50107 "NB OC Reads Dep"
{
    trigger OnRun()
    var
        Row: Record "NB OC Dep Row";
    begin
        if Row.FindFirst() then;
    end;
}

codeunit 50100 "NB OC Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Disabled;

    local procedure Other(): Text[30]
    begin
        exit('NB Other Co');
    end;

    local procedure Prepare(Mode: Code[20])
    var
        Arm: Record "NB OC Arm";
        L: Record "NB OC Log";
        Row: Record "NB OC Row";
        DepArm: Record "NB OC Dep Arm";
    begin
        Arm.DeleteAll();
        DepArm.DeleteAll();
        L.DeleteAll();
        Row.DeleteAll();
        Row.PK := 1;
        Row.Txt := 'home';
        Row.Insert();
        Row.ChangeCompany(Other());
        Row.DeleteAll();
        Row.PK := 1;
        Row.Txt := 'other';
        Row.Insert();
        Arm.PK := 'A';
        Arm.Mode := Mode;
        Arm.Insert();
        Commit();
        ClearLastError();
    end;

    local procedure Expect(Started: Boolean; Logged: Text)
    var
        Arm: Record "NB OC Arm";
        L: Record "NB OC Log";
        Row: Record "NB OC Row";
        Tools: Codeunit "NB OC Tools";
        T: Text;
    begin
        T := Format(Started, 0, 9) + '|' + GetLastErrorText();
        if L.FindSet() then
            repeat
                T += '|' + L.Txt;
            until L.Next() = 0;
        T += '|' + CompanyName() + ' ' + Tools.Rows() + ' ';
        Row.ChangeCompany(Other());
        if Row.FindSet() then
            repeat
                T += Row.Txt + ';';
            until Row.Next() = 0;
        Arm.DeleteAll();
        Commit();
        if T <> Logged then
            Error('%1', T);
    end;

    local procedure Served(): Text
    begin
        exit('true||open NB Other Co 1|run NB Other Co NB Other Co 2 [other;] settings CRONUS International Ltd.|CRONUS International Ltd. [home;] other;session;');
    end;

    [Test]
    procedure Plain_Function()
    var
        Id: Integer;
    begin
        Prepare('PLAIN');
        Expect(StartSession(Id, Codeunit::"NB OC Ran", Other()), Served());
    end;

    [Test]
    procedure Plain_Statement()
    var
        Id: Integer;
    begin
        Prepare('PLAIN');
        StartSession(Id, Codeunit::"NB OC Ran", Other());
        Expect(true, Served());
    end;

    [Test]
    procedure Plain_Twice_New_Single_Instance()
    var
        State: Codeunit "NB OC State";
        Id: Integer;
        Before: Integer;
        Again: Boolean;
    begin
        Prepare('PLAIN');
        Before := State.Next();
        StartSession(Id, Codeunit::"NB OC Nothing", Other());
        Again := StartSession(Id, Codeunit::"NB OC Nothing", Other());
        if State.Next() <> Before + 1 then
            Error('the state of the test went on elsewhere');
        Expect(Again, 'true||open NB Other Co 1|open NB Other Co 1|CRONUS International Ltd. [home;] other;');
    end;

    [Test]
    procedure Home_After_Other()
    var
        Id: Integer;
    begin
        Prepare('PLAIN');
        StartSession(Id, Codeunit::"NB OC Nothing", Other());
        Expect(StartSession(Id, Codeunit::"NB OC Ran", CompanyName()),
            'true||open NB Other Co 1|open CRONUS International Ltd. 1|run CRONUS International Ltd. CRONUS International Ltd. 2 [home;] settings CRONUS International Ltd.|CRONUS International Ltd. [home;session;] other;');
    end;

    [Test]
    procedure Settings_Of_The_Test_After_Other()
    var
        Settings: SessionSettings;
        Id: Integer;
    begin
        Prepare('PLAIN');
        StartSession(Id, Codeunit::"NB OC Nothing", Other());
        Settings.Init();
        if Settings.Company() <> CompanyName() then
            Error('%1', Settings.Company());
    end;

    [Test]
    procedure Own_Company_Named()
    var
        Id: Integer;
    begin
        Prepare('PLAIN');
        Expect(StartSession(Id, Codeunit::"NB OC Ran", CompanyName()),
            'true||open CRONUS International Ltd. 1|run CRONUS International Ltd. CRONUS International Ltd. 2 [home;] settings CRONUS International Ltd.|CRONUS International Ltd. [home;session;] other;');
    end;

    [Test]
    procedure Error_In_Codeunit()
    var
        Id: Integer;
    begin
        Prepare('ERR');
        if StartSession(Id, Codeunit::"NB OC Ran", Other()) then;
    end;

    [Test]
    procedure Error_In_Subscriber()
    var
        Id: Integer;
    begin
        Prepare('OPENERR');
        if StartSession(Id, Codeunit::"NB OC Ran", Other()) then;
    end;

    [Test]
    procedure With_Record()
    var
        Row: Record "NB OC Row";
        Id: Integer;
    begin
        Prepare('PLAIN');
        Row.FindFirst();
        if StartSession(Id, Codeunit::"NB OC Ran Rec", Other(), Row) then;
    end;

    [Test]
    procedure With_Timeout()
    var
        Id: Integer;
        Limit: Duration;
    begin
        Prepare('PLAIN');
        Limit := 60000;
        if StartSession(Id, Codeunit::"NB OC Ran", Limit, Other()) then;
    end;

    [Test]
    procedure Missing_Company()
    var
        Id: Integer;
    begin
        Prepare('PLAIN');
        if StartSession(Id, Codeunit::"NB OC Ran", 'NB No Such Co') then;
    end;

    [Test]
    procedure Empty_Company()
    var
        Id: Integer;
    begin
        Prepare('PLAIN');
        if StartSession(Id, Codeunit::"NB OC Ran", '') then;
    end;

    [Test]
    procedure Lower_Case_Company()
    var
        Id: Integer;
    begin
        Prepare('PLAIN');
        if StartSession(Id, Codeunit::"NB OC Ran", LowerCase(Other())) then;
    end;

    [Test]
    procedure Nested_No_Company()
    var
        Id: Integer;
    begin
        Prepare('NEST');
        if StartSession(Id, Codeunit::"NB OC Ran", Other()) then;
    end;

    [Test]
    procedure Delete_Test_Company_Row()
    var
        Id: Integer;
    begin
        Prepare('DELHOME');
        if StartSession(Id, Codeunit::"NB OC Ran", Other()) then;
    end;

    [Test]
    procedure Nested_Home()
    var
        Id: Integer;
    begin
        Prepare('NESTHOME');
        if StartSession(Id, Codeunit::"NB OC Ran", Other()) then;
    end;

    // The started session reads ApplicationArea() itself: empty, as in BC (corpus-pr2924:"LT SHV Tests"/StartedSession_OTHERCOMP_RUN).
    [Test]
    procedure Area_In_Started_Session()
    var
        Id: Integer;
    begin
        Prepare('AREA');
        Expect(StartSession(Id, Codeunit::"NB OC Values", Other()),
            'true||open NB Other Co 1|area []|CRONUS International Ltd. [home;] other;');
    end;

    // A known wrong value closes starts in another company for the rest of the test session, so the tests that read one
    // stand last.
    [Test]
    procedure Dep_Table_In_Codeunit()
    var
        Id: Integer;
    begin
        Prepare('PLAIN');
        if StartSession(Id, Codeunit::"NB OC Reads Dep", Other()) then;
    end;

    [Test]
    procedure Dep_Table_In_Subscriber()
    var
        DepArm: Record "NB OC Dep Arm";
        Id: Integer;
    begin
        Prepare('PLAIN');
        DepArm.PK := 'A';
        DepArm.Insert();
        Commit();
        if StartSession(Id, Codeunit::"NB OC Nothing", Other()) then;
    end;

    [Test]
    procedure Delete_Own_Company_Through_A_Blank()
    var
        Id: Integer;
    begin
        Prepare('DELOWN');
        if StartSession(Id, Codeunit::"NB OC Ran", Other()) then;
    end;

    [Test]
    procedure Delete_Through_A_Blank_Then_Start()
    var
        Company: Record Company;
        Id: Integer;
    begin
        Prepare('PLAIN');
        Company.Name := Other() + ' ';
        Company.Delete();
        Commit();
        Clear(Company);
        Company.Name := Other();
        Company.Insert();
        Commit();
        Expect(StartSession(Id, Codeunit::"NB OC Ran", Other()),
            'true||open NB Other Co 1|run NB Other Co NB Other Co 2 [] settings CRONUS International Ltd.|CRONUS International Ltd. [home;] session;');
    end;

    // The Microsoft platform tables with media rows hold the company name too, so this rename stops there as on main.
    [Test]
    procedure Rename_Through_A_Blank()
    var
        Company: Record Company;
    begin
        Prepare('PLAIN');
        Company.Name := Other() + ' ';
        Company.Rename('NB Renamed');
    end;

    [Test]
    procedure German_Record_Error_In_Started_Session()
    var
        Id: Integer;
    begin
        Prepare('GERMAN');
        if StartSession(Id, Codeunit::"NB OC Values", Other()) then;
    end;

    // The next two: values of which BC is known to answer others (issues 12841 and 11772), read before such a session starts.
    [Test]
    procedure Area_Read_Before_Start()
    var
        Id: Integer;
    begin
        Prepare('PLAIN');
        if ApplicationArea() = '' then;
        if StartSession(Id, Codeunit::"NB OC Nothing", Other()) then;
    end;

    [Test]
    procedure German_Record_Error_Before_Start()
    var
        Row: Record "NB OC Row";
        Id: Integer;
    begin
        Prepare('PLAIN');
        GlobalLanguage(1031);
        asserterror Row.Get(99);
        GlobalLanguage(1033);
        if StartSession(Id, Codeunit::"NB OC Nothing", Other()) then;
    end;
}
