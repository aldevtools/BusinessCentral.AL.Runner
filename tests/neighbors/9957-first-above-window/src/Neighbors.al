// Neighbors of al-runner issue 9957. Each test asserts what Business Central 29.0 answered for the same objects in corpus PRs 1823 and 1899
// (or its measurement runs); a test whose shape BC was not asked about only makes its moves. Logs: F, N, R of the walker; F:, N:,
// R:, C: of the table list.

codeunit 97980 "NB9957 Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Assert: Codeunit Assert;
        Log: Codeunit "NB9957 Log";
        Walker: Codeunit "NB9957 Day Walker";

    local procedure OpenList(var List: TestPage "NB9957 Day List"; LastDayNo: Integer; StartDayNo: Integer)
    begin
        Walker.SetDays(LastDayNo, StartDayNo);
        Log.Take();
        List.OpenView();
        Log.Take();
    end;

    local procedure StepUp(StandsOn: Integer; TopHeld: Integer): Text
    begin
        exit('R' + Format(StandsOn) + ';R' + Format(TopHeld) + ';' + StepUpFromTop(TopHeld));
    end;

    local procedure StepUpFromTop(TopHeld: Integer): Text
    var
        Day: Integer;
        Result: Text;
    begin
        for Day := TopHeld - 1 downto 1 do
            Result += 'N(-1)=-1:' + Format(Day) + ';R' + Format(Day) + ';';
        exit(Result + 'N(-1)=0:1;');
    end;

    // The Next onto day 49, the last row held after an open on day 30: the row above it and that row again, then the rows below up
    // to day LastRead, and OnNextRecord(1) = 0 when that is the last day of the view.
    local procedure ReadOn(LastRead: Integer; AtTheEnd: Boolean): Text
    var
        Day: Integer;
        Result: Text;
    begin
        Result := 'R48;R49;';
        for Day := 50 to LastRead do
            Result += 'N(1)=1:' + Format(Day) + ';R' + Format(Day) + ';';
        if AtTheEnd then
            Result += 'N(1)=0:' + Format(LastRead) + ';';
        exit(Result);
    end;

    // With OnAfterGetCurrRecord the open read takes another path; First from it is not measured. First in the codeunit, so no
    // refused test runs before it on either binary.
    [Test]
    procedure TableCurr_PageVarTrap_First()
    var
        Item: Record "NB9957 Item";
        ListPage: Page "NB9957 Item List Curr";
        P: TestPage "NB9957 Item List Curr";
    begin
        Log.Seed(60);
        Item.Get('R1030');
        ListPage.SetRecord(Item);
        P.Trap();
        ListPage.Run();
        P.First();
        P.Close();
    end;

    // The open read stops after 20 rows above (corpus AiListOrderTests.al:1197 PageRun_RecordOnThirtiethOfSixty_Nav for a table).
    [Test]
    procedure List_OpenOnDayThirty_StepsBackTwentyRows()
    var
        List: TestPage "NB9957 Day List";
    begin
        Walker.SetDays(60, 30);
        Log.Take();
        List.OpenView();
        Assert.AreEqual('30|F(=><)=Y:30;R30;N(1)=1:31;R31;N(1)=1:32;R32;N(1)=1:33;R33;N(1)=1:34;R34;N(1)=1:35;R35;N(1)=1:36;R36;N(1)=1:37;R37;N(1)=1:38;R38;N(1)=1:39;R39;N(1)=1:40;R40;N(1)=1:41;R41;N(1)=1:42;R42;N(1)=1:43;R43;N(1)=1:44;R44;N(1)=1:45;R45;N(1)=1:46;R46;N(1)=1:47;R47;N(1)=1:48;R48;N(1)=1:49;R49;R30;N(-1)=-1:29;R29;N(-1)=-1:28;R28;N(-1)=-1:27;R27;N(-1)=-1:26;R26;N(-1)=-1:25;R25;N(-1)=-1:24;R24;N(-1)=-1:23;R23;N(-1)=-1:22;R22;N(-1)=-1:21;R21;N(-1)=-1:20;R20;N(-1)=-1:19;R19;N(-1)=-1:18;R18;N(-1)=-1:17;R17;N(-1)=-1:16;R16;N(-1)=-1:15;R15;N(-1)=-1:14;R14;N(-1)=-1:13;R13;N(-1)=-1:12;R12;N(-1)=-1:11;R11;N(-1)=-1:10;R10;', List."Day No.".Value() + '|' + Log.Take(), 'open');
        List.Close();
    end;

    [Test]
    procedure List_OpenOnDayThirty_First()
    var
        List: TestPage "NB9957 Day List";
    begin
        OpenList(List, 60, 30);
        Assert.IsTrue(List.First(), 'first');
        Assert.AreEqual('1|' + StepUp(30, 10), List."Day No.".Value() + '|' + Log.Take(), 'first');
        List.Close();
        Assert.AreEqual('', Log.Take(), 'close');
    end;

    [Test]
    procedure List_NextThenFirst()
    var
        List: TestPage "NB9957 Day List";
    begin
        OpenList(List, 60, 30);
        Assert.IsTrue(List.Next(), 'next');
        Assert.AreEqual('31|', List."Day No.".Value() + '|' + Log.Take(), 'next');
        Assert.IsTrue(List.First(), 'first');
        Assert.AreEqual('1|' + StepUp(31, 10), List."Day No.".Value() + '|' + Log.Take(), 'first');
        List.Close();
    end;

    [Test]
    procedure List_PreviousThenFirst()
    var
        List: TestPage "NB9957 Day List";
    begin
        OpenList(List, 60, 30);
        Assert.IsTrue(List.Previous(), 'previous');
        Assert.AreEqual('29|', List."Day No.".Value() + '|' + Log.Take(), 'previous');
        Assert.IsTrue(List.First(), 'first');
        Assert.AreEqual('1|' + StepUp(29, 10), List."Day No.".Value() + '|' + Log.Take(), 'first');
        List.Close();
    end;

    [Test]
    procedure List_OpenOnDaySixtyOfHundred_First()
    var
        List: TestPage "NB9957 Day List";
    begin
        OpenList(List, 100, 60);
        Assert.IsTrue(List.First(), 'first');
        Assert.AreEqual('1|' + StepUp(60, 40), List."Day No.".Value() + '|' + Log.Take(), 'first');
        List.Close();
    end;

    [Test]
    procedure List_OpenOnDay600OfThousand_First()
    var
        List: TestPage "NB9957 Day List";
    begin
        OpenList(List, 1000, 600);
        Assert.IsTrue(List.First(), 'first');
        Assert.AreEqual('1|' + StepUp(600, 580), List."Day No.".Value() + '|' + Log.Take(), 'first');
        List.Close();
    end;

    // Every length of the step-up (corpus PR 1899 WD_DayList_OpensOnDayTwentyTwo_First_OneRowAboveTheTopRowHeld; longer than the
    // 579 rows of WD_DayList_OpensOnDay600OfThousand_First_StepsUp579Rows: a local run walked 9,979 rows the same way).
    [Test]
    procedure List_OpenOnDayTwentyTwo_First()
    var
        List: TestPage "NB9957 Day List";
    begin
        OpenList(List, 60, 22);
        Assert.IsTrue(List.First(), 'first');
        Assert.AreEqual('1|' + StepUp(22, 2), List."Day No.".Value() + '|' + Log.Take(), 'first');
        List.Close();
    end;

    [Test]
    procedure List_OpenOnDay601Of1001_First()
    var
        List: TestPage "NB9957 Day List";
    begin
        OpenList(List, 1001, 601);
        Assert.IsTrue(List.First(), 'first');
        Assert.AreEqual('1|' + StepUp(601, 581), List."Day No.".Value() + '|' + Log.Take(), 'first');
        List.Close();
    end;

    // The cursor on the top row held (20 Previous from day 30): First steps up at once; on the row below it (19 Previous) it
    // reads as elsewhere (corpus PR 1899 WD_DayList_TwentyPreviousThenFirst_FromTheTopRowHeld,
    // WD_DayList_NineteenPreviousThenFirst_FromTheRowBelowTheTopRowHeld).
    [Test]
    procedure List_TwentyPreviousThenFirst()
    var
        List: TestPage "NB9957 Day List";
        i: Integer;
    begin
        OpenList(List, 60, 30);
        for i := 1 to 20 do
            List.Previous();
        Assert.AreEqual('10|', List."Day No.".Value() + '|' + Log.Take(), 'on the top row held');
        Assert.IsTrue(List.First(), 'first');
        Assert.AreEqual('1|' + StepUpFromTop(10), List."Day No.".Value() + '|' + Log.Take(), 'first');
        List.Close();
        Assert.AreEqual('', Log.Take(), 'close');
    end;

    [Test]
    procedure List_NineteenPreviousThenFirst()
    var
        List: TestPage "NB9957 Day List";
        i: Integer;
    begin
        OpenList(List, 60, 30);
        for i := 1 to 19 do
            List.Previous();
        Assert.IsTrue(List.First(), 'first');
        Assert.AreEqual('1|' + StepUp(11, 10), List."Day No.".Value() + '|' + Log.Take(), 'first');
        List.Close();
    end;

    // Next onto the last row held (day 49) reads on, to the end of the view or for 20 rows; First from there reads as elsewhere
    // (corpus PR 1899 WD_DayList_OpensOnDayThirtyOfSixty_NextStepByStep, _OfHundred_NextStepByStep,
    // WD_DayList_NineteenNextThenFirst_FromTheLastRowHeld). Close then reads the cursor row on BC, not modeled: not asserted.
    [Test]
    procedure List_NextOntoTheLastRowHeld_ReadsOn()
    var
        List: TestPage "NB9957 Day List";
        i: Integer;
    begin
        OpenList(List, 100, 30);
        for i := 1 to 18 do
            List.Next();
        Assert.AreEqual('48|', List."Day No.".Value() + '|' + Log.Take(), 'over the rows held');
        Assert.IsTrue(List.Next(), 'next');
        Assert.AreEqual('49|' + ReadOn(69, false), List."Day No.".Value() + '|' + Log.Take(), 'onto the last row held');
        Assert.IsTrue(List.Next(), 'next');
        Assert.AreEqual('50|', List."Day No.".Value() + '|' + Log.Take(), 'below');
        List.Close();
    end;

    [Test]
    procedure List_NineteenNextThenFirst()
    var
        List: TestPage "NB9957 Day List";
        i: Integer;
    begin
        OpenList(List, 60, 30);
        for i := 1 to 19 do
            List.Next();
        Assert.AreEqual('49|' + ReadOn(60, true), List."Day No.".Value() + '|' + Log.Take(), 'onto the last row held');
        Assert.IsTrue(List.First(), 'first');
        Assert.AreEqual('1|' + StepUp(49, 10), List."Day No.".Value() + '|' + Log.Take(), 'first');
        List.Close();
        Assert.AreEqual('', Log.Take(), 'close');
    end;

    [Test]
    procedure Part_Trap_First()
    var
        HostRow: Record "NB9957 Day Host";
        Host: TestPage "NB9957 Day Host";
    begin
        Walker.SetDays(60, 30);
        HostRow.DeleteAll();
        HostRow.Code := 'A';
        HostRow.Insert();
        HostRow.Code := 'B';
        HostRow.Insert();
        HostRow.SetRange(Code, 'A');
        Host.Trap();
        Page.Run(Page::"NB9957 Day Host", HostRow);
        Log.Take();
        Assert.IsTrue(Host.Lines.First(), 'first');
        Assert.AreEqual('1|' + StepUp(30, 10), Host.Lines."Day No.".Value() + '|' + Log.Take(), 'first');
        Host.Close();
        Assert.AreEqual('', Log.Take(), 'close');
    end;

    // The table list on R1030 of 60, a Page variable's SetRecord and Run behind Trap (the issue's repro route).
    [Test]
    procedure Table_PageVarTrap_First()
    var
        Item: Record "NB9957 Item";
        ListPage: Page "NB9957 Item List";
        P: TestPage "NB9957 Item List";
    begin
        Log.Seed(60);
        Item.Get('R1030');
        ListPage.SetRecord(Item);
        P.Trap();
        ListPage.Run();
        Log.Dump();
        Assert.IsTrue(P.First(), 'first');
        Assert.AreEqual('R:R1030;R:R1010;N:-1=-1;R:R1009;N:-1=-1;R:R1008;N:-1=-1;R:R1007;N:-1=-1;R:R1006;N:-1=-1;R:R1005;N:-1=-1;R:R1004;N:-1=-1;R:R1003;N:-1=-1;R:R1002;N:-1=-1;R:R1001;N:-1=0', Log.Dump(), 'first');
        Assert.AreEqual('R1001', P.NoCtl.Value(), 'current');
        P.Close();
        Assert.AreEqual('', Log.Dump(), 'close');
    end;
}
codeunit 97981 "NB9957 Handler Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Assert: Codeunit Assert;
        Log: Codeunit "NB9957 Log";
        Walker: Codeunit "NB9957 Day Walker";
        Seen: Text;

    local procedure RunHost(): Text
    var
        HostRow: Record "NB9957 Day Host";
    begin
        Walker.SetDays(60, 30);
        HostRow.DeleteAll();
        HostRow.Code := 'A';
        HostRow.Insert();
        HostRow.Code := 'B';
        HostRow.Insert();
        Seen := '';
        Log.Take();
        HostRow.SetRange(Code, 'A');
        Page.RunModal(Page::"NB9957 Day Host", HostRow);
        exit(Log.Take());
    end;

    [Test]
    [HandlerFunctions('OpenHandler')]
    procedure Part_RunModal_OpenOnDayThirty_StepsBackTwentyRows()
    begin
        RunHost();
        Assert.AreEqual('30|U(A):0;F(=><)=Y:30;R30;N(1)=1:31;R31;N(1)=1:32;R32;N(1)=1:33;R33;N(1)=1:34;R34;N(1)=1:35;R35;N(1)=1:36;R36;N(1)=1:37;R37;N(1)=1:38;R38;N(1)=1:39;R39;N(1)=1:40;R40;N(1)=1:41;R41;N(1)=1:42;R42;N(1)=1:43;R43;N(1)=1:44;R44;N(1)=1:45;R45;N(1)=1:46;R46;N(1)=1:47;R47;N(1)=1:48;R48;N(1)=1:49;R49;R30;N(-1)=-1:29;R29;N(-1)=-1:28;R28;N(-1)=-1:27;R27;N(-1)=-1:26;R26;N(-1)=-1:25;R25;N(-1)=-1:24;R24;N(-1)=-1:23;R23;N(-1)=-1:22;R22;N(-1)=-1:21;R21;N(-1)=-1:20;R20;N(-1)=-1:19;R19;N(-1)=-1:18;R18;N(-1)=-1:17;R17;N(-1)=-1:16;R16;N(-1)=-1:15;R15;N(-1)=-1:14;R14;N(-1)=-1:13;R13;N(-1)=-1:12;R12;N(-1)=-1:11;R11;N(-1)=-1:10;R10;', Seen, 'open');
    end;

    // BC reads the row the part stands on when the host closes (corpus PR 1823
    // WD_DayHost_RunModal_PartOpen_CloseReadsTheRowItStandsOn); not modeled, on main or on the head.
    [Test]
    [HandlerFunctions('OpenHandler')]
    procedure Part_RunModal_Open_CloseReadsTheRowItStandsOn()
    begin
        Assert.AreEqual('R30;', RunHost(), 'after');
    end;

    [Test]
    [HandlerFunctions('FirstHandler')]
    procedure Part_RunModal_First()
    begin
        Assert.AreEqual('', RunHost(), 'after');
        Assert.AreEqual('Yes|1|R30;R10;N(-1)=-1:9;R9;N(-1)=-1:8;R8;N(-1)=-1:7;R7;N(-1)=-1:6;R6;N(-1)=-1:5;R5;N(-1)=-1:4;R4;N(-1)=-1:3;R3;N(-1)=-1:2;R2;N(-1)=-1:1;R1;N(-1)=0:1;', Seen, 'first');
    end;

    [ModalPageHandler]
    procedure OpenHandler(var Host: TestPage "NB9957 Day Host")
    begin
        Seen := Host.Lines."Day No.".Value() + '|' + Log.Take();
        Host.OK().Invoke();
    end;

    [ModalPageHandler]
    procedure FirstHandler(var Host: TestPage "NB9957 Day Host")
    begin
        Log.Take();
        Seen := Format(Host.Lines.First()) + '|' + Host.Lines."Day No.".Value() + '|' + Log.Take();
        Host.OK().Invoke();
    end;

    [Test]
    [HandlerFunctions('TableFirstHandler')]
    procedure Table_PageRun_First()
    var
        Item: Record "NB9957 Item";
    begin
        Log.Seed(60);
        Item.Get('R1030');
        Page.Run(Page::"NB9957 Item List", Item);
        Assert.AreEqual('Yes|R:R1030;R:R1010;N:-1=-1;R:R1009;N:-1=-1;R:R1008;N:-1=-1;R:R1007;N:-1=-1;R:R1006;N:-1=-1;R:R1005;N:-1=-1;R:R1004;N:-1=-1;R:R1003;N:-1=-1;R:R1002;N:-1=-1;R:R1001;N:-1=0|R1001', Seen, 'first');
        Assert.AreEqual('', Log.Dump(), 'after');
    end;

    [PageHandler]
    procedure TableFirstHandler(var P: TestPage "NB9957 Item List")
    begin
        Log.Dump();
        Seen := Format(P.First()) + '|' + Log.Dump();
        Seen += '|' + P.NoCtl.Value();
    end;
}

