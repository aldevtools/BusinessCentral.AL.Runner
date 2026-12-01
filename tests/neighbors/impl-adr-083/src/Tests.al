// Neighbors of ADR-083: each refused step (an earlier test, OnRun, install code) and each result after it.
codeunit 58310 "ARS After Refused Test"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure A_Refused()
    var
        D: Date;
    begin
        Evaluate(D, '1D');
    end;

    [Test]
    procedure B_PassAfterRefusedTest()
    begin
    end;

    [Test]
    procedure C_FailAfterRefusedTest()
    begin
        Error('C fails');
    end;

    [Test]
    procedure D_RefusedAfterRefusedTest()
    var
        D: Date;
    begin
        Evaluate(D, '1D');
    end;
}

codeunit 58311 "ARS After Failed Test"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure A_Fails()
    begin
        Error('A fails');
    end;

    [Test]
    procedure B_PassAfterFailedTest()
    begin
    end;
}

codeunit 58312 "ARS After Refused Function"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Function;

    [Test]
    procedure A_Refused()
    var
        D: Date;
    begin
        Evaluate(D, '1D');
    end;

    [Test]
    procedure B_PassAfterRefusedTest()
    begin
    end;
}

codeunit 58313 "ARS After Refused OnRun"
{
    Subtype = Test;
    TestPermissions = Disabled;

    trigger OnRun()
    var
        D: Date;
    begin
        Evaluate(D, '1D');
    end;

    [Test]
    procedure PassAfterRefusedOnRun()
    begin
    end;
}

codeunit 58314 "ARS After Refused Install"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure ReadsTheInstallTable()
    var
        Row: Record "ARS Row";
    begin
        Row.DeleteAll();
        Row.Code := 'T';
        Row.Insert();
    end;

    [Test]
    procedure TouchesAnotherTable()
    var
        Other: Record "ARS Other";
    begin
        Other.Code := 'T';
        Other.Insert();
    end;
}
