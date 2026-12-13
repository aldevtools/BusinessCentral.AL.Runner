codeunit 50300 "N10774 Writer Tests"
{
    Subtype = Test;

    // The same table written by a dependency app's own subscriber: not the writer the probe measured, it keeps its mark.
    [Test]
    procedure SignupContextValues_RowOfDependencyApp()
    var
        Values: Record "Signup Context Values";
    begin
        if not Values.Get('N10774') then
            Error('row missing');
    end;

    // A table another app's Company Triggers subscriber writes (not measured): still reads its install row, flagged.
    [Test]
    procedure DependencyRow_WrittenByItsSubscriber()
    var
        Row: Record "N10774 Dep Row";
    begin
        if not Row.Get('A') then
            Error('row missing');
    end;

    // A test that touches neither table.
    [Test]
    procedure NoTableRead()
    begin
    end;
}

// Per-company install code of the app under test: the Company Triggers subscribers of the apps installed before it run in its
// install session, and what they write marks the tests that read it (assumption install-company-triggers-all-apps).
codeunit 50301 "N10774 Install"
{
    Subtype = Install;

    trigger OnInstallAppPerCompany()
    begin
    end;
}
