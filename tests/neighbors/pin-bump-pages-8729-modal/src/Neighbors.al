// Shapes next to the pinned close of CEM Card and CEM List after their ModalPageHandler raised its own error
// (corpus pages/close-errors/CemModalHandlerTests.al:139, :440, :738, :873, :1180, :1435; al-vm
// pages/modal_handler_error.rs `cem_modal_close_pinned`). Each test asserts what the pinned cell next to it shows.
codeunit 97345 "CHM Modal Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Assert: Codeunit Assert;
        Cfg: Codeunit "CEM Cfg";
        Help: Codeunit "CEM Help";

    local procedure Check(Text: Text; Log: Text)
    begin
        Assert.AreEqual(Text, GetLastErrorText(), 'how the call ended');
        Assert.AreEqual(Log, Cfg.Take(), 'the triggers that ran');
        Cfg.Quiet();
    end;

    [ModalPageHandler]
    procedure CardRaises(var P: TestPage "CEM Card")
    begin
        Error('CEM handler error');
    end;

    [ModalPageHandler]
    procedure CardReadsThenRaises(var P: TestPage "CEM Card")
    begin
        if P.Name.Value() = '' then;
        Error('CEM handler error');
    end;

    [ModalPageHandler]
    procedure CardRaisesNotFound(var P: TestPage "CEM Card")
    var
        Row: Record "CEM Row";
    begin
        Row.Get('NONE');
    end;

    [ModalPageHandler]
    procedure ListRaises(var P: TestPage "CEM List")
    begin
        Error('CEM handler error');
    end;

    // A Page variable's RunModal (the pins run the static Page.RunModal only): main's close.
    [Test]
    [HandlerFunctions('CardRaises')]
    procedure CardVariableRunModal_HandlerError()
    var
        Row: Record "CEM Row";
        Card: Page "CEM Card";
        Res: Action;
    begin
        Help.Setup('none', 'card', 7);
        Row.Get('R1');
        Card.SetRecord(Row);
        Card.LookupMode(true);
        asserterror begin
            Res := Card.RunModal();
            Error('CEM_NO_ERROR');
        end;
        Check('CEM handler error', 'Q-card LookupCancel; C-card; ');
    end;

    // The card with a filter on Rec (the pin's card has none): main's close.
    [Test]
    [HandlerFunctions('CardRaises')]
    procedure CardStaticRunModal_Filtered_HandlerError()
    var
        Row: Record "CEM Row";
        Res: Action;
    begin
        Help.Setup('none', 'card', 7);
        Row.Get('R1');
        Row.SetRange("Code", 'R1');
        asserterror begin
            Res := Page.RunModal(Page::"CEM Card", Row);
            Error('CEM_NO_ERROR');
        end;
        Check('CEM handler error', 'Q-card LookupCancel; C-card; ');
    end;

    // The list without a filter (the pin's list has one): main's close.
    [Test]
    [HandlerFunctions('ListRaises')]
    procedure ListStaticRunModal_Unfiltered_HandlerError()
    var
        Row: Record "CEM Row";
        Res: Action;
    begin
        Help.Setup('none', 'list', 7);
        Row.Get('R1');
        asserterror begin
            Res := Page.RunModal(Page::"CEM List", Row);
            Error('CEM_NO_ERROR');
        end;
        Check('CEM handler error', 'Q-list LookupCancel; C-list; ');
    end;

    // A temporary record (the pins run the stored table): main's close.
    [Test]
    [HandlerFunctions('CardRaises')]
    procedure CardStaticRunModal_Temporary_HandlerError()
    var
        Row: Record "CEM Row" temporary;
        Res: Action;
    begin
        Help.Setup('none', 'card', 7);
        Row."Code" := 'R1';
        Row.Insert();
        asserterror begin
            Res := Page.RunModal(Page::"CEM Card", Row);
            Error('CEM_NO_ERROR');
        end;
        Check('CEM handler error', 'Q-card LookupCancel; C-card; ');
    end;

    // An error of the platform, not Error() of AL code (the pin's code is Dialog): main's close.
    [Test]
    [HandlerFunctions('CardRaisesNotFound')]
    procedure CardStaticRunModal_HandlerRecordNotFound()
    var
        Row: Record "CEM Row";
        Res: Action;
    begin
        Help.Setup('none', 'card', 7);
        Row.Get('R1');
        asserterror begin
            Res := Page.RunModal(Page::"CEM Card", Row);
            Error('CEM_NO_ERROR');
        end;
        Assert.AreEqual('Q-card LookupCancel; C-card; ', Cfg.Take(), 'the triggers that ran');
        Cfg.Quiet();
    end;

    // The handler read a control before it raised (the pin's handler makes no call).
    [Test]
    [HandlerFunctions('CardReadsThenRaises')]
    procedure CardStaticRunModal_HandlerReadsThenError()
    var
        Row: Record "CEM Row";
        Res: Action;
    begin
        Help.Setup('none', 'card', 7);
        Row.Get('R1');
        asserterror begin
            Res := Page.RunModal(Page::"CEM Card", Row);
            Error('CEM_NO_ERROR');
        end;
        Check('CEM handler error', 'Q-card LookupCancel; C-card; ');
    end;

    // OnClosePage of the list raises (pinned on the card only, :738).
    [Test]
    [HandlerFunctions('ListRaises')]
    procedure ListStaticRunModal_HandlerError_ClosePageError()
    var
        Row: Record "CEM Row";
        Res: Action;
    begin
        Help.Setup('close', 'list', 7);
        Row.Get('R1');
        Row.SetRange("Code", 'R1');
        asserterror begin
            Res := Page.RunModal(Page::"CEM List", Row);
            Error('CEM_NO_ERROR');
        end;
        Check('One or more errors occurred while closing the page.\CEM close page error', 'Q-list LookupCancel; C-list; ');
    end;

    // The pinned card, for reference (CemModalHandlerTests.al:139).
    [Test]
    [HandlerFunctions('CardRaises')]
    procedure CardStaticRunModal_HandlerError_Pinned()
    var
        Row: Record "CEM Row";
        Res: Action;
    begin
        Help.Setup('none', 'card', 7);
        Row.Get('R1');
        asserterror begin
            Res := Page.RunModal(Page::"CEM Card", Row);
            Error('CEM_NO_ERROR');
        end;
        Check('CEM handler error', 'Q-card LookupCancel; C-card; ');
    end;

    // The result of Page.RunModal not used (the pins assign it to an Action, :37).
    [Test]
    [HandlerFunctions('CardRaises')]
    procedure CardStaticRunModal_ResultNotUsed_HandlerError()
    var
        Row: Record "CEM Row";
    begin
        Help.Setup('none', 'card', 7);
        Row.Get('R1');
        asserterror Page.RunModal(Page::"CEM Card", Row);
        Check('CEM handler error', 'Q-card LookupCancel; C-card; ');
    end;
}
