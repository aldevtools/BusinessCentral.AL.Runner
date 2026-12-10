// After the refill of the part whose page extension adds OnAfterGetRecord, on the host opened on row A of two: each test
// returns, as the error text of the test, the day the part shows and the log of the SetValue, then of the host's move and of
// the close.
codeunit 51531 "NBX Host Moves"
{
    Subtype = Test;

    var
        Log: Codeunit "NBX Log";
        Walker: Codeunit "NBX Walker";
        Seen: Text;

    local procedure Seed() HostRow: Record "NBX Host Row"
    begin
        HostRow.DeleteAll();
        HostRow.Code := 'A';
        HostRow.Insert();
        HostRow.Code := 'B';
        HostRow.Insert();
        HostRow.Get('A');
        Walker.SetLastDay(60);
        Log.Take();
    end;

    local procedure SetAndMove(var Host: TestPage "NBX Host"; LastDayAtSet: Integer; Move: Text)
    begin
        SetAndMoveFrom(Host, LastDayAtSet, Move, 0);
    end;

    // AtMove: from the move on, the last day the walker serves (above 0) or no row at all (-1).
    local procedure SetAndMoveFrom(var Host: TestPage "NBX Host"; LastDayAtSet: Integer; Move: Text; AtMove: Integer)
    var
        Moved: Boolean;
    begin
        Log.Take();
        if LastDayAtSet <> 0 then
            Walker.SetLastDay(LastDayAtSet);
        Host.RefillKind.SetValue(0);
        Seen := Host.Lines."Day No.".Value() + '|' + Log.Take();
        if AtMove > 0 then
            Walker.SetLastDay(AtMove);
        if AtMove < 0 then
            Walker.SetGone(true);
        case Move of
            'Next':
                Moved := Host.Next();
            'Last':
                Moved := Host.Last();
        end;
        if Move <> '' then
            Seen += ' ' + Move + Format(Moved) + ':' + Host.Lines."Day No.".Value() + '[' + Log.Take() + ']';
        Host.Close();
        Seen += ' close=' + Log.Take();
        Walker.SetLastDay(0);
        Error('%1', Seen);
    end;

    // The walker serves days 1 to 29 from the SetValue on: OnFindRecord('=>') from day 30 finds nothing, '=><' finds day 29
    // (probe PR 2064 WD_DayReadHost_OpenEdit_Refill_FindForwardFindsNothing_Close). Head reads back from it.
    [Test]
    procedure FindForwardNothing_ExtPart_FindsBack()
    var
        Host: TestPage "NBX Host";
    begin
        Seed();
        Host.OpenEdit();
        SetAndMove(Host, 29, '');
    end;

    // The host's own Next by OpenEdit (probe PR 2064 WD_DayReadHost_OpenEdit_Refill_ThenHostNext_Close): head refills the part.
    [Test]
    procedure HostNext_AfterRefill_ExtPart_ReadsAgain()
    var
        Host: TestPage "NBX Host";
    begin
        Seed();
        Host.OpenEdit();
        SetAndMove(Host, 0, 'Next');
    end;

    // The walker serves days 1 to 29 from the SetValue on, on the Trap route (probe PR 2117
    // WD_DayReadHost_Trap_Refill_FindForwardFindsNothing_Close): head reads back from day 29.
    [Test]
    procedure TrapFindForwardNothing_ExtPart_FindsBack()
    var
        Host: TestPage "NBX Host";
    begin
        Host.Trap();
        Page.Run(Page::"NBX Host", Seed());
        SetAndMove(Host, 29, '');
    end;

    // The host's own Next by OpenEdit, the walker serving days 1 to 29 from it on (probe PR 2117
    // WD_DayReadHost_OpenEdit_Refill_ThenHostNext_FindForwardFindsNothing_Close): head refills from day 29.
    [Test]
    procedure HostNext_FindForwardNothing_ExtPart_FindsBack()
    var
        Host: TestPage "NBX Host";
    begin
        Seed();
        Host.OpenEdit();
        SetAndMoveFrom(Host, 0, 'Next', 29);
    end;

    // The host's own Next by OpenEdit, the walker serving no row from it on (probe PR 2117
    // WD_DayReadHost_OpenEdit_Refill_ThenHostNext_NoFindFinds_Close): head shows no row, the close reads nothing.
    [Test]
    procedure HostNext_BothFindsNothing_ExtPart_ShowsNoRow()
    var
        Host: TestPage "NBX Host";
    begin
        Seed();
        Host.OpenEdit();
        SetAndMoveFrom(Host, 0, 'Next', -1);
    end;

    // The host's Last by OpenEdit: not measured, main's path on both sides.
    [Test]
    procedure HostLast_AfterRefill_ExtPart_MainsPath()
    var
        Host: TestPage "NBX Host";
    begin
        Seed();
        Host.OpenEdit();
        SetAndMove(Host, 0, 'Last');
    end;

    // The host's Next on the Trap route: not measured, main's path on both sides.
    [Test]
    procedure TrapHostNext_AfterRefill_ExtPart_MainsPath()
    var
        Host: TestPage "NBX Host";
    begin
        Host.Trap();
        Page.Run(Page::"NBX Host", Seed());
        SetAndMove(Host, 0, 'Next');
    end;
}

// Every OnFindRecord of the refill finds nothing ('=>' and '=><'; probe PR 2117 WD_DayReadHost_OpenEdit_Refill_NoFindFinds_Close):
// head shows no row and its close reads nothing.
codeunit 51532 "NBX Finds Nothing"
{
    Subtype = Test;

    [Test]
    procedure BothFindsNothing_ExtPart_ShowsNoRow()
    var
        HostRow: Record "NBX Host Row";
        Log: Codeunit "NBX Log";
        Walker: Codeunit "NBX Walker";
        Host: TestPage "NBX Host";
        Seen: Text;
    begin
        HostRow.DeleteAll();
        HostRow.Code := 'A';
        HostRow.Insert();
        Walker.SetLastDay(60);
        Host.OpenEdit();
        Log.Take();
        Walker.SetGone(true);
        Host.RefillKind.SetValue(0);
        Walker.SetLastDay(60);
        Seen := Host.Lines."Day No.".Value() + '|' + Log.Take();
        Host.Close();
        Seen += ' close=' + Log.Take();
        Error('%1', Seen);
    end;
}
