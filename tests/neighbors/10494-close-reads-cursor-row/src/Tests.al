// The cells of corpus PR 2046 (tests/al-language/testpage/CrCloseReadAfterOpen.al:22-67, codeunit 89350) on a copy of its day
// list, asserted with the values its CI measured on BC 27.5, 28.5 and 29.0: TestPage.Close() reads the row the cursor stands on
// after an open that stepped back over the rows above it, with no move and after Next, Previous and both; a list opened on its
// first row reads nothing. Then the moves the head serves beyond the cells (more Next and Previous over the rows held).
codeunit 98130 "NB10494 Probe Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Log: Codeunit "NB10494 Log";
        Walker: Codeunit "NB10494 Day Walker";

    [Test]
    procedure CR_DayList_OpensOnDayThirty_NoMove_Close()
    begin
        VerifyClose(30, '', '30|R30;');
    end;

    [Test]
    procedure CR_DayList_OpensOnDayTwentyOne_NoMove_Close()
    begin
        VerifyClose(21, '', '21|R21;');
    end;

    [Test]
    procedure CR_DayList_OpensOnDayFifteen_NoMove_Close()
    begin
        VerifyClose(15, '', '15|R15;');
    end;

    [Test]
    procedure CR_DayList_OpensOnDayOne_NoMove_Close()
    begin
        VerifyClose(1, '', '1|');
    end;

    [Test]
    procedure CR_DayList_OpensOnDayThirty_Next_Close()
    begin
        VerifyClose(30, 'N', '31|R31;');
    end;

    [Test]
    procedure CR_DayList_OpensOnDayThirty_Previous_Close()
    begin
        VerifyClose(30, 'P', '29|R29;');
    end;

    [Test]
    procedure CR_DayList_OpensOnDayThirty_NextAndPrevious_Close()
    begin
        VerifyClose(30, 'NP', '30|R30;');
    end;

    [Test]
    procedure CR_DayList_OpensOnDayOne_NextAndPrevious_Close()
    begin
        VerifyClose(1, 'NP', '1|');
    end;

    // Hops of the measured moves: each Next and Previous over the rows held reads nothing.
    [Test]
    procedure Hops_OpensOnDayThirty_TwoNext_Close()
    begin
        VerifyClose(30, 'NN', '32|R32;');
    end;

    [Test]
    procedure Hops_OpensOnDayThirty_ThreePrevious_Close()
    begin
        VerifyClose(30, 'PPP', '27|R27;');
    end;

    [Test]
    procedure Hops_OpensOnDayFifteen_Next_Close()
    begin
        VerifyClose(15, 'N', '16|R16;');
    end;

    [Test]
    procedure Hops_OpensOnDayTwentyOne_Previous_Close()
    begin
        VerifyClose(21, 'P', '20|R20;');
    end;

    local procedure VerifyClose(StartDayNo: Integer; Moves: Text; Expected: Text)
    var
        List: TestPage "NB10494 Day List";
        Observed: Text;
    begin
        Walker.SetDays(60, StartDayNo);
        List.OpenView();
        Move(List, Moves);
        Log.Take();
        Observed := List."Day No.".Value();
        List.Close();
        Observed += '|' + Log.Take();
        if Observed <> Expected then
            Error('expected %1, observed %2', Expected, Observed);
    end;

    local procedure Move(var List: TestPage "NB10494 Day List"; Moves: Text)
    var
        i: Integer;
    begin
        for i := 1 to StrLen(Moves) do
            if Moves[i] = 'N' then
                List.Next()
            else
                List.Previous();
    end;
}

// The top row held after a step back that stopped above the first row of the view: what Close reads there is not measured. Main
// read nothing; the head refuses. A codeunit of its own, so no other test runs after the refusal.
codeunit 98131 "NB10494 Top Row Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Log: Codeunit "NB10494 Log";
        Walker: Codeunit "NB10494 Day Walker";

    [Test]
    procedure OpensOnDayThirty_TwentyPrevious_Close()
    var
        List: TestPage "NB10494 Day List";
        i: Integer;
    begin
        Walker.SetDays(60, 30);
        List.OpenView();
        for i := 1 to 20 do
            List.Previous();
        Log.Take();
        List.Close();
        Error('observed: %1', Log.Take());
    end;
}

