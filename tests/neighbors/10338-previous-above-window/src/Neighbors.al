// Neighbors of al-runner issue 10338: Previous on the top row a list holds after its open read stepped back from a full first
// window. Each served test asserts what Business Central 27.5, 28.5 and 29.0 answered for the same objects in the corpus probe
// of the issue (testpage/PnF06FindListMoves.al writer WD, pages/list-order/AiListOrderTests.al codeunit 78862). Logs: F, N, R of
// the walker; F:, N:, R: of the table list. A walk step is <move><answer>:<day>[<log>],

codeunit 98040 "NB10338 Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Assert: Codeunit Assert;
        Log: Codeunit "NB10338 Log";
        Walker: Codeunit "NB10338 Day Walker";
        Walks: Codeunit "NB10338 Walks";

    // Opens the day list on day StartDayNo of LastDayNo, walks Moves (N, P, F) and closes it: the walk, then 'close=' and what
    // Close read.
    local procedure ListWalk(LastDayNo: Integer; StartDayNo: Integer; Moves: Text): Text
    var
        List: TestPage "NB10338 Day List";
        Result: Text;
    begin
        Walker.SetDays(LastDayNo, StartDayNo);
        Log.Take();
        List.OpenView();
        Log.Take();
        Result := Walks.Walk(List, Moves);
        List.Close();
        exit(Result + 'close=' + Log.Take());
    end;

    // The issue's shape on the day list: Previous on day 10, the top row held, answers No, steps up and stays; Close reads day 10.
    [Test]
    procedure List_TwentyPrevious_ThenPrevious_Close()
    begin
        Assert.AreEqual(Walks.ToTheTop() + 'PNo:10[' + Walks.StepUpFromTop(10) + '],close=R10;', ListWalk(60, 30, Walks.RepeatMove('P', 21)), 'walk');
    end;

    [Test]
    procedure List_TwentyPrevious_ThenPreviousNextPrevious()
    begin
        Assert.AreEqual(Walks.ToTheTop() + 'PNo:10[' + Walks.StepUpFromTop(10) + '],PYes:9[],NYes:10[],PYes:9[],close=R9;',
            ListWalk(60, 30, Walks.RepeatMove('P', 21) + 'PNP'), 'walk');
    end;

    [Test]
    procedure List_TwentyPrevious_ThenPreviousThenFirst()
    begin
        Assert.AreEqual(Walks.ToTheTop() + 'PNo:10[' + Walks.StepUpFromTop(10) + '],FYes:1[],close=',
            ListWalk(60, 30, Walks.RepeatMove('P', 21) + 'F'), 'walk');
    end;

    [Test]
    procedure List_TwentyPrevious_ThenPreviousToDayOneAndOnceMore()
    begin
        Assert.AreEqual(Walks.ToTheTop() + 'PNo:10[' + Walks.StepUpFromTop(10) + '],' + Walks.Steps('PYes', 9, 1) + 'PNo:1[],close=',
            ListWalk(60, 30, Walks.RepeatMove('P', 31)), 'walk');
    end;

    [Test]
    procedure List_OpenOnDayTwentyTwo_PreviousOverOneRowAbove()
    begin
        Assert.AreEqual(Walks.Steps('PYes', 21, 2) + 'PNo:2[' + Walks.StepUpFromTop(2) + '],PYes:1[],close=',
            ListWalk(60, 22, Walks.RepeatMove('P', 22)), 'walk');
    end;

    [Test]
    procedure List_OpenOnDayTwentyOne_PreviousWithNoRowAbove()
    begin
        Assert.AreEqual(Walks.Steps('PYes', 20, 1) + 'PNo:1[N(-1)=0:1;],PNo:1[],close=', ListWalk(60, 21, Walks.RepeatMove('P', 22)), 'walk');
    end;

    // The step back of the open reached day 1: Previous there reads nothing.
    [Test]
    procedure List_OpenOnDayFifteen_PreviousOnTheFirstRow()
    begin
        Assert.AreEqual(Walks.Steps('PYes', 14, 1) + 'PNo:1[],PNo:1[],close=', ListWalk(60, 15, Walks.RepeatMove('P', 16)), 'walk');
    end;

    // The step-up over no row leaves the cursor on day 1: First there answers Yes and reads nothing, and Close reads nothing.
    [Test]
    procedure List_OpenOnDayTwentyOne_PreviousThenFirst()
    begin
        Assert.AreEqual(Walks.Steps('PYes', 20, 1) + 'PNo:1[N(-1)=0:1;],FYes:1[],close=', ListWalk(60, 21, Walks.RepeatMove('P', 21) + 'F'), 'walk');
    end;

    [Test]
    procedure List_OpenOnDayTwentyOne_PreviousTwiceThenFirst()
    begin
        Assert.AreEqual(Walks.Steps('PYes', 20, 1) + 'PNo:1[N(-1)=0:1;],PNo:1[],FYes:1[],close=',
            ListWalk(60, 21, Walks.RepeatMove('P', 22) + 'F'), 'walk');
    end;

    // The step back of the open reached day 1; after a read-on to day 54 and back, Previous on day 1 reads nothing, twice, and
    // Close reads day 1.
    [Test]
    procedure List_OpenOnDayFifteen_ReadOn_ThenPreviousOnTheFirstRowTwice()
    begin
        Assert.AreEqual(Walks.Steps('NYes', 16, 33) + 'NYes:34[' + Walks.ReadOnLog(34, 60) + '],' + Walks.Steps('PYes', 33, 1) +
            'PNo:1[],PNo:1[],close=R1;', ListWalk(60, 15, Walks.RepeatMove('N', 19) + Walks.RepeatMove('P', 33) + 'PP'), 'walk');
    end;

    // After a read-on the page last read day 60: Previous on day 10 reads it first, and so does First there.
    [Test]
    procedure List_ReadOn_ThenPreviousFromTheTopRowHeld()
    begin
        Assert.AreEqual(Walks.ReadOnThenBack() + 'PNo:10[R10;' + Walks.StepUpFromTop(10) + '],NYes:11[],close=R11;',
            ListWalk(60, 30, Walks.RepeatMove('N', 19) + Walks.RepeatMove('P', 39) + 'PN'), 'walk');
    end;

    [Test]
    procedure List_ReadOn_ThenFirstFromTheTopRowHeld()
    begin
        Assert.AreEqual(Walks.ReadOnThenBack() + 'FYes:1[R10;' + Walks.StepUpFromTop(10) + '],close=',
            ListWalk(60, 30, Walks.RepeatMove('N', 19) + Walks.RepeatMove('P', 39) + 'F'), 'walk');
    end;

    [Test]
    procedure List_OpenEdit_TwentyPrevious_ThenPreviousAndNext()
    var
        List: TestPage "NB10338 Day List";
        Result: Text;
    begin
        Walker.SetDays(60, 30);
        Log.Take();
        List.OpenEdit();
        Log.Take();
        Result := Walks.Walk(List, Walks.RepeatMove('P', 21) + 'N');
        List.Close();
        Assert.AreEqual(Walks.ToTheTop() + 'PNo:10[' + Walks.StepUpFromTop(10) + '],NYes:11[],close=R11;', Result + 'close=' + Log.Take(), 'walk');
    end;

    [Test]
    procedure Desc_TwentyPrevious_ThenPreviousAndNext()
    var
        List: TestPage "NB10338 Day List Desc";
        Result: Text;
        i: Integer;
    begin
        Walker.SetDays(60, 30);
        List.OpenView();
        Log.Take();
        for i := 1 to 20 do
            List.Previous();
        Log.Take();
        Result := Format(List.Previous()) + ':' + List."Day No.".Value() + '[' + Log.Take() + '],';
        Result += Format(List.Next()) + ':' + List."Day No.".Value() + '[' + Log.Take() + '],';
        List.Close();
        Assert.AreEqual('No:10[' + Walks.StepUpFromTop(10) + '],Yes:11[],close=R11;', Result + 'close=' + Log.Take(), 'walk');
    end;

    [Test]
    procedure Part_Trap_TwentyPrevious_ThenPrevious_Close()
    begin
        Assert.AreEqual(Walks.ToTheTop() + 'PNo:10[' + Walks.StepUpFromTop(10) + '],close=R10;', Walks.PartWalk(Walks.RepeatMove('P', 21)), 'walk');
    end;

    [Test]
    procedure Part_Trap_TwentyPrevious_ThenPreviousNextPrevious()
    begin
        Assert.AreEqual(Walks.ToTheTop() + 'PNo:10[' + Walks.StepUpFromTop(10) + '],PYes:9[],NYes:10[],PYes:9[],close=R9;',
            Walks.PartWalk(Walks.RepeatMove('P', 21) + 'PNP'), 'walk');
    end;

    // The issue's route: a list of a table's rows by a Page variable's SetRecord and Run behind TestPage.Trap.
    [Test]
    procedure Table_PageVarTrap_TwentyPrevious_ThenPrevious_Close()
    var
        Item: Record "NB10338 Item";
        ListPage: Page "NB10338 Item List";
        P: TestPage "NB10338 Item List";
        Result: Text;
    begin
        Log.Seed(60);
        Item.Get('R1030');
        ListPage.SetRecord(Item);
        P.Trap();
        ListPage.Run();
        Result := Walks.TableWalk(P, Walks.RepeatMove('P', 21));
        P.Close();
        Assert.AreEqual(Walks.TableToTheTop() + 'PNo:R1010[' + Walks.TableStepUp() + '],close=R:R1010', Result + 'close=' + Log.Dump(), 'walk');
    end;
}

