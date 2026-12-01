// al-runner issue 9712: two handlers of one kind bound to one test. The cells of the corpus probe (corpus PR 1710,
// tests/al-language-isolation-probe/src/RpP9TwoHandlers.al), each read on a local BC 29.0 under Microsoft's runner: the first
// handler listed takes every call of its kind, and a test that ends without an error then fails with
// "The following UI handlers were not executed: <names>". Each test checks what the handlers saw and fails with its own
// error when that differs, so the outcome is the reading: the "not executed" text, or the own error.
codeunit 97120 "THK Cells"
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

    // BC 29.0: fails with "The following UI handlers were not executed: MsgH2".
    [Test]
    [HandlerFunctions('MsgH1,MsgH2')]
    procedure OneMessage_H1First()
    begin
        Check('hits=1 seen=H1:m1;', Messages(1));
    end;

    // BC 29.0: fails with "The following UI handlers were not executed: MsgH1".
    [Test]
    [HandlerFunctions('MsgH2,MsgH1')]
    procedure OneMessage_H2First()
    begin
        Check('hits=10 seen=H2:m1;', Messages(1));
    end;

    // BC 29.0: fails with "The following UI handlers were not executed: MsgH2".
    [Test]
    [HandlerFunctions('MsgH1,MsgH2')]
    procedure TwoMessages_H1First()
    begin
        Check('hits=2 seen=H1:m1;H1:m2;', Messages(2));
    end;

    // BC 29.0: fails with "The following UI handlers were not executed: MsgH1".
    [Test]
    [HandlerFunctions('MsgH2,MsgH1')]
    procedure TwoMessages_H2First()
    begin
        Check('hits=20 seen=H2:m1;H2:m2;', Messages(2));
    end;

    // BC 29.0: fails with "The following UI handlers were not executed: MsgH1,MsgH2".
    [Test]
    [HandlerFunctions('MsgH1,MsgH2')]
    procedure NeitherCalled()
    begin
        Check('hits=0 seen=', Messages(0));
    end;

    // BC 27.5, 28.5 and 29.0: fails with "The following UI handlers were not executed: MsgH2,MsgH1" (list order).
    [Test]
    [HandlerFunctions('MsgH2,MsgH1')]
    procedure NeitherCalled_H2First()
    begin
        Check('hits=0 seen=', Messages(0));
    end;

    // BC 29.0: fails with "The following UI handlers were not executed: CfmNo".
    [Test]
    [HandlerFunctions('CfmYes,CfmNo')]
    procedure Confirm_YesFirst()
    begin
        Check('reply=Yes', 'reply=' + Format(Confirm('q1')));
    end;

    // BC 29.0: fails with "The following UI handlers were not executed: CfmYes".
    [Test]
    [HandlerFunctions('CfmNo,CfmYes')]
    procedure Confirm_NoFirst()
    begin
        Check('reply=No', 'reply=' + Format(Confirm('q1')));
    end;

    // BC 29.0: passes (one handler, the control).
    [Test]
    [HandlerFunctions('MsgH1')]
    procedure OneHandler_Control()
    begin
        Check('hits=1 seen=H1:m1;', Messages(1));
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
