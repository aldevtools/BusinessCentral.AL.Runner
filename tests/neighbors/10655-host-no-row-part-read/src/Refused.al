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

    // A filter that leaves R3 only (measured: 'R2..R3' and 'R2').
    [Test]
    procedure Cell_ThenSetFilterOther()
    var
        H: TestPage "NB OFR Host No Row";
    begin
        Log.Clear();
        Log.SetMode(Mode::FirstRow);
        H.OpenView();
        H.Close();
        Log.Clear();
        H.OpenView();
        H.Lines.Filter.SetFilter("No.", 'R3');
        H.Close();
        Error('not refused');
    end;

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

    // The host's filter on Name (measured: on No.): refused (review of PR 10724, HIGH 3).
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
        H.Lines.First();
        H.Close();
        Error('not refused');
    end;

    // The host's filter on No. with another text (measured: 'H'): refused (HIGH 3).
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
        H.Lines.First();
        H.Close();
        Error('not refused');
    end;

    // The host's filter on No. cleared (measured: 'H'): refused (HIGH 3).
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
}
