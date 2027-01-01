// A copy of the session company in the name "My Company" holds the session company's rows on BC, so the sweep of
// "My Company" says nothing about it (probe of PR 12810, 28 series). The copy runs in a started session: a test codeunit
// does not copy the session company.
codeunit 50170 "NB CC Copy"
{
    trigger OnRun()
    var
        Company: Record Company;
    begin
        if Company.Get('My Company') then
            Company.Delete();
        Commit();
        Database.CopyCompany(CompanyName(), 'My Company');
    end;
}

codeunit 50171 "NB CC Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Disabled;

    [Test]
    procedure A_Copy_Of_The_Session_Company()
    var
        Id: Integer;
    begin
        Commit();
        if not StartSession(Id, Codeunit::"NB CC Copy") then
            Error('%1', GetLastErrorText());
    end;

    [Test]
    procedure Swept_Empty_Table_In_A_Copy()
    var
        Setup: Record "Change Log Setup";
    begin
        Setup.ChangeCompany('My Company');
        if Setup.Count() <> 0 then
            Error('rows %1', Setup.Count());
    end;
}
