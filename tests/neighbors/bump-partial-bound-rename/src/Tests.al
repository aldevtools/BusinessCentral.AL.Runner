// Each writer reads its audit table and fails; each reader then reads that table.

codeunit 78770 "PR Skipped Key Rename"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Disabled;

    [Test]
    procedure FailsBeforeTheRename()
    var
        A: Record "PR Audit Key";
        P: Record "PR Parent Key";
        Link: Record "Record Link";
    begin
        if A.IsEmpty() then;
        Error('boom');
        P.ChangeCompany('PR OTHER');
        P.Rename('B');
        if Link.IsEmpty() then;
    end;
}

codeunit 78771 "PR Skipped Field Rename"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Disabled;

    [Test]
    procedure FailsBeforeTheRename()
    var
        A: Record "PR Audit Field";
        P: Record "PR Parent Field";
    begin
        if A.IsEmpty() then;
        Error('boom');
        P.ChangeCompany('PR OTHER');
        P.Rename('B');
    end;
}

codeunit 78772 "PR Skipped Silent Rename"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Disabled;

    [Test]
    procedure FailsBeforeTheRename()
    var
        A: Record "PR Audit Silent";
        P: Record "PR Parent Silent";
    begin
        if A.IsEmpty() then;
        Error('boom');
        P.ChangeCompany('PR OTHER');
        P.Rename('B');
    end;
}

// The two reached cells have the lowest ids: they run before a failed writer can hold them back.
codeunit 78760 "PR Reached Rename"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Disabled;

    [Test]
    procedure FailsAfterTheRename()
    var
        A: Record "PR Audit Reached";
        P: Record "PR Parent Reached";
        C: Record "PR Child Reached";
        Co: Record Company;
    begin
        if A.IsEmpty() then;
        Co.Name := 'PR OTHER';
        if Co.Insert() then;
        P.ChangeCompany('PR OTHER');
        P.K := 'A';
        P.Insert();
        C.ChangeCompany('PR OTHER');
        C.P := 'A';
        C.Insert();
        P.Rename('B');
        Commit();
        Error('boom');
    end;
}

codeunit 78761 "PR Same Company Rename"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Disabled;

    [Test]
    procedure FailsAfterTheRename()
    var
        A: Record "PR Audit Same";
        P: Record "PR Parent Same";
        C: Record "PR Child Same";
    begin
        if A.IsEmpty() then;
        P.K := 'A';
        P.Insert();
        C.P := 'A';
        C.Insert();
        P.Rename('B');
        Commit();
        Error('boom');
    end;
}

// The test fails before StartSession, so no session starts here.
codeunit 78775 "PR Open Route"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Disabled;

    [Test]
    procedure FailsBeforeTheSession()
    var
        A: Record "PR Audit Open";
        Id: Integer;
    begin
        if A.IsEmpty() then;
        Error('boom');
        StartSession(Id, Codeunit::"PR Quiet Session");
    end;
}

codeunit 78780 "PR Skipped Key Reader"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Function;

    [Test]
    procedure ReadsTheAuditOfASkippedKeyRename()
    var
        A: Record "PR Audit Key";
    begin
        if A.IsEmpty() then;
    end;
}

codeunit 78781 "PR Skipped Field Reader"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Function;

    [Test]
    procedure ReadsTheAuditOfASkippedFieldRename()
    var
        A: Record "PR Audit Field";
    begin
        if A.IsEmpty() then;
    end;
}

codeunit 78782 "PR Silent Reader"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Function;

    [Test]
    procedure ReadsTheAuditOfARenameWithoutSubscriber()
    var
        A: Record "PR Audit Silent";
    begin
        if A.IsEmpty() then;
    end;
}

codeunit 78783 "PR Reached Reader"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Function;

    [Test]
    procedure ReadsTheAuditOfAReachedRename()
    var
        A: Record "PR Audit Reached";
    begin
        if A.Count() <> 1 then
            Error('%1 rows', A.Count());
    end;
}

codeunit 78784 "PR Same Company Reader"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Function;

    [Test]
    procedure ReadsTheAuditOfASameCompanyRename()
    var
        A: Record "PR Audit Same";
    begin
        if A.IsEmpty() then;
    end;
}

codeunit 78785 "PR Open Route Reader"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Function;

    [Test]
    procedure ReadsTheAuditOfARenameByACompanyOpen()
    var
        A: Record "PR Audit Open";
    begin
        if A.IsEmpty() then;
    end;
}
