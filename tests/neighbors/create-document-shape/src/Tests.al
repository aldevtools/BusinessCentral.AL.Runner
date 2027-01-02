// The cells of corpus PR 3173 main refuses for a fact of the host or of the call, and the shapes beside them.
codeunit 54761 "N12785 Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Log: Codeunit "N12785 Log";
        ViewErr: Label 'The view is filtered, and the entry is outside the filter.', Locked = true;

    // corpus PR 3173: RunPageModeCreate_Document_HostOpenView
    [Test]
    procedure OpenViewHost()
    var
        Host: TestPage "N12785 HBase";
        Card: TestPage "N12785 Card";
    begin
        Start();
        Host.OpenView();
        Card.Trap();
        Host.NewCard.Invoke();
        Card.Close();
        Log.Verify('open[Quote,H1,] new[Order,,]');
    end;

    // corpus PR 3173: RunPageModeCreate_Document_HostAllProperties
    [Test]
    procedure FullHost()
    var
        Host: TestPage "N12785 HFull";
        Card: TestPage "N12785 Card";
    begin
        Start();
        OpenSecond(Host);
        Card.Trap();
        Host.NewCard.Invoke();
        Card.Close();
        Log.Verify('open[Quote,H2,] new[Order,,]');
    end;

    // corpus PR 3173: RunPageModeCreate_Document_ActivateLinkedField
    [Test]
    procedure Card_ActivateOutside_Close()
    var
        Host: TestPage "N12785 HBase";
        Card: TestPage "N12785 Card";
    begin
        OpenCard(Host, Card);
        if TryActivate(Card) then
            Error('Activate raised nothing');
        ExpectViewError();
        Card.Close();
        Log.Verify('open[Quote,H1,] new[Order,,] insert[Order,,]');
        VerifyRow('');
    end;

    // corpus PR 3173: RunPageModeCreate_Document_SetValueLinkedField
    [Test]
    procedure Card_SetValueWithOnValidateOutside_Close()
    var
        Host: TestPage "N12785 HBase";
        Card: TestPage "N12785 Card";
    begin
        OpenCard(Host, Card);
        if TrySetSell(Card) then
            Error('SetValue raised nothing');
        ExpectViewError();
        Card.Close();
        Log.Verify('open[Quote,H1,] new[Order,,] insert[Order,,] validate[Order,H1,]');
        VerifyRow('H1');
    end;

    // corpus PR 3173: RunPageModeCreate_Document_AllTogether
    [Test]
    procedure Document_Open()
    var
        Host: TestPage "N12785 HFull";
        Doc: TestPage "N12785 Document";
    begin
        OpenDoc(Host, Doc);
        Doc.Close();
        Log.Verify('N12785 Doc: Quote,"" open[Quote,H2,] new[Order,,] line[Order,] line[Order,] line[Order,]');
    end;

    // corpus PR 3173: RunPageModeCreate_Document_AllTogetherActivateThenRead
    [Test]
    procedure Document_ActivateAndRead()
    var
        Host: TestPage "N12785 HFull";
        Doc: TestPage "N12785 Document";
    begin
        OpenDoc(Host, Doc);
        Log.Reset();
        Doc.Sell.Activate();
        Doc.Sell.AssertEquals('H2');
        Doc.Close();
        Log.Verify('insert[Order,H2,] line[Order,] line[Order,] line[Order,]');
        VerifyRow('H2');
    end;

    // corpus PR 3173: RunPageModeCreate_Document_AllTogetherSetValue
    [Test]
    procedure Document_SetLinked()
    var
        Host: TestPage "N12785 HFull";
        Doc: TestPage "N12785 Document";
    begin
        OpenDoc(Host, Doc);
        Log.Reset();
        Doc.Sell.SetValue('H1');
        Doc.Close();
        Log.Verify('insert[Order,H2,] line[Order,] line[Order,] line[Order,] validate[Order,H1,] line[Order,] line[Order,] line[Order,]');
        VerifyRow('H1');
    end;

    // Not measured: the shapes beside the cells.
    [Test]
    procedure Card_ActivateOutside_ThenRead()
    var
        Host: TestPage "N12785 HBase";
        Card: TestPage "N12785 Card";
    begin
        OpenCard(Host, Card);
        if TryActivate(Card) then;
        Card.Sell.AssertEquals('');
    end;

    [Test]
    procedure List_ActivateOutside()
    var
        Host: TestPage "N12785 HBase";
        List: TestPage "N12785 List";
    begin
        Start();
        Host.OpenEdit();
        List.Trap();
        Host.NewList.Invoke();
        List.Ship.Activate();
    end;

    [Test]
    procedure Card_OnValidateChangesAnotherField()
    var
        Host: TestPage "N12785 HBase";
        Card: TestPage "N12785 Card";
    begin
        OpenCard(Host, Card);
        asserterror Card.ShipOther.SetValue('S1');
    end;

    [Test]
    procedure Card_OnValidateChangesItsOwnField()
    var
        Host: TestPage "N12785 HBase";
        Card: TestPage "N12785 Card";
    begin
        OpenCard(Host, Card);
        if TrySetOwn(Card) then
            Error('SetValue raised nothing');
        Card.Close();
    end;

    [Test]
    procedure Card_OnValidateRaises()
    var
        Host: TestPage "N12785 HBase";
        Card: TestPage "N12785 Card";
    begin
        OpenCard(Host, Card);
        asserterror Card.ShipError.SetValue('S1');
    end;

    [Test]
    procedure Card_OnValidateUpdates()
    var
        Host: TestPage "N12785 HBase";
        Card: TestPage "N12785 Card";
    begin
        OpenCard(Host, Card);
        asserterror Card.ShipUpdate.SetValue('S1');
    end;

    [Test]
    procedure Card_OnValidateCloses()
    var
        Host: TestPage "N12785 HBase";
        Card: TestPage "N12785 Card";
    begin
        OpenCard(Host, Card);
        asserterror Card.ShipClose.SetValue('S1');
    end;

    [Test]
    procedure HostWithNormalFilter()
    var
        Host: TestPage "N12785 HFiltered";
        Card: TestPage "N12785 Card";
    begin
        Start();
        Host.OpenView();
        Card.Trap();
        Host.NewCard.Invoke();
    end;

    [Test]
    procedure DelayedInsertTarget()
    var
        Host: TestPage "N12785 HBase";
        Delayed: TestPage "N12785 Delayed";
    begin
        Start();
        Host.OpenView();
        Delayed.Trap();
        Host.NewDelayed.Invoke();
    end;

    // OpenNew with a lines part: main's result, not measured.
    [Test]
    procedure OpenNew_LinesPart()
    var
        Doc: TestPage "N12785 Document";
    begin
        Start();
        Doc.OpenNew();
        Doc.Sell.Activate();
        Doc.Close();
    end;

    // Plain Create host, corpus PR 3176 "LT CPH Tests", the D6 cells (RunPageModeCreate_Plain_C_D6_0, _U, _S): a SetValue reads
    // a part again only when its link changed.
    [Test]
    procedure DocSet_Open()
    var
        Host: TestPage "N12785 HBase";
        Doc: TestPage "N12785 DocSet";
    begin
        OpenSet(Host, Doc);
        Log.Verify('new[Order,H2,] cur[Order,H2,] line[Order,] line[Order,] line[Order,] info[H2]');
    end;

    [Test]
    procedure DocSet_SetUnlinked()
    var
        Host: TestPage "N12785 HBase";
        Doc: TestPage "N12785 DocSet";
    begin
        OpenSet(Host, Doc);
        Log.Reset();
        Doc.Ship.SetValue('S1');
        Log.Verify('insert[Order,H2,]');
    end;

    [Test]
    procedure DocSet_SetInfoLinked()
    var
        Host: TestPage "N12785 HBase";
        Doc: TestPage "N12785 DocSet";
    begin
        OpenSet(Host, Doc);
        Log.Reset();
        Doc.Sell.SetValue('H1');
        Log.Verify('insert[Order,H2,] info[H1]');
    end;

    local procedure OpenSet(var Host: TestPage "N12785 HBase"; var Doc: TestPage "N12785 DocSet")
    begin
        Start();
        Host.OpenEdit();
        Doc.Trap();
        Host.NewSet.Invoke();
    end;

    local procedure Start()
    var
        Host: Record "N12785 Host";
        Doc: Record "N12785 Doc";
    begin
        Host.DeleteAll();
        Doc.DeleteAll();
        Host."No." := 'H1';
        Host.Insert();
        Host."No." := 'H2';
        Host.Insert();
        Log.Reset();
    end;

    local procedure OpenSecond(var Host: TestPage "N12785 HFull")
    var
        Second: Record "N12785 Host";
    begin
        Second.Get('H2');
        Host.OpenView();
        Host.GoToRecord(Second);
    end;

    local procedure OpenCard(var Host: TestPage "N12785 HBase"; var Card: TestPage "N12785 Card")
    begin
        Start();
        Host.OpenEdit();
        Card.Trap();
        Host.NewCard.Invoke();
    end;

    local procedure OpenDoc(var Host: TestPage "N12785 HFull"; var Doc: TestPage "N12785 Document")
    begin
        Start();
        OpenSecond(Host);
        Doc.Trap();
        Host.NewDoc.Invoke();
    end;

    [TryFunction]
    local procedure TryActivate(var Card: TestPage "N12785 Card")
    begin
        Card.Sell.Activate();
    end;

    [TryFunction]
    local procedure TrySetSell(var Card: TestPage "N12785 Card")
    begin
        Card.Sell.SetValue('H1');
    end;

    [TryFunction]
    local procedure TrySetOwn(var Card: TestPage "N12785 Card")
    begin
        Card.ShipOwn.SetValue('S1');
    end;

    local procedure ExpectViewError()
    begin
        if StrPos(GetLastErrorText(), ViewErr) = 0 then
            Error('another error: %1', GetLastErrorText());
    end;

    local procedure VerifyRow(Sell: Code[10])
    var
        Doc: Record "N12785 Doc";
    begin
        Doc.FindFirst();
        if (Doc.Count() <> 1) or (Doc."Doc Type" <> Doc."Doc Type"::Order) or (Doc."Sell-to No." <> Sell) then
            Error('row %1 %2 of %3', Doc."Doc Type", Doc."Sell-to No.", Doc.Count());
    end;
}
