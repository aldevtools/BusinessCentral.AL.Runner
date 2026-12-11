namespace ALLanguage.IsolationProbe;

// What a page with SaveValues = true shows at its next open after a test of the same codeunit that stored values and
// ENDED WITH AN UNHANDLED ERROR (AL Runner issue 10450, PR 10477 fix round 2): a Card opened by TestPage OpenEdit and
// closed by OK (FC, runner codeunit with TestIsolation = Function), the same Card opened by Page.RunModal with a
// ModalPageHandler (FM) and the TestPage Card under RequiredTestIsolation = Function, the TestRunnerHub (FR).
//   0 stores 'v0' without a Commit and fails on purpose; 1 opens blank, stores 'va', commits and fails on purpose;
//   2 opens; 3 stores 'vb' without a Commit and fails on purpose; 4 opens; 5 opens; 6 opens and stores 'vz'; 7 opens.
// Tests 0, 1 and 3 FAIL ON PURPOSE in every run. A red row of the other tests is the measurement: its message says what
// the page showed.
// Measured on BC 27.5, 28.5 and 29.0 (FC, FM), local standalone app, corpus PR 2030 head 6dc5944b4: under a runner
// codeunit with TestIsolation = Function the end of EVERY test puts the stored values back, also after a test that ended
// with an error and also after a committed 'va': tests 2 to 7 open blank (`E=[] Cnt=0`), also 4 after the uncommitted
// 'vb' and 7 after test 6 stored 'vz'. 135 of 141 tests of the non-Required codeunits pass; the six on-purpose reds are
// FC0, FC1, FC3, FM0, FM1 and FM3.
codeunit 55805 "LT SD SV Failed Card"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Want: Text;
        SeenG: Text;

    local procedure Visit(V: Text): Text
    var
        TP: TestPage "LT SD SV Failed Card";
        Seen: Text;
    begin
        TP.OpenEdit();
        Seen := 'E=[' + TP.EC.Value() + '] Cnt=' + TP.CntC.Value();
        if V <> '' then begin
            TP.EC.SetValue(V);
        end;
        TP.OK().Invoke();
        exit(Seen);
    end;

    local procedure Expect(Cell: Text; Observed: Text; Expected: Text)
    begin
        if Observed <> Expected then
            Error('%1: the page opened with %2, expected %3', Cell, Observed, Expected);
    end;

    // The first test of the codeunit stores 'v0' without a Commit and ends with an unhandled error. FAILS ON PURPOSE with
    // the text of its Error call.
    [Test]
    procedure FC0_StoresAndFailsFirst()
    begin
        Visit('v0');
        Error('FC0 fails on purpose without Commit');
    end;

    // Stores 'va', commits and then ends with an unhandled error. FAILS ON PURPOSE with the text of its Error call.
    [Test]
    procedure FC1_StoresCommitsAndFails()
    begin
        Expect('FC1', Visit('va'), 'E=[] Cnt=0');
        Commit();
        Error('FC1 fails on purpose after Commit');
    end;

    // Opens after the failed test that committed.
    [Test]
    procedure FC2_AfterFailedCommittedTest()
    begin
        Expect('FC2', Visit(''), 'E=[] Cnt=0');
    end;

    // Stores 'vb' without a Commit and ends with an unhandled error. FAILS ON PURPOSE with the text of its Error call.
    [Test]
    procedure FC3_StoresAndFailsWithoutCommit()
    begin
        Expect('FC3', Visit('vb'), 'E=[] Cnt=0');
        Error('FC3 fails on purpose without Commit');
    end;

    // Opens after the failed test that did not commit.
    [Test]
    procedure FC4_AfterFailedUncommittedTest()
    begin
        Expect('FC4', Visit(''), 'E=[] Cnt=0');
    end;

    // Opens after the passed test 4.
    [Test]
    procedure FC5_AfterPassedTestAfterTheFailures()
    begin
        Expect('FC5', Visit(''), 'E=[] Cnt=0');
    end;

    // Opens after the passed test 5 and stores 'vz' (a test that passes after the failed tests).
    [Test]
    procedure FC6_StoresAfterTheFailures()
    begin
        Expect('FC6', Visit('vz'), 'E=[] Cnt=0');
    end;

    // Opens after the passed test 6.
    [Test]
    procedure FC7_AfterThePassedTestThatStored()
    begin
        Expect('FC7', Visit(''), 'E=[] Cnt=0');
    end;
}

