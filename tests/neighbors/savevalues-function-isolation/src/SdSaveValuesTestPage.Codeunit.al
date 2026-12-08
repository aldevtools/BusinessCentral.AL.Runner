namespace ALLanguage.IsolationProbe;

// The cells of "LT SD SaveValues Required Function" (55819) without RequiredTestIsolation, run under every
// runner of this app (AL Runner issue 10450). Measured on BC 27.5, 28.5 and 29.0 under runner 61300
// (TestIsolation = Function), standalone app, 2026-12-07: every observing cell opened with E=[] Cnt=0.
// Under TestIsolation = Codeunit (61301) the value survives between the tests of one codeunit (corpus
// SaveValuesAcrossCodeunits.al); a red row there is the measurement.
codeunit 55820 "LT SD SaveValues Test Page"
{
    Subtype = Test;
    TestPermissions = Disabled;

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
    procedure P1_SetsAndPasses()
    begin
        OpenSetOk();
    end;

    [Test]
    procedure P2_AfterPassingTestStartsFresh()
    begin
        ExpectFresh(OpenSetOk());
    end;

    [Test]
    procedure P3_SetsAndCommits()
    begin
        OpenSetOk();
        Commit();
    end;

    [Test]
    procedure P4_AfterCommittedTestStartsFresh()
    begin
        ExpectFresh(OpenSetOk());
    end;

    [Test]
    procedure P5_AsserterrorInSameTestKeepsFresh()
    begin
        ExpectFresh(OpenSetOk());
        asserterror Error('x');
        ExpectFresh(OpenSetOk());
    end;
}
