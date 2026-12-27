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
        exit(false);
    end;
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

codeunit 78731 "NPC Mode"
{
    SingleInstance = true;

    var
        Mode: Text;

    procedure SetMode(NewMode: Text)
    begin
        Mode := NewMode;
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

codeunit 78733 "NPC Route Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Log: Codeunit "NPC Log";
        Mode: Codeunit "NPC Mode";

    [Test]
    procedure Card_OpenView_Close()
    var
        P: TestPage "NPC Card";
    begin
        P.OpenView();
        Log.Start('');
        P.Close();
        Log.Check('B.q|A.q|H.q|B.c|A.c');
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
    procedure FactBoxLast_FactBoxRefuses_Close()
    var
        P: TestPage "NPC Card FactBox Last";
    begin
        P.OpenEdit();
        Log.Start('B');
        P.Close();
        Log.Check('B.q');
        Log.AllowAll();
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
        P: Page "NPC Card";
    begin
        Log.Start('');
        P.Run();
        Log.Check('B.q|A.q|H.q|B.c|A.c');
    end;

    [Test]
    [HandlerFunctions('PageReturns')]
    procedure PageRun_HandlerReturns()
    var
        P: Page "NPC Card";
    begin
        Log.Start('');
        P.Run();
        Log.Check('B.q|A.q|H.q|B.c|A.c');
    end;

    [Test]
    [HandlerFunctions('PageOk')]
    procedure PageRun_PartRefuses_Ok()
    var
        P: Page "NPC Card";
    begin
        Log.Start('B');
        P.Run();
        Log.Check('B.q');
    end;

    [Test]
    [HandlerFunctions('CardOkThenError')]
    procedure Card_OkRefused_HandlerRaises()
    var
        P: Page "NPC Card";
    begin
        Log.Start('B');
        asserterror P.RunModal();
        Log.Check('A.q|B.q|A.q|B.q');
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
        P.RunModal();
        Log.Check('D.q|D.q');
    end;

    [PageHandler]
    procedure PageOk(var P: TestPage "NPC Card")
    begin
        P.OK().Invoke();
    end;

    [PageHandler]
    procedure PageReturns(var P: TestPage "NPC Card")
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