// The shapes the head refuses, apart from the tests it serves: a test that runs after a refused one carries
// ran-after-refused-step. The first test is refused with the same reason on both binaries.
codeunit 97982 "NB9957 Refused Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Assert: Codeunit Assert;
        Log: Codeunit "NB9957 Log";
        Walker: Codeunit "NB9957 Day Walker";

    local procedure OpenList(var List: TestPage "NB9957 Day List"; LastDayNo: Integer; StartDayNo: Integer)
    begin
        Walker.SetDays(LastDayNo, StartDayNo);
        Log.Take();
        List.OpenView();
        Log.Take();
    end;

    // The step back reached the first row of the view (9 rows above, testpage/PnF06FindListMoves.al:1947): First is not measured.
    [Test]
    procedure List_OpenOnDayTenOfForty_First()
    var
        List: TestPage "NB9957 Day List";
    begin
        OpenList(List, 40, 10);
        List.First();
        List.Close();
    end;

    // No row above the top row held (opened on day 21 of 60): First reads as elsewhere, but Close then reads the cursor row
    // (corpus PR 1899 WD_DayList_OpensOnDayTwentyOne_First_NoRowAboveTheTopRowHeld `close` = `R1;`), which is not modeled.
    [Test]
    procedure List_OpenOnDayTwentyOne_First()
    var
        List: TestPage "NB9957 Day List";
    begin
        OpenList(List, 60, 21);
        List.First();
        List.Close();
    end;

    // After Next read on below the rows held: Previous and a second read-on are not measured.
    [Test]
    procedure List_NineteenNextThenPrevious()
    var
        List: TestPage "NB9957 Day List";
        i: Integer;
    begin
        OpenList(List, 60, 30);
        for i := 1 to 19 do
            List.Next();
        List.Previous();
        List.Close();
    end;

    [Test]
    procedure List_ThirtyNext()
    var
        List: TestPage "NB9957 Day List";
        i: Integer;
    begin
        OpenList(List, 60, 30);
        for i := 1 to 30 do
            List.Next();
        List.Close();
    end;

    // The read-on of a part is not measured.
    [Test]
    procedure Part_Trap_NineteenNext()
    var
        HostRow: Record "NB9957 Day Host";
        Host: TestPage "NB9957 Day Host";
        i: Integer;
    begin
        Walker.SetDays(60, 30);
        HostRow.DeleteAll();
        HostRow.Code := 'A';
        HostRow.Insert();
        HostRow.SetRange(Code, 'A');
        Host.Trap();
        Page.Run(Page::"NB9957 Day Host", HostRow);
        for i := 1 to 19 do
            Host.Lines.Next();
        Host.Close();
    end;

    // Moves after First: Next reads nothing on BC, but Close then reads the cursor row (not modeled).
    [Test]
    procedure List_FirstThenNext()
    var
        List: TestPage "NB9957 Day List";
    begin
        OpenList(List, 60, 30);
        List.First();
        List.Next();
        Log.Take();
        List.Close();
        Assert.AreEqual('R2;', Log.Take(), 'close');
    end;

    [Test]
    procedure List_FirstThenPrevious()
    var
        List: TestPage "NB9957 Day List";
    begin
        OpenList(List, 60, 30);
        List.First();
        List.Previous();
        List.Close();
    end;

    [Test]
    procedure List_FirstThenFirst()
    var
        List: TestPage "NB9957 Day List";
    begin
        OpenList(List, 60, 30);
        List.First();
        List.First();
        List.Close();
    end;

    [Test]
    procedure List_FirstThenLast()
    var
        List: TestPage "NB9957 Day List";
    begin
        OpenList(List, 60, 30);
        List.First();
        List.Last();
        List.Close();
    end;

    // al-runner issue 9500: Last and GoToRecord from the open stay refused.
    [Test]
    procedure List_Last()
    var
        List: TestPage "NB9957 Day List";
    begin
        OpenList(List, 60, 30);
        List.Last();
        List.Close();
    end;

    [Test]
    procedure List_GoToRecord()
    var
        Row: Record "NB9957 Day Row" temporary;
        List: TestPage "NB9957 Day List";
    begin
        OpenList(List, 60, 30);
        Row.Day := 20300102D;
        List.GoToRecord(Row);
        List.Close();
    end;
}
