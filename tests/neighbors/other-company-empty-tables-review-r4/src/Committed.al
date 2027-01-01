// Under Disabled test isolation: a record switched to "My Company" before the company is deleted, with a commit between the
// delete and the insert, reads the new company (probe of PR 12810, 28 series). An app of its own: what it commits stays.
codeunit 50180 "NB ER Committed"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Disabled;

    [Test]
    procedure Swept_Empty_Table_Written_First()
    var
        Setup: Record "Change Log Setup";
    begin
        Setup.ChangeCompany('My Company');
        Setup.Insert();
        if Setup.Count() <> 1 then
            Error('rows %1', Setup.Count());
        Setup.Delete();
    end;

    [Test]
    procedure Old_Record_Table_With_Rows_Commit_Between()
    var
        Company: Record Company;
        Def: Record "Data Exch. Def";
    begin
        Def.ChangeCompany('My Company');
        Company.Get('My Company');
        Company.Delete();
        Commit();
        Company.Init();
        Company.Name := 'My Company';
        Company.Insert();
        Commit();
        if Def.Count() <> 0 then
            Error('rows %1', Def.Count());
    end;
}