// The shapes next to the probe's that keep main's behavior. Each test fails with what it observed (`observed: ...`), so the
// neighbor check compares the observations of main and head.
codeunit 98132 "NB10494 Neighbor Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Log: Codeunit "NB10494 Log";
        Walker: Codeunit "NB10494 Day Walker";

    // The first row of the view after a step back that reached it (opened on day 15, 14 Previous).
    [Test]
    procedure OpensOnDayFifteen_FourteenPrevious_Close()
    var
        List: TestPage "NB10494 Day List";
        i: Integer;
    begin
        Walker.SetDays(60, 15);
        List.OpenView();
        for i := 1 to 14 do
            List.Previous();
        Log.Take();
        List.Close();
        Error('observed: %1', Log.Take());
    end;

    // A read-on since the open (19 Next from day 30 onto the last row held).
    [Test]
    procedure OpensOnDayThirty_NineteenNext_Close()
    var
        List: TestPage "NB10494 Day List";
        i: Integer;
    begin
        Walker.SetDays(60, 30);
        List.OpenView();
        for i := 1 to 19 do
            List.Next();
        Log.Take();
        List.Close();
        Error('observed: %1', Log.Take());
    end;

    // First since the open (it steps up to day 1).
    [Test]
    procedure OpensOnDayThirty_First_Close()
    var
        List: TestPage "NB10494 Day List";
    begin
        Walker.SetDays(60, 30);
        List.OpenView();
        List.First();
        Log.Take();
        List.Close();
        Error('observed: %1', Log.Take());
    end;

    // Another close action: OK.
    [Test]
    procedure OpensOnDayThirty_OkInvoke()
    var
        List: TestPage "NB10494 Day List";
    begin
        Walker.SetDays(60, 30);
        List.OpenView();
        Log.Take();
        List.OK().Invoke();
        Error('observed: %1', Log.Take());
    end;

    // Another route: OpenEdit.
    [Test]
    procedure EditList_OpenEdit_Close()
    var
        List: TestPage "NB10494 Day List Edit";
    begin
        Walker.SetDays(60, 30);
        List.OpenEdit();
        Log.Take();
        List.Close();
        Error('observed: %1', Log.Take());
    end;

    // Another route: the list run by Page.Run behind TestPage.Trap.
    [Test]
    procedure DayList_PageRunTrap_Close()
    var
        List: TestPage "NB10494 Day List";
    begin
        Walker.SetDays(60, 30);
        List.Trap();
        Page.Run(Page::"NB10494 Day List");
        Log.Take();
        List.Close();
        Error('observed: %1', Log.Take());
    end;

    // Close code: OnClosePage.
    [Test]
    procedure OnCloseList_Close()
    var
        List: TestPage "NB10494 Day List OnClose";
    begin
        Walker.SetDays(60, 30);
        List.OpenView();
        Log.Take();
        List.Close();
        Error('observed: %1', Log.Take());
    end;

    // Close code: OnQueryClosePage.
    [Test]
    procedure QueryList_Close()
    var
        List: TestPage "NB10494 Day List Query";
    begin
        Walker.SetDays(60, 30);
        List.OpenView();
        Log.Take();
        List.Close();
        Error('observed: %1', Log.Take());
    end;

    // A page extension's OnAfterGetRecord.
    [Test]
    procedure ExtList_Close()
    var
        List: TestPage "NB10494 Day List Ext";
    begin
        Walker.SetDays(60, 30);
        List.OpenView();
        Log.Take();
        List.Close();
        Error('observed: %1', Log.Take());
    end;

    // A subscriber of OnAfterGetRecordEvent.
    [Test]
    procedure HeardList_Close()
    var
        List: TestPage "NB10494 Day List Heard";
    begin
        Walker.SetDays(60, 30);
        List.OpenView();
        Log.Take();
        List.Close();
        Error('observed: %1', Log.Take());
    end;

    // A source that is not temporary.
    [Test]
    procedure RealList_Close()
    var
        List: TestPage "NB10494 Real Day List";
    begin
        Walker.SetDays(60, 30);
        List.OpenView();
        Log.Take();
        List.Close();
        Error('observed: %1', Log.Take());
    end;

    // An action's code ran since the open.
    [Test]
    procedure ActionList_ActionThenClose()
    var
        List: TestPage "NB10494 Day List Action";
    begin
        Walker.SetDays(60, 30);
        List.OpenView();
        Log.Take();
        List.Mark.Invoke();
        List.Close();
        Error('observed: %1', Log.Take());
    end;

    // A ListPart opened by OpenView on its own.
    [Test]
    procedure DayPart_OpenView_Close()
    var
        Part: TestPage "NB10494 Day Part";
    begin
        Walker.SetDays(60, 30);
        Part.OpenView();
        Log.Take();
        Part.Close();
        Error('observed: %1', Log.Take());
    end;

    // The part of a ListPlus host behind TestPage.Trap.
    [Test]
    procedure DayHost_Trap_Close()
    var
        HostRow: Record "NB10494 Host Row";
        Host: TestPage "NB10494 Day Host";
    begin
        Walker.SetDays(60, 30);
        HostRow.DeleteAll();
        HostRow.Code := 'A';
        HostRow.Insert();
        Host.Trap();
        Page.Run(Page::"NB10494 Day Host", HostRow);
        Log.Take();
        Host.Close();
        Error('observed: %1', Log.Take());
    end;

    // A Worksheet.
    [Test]
    procedure Worksheet_OpenView_Close()
    var
        Sheet: TestPage "NB10494 Day Worksheet";
    begin
        Walker.SetDays(60, 30);
        Sheet.OpenView();
        Log.Take();
        Sheet.Close();
        Error('observed: %1', Log.Take());
    end;

    // A list with a part of its own.
    [Test]
    procedure ListWithPart_Close()
    var
        List: TestPage "NB10494 Day List With Part";
    begin
        Walker.SetDays(60, 30);
        List.OpenView();
        Log.Take();
        List.Close();
        Error('observed: %1', Log.Take());
    end;

    // A descending view.
    [Test]
    procedure DescList_Close()
    var
        List: TestPage "NB10494 Day List Desc";
    begin
        Walker.SetDays(60, 30);
        List.OpenView();
        Log.Take();
        List.Close();
        Error('observed: %1', Log.Take());
    end;
}
