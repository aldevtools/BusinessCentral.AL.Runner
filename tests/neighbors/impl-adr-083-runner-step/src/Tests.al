// The runner step before each test method runs codeunit 130301 "Reset State Before Test Run" when it exists
// (`runner_reset.rs`); this one is refused: `Evaluate` of `1D` into a Date is not pinned.
codeunit 130301 "Reset State Before Test Run"
{
    trigger OnRun()
    var
        D: Date;
    begin
        Evaluate(D, '1D');
    end;
}

codeunit 58350 "ARR After Runner Step"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure A_First()
    begin
    end;

    [Test]
    procedure B_PassAfterRunnerStep()
    begin
    end;

    [Test]
    procedure C_FailAfterRunnerStep()
    begin
        Error('fails on its own');
    end;
}
