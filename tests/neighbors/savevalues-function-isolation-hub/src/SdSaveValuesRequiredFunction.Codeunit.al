namespace ALLanguage.IsolationProbe;

// RequiredTestIsolation = Function: a page with SaveValues = true opened by a test starts without the values an
// earlier test stored, also when that test committed and also after an asserterror in the same test (AL Runner
// issue 10450). Measured on BC 28.5 and 29.0 with the default runner (standalone app, 2026-12-07): every
// observing cell opened with E=[] Cnt=0. S1 and S3 store 'a' and pass.
codeunit 55819 "LT SD SV Required Function"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Function;

    // Opens the SaveValues page, records what it shows, sets the field to 'a' and closes with OK.
    local procedure OpenSetOk(): Text
    var
        TP: TestPage "LT SD SaveValues Card";
        Before: Text;
    begin
        TP.OpenEdit();
        Before := 'E=[' + TP.EC.Value() + '] Cnt=' + TP.CntC.Value();
        TP.EC.SetValue('a');
        TP.OK().Invoke();
        exit(Before);
    end;

    local procedure ExpectFresh(Observed: Text)
    begin
        if Observed <> 'E=[] Cnt=0' then
            Error('the page opened with saved values: %1', Observed);
    end;

    [Test]
    procedure S1_SetsAndPasses()
    begin
        OpenSetOk();
    end;

    [Test]
    procedure S2_AfterPassingTestStartsFresh()
    begin
        ExpectFresh(OpenSetOk());
    end;

    [Test]
    procedure S3_SetsAndCommits()
    begin
        OpenSetOk();
        Commit();
    end;

    [Test]
    procedure S4_AfterCommittedTestStartsFresh()
    begin
        ExpectFresh(OpenSetOk());
    end;

    [Test]
    procedure S5_AsserterrorInSameTestKeepsFresh()
    begin
        ExpectFresh(OpenSetOk());
        asserterror Error('x');
        ExpectFresh(OpenSetOk());
    end;
}
