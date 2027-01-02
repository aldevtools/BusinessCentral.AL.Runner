// The first login finds no Application Area Setup row, so it makes no list. A test then inserts a row and commits. The later
// codeunit must not get a list made of that row. An app of its own, because the install code acts on every codeunit of the app.
// The values are main's: no area anywhere.
codeunit 50100 "DLN Install"
{
    Subtype = Install;

    trigger OnInstallAppPerCompany()
    var
        Setup: Record "Application Area Setup";
    begin
        Setup.DeleteAll();
    end;
}

codeunit 50102 "DLN Check"
{
    procedure IsEmpty(Areas: Text; Place: Text)
    begin
        if Areas <> '' then
            Error('%1: expected no area, but got <%2>', Place, Areas);
    end;
}

codeunit 50103 "DLN First"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Disabled;

    var
        Check: Codeunit "DLN Check";
        AtOnRun: Text;

    trigger OnRun()
    begin
        AtOnRun := ApplicationArea();
    end;

    [Test]
    procedure Main_A1_NoRows_Empty()
    begin
        Check.IsEmpty(AtOnRun, 'OnRun');
        Check.IsEmpty(ApplicationArea(), 'first test');
    end;

    [Test]
    procedure Main_A2_RowInserted_Empty()
    var
        Setup: Record "Application Area Setup";
    begin
        if not Setup.IsEmpty() then
            Error('the login made setup rows');
        Setup."Company Name" := CopyStr(CompanyName(), 1, MaxStrLen(Setup."Company Name"));
        Setup.Basic := true;
        Setup.Suite := true;
        Setup.Insert();
        Commit();
        Check.IsEmpty(ApplicationArea(), 'after the insert');
    end;
}

codeunit 50104 "DLN Second"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Disabled;

    var
        Check: Codeunit "DLN Check";
        AtOnRun: Text;

    trigger OnRun()
    begin
        AtOnRun := ApplicationArea();
    end;

    [Test]
    procedure Main_B1_LaterCodeunit_Empty()
    begin
        Check.IsEmpty(AtOnRun, 'OnRun');
        Check.IsEmpty(ApplicationArea(), 'first test');
    end;

    [Test]
    procedure Main_B2_LaterCodeunit_SecondTest_Empty()
    begin
        Check.IsEmpty(ApplicationArea(), 'second test');
    end;
}
