// A test that starts a session in another company and gets a value of which BC answers another one (issues 12841 and 11772),
// in both orders, in the test and in a session it starts in its own company. Main does not run these tests: it refuses the
// start. With a start in its own company only, the value stays main's.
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

codeunit 50110 "NB WR Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Disabled;

    [Test]
    procedure Area_Before()
    begin
        ReadArea();
        StartElsewhere();
    end;

    [Test]
    procedure Area_After()
    begin
        StartElsewhere();
        ReadArea();
    end;

    [Test]
    procedure German_Record_Error_Before()
    begin
        GermanError();
        StartElsewhere();
    end;

    [Test]
    procedure German_Record_Error_After()
    begin
        StartElsewhere();
        GermanError();
    end;

    [Test]
    procedure German_Record_Error_In_Own_Session_Before()
    begin
        GermanSession();
        StartElsewhere();
    end;

    [Test]
    procedure German_Record_Error_In_Own_Session_After()
    begin
        StartElsewhere();
        GermanSession();
    end;

    [Test]
    procedure Own_Company_Only()
    begin
        ReadArea();
        GermanError();
        GermanSession();
    end;

    local procedure StartElsewhere()
    var
        Id: Integer;
    begin
        Commit();
        if not StartSession(Id, Codeunit::"NB WR Nothing", 'NB Other Co') then
            Error('not started');
    end;

    local procedure GermanSession()
    var
        Id: Integer;
    begin
        Commit();
        if not StartSession(Id, Codeunit::"NB WR German") then
            Error('not started');
    end;

    local procedure ReadArea()
    begin
        if ApplicationArea() <> '' then
            Error('area %1', ApplicationArea());
    end;

    local procedure GermanError()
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
