// Parts A and B are declared in this order. B first is the measured order where both are in the content area.
page 78725 "NPC Card FactBox First"
{
    PageType = Card;
    SourceTable = "NPC Row";
    layout
    {
        area(FactBoxes) { part(A; "NPC Part A") { ApplicationArea = All; } }
        area(Content) { part(B; "NPC Part B") { ApplicationArea = All; } }
    }
}

page 78726 "NPC Card FactBox Last"
{
    PageType = Card;
    SourceTable = "NPC Row";
    layout
    {
        area(Content) { part(A; "NPC Part A") { ApplicationArea = All; } }
        area(FactBoxes) { part(B; "NPC Part B") { ApplicationArea = All; } }
    }
}

page 78727 "NPC No PageType"
{
    SourceTable = "NPC Row";
    layout
    {
        area(Content)
        {
            part(A; "NPC Part A") { ApplicationArea = All; }
            part(B; "NPC Part B") { ApplicationArea = All; }
        }
    }
}

page 78728 "NPC Part D"
{
    PageType = ListPart;
    SourceTable = "NPC Row";
    layout { area(Content) { repeater(R) { field(Id; Rec.Id) { ApplicationArea = All; } } } }

    trigger OnQueryClosePage(CloseAction: Action): Boolean
    var
        Log: Codeunit "NPC Log";
    begin
        Log.Note('D.q');
        exit(Mode.GetAllows());
    end;

    var
        Mode: Codeunit "NPC Mode";
}

page 78729 "NPC Card Part D"
{
    PageType = Card;
    SourceTable = "NPC Row";
    layout { area(Content) { part(D; "NPC Part D") { ApplicationArea = All; } } }
}

page 78730 "NPC Card Part C"
{
    PageType = Card;
    SourceTable = "NPC Row";
    layout
    {
        area(Content)
        {
            part(A; "NPC Part A") { ApplicationArea = All; }
            part(C; "NPC Part C") { ApplicationArea = All; }
        }
    }
}

// A CardPart that only its subscriber refuses: no probe cell has it at a test-opened page's OK.
page 78731 "NPC Part E"
{
    PageType = CardPart;
    SourceTable = "NPC Row";
    layout { area(Content) { field(Id; Rec.Id) { ApplicationArea = All; } } }
}

page 78732 "NPC Card Part E"
{
    PageType = Card;
    SourceTable = "NPC Row";
    layout { area(Content) { part(E; "NPC Part E") { ApplicationArea = All; } } }
}

codeunit 78731 "NPC Mode"
{
    SingleInstance = true;

    var
        Mode: Text;
        Allows: Boolean;

    procedure SetMode(NewMode: Text)
    begin
        Mode := NewMode;
        Allows := false;
    end;

    procedure SetAllows()
    begin
        Allows := true;
    end;

    procedure GetAllows(): Boolean
    begin
        exit(Allows);
    end;

    procedure GetMode(): Text
    begin
        exit(Mode);
    end;
}

codeunit 78732 "NPC Subscriber D"
{
    [EventSubscriber(ObjectType::Page, Page::"NPC Part D", 'OnQueryClosePageEvent', '', false, false)]
    local procedure OnQueryD(var Rec: Record "NPC Row"; var AllowClose: Boolean)
    var
        Mode: Codeunit "NPC Mode";
    begin
        case Mode.GetMode() of
            'error':
                Error('from the subscriber');
            'message':
                Message('from the subscriber');
            'confirm':
                if Confirm('from the subscriber') then;
        end;
    end;
}

codeunit 78734 "NPC Subscriber E"
{
    [EventSubscriber(ObjectType::Page, Page::"NPC Part E", 'OnQueryClosePageEvent', '', false, false)]
    local procedure OnQueryE(var Rec: Record "NPC Row"; var AllowClose: Boolean)
    var
        Log: Codeunit "NPC Log";
    begin
        if not Log.Ask('E') then
            AllowClose := false;
    end;
}

