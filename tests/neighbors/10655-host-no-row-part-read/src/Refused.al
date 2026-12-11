// The landings after a served open that no cell measures: each test is refused (al-runner issue 10682, review of PR 10724).
// A refusal flags the tests that run after it in the same codeunit, so they live here, and the codeunit rolls its writes
// back (TestIsolation = Codeunit) so that no later codeunit reads them.
codeunit 79679 "NB OFR Refused Tests"
{
    Subtype = Test;
    TestIsolation = Codeunit;

    var
        Log: Codeunit "NB OFR Log";
        Mode: Option FirstRow,SecondRow,NoFind,GetFirst,Filtered,OneRow,OneRowFirst,Reverse,FindMinus,FindSetFirst,LastBack,BySystemId,ReverseFindEq,CopyShared;

    // The served part lands again after a filter of the test: not measured for this cell (probe requested), so refused
    // (al-runner issue 10682); corpus PR 2107's own no-row cell (NoRowHostNeighbors.al:569) lands such a filter at the
    // view's start.
    [Test]
    procedure Cell_OpenView_FilterLandsAgain_NoRow()
    var
        H: TestPage "NB OFR Host No Row";
    begin
        Log.Clear();
        Log.SetMode(Mode::FirstRow);
        H.OpenView();
        H.Close();
        Log.Clear();
        H.OpenView();
        H.Lines.Filter.SetFilter("No.", 'R2');
        if H.Lines.NoCtl.Value() <> '' then;
        H.Close();
        Error('not refused');
    end;
}
