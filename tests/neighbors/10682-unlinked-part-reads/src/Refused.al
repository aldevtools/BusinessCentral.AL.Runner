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

    // A filter that leaves R2 only after the served open (measured: R2..R3): refused, not blank (review of PR 10724, HIGH 1).
    [Test]
    procedure Card_NoRow_ThenSetFilterOneRow()
    var
        H: TestPage "NB NRH Card Host No Row";
        Open: Text;
        Cur: Text;
        CallText: Text;
        CallLog: Text;
        After: Text;
    begin
        Initialize('');
        H.OpenView();
        H.Close();
        Log.Clear();
        H.OpenView();
        Open := Log.Take();
        Cur := H.Lines.NoCtl.Value();
        H.Lines.Filter.SetFilter("No.", 'R2');
        CallLog := Log.Take();
        After := H.Lines.NoCtl.Value();
        H.Close();
        Error('not refused');
    end;

    // First and then Next after the served open (measured: one of them): refused.
    [Test]
    procedure Card_NoRow_ThenFirstThenNext()
    var
        H: TestPage "NB NRH Card Host No Row";
        Open: Text;
        Cur: Text;
        CallText: Text;
        CallLog: Text;
        After: Text;
    begin
        Initialize('');
        H.OpenView();
        H.Close();
        Log.Clear();
        H.OpenView();
        Open := Log.Take();
        Cur := H.Lines.NoCtl.Value();
        H.Lines.First();
        H.Lines.Next();
        CallLog := Log.Take();
        After := H.Lines.NoCtl.Value();
        H.Close();
        Error('not refused');
    end;

    // First after the served open of the Document host (measured on the Card host only): refused (review of PR 10724, HIGH 2).
    [Test]
    procedure Doc_NoRow_ThenFirst()
    var
        H: TestPage "NB NRH Doc Host No Row";
        Open: Text;
        Cur: Text;
        CallText: Text;
        CallLog: Text;
        After: Text;
    begin
        Initialize('');
        H.OpenView();
        H.Close();
        Log.Clear();
        H.OpenView();
        Open := Log.Take();
        Cur := H.Lines.NoCtl.Value();
        H.Lines.First();
        CallLog := Log.Take();
        After := H.Lines.NoCtl.Value();
        H.Close();
        Error('not refused');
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

    // A filter that leaves R2 and R3 by another expression (measured: 'R2..R3'): refused (review of PR 10724, MED 1).
    [Test]
    procedure NrxCard_SetFilterR2OrR3()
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
        H.Lines.Filter.SetFilter("No.", 'R2|R3');
        CallLog := NrxLog.Take();
        After := H.Lines.NoCtl.Value();
        H.Close();
        Error('not refused');
    end;

    // A filter on Name leaving R1 and R3 (measured: R2 and R3): the open reads, the filter is refused.
    [Test]
    procedure NrxCard_SetFilterNameOther()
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
        H.Lines.Filter.SetFilter(Name, 'alpha|charlie');
        CallLog := NrxLog.Take();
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

    // A read of the part after a write to the store (the calls no longer tell what the part shows): refused (review of
    // PR 10724, HIGH 1).
    [Test]
    procedure Card_NoRow_WriteThenPartRead()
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
        After := H.Lines.NoCtl.Value();
        H.Close();
        Error('not refused');
    end;
}
