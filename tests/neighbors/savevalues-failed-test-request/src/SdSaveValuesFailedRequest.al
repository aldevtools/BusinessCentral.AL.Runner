// Request page of a report with SaveValues after a test that ended with an error, under al-runner's own runner with
// TestIsolation = Function (issue 10477, PR 10528 fix round 2). The cells are FQ0..FQ6 of "LT SD SV Failed Request"
// (corpus PR 2030 commit 1041a6289): every open is blank, also after the failed test that committed
// and the one that did not. R0, R1 and R3 fail on purpose.
report 55912 "NB SVFR Report"
{
    ProcessingOnly = true;
    UsageCategory = None;

    requestpage
    {
        SaveValues = true;

        layout
        {
            area(Content)
            {
                field(EC; EV) { ApplicationArea = All; }
            }
        }
    }

    var
        EV: Text[30];
}

codeunit 55901 "NB SVFR Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Want: Text;
        SeenG: Text;

    [RequestPageHandler]
    procedure Hd(var TP: TestRequestPage "NB SVFR Report")
    begin
        SeenG := 'E=[' + TP.EC.Value() + ']';
        if Want <> '' then
            TP.EC.SetValue(Want);
        TP.OK().Invoke();
    end;

    local procedure Visit(V: Text): Text
    begin
        Want := V;
        SeenG := '(handler not called)';
        Report.Run(Report::"NB SVFR Report", true);
        exit(SeenG);
    end;

    local procedure Expect(Cell: Text; Observed: Text; Expected: Text)
    begin
        if Observed <> Expected then
            Error('%1: the page opened with %2, expected %3', Cell, Observed, Expected);
    end;

    [Test]
    [HandlerFunctions('Hd')]
    procedure R0_StoresWithoutCommitAndFails()
    begin
        Expect('R0', Visit('v0'), 'E=[]');
        Error('fails on purpose');
    end;

    [Test]
    [HandlerFunctions('Hd')]
    procedure R1_StoresCommitsAndFails()
    begin
        Expect('R1', Visit('va'), 'E=[]');
        Commit();
        Error('fails on purpose');
    end;

    [Test]
    [HandlerFunctions('Hd')]
    procedure R2_AfterFailedCommittedTest()
    begin
        Expect('R2', Visit(''), 'E=[]');
    end;

    [Test]
    [HandlerFunctions('Hd')]
    procedure R3_StoresWithoutCommitAndFails()
    begin
        Expect('R3', Visit('vb'), 'E=[]');
        Error('fails on purpose');
    end;

    [Test]
    [HandlerFunctions('Hd')]
    procedure R4_AfterFailedUncommittedTest()
    begin
        Expect('R4', Visit(''), 'E=[]');
    end;

    [Test]
    [HandlerFunctions('Hd')]
    procedure R5_OpensAndStoresAndPasses()
    begin
        Expect('R5', Visit('vz'), 'E=[]');
    end;

    [Test]
    [HandlerFunctions('Hd')]
    procedure R6_AfterPassedTest()
    begin
        Expect('R6', Visit(''), 'E=[]');
    end;
}
