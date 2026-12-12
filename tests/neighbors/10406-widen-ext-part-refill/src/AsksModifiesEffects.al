// After the refill of a part whose page extension adds OnAfterGetRecord, the shapes review round 2 of al-runner PR 10521 named:
// the asks of the host's own Next (only one Update(false) is measured: the others keep main's path), a modify block of the
// extension on a control of the part (main's path), and an extension OnAfterGetRecord that changes the shared Rec or writes a
// stored row (probe PR 2117 WD_DayEffectHost_OpenEdit_Refill_RecChange_Close and _StoredWrite_Close). Each test returns, as
// the error text of the test, what the part showed and read.
codeunit 51534 "NBX Asks Modifies Effects"
{
    Subtype = Test;

    var
        Log: Codeunit "NBX Log";
        Walker: Codeunit "NBX Walker";

    local procedure Seed() HostRow: Record "NBX Host Row"
    var
        Stored: Record "NBX Stored";
    begin
        HostRow.DeleteAll();
        HostRow.Code := 'A';
        HostRow.Insert();
        HostRow.Code := 'B';
        HostRow.Insert();
        HostRow.Get('A');
        Stored.DeleteAll();
        Walker.SetLastDay(60);
        Walker.SetHostAsks(0);
        Walker.SetEffect(0);
        Log.Take();
    end;

    // On "NBX Host" by OpenEdit: the refill by the SetValue, then (WaitingKind not 0) a SetValue whose asks leave the part's
    // refresh waiting, then the host's Next whose OnAfterGetRecord asks the part's Refill(HostAsks).
    local procedure NextAsking(HostAsks: Integer; WaitingKind: Integer)
    var
        Host: TestPage "NBX Host";
        Seen: Text;
        Moved: Boolean;
    begin
        Seed();
        Host.OpenEdit();
        Host.RefillKind.SetValue(0);
        if WaitingKind <> 0 then
            Host.RefillKind.SetValue(WaitingKind);
        Walker.SetHostAsks(HostAsks);
        Log.Take();
        Moved := Host.Next();
        Seen := Format(Moved) + ':' + Host.Lines."Day No.".Value() + '[' + Log.Take() + ']';
        Host.Close();
        Seen += ' close=' + Log.Take();
        Walker.SetHostAsks(0);
        Error('%1', Seen);
    end;

    [Test]
    procedure HostNext_TwoUpdates_ExtPart_MainsPath()
    begin
        NextAsking(2, 0);
    end;

    [Test]
    procedure HostNext_UpdateTrue_ExtPart_MainsPath()
    begin
        NextAsking(1, 0);
    end;

    [Test]
    procedure HostNext_NoAskWithRefreshWaiting_ExtPart_MainsPath()
    begin
        NextAsking(3, 2);
    end;

    // The extension modifies "Day No." with Style, which the control does not state: main's path on both sides.
    [Test]
    procedure AddedLiteral_ExtPart_MainsPath()
    var
        Host: TestPage "NBX Style Host";
        Seen: Text;
    begin
        Seed();
        Host.OpenEdit();
        Log.Take();
        Host.RefillKind.SetValue(0);
        Seen := Host.Lines."Day No.".Value() + '|' + Log.Take();
        Host.Close();
        Error('%1 close=%2', Seen, Log.Take());
    end;

    // The extension modifies "Day No." with ApplicationArea, which the control states: main's path on both sides.
    [Test]
    procedure ReplacedLiteral_ExtPart_MainsPath()
    var
        Host: TestPage "NBX Area Host";
        Seen: Text;
    begin
        Seed();
        Host.OpenEdit();
        Log.Take();
        Host.RefillKind.SetValue(0);
        Seen := Host.Lines."Day No.".Value() + '|' + Log.Take();
        Host.Close();
        Error('%1 close=%2', Seen, Log.Take());
    end;

    // On "NBX Host" by OpenEdit, the effect of the extension's OnAfterGetRecord from the SetValue on: the refill, the stored
    // rows after it, the close and the stored rows after it.
    local procedure RefillWithEffect(Effect: Integer)
    var
        Stored: Record "NBX Stored";
        Host: TestPage "NBX Host";
        Seen: Text;
    begin
        Seed();
        Host.OpenEdit();
        Walker.SetEffect(Effect);
        Log.Take();
        Host.RefillKind.SetValue(0);
        Seen := Host.Lines."Day No.".Value() + '|' + Log.Take() + ' stored=' + Format(Stored.Count());
        Host.Close();
        Seen += ' close=' + Log.Take() + ' stored=' + Format(Stored.Count());
        Walker.SetEffect(0);
        Error('%1', Seen);
    end;

    [Test]
    procedure RecChange_ExtPart_Refill()
    begin
        RefillWithEffect(1);
    end;

    [Test]
    procedure StoredWrite_ExtPart_Refill()
    begin
        RefillWithEffect(2);
    end;
}
