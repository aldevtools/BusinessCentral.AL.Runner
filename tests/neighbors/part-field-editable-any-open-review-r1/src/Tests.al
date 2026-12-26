codeunit 51701 "NB PFR Tests"
{
    Subtype = Test;

    [Test]
    procedure Groups_Card_OpenEdit_Off()
    var Host: TestPage "NB PFR Card";
    begin
        Seed(true);
        Mode.Start(false, false, false, false);
        Host.OpenEdit();
        Host.GoToKey('H1');
        ReadCard(Host);
        Host.Close();
        Check(' YYY NYN YNY NYN YNY NYN NNN');
    end;

    [Test]
    procedure Groups_Card_OpenEdit_Turned()
    var Host: TestPage "NB PFR Card";
    begin
        Seed(true);
        Mode.Start(false, false, false, false);
        Host.OpenEdit();
        Host.GoToKey('H1');
        ReadCard(Host); Host.TurnGroup.Invoke(); Host.TurnFlag.Invoke(); ReadCard(Host);
        Host.Close();
        Check(' YYY NYN YNY NYN YNY NYN NNN YYY YYY YYY YYY YYY NYN YNY');
    end;

    [Test]
    [HandlerFunctions('H_Groups_Card_RunModal_Off')]
    procedure Groups_Card_RunModal_Off()
    var Head: Record "NB PFR Head";
    begin
        Seed(true);
        Mode.Start(false, false, false, false);
        Head.Get('H1');
        Page.RunModal(Page::"NB PFR Card", Head);
        Check(' YYY NYN YNY NYN YNY NYN NNN');
    end;

    [ModalPageHandler]
    procedure H_Groups_Card_RunModal_Off(var Host: TestPage "NB PFR Card")
    begin
        ReadCard(Host);
    end;

    [Test]
    [HandlerFunctions('H_Groups_Card_RunModal_Turned')]
    procedure Groups_Card_RunModal_Turned()
    var Head: Record "NB PFR Head";
    begin
        Seed(true);
        Mode.Start(false, false, false, false);
        Head.Get('H1');
        Page.RunModal(Page::"NB PFR Card", Head);
        Check(' YYY NYN YNY NYN YNY NYN NNN YYY YYY YYY YYY YYY NYN YNY');
    end;

    [ModalPageHandler]
    procedure H_Groups_Card_RunModal_Turned(var Host: TestPage "NB PFR Card")
    begin
        ReadCard(Host); Host.TurnGroup.Invoke(); Host.TurnFlag.Invoke(); ReadCard(Host);
    end;

    [Test]
    procedure Groups_Document_OpenEdit_Off()
    var Host: TestPage "NB PFR Document";
    begin
        Seed(true);
        Mode.Start(false, false, false, false);
        Host.OpenEdit();
        Host.GoToKey('H1');
        ReadDocument(Host);
        Host.Close();
        Check(' YYY NYN YNY NYN YNY NYN NNN');
    end;

    [Test]
    procedure Groups_Card_OpenView_Off()
    var Host: TestPage "NB PFR Card";
    begin
        Seed(true);
        Mode.Start(false, false, false, false);
        Host.OpenView();
        Host.GoToKey('H1');
        ReadCard(Host);
        Host.Close();
        Check(' NYY NYN NNY NYN NNY NYN NNN');
    end;

    [Test]
    procedure Groups_Card_OpenView_On()
    var Host: TestPage "NB PFR Card";
    begin
        Seed(true);
        Mode.Start(true, true, false, false);
        Host.OpenView();
        Host.GoToKey('H1');
        ReadCard(Host);
        Host.Close();
        Check(' NYY NYY NYY NYY NYY NYN NNY');
    end;

    [Test]
    procedure PartLock_On()
    var Host: TestPage "NB PFR Card";
    begin
        Seed(true);
        Mode.Start(true, true, false, true);
        Host.OpenEdit();
        Host.GoToKey('H1');
        ReadCard(Host);
        Host.Close();
        Check(' NYN NYN NYN NYN NYN NYN NNN');
    end;

    [Test]
    procedure PartLock_FlagTurnsOnce()
    var Host: TestPage "NB PFR Card";
    begin
        Seed(true);
        Mode.Start(false, true, false, true);
        Host.OpenEdit();
        Host.GoToKey('H1');
        Host.TurnFlag.Invoke(); ReadCard(Host);
        Host.Close();
        Check(' NYN YYY NYN NYN NYN NYN YNY');
    end;

    [Test]
    procedure PartLock_FlagTurnsTwice()
    var Host: TestPage "NB PFR Card";
    begin
        Seed(true);
        Mode.Start(true, true, false, true);
        Host.OpenEdit();
        Host.GoToKey('H1');
        Host.TurnFlag.Invoke(); Host.TurnFlag.Invoke(); ReadCard(Host);
        Host.Close();
        Check(' NYN YYY NYN NYN NYN NYN YNY');
    end;

    [Test]
    procedure PartLock_ValidateTurnsTwice()
    var Host: TestPage "NB PFR Card";
    begin
        Seed(true);
        Mode.Start(true, true, false, true);
        Host.OpenEdit();
        Host.GoToKey('H1');
        Host.Turner.SetValue(Host.Turner.AsInteger() + 1); Host.Turner.SetValue(Host.Turner.AsInteger() + 1); ReadCard(Host);
        Host.Close();
        Check(' NYN YYY NYN NYN NYN NYN YNY');
    end;

    [Test]
    procedure PartLock_MoveTurnsTwice()
    var Host: TestPage "NB PFR Card";
    begin
        Seed(true);
        Mode.Start(true, true, false, true);
        Mode.TurnByMove();
        Host.OpenEdit();
        Host.GoToKey('H1');
        Host.Next(); Host.Previous(); ReadCard(Host);
        Host.Close();
        Check(' NYN YYY NYN NYN NYN NYN YNY');
    end;

    [Test]
    [HandlerFunctions('H_PartLock_RunModal_FlagTurnsTwice')]
    procedure PartLock_RunModal_FlagTurnsTwice()
    var Head: Record "NB PFR Head";
    begin
        Seed(true);
        Mode.Start(true, true, false, true);
        Head.Get('H1');
        Page.RunModal(Page::"NB PFR Card", Head);
        Check(' NYN YYY NYN NYN NYN NYN YNY');
    end;

    [ModalPageHandler]
    procedure H_PartLock_RunModal_FlagTurnsTwice(var Host: TestPage "NB PFR Card")
    begin
        Host.TurnFlag.Invoke(); Host.TurnFlag.Invoke(); ReadCard(Host);
    end;

    [Test]
    procedure PastRows_Off()
    var Host: TestPage "NB PFR Card";
    begin
        Seed(true);
        Mode.Start(false, true, false, false);
        Host.OpenEdit();
        Host.GoToKey('H1');
        PastCard(Host);
        Host.Close();
        Check('YNYYYNN');
    end;

    [Test]
    procedure PastRows_On()
    var Host: TestPage "NB PFR Card";
    begin
        Seed(true);
        Mode.Start(true, true, false, false);
        Host.OpenEdit();
        Host.GoToKey('H1');
        PastCard(Host);
        Host.Close();
        Check('YYYYYNY');
    end;

    [Test]
    procedure PastRows_Document_Off()
    var Host: TestPage "NB PFR Document";
    begin
        Seed(true);
        Mode.Start(false, true, false, false);
        Host.OpenEdit();
        Host.GoToKey('H1');
        PastDocument(Host);
        Host.Close();
        Check('YNYYYNN');
    end;

    [Test]
    procedure PastRows_PartLock()
    var Host: TestPage "NB PFR Card";
    begin
        Seed(true);
        Mode.Start(true, true, false, true);
        Host.OpenEdit();
        Host.GoToKey('H1');
        PastCard(Host);
        Host.Close();
        Check('NNNNNNN');
    end;

    [Test]
    procedure PastRows_HostLock()
    var Host: TestPage "NB PFR Card";
    begin
        Seed(true);
        Mode.Start(true, true, true, false);
        Host.OpenEdit();
        Host.GoToKey('H1');
        PastCard(Host); ReadCard(Host);
        Host.Close();
        Check('NNNNNNN NYY NYY NYY NYY NYY NYN NNY');
    end;

    [Test]
    procedure NoSource_OpenView_Off()
    var Host: TestPage "NB PFR NoSource";
    begin
        Seed(true);
        Mode.Start(false, false, false, false);
        Host.OpenView();
        ReadNoSource(Host);
        Host.Close();
        Check(' YYY NYN YNY');
    end;

    [Test]
    procedure NoSource_OpenView_PartLock()
    var Host: TestPage "NB PFR NoSource";
    begin
        Seed(true);
        Mode.Start(true, false, false, true);
        Host.OpenView();
        ReadNoSource(Host);
        Host.Close();
        Check(' YYY YYY YYY');
    end;

    [Test]
    procedure NoSourceOff_OpenEdit_Off()
    var Host: TestPage "NB PFR NoSource Off";
    begin
        Seed(true);
        Mode.Start(false, false, false, false);
        Host.OpenEdit();
        ReadNoSourceOff(Host);
        Host.Close();
        Check(' NYN NYN NNN');
    end;

    [Test]
    procedure CardPart_NoRow_Off()
    var Host: TestPage "NB PFR CardPart Host";
    begin
        Seed(false);
        Mode.Start(false, false, false, false);
        Host.OpenEdit();
        Host.GoToKey('H1');
        ReadCardPartHost(Host);
        Host.Close();
        Check(' NYY NYN NNY');
    end;

    [Test]
    procedure CardPart_Row_On()
    var Host: TestPage "NB PFR CardPart Host";
    begin
        Seed(true);
        Mode.Start(true, false, false, false);
        Host.OpenEdit();
        Host.GoToKey('H1');
        ReadCardPartHost(Host);
        Host.Close();
        Check(' YYY YYY YYY');
    end;

    [Test]
    procedure Kept_Worksheet_On()
    var Host: TestPage "NB PFR Worksheet";
    begin
        Seed(true);
        Mode.Start(true, false, false, false);
        Host.OpenEdit();
        Host.GoToKey('H1');
        ReadWorksheet(Host);
        Host.Close();
        Check(' YYY YYY YYY');
    end;

    [Test]
    procedure Kept_Worksheet_Off()
    var Host: TestPage "NB PFR Worksheet";
    begin
        Seed(true);
        Mode.Start(false, false, false, false);
        Host.OpenEdit();
        Host.GoToKey('H1');
        ReadWorksheet(Host);
        Host.Close();
        Check(' YYY NYN YNY');
    end;

    [Test]
    [HandlerFunctions('H_DrillDownCard')]
    procedure View_DrillDown_Card_Read()
    var Caller: TestPage "NB PFR Caller";
    begin
        Seed(false);
        Mode.Start(false, false, false, false);
        Mode.SetSteps('Read');
        Caller.OpenEdit();
        Caller.GoToKey('L1');
        Caller.DrillCard.DrillDown();
        Caller.Close();
        Check('N NNYY');
    end;

    [Test]
    [HandlerFunctions('H_DrillDownCard')]
    procedure View_DrillDown_Card_ActionsEditReadActions()
    var Caller: TestPage "NB PFR Caller";
    begin
        Seed(false);
        Mode.Start(false, false, false, false);
        Mode.SetSteps('Actions Edit Read Actions');
        Caller.OpenEdit();
        Caller.GoToKey('L1');
        Caller.DrillCard.DrillDown();
        Caller.Close();
        Check('N YN YYYY NY');
    end;

    [Test]
    [HandlerFunctions('H_DrillDownCard')]
    procedure View_DrillDown_Card_NextRead()
    var Caller: TestPage "NB PFR Caller";
    begin
        Seed(false);
        Mode.Start(false, false, false, false);
        Mode.SetSteps('Next Read');
        Caller.OpenEdit();
        Caller.GoToKey('L1');
        Caller.DrillCard.DrillDown();
        Caller.Close();
        Check('N N NNYY');
    end;

    [Test]
    [HandlerFunctions('H_DrillDownCard')]
    procedure View_DrillDown_Card_SetRec()
    var Caller: TestPage "NB PFR Caller";
    begin
        Seed(false);
        Mode.Start(false, false, false, false);
        Mode.SetSteps('SetRec');
        Caller.OpenEdit();
        Caller.GoToKey('L1');
        Caller.DrillCard.DrillDown();
        Caller.Close();
        Check('N Yes');
    end;

    [Test]
    [HandlerFunctions('H_DrillDownCard')]
    procedure View_DrillDown_Card_Parts()
    var Caller: TestPage "NB PFR Caller";
    begin
        Seed(false);
        Mode.Start(false, false, false, false);
        Mode.SetSteps('Parts');
        Caller.OpenEdit();
        Caller.GoToKey('L1');
        Caller.DrillCard.DrillDown();
        Caller.Close();
        Check('N NYNN');
    end;

    [Test]
    [HandlerFunctions('H_DrillDownDocument')]
    procedure View_DrillDown_Document_Read()
    var Caller: TestPage "NB PFR Caller";
    begin
        Seed(false);
        Mode.Start(false, false, false, false);
        Mode.SetSteps('Read');
        Caller.OpenEdit();
        Caller.GoToKey('L1');
        Caller.DrillDocument.DrillDown();
        Caller.Close();
        Check('N NNYY');
    end;

    [Test]
    [HandlerFunctions('H_LookupCard')]
    procedure View_Lookup_Card_Read()
    var Caller: TestPage "NB PFR Caller";
    begin
        Seed(false);
        Mode.Start(false, false, false, false);
        Mode.SetSteps('Read');
        Caller.OpenEdit();
        Caller.GoToKey('L1');
        Caller.LookupCard.Lookup();
        Caller.Close();
        Check('YY NNYY');
    end;

    [Test]
    [HandlerFunctions('H_LookupCard')]
    procedure View_Lookup_Card_ActionsEditReadActions()
    var Caller: TestPage "NB PFR Caller";
    begin
        Seed(false);
        Mode.Start(false, false, false, false);
        Mode.SetSteps('Actions Edit Read Actions');
        Caller.OpenEdit();
        Caller.GoToKey('L1');
        Caller.LookupCard.Lookup();
        Caller.Close();
        Check('YY YN YYYY NY');
    end;

    [Test]
    [HandlerFunctions('H_LookupCard')]
    procedure View_Lookup_Card_NextRead()
    var Caller: TestPage "NB PFR Caller";
    begin
        Seed(false);
        Mode.Start(false, false, false, false);
        Mode.SetSteps('Next Read');
        Caller.OpenEdit();
        Caller.GoToKey('L1');
        Caller.LookupCard.Lookup();
        Caller.Close();
        Check('YY N NNYY');
    end;

    [Test]
    [HandlerFunctions('H_LookupCard')]
    procedure View_Lookup_Card_SetRec()
    var Caller: TestPage "NB PFR Caller";
    begin
        Seed(false);
        Mode.Start(false, false, false, false);
        Mode.SetSteps('SetRec');
        Caller.OpenEdit();
        Caller.GoToKey('L1');
        Caller.LookupCard.Lookup();
        Caller.Close();
        Check('YY Yes');
    end;

    [Test]
    [HandlerFunctions('H_LookupCard')]
    procedure View_Lookup_Card_Parts()
    var Caller: TestPage "NB PFR Caller";
    begin
        Seed(false);
        Mode.Start(false, false, false, false);
        Mode.SetSteps('Parts');
        Caller.OpenEdit();
        Caller.GoToKey('L1');
        Caller.LookupCard.Lookup();
        Caller.Close();
        Check('YY NYNN');
    end;

    [Test]
    [HandlerFunctions('H_LookupDocument')]
    procedure View_Lookup_Document_Read()
    var Caller: TestPage "NB PFR Caller";
    begin
        Seed(false);
        Mode.Start(false, false, false, false);
        Mode.SetSteps('Read');
        Caller.OpenEdit();
        Caller.GoToKey('L1');
        Caller.LookupDocument.Lookup();
        Caller.Close();
        Check('YY NNYY');
    end;

    [Test]
    [HandlerFunctions('H_DrillDownCard')]
    procedure View_DrillDown_Card_ReadCount()
    var Caller: TestPage "NB PFR Caller";
    begin
        Seed(false);
        Mode.Start(false, false, false, false);
        Mode.SetSteps('Read Count');
        Caller.OpenEdit();
        Caller.GoToKey('L1');
        Caller.DrillCard.DrillDown();
        Caller.Close();
        Check('N NNYY 0');
    end;

    [Test]
    [HandlerFunctions('H_DrillDownDocument')]
    procedure View_DrillDown_Document_ReadCount()
    var Caller: TestPage "NB PFR Caller";
    begin
        Seed(false);
        Mode.Start(false, false, false, false);
        Mode.SetSteps('Read Count');
        Caller.OpenEdit();
        Caller.GoToKey('L1');
        Caller.DrillDocument.DrillDown();
        Caller.Close();
        Check('N NNYY 0');
    end;

    [Test]
    [HandlerFunctions('H_LookupDocument')]
    procedure View_Lookup_Document_ReadCount()
    var Caller: TestPage "NB PFR Caller";
    begin
        Seed(false);
        Mode.Start(false, false, false, false);
        Mode.SetSteps('Read Count');
        Caller.OpenEdit();
        Caller.GoToKey('L1');
        Caller.LookupDocument.Lookup();
        Caller.Close();
        Check('YY NNYY 0');
    end;

    [Test]
    procedure View_OpenView_Document_Count()
    var Host: TestPage "NB PFR View Document";
    begin
        Seed(false);
        Mode.Start(false, false, false, false);
        Host.OpenView();
        Host.GoToKey('H1');
        Mode.Put(' ' + Host.CountSeen.Value());
        Host.Close();
        Check('N 1');
    end;

    [Test]
    [HandlerFunctions('H_DrillDownListPlus')]
    procedure View_DrillDown_ListPlus_Read()
    var Caller: TestPage "NB PFR Caller";
    begin
        Seed(false);
        Mode.Start(false, false, false, false);
        Mode.SetSteps('Read');
        Caller.OpenEdit();
        Caller.GoToKey('L1');
        Caller.DrillListPlus.DrillDown();
        Caller.Close();
        Check('Y YYYY');
    end;

    [PageHandler]
    procedure H_DrillDownCard(var Host: TestPage "NB PFR View Card")
    var Step: Text;
    begin
        foreach Step in Mode.GetSteps().Split(' ') do
            case Step of
                'Read': Mode.Put(' ' + Mode.YN(Host.Editable()) + Mode.YN(Host.OpenF.Editable()) + Mode.YN(Host.Free.Editable()) + Mode.YN(Host.OpenF.Enabled()));
                'Count': Mode.Put(' ' + Host.CountSeen.Value());
                'SetRec': begin Host.OpenF.SetValue(true); Mode.Put(' ' + Host.OpenF.Value()); end;
                'Actions': Mode.Put(' ' + Mode.YN(Host.Edit().Enabled()) + Mode.YN(Host.View().Enabled()));
                'Edit': Host.Edit().Invoke();
                'Next': Mode.Put(' ' + Mode.YN(Host.Next()));
                'Parts': Mode.Put(' ' + Mode.YN(Host.Plain.Qty.Editable()) + Mode.YN(Host.Plain.Free.Editable()) + Mode.YN(Host.EdFlag.Qty.Editable()) + Mode.YN(Host.EdFlag.Free.Editable()));
            end;
    end;

    [ModalPageHandler]
    procedure H_LookupCard(var Host: TestPage "NB PFR View Card")
    var Step: Text;
    begin
        foreach Step in Mode.GetSteps().Split(' ') do
            case Step of
                'Read': Mode.Put(' ' + Mode.YN(Host.Editable()) + Mode.YN(Host.OpenF.Editable()) + Mode.YN(Host.Free.Editable()) + Mode.YN(Host.OpenF.Enabled()));
                'Count': Mode.Put(' ' + Host.CountSeen.Value());
                'SetRec': begin Host.OpenF.SetValue(true); Mode.Put(' ' + Host.OpenF.Value()); end;
                'Actions': Mode.Put(' ' + Mode.YN(Host.Edit().Enabled()) + Mode.YN(Host.View().Enabled()));
                'Edit': Host.Edit().Invoke();
                'Next': Mode.Put(' ' + Mode.YN(Host.Next()));
                'Parts': Mode.Put(' ' + Mode.YN(Host.Plain.Qty.Editable()) + Mode.YN(Host.Plain.Free.Editable()) + Mode.YN(Host.EdFlag.Qty.Editable()) + Mode.YN(Host.EdFlag.Free.Editable()));
            end;
    end;

    [PageHandler]
    procedure H_DrillDownDocument(var Host: TestPage "NB PFR View Document")
    var Step: Text;
    begin
        foreach Step in Mode.GetSteps().Split(' ') do
            case Step of
                'Read': Mode.Put(' ' + Mode.YN(Host.Editable()) + Mode.YN(Host.OpenF.Editable()) + Mode.YN(Host.Free.Editable()) + Mode.YN(Host.OpenF.Enabled()));
                'Count': Mode.Put(' ' + Host.CountSeen.Value());
                'SetRec': begin Host.OpenF.SetValue(true); Mode.Put(' ' + Host.OpenF.Value()); end;
                'Actions': Mode.Put(' ' + Mode.YN(Host.Edit().Enabled()) + Mode.YN(Host.View().Enabled()));
                'Edit': Host.Edit().Invoke();
                'Next': Mode.Put(' ' + Mode.YN(Host.Next()));
                'Parts': Mode.Put(' ' + Mode.YN(Host.Plain.Qty.Editable()) + Mode.YN(Host.Plain.Free.Editable()) + Mode.YN(Host.EdFlag.Qty.Editable()) + Mode.YN(Host.EdFlag.Free.Editable()));
            end;
    end;

    [ModalPageHandler]
    procedure H_LookupDocument(var Host: TestPage "NB PFR View Document")
    var Step: Text;
    begin
        foreach Step in Mode.GetSteps().Split(' ') do
            case Step of
                'Read': Mode.Put(' ' + Mode.YN(Host.Editable()) + Mode.YN(Host.OpenF.Editable()) + Mode.YN(Host.Free.Editable()) + Mode.YN(Host.OpenF.Enabled()));
                'Count': Mode.Put(' ' + Host.CountSeen.Value());
                'SetRec': begin Host.OpenF.SetValue(true); Mode.Put(' ' + Host.OpenF.Value()); end;
                'Actions': Mode.Put(' ' + Mode.YN(Host.Edit().Enabled()) + Mode.YN(Host.View().Enabled()));
                'Edit': Host.Edit().Invoke();
                'Next': Mode.Put(' ' + Mode.YN(Host.Next()));
                'Parts': Mode.Put(' ' + Mode.YN(Host.Plain.Qty.Editable()) + Mode.YN(Host.Plain.Free.Editable()) + Mode.YN(Host.EdFlag.Qty.Editable()) + Mode.YN(Host.EdFlag.Free.Editable()));
            end;
    end;

    [PageHandler]
    procedure H_DrillDownListPlus(var Host: TestPage "NB PFR View ListPlus")
    var Step: Text;
    begin
        foreach Step in Mode.GetSteps().Split(' ') do
            case Step of
                'Read': Mode.Put(' ' + Mode.YN(Host.Editable()) + Mode.YN(Host.OpenF.Editable()) + Mode.YN(Host.Free.Editable()) + Mode.YN(Host.OpenF.Enabled()));
                'Count': Mode.Put(' ' + Host.CountSeen.Value());
                'SetRec': begin Host.OpenF.SetValue(true); Mode.Put(' ' + Host.OpenF.Value()); end;
                'Actions': Mode.Put(' ' + Mode.YN(Host.Edit().Enabled()) + Mode.YN(Host.View().Enabled()));
                'Edit': Host.Edit().Invoke();
                'Next': Mode.Put(' ' + Mode.YN(Host.Next()));
                'Parts': Mode.Put(' ' + Mode.YN(Host.Plain.Qty.Editable()) + Mode.YN(Host.Plain.Free.Editable()) + Mode.YN(Host.EdFlag.Qty.Editable()) + Mode.YN(Host.EdFlag.Free.Editable()));
            end;
    end;

    local procedure ReadCard(var Host: TestPage "NB PFR Card")
    begin
        Mode.Put(' ' + Mode.YN(Host.Plain.Qty.Editable()) + Mode.YN(Host.Plain.Qty.Enabled()) + Mode.YN(Host.Plain.Free.Editable()));
        Mode.Put(' ' + Mode.YN(Host.EdFlag.Qty.Editable()) + Mode.YN(Host.EdFlag.Qty.Enabled()) + Mode.YN(Host.EdFlag.Free.Editable()));
        Mode.Put(' ' + Mode.YN(Host.EnFlag.Qty.Editable()) + Mode.YN(Host.EnFlag.Qty.Enabled()) + Mode.YN(Host.EnFlag.Free.Editable()));
        Mode.Put(' ' + Mode.YN(Host.GEdPlain.Qty.Editable()) + Mode.YN(Host.GEdPlain.Qty.Enabled()) + Mode.YN(Host.GEdPlain.Free.Editable()));
        Mode.Put(' ' + Mode.YN(Host.GEnPlain.Qty.Editable()) + Mode.YN(Host.GEnPlain.Qty.Enabled()) + Mode.YN(Host.GEnPlain.Free.Editable()));
        Mode.Put(' ' + Mode.YN(Host.LEdEdFlag.Qty.Editable()) + Mode.YN(Host.LEdEdFlag.Qty.Enabled()) + Mode.YN(Host.LEdEdFlag.Free.Editable()));
        Mode.Put(' ' + Mode.YN(Host.LEnEdFlag.Qty.Editable()) + Mode.YN(Host.LEnEdFlag.Qty.Enabled()) + Mode.YN(Host.LEnEdFlag.Free.Editable()));
    end;

    local procedure PastCard(var Host: TestPage "NB PFR Card")
    begin
        Mode.Put(Mode.YN(Host.Plain.Next()));
        Mode.Put(Mode.YN(Host.EdFlag.Next()));
        Mode.Put(Mode.YN(Host.EnFlag.Next()));
        Mode.Put(Mode.YN(Host.GEdPlain.Next()));
        Mode.Put(Mode.YN(Host.GEnPlain.Next()));
        Mode.Put(Mode.YN(Host.LEdEdFlag.Next()));
        Mode.Put(Mode.YN(Host.LEnEdFlag.Next()));
    end;

    local procedure ReadDocument(var Host: TestPage "NB PFR Document")
    begin
        Mode.Put(' ' + Mode.YN(Host.Plain.Qty.Editable()) + Mode.YN(Host.Plain.Qty.Enabled()) + Mode.YN(Host.Plain.Free.Editable()));
        Mode.Put(' ' + Mode.YN(Host.EdFlag.Qty.Editable()) + Mode.YN(Host.EdFlag.Qty.Enabled()) + Mode.YN(Host.EdFlag.Free.Editable()));
        Mode.Put(' ' + Mode.YN(Host.EnFlag.Qty.Editable()) + Mode.YN(Host.EnFlag.Qty.Enabled()) + Mode.YN(Host.EnFlag.Free.Editable()));
        Mode.Put(' ' + Mode.YN(Host.GEdPlain.Qty.Editable()) + Mode.YN(Host.GEdPlain.Qty.Enabled()) + Mode.YN(Host.GEdPlain.Free.Editable()));
        Mode.Put(' ' + Mode.YN(Host.GEnPlain.Qty.Editable()) + Mode.YN(Host.GEnPlain.Qty.Enabled()) + Mode.YN(Host.GEnPlain.Free.Editable()));
        Mode.Put(' ' + Mode.YN(Host.LEdEdFlag.Qty.Editable()) + Mode.YN(Host.LEdEdFlag.Qty.Enabled()) + Mode.YN(Host.LEdEdFlag.Free.Editable()));
        Mode.Put(' ' + Mode.YN(Host.LEnEdFlag.Qty.Editable()) + Mode.YN(Host.LEnEdFlag.Qty.Enabled()) + Mode.YN(Host.LEnEdFlag.Free.Editable()));
    end;

    local procedure PastDocument(var Host: TestPage "NB PFR Document")
    begin
        Mode.Put(Mode.YN(Host.Plain.Next()));
        Mode.Put(Mode.YN(Host.EdFlag.Next()));
        Mode.Put(Mode.YN(Host.EnFlag.Next()));
        Mode.Put(Mode.YN(Host.GEdPlain.Next()));
        Mode.Put(Mode.YN(Host.GEnPlain.Next()));
        Mode.Put(Mode.YN(Host.LEdEdFlag.Next()));
        Mode.Put(Mode.YN(Host.LEnEdFlag.Next()));
    end;

    local procedure ReadNoSource(var Host: TestPage "NB PFR NoSource")
    begin
        Mode.Put(' ' + Mode.YN(Host.Plain.Qty.Editable()) + Mode.YN(Host.Plain.Qty.Enabled()) + Mode.YN(Host.Plain.Free.Editable()));
        Mode.Put(' ' + Mode.YN(Host.EdFlag.Qty.Editable()) + Mode.YN(Host.EdFlag.Qty.Enabled()) + Mode.YN(Host.EdFlag.Free.Editable()));
        Mode.Put(' ' + Mode.YN(Host.EnFlag.Qty.Editable()) + Mode.YN(Host.EnFlag.Qty.Enabled()) + Mode.YN(Host.EnFlag.Free.Editable()));
    end;

    local procedure ReadNoSourceOff(var Host: TestPage "NB PFR NoSource Off")
    begin
        Mode.Put(' ' + Mode.YN(Host.Plain.Qty.Editable()) + Mode.YN(Host.Plain.Qty.Enabled()) + Mode.YN(Host.Plain.Free.Editable()));
        Mode.Put(' ' + Mode.YN(Host.EdFlag.Qty.Editable()) + Mode.YN(Host.EdFlag.Qty.Enabled()) + Mode.YN(Host.EdFlag.Free.Editable()));
        Mode.Put(' ' + Mode.YN(Host.EnFlag.Qty.Editable()) + Mode.YN(Host.EnFlag.Qty.Enabled()) + Mode.YN(Host.EnFlag.Free.Editable()));
    end;

    local procedure ReadCardPartHost(var Host: TestPage "NB PFR CardPart Host")
    begin
        Mode.Put(' ' + Mode.YN(Host.Plain.Qty.Editable()) + Mode.YN(Host.Plain.Qty.Enabled()) + Mode.YN(Host.Plain.Free.Editable()));
        Mode.Put(' ' + Mode.YN(Host.EdFlag.Qty.Editable()) + Mode.YN(Host.EdFlag.Qty.Enabled()) + Mode.YN(Host.EdFlag.Free.Editable()));
        Mode.Put(' ' + Mode.YN(Host.EnFlag.Qty.Editable()) + Mode.YN(Host.EnFlag.Qty.Enabled()) + Mode.YN(Host.EnFlag.Free.Editable()));
    end;

    local procedure ReadWorksheet(var Host: TestPage "NB PFR Worksheet")
    begin
        Mode.Put(' ' + Mode.YN(Host.Plain.Qty.Editable()) + Mode.YN(Host.Plain.Qty.Enabled()) + Mode.YN(Host.Plain.Free.Editable()));
        Mode.Put(' ' + Mode.YN(Host.EdFlag.Qty.Editable()) + Mode.YN(Host.EdFlag.Qty.Enabled()) + Mode.YN(Host.EdFlag.Free.Editable()));
        Mode.Put(' ' + Mode.YN(Host.EnFlag.Qty.Editable()) + Mode.YN(Host.EnFlag.Qty.Enabled()) + Mode.YN(Host.EnFlag.Free.Editable()));
    end;

    local procedure Seed(WithRow: Boolean)
    var
        Head: Record "NB PFR Head";
        Line: Record "NB PFR Line";
        i: Integer;
    begin
        Head.DeleteAll();
        Line.DeleteAll();
        // Without a line one head: a drill-down onto more rows is not measured.
        for i := 1 to Rows(WithRow) do begin
            Head."No." := 'H' + Format(i);
            Head.Insert();
            Line."No." := 'L' + Format(i);
            if WithRow then
                Line.Head := Head."No.";
            Line.Insert();
        end;
    end;

    local procedure Rows(WithRow: Boolean): Integer
    begin
        if WithRow then
            exit(2);
        exit(1);
    end;

    local procedure Check(Want: Text)
    begin
        if Mode.Take() <> Want then
            Error('want <%1> got <%2>', Want, Mode.Take());
    end;

    var
        Mode: Codeunit "NB PFR Mode";
}
