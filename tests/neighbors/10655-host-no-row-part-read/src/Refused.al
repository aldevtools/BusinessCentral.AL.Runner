// The calls and landings after a served open that no cell measures: each test is refused (al-runner issue 10682, review of
// PR 10724). A refusal flags the tests that run after it in the same codeunit, so they live here, and the codeunit rolls its
// writes back (TestIsolation = Codeunit) so that no later codeunit reads them.
codeunit 79679 "NB OFR Refused Tests"
{
    Subtype = Test;
    TestIsolation = Codeunit;

    var
        Log: Codeunit "NB OFR Log";
        Mode: Option FirstRow,SecondRow,NoFind,GetFirst,Filtered,OneRow,OneRowFirst,Reverse,FindMinus,FindSetFirst,LastBack,BySystemId,ReverseFindEq,CopyShared;

    // Ascending(true) (measured: Ascending(false)).
    [Test]
    procedure Cell_ThenAscendingTrue()
    var
        H: TestPage "NB OFR Host No Row";
    begin
        Log.Clear();
        Log.SetMode(Mode::FirstRow);
        H.OpenView();
        H.Close();
        Log.Clear();
        H.OpenView();
        H.Lines.Filter.Ascending(true);
        H.Close();
        Error('not refused');
    end;

    // Next after the measured filter (measured: First after it).
    [Test]
    procedure Cell_ThenSetFilterThenNext()
    var
        H: TestPage "NB OFR Host No Row";
    begin
        Log.Clear();
        Log.SetMode(Mode::FirstRow);
        H.OpenView();
        H.Close();
        Log.Clear();
        H.OpenView();
        H.Lines.Filter.SetFilter("No.", 'R2..R3');
        H.Lines.Next();
        H.Close();
        Error('not refused');
    end;

    // The part's filter after the host's filter (measured: First after it).
    [Test]
    procedure Cell_ThenHostFilterThenPartFilter()
    var
        H: TestPage "NB OFR Host No Row";
    begin
        Log.Clear();
        Log.SetMode(Mode::FirstRow);
        H.OpenView();
        H.Close();
        Log.Clear();
        H.OpenView();
        H.Filter.SetFilter("No.", 'H');
        H.Lines.Filter.SetFilter("No.", 'R2..R3');
        H.Close();
        Error('not refused');
    end;

    // The host's filter, then reads of the host only, then Close (it passes on main). The filter is served (corpus PR 2179
    // NoRowHostCalls.al:2554), but what Close reads after it is not measured: refused.
    [Test]
    procedure Cell_ThenHostFilter_HostReads()
    var
        H: TestPage "NB OFR Host No Row";
    begin
        Log.Clear();
        Log.SetMode(Mode::FirstRow);
        H.OpenView();
        H.Close();
        Log.Clear();
        H.OpenView();
        H.Filter.SetFilter("No.", 'H');
        if H.HostNo.Value() <> '' then
            Error('host [%1]', H.HostNo.Value());
        H.Close();
    end;
}
