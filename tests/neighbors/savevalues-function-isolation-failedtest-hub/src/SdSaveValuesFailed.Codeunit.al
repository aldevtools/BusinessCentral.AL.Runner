namespace ALLanguage.IsolationProbe;

// What a page with SaveValues = true shows at its next open after a test of the same codeunit that stored values and
// ENDED WITH AN UNHANDLED ERROR (AL Runner issue 10450, PR 10477 fix round 2): a Card opened by TestPage OpenEdit and
// closed by OK (FC, runner codeunit with TestIsolation = Function), the same Card opened by Page.RunModal with a
// ModalPageHandler (FM) and the TestPage Card under RequiredTestIsolation = Function, the TestRunnerHub (FR).
//   0 stores 'v0' without a Commit and fails on purpose; 1 opens blank, stores 'va', commits and fails on purpose;
//   2 opens; 3 stores 'vb' without a Commit and fails on purpose; 4 opens; 5 opens; 6 opens and stores 'vz'; 7 opens.
//   8 is a control: it opens, stores 'vc' and closes, asserting nothing, so it passes in every run.
// Tests 0, 1 and 3 FAIL ON PURPOSE in every run. A red row of the other tests is the measurement: its message says what
// the page showed.
// Measured on BC 27.5, 28.5 and 29.0 (FC, FM) and 28.5 and 29.0 (FR), standalone app, 2026-12-08:
//   - Runner codeunit (FC, FM), the same on all three: test 1's committed 'va' stays for the tests after it (2, 3, 4 and 5
//     open with 'va'; the 'vb' of test 3 is rolled back), and nothing is put back after them: test 6 stores 'vz' and
//     test 7 opens with 'vz'. Before a failed test every test end puts the stored values back (the cells of
//     SdSaveValuesKinds.Codeunit.al); test 0, the first test, fails and test 1 still opens blank.
//   - TestRunnerHub (FR), the same on 28.5 and 29.0: every test opens blank, also after test 1 that committed.
codeunit 55817 "LT SD SV Failed Card Req"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Function;

    var
        Want: Text;
        SeenG: Text;

    local procedure Visit(V: Text): Text
    var
        TP: TestPage "LT SD SV Failed Card Req";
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
    procedure FR0_StoresAndFailsFirst()
    begin
        Visit('v0');
        Error('FR0 fails on purpose without Commit');
    end;

    // Stores 'va', commits and then ends with an unhandled error. FAILS ON PURPOSE with the text of its Error call.
    [Test]
    procedure FR1_StoresCommitsAndFails()
    begin
        Expect('FR1', Visit('va'), 'E=[] Cnt=0');
        Commit();
        Error('FR1 fails on purpose after Commit');
    end;

    // Opens after the failed test that committed.
    [Test]
    procedure FR2_AfterFailedCommittedTest()
    begin
        Expect('FR2', Visit(''), 'E=[] Cnt=0');
    end;

    // Stores 'vb' without a Commit and ends with an unhandled error. FAILS ON PURPOSE with the text of its Error call.
    [Test]
    procedure FR3_StoresAndFailsWithoutCommit()
    begin
        Expect('FR3', Visit('vb'), 'E=[] Cnt=0');
        Error('FR3 fails on purpose without Commit');
    end;

    // Opens after the failed test that did not commit.
    [Test]
    procedure FR4_AfterFailedUncommittedTest()
    begin
        Expect('FR4', Visit(''), 'E=[] Cnt=0');
    end;

    // Opens after the passed test 4.
    [Test]
    procedure FR5_AfterPassedTestAfterTheFailures()
    begin
        Expect('FR5', Visit(''), 'E=[] Cnt=0');
    end;

    // Opens after the passed test 5 and stores 'vz' (a test that passes after the failed tests).
    [Test]
    procedure FR6_StoresAfterTheFailures()
    begin
        Expect('FR6', Visit('vz'), 'E=[] Cnt=0');
    end;

    // Opens after the passed test 6.
    [Test]
    procedure FR7_AfterThePassedTestThatStored()
    begin
        Expect('FR7', Visit(''), 'E=[] Cnt=0');
    end;

    // Control: opens the Card, stores a value and closes it, and asserts nothing about what the page showed. It passes
    // wherever the codeunit runs (also where the host does not honor RequiredTestIsolation, so a run is compared).
    [Test]
    procedure FR8_ControlOpensStoresAndCloses()
    begin
        Visit('vc');
    end;
}
