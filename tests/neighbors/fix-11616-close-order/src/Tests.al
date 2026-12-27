// Parts A and B are declared in this order. B first is the measured order, A first the order of every other close.
codeunit 78720 "NPC Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Log: Codeunit "NPC Log";

    [Test]
    [HandlerFunctions('CardOk')]
    procedure Card_Ok()
    var
        P: Page "NPC Card";
    begin
        Log.Start('');
        P.RunModal();
        Log.Check('B.q|A.q|H.q|B.c|A.c');
    end;

    [Test]
    [HandlerFunctions('CardOk')]
    procedure Card_Ok_PageRefuses()
    var
        P: Page "NPC Card";
    begin
        Log.Start('H');
        P.RunModal();
        Log.Check('B.q|A.q|H.q|B.q|A.q|H.q');
    end;

    [Test]
    [HandlerFunctions('CardOkThenPageCode')]
    procedure Card_OkRefused_ThenPageCodeCloses()
    var
        P: Page "NPC Card";
    begin
        Log.Start('B');
        P.RunModal();
        Log.Check('B.q|A.q|B.q|H.q|A.c|B.c');
    end;

    [Test]
    [HandlerFunctions('CardClose')]
    procedure Card_TestPageClose()
    var
        P: Page "NPC Card";
    begin
        Log.Start('');
        asserterror P.RunModal();
        Log.Check('A.q|B.q|H.q|A.c|B.c');
    end;

    [Test]
    [HandlerFunctions('CardCancel')]
    procedure Card_Lookup_Cancel()
    var
        P: Page "NPC Card";
    begin
        Log.Start('');
        P.LookupMode(true);
        P.RunModal();
        Log.Check('A.q|B.q|H.q|A.c|B.c');
    end;

    [Test]
    [HandlerFunctions('CardNothing')]
    procedure Card_HandlerDoesNothing()
    var
        P: Page "NPC Card";
    begin
        Log.Start('');
        P.RunModal();
        Log.Check('A.q|B.q|H.q|A.c|B.c');
    end;

    [Test]
    procedure Card_TestOpened_Ok()
    var
        T: TestPage "NPC Card";
    begin
        Log.Start('');
        T.OpenEdit();
        T.OK().Invoke();
        Log.Check('A.q|B.q|H.q|A.c|B.c');
    end;

    [Test]
    [HandlerFunctions('CardSourceOk')]
    procedure CardWithSource_Ok()
    var
        P: Page "NPC Card Source";
    begin
        Log.Start('');
        P.RunModal();
        Log.Check('A.q|B.q|A.c|B.c');
    end;

    [Test]
    [HandlerFunctions('ListFactBoxOk')]
    procedure List_FactBoxPart_Ok()
    var
        P: Page "NPC List FactBox";
    begin
        Log.Start('');
        P.RunModal();
        Log.Check('A.q|B.q|A.c|B.c');
    end;

    [Test]
    [HandlerFunctions('WorksheetOk')]
    procedure Worksheet_Ok()
    var
        P: Page "NPC Worksheet";
    begin
        Log.Start('');
        P.RunModal();
        Log.Check('A.q|B.q|A.c|B.c');
    end;

    [Test]
    [HandlerFunctions('CardHiddenOk')]
    procedure Card_HiddenPart_Ok()
    var
        P: Page "NPC Card Hidden";
    begin
        Log.Start('');
        P.RunModal();
        Log.Check('A.q|B.q|A.c|B.c');
    end;

    [Test]
    [HandlerFunctions('CardSubscriberOk')]
    procedure OnePart_SubscriberRefuses_Ok()
    var
        P: Page "NPC Card Subscriber";
    begin
        Log.Start('Ce');
        P.RunModal();
        Log.Check('C.q|Ce.q|C.q|Ce.q');
    end;

    [Test]
    [HandlerFunctions('CardSubscriberOk')]
    procedure OnePart_TriggerRefuses_SubscriberRuns_Ok()
    var
        P: Page "NPC Card Subscriber";
    begin
        Log.Start('C');
        P.RunModal();
        Log.Check('C.q|Ce.q|C.q|Ce.q');
    end;

    [Test]
    procedure OnePart_SubscriberRefuses_TestPageClose()
    var
        T: TestPage "NPC Card Subscriber";
    begin
        Log.Start('Ce');
        T.OpenEdit();
        T.Close();
    end;

    [ModalPageHandler]
    procedure CardOk(var P: TestPage "NPC Card")
    begin
        P.OK().Invoke();
    end;

    [ModalPageHandler]
    procedure CardOkThenPageCode(var P: TestPage "NPC Card")
    begin
        P.OK().Invoke();
        Log.AllowAll();
        P.CloseIt.Invoke();
    end;

    [ModalPageHandler]
    procedure CardClose(var P: TestPage "NPC Card")
    begin
        P.Close();
    end;

    [ModalPageHandler]
    procedure CardCancel(var P: TestPage "NPC Card")
    begin
        P.Cancel().Invoke();
    end;

    [ModalPageHandler]
    procedure CardNothing(var P: TestPage "NPC Card")
    begin
    end;

    [ModalPageHandler]
    procedure CardSourceOk(var P: TestPage "NPC Card Source")
    begin
        P.OK().Invoke();
    end;

    [ModalPageHandler]
    procedure ListFactBoxOk(var P: TestPage "NPC List FactBox")
    begin
        P.OK().Invoke();
    end;

    [ModalPageHandler]
    procedure WorksheetOk(var P: TestPage "NPC Worksheet")
    begin
        P.OK().Invoke();
    end;

    [ModalPageHandler]
    procedure CardHiddenOk(var P: TestPage "NPC Card Hidden")
    begin
        P.OK().Invoke();
    end;

    [ModalPageHandler]
    procedure CardSubscriberOk(var P: TestPage "NPC Card Subscriber")
    begin
        P.OK().Invoke();
    end;
}
