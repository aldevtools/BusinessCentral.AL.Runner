// The cell's part opened on the host with no row in a mode other than FirstRow: not served, main's no row, where BC reads
// the part (corpus PR 2187, NoRowHostPartLogs.al:1522: `F:=>=Yes;R:R1;N:1=0;N:-1=0;` in OneRow). Such an open marks the log
// for the rest of its life: a later served open of it, in this test method or a later one, the log cleared between or not,
// is refused, as the log lacks what BC logged there (self_filled_part.rs `UNSERVED_BEFORE`). So these tests live in a
// codeunit of their own, the refused ones last (a refusal flags the tests after it).
codeunit 79683 "NB OFR Unserved Tests"
{
    Subtype = Test;
    TestIsolation = Codeunit;

    var
        Log: Codeunit "NB OFR Log";
        Mode: Option FirstRow,SecondRow,NoFind,GetFirst,Filtered,OneRow,OneRowFirst,Reverse,FindMinus,FindSetFirst,LastBack,BySystemId,ReverseFindEq,CopyShared;

    local procedure Start(NewMode: Option)
    begin
        Log.Clear();
        Log.SetMode(NewMode);
    end;

    // Current: the part's row the test reads; Reads: whether the log shows the part's rows read through R3.
    local procedure Expect(Current: Text; Want: Text; Reads: Boolean)
    var
        Dump: Text;
    begin
        Dump := Log.Dump();
        if Current <> Want then
            Error('current [%1], want [%2]; log [%3]', Current, Want, Dump);
        if Reads <> (StrPos(Dump, 'R:R3;') > 0) then
            Error('reads %1; log [%2]', Reads, Dump);
    end;

    [Test]
    procedure Cell_ModeOneRow_NoRow()
    var
        H: TestPage "NB OFR Host No Row";
    begin
        Start(Mode::OneRow);
        H.OpenView();
        H.Close();
        Log.Clear();
        H.OpenView();
        Expect(H.Lines.NoCtl.Value(), '', false);
        H.Close();
    end;

    [Test]
    procedure Cell_ModeReverse_NoRow()
    var
        H: TestPage "NB OFR Host No Row";
    begin
        Start(Mode::Reverse);
        H.OpenView();
        H.Close();
        Log.Clear();
        H.OpenView();
        Expect(H.Lines.NoCtl.Value(), '', false);
        H.Close();
    end;

    [Test]
    procedure Cell_ModeNoFind_NoRow()
    var
        H: TestPage "NB OFR Host No Row";
    begin
        Start(Mode::NoFind);
        H.OpenView();
        H.Close();
        Log.Clear();
        H.OpenView();
        Expect(H.Lines.NoCtl.Value(), '', false);
        H.Close();
    end;

    [Test]
    procedure Cell_ModeSecondRow_NoRow()
    var
        H: TestPage "NB OFR Host No Row";
    begin
        Start(Mode::SecondRow);
        H.OpenView();
        H.Close();
        Log.Clear();
        H.OpenView();
        Expect(H.Lines.NoCtl.Value(), '', false);
        H.Close();
    end;

    // A served open in a later test method than the unserved ones above, the log not cleared: BC's log holds the earlier
    // opens' entries, the runner's does not. Refused.
    [Test]
    procedure LaterMethod_FirstRowNoClear()
    var
        H: TestPage "NB OFR Host No Row";
    begin
        Log.SetMode(Mode::FirstRow);
        H.OpenView();
        if Log.Dump() = '' then;
        Error('not refused');
    end;

    // The same with the log cleared first: nothing tells a Clear apart from a log that was already empty. Refused.
    [Test]
    procedure LaterMethod_FirstRowCleared()
    var
        H: TestPage "NB OFR Host No Row";
    begin
        Start(Mode::FirstRow);
        H.OpenView();
        if Log.Dump() = '' then;
        Error('not refused');
    end;
}
