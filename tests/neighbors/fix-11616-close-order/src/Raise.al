// A part subscriber's error that a ModalPageHandler sees, and Error('') of the subscriber
// (corpus PR 2985, "LT MXE Caught Raise").
page 78746 "NPC List Part D"
{
    PageType = List;
    SourceTable = "NPC Row";
    layout
    {
        area(Content)
        {
            repeater(Rows) { field(Id; Rec.Id) { ApplicationArea = All; } }
            part(D; "NPC Part D") { ApplicationArea = All; }
        }
    }
}

codeunit 78747 "NPC Subscriber Empty"
{
    [EventSubscriber(ObjectType::Page, Page::"NPC Part D", 'OnQueryClosePageEvent', '', false, false)]
    local procedure OnQueryEmpty(var Rec: Record "NPC Row"; var AllowClose: Boolean)
    var
        Mode: Codeunit "NPC Mode";
    begin
        if Mode.GetMode() = 'empty' then
            Error('');
    end;
}

codeunit 78748 "NPC Raise Tests"
{
    Subtype = Test;

    var
        Mode: Codeunit "NPC Mode";
        Next: Text;

    // Card_S_AN_return: the page is closed, a handler that returns gives RunModal the action of its OK.
    [Test]
    [HandlerFunctions('CardCatches')]
    procedure Card_Raise_HandlerCatches_Returns()
    var
        Host: Page "NPC Card Part D";
        CloseAction: Action;
    begin
        Arm('error', 'return');
        CloseAction := Host.RunModal();
        if CloseAction <> Action::OK then
            Error('CloseAction %1', CloseAction);
    end;

    // Card_S_AN_cancel.
    [Test]
    [HandlerFunctions('CardCatches')]
    procedure Card_Raise_HandlerCatches_Cancels()
    var
        Host: Page "NPC Card Part D";
    begin
        Arm('error', 'cancel');
        asserterror Host.RunModal();
        CheckLast('The TestPage is not open.');
    end;

    // Card_S_AN_own.
    [Test]
    [HandlerFunctions('CardCatches')]
    procedure Card_Raise_HandlerCatches_RaisesOwn()
    var
        Host: Page "NPC Card Part D";
    begin
        Arm('error', 'own');
        asserterror Host.RunModal();
        CheckLast('the handler''s own');
    end;

    // A non-empty error after an allowing trigger on a modal List is not served: main's answer.
    [Test]
    [HandlerFunctions('ListCatches')]
    procedure List_Raise_HandlerCatches_Returns()
    var
        Host: Page "NPC List Part D";
        CloseAction: Action;
    begin
        Arm('error', 'return');
        CloseAction := Host.RunModal();
        if CloseAction <> Action::OK then
            Error('CloseAction %1', CloseAction);
    end;

    // Card_AN_No: the close answers false twice, RunModal gives None.
    [Test]
    [HandlerFunctions('CardOk')]
    procedure Card_Empty_ModalOk()
    var
        Host: Page "NPC Card Part D";
        CloseAction: Action;
    begin
        Arm('empty', '');
        CloseAction := Host.RunModal();
        if CloseAction <> Action::None then
            Error('CloseAction %1', CloseAction);
        CheckCode('Dialog');
    end;

    // List_AN_No.
    [Test]
    [HandlerFunctions('ListOk')]
    procedure List_Empty_ModalOk()
    var
        Host: Page "NPC List Part D";
        CloseAction: Action;
    begin
        Arm('empty', '');
        CloseAction := Host.RunModal();
        if CloseAction <> Action::None then
            Error('CloseAction %1', CloseAction);
        CheckCode('Dialog');
    end;

    // CardClose_AN_No: TestPage.Close() returns.
    [Test]
    procedure Card_Empty_TestClose()
    var
        Host: TestPage "NPC Card Part D";
    begin
        Arm('empty', '');
        Host.OpenEdit();
        Host.Close();
        CheckCode('Dialog');
    end;

    // The OK of a test-opened page is not served: main's answer.
    [Test]
    procedure Card_Empty_TestOk()
    var
        Host: TestPage "NPC Card Part D";
    begin
        Arm('empty', '');
        Host.OpenEdit();
        Host.OK().Invoke();
    end;

    local procedure Arm(NewMode: Text; NewNext: Text)
    begin
        Mode.SetMode(NewMode);
        Next := NewNext;
        ClearLastError();
    end;

    local procedure CheckLast(Expected: Text)
    begin
        if GetLastErrorText() <> Expected then
            Error('last error %1', GetLastErrorText());
    end;

    local procedure CheckCode(Expected: Text)
    begin
        if (GetLastErrorCode() <> Expected) or (GetLastErrorText() <> '') then
            Error('last error %1 code %2', GetLastErrorText(), GetLastErrorCode());
    end;

    [ModalPageHandler]
    procedure CardCatches(var Host: TestPage "NPC Card Part D")
    begin
        asserterror Host.OK().Invoke();
        case Next of
            'cancel':
                Host.Cancel().Invoke();
            'own':
                Error('the handler''s own');
        end;
    end;

    [ModalPageHandler]
    procedure ListCatches(var Host: TestPage "NPC List Part D")
    begin
        asserterror Host.OK().Invoke();
    end;

    [ModalPageHandler]
    procedure CardOk(var Host: TestPage "NPC Card Part D")
    begin
        Host.OK().Invoke();
    end;

    [ModalPageHandler]
    procedure ListOk(var Host: TestPage "NPC List Part D")
    begin
        Host.OK().Invoke();
    end;
}
