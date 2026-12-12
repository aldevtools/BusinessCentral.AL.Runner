// The calls after the served open, which this PR does not serve (al-runner PR 10724 serves those corpus PRs 2151 and 2179
// measure): each test is refused (Claude sanity check of al-runner PR 10669,
// HIGH 1). A refusal flags the tests that run after it in the same codeunit, so they live here, and the codeunit rolls its
// writes back (TestIsolation = Codeunit) so that no later codeunit reads them.
codeunit 79679 "NB OFR Refused Tests"
{
    Subtype = Test;
    TestIsolation = Codeunit;

    var
        Log: Codeunit "NB OFR Log";
        Mode: Option FirstRow,SecondRow,NoFind,GetFirst,Filtered,OneRow,OneRowFirst,Reverse,FindMinus,FindSetFirst,LastBack,BySystemId,ReverseFindEq,CopyShared;

    // The part's filter 'R2' after the served open: not served here (al-runner PR 10724 serves corpus PR 2151's).
    [Test]
    procedure Cell_ThenSetFilterOne()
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
        H.Lines.NoCtl.Value();
        H.Close();
        Error('not refused');
    end;

    // The part's SetCurrentKey after the served open.
    [Test]
    procedure Cell_ThenSetCurrentKey()
    var
        H: TestPage "NB OFR Host No Row";
    begin
        Log.Clear();
        Log.SetMode(Mode::FirstRow);
        H.OpenView();
        H.Close();
        Log.Clear();
        H.OpenView();
        H.Lines.Filter.SetCurrentKey("No.");
        H.Close();
        Error('not refused');
    end;

    // First on the part after the served open.
    [Test]
    procedure Cell_ThenFirst()
    var
        H: TestPage "NB OFR Host No Row";
    begin
        Log.Clear();
        Log.SetMode(Mode::FirstRow);
        H.OpenView();
        H.Close();
        Log.Clear();
        H.OpenView();
        H.Lines.First();
        H.Close();
        Error('not refused');
    end;

    // Next on the part after the served open.
    [Test]
    procedure Cell_ThenNext()
    var
        H: TestPage "NB OFR Host No Row";
    begin
        Log.Clear();
        Log.SetMode(Mode::FirstRow);
        H.OpenView();
        H.Close();
        Log.Clear();
        H.OpenView();
        H.Lines.Next();
        H.Close();
        Error('not refused');
    end;

    // The host's filter after the served open: the host syncs its part.
    [Test]
    procedure Cell_ThenHostFilter()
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
        H.Close();
        Error('not refused');
    end;

    // The host's filter after the served open, then reads of the host only: it passes on main (the host shows no row), and
    // is refused here at the filter, since BC's host filter may refresh the part and write the log the test can read next,
    // and no cell measures that (Claude sanity check of al-runner PR 10669 after READY, MED 1; probe requested).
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