codeunit 78733 "NPC Route Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Log: Codeunit "NPC Log";
        Mode: Codeunit "NPC Mode";

    // No cell has this statement: main's answer stays. It runs first, so no earlier test taints it on main.
    [Test]
    procedure PartSubscriberMessage_Ok_NoHandler()
    var
        P: TestPage "NPC Card Part D";
    begin
        OpenPartD(P, 'message');
        asserterror P.OK().Invoke();
        CheckError('Unhandled UI: Message from the subscriber');
        CheckErrorCode('TestWrapped');
    end;

    [Test]
    procedure Card_OpenView_Close()
    var
        P: TestPage "NPC Card Source";
    begin
        P.OpenView();
        Log.Start('');
        P.Close();
        Log.Check('B.q|A.q|B.c|A.c');
    end;

    [Test]
    procedure FactBoxFirst_OpenEdit_Close()
    var
        P: TestPage "NPC Card FactBox First";
    begin
        P.OpenEdit();
        Log.Start('');
        P.Close();
        Log.Check('A.q|B.q|A.c|B.c');
    end;

    [Test]
    procedure FactBoxLast_OpenEdit_Close()
    var
        P: TestPage "NPC Card FactBox Last";
    begin
        P.OpenEdit();
        Log.Start('');
        P.Close();
        Log.Check('B.q|A.q|B.c|A.c');
    end;

    [Test]
    procedure NoPageType_OpenEdit_Close()
    var
        P: TestPage "NPC No PageType";
    begin
        P.OpenEdit();
        Log.Start('');
        P.Close();
        Log.Check('B.q|A.q|B.c|A.c');
    end;

    // Declared before every test main does not run, so main's result carries no ran-after-refused-step.
    [Test]
    [HandlerFunctions('PartDReturns')]
    procedure PageRun_PartSubscriberRaises_HandlerReturns()
    var
        P: Page "NPC Card Part D";
    begin
        OpenRunPartD('error');
        asserterror P.Run();
        CheckError('from the subscriber');
        // The page stays open here and closes at test end when its row is stored: its part must allow that close.
        Mode.SetMode('');
        Mode.SetAllows();
    end;

    [Test]
    procedure SubscriberPart_Refuses_Close()
    var
        P: TestPage "NPC Card Part C";
    begin
        P.OpenEdit();
        Log.Start('C');
        P.Close();
        Log.Check('C.q|Ce.q');
        Log.AllowAll();
    end;

    [Test]
    [HandlerFunctions('PageOk')]
    procedure PageRun_Ok()
    var
        P: Page "NPC Card Source";
    begin
        Log.Start('');
        P.Run();
        Log.Check('B.q|A.q|B.c|A.c');
    end;

    [Test]
    [HandlerFunctions('PageReturns')]
    procedure PageRun_HandlerReturns()
    var
        P: Page "NPC Card Source";
    begin
        Log.Start('');
        P.Run();
        Log.Check('B.q|A.q|B.c|A.c');
    end;

    // The refused OK walks from the end (B refuses at once); the walk after the handler's error keeps the declared order.
    [Test]
    [HandlerFunctions('CardOkThenError')]
    procedure Card_OkRefused_HandlerRaises()
    var
        P: Page "NPC Card";
    begin
        Log.Start('B');
        asserterror P.RunModal();
        Log.Check('B.q|A.q|B.q');
    end;

    [Test]
    [HandlerFunctions('PartDOk')]
    procedure SubscriberAfterRefusal_Error()
    begin
        RunPartD('error');
    end;

    [Test]
    [HandlerFunctions('PartDOk')]
    procedure SubscriberAfterRefusal_Message()
    begin
        RunPartD('message');
    end;

    [Test]
    [HandlerFunctions('PartDOk')]
    procedure SubscriberAfterRefusal_Confirm()
    begin
        RunPartD('confirm');
    end;

    local procedure RunPartD(NewMode: Text)
    var
        P: Page "NPC Card Part D";
    begin
        Mode.SetMode(NewMode);
        Log.Start('');
        asserterror P.RunModal();
        if NewMode = 'confirm' then
            CheckError('Unhandled UI: Confirm from the subscriber')
        else
            CheckError('Unhandled UI: Message from the subscriber');
        Log.Check('D.q');
    end;

    local procedure CheckError(Expected: Text)
    begin
        if GetLastErrorText() <> Expected then
            Error('expected <%1>, got <%2> (%3)', Expected, GetLastErrorText(), GetLastErrorCode());
    end;

    local procedure CheckErrorCode(Expected: Text)
    begin
        if GetLastErrorCode() <> Expected then
            Error('expected code <%1>, got <%2> (%3)', Expected, GetLastErrorCode(), GetLastErrorText());
    end;

    local procedure OpenPartD(var P: TestPage "NPC Card Part D"; NewMode: Text)
    var
        Row: Record "NPC Row";
    begin
        Mode.SetMode(NewMode);
        Mode.SetAllows();
        Log.Start('');
        Row.DeleteAll();
        Row.Id := 5;
        Row.Insert();
        P.OpenEdit();
    end;

    local procedure CheckKeptRow()
    var
        Row: Record "NPC Row";
    begin
        if not Row.Get(5) then
            Error('the row written before the close is gone');
    end;

    [Test]
    [HandlerFunctions('Shown')]
    procedure PartSubscriberRaises_Close()
    var
        P: TestPage "NPC Card Part D";
    begin
        OpenPartD(P, 'error');
        P.Close();
        CheckError('from the subscriber');
        CheckKeptRow();
        Log.Check('D.q');
        asserterror P.OK().Invoke();
        CheckError('The TestPage is not open.');
    end;

    [Test]
    [HandlerFunctions('Shown')]
    procedure PartSubscriberRaises_Ok_PageStaysOpen()
    var
        P: TestPage "NPC Card Part D";
    begin
        OpenPartD(P, 'error');
        P.OK().Invoke();
        CheckError('from the subscriber');
        CheckKeptRow();
        Mode.SetMode('');
        Mode.SetAllows();
        P.Close();
        Log.Check('D.q|D.q');
    end;

    [Test]
    procedure PartSubscriberRaises_Close_NoMessageHandler()
    var
        P: TestPage "NPC Card Part D";
    begin
        OpenPartD(P, 'error');
        asserterror P.Close();
        CheckError('Unhandled UI: Message from the subscriber');
        CheckErrorCode('MissingUIHandler');
    end;

    [Test]
    procedure PartSubscriberRaises_Ok_NoMessageHandler()
    var
        P: TestPage "NPC Card Part D";
    begin
        OpenPartD(P, 'error');
        asserterror P.OK().Invoke();
        CheckError('Unhandled UI: Message from the subscriber');
        CheckErrorCode('TestWrapped:MissingUIHandler');
    end;

    [Test]
    procedure PartSubscriberConfirm_Close_NoHandler()
    var
        P: TestPage "NPC Card Part D";
    begin
        OpenPartD(P, 'confirm');
        asserterror P.Close();
        CheckError('Unhandled UI: Confirm from the subscriber');
        CheckErrorCode('TestWrapped');
    end;

    [Test]
    procedure PartRefuses_Close_LastError()
    var
        P: TestPage "NPC Card Part D";
    begin
        OpenPartD(P, '');
        Mode.SetMode('');
        P.Close();
        CheckError('The page cannot be closed at this time.');
        CheckKeptRow();
        asserterror P.OK().Invoke();
        CheckError('The TestPage is not open.');
    end;

    [Test]
    procedure PartRefuses_Ok_ThenClose()
    var
        P: TestPage "NPC Card Part D";
    begin
        OpenPartD(P, '');
        Mode.SetMode('');
        P.OK().Invoke();
        CheckError('The page cannot be closed at this time.');
        P.Close();
        Log.Check('D.q|D.q');
    end;

    [Test]
    procedure PartRefuses_Ok_ThenTestEnds()
    var
        P: TestPage "NPC Card Part D";
    begin
        OpenPartD(P, '');
        Mode.SetMode('');
        P.OK().Invoke();
        Log.Check('D.q');
    end;

    // Cell "LT MXR Close Routes"/RaiseAfterRefusal_OpenView_Close: a View page shows the error as an OpenEdit page does, and no handler takes it.
    [Test]
    procedure PartSubscriberRaises_ViewPage_Close()
    var
        P: TestPage "NPC Card Part D";
    begin
        OpenRunPartD('error');
        P.OpenView();
        asserterror P.Close();
        CheckError('Unhandled UI: Message from the subscriber');
        Mode.SetMode('');
    end;

    local procedure OpenRunPartD(NewMode: Text)
    var
        Row: Record "NPC Row";
    begin
        Mode.SetMode(NewMode);
        Mode.SetAllows();
        Log.Start('');
        Row.DeleteAll();
        Row.Id := 5;
        Row.Insert();
    end;

    [MessageHandler]
    procedure Shown(Msg: Text[1024])
    begin
    end;

    [PageHandler]
    procedure PartDReturns(var P: TestPage "NPC Card Part D")
    begin
    end;

    [PageHandler]
    procedure PageOk(var P: TestPage "NPC Card Source")
    begin
        P.OK().Invoke();
    end;

    [PageHandler]
    procedure PageReturns(var P: TestPage "NPC Card Source")
    begin
    end;

    [ModalPageHandler]
    procedure CardOkThenError(var P: TestPage "NPC Card")
    begin
        P.OK().Invoke();
        Error('handler');
    end;

    [ModalPageHandler]
    procedure PartDOk(var P: TestPage "NPC Card Part D")
    begin
        P.OK().Invoke();
    end;
}