codeunit 98041 "NB10338 Handler Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Assert: Codeunit Assert;
        Log: Codeunit "NB10338 Log";
        Walker: Codeunit "NB10338 Day Walker";
        Walks: Codeunit "NB10338 Walks";
        Seen: Text;

    [Test]
    [HandlerFunctions('PreviousHandler')]
    procedure Part_RunModal_TwentyPrevious_ThenPreviousNextPrevious()
    var
        HostRow: Record "NB10338 Day Host";
    begin
        Walker.SetDays(60, 30);
        HostRow.DeleteAll();
        HostRow.Code := 'A';
        HostRow.Insert();
        HostRow.Code := 'B';
        HostRow.Insert();
        Seen := '';
        HostRow.SetRange(Code, 'A');
        Page.RunModal(Page::"NB10338 Day Host", HostRow);
        Assert.AreEqual(Walks.ToTheTop() + 'PNo:10[' + Walks.StepUpFromTop(10) + '],PYes:9[],NYes:10[],PYes:9[],close=R9;',
            Seen + 'close=' + Log.Take(), 'walk');
    end;

    [ModalPageHandler]
    procedure PreviousHandler(var Host: TestPage "NB10338 Day Host")
    var
        Moves: Text;
        Moved: Boolean;
        i: Integer;
    begin
        Log.Take();
        Moves := Walks.RepeatMove('P', 21) + 'PNP';
        for i := 1 to StrLen(Moves) do begin
            if Moves[i] = 'N' then
                Moved := Host.Lines.Next()
            else
                Moved := Host.Lines.Previous();
            Seen += Format(Moves[i]) + Format(Moved) + ':' + Host.Lines."Day No.".Value() + '[' + Log.Take() + '],';
        end;
        Host.OK().Invoke();
    end;

    [Test]
    [HandlerFunctions('TablePreviousHandler')]
    procedure Table_PageRun_TwentyPrevious_ThenPreviousNextPrevious()
    var
        Item: Record "NB10338 Item";
    begin
        Log.Seed(60);
        Item.Get('R1030');
        Page.Run(Page::"NB10338 Item List", Item);
        Assert.AreEqual(Walks.TableToTheTop() + 'PNo:R1010[' + Walks.TableStepUp() + '],PYes:R1009[],NYes:R1010[],PYes:R1009[],close=R:R1009',
            Seen + 'close=' + Log.Dump(), 'walk');
    end;

    [PageHandler]
    procedure TablePreviousHandler(var P: TestPage "NB10338 Item List")
    begin
        Seen := Walks.TableWalk(P, Walks.RepeatMove('P', 21) + 'PNP');
    end;
}

