namespace ALLanguage.IsolationProbe;

// The cells of "LT SD SaveValues Test Page" (55820) with the page opened by Page.RunModal and a
// [ModalPageHandler] (AL Runner issue 10450). Measured on BC 27.5, 28.5 and 29.0 under runner 61300
// (TestIsolation = Function), standalone app, 2026-12-07: every observing cell opened with E=[] Cnt=0.
codeunit 55821 "LT SD SaveValues Modal"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Seen: Text;

    [ModalPageHandler]
    procedure DialogHandler(var TP: TestPage "LT SD SaveValues Dialog")
    begin
        Seen := 'E=[' + TP.EC.Value() + '] Cnt=' + TP.CntC.Value();
        TP.EC.SetValue('a');
        TP.OK().Invoke();
    end;

    local procedure RunDialog(): Text
    begin
        Seen := '';
        Page.RunModal(Page::"LT SD SaveValues Dialog");
        exit(Seen);
    end;

    local procedure ExpectFresh(Observed: Text)
    begin
        if Observed <> 'E=[] Cnt=0' then
            Error('the dialog opened with saved values: %1', Observed);
    end;

    [Test]
    [HandlerFunctions('DialogHandler')]
    procedure M1_SetsAndPasses()
    begin
        RunDialog();
    end;

    [Test]
    [HandlerFunctions('DialogHandler')]
    procedure M2_AfterPassingTestStartsFresh()
    begin
        ExpectFresh(RunDialog());
    end;

    [Test]
    [HandlerFunctions('DialogHandler')]
    procedure M3_SetsAndCommits()
    begin
        RunDialog();
        Commit();
    end;

    [Test]
    [HandlerFunctions('DialogHandler')]
    procedure M4_AfterCommittedTestStartsFresh()
    begin
        ExpectFresh(RunDialog());
    end;

    [Test]
    [HandlerFunctions('DialogHandler')]
    procedure M5_AsserterrorInSameTestKeepsFresh()
    begin
        ExpectFresh(RunDialog());
        asserterror Error('x');
        ExpectFresh(RunDialog());
    end;
}
