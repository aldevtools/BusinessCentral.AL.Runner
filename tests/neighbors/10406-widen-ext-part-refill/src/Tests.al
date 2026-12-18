// Each test sets the host control whose OnValidate refills the part and returns, as the error text of the test, what the part
// read: the day it shows, then the log of the SetValue, then the log of each move and of the close. The served shapes assert
// BC's values (corpus PR 2038, probe PR 2064); the others fail with what the runner read, so a change of it shows.

codeunit 51530 "NBX Tests"
{
    Subtype = Test;

    var
        Log: Codeunit "NBX Log";
        Walker: Codeunit "NBX Walker";
        Kind: Integer;
        Moves: Text;
        LastDayNo: Integer;
        Seen: Text;

    local procedure Seed(NewKind: Integer; NewMoves: Text; NewLastDayNo: Integer)
    var
        HostRow: Record "NBX Host Row";
    begin
        HostRow.DeleteAll();
        HostRow.Code := 'A';
        HostRow.Insert();
        HostRow.Code := 'B';
        HostRow.Insert();
        Walker.SetLastDay(60);
        Kind := NewKind;
        Moves := NewMoves;
        LastDayNo := NewLastDayNo;
        Seen := '';
        Log.Take();
    end;

    local procedure HostRowA() HostRow: Record "NBX Host Row"
    begin
        HostRow.SetRange(Code, 'A');
    end;

    // The refill of corpus PR 2038 with XR after each read: the part reads day 30, finds from it, reads on to day 49, reads day
    // 30 again and steps back to day 10.
    local procedure RefillLog() Result: Text
    var
        Day: Integer;
    begin
        Result := '30|R30;XR;F(=>)=Yes:30;R30;XR;';
        for Day := 31 to 49 do
            Result += 'N(1)=1:' + Format(Day) + ';R' + Format(Day) + ';XR;';
        Result += 'R30;XR;';
        for Day := 29 downto 10 do
            Result += 'N(-1)=-1:' + Format(Day) + ';R' + Format(Day) + ';XR;';
    end;

    // 20 Previous from day 30 to day 10, Previous on the top row held (the step-up to day 1 with XR after each read), then
    // Next over the rows held (probe PR 2064 WD_DayReadHost_RunModal_Refill_ThenTwentyOnePrevious_ThenThreeNext_Ok).
    local procedure PreviousWalkThenNext() Result: Text
    var
        Day: Integer;
    begin
        for Day := 29 downto 10 do
            Result += ' PYes:' + Format(Day) + '[]';
        Result += ' PNo:10[';
        for Day := 9 downto 1 do
            Result += 'N(-1)=-1:' + Format(Day) + ';R' + Format(Day) + ';XR;';
        Result += 'N(-1)=0:1;] NYes:11[]';
    end;

    local procedure Expect(Want: Text)
    begin
        if Seen <> Want then
            Error('%1', Seen);
    end;

    local procedure Report()
    begin
        Error('%1', Seen);
    end;

    local procedure WalkHost(var Host: TestPage "NBX Host")
    var
        I: Integer;
    begin
        Log.Take();
        if LastDayNo <> 0 then
            Walker.SetLastDay(LastDayNo);
        Host.RefillKind.SetValue(Kind);
        Seen := Host.Lines."Day No.".Value() + '|' + Log.Take();
        for I := 1 to StrLen(Moves) do begin
            case Moves[I] of
                'N':
                    Seen += ' N' + Format(Host.Lines.Next());
                'P':
                    Seen += ' P' + Format(Host.Lines.Previous());
                'H':
                    Seen += ' H' + Format(Host.Next());
            end;
            Seen += ':' + Host.Lines."Day No.".Value() + '[' + Log.Take() + ']';
        end;
    end;

    [ModalPageHandler]
    procedure HostHandler(var Host: TestPage "NBX Host")
    begin
        WalkHost(Host);
        Host.OK().Invoke();
        Seen += ' close=' + Log.Take();
    end;

    local procedure WalkCard(var Host: TestPage "NBX Card Host")
    var
        I: Integer;
    begin
        Log.Take();
        if LastDayNo <> 0 then
            Walker.SetLastDay(LastDayNo);
        Host.RefillKind.SetValue(Kind);
        Seen := Host.Lines."Day No.".Value() + '|' + Log.Take();
        for I := 1 to StrLen(Moves) do begin
            case Moves[I] of
                'N':
                    Seen += ' N' + Format(Host.Lines.Next());
                'P':
                    Seen += ' P' + Format(Host.Lines.Previous());
                'H':
                    Seen += ' H' + Format(Host.Next());
            end;
            Seen += ':' + Host.Lines."Day No.".Value() + '[' + Log.Take() + ']';
        end;
    end;

    [ModalPageHandler]
    procedure CardHandler(var Host: TestPage "NBX Card Host")
    begin
        WalkCard(Host);
        Host.OK().Invoke();
        Seen += ' close=' + Log.Take();
    end;

    local procedure WalkTwo(var Host: TestPage "NBX Two Host")
    var
        I: Integer;
    begin
        Log.Take();
        if LastDayNo <> 0 then
            Walker.SetLastDay(LastDayNo);
        Host.RefillKind.SetValue(Kind);
        Seen := Host.Lines."Day No.".Value() + '|' + Log.Take();
        for I := 1 to StrLen(Moves) do begin
            case Moves[I] of
                'N':
                    Seen += ' N' + Format(Host.Lines.Next());
                'P':
                    Seen += ' P' + Format(Host.Lines.Previous());
                'H':
                    Seen += ' H' + Format(Host.Next());
            end;
            Seen += ':' + Host.Lines."Day No.".Value() + '[' + Log.Take() + ']';
        end;
    end;

    [ModalPageHandler]
    procedure TwoHandler(var Host: TestPage "NBX Two Host")
    begin
        WalkTwo(Host);
        Host.OK().Invoke();
        Seen += ' close=' + Log.Take();
    end;

    local procedure WalkOpen(var Host: TestPage "NBX Open Host")
    var
        I: Integer;
    begin
        Log.Take();
        if LastDayNo <> 0 then
            Walker.SetLastDay(LastDayNo);
        Host.RefillKind.SetValue(Kind);
        Seen := Host.Lines."Day No.".Value() + '|' + Log.Take();
        for I := 1 to StrLen(Moves) do begin
            case Moves[I] of
                'N':
                    Seen += ' N' + Format(Host.Lines.Next());
                'P':
                    Seen += ' P' + Format(Host.Lines.Previous());
                'H':
                    Seen += ' H' + Format(Host.Next());
            end;
            Seen += ':' + Host.Lines."Day No.".Value() + '[' + Log.Take() + ']';
        end;
    end;

    [ModalPageHandler]
    procedure OpenHandler(var Host: TestPage "NBX Open Host")
    begin
        WalkOpen(Host);
        Host.OK().Invoke();
        Seen += ' close=' + Log.Take();
    end;

    local procedure WalkAction(var Host: TestPage "NBX Action Host")
    var
        I: Integer;
    begin
        Log.Take();
        if LastDayNo <> 0 then
            Walker.SetLastDay(LastDayNo);
        Host.RefillKind.SetValue(Kind);
        Seen := Host.Lines."Day No.".Value() + '|' + Log.Take();
        for I := 1 to StrLen(Moves) do begin
            case Moves[I] of
                'N':
                    Seen += ' N' + Format(Host.Lines.Next());
                'P':
                    Seen += ' P' + Format(Host.Lines.Previous());
                'H':
                    Seen += ' H' + Format(Host.Next());
            end;
            Seen += ':' + Host.Lines."Day No.".Value() + '[' + Log.Take() + ']';
        end;
    end;

    [ModalPageHandler]
    procedure ActionHandler(var Host: TestPage "NBX Action Host")
    begin
        WalkAction(Host);
        Host.OK().Invoke();
        Seen += ' close=' + Log.Take();
    end;

    local procedure WalkDrill(var Host: TestPage "NBX Drill Host")
    var
        I: Integer;
    begin
        Log.Take();
        if LastDayNo <> 0 then
            Walker.SetLastDay(LastDayNo);
        Host.RefillKind.SetValue(Kind);
        Seen := Host.Lines."Day No.".Value() + '|' + Log.Take();
        for I := 1 to StrLen(Moves) do begin
            case Moves[I] of
                'N':
                    Seen += ' N' + Format(Host.Lines.Next());
                'P':
                    Seen += ' P' + Format(Host.Lines.Previous());
                'H':
                    Seen += ' H' + Format(Host.Next());
            end;
            Seen += ':' + Host.Lines."Day No.".Value() + '[' + Log.Take() + ']';
        end;
    end;

    [ModalPageHandler]
    procedure DrillHandler(var Host: TestPage "NBX Drill Host")
    begin
        WalkDrill(Host);
        Host.OK().Invoke();
        Seen += ' close=' + Log.Take();
    end;

    local procedure WalkSub(var Host: TestPage "NBX Sub Host")
    var
        I: Integer;
    begin
        Log.Take();
        if LastDayNo <> 0 then
            Walker.SetLastDay(LastDayNo);
        Host.RefillKind.SetValue(Kind);
        Seen := Host.Lines."Day No.".Value() + '|' + Log.Take();
        for I := 1 to StrLen(Moves) do begin
            case Moves[I] of
                'N':
                    Seen += ' N' + Format(Host.Lines.Next());
                'P':
                    Seen += ' P' + Format(Host.Lines.Previous());
                'H':
                    Seen += ' H' + Format(Host.Next());
            end;
            Seen += ':' + Host.Lines."Day No.".Value() + '[' + Log.Take() + ']';
        end;
    end;

    [ModalPageHandler]
    procedure SubHandler(var Host: TestPage "NBX Sub Host")
    begin
        WalkSub(Host);
        Host.OK().Invoke();
        Seen += ' close=' + Log.Take();
    end;

    [Test]
    [HandlerFunctions('HostHandler')]
    procedure RunModal_ExtPart_Refill_ReadsWithItsExtension()
    var
        Host: TestPage "NBX Host";
    begin
        Seed(0, '', 0);
        Page.RunModal(Page::"NBX Host", HostRowA());
        Expect(RefillLog() + ' close=R30;XR;');
    end;

    [Test]
    procedure Trap_ExtPart_Refill_ReadsWithItsExtension()
    var
        Host: TestPage "NBX Host";
    begin
        Seed(0, '', 0);
        Host.Trap();
        Page.Run(Page::"NBX Host", HostRowA());
        WalkHost(Host);
        Host.Close();
        Seen += ' close=' + Log.Take();
        Expect(RefillLog() + ' close=R30;XR;');
    end;

    [Test]
    procedure OpenEdit_ExtPart_Refill_ReadsWithItsExtension()
    var
        Host: TestPage "NBX Host";
    begin
        Seed(0, '', 0);
        Host.OpenEdit();
        WalkHost(Host);
        Host.Close();
        Seen += ' close=' + Log.Take();
        Expect(RefillLog() + ' close=R30;XR;');
    end;

    [Test]
    procedure OpenView_ExtPart_MainsPath()
    var
        Host: TestPage "NBX Host";
    begin
        Seed(0, '', 0);
        Host.OpenView();
        WalkHost(Host);
        Host.Close();
        Seen += ' close=' + Log.Take();
        Report();
    end;

    [Test]
    [HandlerFunctions('HostHandler')]
    procedure RunModalNoRecord_ExtPart_MainsPath()
    var
        Host: TestPage "NBX Host";
    begin
        Seed(0, '', 0);
        Page.RunModal(Page::"NBX Host");
        Report();
    end;

    [Test]
    [HandlerFunctions('CardHandler')]
    procedure CardHost_ExtPart_MainsPath()
    var
        Host: TestPage "NBX Host";
    begin
        Seed(0, '', 0);
        Page.RunModal(Page::"NBX Card Host", HostRowA());
        Report();
    end;

    [Test]
    [HandlerFunctions('HostHandler')]
    procedure UpdateTrue_ExtPart_MainsPath()
    var
        Host: TestPage "NBX Host";
    begin
        Seed(1, '', 0);
        Page.RunModal(Page::"NBX Host", HostRowA());
        Report();
    end;

    [Test]
    [HandlerFunctions('HostHandler')]
    procedure TwoUpdates_ExtPart_MainsPath()
    var
        Host: TestPage "NBX Host";
    begin
        Seed(2, '', 0);
        Page.RunModal(Page::"NBX Host", HostRowA());
        Report();
    end;

    [Test]
    [HandlerFunctions('TwoHandler')]
    procedure TwoExtensions_MainsPath()
    var
        Host: TestPage "NBX Host";
    begin
        Seed(0, '', 0);
        Page.RunModal(Page::"NBX Two Host", HostRowA());
        Report();
    end;

    [Test]
    [HandlerFunctions('OpenHandler')]
    procedure ExtensionWithOnOpenPage_MainsPath()
    var
        Host: TestPage "NBX Host";
    begin
        Seed(0, '', 0);
        Page.RunModal(Page::"NBX Open Host", HostRowA());
        Report();
    end;

    [Test]
    [HandlerFunctions('ActionHandler')]
    procedure ExtensionWithAnAction_MainsPath()
    var
        Host: TestPage "NBX Host";
    begin
        Seed(0, '', 0);
        Page.RunModal(Page::"NBX Action Host", HostRowA());
        Report();
    end;

    [Test]
    [HandlerFunctions('DrillHandler')]
    procedure ExtensionFieldWithOnDrillDown_MainsPath()
    var
        Host: TestPage "NBX Host";
    begin
        Seed(0, '', 0);
        Page.RunModal(Page::"NBX Drill Host", HostRowA());
        Report();
    end;

    [Test]
    [HandlerFunctions('SubHandler')]
    procedure PartSubscriber_MainsPath()
    var
        Host: TestPage "NBX Host";
    begin
        Seed(0, '', 0);
        Page.RunModal(Page::"NBX Sub Host", HostRowA());
        Report();
    end;

    // Last of the codeunit: main refuses its Previous on the rows held (the refresh still waits), and a refusal flags every
    // test that runs after it.
    [Test]
    [HandlerFunctions('HostHandler')]
    procedure RunModal_ExtPart_Refill_ThenTwentyOnePreviousAndNext()
    var
        Host: TestPage "NBX Host";
    begin
        Seed(0, 'PPPPPPPPPPPPPPPPPPPPPN', 0);
        Page.RunModal(Page::"NBX Host", HostRowA());
        Expect(RefillLog() + PreviousWalkThenNext() + ' close=R11;XR;');
    end;
}
