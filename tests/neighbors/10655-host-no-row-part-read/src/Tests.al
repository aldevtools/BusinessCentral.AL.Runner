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

    // The host's first open reads as the cell's second (corpus PR 2179, NoRowHostCalls.al:1887 CardNoRow_SingleOpenView).
    // Served.
    [Test]
    procedure Cell_FirstOpen_Reads()
    var
        H: TestPage "NB OFR Host No Row";
    begin
        Start(Mode::FirstRow);
        H.OpenView();
        Expect(H.Lines.NoCtl.Value(), 'R1', true);
        H.Close();
    end;

    // A third open reads as the second (PR 2179, :1919 CardNoRow_ThirdOpen). Served.
    [Test]
    procedure Cell_ThirdOpen_Reads()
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
        Expect(H.Lines.NoCtl.Value(), 'R1', true);
        H.Close();
    end;

    // The cell without its Log.Clear() between the Close and the second open: each open reads, and the log holds both
    // (PR 2179, :1902 CardNoRow_OpenCloseOpen_NoClear). Served.
    [Test]
    procedure Cell_NoClearBetween_Reads()
    var
        H: TestPage "NB OFR Host No Row";
        Dump: Text;
    begin
        Start(Mode::FirstRow);
        H.OpenView();
        H.Close();
        H.OpenView();
        // Two full reads (the first find's Which is al-runner issue 10481's, not this PR's).
        Dump := Log.Dump();
        if StrPos(CopyStr(Dump, StrPos(Dump, 'R:R3;N:1=0;R:R1;N:-1=0;') + 1), 'R:R3;N:1=0;R:R1;N:-1=0;') = 0 then
            Error('log [%1]', Dump);
        Expect(H.Lines.NoCtl.Value(), 'R1', true);
        H.Close();
    end;

    // The first open reads the part before the Close: both opens read (PR 2179, :1940 CardNoRow_EarlierOpenReadsPart).
    // Served.
    [Test]
    procedure Cell_EarlierOpenRead_Reads()
    var
        H: TestPage "NB OFR Host No Row";
    begin
        Start(Mode::FirstRow);
        H.OpenView();
        if H.Lines.NoCtl.Value() <> 'R1' then
            Error('first open [%1]', H.Lines.NoCtl.Value());
        H.Close();
        Log.Clear();
        H.OpenView();
        Expect(H.Lines.NoCtl.Value(), 'R1', true);
        H.Close();
    end;

    // The first open is an OpenEdit switched to view by the View action: the OpenView after it reads (PR 2179, :1990
    // CardNoRow_EarlierOpenEditThenView). Served.
    [Test]
    procedure Cell_EarlierOpenEditViewed_Reads()
    var
        H: TestPage "NB OFR Host No Row";
    begin
        Start(Mode::FirstRow);
        H.OpenEdit();
        H.View().Invoke();
        H.Close();
        Log.Clear();
        H.OpenView();
        Expect(H.Lines.NoCtl.Value(), 'R1', true);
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

    // Neighbors: the Document and ListPlus hosts read as the Card one (PR 2179, NoRowHostCalls.al:2015, :2143). The
    // cell's part in another mode keeps main's no row: those tests are in "NB OFR Unserved Tests" (Unserved.al), as such an
    // open marks the log for the rest of its life.

    [Test]
    procedure Document_Reads()
    var
        H: TestPage "NB OFR Doc No Row";
    begin
        Start(Mode::FirstRow);
        H.OpenView();
        H.Close();
        Log.Clear();
        H.OpenView();
        Expect(H.Lines.NoCtl.Value(), 'R1', true);
        H.Close();
    end;

    [Test]
    procedure ListPlus_Reads()
    var
        H: TestPage "NB OFR ListPlus No Row";
    begin
        Start(Mode::FirstRow);
        H.OpenView();
        H.Close();
        Log.Clear();
        H.OpenView();
        Expect(H.Lines.NoCtl.Value(), 'R1', true);
        H.Close();
    end;

    // The Card host whose only trigger is an empty OnOpenPage reads as the others (PR 2179, :2271; corpus PR 2187,
    // NoRowHostPartLogs.al:1723). Served.
    [Test]
    procedure CardOpenEmpty_Reads()
    var
        H: TestPage "NB OFR Card Open Empty";
    begin
        Start(Mode::FirstRow);
        H.OpenView();
        Expect(H.Lines.NoCtl.Value(), 'R1', true);
        H.Close();
    end;

    // The Document and ListPlus hosts with an empty OnOpenPage: no cell measures this part on them, so they keep main's no
    // row.
    [Test]
    procedure DocumentOpenEmpty_NoRow()
    var
        H: TestPage "NB OFR Doc Open Empty";
    begin
        Start(Mode::FirstRow);
        H.OpenView();
        Expect(H.Lines.NoCtl.Value(), '', false);
        H.Close();
    end;

    [Test]
    procedure ListPlusOpenEmpty_NoRow()
    var
        H: TestPage "NB OFR ListPlus Open Empty";
    begin
        Start(Mode::FirstRow);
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

    // The cell, then calls that only read the host and the part, a write to the store and a part read after it, and the
    // host's OK: they run as on main and the part keeps R1 (self_filled_part.rs `AFTER_SERVED_OPEN`). Served.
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

    // The host's filter after the served open: the part keeps R1 and reads nothing, and the host's Close after it reads
    // nothing either (OpenFirstRowWhich.al:1425 OfrHostNoRow_OpenView_ThenHostFilter, corpus PR 2151, merged as 6bf578b:
    // `call_log` '', `after` R1; NoRowHostClosePartKinds.al:2062 OFR_CardNoRow_HostFilter_Close, corpus PR 2231, merged as
    // 27139c2: `close_log` ''). The host shows no row (NoRowHostCalls.al:2554 `host_no_after` ''). Served.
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
        if H.HostNo.Value() <> '' then
            Error('host [%1]', H.HostNo.Value());
        Expect(H.Lines.NoCtl.Value(), 'R1', false);
        if Log.Dump() <> '' then
            Error('filter log [%1]', Log.Dump());
        H.Close();
        if Log.Dump() <> '' then
            Error('close log [%1]', Log.Dump());
    end;

    // The same ended by the host's OK (NoRowHostClosePartKinds.al:2089 OFR_CardNoRow_HostFilter_OK: `ok_log` ''). Served.
    [Test]
    procedure Cell_ThenHostFilterThenOK_Keeps()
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
        Expect(H.Lines.NoCtl.Value(), 'R1', false);
        H.OK().Invoke();
        if Log.Dump() <> '' then
            Error('ok log [%1]', Log.Dump());
    end;

    // The first open in FirstRow, then the log cleared through an element of an array of the log (a constant index): the
    // Clear reaches the one instance, and the second open reads (review of al-runner PR 10724 round 7). Served.
    [Test]
    procedure Cell_ArrayClear_Reads()
    var
        H: TestPage "NB OFR Host No Row";
        Logs: array[2] of Codeunit "NB OFR Log";
    begin
        Start(Mode::FirstRow);
        H.OpenView();
        H.Close();
        Logs[1].Clear();
        H.OpenView();
        Expect(H.Lines.NoCtl.Value(), 'R1', true);
        H.Close();
    end;

    // The same with the index from a procedure that sets the mode FirstRow, which the log already holds. Served.
    [Test]
    procedure Cell_ArrayClearIndexSetsMode_Reads()
    var
        H: TestPage "NB OFR Host No Row";
        Logs: array[2] of Codeunit "NB OFR Log";
    begin
        Start(Mode::FirstRow);
        H.OpenView();
        H.Close();
        Logs[SwitchToFirstRow()].Clear();
        H.OpenView();
        Expect(H.Lines.NoCtl.Value(), 'R1', true);
        H.Close();
    end;

    // The host's filter on the first open of the host, which reads as the second (corpus PR 2179, NoRowHostCalls.al:1887):
    // the part keeps R1 and reads nothing (OpenFirstRowWhich.al:1425). Served.
    [Test]
    procedure Cell_FirstOpenThenHostFilter_Keeps()
    var
        H: TestPage "NB OFR Host No Row";
    begin
        Start(Mode::FirstRow);
        H.OpenView();
        Log.Clear();
        H.Filter.SetFilter("No.", 'H');
        if H.HostNo.Value() <> '' then
            Error('host [%1]', H.HostNo.Value());
        Expect(H.Lines.NoCtl.Value(), 'R1', false);
        H.Close();
    end;

    local procedure SwitchToFirstRow(): Integer
    begin
        Log.SetMode(Mode::FirstRow);
        exit(1);
    end;
}
