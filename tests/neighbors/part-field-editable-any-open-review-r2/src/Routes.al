page 50404 "NB PLS Caller"
{
    PageType = Card;
    SourceTable = "NB PLS Head";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            field(No; Rec."No.") { ApplicationArea = All; }
        }
    }

    actions
    {
        area(Processing)
        {
            action(RunCard) { ApplicationArea = All; Caption = 'Run Card'; RunObject = page "NB PLS Card"; }
            action(LinkCard) { ApplicationArea = All; Caption = 'Link Card'; RunObject = page "NB PLS Card"; RunPageLink = "No." = field("No."); }
            action(OnRecCard) { ApplicationArea = All; Caption = 'On Rec Card'; RunObject = page "NB PLS Card"; RunPageOnRec = true; }
            action(RunDocument) { ApplicationArea = All; Caption = 'Run Document'; RunObject = page "NB PLS Document"; }
            action(LinkDocument) { ApplicationArea = All; Caption = 'Link Document'; RunObject = page "NB PLS Document"; RunPageLink = "No." = field("No."); }
            action(OnRecDocument) { ApplicationArea = All; Caption = 'On Rec Document'; RunObject = page "NB PLS Document"; RunPageOnRec = true; }
        }
    }
}

codeunit 50403 "NB PLS Route Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Mode: Codeunit "NB PLS Mode";
        Reads: Text;
        ReadsRow: Boolean;
        ReadsBefore: Boolean;
        Reopens: Boolean;

    local procedure Initialize(RowIsOpen: Boolean; NewReadsBefore: Boolean; NewReopens: Boolean)
    var
        Head: Record "NB PLS Head";
        Line: Record "NB PLE Line";
    begin
        Head.DeleteAll(false);
        Line.DeleteAll(false);
        Head."No." := 'H1';
        Head.Status := Head.Status::Released;
        if RowIsOpen then
            Head.Status := Head.Status::Open;
        Head.Insert(false);
        Line."No." := 'L1';
        Line.Head := Head."No.";
        Line.Quantity := 1;
        Line.Insert(false);
        Reads := '';
        Mode.Start(false, false);
        ReadsRow := false;
        ReadsBefore := NewReadsBefore;
        Reopens := NewReopens;
    end;

    local procedure InitializeRowOn()
    var
        Head: Record "NB PLS Head";
    begin
        Initialize(false, false, false);
        Head.ModifyAll(Open, true, false);
        ReadsRow := true;
    end;

    local procedure YN(Value: Boolean): Text
    begin
        if Value then
            exit('Y');
        exit('N');
    end;

    local procedure Check(Want: Text)
    begin
        if Reads <> Want then
            Error('want <%1> got <%2>', Want, Reads);
    end;

    local procedure ReadCard(var Host: TestPage "NB PLS Card")
    begin
        Reads += ' ' + YN(Host.EdStatus.Quantity.Editable()) + YN(Host.EdStatus.Quantity.Enabled()) + YN(Host.EdStatus.Free.Editable());
        Reads += ' ' + YN(Host.EdShown.Quantity.Editable()) + YN(Host.EdShown.Quantity.Enabled()) + YN(Host.EdShown.Free.Editable());
    end;

    local procedure ReadRowCard(var Host: TestPage "NB PLS Card")
    begin
        Reads += ' ' + YN(Host.Plain.Quantity.Editable()) + YN(Host.Plain.Quantity.Enabled()) + YN(Host.Plain.Free.Editable());
        Reads += ' ' + YN(Host.EdRec.Quantity.Editable()) + YN(Host.EdRec.Quantity.Enabled()) + YN(Host.EdRec.Free.Editable());
    end;

    local procedure UseCard(var Host: TestPage "NB PLS Card")
    begin
        if ReadsRow then
            ReadRowCard(Host);
        if ReadsBefore then
            ReadCard(Host);
        if Reopens then begin
            Host.Reopen.Invoke();
            ReadCard(Host);
        end;
        Reads += ' ' + Host.No.Value() + ' ' + YN(Host.Editable());
    end;

    [ModalPageHandler]
    procedure ModalCard(var Host: TestPage "NB PLS Card")
    begin
        UseCard(Host);
    end;

    [PageHandler]
    procedure HandleCard(var Host: TestPage "NB PLS Card")
    begin
        UseCard(Host);
    end;

    local procedure ReadDocument(var Host: TestPage "NB PLS Document")
    begin
        Reads += ' ' + YN(Host.EdStatus.Quantity.Editable()) + YN(Host.EdStatus.Quantity.Enabled()) + YN(Host.EdStatus.Free.Editable());
        Reads += ' ' + YN(Host.EdShown.Quantity.Editable()) + YN(Host.EdShown.Quantity.Enabled()) + YN(Host.EdShown.Free.Editable());
    end;

    local procedure ReadRowDocument(var Host: TestPage "NB PLS Document")
    begin
        Reads += ' ' + YN(Host.Plain.Quantity.Editable()) + YN(Host.Plain.Quantity.Enabled()) + YN(Host.Plain.Free.Editable());
        Reads += ' ' + YN(Host.EdRec.Quantity.Editable()) + YN(Host.EdRec.Quantity.Enabled()) + YN(Host.EdRec.Free.Editable());
    end;

    local procedure UseDocument(var Host: TestPage "NB PLS Document")
    begin
        if ReadsRow then
            ReadRowDocument(Host);
        if ReadsBefore then
            ReadDocument(Host);
        if Reopens then begin
            Host.Reopen.Invoke();
            ReadDocument(Host);
        end;
        Reads += ' ' + Host.No.Value() + ' ' + YN(Host.Editable());
    end;

    [ModalPageHandler]
    procedure ModalDocument(var Host: TestPage "NB PLS Document")
    begin
        UseDocument(Host);
    end;

    [PageHandler]
    procedure HandleDocument(var Host: TestPage "NB PLS Document")
    begin
        UseDocument(Host);
    end;

    [Test]
    procedure PartRoute_Card_OpenEdit_Read()
    var
        Host: TestPage "NB PLS Card";
    begin
        Initialize(false, true, false);
        Host.OpenEdit();
        UseCard(Host);
        Host.Close();
        Check(' NYN NYN H1 Y');
    end;

    [Test]
    procedure PartRoute_Card_OpenEdit_Reopen()
    var
        Host: TestPage "NB PLS Card";
    begin
        Initialize(false, false, true);
        Host.OpenEdit();
        UseCard(Host);
        Host.Close();
        Check(' YYY YYY H1 Y');
    end;

    [Test]
    procedure PartRoute_Card_OpenEdit_ReadReopen()
    var
        Host: TestPage "NB PLS Card";
    begin
        Initialize(false, true, true);
        Host.OpenEdit();
        UseCard(Host);
        Host.Close();
        Check(' NYN NYN YYY YYY H1 Y');
    end;

    [Test]
    procedure PartRoute_Card_OpenEdit_OpenRow()
    var
        Host: TestPage "NB PLS Card";
    begin
        Initialize(true, true, true);
        Host.OpenEdit();
        UseCard(Host);
        Host.Close();
        Check(' NYN NYN NYN NYN H1 Y');
    end;

    [Test]
    procedure PartRoute_Card_OpenEdit_RowOn()
    var
        Host: TestPage "NB PLS Card";
    begin
        InitializeRowOn();
        Host.OpenEdit();
        UseCard(Host);
        Host.Close();
        Check(' NYN YYY H1 Y');
    end;

    [Test]
    procedure PartRoute_Card_OpenView_Read()
    var
        Host: TestPage "NB PLS Card";
    begin
        Initialize(false, true, false);
        Host.OpenView();
        UseCard(Host);
        Host.Close();
        Check(' NYN NYN H1 N');
    end;

    [Test]
    procedure PartRoute_Card_OpenView_Reopen()
    var
        Host: TestPage "NB PLS Card";
    begin
        Initialize(false, false, true);
        Host.OpenView();
        UseCard(Host);
        Host.Close();
        Check(' NYY NYY H1 N');
    end;

    [Test]
    procedure PartRoute_Card_OpenView_ReadReopen()
    var
        Host: TestPage "NB PLS Card";
    begin
        Initialize(false, true, true);
        Host.OpenView();
        UseCard(Host);
        Host.Close();
        Check(' NYN NYN NYY NYY H1 N');
    end;

    [Test]
    procedure PartRoute_Card_OpenView_OpenRow()
    var
        Host: TestPage "NB PLS Card";
    begin
        Initialize(true, true, true);
        Host.OpenView();
        UseCard(Host);
        Host.Close();
        Check(' NYY NYY NYY NYY H1 N');
    end;

    [Test]
    procedure PartRoute_Card_OpenView_RowOn()
    var
        Host: TestPage "NB PLS Card";
    begin
        InitializeRowOn();
        Host.OpenView();
        UseCard(Host);
        Host.Close();
        Check(' NYY NYY H1 N');
    end;

    [Test]
    [HandlerFunctions('ModalCard')]
    procedure PartRoute_Card_RunModalRec_Read()
    var
        Head: Record "NB PLS Head";
    begin
        Initialize(false, true, false);
        Head.Get('H1');
        Page.RunModal(Page::"NB PLS Card", Head);
        Check(' NYN NYN H1 Y');
    end;

    [Test]
    [HandlerFunctions('ModalCard')]
    procedure PartRoute_Card_RunModalRec_Reopen()
    var
        Head: Record "NB PLS Head";
    begin
        Initialize(false, false, true);
        Head.Get('H1');
        Page.RunModal(Page::"NB PLS Card", Head);
        Check(' YYY YYY H1 Y');
    end;

    [Test]
    [HandlerFunctions('ModalCard')]
    procedure PartRoute_Card_RunModalRec_ReadReopen()
    var
        Head: Record "NB PLS Head";
    begin
        Initialize(false, true, true);
        Head.Get('H1');
        Page.RunModal(Page::"NB PLS Card", Head);
        Check(' NYN NYN YYY YYY H1 Y');
    end;

    [Test]
    [HandlerFunctions('ModalCard')]
    procedure PartRoute_Card_RunModalRec_OpenRow()
    var
        Head: Record "NB PLS Head";
    begin
        Initialize(true, true, true);
        Head.Get('H1');
        Page.RunModal(Page::"NB PLS Card", Head);
        Check(' NYN NYN NYN NYN H1 Y');
    end;

    [Test]
    [HandlerFunctions('ModalCard')]
    procedure PartRoute_Card_RunModalRec_RowOn()
    var
        Head: Record "NB PLS Head";
    begin
        InitializeRowOn();
        Head.Get('H1');
        Page.RunModal(Page::"NB PLS Card", Head);
        Check(' NYN YYY H1 Y');
    end;

    [Test]
    [HandlerFunctions('ModalCard')]
    procedure PartRoute_Card_RunModal_Read()
    begin
        Initialize(false, true, false);
        Page.RunModal(Page::"NB PLS Card");
        Check(' NYN NYN H1 Y');
    end;

    [Test]
    [HandlerFunctions('ModalCard')]
    procedure PartRoute_Card_RunModal_Reopen()
    begin
        Initialize(false, false, true);
        Page.RunModal(Page::"NB PLS Card");
        Check(' YYY YYY H1 Y');
    end;

    [Test]
    [HandlerFunctions('ModalCard')]
    procedure PartRoute_Card_RunModal_ReadReopen()
    begin
        Initialize(false, true, true);
        Page.RunModal(Page::"NB PLS Card");
        Check(' NYN NYN YYY YYY H1 Y');
    end;

    [Test]
    [HandlerFunctions('ModalCard')]
    procedure PartRoute_Card_RunModal_OpenRow()
    begin
        Initialize(true, true, true);
        Page.RunModal(Page::"NB PLS Card");
        Check(' NYN NYN NYN NYN H1 Y');
    end;

    [Test]
    [HandlerFunctions('ModalCard')]
    procedure PartRoute_Card_RunModal_RowOn()
    begin
        InitializeRowOn();
        Page.RunModal(Page::"NB PLS Card");
        Check(' NYN YYY H1 Y');
    end;

    [Test]
    [HandlerFunctions('ModalCard')]
    procedure PartRoute_Card_Variable_Read()
    var
        HostPage: Page "NB PLS Card";
    begin
        Initialize(false, true, false);
        HostPage.RunModal();
        Check(' NYN NYN H1 Y');
    end;

    [Test]
    [HandlerFunctions('ModalCard')]
    procedure PartRoute_Card_Variable_Reopen()
    var
        HostPage: Page "NB PLS Card";
    begin
        Initialize(false, false, true);
        HostPage.RunModal();
        Check(' YYY YYY H1 Y');
    end;

    [Test]
    [HandlerFunctions('ModalCard')]
    procedure PartRoute_Card_Variable_ReadReopen()
    var
        HostPage: Page "NB PLS Card";
    begin
        Initialize(false, true, true);
        HostPage.RunModal();
        Check(' NYN NYN YYY YYY H1 Y');
    end;

    [Test]
    [HandlerFunctions('ModalCard')]
    procedure PartRoute_Card_Variable_OpenRow()
    var
        HostPage: Page "NB PLS Card";
    begin
        Initialize(true, true, true);
        HostPage.RunModal();
        Check(' NYN NYN NYN NYN H1 Y');
    end;

    [Test]
    [HandlerFunctions('ModalCard')]
    procedure PartRoute_Card_Variable_RowOn()
    var
        HostPage: Page "NB PLS Card";
    begin
        InitializeRowOn();
        HostPage.RunModal();
        Check(' NYN YYY H1 Y');
    end;

    [Test]
    [HandlerFunctions('ModalCard')]
    procedure PartRoute_Card_VariableRec_Read()
    var
        Head: Record "NB PLS Head";
        HostPage: Page "NB PLS Card";
    begin
        Initialize(false, true, false);
        Head.Get('H1');
        HostPage.SetRecord(Head);
        HostPage.RunModal();
        Check(' NYN NYN H1 Y');
    end;

    [Test]
    [HandlerFunctions('ModalCard')]
    procedure PartRoute_Card_VariableRec_Reopen()
    var
        Head: Record "NB PLS Head";
        HostPage: Page "NB PLS Card";
    begin
        Initialize(false, false, true);
        Head.Get('H1');
        HostPage.SetRecord(Head);
        HostPage.RunModal();
        Check(' YYY YYY H1 Y');
    end;

    [Test]
    [HandlerFunctions('ModalCard')]
    procedure PartRoute_Card_VariableRec_ReadReopen()
    var
        Head: Record "NB PLS Head";
        HostPage: Page "NB PLS Card";
    begin
        Initialize(false, true, true);
        Head.Get('H1');
        HostPage.SetRecord(Head);
        HostPage.RunModal();
        Check(' NYN NYN YYY YYY H1 Y');
    end;

    [Test]
    [HandlerFunctions('ModalCard')]
    procedure PartRoute_Card_VariableRec_OpenRow()
    var
        Head: Record "NB PLS Head";
        HostPage: Page "NB PLS Card";
    begin
        Initialize(true, true, true);
        Head.Get('H1');
        HostPage.SetRecord(Head);
        HostPage.RunModal();
        Check(' NYN NYN NYN NYN H1 Y');
    end;

    [Test]
    [HandlerFunctions('ModalCard')]
    procedure PartRoute_Card_VariableRec_RowOn()
    var
        Head: Record "NB PLS Head";
        HostPage: Page "NB PLS Card";
    begin
        InitializeRowOn();
        Head.Get('H1');
        HostPage.SetRecord(Head);
        HostPage.RunModal();
        Check(' NYN YYY H1 Y');
    end;

    [Test]
    [HandlerFunctions('ModalCard')]
    procedure PartRoute_Card_LookupMode_Read()
    var
        HostPage: Page "NB PLS Card";
    begin
        Initialize(false, true, false);
        HostPage.LookupMode(true);
        HostPage.RunModal();
        Check(' NYN NYN H1 Y');
    end;

    [Test]
    [HandlerFunctions('ModalCard')]
    procedure PartRoute_Card_LookupMode_Reopen()
    var
        HostPage: Page "NB PLS Card";
    begin
        Initialize(false, false, true);
        HostPage.LookupMode(true);
        HostPage.RunModal();
        Check(' YYY YYY H1 Y');
    end;

    [Test]
    [HandlerFunctions('ModalCard')]
    procedure PartRoute_Card_LookupMode_ReadReopen()
    var
        HostPage: Page "NB PLS Card";
    begin
        Initialize(false, true, true);
        HostPage.LookupMode(true);
        HostPage.RunModal();
        Check(' NYN NYN YYY YYY H1 Y');
    end;

    [Test]
    [HandlerFunctions('ModalCard')]
    procedure PartRoute_Card_LookupMode_OpenRow()
    var
        HostPage: Page "NB PLS Card";
    begin
        Initialize(true, true, true);
        HostPage.LookupMode(true);
        HostPage.RunModal();
        Check(' YYY YYY YYY YYY H1 Y');
    end;

    [Test]
    [HandlerFunctions('ModalCard')]
    procedure PartRoute_Card_LookupMode_RowOn()
    var
        HostPage: Page "NB PLS Card";
    begin
        InitializeRowOn();
        HostPage.LookupMode(true);
        HostPage.RunModal();
        Check(' YYY YYY H1 Y');
    end;

    [Test]
    [HandlerFunctions('ModalCard')]
    procedure PartRoute_Card_LookupModeRec_Read()
    var
        Head: Record "NB PLS Head";
        HostPage: Page "NB PLS Card";
    begin
        Initialize(false, true, false);
        Head.Get('H1');
        HostPage.LookupMode(true);
        HostPage.SetRecord(Head);
        HostPage.RunModal();
        Check(' NYN NYN H1 Y');
    end;

    [Test]
    [HandlerFunctions('ModalCard')]
    procedure PartRoute_Card_LookupModeRec_Reopen()
    var
        Head: Record "NB PLS Head";
        HostPage: Page "NB PLS Card";
    begin
        Initialize(false, false, true);
        Head.Get('H1');
        HostPage.LookupMode(true);
        HostPage.SetRecord(Head);
        HostPage.RunModal();
        Check(' YYY YYY H1 Y');
    end;

    [Test]
    [HandlerFunctions('ModalCard')]
    procedure PartRoute_Card_LookupModeRec_ReadReopen()
    var
        Head: Record "NB PLS Head";
        HostPage: Page "NB PLS Card";
    begin
        Initialize(false, true, true);
        Head.Get('H1');
        HostPage.LookupMode(true);
        HostPage.SetRecord(Head);
        HostPage.RunModal();
        Check(' NYN NYN YYY YYY H1 Y');
    end;

    [Test]
    [HandlerFunctions('ModalCard')]
    procedure PartRoute_Card_LookupModeRec_OpenRow()
    var
        Head: Record "NB PLS Head";
        HostPage: Page "NB PLS Card";
    begin
        Initialize(true, true, true);
        Head.Get('H1');
        HostPage.LookupMode(true);
        HostPage.SetRecord(Head);
        HostPage.RunModal();
        Check(' YYY YYY YYY YYY H1 Y');
    end;

    [Test]
    [HandlerFunctions('ModalCard')]
    procedure PartRoute_Card_LookupModeRec_RowOn()
    var
        Head: Record "NB PLS Head";
        HostPage: Page "NB PLS Card";
    begin
        InitializeRowOn();
        Head.Get('H1');
        HostPage.LookupMode(true);
        HostPage.SetRecord(Head);
        HostPage.RunModal();
        Check(' YYY YYY H1 Y');
    end;

    [Test]
    [HandlerFunctions('ModalCard')]
    procedure PartRoute_Card_LookupModeLocked_Read()
    var
        HostPage: Page "NB PLS Card";
    begin
        Initialize(false, true, false);
        HostPage.LookupMode(true);
        HostPage.Editable(false);
        HostPage.RunModal();
        Check(' NYN NYN H1 N');
    end;

    [Test]
    [HandlerFunctions('ModalCard')]
    procedure PartRoute_Card_LookupModeLocked_Reopen()
    var
        HostPage: Page "NB PLS Card";
    begin
        Initialize(false, false, true);
        HostPage.LookupMode(true);
        HostPage.Editable(false);
        HostPage.RunModal();
        Check(' YYY YYY H1 N');
    end;

    [Test]
    [HandlerFunctions('ModalCard')]
    procedure PartRoute_Card_LookupModeLocked_ReadReopen()
    var
        HostPage: Page "NB PLS Card";
    begin
        Initialize(false, true, true);
        HostPage.LookupMode(true);
        HostPage.Editable(false);
        HostPage.RunModal();
        Check(' NYN NYN YYY YYY H1 N');
    end;

    [Test]
    [HandlerFunctions('ModalCard')]
    procedure PartRoute_Card_LookupModeLocked_OpenRow()
    var
        HostPage: Page "NB PLS Card";
    begin
        Initialize(true, true, true);
        HostPage.LookupMode(true);
        HostPage.Editable(false);
        HostPage.RunModal();
        Check(' YYY YYY YYY YYY H1 N');
    end;

    [Test]
    [HandlerFunctions('ModalCard')]
    procedure PartRoute_Card_LookupModeLocked_RowOn()
    var
        HostPage: Page "NB PLS Card";
    begin
        InitializeRowOn();
        HostPage.LookupMode(true);
        HostPage.Editable(false);
        HostPage.RunModal();
        Check(' YYY YYY H1 N');
    end;

    [Test]
    [HandlerFunctions('HandleCard')]
    procedure PartRoute_Card_LookupModeRun_Read()
    var
        HostPage: Page "NB PLS Card";
    begin
        Initialize(false, true, false);
        HostPage.LookupMode(true);
        HostPage.Run();
        Check(' NYN NYN H1 Y');
    end;

    [Test]
    [HandlerFunctions('HandleCard')]
    procedure PartRoute_Card_LookupModeRun_Reopen()
    var
        HostPage: Page "NB PLS Card";
    begin
        Initialize(false, false, true);
        HostPage.LookupMode(true);
        HostPage.Run();
        Check(' YYY YYY H1 Y');
    end;

    [Test]
    [HandlerFunctions('HandleCard')]
    procedure PartRoute_Card_LookupModeRun_ReadReopen()
    var
        HostPage: Page "NB PLS Card";
    begin
        Initialize(false, true, true);
        HostPage.LookupMode(true);
        HostPage.Run();
        Check(' NYN NYN YYY YYY H1 Y');
    end;

    [Test]
    [HandlerFunctions('HandleCard')]
    procedure PartRoute_Card_LookupModeRun_OpenRow()
    var
        HostPage: Page "NB PLS Card";
    begin
        Initialize(true, true, true);
        HostPage.LookupMode(true);
        HostPage.Run();
        Check(' YYY YYY YYY YYY H1 Y');
    end;

    [Test]
    [HandlerFunctions('HandleCard')]
    procedure PartRoute_Card_LookupModeRun_RowOn()
    var
        HostPage: Page "NB PLS Card";
    begin
        InitializeRowOn();
        HostPage.LookupMode(true);
        HostPage.Run();
        Check(' YYY YYY H1 Y');
    end;

    [Test]
    [HandlerFunctions('ModalCard')]
    procedure PartRoute_Card_VariableLocked_Read()
    var
        HostPage: Page "NB PLS Card";
    begin
        Initialize(false, true, false);
        HostPage.Editable(false);
        HostPage.RunModal();
        Check(' NYN NYN H1 N');
    end;

    [Test]
    [HandlerFunctions('ModalCard')]
    procedure PartRoute_Card_VariableLocked_Reopen()
    var
        HostPage: Page "NB PLS Card";
    begin
        Initialize(false, false, true);
        HostPage.Editable(false);
        HostPage.RunModal();
        Check(' NYY NYY H1 N');
    end;

    [Test]
    [HandlerFunctions('ModalCard')]
    procedure PartRoute_Card_VariableLocked_ReadReopen()
    var
        HostPage: Page "NB PLS Card";
    begin
        Initialize(false, true, true);
        HostPage.Editable(false);
        HostPage.RunModal();
        Check(' NYN NYN NYY NYY H1 N');
    end;

    [Test]
    [HandlerFunctions('ModalCard')]
    procedure PartRoute_Card_VariableLocked_OpenRow()
    var
        HostPage: Page "NB PLS Card";
    begin
        Initialize(true, true, true);
        HostPage.Editable(false);
        HostPage.RunModal();
        Check(' NYY NYY NYY NYY H1 N');
    end;

    [Test]
    [HandlerFunctions('ModalCard')]
    procedure PartRoute_Card_VariableLocked_RowOn()
    var
        HostPage: Page "NB PLS Card";
    begin
        InitializeRowOn();
        HostPage.Editable(false);
        HostPage.RunModal();
        Check(' NYY NYY H1 N');
    end;

    [Test]
    [HandlerFunctions('HandleCard')]
    procedure PartRoute_Card_RunHandler_Read()
    begin
        Initialize(false, true, false);
        Page.Run(Page::"NB PLS Card");
        Check(' NYN NYN H1 Y');
    end;

    [Test]
    [HandlerFunctions('HandleCard')]
    procedure PartRoute_Card_RunHandler_Reopen()
    begin
        Initialize(false, false, true);
        Page.Run(Page::"NB PLS Card");
        Check(' YYY YYY H1 Y');
    end;

    [Test]
    [HandlerFunctions('HandleCard')]
    procedure PartRoute_Card_RunHandler_ReadReopen()
    begin
        Initialize(false, true, true);
        Page.Run(Page::"NB PLS Card");
        Check(' NYN NYN YYY YYY H1 Y');
    end;

    [Test]
    [HandlerFunctions('HandleCard')]
    procedure PartRoute_Card_RunHandler_OpenRow()
    begin
        Initialize(true, true, true);
        Page.Run(Page::"NB PLS Card");
        Check(' NYN NYN NYN NYN H1 Y');
    end;

    [Test]
    [HandlerFunctions('HandleCard')]
    procedure PartRoute_Card_RunHandler_RowOn()
    begin
        InitializeRowOn();
        Page.Run(Page::"NB PLS Card");
        Check(' NYN YYY H1 Y');
    end;

    [Test]
    [HandlerFunctions('HandleCard')]
    procedure PartRoute_Card_RunRecHandler_Read()
    var
        Head: Record "NB PLS Head";
    begin
        Initialize(false, true, false);
        Head.Get('H1');
        Page.Run(Page::"NB PLS Card", Head);
        Check(' NYN NYN H1 Y');
    end;

    [Test]
    [HandlerFunctions('HandleCard')]
    procedure PartRoute_Card_RunRecHandler_Reopen()
    var
        Head: Record "NB PLS Head";
    begin
        Initialize(false, false, true);
        Head.Get('H1');
        Page.Run(Page::"NB PLS Card", Head);
        Check(' YYY YYY H1 Y');
    end;

    [Test]
    [HandlerFunctions('HandleCard')]
    procedure PartRoute_Card_RunRecHandler_ReadReopen()
    var
        Head: Record "NB PLS Head";
    begin
        Initialize(false, true, true);
        Head.Get('H1');
        Page.Run(Page::"NB PLS Card", Head);
        Check(' NYN NYN YYY YYY H1 Y');
    end;

    [Test]
    [HandlerFunctions('HandleCard')]
    procedure PartRoute_Card_RunRecHandler_OpenRow()
    var
        Head: Record "NB PLS Head";
    begin
        Initialize(true, true, true);
        Head.Get('H1');
        Page.Run(Page::"NB PLS Card", Head);
        Check(' NYN NYN NYN NYN H1 Y');
    end;

    [Test]
    [HandlerFunctions('HandleCard')]
    procedure PartRoute_Card_RunRecHandler_RowOn()
    var
        Head: Record "NB PLS Head";
    begin
        InitializeRowOn();
        Head.Get('H1');
        Page.Run(Page::"NB PLS Card", Head);
        Check(' NYN YYY H1 Y');
    end;

    [Test]
    procedure PartRoute_Card_RunTrap_Read()
    var
        Host: TestPage "NB PLS Card";
    begin
        Initialize(false, true, false);
        Host.Trap();
        Page.Run(Page::"NB PLS Card");
        UseCard(Host);
        Host.Close();
        Check(' NYN NYN H1 Y');
    end;

    [Test]
    procedure PartRoute_Card_RunTrap_Reopen()
    var
        Host: TestPage "NB PLS Card";
    begin
        Initialize(false, false, true);
        Host.Trap();
        Page.Run(Page::"NB PLS Card");
        UseCard(Host);
        Host.Close();
        Check(' YYY YYY H1 Y');
    end;

    [Test]
    procedure PartRoute_Card_RunTrap_ReadReopen()
    var
        Host: TestPage "NB PLS Card";
    begin
        Initialize(false, true, true);
        Host.Trap();
        Page.Run(Page::"NB PLS Card");
        UseCard(Host);
        Host.Close();
        Check(' NYN NYN YYY YYY H1 Y');
    end;

    [Test]
    procedure PartRoute_Card_RunTrap_OpenRow()
    var
        Host: TestPage "NB PLS Card";
    begin
        Initialize(true, true, true);
        Host.Trap();
        Page.Run(Page::"NB PLS Card");
        UseCard(Host);
        Host.Close();
        Check(' NYN NYN NYN NYN H1 Y');
    end;

    [Test]
    procedure PartRoute_Card_RunTrap_RowOn()
    var
        Host: TestPage "NB PLS Card";
    begin
        InitializeRowOn();
        Host.Trap();
        Page.Run(Page::"NB PLS Card");
        UseCard(Host);
        Host.Close();
        Check(' NYN YYY H1 Y');
    end;

    [Test]
    procedure PartRoute_Card_RunRecTrap_Read()
    var
        Head: Record "NB PLS Head";
        Host: TestPage "NB PLS Card";
    begin
        Initialize(false, true, false);
        Head.Get('H1');
        Host.Trap();
        Page.Run(Page::"NB PLS Card", Head);
        UseCard(Host);
        Host.Close();
        Check(' NYN NYN H1 Y');
    end;

    [Test]
    procedure PartRoute_Card_RunRecTrap_Reopen()
    var
        Head: Record "NB PLS Head";
        Host: TestPage "NB PLS Card";
    begin
        Initialize(false, false, true);
        Head.Get('H1');
        Host.Trap();
        Page.Run(Page::"NB PLS Card", Head);
        UseCard(Host);
        Host.Close();
        Check(' YYY YYY H1 Y');
    end;

    [Test]
    procedure PartRoute_Card_RunRecTrap_ReadReopen()
    var
        Head: Record "NB PLS Head";
        Host: TestPage "NB PLS Card";
    begin
        Initialize(false, true, true);
        Head.Get('H1');
        Host.Trap();
        Page.Run(Page::"NB PLS Card", Head);
        UseCard(Host);
        Host.Close();
        Check(' NYN NYN YYY YYY H1 Y');
    end;

    [Test]
    procedure PartRoute_Card_RunRecTrap_OpenRow()
    var
        Head: Record "NB PLS Head";
        Host: TestPage "NB PLS Card";
    begin
        Initialize(true, true, true);
        Head.Get('H1');
        Host.Trap();
        Page.Run(Page::"NB PLS Card", Head);
        UseCard(Host);
        Host.Close();
        Check(' NYN NYN NYN NYN H1 Y');
    end;

    [Test]
    procedure PartRoute_Card_RunRecTrap_RowOn()
    var
        Head: Record "NB PLS Head";
        Host: TestPage "NB PLS Card";
    begin
        InitializeRowOn();
        Head.Get('H1');
        Host.Trap();
        Page.Run(Page::"NB PLS Card", Head);
        UseCard(Host);
        Host.Close();
        Check(' NYN YYY H1 Y');
    end;

    [Test]
    [HandlerFunctions('HandleCard')]
    procedure PartRoute_Card_VariableRun_Read()
    var
        HostPage: Page "NB PLS Card";
    begin
        Initialize(false, true, false);
        HostPage.Run();
        Check(' NYN NYN H1 Y');
    end;

    [Test]
    [HandlerFunctions('HandleCard')]
    procedure PartRoute_Card_VariableRun_Reopen()
    var
        HostPage: Page "NB PLS Card";
    begin
        Initialize(false, false, true);
        HostPage.Run();
        Check(' YYY YYY H1 Y');
    end;

    [Test]
    [HandlerFunctions('HandleCard')]
    procedure PartRoute_Card_VariableRun_ReadReopen()
    var
        HostPage: Page "NB PLS Card";
    begin
        Initialize(false, true, true);
        HostPage.Run();
        Check(' NYN NYN YYY YYY H1 Y');
    end;

    [Test]
    [HandlerFunctions('HandleCard')]
    procedure PartRoute_Card_VariableRun_OpenRow()
    var
        HostPage: Page "NB PLS Card";
    begin
        Initialize(true, true, true);
        HostPage.Run();
        Check(' NYN NYN NYN NYN H1 Y');
    end;

    [Test]
    [HandlerFunctions('HandleCard')]
    procedure PartRoute_Card_VariableRun_RowOn()
    var
        HostPage: Page "NB PLS Card";
    begin
        InitializeRowOn();
        HostPage.Run();
        Check(' NYN YYY H1 Y');
    end;

    [Test]
    [HandlerFunctions('HandleCard')]
    procedure PartRoute_Card_Action_Read()
    var
        Caller: TestPage "NB PLS Caller";
    begin
        Initialize(false, true, false);
        Caller.OpenEdit();
        Caller.RunCard.Invoke();
        Caller.Close();
        Check(' NYN NYN H1 Y');
    end;

    [Test]
    [HandlerFunctions('HandleCard')]
    procedure PartRoute_Card_Action_Reopen()
    var
        Caller: TestPage "NB PLS Caller";
    begin
        Initialize(false, false, true);
        Caller.OpenEdit();
        Caller.RunCard.Invoke();
        Caller.Close();
        Check(' YYY YYY H1 Y');
    end;

    [Test]
    [HandlerFunctions('HandleCard')]
    procedure PartRoute_Card_Action_ReadReopen()
    var
        Caller: TestPage "NB PLS Caller";
    begin
        Initialize(false, true, true);
        Caller.OpenEdit();
        Caller.RunCard.Invoke();
        Caller.Close();
        Check(' NYN NYN YYY YYY H1 Y');
    end;

    [Test]
    [HandlerFunctions('HandleCard')]
    procedure PartRoute_Card_Action_OpenRow()
    var
        Caller: TestPage "NB PLS Caller";
    begin
        Initialize(true, true, true);
        Caller.OpenEdit();
        Caller.RunCard.Invoke();
        Caller.Close();
        Check(' NYN NYN NYN NYN H1 Y');
    end;

    [Test]
    [HandlerFunctions('HandleCard')]
    procedure PartRoute_Card_Action_RowOn()
    var
        Caller: TestPage "NB PLS Caller";
    begin
        InitializeRowOn();
        Caller.OpenEdit();
        Caller.RunCard.Invoke();
        Caller.Close();
        Check(' NYN YYY H1 Y');
    end;

    [Test]
    procedure PartRoute_Card_ActionTrap_Read()
    var
        Host: TestPage "NB PLS Card";
        Caller: TestPage "NB PLS Caller";
    begin
        Initialize(false, true, false);
        Caller.OpenEdit();
        Host.Trap();
        Caller.RunCard.Invoke();
        UseCard(Host);
        Host.Close();
        Caller.Close();
        Check(' NYN NYN H1 Y');
    end;

    [Test]
    procedure PartRoute_Card_ActionTrap_Reopen()
    var
        Host: TestPage "NB PLS Card";
        Caller: TestPage "NB PLS Caller";
    begin
        Initialize(false, false, true);
        Caller.OpenEdit();
        Host.Trap();
        Caller.RunCard.Invoke();
        UseCard(Host);
        Host.Close();
        Caller.Close();
        Check(' YYY YYY H1 Y');
    end;

    [Test]
    procedure PartRoute_Card_ActionTrap_ReadReopen()
    var
        Host: TestPage "NB PLS Card";
        Caller: TestPage "NB PLS Caller";
    begin
        Initialize(false, true, true);
        Caller.OpenEdit();
        Host.Trap();
        Caller.RunCard.Invoke();
        UseCard(Host);
        Host.Close();
        Caller.Close();
        Check(' NYN NYN YYY YYY H1 Y');
    end;

    [Test]
    procedure PartRoute_Card_ActionTrap_OpenRow()
    var
        Host: TestPage "NB PLS Card";
        Caller: TestPage "NB PLS Caller";
    begin
        Initialize(true, true, true);
        Caller.OpenEdit();
        Host.Trap();
        Caller.RunCard.Invoke();
        UseCard(Host);
        Host.Close();
        Caller.Close();
        Check(' NYN NYN NYN NYN H1 Y');
    end;

    [Test]
    procedure PartRoute_Card_ActionTrap_RowOn()
    var
        Host: TestPage "NB PLS Card";
        Caller: TestPage "NB PLS Caller";
    begin
        InitializeRowOn();
        Caller.OpenEdit();
        Host.Trap();
        Caller.RunCard.Invoke();
        UseCard(Host);
        Host.Close();
        Caller.Close();
        Check(' NYN YYY H1 Y');
    end;

    [Test]
    [HandlerFunctions('HandleCard')]
    procedure PartRoute_Card_ActionLink_Read()
    var
        Caller: TestPage "NB PLS Caller";
    begin
        Initialize(false, true, false);
        Caller.OpenEdit();
        Caller.LinkCard.Invoke();
        Caller.Close();
        Check(' NYN NYN H1 Y');
    end;

    [Test]
    [HandlerFunctions('HandleCard')]
    procedure PartRoute_Card_ActionLink_Reopen()
    var
        Caller: TestPage "NB PLS Caller";
    begin
        Initialize(false, false, true);
        Caller.OpenEdit();
        Caller.LinkCard.Invoke();
        Caller.Close();
        Check(' YYY YYY H1 Y');
    end;

    [Test]
    [HandlerFunctions('HandleCard')]
    procedure PartRoute_Card_ActionLink_ReadReopen()
    var
        Caller: TestPage "NB PLS Caller";
    begin
        Initialize(false, true, true);
        Caller.OpenEdit();
        Caller.LinkCard.Invoke();
        Caller.Close();
        Check(' NYN NYN YYY YYY H1 Y');
    end;

    [Test]
    [HandlerFunctions('HandleCard')]
    procedure PartRoute_Card_ActionLink_OpenRow()
    var
        Caller: TestPage "NB PLS Caller";
    begin
        Initialize(true, true, true);
        Caller.OpenEdit();
        Caller.LinkCard.Invoke();
        Caller.Close();
        Check(' NYN NYN NYN NYN H1 Y');
    end;

    [Test]
    [HandlerFunctions('HandleCard')]
    procedure PartRoute_Card_ActionLink_RowOn()
    var
        Caller: TestPage "NB PLS Caller";
    begin
        InitializeRowOn();
        Caller.OpenEdit();
        Caller.LinkCard.Invoke();
        Caller.Close();
        Check(' NYN YYY H1 Y');
    end;

    [Test]
    [HandlerFunctions('HandleCard')]
    procedure PartRoute_Card_ActionOnRec_Read()
    var
        Caller: TestPage "NB PLS Caller";
    begin
        Initialize(false, true, false);
        Caller.OpenEdit();
        Caller.OnRecCard.Invoke();
        Caller.Close();
        Check(' NYN NYN H1 Y');
    end;

    [Test]
    [HandlerFunctions('HandleCard')]
    procedure PartRoute_Card_ActionOnRec_Reopen()
    var
        Caller: TestPage "NB PLS Caller";
    begin
        Initialize(false, false, true);
        Caller.OpenEdit();
        Caller.OnRecCard.Invoke();
        Caller.Close();
        Check(' YYY YYY H1 Y');
    end;

    [Test]
    [HandlerFunctions('HandleCard')]
    procedure PartRoute_Card_ActionOnRec_ReadReopen()
    var
        Caller: TestPage "NB PLS Caller";
    begin
        Initialize(false, true, true);
        Caller.OpenEdit();
        Caller.OnRecCard.Invoke();
        Caller.Close();
        Check(' NYN NYN YYY YYY H1 Y');
    end;

    [Test]
    [HandlerFunctions('HandleCard')]
    procedure PartRoute_Card_ActionOnRec_OpenRow()
    var
        Caller: TestPage "NB PLS Caller";
    begin
        Initialize(true, true, true);
        Caller.OpenEdit();
        Caller.OnRecCard.Invoke();
        Caller.Close();
        Check(' NYN NYN NYN NYN H1 Y');
    end;

    [Test]
    [HandlerFunctions('HandleCard')]
    procedure PartRoute_Card_ActionOnRec_RowOn()
    var
        Caller: TestPage "NB PLS Caller";
    begin
        InitializeRowOn();
        Caller.OpenEdit();
        Caller.OnRecCard.Invoke();
        Caller.Close();
        Check(' NYN YYY H1 Y');
    end;

    [Test]
    procedure PartRoute_Document_OpenEdit_Read()
    var
        Host: TestPage "NB PLS Document";
    begin
        Initialize(false, true, false);
        Host.OpenEdit();
        UseDocument(Host);
        Host.Close();
        Check(' NYN NYN H1 Y');
    end;

    [Test]
    procedure PartRoute_Document_OpenEdit_Reopen()
    var
        Host: TestPage "NB PLS Document";
    begin
        Initialize(false, false, true);
        Host.OpenEdit();
        UseDocument(Host);
        Host.Close();
        Check(' YYY YYY H1 Y');
    end;

    [Test]
    procedure PartRoute_Document_OpenEdit_ReadReopen()
    var
        Host: TestPage "NB PLS Document";
    begin
        Initialize(false, true, true);
        Host.OpenEdit();
        UseDocument(Host);
        Host.Close();
        Check(' NYN NYN YYY YYY H1 Y');
    end;

    [Test]
    procedure PartRoute_Document_OpenEdit_OpenRow()
    var
        Host: TestPage "NB PLS Document";
    begin
        Initialize(true, true, true);
        Host.OpenEdit();
        UseDocument(Host);
        Host.Close();
        Check(' NYN NYN NYN NYN H1 Y');
    end;

    [Test]
    procedure PartRoute_Document_OpenEdit_RowOn()
    var
        Host: TestPage "NB PLS Document";
    begin
        InitializeRowOn();
        Host.OpenEdit();
        UseDocument(Host);
        Host.Close();
        Check(' NYN YYY H1 Y');
    end;

    [Test]
    procedure PartRoute_Document_OpenView_Read()
    var
        Host: TestPage "NB PLS Document";
    begin
        Initialize(false, true, false);
        Host.OpenView();
        UseDocument(Host);
        Host.Close();
        Check(' NYN NYN H1 N');
    end;

    [Test]
    procedure PartRoute_Document_OpenView_Reopen()
    var
        Host: TestPage "NB PLS Document";
    begin
        Initialize(false, false, true);
        Host.OpenView();
        UseDocument(Host);
        Host.Close();
        Check(' NYY NYY H1 N');
    end;

    [Test]
    procedure PartRoute_Document_OpenView_ReadReopen()
    var
        Host: TestPage "NB PLS Document";
    begin
        Initialize(false, true, true);
        Host.OpenView();
        UseDocument(Host);
        Host.Close();
        Check(' NYN NYN NYY NYY H1 N');
    end;

    [Test]
    procedure PartRoute_Document_OpenView_OpenRow()
    var
        Host: TestPage "NB PLS Document";
    begin
        Initialize(true, true, true);
        Host.OpenView();
        UseDocument(Host);
        Host.Close();
        Check(' NYY NYY NYY NYY H1 N');
    end;

    [Test]
    procedure PartRoute_Document_OpenView_RowOn()
    var
        Host: TestPage "NB PLS Document";
    begin
        InitializeRowOn();
        Host.OpenView();
        UseDocument(Host);
        Host.Close();
        Check(' NYY NYY H1 N');
    end;

    [Test]
    [HandlerFunctions('ModalDocument')]
    procedure PartRoute_Document_RunModalRec_Read()
    var
        Head: Record "NB PLS Head";
    begin
        Initialize(false, true, false);
        Head.Get('H1');
        Page.RunModal(Page::"NB PLS Document", Head);
        Check(' NYN NYN H1 Y');
    end;

    [Test]
    [HandlerFunctions('ModalDocument')]
    procedure PartRoute_Document_RunModalRec_Reopen()
    var
        Head: Record "NB PLS Head";
    begin
        Initialize(false, false, true);
        Head.Get('H1');
        Page.RunModal(Page::"NB PLS Document", Head);
        Check(' YYY YYY H1 Y');
    end;

    [Test]
    [HandlerFunctions('ModalDocument')]
    procedure PartRoute_Document_RunModalRec_ReadReopen()
    var
        Head: Record "NB PLS Head";
    begin
        Initialize(false, true, true);
        Head.Get('H1');
        Page.RunModal(Page::"NB PLS Document", Head);
        Check(' NYN NYN YYY YYY H1 Y');
    end;

    [Test]
    [HandlerFunctions('ModalDocument')]
    procedure PartRoute_Document_RunModalRec_OpenRow()
    var
        Head: Record "NB PLS Head";
    begin
        Initialize(true, true, true);
        Head.Get('H1');
        Page.RunModal(Page::"NB PLS Document", Head);
        Check(' NYN NYN NYN NYN H1 Y');
    end;

    [Test]
    [HandlerFunctions('ModalDocument')]
    procedure PartRoute_Document_RunModalRec_RowOn()
    var
        Head: Record "NB PLS Head";
    begin
        InitializeRowOn();
        Head.Get('H1');
        Page.RunModal(Page::"NB PLS Document", Head);
        Check(' NYN YYY H1 Y');
    end;

    [Test]
    [HandlerFunctions('ModalDocument')]
    procedure PartRoute_Document_RunModal_Read()
    begin
        Initialize(false, true, false);
        Page.RunModal(Page::"NB PLS Document");
        Check(' NYN NYN H1 Y');
    end;

    [Test]
    [HandlerFunctions('ModalDocument')]
    procedure PartRoute_Document_RunModal_Reopen()
    begin
        Initialize(false, false, true);
        Page.RunModal(Page::"NB PLS Document");
        Check(' YYY YYY H1 Y');
    end;

    [Test]
    [HandlerFunctions('ModalDocument')]
    procedure PartRoute_Document_RunModal_ReadReopen()
    begin
        Initialize(false, true, true);
        Page.RunModal(Page::"NB PLS Document");
        Check(' NYN NYN YYY YYY H1 Y');
    end;

    [Test]
    [HandlerFunctions('ModalDocument')]
    procedure PartRoute_Document_RunModal_OpenRow()
    begin
        Initialize(true, true, true);
        Page.RunModal(Page::"NB PLS Document");
        Check(' NYN NYN NYN NYN H1 Y');
    end;

    [Test]
    [HandlerFunctions('ModalDocument')]
    procedure PartRoute_Document_RunModal_RowOn()
    begin
        InitializeRowOn();
        Page.RunModal(Page::"NB PLS Document");
        Check(' NYN YYY H1 Y');
    end;

    [Test]
    [HandlerFunctions('ModalDocument')]
    procedure PartRoute_Document_Variable_Read()
    var
        HostPage: Page "NB PLS Document";
    begin
        Initialize(false, true, false);
        HostPage.RunModal();
        Check(' NYN NYN H1 Y');
    end;

    [Test]
    [HandlerFunctions('ModalDocument')]
    procedure PartRoute_Document_Variable_Reopen()
    var
        HostPage: Page "NB PLS Document";
    begin
        Initialize(false, false, true);
        HostPage.RunModal();
        Check(' YYY YYY H1 Y');
    end;

    [Test]
    [HandlerFunctions('ModalDocument')]
    procedure PartRoute_Document_Variable_ReadReopen()
    var
        HostPage: Page "NB PLS Document";
    begin
        Initialize(false, true, true);
        HostPage.RunModal();
        Check(' NYN NYN YYY YYY H1 Y');
    end;

    [Test]
    [HandlerFunctions('ModalDocument')]
    procedure PartRoute_Document_Variable_OpenRow()
    var
        HostPage: Page "NB PLS Document";
    begin
        Initialize(true, true, true);
        HostPage.RunModal();
        Check(' NYN NYN NYN NYN H1 Y');
    end;

    [Test]
    [HandlerFunctions('ModalDocument')]
    procedure PartRoute_Document_Variable_RowOn()
    var
        HostPage: Page "NB PLS Document";
    begin
        InitializeRowOn();
        HostPage.RunModal();
        Check(' NYN YYY H1 Y');
    end;

    [Test]
    [HandlerFunctions('ModalDocument')]
    procedure PartRoute_Document_VariableRec_Read()
    var
        Head: Record "NB PLS Head";
        HostPage: Page "NB PLS Document";
    begin
        Initialize(false, true, false);
        Head.Get('H1');
        HostPage.SetRecord(Head);
        HostPage.RunModal();
        Check(' NYN NYN H1 Y');
    end;

    [Test]
    [HandlerFunctions('ModalDocument')]
    procedure PartRoute_Document_VariableRec_Reopen()
    var
        Head: Record "NB PLS Head";
        HostPage: Page "NB PLS Document";
    begin
        Initialize(false, false, true);
        Head.Get('H1');
        HostPage.SetRecord(Head);
        HostPage.RunModal();
        Check(' YYY YYY H1 Y');
    end;

    [Test]
    [HandlerFunctions('ModalDocument')]
    procedure PartRoute_Document_VariableRec_ReadReopen()
    var
        Head: Record "NB PLS Head";
        HostPage: Page "NB PLS Document";
    begin
        Initialize(false, true, true);
        Head.Get('H1');
        HostPage.SetRecord(Head);
        HostPage.RunModal();
        Check(' NYN NYN YYY YYY H1 Y');
    end;

    [Test]
    [HandlerFunctions('ModalDocument')]
    procedure PartRoute_Document_VariableRec_OpenRow()
    var
        Head: Record "NB PLS Head";
        HostPage: Page "NB PLS Document";
    begin
        Initialize(true, true, true);
        Head.Get('H1');
        HostPage.SetRecord(Head);
        HostPage.RunModal();
        Check(' NYN NYN NYN NYN H1 Y');
    end;

    [Test]
    [HandlerFunctions('ModalDocument')]
    procedure PartRoute_Document_VariableRec_RowOn()
    var
        Head: Record "NB PLS Head";
        HostPage: Page "NB PLS Document";
    begin
        InitializeRowOn();
        Head.Get('H1');
        HostPage.SetRecord(Head);
        HostPage.RunModal();
        Check(' NYN YYY H1 Y');
    end;

    [Test]
    [HandlerFunctions('ModalDocument')]
    procedure PartRoute_Document_LookupMode_Read()
    var
        HostPage: Page "NB PLS Document";
    begin
        Initialize(false, true, false);
        HostPage.LookupMode(true);
        HostPage.RunModal();
        Check(' NYN NYN H1 Y');
    end;

    [Test]
    [HandlerFunctions('ModalDocument')]
    procedure PartRoute_Document_LookupMode_Reopen()
    var
        HostPage: Page "NB PLS Document";
    begin
        Initialize(false, false, true);
        HostPage.LookupMode(true);
        HostPage.RunModal();
        Check(' YYY YYY H1 Y');
    end;

    [Test]
    [HandlerFunctions('ModalDocument')]
    procedure PartRoute_Document_LookupMode_ReadReopen()
    var
        HostPage: Page "NB PLS Document";
    begin
        Initialize(false, true, true);
        HostPage.LookupMode(true);
        HostPage.RunModal();
        Check(' NYN NYN YYY YYY H1 Y');
    end;

    [Test]
    [HandlerFunctions('ModalDocument')]
    procedure PartRoute_Document_LookupMode_OpenRow()
    var
        HostPage: Page "NB PLS Document";
    begin
        Initialize(true, true, true);
        HostPage.LookupMode(true);
        HostPage.RunModal();
        Check(' YYY YYY YYY YYY H1 Y');
    end;

    [Test]
    [HandlerFunctions('ModalDocument')]
    procedure PartRoute_Document_LookupMode_RowOn()
    var
        HostPage: Page "NB PLS Document";
    begin
        InitializeRowOn();
        HostPage.LookupMode(true);
        HostPage.RunModal();
        Check(' YYY YYY H1 Y');
    end;

    [Test]
    [HandlerFunctions('ModalDocument')]
    procedure PartRoute_Document_LookupModeRec_Read()
    var
        Head: Record "NB PLS Head";
        HostPage: Page "NB PLS Document";
    begin
        Initialize(false, true, false);
        Head.Get('H1');
        HostPage.LookupMode(true);
        HostPage.SetRecord(Head);
        HostPage.RunModal();
        Check(' NYN NYN H1 Y');
    end;

    [Test]
    [HandlerFunctions('ModalDocument')]
    procedure PartRoute_Document_LookupModeRec_Reopen()
    var
        Head: Record "NB PLS Head";
        HostPage: Page "NB PLS Document";
    begin
        Initialize(false, false, true);
        Head.Get('H1');
        HostPage.LookupMode(true);
        HostPage.SetRecord(Head);
        HostPage.RunModal();
        Check(' YYY YYY H1 Y');
    end;

    [Test]
    [HandlerFunctions('ModalDocument')]
    procedure PartRoute_Document_LookupModeRec_ReadReopen()
    var
        Head: Record "NB PLS Head";
        HostPage: Page "NB PLS Document";
    begin
        Initialize(false, true, true);
        Head.Get('H1');
        HostPage.LookupMode(true);
        HostPage.SetRecord(Head);
        HostPage.RunModal();
        Check(' NYN NYN YYY YYY H1 Y');
    end;

    [Test]
    [HandlerFunctions('ModalDocument')]
    procedure PartRoute_Document_LookupModeRec_OpenRow()
    var
        Head: Record "NB PLS Head";
        HostPage: Page "NB PLS Document";
    begin
        Initialize(true, true, true);
        Head.Get('H1');
        HostPage.LookupMode(true);
        HostPage.SetRecord(Head);
        HostPage.RunModal();
        Check(' YYY YYY YYY YYY H1 Y');
    end;

    [Test]
    [HandlerFunctions('ModalDocument')]
    procedure PartRoute_Document_LookupModeRec_RowOn()
    var
        Head: Record "NB PLS Head";
        HostPage: Page "NB PLS Document";
    begin
        InitializeRowOn();
        Head.Get('H1');
        HostPage.LookupMode(true);
        HostPage.SetRecord(Head);
        HostPage.RunModal();
        Check(' YYY YYY H1 Y');
    end;

    [Test]
    [HandlerFunctions('ModalDocument')]
    procedure PartRoute_Document_LookupModeLocked_Read()
    var
        HostPage: Page "NB PLS Document";
    begin
        Initialize(false, true, false);
        HostPage.LookupMode(true);
        HostPage.Editable(false);
        HostPage.RunModal();
        Check(' NYN NYN H1 N');
    end;

    [Test]
    [HandlerFunctions('ModalDocument')]
    procedure PartRoute_Document_LookupModeLocked_Reopen()
    var
        HostPage: Page "NB PLS Document";
    begin
        Initialize(false, false, true);
        HostPage.LookupMode(true);
        HostPage.Editable(false);
        HostPage.RunModal();
        Check(' YYY YYY H1 N');
    end;

    [Test]
    [HandlerFunctions('ModalDocument')]
    procedure PartRoute_Document_LookupModeLocked_ReadReopen()
    var
        HostPage: Page "NB PLS Document";
    begin
        Initialize(false, true, true);
        HostPage.LookupMode(true);
        HostPage.Editable(false);
        HostPage.RunModal();
        Check(' NYN NYN YYY YYY H1 N');
    end;

    [Test]
    [HandlerFunctions('ModalDocument')]
    procedure PartRoute_Document_LookupModeLocked_OpenRow()
    var
        HostPage: Page "NB PLS Document";
    begin
        Initialize(true, true, true);
        HostPage.LookupMode(true);
        HostPage.Editable(false);
        HostPage.RunModal();
        Check(' YYY YYY YYY YYY H1 N');
    end;

    [Test]
    [HandlerFunctions('ModalDocument')]
    procedure PartRoute_Document_LookupModeLocked_RowOn()
    var
        HostPage: Page "NB PLS Document";
    begin
        InitializeRowOn();
        HostPage.LookupMode(true);
        HostPage.Editable(false);
        HostPage.RunModal();
        Check(' YYY YYY H1 N');
    end;

    [Test]
    [HandlerFunctions('HandleDocument')]
    procedure PartRoute_Document_LookupModeRun_Read()
    var
        HostPage: Page "NB PLS Document";
    begin
        Initialize(false, true, false);
        HostPage.LookupMode(true);
        HostPage.Run();
        Check(' NYN NYN H1 Y');
    end;

    [Test]
    [HandlerFunctions('HandleDocument')]
    procedure PartRoute_Document_LookupModeRun_Reopen()
    var
        HostPage: Page "NB PLS Document";
    begin
        Initialize(false, false, true);
        HostPage.LookupMode(true);
        HostPage.Run();
        Check(' YYY YYY H1 Y');
    end;

    [Test]
    [HandlerFunctions('HandleDocument')]
    procedure PartRoute_Document_LookupModeRun_ReadReopen()
    var
        HostPage: Page "NB PLS Document";
    begin
        Initialize(false, true, true);
        HostPage.LookupMode(true);
        HostPage.Run();
        Check(' NYN NYN YYY YYY H1 Y');
    end;

    [Test]
    [HandlerFunctions('HandleDocument')]
    procedure PartRoute_Document_LookupModeRun_OpenRow()
    var
        HostPage: Page "NB PLS Document";
    begin
        Initialize(true, true, true);
        HostPage.LookupMode(true);
        HostPage.Run();
        Check(' YYY YYY YYY YYY H1 Y');
    end;

    [Test]
    [HandlerFunctions('HandleDocument')]
    procedure PartRoute_Document_LookupModeRun_RowOn()
    var
        HostPage: Page "NB PLS Document";
    begin
        InitializeRowOn();
        HostPage.LookupMode(true);
        HostPage.Run();
        Check(' YYY YYY H1 Y');
    end;

    [Test]
    [HandlerFunctions('ModalDocument')]
    procedure PartRoute_Document_VariableLocked_Read()
    var
        HostPage: Page "NB PLS Document";
    begin
        Initialize(false, true, false);
        HostPage.Editable(false);
        HostPage.RunModal();
        Check(' NYN NYN H1 N');
    end;

    [Test]
    [HandlerFunctions('ModalDocument')]
    procedure PartRoute_Document_VariableLocked_Reopen()
    var
        HostPage: Page "NB PLS Document";
    begin
        Initialize(false, false, true);
        HostPage.Editable(false);
        HostPage.RunModal();
        Check(' NYY NYY H1 N');
    end;

    [Test]
    [HandlerFunctions('ModalDocument')]
    procedure PartRoute_Document_VariableLocked_ReadReopen()
    var
        HostPage: Page "NB PLS Document";
    begin
        Initialize(false, true, true);
        HostPage.Editable(false);
        HostPage.RunModal();
        Check(' NYN NYN NYY NYY H1 N');
    end;

    [Test]
    [HandlerFunctions('ModalDocument')]
    procedure PartRoute_Document_VariableLocked_OpenRow()
    var
        HostPage: Page "NB PLS Document";
    begin
        Initialize(true, true, true);
        HostPage.Editable(false);
        HostPage.RunModal();
        Check(' NYY NYY NYY NYY H1 N');
    end;

    [Test]
    [HandlerFunctions('ModalDocument')]
    procedure PartRoute_Document_VariableLocked_RowOn()
    var
        HostPage: Page "NB PLS Document";
    begin
        InitializeRowOn();
        HostPage.Editable(false);
        HostPage.RunModal();
        Check(' NYY NYY H1 N');
    end;

    [Test]
    [HandlerFunctions('HandleDocument')]
    procedure PartRoute_Document_RunHandler_Read()
    begin
        Initialize(false, true, false);
        Page.Run(Page::"NB PLS Document");
        Check(' NYN NYN H1 Y');
    end;

    [Test]
    [HandlerFunctions('HandleDocument')]
    procedure PartRoute_Document_RunHandler_Reopen()
    begin
        Initialize(false, false, true);
        Page.Run(Page::"NB PLS Document");
        Check(' YYY YYY H1 Y');
    end;

    [Test]
    [HandlerFunctions('HandleDocument')]
    procedure PartRoute_Document_RunHandler_ReadReopen()
    begin
        Initialize(false, true, true);
        Page.Run(Page::"NB PLS Document");
        Check(' NYN NYN YYY YYY H1 Y');
    end;

    [Test]
    [HandlerFunctions('HandleDocument')]
    procedure PartRoute_Document_RunHandler_OpenRow()
    begin
        Initialize(true, true, true);
        Page.Run(Page::"NB PLS Document");
        Check(' NYN NYN NYN NYN H1 Y');
    end;

    [Test]
    [HandlerFunctions('HandleDocument')]
    procedure PartRoute_Document_RunHandler_RowOn()
    begin
        InitializeRowOn();
        Page.Run(Page::"NB PLS Document");
        Check(' NYN YYY H1 Y');
    end;

    [Test]
    [HandlerFunctions('HandleDocument')]
    procedure PartRoute_Document_RunRecHandler_Read()
    var
        Head: Record "NB PLS Head";
    begin
        Initialize(false, true, false);
        Head.Get('H1');
        Page.Run(Page::"NB PLS Document", Head);
        Check(' NYN NYN H1 Y');
    end;

    [Test]
    [HandlerFunctions('HandleDocument')]
    procedure PartRoute_Document_RunRecHandler_Reopen()
    var
        Head: Record "NB PLS Head";
    begin
        Initialize(false, false, true);
        Head.Get('H1');
        Page.Run(Page::"NB PLS Document", Head);
        Check(' YYY YYY H1 Y');
    end;

    [Test]
    [HandlerFunctions('HandleDocument')]
    procedure PartRoute_Document_RunRecHandler_ReadReopen()
    var
        Head: Record "NB PLS Head";
    begin
        Initialize(false, true, true);
        Head.Get('H1');
        Page.Run(Page::"NB PLS Document", Head);
        Check(' NYN NYN YYY YYY H1 Y');
    end;

    [Test]
    [HandlerFunctions('HandleDocument')]
    procedure PartRoute_Document_RunRecHandler_OpenRow()
    var
        Head: Record "NB PLS Head";
    begin
        Initialize(true, true, true);
        Head.Get('H1');
        Page.Run(Page::"NB PLS Document", Head);
        Check(' NYN NYN NYN NYN H1 Y');
    end;

    [Test]
    [HandlerFunctions('HandleDocument')]
    procedure PartRoute_Document_RunRecHandler_RowOn()
    var
        Head: Record "NB PLS Head";
    begin
        InitializeRowOn();
        Head.Get('H1');
        Page.Run(Page::"NB PLS Document", Head);
        Check(' NYN YYY H1 Y');
    end;

    [Test]
    procedure PartRoute_Document_RunTrap_Read()
    var
        Host: TestPage "NB PLS Document";
    begin
        Initialize(false, true, false);
        Host.Trap();
        Page.Run(Page::"NB PLS Document");
        UseDocument(Host);
        Host.Close();
        Check(' NYN NYN H1 Y');
    end;

    [Test]
    procedure PartRoute_Document_RunTrap_Reopen()
    var
        Host: TestPage "NB PLS Document";
    begin
        Initialize(false, false, true);
        Host.Trap();
        Page.Run(Page::"NB PLS Document");
        UseDocument(Host);
        Host.Close();
        Check(' YYY YYY H1 Y');
    end;

    [Test]
    procedure PartRoute_Document_RunTrap_ReadReopen()
    var
        Host: TestPage "NB PLS Document";
    begin
        Initialize(false, true, true);
        Host.Trap();
        Page.Run(Page::"NB PLS Document");
        UseDocument(Host);
        Host.Close();
        Check(' NYN NYN YYY YYY H1 Y');
    end;

    [Test]
    procedure PartRoute_Document_RunTrap_OpenRow()
    var
        Host: TestPage "NB PLS Document";
    begin
        Initialize(true, true, true);
        Host.Trap();
        Page.Run(Page::"NB PLS Document");
        UseDocument(Host);
        Host.Close();
        Check(' NYN NYN NYN NYN H1 Y');
    end;

    [Test]
    procedure PartRoute_Document_RunTrap_RowOn()
    var
        Host: TestPage "NB PLS Document";
    begin
        InitializeRowOn();
        Host.Trap();
        Page.Run(Page::"NB PLS Document");
        UseDocument(Host);
        Host.Close();
        Check(' NYN YYY H1 Y');
    end;

    [Test]
    procedure PartRoute_Document_RunRecTrap_Read()
    var
        Head: Record "NB PLS Head";
        Host: TestPage "NB PLS Document";
    begin
        Initialize(false, true, false);
        Head.Get('H1');
        Host.Trap();
        Page.Run(Page::"NB PLS Document", Head);
        UseDocument(Host);
        Host.Close();
        Check(' NYN NYN H1 Y');
    end;

    [Test]
    procedure PartRoute_Document_RunRecTrap_Reopen()
    var
        Head: Record "NB PLS Head";
        Host: TestPage "NB PLS Document";
    begin
        Initialize(false, false, true);
        Head.Get('H1');
        Host.Trap();
        Page.Run(Page::"NB PLS Document", Head);
        UseDocument(Host);
        Host.Close();
        Check(' YYY YYY H1 Y');
    end;

    [Test]
    procedure PartRoute_Document_RunRecTrap_ReadReopen()
    var
        Head: Record "NB PLS Head";
        Host: TestPage "NB PLS Document";
    begin
        Initialize(false, true, true);
        Head.Get('H1');
        Host.Trap();
        Page.Run(Page::"NB PLS Document", Head);
        UseDocument(Host);
        Host.Close();
        Check(' NYN NYN YYY YYY H1 Y');
    end;

    [Test]
    procedure PartRoute_Document_RunRecTrap_OpenRow()
    var
        Head: Record "NB PLS Head";
        Host: TestPage "NB PLS Document";
    begin
        Initialize(true, true, true);
        Head.Get('H1');
        Host.Trap();
        Page.Run(Page::"NB PLS Document", Head);
        UseDocument(Host);
        Host.Close();
        Check(' NYN NYN NYN NYN H1 Y');
    end;

    [Test]
    procedure PartRoute_Document_RunRecTrap_RowOn()
    var
        Head: Record "NB PLS Head";
        Host: TestPage "NB PLS Document";
    begin
        InitializeRowOn();
        Head.Get('H1');
        Host.Trap();
        Page.Run(Page::"NB PLS Document", Head);
        UseDocument(Host);
        Host.Close();
        Check(' NYN YYY H1 Y');
    end;

    [Test]
    [HandlerFunctions('HandleDocument')]
    procedure PartRoute_Document_VariableRun_Read()
    var
        HostPage: Page "NB PLS Document";
    begin
        Initialize(false, true, false);
        HostPage.Run();
        Check(' NYN NYN H1 Y');
    end;

    [Test]
    [HandlerFunctions('HandleDocument')]
    procedure PartRoute_Document_VariableRun_Reopen()
    var
        HostPage: Page "NB PLS Document";
    begin
        Initialize(false, false, true);
        HostPage.Run();
        Check(' YYY YYY H1 Y');
    end;

    [Test]
    [HandlerFunctions('HandleDocument')]
    procedure PartRoute_Document_VariableRun_ReadReopen()
    var
        HostPage: Page "NB PLS Document";
    begin
        Initialize(false, true, true);
        HostPage.Run();
        Check(' NYN NYN YYY YYY H1 Y');
    end;

    [Test]
    [HandlerFunctions('HandleDocument')]
    procedure PartRoute_Document_VariableRun_OpenRow()
    var
        HostPage: Page "NB PLS Document";
    begin
        Initialize(true, true, true);
        HostPage.Run();
        Check(' NYN NYN NYN NYN H1 Y');
    end;

    [Test]
    [HandlerFunctions('HandleDocument')]
    procedure PartRoute_Document_VariableRun_RowOn()
    var
        HostPage: Page "NB PLS Document";
    begin
        InitializeRowOn();
        HostPage.Run();
        Check(' NYN YYY H1 Y');
    end;

    [Test]
    [HandlerFunctions('HandleDocument')]
    procedure PartRoute_Document_Action_Read()
    var
        Caller: TestPage "NB PLS Caller";
    begin
        Initialize(false, true, false);
        Caller.OpenEdit();
        Caller.RunDocument.Invoke();
        Caller.Close();
        Check(' NYN NYN H1 Y');
    end;

    [Test]
    [HandlerFunctions('HandleDocument')]
    procedure PartRoute_Document_Action_Reopen()
    var
        Caller: TestPage "NB PLS Caller";
    begin
        Initialize(false, false, true);
        Caller.OpenEdit();
        Caller.RunDocument.Invoke();
        Caller.Close();
        Check(' YYY YYY H1 Y');
    end;

    [Test]
    [HandlerFunctions('HandleDocument')]
    procedure PartRoute_Document_Action_ReadReopen()
    var
        Caller: TestPage "NB PLS Caller";
    begin
        Initialize(false, true, true);
        Caller.OpenEdit();
        Caller.RunDocument.Invoke();
        Caller.Close();
        Check(' NYN NYN YYY YYY H1 Y');
    end;

    [Test]
    [HandlerFunctions('HandleDocument')]
    procedure PartRoute_Document_Action_OpenRow()
    var
        Caller: TestPage "NB PLS Caller";
    begin
        Initialize(true, true, true);
        Caller.OpenEdit();
        Caller.RunDocument.Invoke();
        Caller.Close();
        Check(' NYN NYN NYN NYN H1 Y');
    end;

    [Test]
    [HandlerFunctions('HandleDocument')]
    procedure PartRoute_Document_Action_RowOn()
    var
        Caller: TestPage "NB PLS Caller";
    begin
        InitializeRowOn();
        Caller.OpenEdit();
        Caller.RunDocument.Invoke();
        Caller.Close();
        Check(' NYN YYY H1 Y');
    end;

    [Test]
    procedure PartRoute_Document_ActionTrap_Read()
    var
        Host: TestPage "NB PLS Document";
        Caller: TestPage "NB PLS Caller";
    begin
        Initialize(false, true, false);
        Caller.OpenEdit();
        Host.Trap();
        Caller.RunDocument.Invoke();
        UseDocument(Host);
        Host.Close();
        Caller.Close();
        Check(' NYN NYN H1 Y');
    end;

    [Test]
    procedure PartRoute_Document_ActionTrap_Reopen()
    var
        Host: TestPage "NB PLS Document";
        Caller: TestPage "NB PLS Caller";
    begin
        Initialize(false, false, true);
        Caller.OpenEdit();
        Host.Trap();
        Caller.RunDocument.Invoke();
        UseDocument(Host);
        Host.Close();
        Caller.Close();
        Check(' YYY YYY H1 Y');
    end;

    [Test]
    procedure PartRoute_Document_ActionTrap_ReadReopen()
    var
        Host: TestPage "NB PLS Document";
        Caller: TestPage "NB PLS Caller";
    begin
        Initialize(false, true, true);
        Caller.OpenEdit();
        Host.Trap();
        Caller.RunDocument.Invoke();
        UseDocument(Host);
        Host.Close();
        Caller.Close();
        Check(' NYN NYN YYY YYY H1 Y');
    end;

    [Test]
    procedure PartRoute_Document_ActionTrap_OpenRow()
    var
        Host: TestPage "NB PLS Document";
        Caller: TestPage "NB PLS Caller";
    begin
        Initialize(true, true, true);
        Caller.OpenEdit();
        Host.Trap();
        Caller.RunDocument.Invoke();
        UseDocument(Host);
        Host.Close();
        Caller.Close();
        Check(' NYN NYN NYN NYN H1 Y');
    end;

    [Test]
    procedure PartRoute_Document_ActionTrap_RowOn()
    var
        Host: TestPage "NB PLS Document";
        Caller: TestPage "NB PLS Caller";
    begin
        InitializeRowOn();
        Caller.OpenEdit();
        Host.Trap();
        Caller.RunDocument.Invoke();
        UseDocument(Host);
        Host.Close();
        Caller.Close();
        Check(' NYN YYY H1 Y');
    end;

    [Test]
    [HandlerFunctions('HandleDocument')]
    procedure PartRoute_Document_ActionLink_Read()
    var
        Caller: TestPage "NB PLS Caller";
    begin
        Initialize(false, true, false);
        Caller.OpenEdit();
        Caller.LinkDocument.Invoke();
        Caller.Close();
        Check(' NYN NYN H1 Y');
    end;

    [Test]
    [HandlerFunctions('HandleDocument')]
    procedure PartRoute_Document_ActionLink_Reopen()
    var
        Caller: TestPage "NB PLS Caller";
    begin
        Initialize(false, false, true);
        Caller.OpenEdit();
        Caller.LinkDocument.Invoke();
        Caller.Close();
        Check(' YYY YYY H1 Y');
    end;

    [Test]
    [HandlerFunctions('HandleDocument')]
    procedure PartRoute_Document_ActionLink_ReadReopen()
    var
        Caller: TestPage "NB PLS Caller";
    begin
        Initialize(false, true, true);
        Caller.OpenEdit();
        Caller.LinkDocument.Invoke();
        Caller.Close();
        Check(' NYN NYN YYY YYY H1 Y');
    end;

    [Test]
    [HandlerFunctions('HandleDocument')]
    procedure PartRoute_Document_ActionLink_OpenRow()
    var
        Caller: TestPage "NB PLS Caller";
    begin
        Initialize(true, true, true);
        Caller.OpenEdit();
        Caller.LinkDocument.Invoke();
        Caller.Close();
        Check(' NYN NYN NYN NYN H1 Y');
    end;

    [Test]
    [HandlerFunctions('HandleDocument')]
    procedure PartRoute_Document_ActionLink_RowOn()
    var
        Caller: TestPage "NB PLS Caller";
    begin
        InitializeRowOn();
        Caller.OpenEdit();
        Caller.LinkDocument.Invoke();
        Caller.Close();
        Check(' NYN YYY H1 Y');
    end;

    [Test]
    [HandlerFunctions('HandleDocument')]
    procedure PartRoute_Document_ActionOnRec_Read()
    var
        Caller: TestPage "NB PLS Caller";
    begin
        Initialize(false, true, false);
        Caller.OpenEdit();
        Caller.OnRecDocument.Invoke();
        Caller.Close();
        Check(' NYN NYN H1 Y');
    end;

    [Test]
    [HandlerFunctions('HandleDocument')]
    procedure PartRoute_Document_ActionOnRec_Reopen()
    var
        Caller: TestPage "NB PLS Caller";
    begin
        Initialize(false, false, true);
        Caller.OpenEdit();
        Caller.OnRecDocument.Invoke();
        Caller.Close();
        Check(' YYY YYY H1 Y');
    end;

    [Test]
    [HandlerFunctions('HandleDocument')]
    procedure PartRoute_Document_ActionOnRec_ReadReopen()
    var
        Caller: TestPage "NB PLS Caller";
    begin
        Initialize(false, true, true);
        Caller.OpenEdit();
        Caller.OnRecDocument.Invoke();
        Caller.Close();
        Check(' NYN NYN YYY YYY H1 Y');
    end;

    [Test]
    [HandlerFunctions('HandleDocument')]
    procedure PartRoute_Document_ActionOnRec_OpenRow()
    var
        Caller: TestPage "NB PLS Caller";
    begin
        Initialize(true, true, true);
        Caller.OpenEdit();
        Caller.OnRecDocument.Invoke();
        Caller.Close();
        Check(' NYN NYN NYN NYN H1 Y');
    end;

    [Test]
    [HandlerFunctions('HandleDocument')]
    procedure PartRoute_Document_ActionOnRec_RowOn()
    var
        Caller: TestPage "NB PLS Caller";
    begin
        InitializeRowOn();
        Caller.OpenEdit();
        Caller.OnRecDocument.Invoke();
        Caller.Close();
        Check(' NYN YYY H1 Y');
    end;
}
