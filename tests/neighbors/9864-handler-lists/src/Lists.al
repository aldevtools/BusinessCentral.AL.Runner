// al-runner issues 9864, 9712 and 10705: test handler lists, read from the probe of corpus PR 2124 (tests/al-language-isolation-probe/src/
// RpP9HandlerLists.al, 91 cells, the same on a local BC 27.5, 28.5 and 29.0). Each test checks what its handlers saw and then ends as the
// probe's cell of the same name ends: the "not executed" text, the test's own error, or a pass. The comment of a test names the probe
// cell and the BC reading.
codeunit 98640 "NHL Lists"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Helper: Codeunit "NHL Helper";
        Hits: Integer;
        Seen: Text;
        Extra: Text;

    local procedure Start()
    begin
        Hits := 0;
        Seen := '';
        Extra := '';
    end;

    local procedure Ask(Number: Integer)
    begin
        Extra += ' r' + Format(Number) + '=' + Format(Confirm('q' + Format(Number)));
    end;

    local procedure Check(Expected: Text)
    begin
        if 'hits=' + Format(Hits) + ' seen=' + Seen + Extra <> Expected then
            Error('read hits=%1 seen=%2%3, BC reads %4', Hits, Seen, Extra, Expected);
    end;

    local procedure MsgHelper()
    begin
        Message('m1');
    end;

    [TryFunction]
    local procedure TryMsg()
    begin
        Message('m1');
    end;

    // A_Plain_L2: BC fails with "...not executed: MsgH2".
    [Test]
    [HandlerFunctions('MsgH1,MsgH2')]
    procedure L2_OneMessageFromTestMethod()
    begin
        Start();
        Message('m1');
        Check('hits=1 seen=H1:m1;');
    end;

    // D_Msg_Helper_L2: the raise site changes nothing. BC: "...not executed: MsgH2".
    [Test]
    [HandlerFunctions('MsgH1,MsgH2')]
    procedure L2_MessageFromHelper()
    begin
        Start();
        MsgHelper();
        Check('hits=1 seen=H1:m1;');
    end;

    // D_Msg_OtherCodeunit_L2. BC: "...not executed: MsgH2".
    [Test]
    [HandlerFunctions('MsgH1,MsgH2')]
    procedure L2_MessageFromOtherCodeunit()
    begin
        Start();
        Helper.Say('m1');
        Check('hits=1 seen=H1:m1;');
    end;

    // D_Msg_TryFunction_L2. BC: "...not executed: MsgH2".
    [Test]
    [HandlerFunctions('MsgH1,MsgH2')]
    procedure L2_MessageFromTryFunction()
    begin
        Start();
        if not TryMsg() then;
        Check('hits=1 seen=H1:m1;');
    end;

    // F_L2_FourMsg: the first listed handler takes all four. BC: "...not executed: MsgH2".
    [Test]
    [HandlerFunctions('MsgH1,MsgH2')]
    procedure L2_FourMessages()
    begin
        Start();
        Message('m1');
        Message('m2');
        Message('m3');
        Message('m4');
        Check('hits=4 seen=H1:m1;H1:m2;H1:m3;H1:m4;');
    end;

    // A_Plain_L2 with the list the other way round. BC: "...not executed: MsgH1".
    [Test]
    [HandlerFunctions('MsgH2,MsgH1')]
    procedure L2_Reversed_OneMessage()
    begin
        Start();
        Message('m1');
        Check('hits=10 seen=H2:m1;');
    end;

    // F_L3_NoMsg. BC: "...not executed: MsgH1,MsgH2,MsgH3".
    [Test]
    [HandlerFunctions('MsgH1,MsgH2,MsgH3')]
    procedure L3_NoMessage()
    begin
        Start();
        Check('hits=0 seen=');
    end;

    // F_L3_TwoMsg. BC: "...not executed: MsgH2,MsgH3".
    [Test]
    [HandlerFunctions('MsgH1,MsgH2,MsgH3')]
    procedure L3_TwoMessages()
    begin
        Start();
        Message('m1');
        Message('m2');
        Check('hits=2 seen=H1:m1;H1:m2;');
    end;

    // F_L3_Order_312: 'MsgH3,MsgH1,MsgH2', MsgH3 takes it. BC: "...not executed: MsgH1,MsgH2".
    [Test]
    [HandlerFunctions('MsgH3,MsgH1,MsgH2')]
    procedure L3_ListOrder_312()
    begin
        Start();
        Message('m1');
        Check('hits=100 seen=H3:m1;');
    end;

    // F_C2_ThreeConfirms: CfmYes takes all three. BC: "...not executed: CfmNo".
    [Test]
    [HandlerFunctions('CfmYes,CfmNo')]
    procedure C2_ThreeConfirms()
    begin
        Start();
        Ask(1);
        Ask(2);
        Ask(3);
        Check('hits=0 seen=Y:q1;Y:q2;Y:q3; r1=Yes r2=Yes r3=Yes');
    end;

    // F_MC_OneConfirm: one handler of each kind, only the Confirm raised. BC: "...not executed: MsgH1," (a comma after an unused
    // name that a name follows, though that handler ran).
    [Test]
    [HandlerFunctions('MsgH1,CfmYes')]
    procedure MC_OnlyConfirm_TrailingComma()
    begin
        Start();
        Ask(1);
        Check('hits=0 seen=Y:q1; r1=Yes');
    end;

    // F_MC_OneMsg. BC: "...not executed: CfmYes".
    [Test]
    [HandlerFunctions('MsgH1,CfmYes')]
    procedure MC_OnlyMessage()
    begin
        Start();
        Message('m1');
        Check('hits=1 seen=H1:m1;');
    end;

    // F_MC_Both: both kinds raised, the test passes (main's answer).
    [Test]
    [HandlerFunctions('MsgH1,CfmYes')]
    procedure MC_BothRaised_Passes()
    begin
        Start();
        Message('m1');
        Ask(1);
        Check('hits=1 seen=H1:m1;Y:q1; r1=Yes');
    end;

    // F_MCM_None. BC: "...not executed: MsgH2,CfmYes,MsgH1".
    [Test]
    [HandlerFunctions('MsgH2,CfmYes,MsgH1')]
    procedure MCM_NoneRaised()
    begin
        Start();
        Check('hits=0 seen=');
    end;

    // F_MCM_TwoEach. BC: "...not executed: MsgH1".
    [Test]
    [HandlerFunctions('MsgH2,CfmYes,MsgH1')]
    procedure MCM_TwoOfEach()
    begin
        Start();
        Message('m1');
        Message('m2');
        Ask(1);
        Ask(2);
        Check('hits=20 seen=H2:m1;H2:m2;Y:q1;Y:q2; r1=Yes r2=Yes');
    end;

    // F_MCM_Order_12C: 'MsgH1,MsgH2,CfmYes'. BC: "...not executed: MsgH2,".
    [Test]
    [HandlerFunctions('MsgH1,MsgH2,CfmYes')]
    procedure MCM_Order_12C()
    begin
        Start();
        Message('m1');
        Ask(1);
        Check('hits=1 seen=H1:m1;Y:q1; r1=Yes');
    end;

    // B_FilterPage_MC_NoOther: FilterPageBuilder.RunModal with no FilterPage handler answers false without an error.
    // BC: "...not executed: MsgH1,CfmYes".
    [Test]
    [HandlerFunctions('MsgH1,CfmYes')]
    procedure MC_FilterPageWithoutHandler()
    var
        FilterPage: FilterPageBuilder;
    begin
        Start();
        FilterPage.AddTable('rows', Database::"NHL Row");
        if FilterPage.RunModal() then
            Error('RunModal answered true');
    end;

    // A_OwnError / G_*: the own error wins over the unused handler. BC: fails with "boom".
    [Test]
    [HandlerFunctions('MsgH1,MsgH2')]
    procedure L2_OwnErrorAfterOneMessage()
    begin
        Start();
        Message('m1');
        Check('hits=1 seen=H1:m1;');
        Error('boom');
    end;

    // G_AssertErrorThenClean_L2: a caught error does not change the end. BC: "...not executed: MsgH2".
    [Test]
    [HandlerFunctions('MsgH1,MsgH2')]
    procedure L2_CaughtErrorThenCleanEnd()
    begin
        Start();
        asserterror Error('inner');
        Message('m1');
        Check('hits=1 seen=H1:m1;');
    end;

    // G_HandlerError_L2: the first listed handler raises, MsgH2 is never called. BC: fails with "handler boom".
    [Test]
    [HandlerFunctions('MsgBoom,MsgH2')]
    procedure L2_ErrorInFirstHandler()
    begin
        Start();
        Message('m1');
    end;

    // H_AutoRollback_L2: the same under TransactionModel AutoRollback. BC: "...not executed: MsgH2".
    [Test]
    [TransactionModel(TransactionModel::AutoRollback)]
    [HandlerFunctions('MsgH1,MsgH2')]
    procedure L2_AutoRollback()
    begin
        Start();
        Message('m1');
        Check('hits=1 seen=H1:m1;');
    end;

    // Not measured, main's answer (refused before the body): three Message handlers under AutoRollback.
    [Test]
    [TransactionModel(TransactionModel::AutoRollback)]
    [HandlerFunctions('MsgH1,MsgH2,MsgH3')]
    procedure L3_AutoRollback_Refused()
    begin
        Start();
        Message('m1');
    end;

    // Not measured: two Confirms and a Message, four Messages.
    [Test]
    [HandlerFunctions('CfmYes,CfmNo,MsgH1')]
    procedure CCM_Refused()
    begin
        Start();
        Ask(1);
    end;

    [Test]
    [HandlerFunctions('MsgH1,MsgH2,MsgH3,MsgH4')]
    procedure Four_Messages_Refused()
    begin
        Start();
        Message('m1');
    end;

    // Not measured: a list with a space or another casing, two attributes, a name that is part of another, handlers of another
    // type, two StrMenu handlers.
    [Test]
    [HandlerFunctions('MsgH1, MsgH2')]
    procedure L2_WithSpace_Refused()
    begin
        Start();
        Message('m1');
    end;

    [Test]
    [HandlerFunctions('msgh1,MsgH2')]
    procedure L2_OtherCasing_Refused()
    begin
        Start();
        Message('m1');
    end;

    [Test]
    [HandlerFunctions('MsgH1')]
    [HandlerFunctions('MsgH2')]
    procedure L2_TwoAttributes_Refused()
    begin
        Start();
        Message('m1');
    end;

    [Test]
    [HandlerFunctions('Msg,Msg2')]
    procedure L2_NameInsideAnother_Refused()
    begin
        Start();
        Message('m1');
    end;

    [Test]
    [HandlerFunctions('PlainA,PlainB')]
    procedure L2_PlainTextParameter_Refused()
    begin
        Start();
        Message('m1');
    end;

    [Test]
    [HandlerFunctions('MenuA,MenuB')]
    procedure L2_StrMenu_Refused()
    begin
        Start();
    end;

    // One handler named twice is one handler (main's answer, unchanged).
    [Test]
    [HandlerFunctions('MsgH1,MsgH1')]
    procedure L1_NamedTwice_Passes()
    begin
        Start();
        Message('m1');
        Check('hits=1 seen=H1:m1;');
    end;

    [MessageHandler]
    procedure MsgH1(Message: Text[1024])
    begin
        Hits += 1;
        Seen += 'H1:' + Message + ';';
    end;

    [MessageHandler]
    procedure MsgH2(Message: Text[1024])
    begin
        Hits += 10;
        Seen += 'H2:' + Message + ';';
    end;

    [MessageHandler]
    procedure MsgH3(Message: Text[1024])
    begin
        Hits += 100;
        Seen += 'H3:' + Message + ';';
    end;

    [MessageHandler]
    procedure MsgH4(Message: Text[1024])
    begin
        Hits += 1000;
        Seen += 'H4:' + Message + ';';
    end;

    [MessageHandler]
    procedure MsgBoom(Message: Text[1024])
    begin
        Error('handler boom');
    end;

    [MessageHandler]
    procedure Msg(Message: Text[1024])
    begin
    end;

    [MessageHandler]
    procedure Msg2(Message: Text[1024])
    begin
    end;

    [MessageHandler]
    procedure PlainA(Message: Text)
    begin
    end;

    [MessageHandler]
    procedure PlainB(Message: Text)
    begin
    end;

    [ConfirmHandler]
    procedure CfmYes(Question: Text[1024]; var Reply: Boolean)
    begin
        Seen += 'Y:' + Question + ';';
        Reply := true;
    end;

    [ConfirmHandler]
    procedure CfmNo(Question: Text[1024]; var Reply: Boolean)
    begin
        Seen += 'N:' + Question + ';';
        Reply := false;
    end;

    [StrMenuHandler]
    procedure MenuA(Options: Text[1024]; var Choice: Integer; Instruction: Text[1024])
    begin
    end;

    [StrMenuHandler]
    procedure MenuB(Options: Text[1024]; var Choice: Integer; Instruction: Text[1024])
    begin
    end;
}
