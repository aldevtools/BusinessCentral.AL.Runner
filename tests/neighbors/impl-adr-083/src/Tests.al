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

// Install code that ran after the refused install code (`install::run_watched`): a test that reads its table.
codeunit 58315 "ARS After Install Later"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure ReadsTheLaterInstallTable()
    var
        Later: Record "ARS Later";
    begin
        if Later.Count() <> 1 then
            Error('count %1', Later.Count());
    end;
}

// A failed (not refused) test leaves a manual binding alive; a later test fails while it is bound (`u.bindings.untrusted`).
codeunit 58316 "ARS After Failed Binding"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Sub: Codeunit "ARS Manual Sub";

    [Test]
    procedure A_BindsThenFails()
    begin
        BindSubscription(Sub);
        Error('fails before its UnbindSubscription');
    end;

    [Test]
    procedure B_FailsWhileBound()
    var
        Publisher: Codeunit "ARS Publisher";
    begin
        Publisher.Raise();
        Error('calls %1', Sub.CallCount());
    end;

    [Test]
    procedure C_PassAfter()
    begin
    end;
}

// A failed (not refused) test draws from `Random` after `Randomize`; a later test draws and fails (`drew_for`).
codeunit 58317 "ARS After Failed Random"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure A_DrawsThenFails()
    var
        X: Integer;
    begin
        Randomize(7);
        X := Random(100);
        Error('fails after drawing %1', X);
    end;

    [Test]
    procedure B_DrawsAndFails()
    var
        X: Integer;
    begin
        X := Random(100);
        Error('drew %1', X);
    end;

    [Test]
    procedure C_PassAfter()
    begin
    end;
}