// The shapes the head refuses after the step-up (not measured), apart from the tests it serves. Main refuses each at the
// Previous on the top row held.
codeunit 98042 "NB10338 Refused Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Log: Codeunit "NB10338 Log";
        Walker: Codeunit "NB10338 Day Walker";
        Walks: Codeunit "NB10338 Walks";

    local procedure Walk(Moves: Text)
    var
        List: TestPage "NB10338 Day List";
    begin
        Walker.SetDays(60, 30);
        List.OpenView();
        Walks.Walk(List, Moves);
        List.Close();
    end;

    [Test]
    procedure List_AfterTheStepUp_NextOntoTheLastRowHeld()
    begin
        Walk(Walks.RepeatMove('P', 21) + Walks.RepeatMove('N', 39));
    end;

    [Test]
    procedure List_AfterTheStepUp_Last()
    var
        List: TestPage "NB10338 Day List";
    begin
        Walker.SetDays(60, 30);
        List.OpenView();
        Walks.Walk(List, Walks.RepeatMove('P', 21));
        List.Last();
    end;

    [Test]
    procedure List_AfterTheStepUp_PreviousThenFirst()
    begin
        Walk(Walks.RepeatMove('P', 22) + 'F');
    end;

    // On day 1 after a read-on, only Previous is measured.
    [Test]
    procedure List_OpenOnDayFifteen_ReadOn_PreviousOnTheFirstRow_ThenNext()
    var
        List: TestPage "NB10338 Day List";
    begin
        Walker.SetDays(60, 15);
        List.OpenView();
        Walks.Walk(List, Walks.RepeatMove('N', 19) + Walks.RepeatMove('P', 34) + 'N');
        List.Close();
    end;

    // The host moves to another row after the part's step-up; its OnAfterGetRecord refills the part, which reads its rows again.
    [Test]
    procedure Part_AfterTheStepUp_HostMoves_ThenClose()
    var
        HostRow: Record "NB10338 Day Host";
        Host: TestPage "NB10338 Day Host";
        i: Integer;
    begin
        Walker.SetDays(60, 30);
        HostRow.DeleteAll();
        HostRow.Code := 'A';
        HostRow.Insert();
        HostRow.Code := 'B';
        HostRow.Insert();
        Host.Trap();
        Page.Run(Page::"NB10338 Day Host", HostRow);
        for i := 1 to 21 do
            Host.Lines.Previous();
        Host.Previous();
        Host.Close();
        Log.Take();
    end;

    // A page with OnClosePage: where the Close read falls among its close code is not measured.
    [Test]
    procedure ListClosing_TwentyPrevious_ThenPrevious()
    var
        List: TestPage "NB10338 Day List Closing";
        i: Integer;
    begin
        Walker.SetDays(60, 30);
        List.OpenView();
        for i := 1 to 21 do
            List.Previous();
        List.Close();
        Log.Take();
    end;
}

