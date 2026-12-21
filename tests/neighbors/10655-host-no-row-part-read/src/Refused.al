// The calls after the served open, which this PR does not serve (al-runner PR 10724 serves those corpus PRs 2151 and 2179
// measure): each test is refused (self_filled_part.rs `AFTER_SERVED_OPEN`). A refusal flags the tests that run after it in the same codeunit, so they live here, and the codeunit rolls its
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

    // The host's filter after the served open, then First on the part: the part keeps R1 at the filter, and a call on the
    // part after it is not served here (al-runner PR 10724 serves the calls corpus PRs 2151 and 2179 measure).
    [Test]
    procedure Cell_ThenHostFilterThenFirst()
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
        H.Lines.First();
        Error('not refused');
    end;

    // A second filter on the host after the served open: refused here (corpus PR 2179 NoRowHostCalls.al:2620; al-runner PR
    // 10724 serves it).
    [Test]
    procedure Cell_ThenHostFilterTwice()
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
        H.Filter.SetFilter("No.", '');
        Error('not refused');
    end;

    // A host filter text other than 'H': not measured for this part here (corpus PR 2179 measures it on its part; PR 10724
    // serves it), so refused.
    [Test]
    procedure Cell_ThenHostFilterOtherText()
    var
        H: TestPage "NB OFR Host No Row";
    begin
        Log.Clear();
        Log.SetMode(Mode::FirstRow);
        H.OpenView();
        H.Close();
        Log.Clear();
        H.OpenView();
        H.Filter.SetFilter("No.", 'X');
        Error('not refused');
    end;

    // Clearing the host filter as the first filter: not measured for this part here, so refused.
    [Test]
    procedure Cell_ThenHostFilterCleared()
    var
        H: TestPage "NB OFR Host No Row";
    begin
        Log.Clear();
        Log.SetMode(Mode::FirstRow);
        H.OpenView();
        H.Close();
        Log.Clear();
        H.OpenView();
        H.Filter.SetFilter("No.", '');
        Error('not refused');
    end;

    // Filtering the host on Name instead of No.: not measured for this part here, so refused.
    [Test]
    procedure Cell_ThenHostFilterName()
    var
        H: TestPage "NB OFR Host No Row";
    begin
        Log.Clear();
        Log.SetMode(Mode::FirstRow);
        H.OpenView();
        H.Close();
        Log.Clear();
        H.OpenView();
        H.Filter.SetFilter(Name, 'H');
        Error('not refused');
    end;

    // The host's filter after the served open on the Document host: no cell measures it there (the host's filter is
    // measured on the Card host only, OpenFirstRowWhich.al:1425), so it is refused.
    [Test]
    procedure Doc_ThenHostFilter()
    var
        H: TestPage "NB OFR Doc No Row";
    begin
        Log.Clear();
        Log.SetMode(Mode::FirstRow);
        H.OpenView();
        H.Filter.SetFilter("No.", 'H');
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
