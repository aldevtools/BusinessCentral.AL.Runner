// al-runner issue 9864: the cells of the probe of corpus PR 1710 that the runner refused after issue 9712 (tests/al-language-isolation-probe/
// src/RpP9TwoHandlers.al, read on a local BC 29.0 under Microsoft's runner, and on 27.5, 28.5 and 29.0 in the review). Each test checks
// what the handlers saw and fails with its own error when that differs, so the outcome is the reading: the "not executed" text,
// or the test's own error.
codeunit 98640 "NHL Cells"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Hits: Integer;
        Seen: Text;

    local procedure Messages(Count: Integer): Text
    begin
        Hits := 0;
        Seen := '';
        if Count >= 1 then
            Message('m1');
        if Count >= 2 then
            Message('m2');
        exit('hits=' + Format(Hits) + ' seen=' + Seen);
    end;

    local procedure Check(Expected: Text; Actual: Text)
    begin
        if Actual <> Expected then
            Error('read %1, BC read %2', Actual, Expected);
    end;

    // RpP9TwoHandlers.al:120-125, :272-275. BC: fails with "The following UI handlers were not executed: CfmYes".
    [Test]
    [HandlerFunctions('CfmNo,CfmYes')]
    procedure TwoConfirms_NoFirst()
    begin
        Check('reply=No,No', 'reply=' + Format(Confirm('q1')) + ',' + Format(Confirm('q2')));
    end;

    // RpP9TwoHandlers.al:127-132, :278-281. BC: fails with "The following UI handlers were not executed: MsgH1,CfmYes".
    [Test]
    [HandlerFunctions('MsgH1,CfmYes')]
    procedure MixedKinds_NoneRaised()
    begin
        Check('hits=0 seen=', Messages(0));
    end;

    // RpP9TwoHandlers.al:134-140, :283-287. BC: MsgH1 takes the Message; the test fails with its own error, boom; MsgH2 is not reported.
    [Test]
    [HandlerFunctions('MsgH1,MsgH2')]
    procedure MessageThenError()
    begin
        Check('hits=1 seen=H1:m1;', Messages(1));
        Error('boom');
    end;

    // RpP9TwoHandlers.al:142-147, :289-293. BC: fails with "The following UI handlers were not executed: MsgH2,MsgH3".
    [Test]
    [HandlerFunctions('MsgH1,MsgH2,MsgH3')]
    procedure ThreeHandlers_OneMessage()
    begin
        Check('hits=1 seen=H1:m1;', Messages(1));
    end;

    // RpP9TwoHandlers.al:149-157, :295-299. BC: fails with "The following UI handlers were not executed: MsgH1".
    [Test]
    [HandlerFunctions('MsgH2,CfmYes,MsgH1')]
    procedure MixedKinds_OneOfEach()
    var
        Reading: Text;
    begin
        Reading := Messages(1);
        Check('hits=10 seen=H2:m1; reply=Yes', Reading + ' reply=' + Format(Confirm('q1')));
    end;

    [MessageHandler]
    procedure MsgH1(Msg: Text[1024])
    begin
        Hits += 1;
        Seen += 'H1:' + Msg + ';';
    end;

    [MessageHandler]
    procedure MsgH2(Msg: Text[1024])
    begin
        Hits += 10;
        Seen += 'H2:' + Msg + ';';
    end;

    [MessageHandler]
    procedure MsgH3(Msg: Text[1024])
    begin
        Hits += 100;
        Seen += 'H3:' + Msg + ';';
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
