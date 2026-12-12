// The calls and landings after a served open that no cell measures: each test is refused (al-runner issue 10682,
// review of PR 10724). A refusal flags the tests that run after it in the same codeunit, so they live here, and the
// codeunit rolls its writes back (TestIsolation = Codeunit) so that no later codeunit reads them.
codeunit 80644 "NB NRH Refused Tests"
{
    Subtype = Test;
    TestIsolation = Codeunit;

    var
        Log: Codeunit "NB NRH Log";
        NrxLog: Codeunit "NB NRX Log";

    local procedure Initialize(Rows: Text)
    var
        Row: Record "NB NRH Row";
    begin
        Row.DeleteAll();
        if Rows = 'R1R3' then
            Log.InsertRows(Row);
        Log.Clear();
        NrxLog.Clear();
    end;

    // Next after the served open of the stored part: refused.
    [Test]
    procedure Stored_NoRow_ThenNext()
    var
        H: TestPage "NB NRH Card Host Stored";
        Open: Text;
        Cur: Text;
        CallText: Text;
        CallLog: Text;
        After: Text;
    begin
        Initialize('R1R3');
        H.OpenView();
        H.Close();
        Log.Clear();
        H.OpenView();
        Open := Log.Take();
        Cur := H.Lines.NoCtl.Value();
        H.Lines.Next();
        CallLog := Log.Take();
        After := H.Lines.NoCtl.Value();
        H.Close();
        Error('not refused');
    end;

    // First and Next before the filter (measured: First alone): the open reads, the Next is refused.
    [Test]
    procedure NrxCard_FirstNextSetFilter()
    var
        H: TestPage "NB NRX Card Host No Row";
        Open: Text;
        Cur: Text;
        CallText: Text;
        CallLog: Text;
        After: Text;
    begin
        Initialize('');
        H.OpenView();
        H.Close();
        NrxLog.Clear();
        H.OpenView();
        Open := NrxLog.Take();
        Cur := H.Lines.NoCtl.Value();
        H.Lines.First();
        H.Lines.Next();
        NrxLog.Clear();
        H.Lines.Filter.SetFilter("No.", 'R2..R3');
        CallLog := NrxLog.Take();
        After := H.Lines.NoCtl.Value();
        H.Close();
        Error('not refused');
    end;

    // A value read of the stored part after a write to the store (the write may change what the part reads): refused
    // (review of PR 10724, rounds 2 and 3).
    [Test]
    procedure Stored_NoRow_WriteThenPartRead()
    var
        H: TestPage "NB NRH Card Host Stored";
        Open: Text;
        Cur: Text;
        After: Text;
        Row: Record "NB NRH Row";
    begin
        Initialize('R1R3');
        H.OpenView();
        H.Close();
        Log.Clear();
        H.OpenView();
        Open := Log.Take();
        Cur := H.Lines.NoCtl.Value();
        Row."No." := 'W1';
        Row.Insert();
        After := H.Lines.NoCtl.Value();
        H.Close();
        Error('not refused');
    end;

    // The cell :436, then a write to the store and the host's Close: what Close reads after a write is not measured,
    // refused.
    [Test]
    procedure Card_NoRow_WriteThenClose()
    var
        H: TestPage "NB NRH Card Host No Row";
        Open: Text;
        Cur: Text;
        CallText: Text;
        CallLog: Text;
        After: Text;
        Row: Record "NB NRH Row";
    begin
        Initialize('none');
        H.OpenView();
        H.Close();
        Log.Clear();
        H.OpenView();
        Open := Log.Take();
        Cur := H.Lines.NoCtl.Value();
        Row."No." := 'W1';
        Row.Insert();
        if H.Caption() = '' then
            Error('no caption');
        CallText := H.HostNo.Value();
        H.Close();
        Error('not refused');
    end;

    // The stored part of corpus PR 2182 (80626): Next, a write to the store, then the host's Close: what Close reads after
    // a write is not measured, refused.
    [Test]
    procedure Ncl_Stored_NextWriteThenClose()
    var
        H: TestPage "NB NCL Card Stored";
        Row: Record "NB NRH Row";
    begin
        Initialize('R1R3');
        H.OpenView();
        H.Close();
        H.OpenView();
        H.Lines.Next();
        Row.Get('R1');
        Row.Name := 'alpha2';
        Row.Modify();
        H.Close();
        Error('not refused');
    end;

    // Close after a served First: what Close reads after a call is not measured (corpus PR 2179 NoRowHostCalls.al:1961 measures it after Next and the filter only, `R:R2;`), refused.
    [Test]
    procedure Card_NoRow_ThenFirstThenClose()
    var
        H: TestPage "NB NRH Card Host No Row";
    begin
        Initialize('');
        H.OpenView();
        H.Close();
        Log.Clear();
        H.OpenView();
        H.Lines.First();
        H.Close();
        Error('not refused');
    end;

    // Close after a served filter: not measured, refused.
    [Test]
    procedure Card_NoRow_ThenSetFilterThenClose()
    var
        H: TestPage "NB NRH Card Host No Row";
    begin
        Initialize('');
        H.OpenView();
        H.Close();
        Log.Clear();
        H.OpenView();
        H.Lines.Filter.SetFilter("No.", 'R2..R3');
        H.Close();
        Error('not refused');
    end;

    // OK after a served Next: not measured, refused.
    [Test]
    procedure Card_NoRow_ThenNextThenOK()
    var
        H: TestPage "NB NRH Card Host No Row";
    begin
        Initialize('');
        H.OpenView();
        H.Close();
        Log.Clear();
        H.OpenView();
        H.Lines.Next();
        H.OK().Invoke();
        Error('not refused');
    end;
}
