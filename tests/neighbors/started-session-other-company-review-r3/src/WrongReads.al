// A test session that starts a session in another company and gets a value of which BC answers another one (issues 12841
// and 11772), in both orders, in the test, in a session it starts in its own company and in a later test method. A known
// wrong value closes such starts for the rest of the test session, so each case that starts first has a codeunit of its
// own. Main does not run these tests: it refuses the start. With starts in the own company only, the value stays main's.
table 50100 "NB WR Row"
{
    fields { field(1; PK; Integer) { } }
    keys { key(PK; PK) { } }
}

codeunit 50100 "NB WR Nothing"
{
    trigger OnRun()
    begin
    end;
}

codeunit 50101 "NB WR German"
{
    trigger OnRun()
    var
        Row: Record "NB WR Row";
    begin
        GlobalLanguage(1031);
        asserterror Row.Get(99);
    end;
}

codeunit 50102 "NB WR Steps"
{
    procedure StartElsewhere()
    var
        Id: Integer;
    begin
        Commit();
        if not StartSession(Id, Codeunit::"NB WR Nothing", 'NB Other Co') then
            Error('not started');
    end;

    procedure GermanSession()
    var
        Id: Integer;
    begin
        Commit();
        if not StartSession(Id, Codeunit::"NB WR German") then
            Error('not started');
    end;

    procedure ReadArea()
    begin
        if ApplicationArea() <> '' then
            Error('area %1', ApplicationArea());
    end;

    procedure GermanError()
    var
        Row: Record "NB WR Row";
        Old: Integer;
    begin
        Old := GlobalLanguage();
        GlobalLanguage(1031);
        asserterror Row.Get(99);
        GlobalLanguage(Old);
    end;
}

codeunit 50110 "NB WR Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Disabled;

    [Test]
    procedure Area_Before()
    begin
        Steps.ReadArea();
        Steps.StartElsewhere();
    end;

    [Test]
    procedure Area_In_An_Earlier_Test()
    begin
        Steps.StartElsewhere();
    end;

    [Test]
    procedure German_Record_Error_Before()
    begin
        Steps.GermanError();
        Steps.StartElsewhere();
    end;

    [Test]
    procedure German_Record_Error_In_Own_Session_Before()
    begin
        Steps.GermanSession();
        Steps.StartElsewhere();
    end;

    [Test]
    procedure Own_Company_Only()
    begin
        Steps.ReadArea();
        Steps.GermanError();
        Steps.GermanSession();
    end;

    var
        Steps: Codeunit "NB WR Steps";
}

codeunit 50111 "NB WR Area After"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Disabled;

    [Test]
    procedure Area_After()
    begin
        Steps.StartElsewhere();
        Steps.ReadArea();
    end;

    var
        Steps: Codeunit "NB WR Steps";
}

codeunit 50112 "NB WR German After"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Disabled;

    [Test]
    procedure German_Record_Error_After()
    begin
        Steps.StartElsewhere();
        Steps.GermanError();
    end;

    var
        Steps: Codeunit "NB WR Steps";
}

codeunit 50113 "NB WR Own Session After"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Disabled;

    [Test]
    procedure German_Record_Error_In_Own_Session_After()
    begin
        Steps.StartElsewhere();
        Steps.GermanSession();
    end;

    var
        Steps: Codeunit "NB WR Steps";
}
