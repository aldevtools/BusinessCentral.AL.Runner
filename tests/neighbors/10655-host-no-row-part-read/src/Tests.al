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

    // Neighbors: each keeps main's no row, but the Document and ListPlus hosts, which read as the Card one (PR 2179,
    // NoRowHostCalls.al:2015, :2143).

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

    // Hosts whose only trigger is an empty OnOpenPage read as the others (PR 2179, :2271; PR 2151,
    // NoRowHostNeighborsMore.al:1729, :1747). Served.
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

    [Test]
    procedure DocumentOpenEmpty_Reads()
    var
        H: TestPage "NB OFR Doc Open Empty";
    begin
        Start(Mode::FirstRow);
        H.OpenView();
        Expect(H.Lines.NoCtl.Value(), 'R1', true);
        H.Close();
    end;

    [Test]
    procedure ListPlusOpenEmpty_Reads()
    var
        H: TestPage "NB OFR ListPlus Open Empty";
    begin
        Start(Mode::FirstRow);
        H.OpenView();
        Expect(H.Lines.NoCtl.Value(), 'R1', true);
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
    // The test makes no Close after its calls: no cell measures the Close after the filter then First on this part, which
    // keeps main's path (owner's decision of 2026-12-13).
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
    end;

    // The host's filter, then reads of the host only, then Close. The filter is served (corpus PR 2179 NoRowHostCalls.al:2554);
    // the Close after it reads nothing (corpus PR 2231, merged as 27139c2, NoRowHostClosePartKinds.al:2062), as on main.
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
    end;

    // The cell, then calls that only read the host and the part, a write to the store and a part read after it: they run as
    // on main and the part keeps R1. No OK or Close after the write: what it reads then is not measured (refused, NB NRH
    // Refused Tests::Card_NoRow_WriteThenClose). Served.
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
    end;

    // A filter that leaves R3 only: the filter's value is no deciding fact (corpus PR 2179 NoRowHostCalls.al:2651 - :2813). Served.
    [Test]
    procedure Cell_ThenSetFilterR3_Reads()
    var
        H: TestPage "NB OFR Host No Row";
    begin
        Start(Mode::FirstRow);
        H.OpenView();
        H.Close();
        Log.Clear();
        H.OpenView();
        Log.Clear();
        H.Lines.Filter.SetFilter("No.", 'R3');
        CheckCall(H.Lines.NoCtl.Value(), 'R3', 'F:-=Yes;R:R3;N:1=0;');
        if not H.Lines.First() then
            Error('First answered No');
        CheckCall(H.Lines.NoCtl.Value(), 'R3', '');
    end;

    // The host's filter on Name reads nothing in the part (corpus PR 2179 NoRowHostCalls.al:2589). Served.
    [Test]
    procedure Cell_ThenHostFilterName_Keeps()
    var
        H: TestPage "NB OFR Host No Row";
    begin
        Start(Mode::FirstRow);
        H.OpenView();
        H.Close();
        Log.Clear();
        H.OpenView();
        Log.Clear();
        H.Filter.SetFilter(Name, 'H');
        CheckCall(H.Lines.NoCtl.Value(), 'R1', '');
        if not H.Lines.First() then
            Error('First answered No');
        CheckCall(H.Lines.NoCtl.Value(), 'R1', '');
    end;

    // The host's filter on No. with another text (corpus PR 2179 NoRowHostCalls.al:2620). Served.
    [Test]
    procedure Cell_ThenHostFilterOtherText_Keeps()
    var
        H: TestPage "NB OFR Host No Row";
    begin
        Start(Mode::FirstRow);
        H.OpenView();
        H.Close();
        Log.Clear();
        H.OpenView();
        Log.Clear();
        H.Filter.SetFilter("No.", 'X');
        CheckCall(H.Lines.NoCtl.Value(), 'R1', '');
        if not H.Lines.First() then
            Error('First answered No');
        CheckCall(H.Lines.NoCtl.Value(), 'R1', '');
    end;

    // The host's filter on No. cleared (corpus PR 2179 NoRowHostCalls.al:2620). Served.
    [Test]
    procedure Cell_ThenHostFilterCleared_Keeps()
    var
        H: TestPage "NB OFR Host No Row";
    begin
        Start(Mode::FirstRow);
        H.OpenView();
        H.Close();
        Log.Clear();
        H.OpenView();
        Log.Clear();
        H.Filter.SetFilter("No.", '');
        CheckCall(H.Lines.NoCtl.Value(), 'R1', '');
        if not H.Lines.First() then
            Error('First answered No');
        CheckCall(H.Lines.NoCtl.Value(), 'R1', '');
    end;

    // Next from R1 answers Yes and reads nothing (corpus PR 2179 NoRowHostCalls.al:2898). Served.
    [Test]
    procedure Cell_ThenNext_Reads()
    var
        H: TestPage "NB OFR Host No Row";
    begin
        Start(Mode::FirstRow);
        H.OpenView();
        H.Close();
        Log.Clear();
        H.OpenView();
        Log.Clear();
        if not H.Lines.Next() then
            Error('Next answered No');
        CheckCall(H.Lines.NoCtl.Value(), 'R2', '');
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

    // The host's filter on the first open of the host, then reads of the host only and Close, which reads nothing (corpus
    // PR 2179, merged as df927f4, NoRowHostCalls.al:2554 `host_no_after` ''; the first open :1887; corpus PR 2231, merged as 27139c2,
    // NoRowHostClosePartKinds.al:2062). Served.
    [Test]
    procedure Cell_FirstOpenThenHostFilter_HostReads()
    var
        H: TestPage "NB OFR Host No Row";
    begin
        Start(Mode::FirstRow);
        H.OpenView();
        H.Filter.SetFilter("No.", 'H');
        if H.HostNo.Value() <> '' then
            Error('host [%1]', H.HostNo.Value());
        H.Close();
    end;

    local procedure SwitchToFirstRow(): Integer
    begin
        Log.SetMode(Mode::FirstRow);
        exit(1);
    end;
}
