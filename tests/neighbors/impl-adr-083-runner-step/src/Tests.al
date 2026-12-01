// The runner step around each test method runs codeunit 130301 "Reset State Before Test Run" when it exists
// (`runner_reset.rs`). This one is refused once, on the first call after A_First: `Evaluate` of `1D` into a Date is not
// pinned. The calls before A_First and after the refused one run to their end, so the tests after it are reached.
codeunit 130301 "Reset State Before Test Run"
{
    trigger OnRun()
    var
        Flag: Codeunit "ARR Flag";
        D: Date;
    begin
        if Flag.Take() then
            Evaluate(D, '1D');
    end;
}

codeunit 58351 "ARR Flag"
{
    SingleInstance = true;

    var
        IsSetValue: Boolean;

    procedure Set()
    begin
        IsSetValue := true;
    end;

    procedure Take(): Boolean
    begin
        if not IsSetValue then
            exit(false);
        IsSetValue := false;
        exit(true);
    end;
}

codeunit 58350 "ARR After Runner Step"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure A_First()
    var
        Flag: Codeunit "ARR Flag";
    begin
        Flag.Set();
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
