// al-runner issue 9712: the shapes next to the cells of Cells.al, which the probe (corpus PR 1710) does not measure. Each keeps
// main's result: main refuses every test that binds two handlers of one kind, and the runner keeps that refusal. "THK Two Kinds"
// binds handlers of two kinds and ends as on main.
codeunit 97121 "THK Neighbors"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Hits: Integer;
        Raiser: Codeunit "THK Raiser";

    local procedure RaiseLocal()
    begin
        Message('m1');
    end;

    local procedure RaiseTwoDown()
    begin
        RaiseLocal();
    end;

    procedure RaiseGlobal()
    begin
        Message('m1');
    end;

    [TryFunction]
    local procedure RaiseInTry()
    begin
        Message('m1');
    end;

    // Three handlers of one kind.
    [Test]
    [HandlerFunctions('MsgH1,MsgH2,MsgH3')]
    procedure ThreeMessageHandlers()
    begin
        RaiseLocal();
    end;

    // Two handlers of a kind the probe does not measure.
    [Test]
    [HandlerFunctions('MenuA,MenuB')]
    procedure TwoStrMenuHandlers()
    begin
        if StrMenu('One,Two') = 0 then;
    end;

    // Two handlers of a page kind, for one page.
    [Test]
    [HandlerFunctions('ModalA,ModalB')]
    procedure TwoModalPageHandlersOfOnePage()
    begin
        Page.RunModal(Page::"THK Card");
    end;

    // The pair and a handler of another kind in one list.
    [Test]
    [HandlerFunctions('MsgH1,MsgH2,CfmYes')]
    procedure PairAndAConfirmHandler()
    begin
        RaiseLocal();
        if Confirm('q1') then;
    end;

    // The pair listed with a space after the comma.
    [Test]
    [HandlerFunctions('MsgH1, MsgH2')]
    procedure PairWithASpace()
    begin
        RaiseLocal();
    end;

    // The pair listed in another casing than the procedures are declared.
    [Test]
    [HandlerFunctions('msgh1,msgh2')]
    procedure PairInOtherCasing()
    begin
        RaiseLocal();
    end;

    // One name is part of the other.
    [Test]
    [HandlerFunctions('Msg,Msg2')]
    procedure OneNamePartOfTheOther()
    begin
        RaiseLocal();
    end;

    // The pair takes the message as a Text without a length.
    [Test]
    [HandlerFunctions('PlainA,PlainB')]
    procedure PairTakingPlainText()
    begin
        RaiseLocal();
    end;

    // The Message comes from another codeunit.
    [Test]
    [HandlerFunctions('MsgH1,MsgH2')]
    procedure MessageFromAnotherCodeunit()
    begin
        Raiser.Raise();
    end;

    // The Message comes from a local procedure two calls below the test method.
    [Test]
    [HandlerFunctions('MsgH1,MsgH2')]
    procedure MessageTwoCallsDown()
    begin
        RaiseTwoDown();
    end;

    // The Message comes from a procedure of the test codeunit that is not local.
    [Test]
    [HandlerFunctions('MsgH1,MsgH2')]
    procedure MessageFromAGlobalProcedure()
    begin
        RaiseGlobal();
    end;

    // The Message comes from a TryFunction whose result is used.
    [Test]
    [HandlerFunctions('MsgH1,MsgH2')]
    procedure MessageFromATryFunction()
    begin
        if RaiseInTry() then;
    end;

    // The test ends with an error after the first handler ran.
    [Test]
    [HandlerFunctions('MsgH1,MsgH2')]
    procedure PairThenOwnError()
    begin
        RaiseLocal();
        Error('own error');
    end;

    // The pair under TransactionModel AutoRollback.
    [Test]
    [TransactionModel(TransactionModel::AutoRollback)]
    [HandlerFunctions('MsgH1,MsgH2')]
    procedure PairUnderAutoRollback()
    begin
        RaiseLocal();
    end;

    [MessageHandler]
    procedure MsgH1(Msg: Text[1024])
    begin
        Hits += 1;
    end;

    [MessageHandler]
    procedure MsgH2(Msg: Text[1024])
    begin
        Hits += 10;
    end;

    [MessageHandler]
    procedure MsgH3(Msg: Text[1024])
    begin
        Hits += 100;
    end;

    [MessageHandler]
    procedure Msg(Text: Text[1024])
    begin
        Hits += 1;
    end;

    [MessageHandler]
    procedure Msg2(Text: Text[1024])
    begin
        Hits += 10;
    end;

    [MessageHandler]
    procedure PlainA(Text: Text)
    begin
        Hits += 1;
    end;

    [MessageHandler]
    procedure PlainB(Text: Text)
    begin
        Hits += 10;
    end;

    [ConfirmHandler]
    procedure CfmYes(Question: Text[1024]; var Reply: Boolean)
    begin
        Reply := true;
    end;

    [StrMenuHandler]
    procedure MenuA(Options: Text[1024]; var Choice: Integer; Instruction: Text[1024])
    begin
        Choice := 1;
    end;

    [StrMenuHandler]
    procedure MenuB(Options: Text[1024]; var Choice: Integer; Instruction: Text[1024])
    begin
        Choice := 2;
    end;

    [ModalPageHandler]
    procedure ModalA(var P: TestPage "THK Card")
    begin
        P.OK().Invoke();
    end;

    [ModalPageHandler]
    procedure ModalB(var P: TestPage "THK Card")
    begin
        P.Cancel().Invoke();
    end;
}

codeunit 97122 "THK Raiser"
{
    procedure Raise()
    begin
        Message('m1');
    end;
}

page 97123 "THK Card"
{
    PageType = Card;
}

// Handlers of two kinds, neither called: main's answer, the names joined by a comma and a space. A codeunit of its own, without
// globals, so that no refused test before it can change what it reads.
codeunit 97124 "THK Two Kinds"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    [HandlerFunctions('MsgH1,CfmYes')]
    procedure TwoKindsNeitherCalled()
    begin
    end;

    [MessageHandler]
    procedure MsgH1(Msg: Text[1024])
    begin
    end;

    [ConfirmHandler]
    procedure CfmYes(Question: Text[1024]; var Reply: Boolean)
    begin
        Reply := true;
    end;
}

// The callers the other way round from the cells: the cells raise the Messages from a local procedure of the test codeunit
// (RpP9TwoHandlers.al:46-55) and the Confirms from the test method (:96, :103). A codeunit of its own, without globals, so
// that no refused test before it can change what it reads. Both keep main's refusal.
codeunit 97125 "THK Crossed Callers"
{
    Subtype = Test;
    TestPermissions = Disabled;

    local procedure AskLocal()
    begin
        if Confirm('q1') then;
    end;

    // The Message is raised by the test method itself.
    [Test]
    [HandlerFunctions('MsgH1,MsgH2')]
    procedure MessageFromTestMethod()
    begin
        Message('m1');
    end;

    // The Confirm is raised by a local procedure the test method calls.
    [Test]
    [HandlerFunctions('CfmYes,CfmNo')]
    procedure ConfirmFromLocalProcedure()
    begin
        AskLocal();
    end;

    [MessageHandler]
    procedure MsgH1(Msg: Text[1024])
    begin
    end;

    [MessageHandler]
    procedure MsgH2(Msg: Text[1024])
    begin
    end;

    [ConfirmHandler]
    procedure CfmYes(Question: Text[1024]; var Reply: Boolean)
    begin
        Reply := true;
    end;

    [ConfirmHandler]
    procedure CfmNo(Question: Text[1024]; var Reply: Boolean)
    begin
        Reply := false;
    end;
}