// The closes that stay not run. A codeunit of their own, so no other test runs after a refused one.
codeunit 78735 "NPC Refused Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Log: Codeunit "NPC Log";

    [Test]
    procedure FactBoxLast_FactBoxRefuses_Close()
    var
        P: TestPage "NPC Card FactBox Last";
    begin
        P.OpenEdit();
        Log.Start('B');
        P.Close();
        Log.Check('B.q');
    end;

    [Test]
    [HandlerFunctions('RefusedPageOk')]
    procedure PageRun_PartRefuses_Ok()
    var
        P: Page "NPC Card Source";
    begin
        Log.Start('B');
        P.Run();
        Log.Check('B.q|B.q');
    end;

    // A CardPart its subscriber refuses at the OK of a test-opened page: no cell, main's refusal.
    [Test]
    procedure CardPart_SubscriberRefuses_TestOpenedOk()
    var
        P: TestPage "NPC Card Part E";
    begin
        P.OpenEdit();
        Log.Start('E');
        P.OK().Invoke();
    end;

    [Test]
    [HandlerFunctions('PartEOk')]
    procedure CardPart_SubscriberRefuses_Ok()
    var
        P: Page "NPC Card Part E";
    begin
        Log.Start('E');
        P.RunModal();
        Log.Check('E.q|E.q');
    end;

    [PageHandler]
    procedure RefusedPageOk(var P: TestPage "NPC Card Source")
    begin
        P.OK().Invoke();
    end;

    [ModalPageHandler]
    procedure PartEOk(var P: TestPage "NPC Card Part E")
    begin
        P.OK().Invoke();
    end;
}
