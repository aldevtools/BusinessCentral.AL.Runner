// A codeunit names a key an earlier one set, after al-runner undid the company open of a session it started (the open
// sleeps). al-runner refuses that test and the one after it, and the codeunits after it still know the rows it wrote.
// BC 28.5: every test passes.
table 50250 "UR Row" { fields { field(1; K; Code[10]) { } } keys { key(PK; K) { Clustered = true; } } }
table 50251 "UR Flag" { fields { field(1; K; Code[10]) { } } keys { key(PK; K) { Clustered = true; } } }

codeunit 50250 "UR Quiet"
{
    trigger OnRun()
    begin
    end;
}

codeunit 50251 "UR Open"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Company Triggers", 'OnCompanyOpenCompleted', '', false, false)]
    local procedure Opened()
    var
        Flag: Record "UR Flag";
    begin
        if CurrentClientType() <> ClientType::Background then
            exit;
        if Flag.FindFirst() then
            Sleep(1);
    end;
}

codeunit 50252 "UR A Setter"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Disabled;

    [Test]
    procedure SetsTheKey()
    begin
        IsolatedStorage.Set('UR_K', 'a');
        Commit();
    end;
}

codeunit 50253 "UR B Starter And Reader"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Disabled;

    [Test]
    procedure WritesStartsAndReads()
    var
        R: Record "UR Row";
        Flag: Record "UR Flag";
        Id: Integer;
    begin
        R.K := 'B1';
        R.Insert();
        IsolatedStorage.Set('UR_B', 'b');
        Flag.K := 'B';
        Flag.Insert();
        Commit();
        StartSession(Id, Codeunit::"UR Quiet");
        if not IsolatedStorage.Contains('UR_K') then
            Error('the key is not there');
    end;

    [Test]
    procedure WritesAnotherRow()
    var
        R: Record "UR Row";
    begin
        R.K := 'B2';
        R.Insert();
    end;
}

codeunit 50254 "UR C Row Reader"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Codeunit;

    [Test]
    procedure TheFirstRowIsThere()
    var
        R: Record "UR Row";
    begin
        if not R.Get('B1') then
            Error('the row is not there');
    end;

    [Test]
    procedure TheRowOfTheSecondTestIsThere()
    var
        R: Record "UR Row";
    begin
        if not R.Get('B2') then
            Error('the row is not there');
    end;
}

codeunit 50255 "UR D Own Key Reader"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Codeunit;

    [Test]
    procedure TheKeyOfTheStarterIsThere()
    var
        V: Text;
    begin
        IsolatedStorage.Get('UR_B', V);
        if V <> 'b' then
            Error('the value is %1', V);
    end;
}

codeunit 50256 "UR E Other Key Reader"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Codeunit;

    [Test]
    procedure AKeyNobodySetIsNotThere()
    begin
        if IsolatedStorage.Contains('UR_NOBODY') then
            Error('the key is there');
    end;
}

codeunit 50257 "UR F First Key Reader"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Codeunit;

    [Test]
    procedure TheKeyOfTheSetterIsThere()
    var
        V: Text;
    begin
        IsolatedStorage.Get('UR_K', V);
        if V <> 'a' then
            Error('the value is %1', V);
    end;
}