codeunit 55809 "LT SD SV Failed Modal"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Want: Text;
        SeenG: Text;

    [ModalPageHandler]
    procedure Hd(var TP: TestPage "LT SD SV Failed Modal")
    var
        V: Text;
    begin
        V := Want;
        SeenG := 'E=[' + TP.EC.Value() + '] Cnt=' + TP.CntC.Value();
        if V <> '' then begin
            TP.EC.SetValue(V);
        end;
        TP.OK().Invoke();
    end;

    local procedure Visit(V: Text): Text
    begin
        Want := V;
        SeenG := '(handler not called)';
        Page.RunModal(Page::"LT SD SV Failed Modal");
        exit(SeenG);
    end;

    local procedure Expect(Cell: Text; Observed: Text; Expected: Text)
    begin
        if Observed <> Expected then
            Error('%1: the page opened with %2, expected %3', Cell, Observed, Expected);
    end;

    // The first test of the codeunit stores 'v0' without a Commit and ends with an unhandled error. FAILS ON PURPOSE with
    // the text of its Error call.
    [Test]
    [HandlerFunctions('Hd')]
    procedure FM0_StoresAndFailsFirst()
    begin
        Visit('v0');
        Error('FM0 fails on purpose without Commit');
    end;

    // Stores 'va', commits and then ends with an unhandled error. FAILS ON PURPOSE with the text of its Error call.
    [Test]
    [HandlerFunctions('Hd')]
    procedure FM1_StoresCommitsAndFails()
    begin
        Expect('FM1', Visit('va'), 'E=[] Cnt=0');
        Commit();
        Error('FM1 fails on purpose after Commit');
    end;

    // Opens after the failed test that committed.
    [Test]
    [HandlerFunctions('Hd')]
    procedure FM2_AfterFailedCommittedTest()
    begin
        Expect('FM2', Visit(''), 'E=[] Cnt=0');
    end;

    // Stores 'vb' without a Commit and ends with an unhandled error. FAILS ON PURPOSE with the text of its Error call.
    [Test]
    [HandlerFunctions('Hd')]
    procedure FM3_StoresAndFailsWithoutCommit()
    begin
        Expect('FM3', Visit('vb'), 'E=[] Cnt=0');
        Error('FM3 fails on purpose without Commit');
    end;

    // Opens after the failed test that did not commit.
    [Test]
    [HandlerFunctions('Hd')]
    procedure FM4_AfterFailedUncommittedTest()
    begin
        Expect('FM4', Visit(''), 'E=[] Cnt=0');
    end;

    // Opens after the passed test 4.
    [Test]
    [HandlerFunctions('Hd')]
    procedure FM5_AfterPassedTestAfterTheFailures()
    begin
        Expect('FM5', Visit(''), 'E=[] Cnt=0');
    end;

    // Opens after the passed test 5 and stores 'vz' (a test that passes after the failed tests).
    [Test]
    [HandlerFunctions('Hd')]
    procedure FM6_StoresAfterTheFailures()
    begin
        Expect('FM6', Visit('vz'), 'E=[] Cnt=0');
    end;

    // Opens after the passed test 6.
    [Test]
    [HandlerFunctions('Hd')]
    procedure FM7_AfterThePassedTestThatStored()
    begin
        Expect('FM7', Visit(''), 'E=[] Cnt=0');
    end;
}
