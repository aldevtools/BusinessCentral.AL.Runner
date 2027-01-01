// A whole and a partial codeunit start a session whose company open writes and sleeps (al-runner undoes that open); an earlier
// codeunit that stops names the rows and changes a number sequence. BC 28.5 keeps the rows and the keys: all four readers
// fail there ("the row is there", "the key is there"), so they are not run here, as on main.
table 50100 "U Flag" { fields { field(1; K; Code[10]) { } } keys { key(PK; K) { Clustered = true; } } }
table 50101 "U Whole Row" { fields { field(1; K; Integer) { } } keys { key(PK; K) { Clustered = true; } } }
table 50102 "U Partial Row" { fields { field(1; K; Integer) { } } keys { key(PK; K) { Clustered = true; } } }

codeunit 50100 "U Quiet"
{
    trigger OnRun()
    begin
    end;
}

codeunit 50101 "U Open"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Company Triggers", 'OnCompanyOpenCompleted', '', false, false)]
    local procedure Opened()
    var
        Flag: Record "U Flag";
        W: Record "U Whole Row";
        P: Record "U Partial Row";
    begin
        if CurrentClientType() <> ClientType::Background then
            exit;
        if Flag.Get('W') then begin
            if W.Insert() then;
            IsolatedStorage.Set('U_W', 'x');
            Sleep(1);
        end;
        if Flag.Get('P') then begin
            if P.Insert() then;
            IsolatedStorage.Set('U_P', 'x');
            Sleep(1);
        end;
    end;
}

codeunit 50110 "U Stopping Reader"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Disabled;

    [Test]
    procedure NamesTheRowsAndFails()
    var
        W: Record "U Whole Row";
        P: Record "U Partial Row";
    begin
        if W.IsEmpty() then;
        if P.IsEmpty() then;
        NumberSequence.Insert('U_STOPPED');
        Error('boom');
    end;
}

codeunit 50111 "U Whole Starter"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Disabled;

    [Test]
    procedure Starts()
    var
        Flag: Record "U Flag";
        Id: Integer;
    begin
        Flag.K := 'W';
        Flag.Insert();
        Commit();
        StartSession(Id, Codeunit::"U Quiet");
        Sleep(5000);
        Flag.Delete();
        Commit();
    end;
}

codeunit 50112 "U Whole Readers"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Function;

    [Test]
    procedure WholeRowIsNotThere()
    var
        W: Record "U Whole Row";
    begin
        if not W.IsEmpty() then
            Error('the row is there');
    end;

    [Test]
    procedure WholeKeyIsNotThere()
    begin
        if IsolatedStorage.Contains('U_W') then
            Error('the key is there');
    end;
}

codeunit 50113 "U Partial Starter"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Disabled;

    [Test]
    procedure StartsAndFails()
    var
        Flag: Record "U Flag";
        Id: Integer;
    begin
        Flag.K := 'P';
        Flag.Insert();
        Commit();
        StartSession(Id, Codeunit::"U Quiet");
        Sleep(5000);
        Flag.Delete();
        Commit();
        Error('after the start');
    end;
}

codeunit 50114 "U Partial Readers"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Function;

    [Test]
    procedure PartialRowIsNotThere()
    var
        P: Record "U Partial Row";
    begin
        if not P.IsEmpty() then
            Error('the row is there');
    end;

    [Test]
    procedure PartialKeyIsNotThere()
    begin
        if IsolatedStorage.Contains('U_P') then
            Error('the key is there');
    end;
}