codeunit 98045 "NB10338 Walks"
{
    var
        Log: Codeunit "NB10338 Log";
        Walker: Codeunit "NB10338 Day Walker";

    // Each move of Moves (N: Next, P: Previous, F: First) as <move><answer>:<day>[<log>],
    procedure Walk(var List: TestPage "NB10338 Day List"; Moves: Text) Result: Text
    var
        Moved: Boolean;
        i: Integer;
    begin
        for i := 1 to StrLen(Moves) do begin
            case Moves[i] of
                'N':
                    Moved := List.Next();
                'P':
                    Moved := List.Previous();
                'F':
                    Moved := List.First();
            end;
            Result += Format(Moves[i]) + Format(Moved) + ':' + List."Day No.".Value() + '[' + Log.Take() + '],';
        end;
    end;

    // The part of the host behind Trap (row A of two) over days 1 to 60, opened on day 30: each move of Moves (N, P) as Walk,
    // then 'close=' and what the host's Close read.
    procedure PartWalk(Moves: Text) Result: Text
    var
        HostRow: Record "NB10338 Day Host";
        Host: TestPage "NB10338 Day Host";
        Moved: Boolean;
        i: Integer;
    begin
        Walker.SetDays(60, 30);
        HostRow.DeleteAll();
        HostRow.Code := 'A';
        HostRow.Insert();
        HostRow.Code := 'B';
        HostRow.Insert();
        HostRow.SetRange(Code, 'A');
        Host.Trap();
        Page.Run(Page::"NB10338 Day Host", HostRow);
        Log.Take();
        for i := 1 to StrLen(Moves) do begin
            if Moves[i] = 'N' then
                Moved := Host.Lines.Next()
            else
                Moved := Host.Lines.Previous();
            Result += Format(Moves[i]) + Format(Moved) + ':' + Host.Lines."Day No.".Value() + '[' + Log.Take() + '],';
        end;
        Host.Close();
        Result += 'close=' + Log.Take();
    end;

    // Each move of Moves (N, P) on the table list as <move><answer>:<row>[<log>],
    procedure TableWalk(var P: TestPage "NB10338 Item List"; Moves: Text) Result: Text
    var
        Moved: Boolean;
        i: Integer;
    begin
        Log.Dump();
        for i := 1 to StrLen(Moves) do begin
            if Moves[i] = 'N' then
                Moved := P.Next()
            else
                Moved := P.Previous();
            Result += Format(Moves[i]) + Format(Moved) + ':' + P.NoCtl.Value() + '[' + Log.Dump() + '],';
        end;
    end;

    // The 20 Previous from day 30 to day 10, the top row held.
    procedure ToTheTop(): Text
    begin
        exit(Steps('PYes', 29, 10));
    end;

    // The 20 Previous from R1030 to R1010 on the table list.
    procedure TableToTheTop() Result: Text
    var
        No: Integer;
    begin
        for No := 1029 downto 1010 do
            Result += 'PYes:R' + Format(No, 0, 9) + '[],';
    end;

    // The step-up from R1010 on the table list: OnNextRecord(-1) and the read of each row to R1001, then the 0 answer.
    procedure TableStepUp() Result: Text
    var
        No: Integer;
    begin
        for No := 1009 downto 1001 do
            Result += 'N:-1=-1;R:R' + Format(No, 0, 9) + ';';
        Result += 'N:-1=0';
    end;

    // 19 Next from day 30 (the Next onto day 49 reads on to day 60), then 39 Previous back to day 10, each reading nothing.
    procedure ReadOnThenBack(): Text
    begin
        exit(Steps('NYes', 31, 48) + 'NYes:49[' + ReadOnLog(49, 60) + '],' + Steps('PYes', 48, 10));
    end;

    procedure StepUpFromTop(TopHeld: Integer) Result: Text
    var
        Day: Integer;
    begin
        for Day := TopHeld - 1 downto 1 do
            Result += 'N(-1)=-1:' + Format(Day) + ';R' + Format(Day) + ';';
        Result += 'N(-1)=0:1;';
    end;

    procedure ReadOnLog(LastHeld: Integer; LastDayNo: Integer) Result: Text
    var
        Day: Integer;
        LastRead: Integer;
    begin
        Result := 'R' + Format(LastHeld - 1) + ';R' + Format(LastHeld) + ';';
        LastRead := LastHeld + 20;
        if LastDayNo < LastRead then
            LastRead := LastDayNo;
        for Day := LastHeld + 1 to LastRead do
            Result += 'N(1)=1:' + Format(Day) + ';R' + Format(Day) + ';';
        if LastDayNo < LastHeld + 20 then
            Result += 'N(1)=0:' + Format(LastDayNo) + ';';
    end;

    procedure Steps(Move: Text; FromDay: Integer; ToDay: Integer) Result: Text
    var
        Day: Integer;
    begin
        if FromDay <= ToDay then begin
            for Day := FromDay to ToDay do
                Result += Move + ':' + Format(Day) + '[],';
        end else
            for Day := FromDay downto ToDay do
                Result += Move + ':' + Format(Day) + '[],';
    end;

    procedure RepeatMove(Move: Text; Count: Integer) Result: Text
    var
        i: Integer;
    begin
        for i := 1 to Count do
            Result += Move;
    end;
}
