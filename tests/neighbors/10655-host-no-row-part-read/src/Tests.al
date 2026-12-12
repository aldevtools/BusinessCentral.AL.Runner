codeunit 79670 "NB OFR Tests"
{
    Subtype = Test;

    var
        Log: Codeunit "NB OFR Log";
        LogTrig: Codeunit "NB OFR Log Trig";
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

    // The cell (OpenFirstRowWhich.al:989): the test opens the host for view and closes it, then opens it for view again,
    // and the part reads its rows and shows R1. Served.
    [Test]
    procedure Cell_OpenView_Reads()
    var
        H: TestPage "NB OFR Host No Row";
    begin
        Start(Mode::FirstRow);
        H.OpenView();
        H.Close();
        Log.Clear();
        H.OpenView();
        Expect(H.Lines.NoCtl.Value(), 'R1', true);
        H.Close();
    end;

    // The host's first open: main's no row. Not measured (the cell opens the host twice; probe requested).
    [Test]
    procedure Cell_FirstOpen_NoRow()
    var
        H: TestPage "NB OFR Host No Row";
    begin
        Start(Mode::FirstRow);
        H.OpenView();
        Expect(H.Lines.NoCtl.Value(), '', false);
        H.Close();
    end;

    // A third open, after the same statements as the cell's second: main's no row. Not measured (the second open is the
    // cell's and is served).
    [Test]
    procedure Cell_ThirdOpen_NoRow()
    var
        H: TestPage "NB OFR Host No Row";
    begin
        Start(Mode::FirstRow);
        H.OpenView();
        H.Close();
        Log.Clear();
        H.OpenView();
        H.Close();
        Log.Clear();
        H.OpenView();
        Expect(H.Lines.NoCtl.Value(), '', false);
        H.Close();
    end;

    // The cell without its Log.Clear() between the Close and the second open: the log the test reads holds the first open's
    // entries too. Main's no row. Not measured (Claude sanity check of PR 10669 after READY, HIGH 1; probe requested).
    [Test]
    procedure Cell_NoClearBetween()
    var
        H: TestPage "NB OFR Host No Row";
    begin
        Start(Mode::FirstRow);
        H.OpenView();
        H.Close();
        H.OpenView();
        Expect(H.Lines.NoCtl.Value(), '', false);
        H.Close();
    end;

    // The first open in another mode (OneRow), the cell's FirstRow set between the Close and the second open: the first
    // open's Fill differs from the cell's. Main's no row. Not measured (same review, HIGH 1; probe requested).
    [Test]
    procedure Cell_ModeChangedBetween()
    var
        H: TestPage "NB OFR Host No Row";
    begin
        Start(Mode::OneRow);
        H.OpenView();
        H.Close();
        Log.Clear();
        Log.SetMode(Mode::FirstRow);
        H.OpenView();
        Expect(H.Lines.NoCtl.Value(), '', false);
        H.Close();
    end;

    // The first open reads the part before the Close: main's no row on the second. Not measured.
    [Test]
    procedure Cell_EarlierOpenRead_NoRow()
    var
        H: TestPage "NB OFR Host No Row";
    begin
        Start(Mode::FirstRow);
        H.OpenView();
        if H.Lines.NoCtl.Value() <> '' then
            Error('first open [%1]', H.Lines.NoCtl.Value());
        H.Close();
        Log.Clear();
        H.OpenView();
        Expect(H.Lines.NoCtl.Value(), '', false);
        H.Close();
    end;

    // The first open is an OpenEdit switched to view by the View action: main's no row on the second. Not measured.
    [Test]
    procedure Cell_EarlierOpenEditViewed_NoRow()
    var
        H: TestPage "NB OFR Host No Row";
    begin
        Start(Mode::FirstRow);
        H.OpenEdit();
        H.View().Invoke();
        H.Close();
        Log.Clear();
        H.OpenView();
        Expect(H.Lines.NoCtl.Value(), '', false);
        H.Close();
    end;

    [Test]
    procedure Cell_OpenEdit()
    var
        H: TestPage "NB OFR Host No Row";
    begin
        Start(Mode::FirstRow);
        H.OpenEdit();
        Expect(H.Lines.NoCtl.Value(), 'R1', true);
        H.Close();
    end;

    // Neighbors: each keeps main's no row.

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

    [Test]
    procedure Document_NoRow()
    var
        H: TestPage "NB OFR Doc No Row";
    begin
        Start(Mode::FirstRow);
        H.OpenView();
        H.Close();
        Log.Clear();
        H.OpenView();
        Expect(H.Lines.NoCtl.Value(), '', false);
        H.Close();
    end;

    [Test]
    procedure ListPlus_NoRow()
    var
        H: TestPage "NB OFR ListPlus No Row";
    begin
        Start(Mode::FirstRow);
        H.OpenView();
        H.Close();
        Log.Clear();
        H.OpenView();
        Expect(H.Lines.NoCtl.Value(), '', false);
        H.Close();
    end;

    [Test]
    procedure LinkedPart_NoRow()
    var
        H: TestPage "NB OFR Host Linked";
    begin
        Start(Mode::FirstRow);
        H.OpenView();
        H.Close();
        Log.Clear();
        H.OpenView();
        Expect(H.Lines.NoCtl.Value(), '', false);
        H.Close();
    end;

    [Test]
    procedure HostOnOpenPage_NoRow()
    var
        H: TestPage "NB OFR Host OnOpen";
    begin
        Start(Mode::FirstRow);
        H.OpenView();
        H.Close();
        Log.Clear();
        H.OpenView();
        Expect(H.Lines.NoCtl.Value(), '', false);
        H.Close();
    end;

    [Test]
    procedure ReadOnlyPartControl_NoRow()
    var
        H: TestPage "NB OFR Host RO Part";
    begin
        Start(Mode::FirstRow);
        H.OpenView();
        H.Close();
        Log.Clear();
        H.OpenView();
        Expect(H.Lines.NoCtl.Value(), '', false);
        H.Close();
    end;

    [Test]
    procedure FindReturnsFalse_NoRow()
    var
        H: TestPage "NB OFR Host FindFalse";
    begin
        Start(Mode::FirstRow);
        H.OpenView();
        H.Close();
        Log.Clear();
        H.OpenView();
        Expect(H.Lines.NoCtl.Value(), '', false);
        H.Close();
    end;

    [Test]
    procedure NextStops_NoRow()
    var
        H: TestPage "NB OFR Host NextZero";
    begin
        Start(Mode::FirstRow);
        H.OpenView();
        H.Close();
        Log.Clear();
        H.OpenView();
        Expect(H.Lines.NoCtl.Value(), '', false);
        H.Close();
    end;

    [Test]
    procedure AfterGetRecordWrites_NoRow()
    var
        H: TestPage "NB OFR Host AgrWrites";
    begin
        Start(Mode::FirstRow);
        H.OpenView();
        H.Close();
        Log.Clear();
        H.OpenView();
        Expect(H.Lines.NoCtl.Value(), '', false);
        H.Close();
    end;

    [Test]
    procedure TableWithOnInsert_NoRow()
    var
        H: TestPage "NB OFR Host Trig";
    begin
        LogTrig.Clear();
        LogTrig.SetMode(Mode::FirstRow);
        H.OpenView();
        H.Close();
        LogTrig.Clear();
        H.OpenView();
        if H.Lines.NoCtl.Value() <> '' then
            Error('current [%1]; log [%2]', H.Lines.NoCtl.Value(), LogTrig.Dump());
        H.Close();
    end;

    // The log codeunit without SingleInstance: each trigger of the part runs its own instance (Fill's, Find's).
    [Test]
    procedure LogNotSingleInstance_NoRow()
    var
        H: TestPage "NB OFR Host NoSI";
    begin
        Start(Mode::FirstRow);
        H.OpenView();
        H.Close();
        Log.Clear();
        H.OpenView();
        if H.Lines.NoCtl.Value() <> '' then
            Error('current [%1]', H.Lines.NoCtl.Value());
        H.Close();
    end;

    // The log codeunit whose Fill declares its Row parameter temporary: the cell's bodies under another signature.
    [Test]
    procedure LogFillParamTemporary_NoRow()
    var
        H: TestPage "NB OFR Host TempParam";
    begin
        Start(Mode::FirstRow);
        H.OpenView();
        H.Close();
        Log.Clear();
        H.OpenView();
        if H.Lines.NoCtl.Value() <> '' then
            Error('current [%1]', H.Lines.NoCtl.Value());
        H.Close();
    end;

    // The cell's part with one more procedure that no trigger calls (the pages' globals and procedures are pinned too).
    [Test]
    procedure PartWithExtraProcedure_NoRow()
    var
        H: TestPage "NB OFR Host Extra";
    begin
        Start(Mode::FirstRow);
        H.OpenView();
        H.Close();
        Log.Clear();
        H.OpenView();
        Expect(H.Lines.NoCtl.Value(), '', false);
        H.Close();
    end;

    // The row the part shows and the log since the last check, which it clears.
    local procedure CheckCall(Current: Text; Want: Text; WantLog: Text)
    var
        Dump: Text;
    begin
        Dump := Log.Dump();
        Log.Clear();
        if (Current <> Want) or (Dump <> WantLog) then
            Error('current [%1], want [%2]; log [%3], want [%4]', Current, Want, Dump, WantLog);
    end;

    // PR 2151 (merged as 6bf578b) OpenFirstRowWhich.al:1293: after the served open the part's filter reads from - and shows R2; First reads nothing. Served.
    [Test]
    procedure Cell_ThenSetFilterRange_Reads()
    var
        H: TestPage "NB OFR Host No Row";
    begin
        Start(Mode::FirstRow);
        H.OpenView();
        H.Close();
        Log.Clear();
        H.OpenView();
        Log.Clear();
        H.Lines.Filter.SetFilter("No.", 'R2..R3');
        CheckCall(H.Lines.NoCtl.Value(), 'R2', 'F:-=Yes;R:R2;N:1=1;R:R3;N:1=0;');
        if not H.Lines.First() then
            Error('First answered No');
        CheckCall(H.Lines.NoCtl.Value(), 'R2', '');
        H.Close();
    end;

    // PR 2151 (merged as 6bf578b) OpenFirstRowWhich.al:1326: a filter that leaves R2 only. Served.
    [Test]
    procedure Cell_ThenSetFilterOne_Reads()
    var
        H: TestPage "NB OFR Host No Row";
    begin
        Start(Mode::FirstRow);
        H.OpenView();
        H.Close();
        Log.Clear();
        H.OpenView();
        Log.Clear();
        H.Lines.Filter.SetFilter("No.", 'R2');
        CheckCall(H.Lines.NoCtl.Value(), 'R2', 'F:-=Yes;R:R2;N:1=0;');
        if not H.Lines.First() then
            Error('First answered No');
        CheckCall(H.Lines.NoCtl.Value(), 'R2', '');
        H.Close();
    end;

    // PR 2151 (merged as 6bf578b) OpenFirstRowWhich.al:1359: SetCurrentKey reads the view again from - and shows R1. Served.
    [Test]
    procedure Cell_ThenSetCurrentKey_Reads()
    var
        H: TestPage "NB OFR Host No Row";
    begin
        Start(Mode::FirstRow);
        H.OpenView();
        H.Close();
        Log.Clear();
        H.OpenView();
        Log.Clear();
        H.Lines.Filter.SetCurrentKey("No.");
        CheckCall(H.Lines.NoCtl.Value(), 'R1', 'F:-=Yes;R:R1;N:1=1;R:R2;N:1=1;R:R3;N:1=0;');
        if not H.Lines.First() then
            Error('First answered No');
        CheckCall(H.Lines.NoCtl.Value(), 'R1', '');
        H.Close();
    end;

    // PR 2151 (merged as 6bf578b) OpenFirstRowWhich.al:1392: Ascending(false) reads the view from - in descending order and shows R3. Served.
    [Test]
    procedure Cell_ThenDescending_Reads()
    var
        H: TestPage "NB OFR Host No Row";
    begin
        Start(Mode::FirstRow);
        H.OpenView();
        H.Close();
        Log.Clear();
        H.OpenView();
        Log.Clear();
        H.Lines.Filter.Ascending(false);
        CheckCall(H.Lines.NoCtl.Value(), 'R3', 'F:-=Yes;R:R3;N:1=1;R:R2;N:1=1;R:R1;N:1=0;');
        if not H.Lines.First() then
            Error('First answered No');
        CheckCall(H.Lines.NoCtl.Value(), 'R3', '');
        H.Close();
    end;

    // PR 2151 (merged as 6bf578b) OpenFirstRowWhich.al:1425: the host's filter reads nothing in the part, which stays on R1. Served.
    [Test]
    procedure Cell_ThenHostFilter_Keeps()
    var
        H: TestPage "NB OFR Host No Row";
    begin
        Start(Mode::FirstRow);
        H.OpenView();
        H.Close();
        Log.Clear();
        H.OpenView();
        Log.Clear();
        H.Filter.SetFilter("No.", 'H');
        CheckCall(H.Lines.NoCtl.Value(), 'R1', '');
        if not H.Lines.First() then
            Error('First answered No');
        CheckCall(H.Lines.NoCtl.Value(), 'R1', '');
        H.Close();
    end;

    // PR 2151 (merged as 6bf578b) OpenFirstRowWhich.al:1458: First alone reads nothing. Served.
    [Test]
    procedure Cell_ThenFirst_Keeps()
    var
        H: TestPage "NB OFR Host No Row";
    begin
        Start(Mode::FirstRow);
        H.OpenView();
        H.Close();
        Log.Clear();
        H.OpenView();
        Log.Clear();
        if not H.Lines.First() then
            Error('First answered No');
        CheckCall(H.Lines.NoCtl.Value(), 'R1', '');
        H.Close();
    end;

    // The cell, then calls that only read the host and the part, a write to the store and a part read after it, and the
    // host's OK: they run as on main and the part keeps R1 (Claude sanity check of PR 10669, HIGH 1). Served.
    [Test]
    procedure Cell_ThenReadOnly_Keeps()
    var
        H: TestPage "NB OFR Host No Row";
        Row: Record "NB OFR Row";
        Calls: Text;
    begin
        Start(Mode::FirstRow);
        H.OpenView();
        H.Close();
        Log.Clear();
        H.OpenView();
        Calls := Format(H.Editable()) + Format(H.HostNo.Visible()) + H.HostNo.Value() + H.Filter.GetFilter("No.")
            + Format(H.Lines.NoCtl.Visible()) + H.Lines.Filter.GetFilter("No.");
        Row."No." := 'W1';
        Row.Insert();
        Expect(H.Lines.NoCtl.Value(), 'R1', true);
        if Calls <> 'NoYesYes' then
            Error('calls [%1]', Calls);
        H.OK().Invoke();
    end;
}
