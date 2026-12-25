codeunit 51701 "NB PFE Tests"
{
    Subtype = Test;

    [Test]
    [HandlerFunctions('H_Served_Modal_EdFalse')]
    procedure Served_Modal_EdFalse()
    var
        Head: Record "NB PFE Head";
    begin
        Seed(false, false, true);
        Head.Get('H');
        Page.RunModal(Page::"NB PFE Card", Head);
        Check('NYNY');
    end;

    [ModalPageHandler]
    procedure H_Served_Modal_EdFalse(var Card: TestPage "NB PFE Card")
    begin
        Seen := YN(Card.EdFlag.Qty.Editable()) + YN(Card.EdFlag.Qty.Enabled()) + YN(Card.EdFlag.Free.Editable()) + YN(Card.EdFlag.Free.Enabled());
    end;

    [Test]
    [HandlerFunctions('H_Served_Modal_EnFalse')]
    procedure Served_Modal_EnFalse()
    var
        Head: Record "NB PFE Head";
    begin
        Seed(false, false, true);
        Head.Get('H');
        Page.RunModal(Page::"NB PFE Card", Head);
        Check('YNYN');
    end;

    [ModalPageHandler]
    procedure H_Served_Modal_EnFalse(var Card: TestPage "NB PFE Card")
    begin
        Seen := YN(Card.EnFlag.Qty.Editable()) + YN(Card.EnFlag.Qty.Enabled()) + YN(Card.EnFlag.Free.Editable()) + YN(Card.EnFlag.Free.Enabled());
    end;

    [Test]
    [HandlerFunctions('H_Served_Modal_EdLit')]
    procedure Served_Modal_EdLit()
    var
        Head: Record "NB PFE Head";
    begin
        Seed(false, false, true);
        Head.Get('H');
        Page.RunModal(Page::"NB PFE Card", Head);
        Check('NYNY');
    end;

    [ModalPageHandler]
    procedure H_Served_Modal_EdLit(var Card: TestPage "NB PFE Card")
    begin
        Seen := YN(Card.EdLit.Qty.Editable()) + YN(Card.EdLit.Qty.Enabled()) + YN(Card.EdLit.Free.Editable()) + YN(Card.EdLit.Free.Enabled());
    end;

    [Test]
    [HandlerFunctions('H_Served_Modal_Locked_EdFalse')]
    procedure Served_Modal_Locked_EdFalse()
    var
        Head: Record "NB PFE Head";
    begin
        Seed(false, true, true);
        Head.Get('H');
        Page.RunModal(Page::"NB PFE Card", Head);
        Check('NYNY');
    end;

    [ModalPageHandler]
    procedure H_Served_Modal_Locked_EdFalse(var Card: TestPage "NB PFE Card")
    begin
        Seen := YN(Card.EdFlag.Qty.Editable()) + YN(Card.EdFlag.Qty.Enabled()) + YN(Card.EdFlag.Free.Editable()) + YN(Card.EdFlag.Free.Enabled());
    end;

    [Test]
    [HandlerFunctions('H_Served_Modal_Locked_EnFalse')]
    procedure Served_Modal_Locked_EnFalse()
    var
        Head: Record "NB PFE Head";
    begin
        Seed(false, true, true);
        Head.Get('H');
        Page.RunModal(Page::"NB PFE Card", Head);
        Check('NNYN');
    end;

    [ModalPageHandler]
    procedure H_Served_Modal_Locked_EnFalse(var Card: TestPage "NB PFE Card")
    begin
        Seen := YN(Card.EnFlag.Qty.Editable()) + YN(Card.EnFlag.Qty.Enabled()) + YN(Card.EnFlag.Free.Editable()) + YN(Card.EnFlag.Free.Enabled());
    end;

    [Test]
    [HandlerFunctions('H_Served_Modal_NoRows_EdFalse')]
    procedure Served_Modal_NoRows_EdFalse()
    var
        Head: Record "NB PFE Head";
    begin
        Seed(false, false, false);
        Head.Get('H');
        Page.RunModal(Page::"NB PFE Card", Head);
        Check('NYNY');
    end;

    [ModalPageHandler]
    procedure H_Served_Modal_NoRows_EdFalse(var Card: TestPage "NB PFE Card")
    begin
        Seen := YN(Card.EdFlag.Qty.Editable()) + YN(Card.EdFlag.Qty.Enabled()) + YN(Card.EdFlag.Free.Editable()) + YN(Card.EdFlag.Free.Enabled());
    end;

    [Test]
    [HandlerFunctions('H_Kept_Modal_EdTrue')]
    procedure Kept_Modal_EdTrue()
    var
        Head: Record "NB PFE Head";
    begin
        Seed(true, false, true);
        Head.Get('H');
        Page.RunModal(Page::"NB PFE Card", Head);
        Check('YYYY');
    end;

    [ModalPageHandler]
    procedure H_Kept_Modal_EdTrue(var Card: TestPage "NB PFE Card")
    begin
        Seen := YN(Card.EdFlag.Qty.Editable()) + YN(Card.EdFlag.Qty.Enabled()) + YN(Card.EdFlag.Free.Editable()) + YN(Card.EdFlag.Free.Enabled());
    end;

    [Test]
    [HandlerFunctions('H_Kept_Modal_Locked_EdTrue')]
    procedure Kept_Modal_Locked_EdTrue()
    var
        Head: Record "NB PFE Head";
    begin
        Seed(true, true, true);
        Head.Get('H');
        Page.RunModal(Page::"NB PFE Card", Head);
        Check('NYYY');
    end;

    [ModalPageHandler]
    procedure H_Kept_Modal_Locked_EdTrue(var Card: TestPage "NB PFE Card")
    begin
        Seen := YN(Card.EdFlag.Qty.Editable()) + YN(Card.EdFlag.Qty.Enabled()) + YN(Card.EdFlag.Free.Editable()) + YN(Card.EdFlag.Free.Enabled());
    end;

    [Test]
    [HandlerFunctions('H_Kept_Modal_Locked_EnTrue')]
    procedure Kept_Modal_Locked_EnTrue()
    var
        Head: Record "NB PFE Head";
    begin
        Seed(true, true, true);
        Head.Get('H');
        Page.RunModal(Page::"NB PFE Card", Head);
        Check('NYYY');
    end;

    [ModalPageHandler]
    procedure H_Kept_Modal_Locked_EnTrue(var Card: TestPage "NB PFE Card")
    begin
        Seen := YN(Card.EnFlag.Qty.Editable()) + YN(Card.EnFlag.Qty.Enabled()) + YN(Card.EnFlag.Free.Editable()) + YN(Card.EnFlag.Free.Enabled());
    end;

    [Test]
    [HandlerFunctions('H_Kept_Modal_BothProps')]
    procedure Kept_Modal_BothProps()
    var
        Head: Record "NB PFE Head";
    begin
        Seed(false, false, true);
        Head.Get('H');
        Page.RunModal(Page::"NB PFE Card", Head);
        Check('NNNN');
    end;

    [ModalPageHandler]
    procedure H_Kept_Modal_BothProps(var Card: TestPage "NB PFE Card")
    begin
        Seen := YN(Card.Both.Qty.Editable()) + YN(Card.Both.Qty.Enabled()) + YN(Card.Both.Free.Editable()) + YN(Card.Both.Free.Enabled());
    end;

    [Test]
    [HandlerFunctions('H_Kept_Modal_Unlinked')]
    procedure Kept_Modal_Unlinked()
    var
        Head: Record "NB PFE Head";
    begin
        Seed(false, false, true);
        Head.Get('H');
        Page.RunModal(Page::"NB PFE Card", Head);
        Check('NYNY');
    end;

    [ModalPageHandler]
    procedure H_Kept_Modal_Unlinked(var Card: TestPage "NB PFE Card")
    begin
        Seen := YN(Card.Unlinked.Qty.Editable()) + YN(Card.Unlinked.Qty.Enabled()) + YN(Card.Unlinked.Free.Editable()) + YN(Card.Unlinked.Free.Enabled());
    end;

    [Test]
    [HandlerFunctions('H_Kept_Modal_CardPart')]
    procedure Kept_Modal_CardPart()
    var
        Head: Record "NB PFE Head";
    begin
        Seed(false, false, true);
        Head.Get('H');
        Page.RunModal(Page::"NB PFE Card", Head);
        Check('NYNY');
    end;

    [ModalPageHandler]
    procedure H_Kept_Modal_CardPart(var Card: TestPage "NB PFE Card")
    begin
        Seen := YN(Card.CardPartCtl.Qty.Editable()) + YN(Card.CardPartCtl.Qty.Enabled()) + YN(Card.CardPartCtl.Free.Editable()) + YN(Card.CardPartCtl.Free.Enabled());
    end;

    [Test]
    [HandlerFunctions('H_Kept_Modal_TrueGroup')]
    procedure Kept_Modal_TrueGroup()
    var
        Head: Record "NB PFE Head";
    begin
        Seed(false, false, true);
        Head.Get('H');
        Page.RunModal(Page::"NB PFE Card", Head);
        Check('NYNY');
    end;

    [ModalPageHandler]
    procedure H_Kept_Modal_TrueGroup(var Card: TestPage "NB PFE Card")
    begin
        Seen := YN(Card.Grouped.Qty.Editable()) + YN(Card.Grouped.Qty.Enabled()) + YN(Card.Grouped.Free.Editable()) + YN(Card.Grouped.Free.Enabled());
    end;

    [Test]
    [HandlerFunctions('H_Kept_Modal_FactBox')]
    procedure Kept_Modal_FactBox()
    var
        Head: Record "NB PFE Head";
    begin
        Seed(false, false, true);
        Head.Get('H');
        Page.RunModal(Page::"NB PFE Card", Head);
        Check('N');
    end;

    [ModalPageHandler]
    procedure H_Kept_Modal_FactBox(var Card: TestPage "NB PFE Card")
    begin
        Seen := YN(Card.Box.Qty.Enabled());
    end;

    [Test]
    [HandlerFunctions('H_Served_Modal_PartAction')]
    procedure Served_Modal_PartAction()
    var
        Head: Record "NB PFE Head";
    begin
        Seed(false, false, true);
        Head.Get('H');
        Page.RunModal(Page::"NB PFE Card", Head);
        // BC 28.5, local container: a part action stays enabled behind a false Enabled expression of the part control.
        Check('Y');
    end;

    [ModalPageHandler]
    procedure H_Served_Modal_PartAction(var Card: TestPage "NB PFE Card")
    begin
        Seen := YN(Card.EnFlag.Act.Enabled());
    end;

    [Test]
    [HandlerFunctions('H_Kept_Modal_ReadOnlyHost')]
    procedure Kept_Modal_ReadOnlyHost()
    var
        Head: Record "NB PFE Head";
    begin
        Seed(false, false, true);
        Head.Get('H');
        Page.RunModal(Page::"NB PFE ReadOnly Card", Head);
        Check('NYNY');
    end;

    [ModalPageHandler]
    procedure H_Kept_Modal_ReadOnlyHost(var Card: TestPage "NB PFE ReadOnly Card")
    begin
        Seen := YN(Card.EdFlag.Qty.Editable()) + YN(Card.EdFlag.Qty.Enabled()) + YN(Card.EdFlag.Free.Editable()) + YN(Card.EdFlag.Free.Enabled());
    end;

    [Test]
    [HandlerFunctions('H_Kept_Modal_NoSourceHost')]
    procedure Kept_Modal_NoSourceHost()
    var
        Head: Record "NB PFE Head";
    begin
        Seed(false, false, true);
        Head.Get('H');
        Page.RunModal(Page::"NB PFE NoSource Card");
        Check('NYNY');
    end;

    [ModalPageHandler]
    procedure H_Kept_Modal_NoSourceHost(var Card: TestPage "NB PFE NoSource Card")
    begin
        Seen := YN(Card.EdFlag.Qty.Editable()) + YN(Card.EdFlag.Qty.Enabled()) + YN(Card.EdFlag.Free.Editable()) + YN(Card.EdFlag.Free.Enabled());
    end;

    [Test]
    [HandlerFunctions('H_Kept_Modal_ViewSwitched')]
    procedure Kept_Modal_ViewSwitched()
    var
        Head: Record "NB PFE Head";
    begin
        Seed(false, false, true);
        Head.Get('H');
        Page.RunModal(Page::"NB PFE Card", Head);
        Check('NYNY');
    end;

    [ModalPageHandler]
    procedure H_Kept_Modal_ViewSwitched(var Card: TestPage "NB PFE Card")
    begin
        Seen := SwitchToView(Card) + YN(Card.EdFlag.Qty.Editable()) + YN(Card.EdFlag.Qty.Enabled()) + YN(Card.EdFlag.Free.Editable()) + YN(Card.EdFlag.Free.Enabled());
    end;

    [Test]
    procedure Served_OpenEdit_Locked_EdFalse()
    var
        Head: Record "NB PFE Head";
        Card: TestPage "NB PFE Card";
    begin
        Seed(false, true, true);
        Head.Get('H');
        Card.OpenEdit();
        Card.GoToRecord(Head);
        Seen := YN(Card.EdFlag.Qty.Editable()) + YN(Card.EdFlag.Qty.Enabled()) + YN(Card.EdFlag.Free.Editable()) + YN(Card.EdFlag.Free.Enabled());
        Card.Close();
        Check('NYNY');
    end;

    [Test]
    procedure Kept_OpenNew_EdFalse()
    var
        Head: Record "NB PFE Head";
        Card: TestPage "NB PFE Card";
    begin
        Seed(false, false, true);
        Head.Get('H');
        Card.OpenNew();
        Card.GoToRecord(Head);
        Seen := YN(Card.EdFlag.Qty.Editable()) + YN(Card.EdFlag.Qty.Enabled()) + YN(Card.EdFlag.Free.Editable()) + YN(Card.EdFlag.Free.Enabled());
        Card.Close();
        Check('NYNY');
    end;

    [Test]
    [HandlerFunctions('H_Kept_RunViewMode')]
    procedure Kept_RunViewMode_EdFalse()
    var
        Opener: TestPage "NB PFE Opener";
    begin
        Seed(false, false, true);
        Opener.OpenView();
        Opener.ViewCard.Invoke();
        Check('NY');
    end;

    [PageHandler]
    procedure H_Kept_RunViewMode(var Card: TestPage "NB PFE Card")
    begin
        Seen := YN(Card.EdFlag.Qty.Editable()) + YN(Card.EdFlag.Qty.Enabled());
    end;

    local procedure Seed(Flag: Boolean; Lock: Boolean; Rows: Boolean)
    var
        Head: Record "NB PFE Head";
        Line: Record "NB PFE Line";
        Setup: Codeunit "NB PFE Setup";
    begin
        Head.DeleteAll();
        Line.DeleteAll();
        Head."No." := 'H';
        Head.Insert();
        if Rows then begin
            Line.Head := 'H';
            Line."Line No." := 1;
            Line.Qty := 2;
            Line.Insert();
        end;
        Setup.Set(Flag, Lock);
        Seen := '';
    end;

    local procedure SwitchToView(var Card: TestPage "NB PFE Card"): Text
    begin
        Card.View().Invoke();
    end;

    local procedure YN(Value: Boolean): Text
    begin
        if Value then
            exit('Y');
        exit('N');
    end;

    local procedure Check(Want: Text)
    begin
        if Seen <> Want then
            Error('want %1, got %2', Want, Seen);
    end;

    var
        Seen: Text;
}
