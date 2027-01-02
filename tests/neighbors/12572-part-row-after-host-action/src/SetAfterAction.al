// What BC's client reads when the host's control is set again after a host action, the part below its first row. The pages are
// those of HostActionBodies.al.
codeunit 50103 "PAG HA Set Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Log: Codeunit "PAG HA Log";
        Trace: Text;

    [Test]
    procedure Plain_Set()
    begin
        Observe(3, 2, 'OneLog', '', 3, 1, false, 1);
    end;

    [Test]
    procedure PartRead_Set()
    begin
        Observe(3, 2, 'OneLog', 'PartRead', 3, 1, false, 1);
    end;

    [Test]
    procedure HostRead_Set()
    begin
        Observe(3, 2, 'OneLog', 'HostRead', 3, 1, false, 1);
    end;

    [Test]
    procedure NextPrevious_Set()
    begin
        Observe(3, 2, 'OneLog', 'NextPrevious', 3, 1, false, 1);
    end;

    [Test]
    procedure PartNext_Set()
    begin
        Observe(3, 2, 'OneLog', 'Next', 3, 1, false, 1);
    end;

    [Test]
    procedure PartFirst_Set()
    begin
        Observe(3, 2, 'OneLog', 'First', 3, 1, false, 1);
    end;

    [Test]
    procedure QuietSet_Set()
    begin
        Observe(3, 2, 'OneLog', 'QuietSet', 3, 1, false, 1);
    end;

    [Test]
    procedure SetTwice()
    begin
        Observe(3, 2, 'OneLog', 'FullSet', 3, 1, false, 1);
    end;

    [Test]
    procedure ActionTwice_Set()
    begin
        Observe(3, 2, 'OneLog', 'Action', 3, 1, false, 1);
    end;

    [Test]
    procedure EmptyBody_Set()
    begin
        Observe(3, 2, 'EmptyBody', '', 3, 1, false, 1);
    end;

    [Test]
    procedure Refill_Set()
    begin
        Observe(3, 2, 'Refill3', '', 3, 1, false, 1);
    end;

    [Test]
    procedure Set_FiveRows()
    begin
        Observe(3, 2, 'OneLog', '', 5, 1, false, 1);
    end;

    [Test]
    procedure Set_TwoRows()
    begin
        Observe(3, 2, 'OneLog', '', 2, 1, false, 1);
    end;

    [Test]
    procedure Set_OneRow()
    begin
        Observe(3, 2, 'OneLog', '', 1, 1, false, 1);
    end;

    [Test]
    procedure Set_NoRow()
    begin
        Observe(3, 2, 'OneLog', '', 0, 1, false, 0);
    end;

    [Test]
    procedure Set_TwentyFiveRows()
    begin
        Observe(3, 2, 'OneLog', '', 25, 1, false, 1);
    end;

    [Test]
    procedure Set_RowsStay()
    begin
        Observe(3, 2, 'OneLog', '', -1, 1, false, 1);
    end;

    [Test]
    procedure Set_NoUpdate()
    begin
        Observe(3, 2, 'OneLog', '', 3, 0, false, 1);
    end;

    [Test]
    procedure Set_UpdateTrue()
    begin
        Observe(3, 2, 'OneLog', '', 3, 1, true, 1);
    end;

    [Test]
    procedure Set_TwoUpdates()
    begin
        Observe(3, 2, 'OneLog', '', 3, 2, false, 1);
    end;

    [Test]
    procedure Set_TwoUpdatesTrue()
    begin
        Observe(3, 2, 'OneLog', '', 3, 2, true, 1);
    end;

    [Test]
    procedure Set_RecOnTwo()
    begin
        Observe(3, 2, 'OneLog', '', 3, 1, false, 2);
    end;

    [Test]
    procedure Set_RecOnThree()
    begin
        Observe(3, 2, 'OneLog', '', 3, 1, false, 3);
    end;

    [Test]
    procedure Set_RecOnThree_NoUpdate()
    begin
        Observe(3, 2, 'OneLog', '', 3, 0, false, 3);
    end;

    [Test]
    procedure RowThreeOfTwentyFive_Set()
    begin
        Observe(25, 3, 'OneLog', '', 25, 1, false, 1);
    end;

    [Test]
    procedure RowTenOfTwenty_Set()
    begin
        Observe(20, 10, 'OneLog', '', 20, 1, false, 1);
    end;

    // The same changes without an action.
    [Test]
    procedure NoAction_Set()
    begin
        Observe(3, 2, '', '', 3, 1, false, 1);
    end;

    [Test]
    procedure NoAction_Set_RecOnThree()
    begin
        Observe(3, 2, '', '', 3, 1, false, 3);
    end;

    [Test]
    procedure NoAction_Set_NoUpdate()
    begin
        Observe(3, 2, '', '', 3, 0, false, 1);
    end;

    [Test]
    procedure NoAction_Set_UpdateTrue()
    begin
        Observe(3, 2, '', '', 3, 1, true, 1);
    end;

    [Test]
    procedure NoAction_Set_FiveRows()
    begin
        Observe(3, 2, '', '', 5, 1, false, 1);
    end;

    [Test]
    procedure NoAction_RowThreeOfTwentyFive_Set()
    begin
        Observe(25, 3, '', '', 25, 1, false, 1);
    end;

    // The part has StartRows rows and stands on row Row when the control is set for the first time. Then the action (none: ''), the
    // step between, and the set that is measured: it leaves NewRows rows, asks Updates updates and leaves Rec on row StandOn.
    local procedure Observe(StartRows: Integer; Row: Integer; Body: Text; Between: Text; NewRows: Integer; Updates: Integer; Saves: Boolean; StandOn: Integer)
    var
        Head: Record "PAG HA Head";
        Card: TestPage "PAG HA Card";
        i: Integer;
    begin
        Head.DeleteAll();
        Head."No." := 'H1';
        Head.Insert();
        Commit();
        Trace := '';
        if Log.Take() <> '' then;
        Log.Plan(StartRows, 1, false, 1);
        Card.OpenEdit();
        for i := 2 to Row do
            Card.Lines.Next();
        Card.Factor.SetValue(2);
        Note('set');
        Act(Card, Body);
        Note('act');
        Step(Card, Between, Body);
        Note('between');
        Log.Plan(NewRows, Updates, Saves, StandOn);
        Card.Factor.SetValue(3);
        Note('again');
        if not TryRead(Card) then
            Trace += 'ERROR ' + GetLastErrorText();
        if not TryClose(Card) then
            Trace += 'ERROR ' + GetLastErrorText();
        Note('close');
        Error('GOT<%1>', Trace);
    end;

    local procedure Act(var Card: TestPage "PAG HA Card"; Body: Text)
    begin
        case Body of
            'OneLog':
                Card.OneLog.Invoke();
            'EmptyBody':
                Card.EmptyBody.Invoke();
            'Refill3':
                Card.Refill3.Invoke();
        end;
    end;

    local procedure Step(var Card: TestPage "PAG HA Card"; Between: Text; Body: Text)
    begin
        case Between of
            'PartRead':
                Trace += Card.Lines.Figure.Value();
            'HostRead':
                Trace += Card."No.".Value();
            'NextPrevious':
                begin
                    Card.Lines.Next();
                    Card.Lines.Previous();
                end;
            'Next':
                Card.Lines.Next();
            'First':
                Card.Lines.First();
            'QuietSet':
                begin
                    Log.Plan(-1, 0, false, 0);
                    Card.Factor.SetValue(5);
                end;
            'FullSet':
                begin
                    Log.Plan(3, 1, false, 1);
                    Card.Factor.SetValue(5);
                end;
            'Action':
                Act(Card, Body);
        end;
    end;

    [TryFunction]
    local procedure TryRead(var Card: TestPage "PAG HA Card")
    begin
        Trace += Card.Lines."Line No.".Value() + ':' + Card.Lines.Figure.Value();
    end;

    [TryFunction]
    local procedure TryClose(var Card: TestPage "PAG HA Card")
    begin
        Card.Close();
    end;

    local procedure Note(Name: Text)
    begin
        Trace += '|' + Name + '=' + Log.Take() + '|';
    end;
}
