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

    // An earlier open in OneRow is not served: main logs nothing there where BC reads the part. A later FirstRow open of the
    // same log would serve a log that lacks those entries (BC's holds both opens, corpus PR 2187 NoRowHostPartLogs.al:1522),
    // so it is refused, with or without the log cleared between (hard rule 4).
    [Test]
    procedure Cell_ModeChangedBetween()
    var
        H: TestPage "NB OFR Host No Row";
    begin
        Log.Clear();
        Log.SetMode(Mode::OneRow);
        H.OpenView();
        H.Close();
        Log.Clear();
        Log.SetMode(Mode::FirstRow);
        H.OpenView();
        if H.Lines.NoCtl.Value() = '' then;
        Error('not refused');
    end;

    // The same with the log kept between the opens. Refused.
    [Test]
    procedure Cell_ModeChangedBetween_NoClear()
    var
        H: TestPage "NB OFR Host No Row";
    begin
        Log.Clear();
        Log.SetMode(Mode::OneRow);
        H.OpenView();
        H.Close();
        Log.SetMode(Mode::FirstRow);
        H.OpenView();
        if H.Lines.NoCtl.Value() = '' then;
        Error('not refused');
    end;

    // The first open in OneRow, the log cleared through an array element (a constant index), then FirstRow. Refused.
    [Test]
    procedure Cell_OneRowThenArrayClear()
    var
        H: TestPage "NB OFR Host No Row";
        Logs: array[2] of Codeunit "NB OFR Log";
    begin
        Log.Clear();
        Log.SetMode(Mode::OneRow);
        H.OpenView();
        H.Close();
        Logs[1].Clear();
        Log.SetMode(Mode::FirstRow);
        H.OpenView();
        if H.Lines.NoCtl.Value() = '' then;
        Error('not refused');
    end;

    // The first open in OneRow, then the log cleared through an array element whose index procedure sets FirstRow (review
    // of al-runner PR 10724 round 7). Refused.
    [Test]
    procedure Cell_OneRowThenArrayClearIndexSetsMode()
    var
        H: TestPage "NB OFR Host No Row";
        Logs: array[2] of Codeunit "NB OFR Log";
    begin
        Log.Clear();
        Log.SetMode(Mode::OneRow);
        H.OpenView();
        H.Close();
        Logs[SwitchToFirstRow()].Clear();
        H.OpenView();
        if H.Lines.NoCtl.Value() = '' then;
        Error('not refused');
    end;

    local procedure SwitchToFirstRow(): Integer
    begin
        Log.SetMode(Mode::FirstRow);
        exit(1);
    end;
}
