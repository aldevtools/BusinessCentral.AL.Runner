// al-runner issue 9864: the shapes next to the cells of Cells.al that the probe (corpus PR 1710) does not measure. One test codeunit
// per test (generated from one template): a test that is refused when it ends makes the later tests of its codeunit not run.
// A test that main refuses and head still refuses is not a difference (another refusal text is not one); a list of two kinds
// that is not the cell ends as on main.

codeunit 98641 "NHL N1"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Hits: Integer;
        Zero: Integer;

    local procedure Messages(Count: Integer)
    begin
        if Count >= 1 then
            Message('m1');
        if Count >= 2 then
            Message('m2');
    end;

    local procedure MessageThenFail()
    begin
        Messages(1);
        Error('boom');
    end;

    local procedure Ask()
    begin
        if Confirm('q1') then;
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
    procedure MsgH4(Msg: Text[1024])
    begin
        Hits += 1000;
    end;

    [MessageHandler]
    procedure MsgBoom(Msg: Text[1024])
    begin
        Error('handler boom');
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

    [ConfirmHandler]
    procedure CfmMaybe(Question: Text[1024]; var Reply: Boolean)
    begin
        Reply := true;
    end;

    [StrMenuHandler]
    procedure MenuA(Options: Text[1024]; var Choice: Integer; Instruction: Text[1024])
    begin
        Choice := 1;
    end;

    // Three handlers listed in another order than declared.
    [Test]
    [HandlerFunctions('MsgH2,MsgH1,MsgH3')]
    procedure Three_OtherListOrder()
    begin
        Messages(1);
    end;
}

codeunit 98642 "NHL N2"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Hits: Integer;
        Zero: Integer;

    local procedure Messages(Count: Integer)
    begin
        if Count >= 1 then
            Message('m1');
        if Count >= 2 then
            Message('m2');
    end;

    local procedure MessageThenFail()
    begin
        Messages(1);
        Error('boom');
    end;

    local procedure Ask()
    begin
        if Confirm('q1') then;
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
    procedure MsgH4(Msg: Text[1024])
    begin
        Hits += 1000;
    end;

    [MessageHandler]
    procedure MsgBoom(Msg: Text[1024])
    begin
        Error('handler boom');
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

    [ConfirmHandler]
    procedure CfmMaybe(Question: Text[1024]; var Reply: Boolean)
    begin
        Reply := true;
    end;

    [StrMenuHandler]
    procedure MenuA(Options: Text[1024]; var Choice: Integer; Instruction: Text[1024])
    begin
        Choice := 1;
    end;

    // Two Messages under three handlers.
    [Test]
    [HandlerFunctions('MsgH1,MsgH2,MsgH3')]
    procedure Three_TwoMessages()
    begin
        Messages(2);
    end;
}

codeunit 98643 "NHL N3"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Hits: Integer;
        Zero: Integer;

    local procedure Messages(Count: Integer)
    begin
        if Count >= 1 then
            Message('m1');
        if Count >= 2 then
            Message('m2');
    end;

    local procedure MessageThenFail()
    begin
        Messages(1);
        Error('boom');
    end;

    local procedure Ask()
    begin
        if Confirm('q1') then;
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
    procedure MsgH4(Msg: Text[1024])
    begin
        Hits += 1000;
    end;

    [MessageHandler]
    procedure MsgBoom(Msg: Text[1024])
    begin
        Error('handler boom');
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

    [ConfirmHandler]
    procedure CfmMaybe(Question: Text[1024]; var Reply: Boolean)
    begin
        Reply := true;
    end;

    [StrMenuHandler]
    procedure MenuA(Options: Text[1024]; var Choice: Integer; Instruction: Text[1024])
    begin
        Choice := 1;
    end;

    // No Message under three handlers.
    [Test]
    [HandlerFunctions('MsgH1,MsgH2,MsgH3')]
    procedure Three_NoMessage()
    begin
        Messages(0);
    end;
}

codeunit 98644 "NHL N4"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Hits: Integer;
        Zero: Integer;

    local procedure Messages(Count: Integer)
    begin
        if Count >= 1 then
            Message('m1');
        if Count >= 2 then
            Message('m2');
    end;

    local procedure MessageThenFail()
    begin
        Messages(1);
        Error('boom');
    end;

    local procedure Ask()
    begin
        if Confirm('q1') then;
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
    procedure MsgH4(Msg: Text[1024])
    begin
        Hits += 1000;
    end;

    [MessageHandler]
    procedure MsgBoom(Msg: Text[1024])
    begin
        Error('handler boom');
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

    [ConfirmHandler]
    procedure CfmMaybe(Question: Text[1024]; var Reply: Boolean)
    begin
        Reply := true;
    end;

    [StrMenuHandler]
    procedure MenuA(Options: Text[1024]; var Choice: Integer; Instruction: Text[1024])
    begin
        Choice := 1;
    end;

    // Four handlers of one kind.
    [Test]
    [HandlerFunctions('MsgH1,MsgH2,MsgH3,MsgH4')]
    procedure Three_FourHandlers()
    begin
        Messages(1);
    end;
}

codeunit 98645 "NHL N5"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Hits: Integer;
        Zero: Integer;

    local procedure Messages(Count: Integer)
    begin
        if Count >= 1 then
            Message('m1');
        if Count >= 2 then
            Message('m2');
    end;

    local procedure MessageThenFail()
    begin
        Messages(1);
        Error('boom');
    end;

    local procedure Ask()
    begin
        if Confirm('q1') then;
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
    procedure MsgH4(Msg: Text[1024])
    begin
        Hits += 1000;
    end;

    [MessageHandler]
    procedure MsgBoom(Msg: Text[1024])
    begin
        Error('handler boom');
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

    [ConfirmHandler]
    procedure CfmMaybe(Question: Text[1024]; var Reply: Boolean)
    begin
        Reply := true;
    end;

    [StrMenuHandler]
    procedure MenuA(Options: Text[1024]; var Choice: Integer; Instruction: Text[1024])
    begin
        Choice := 1;
    end;

    // The Message is raised by the test method itself.
    [Test]
    [HandlerFunctions('MsgH1,MsgH2,MsgH3')]
    procedure Three_MessageFromTestMethod()
    begin
        Message('m1');
    end;
}

codeunit 98646 "NHL N6"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Hits: Integer;
        Zero: Integer;

    local procedure Messages(Count: Integer)
    begin
        if Count >= 1 then
            Message('m1');
        if Count >= 2 then
            Message('m2');
    end;

    local procedure MessageThenFail()
    begin
        Messages(1);
        Error('boom');
    end;

    local procedure Ask()
    begin
        if Confirm('q1') then;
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
    procedure MsgH4(Msg: Text[1024])
    begin
        Hits += 1000;
    end;

    [MessageHandler]
    procedure MsgBoom(Msg: Text[1024])
    begin
        Error('handler boom');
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

    [ConfirmHandler]
    procedure CfmMaybe(Question: Text[1024]; var Reply: Boolean)
    begin
        Reply := true;
    end;

    [StrMenuHandler]
    procedure MenuA(Options: Text[1024]; var Choice: Integer; Instruction: Text[1024])
    begin
        Choice := 1;
    end;

    // The three, one Message, then the test method's own error.
    [Test]
    [HandlerFunctions('MsgH1,MsgH2,MsgH3')]
    procedure Three_ThenOwnError()
    begin
        Messages(1);
        Error('boom');
    end;
}

codeunit 98647 "NHL N7"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Hits: Integer;
        Zero: Integer;

    local procedure Messages(Count: Integer)
    begin
        if Count >= 1 then
            Message('m1');
        if Count >= 2 then
            Message('m2');
    end;

    local procedure MessageThenFail()
    begin
        Messages(1);
        Error('boom');
    end;

    local procedure Ask()
    begin
        if Confirm('q1') then;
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
    procedure MsgH4(Msg: Text[1024])
    begin
        Hits += 1000;
    end;

    [MessageHandler]
    procedure MsgBoom(Msg: Text[1024])
    begin
        Error('handler boom');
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

    [ConfirmHandler]
    procedure CfmMaybe(Question: Text[1024]; var Reply: Boolean)
    begin
        Reply := true;
    end;

    [StrMenuHandler]
    procedure MenuA(Options: Text[1024]; var Choice: Integer; Instruction: Text[1024])
    begin
        Choice := 1;
    end;

    // The list written with a space.
    [Test]
    [HandlerFunctions('MsgH1, MsgH2,MsgH3')]
    procedure Three_ListWithASpace()
    begin
        Messages(1);
    end;
}

codeunit 98648 "NHL N8"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Hits: Integer;
        Zero: Integer;

    local procedure Messages(Count: Integer)
    begin
        if Count >= 1 then
            Message('m1');
        if Count >= 2 then
            Message('m2');
    end;

    local procedure MessageThenFail()
    begin
        Messages(1);
        Error('boom');
    end;

    local procedure Ask()
    begin
        if Confirm('q1') then;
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
    procedure MsgH4(Msg: Text[1024])
    begin
        Hits += 1000;
    end;

    [MessageHandler]
    procedure MsgBoom(Msg: Text[1024])
    begin
        Error('handler boom');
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

    [ConfirmHandler]
    procedure CfmMaybe(Question: Text[1024]; var Reply: Boolean)
    begin
        Reply := true;
    end;

    [StrMenuHandler]
    procedure MenuA(Options: Text[1024]; var Choice: Integer; Instruction: Text[1024])
    begin
        Choice := 1;
    end;

    // Three Confirm handlers.
    [Test]
    [HandlerFunctions('CfmYes,CfmNo,CfmMaybe')]
    procedure Three_Confirms()
    begin
        if Confirm('q1') then;
    end;
}

codeunit 98649 "NHL N9"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Hits: Integer;
        Zero: Integer;

    local procedure Messages(Count: Integer)
    begin
        if Count >= 1 then
            Message('m1');
        if Count >= 2 then
            Message('m2');
    end;

    local procedure MessageThenFail()
    begin
        Messages(1);
        Error('boom');
    end;

    local procedure Ask()
    begin
        if Confirm('q1') then;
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
    procedure MsgH4(Msg: Text[1024])
    begin
        Hits += 1000;
    end;

    [MessageHandler]
    procedure MsgBoom(Msg: Text[1024])
    begin
        Error('handler boom');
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

    [ConfirmHandler]
    procedure CfmMaybe(Question: Text[1024]; var Reply: Boolean)
    begin
        Reply := true;
    end;

    [StrMenuHandler]
    procedure MenuA(Options: Text[1024]; var Choice: Integer; Instruction: Text[1024])
    begin
        Choice := 1;
    end;

    // The test fails with its own error before any Message.
    [Test]
    [HandlerFunctions('MsgH1,MsgH2')]
    procedure Err_BeforeAnyMessage()
    begin
        Error('boom');
    end;
}

codeunit 98650 "NHL N10"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Hits: Integer;
        Zero: Integer;

    local procedure Messages(Count: Integer)
    begin
        if Count >= 1 then
            Message('m1');
        if Count >= 2 then
            Message('m2');
    end;

    local procedure MessageThenFail()
    begin
        Messages(1);
        Error('boom');
    end;

    local procedure Ask()
    begin
        if Confirm('q1') then;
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
    procedure MsgH4(Msg: Text[1024])
    begin
        Hits += 1000;
    end;

    [MessageHandler]
    procedure MsgBoom(Msg: Text[1024])
    begin
        Error('handler boom');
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

    [ConfirmHandler]
    procedure CfmMaybe(Question: Text[1024]; var Reply: Boolean)
    begin
        Reply := true;
    end;

    [StrMenuHandler]
    procedure MenuA(Options: Text[1024]; var Choice: Integer; Instruction: Text[1024])
    begin
        Choice := 1;
    end;

    // Two Messages, then the test method's own error.
    [Test]
    [HandlerFunctions('MsgH1,MsgH2')]
    procedure Err_TwoMessagesThenError()
    begin
        Messages(2);
        Error('boom');
    end;
}

codeunit 98651 "NHL N11"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Hits: Integer;
        Zero: Integer;

    local procedure Messages(Count: Integer)
    begin
        if Count >= 1 then
            Message('m1');
        if Count >= 2 then
            Message('m2');
    end;

    local procedure MessageThenFail()
    begin
        Messages(1);
        Error('boom');
    end;

    local procedure Ask()
    begin
        if Confirm('q1') then;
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
    procedure MsgH4(Msg: Text[1024])
    begin
        Hits += 1000;
    end;

    [MessageHandler]
    procedure MsgBoom(Msg: Text[1024])
    begin
        Error('handler boom');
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

    [ConfirmHandler]
    procedure CfmMaybe(Question: Text[1024]; var Reply: Boolean)
    begin
        Reply := true;
    end;

    [StrMenuHandler]
    procedure MenuA(Options: Text[1024]; var Choice: Integer; Instruction: Text[1024])
    begin
        Choice := 1;
    end;

    // One Message, then an error that a local procedure raises.
    [Test]
    [HandlerFunctions('MsgH1,MsgH2')]
    procedure Err_InProcedure()
    begin
        MessageThenFail();
    end;
}

codeunit 98652 "NHL N12"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Hits: Integer;
        Zero: Integer;

    local procedure Messages(Count: Integer)
    begin
        if Count >= 1 then
            Message('m1');
        if Count >= 2 then
            Message('m2');
    end;

    local procedure MessageThenFail()
    begin
        Messages(1);
        Error('boom');
    end;

    local procedure Ask()
    begin
        if Confirm('q1') then;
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
    procedure MsgH4(Msg: Text[1024])
    begin
        Hits += 1000;
    end;

    [MessageHandler]
    procedure MsgBoom(Msg: Text[1024])
    begin
        Error('handler boom');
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

    [ConfirmHandler]
    procedure CfmMaybe(Question: Text[1024]; var Reply: Boolean)
    begin
        Reply := true;
    end;

    [StrMenuHandler]
    procedure MenuA(Options: Text[1024]; var Choice: Integer; Instruction: Text[1024])
    begin
        Choice := 1;
    end;

    // One Message, then a division by zero of the test method.
    [Test]
    [HandlerFunctions('MsgH1,MsgH2')]
    procedure Err_RuntimeError()
    begin
        Messages(1);
        Zero := 0;
        Hits := 1 div Zero;
    end;
}

codeunit 98653 "NHL N13"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Hits: Integer;
        Zero: Integer;

    local procedure Messages(Count: Integer)
    begin
        if Count >= 1 then
            Message('m1');
        if Count >= 2 then
            Message('m2');
    end;

    local procedure MessageThenFail()
    begin
        Messages(1);
        Error('boom');
    end;

    local procedure Ask()
    begin
        if Confirm('q1') then;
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
    procedure MsgH4(Msg: Text[1024])
    begin
        Hits += 1000;
    end;

    [MessageHandler]
    procedure MsgBoom(Msg: Text[1024])
    begin
        Error('handler boom');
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

    [ConfirmHandler]
    procedure CfmMaybe(Question: Text[1024]; var Reply: Boolean)
    begin
        Reply := true;
    end;

    [StrMenuHandler]
    procedure MenuA(Options: Text[1024]; var Choice: Integer; Instruction: Text[1024])
    begin
        Choice := 1;
    end;

    // The first handler raises an error.
    [Test]
    [HandlerFunctions('MsgBoom,MsgH2')]
    procedure Err_HandlerError()
    begin
        Messages(1);
    end;
}

codeunit 98654 "NHL N14"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Hits: Integer;
        Zero: Integer;

    local procedure Messages(Count: Integer)
    begin
        if Count >= 1 then
            Message('m1');
        if Count >= 2 then
            Message('m2');
    end;

    local procedure MessageThenFail()
    begin
        Messages(1);
        Error('boom');
    end;

    local procedure Ask()
    begin
        if Confirm('q1') then;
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
    procedure MsgH4(Msg: Text[1024])
    begin
        Hits += 1000;
    end;

    [MessageHandler]
    procedure MsgBoom(Msg: Text[1024])
    begin
        Error('handler boom');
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

    [ConfirmHandler]
    procedure CfmMaybe(Question: Text[1024]; var Reply: Boolean)
    begin
        Reply := true;
    end;

    [StrMenuHandler]
    procedure MenuA(Options: Text[1024]; var Choice: Integer; Instruction: Text[1024])
    begin
        Choice := 1;
    end;

    // One Confirm, then the test method's own error.
    [Test]
    [HandlerFunctions('CfmYes,CfmNo')]
    procedure Err_ConfirmThenError()
    begin
        if Confirm('q1') then;
        Error('boom');
    end;
}

codeunit 98655 "NHL N15"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Hits: Integer;
        Zero: Integer;

    local procedure Messages(Count: Integer)
    begin
        if Count >= 1 then
            Message('m1');
        if Count >= 2 then
            Message('m2');
    end;

    local procedure MessageThenFail()
    begin
        Messages(1);
        Error('boom');
    end;

    local procedure Ask()
    begin
        if Confirm('q1') then;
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
    procedure MsgH4(Msg: Text[1024])
    begin
        Hits += 1000;
    end;

    [MessageHandler]
    procedure MsgBoom(Msg: Text[1024])
    begin
        Error('handler boom');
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

    [ConfirmHandler]
    procedure CfmMaybe(Question: Text[1024]; var Reply: Boolean)
    begin
        Reply := true;
    end;

    [StrMenuHandler]
    procedure MenuA(Options: Text[1024]; var Choice: Integer; Instruction: Text[1024])
    begin
        Choice := 1;
    end;

    // The cell MessageThenError under TransactionModel AutoRollback.
    [Test]
    [TransactionModel(TransactionModel::AutoRollback)]
    [HandlerFunctions('MsgH1,MsgH2')]
    procedure Err_AutoRollback()
    begin
        Messages(1);
        Error('boom');
    end;
}

codeunit 98656 "NHL N16"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Hits: Integer;
        Zero: Integer;

    local procedure Messages(Count: Integer)
    begin
        if Count >= 1 then
            Message('m1');
        if Count >= 2 then
            Message('m2');
    end;

    local procedure MessageThenFail()
    begin
        Messages(1);
        Error('boom');
    end;

    local procedure Ask()
    begin
        if Confirm('q1') then;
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
    procedure MsgH4(Msg: Text[1024])
    begin
        Hits += 1000;
    end;

    [MessageHandler]
    procedure MsgBoom(Msg: Text[1024])
    begin
        Error('handler boom');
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

    [ConfirmHandler]
    procedure CfmMaybe(Question: Text[1024]; var Reply: Boolean)
    begin
        Reply := true;
    end;

    [StrMenuHandler]
    procedure MenuA(Options: Text[1024]; var Choice: Integer; Instruction: Text[1024])
    begin
        Choice := 1;
    end;

    // One Message, then the test method's own error with a numeric format argument (an argument is not measured: main's refusal).
    [Test]
    [HandlerFunctions('MsgH1,MsgH2')]
    procedure Err_WithArgument()
    begin
        Messages(1);
        Error('boom %1', 1);
    end;
}

codeunit 98657 "NHL N17"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Hits: Integer;
        Zero: Integer;

    local procedure Messages(Count: Integer)
    begin
        if Count >= 1 then
            Message('m1');
        if Count >= 2 then
            Message('m2');
    end;

    local procedure MessageThenFail()
    begin
        Messages(1);
        Error('boom');
    end;

    local procedure Ask()
    begin
        if Confirm('q1') then;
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
    procedure MsgH4(Msg: Text[1024])
    begin
        Hits += 1000;
    end;

    [MessageHandler]
    procedure MsgBoom(Msg: Text[1024])
    begin
        Error('handler boom');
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

    [ConfirmHandler]
    procedure CfmMaybe(Question: Text[1024]; var Reply: Boolean)
    begin
        Reply := true;
    end;

    [StrMenuHandler]
    procedure MenuA(Options: Text[1024]; var Choice: Integer; Instruction: Text[1024])
    begin
        Choice := 1;
    end;

    // Two Messages and a Confirm under the mixed list.
    [Test]
    [HandlerFunctions('MsgH2,CfmYes,MsgH1')]
    procedure Mixed_TwoMessagesAndAConfirm()
    begin
        Messages(2);
        if Confirm('q1') then;
    end;
}

codeunit 98658 "NHL N18"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Hits: Integer;
        Zero: Integer;

    local procedure Messages(Count: Integer)
    begin
        if Count >= 1 then
            Message('m1');
        if Count >= 2 then
            Message('m2');
    end;

    local procedure MessageThenFail()
    begin
        Messages(1);
        Error('boom');
    end;

    local procedure Ask()
    begin
        if Confirm('q1') then;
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
    procedure MsgH4(Msg: Text[1024])
    begin
        Hits += 1000;
    end;

    [MessageHandler]
    procedure MsgBoom(Msg: Text[1024])
    begin
        Error('handler boom');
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

    [ConfirmHandler]
    procedure CfmMaybe(Question: Text[1024]; var Reply: Boolean)
    begin
        Reply := true;
    end;

    [StrMenuHandler]
    procedure MenuA(Options: Text[1024]; var Choice: Integer; Instruction: Text[1024])
    begin
        Choice := 1;
    end;

    // The Confirm before the Message.
    [Test]
    [HandlerFunctions('MsgH2,CfmYes,MsgH1')]
    procedure Mixed_ConfirmBeforeTheMessage()
    begin
        if Confirm('q1') then;
        Messages(1);
    end;
}

codeunit 98659 "NHL N19"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Hits: Integer;
        Zero: Integer;

    local procedure Messages(Count: Integer)
    begin
        if Count >= 1 then
            Message('m1');
        if Count >= 2 then
            Message('m2');
    end;

    local procedure MessageThenFail()
    begin
        Messages(1);
        Error('boom');
    end;

    local procedure Ask()
    begin
        if Confirm('q1') then;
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
    procedure MsgH4(Msg: Text[1024])
    begin
        Hits += 1000;
    end;

    [MessageHandler]
    procedure MsgBoom(Msg: Text[1024])
    begin
        Error('handler boom');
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

    [ConfirmHandler]
    procedure CfmMaybe(Question: Text[1024]; var Reply: Boolean)
    begin
        Reply := true;
    end;

    [StrMenuHandler]
    procedure MenuA(Options: Text[1024]; var Choice: Integer; Instruction: Text[1024])
    begin
        Choice := 1;
    end;

    // Neither a Message nor a Confirm under the mixed list.
    [Test]
    [HandlerFunctions('MsgH2,CfmYes,MsgH1')]
    procedure Mixed_NoDialogs()
    begin
        Messages(0);
    end;
}

codeunit 98660 "NHL N20"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Hits: Integer;
        Zero: Integer;

    local procedure Messages(Count: Integer)
    begin
        if Count >= 1 then
            Message('m1');
        if Count >= 2 then
            Message('m2');
    end;

    local procedure MessageThenFail()
    begin
        Messages(1);
        Error('boom');
    end;

    local procedure Ask()
    begin
        if Confirm('q1') then;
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
    procedure MsgH4(Msg: Text[1024])
    begin
        Hits += 1000;
    end;

    [MessageHandler]
    procedure MsgBoom(Msg: Text[1024])
    begin
        Error('handler boom');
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

    [ConfirmHandler]
    procedure CfmMaybe(Question: Text[1024]; var Reply: Boolean)
    begin
        Reply := true;
    end;

    [StrMenuHandler]
    procedure MenuA(Options: Text[1024]; var Choice: Integer; Instruction: Text[1024])
    begin
        Choice := 1;
    end;

    // The mixed list in another order.
    [Test]
    [HandlerFunctions('MsgH1,CfmYes,MsgH2')]
    procedure Mixed_OtherListOrder()
    begin
        Messages(1);
        if Confirm('q1') then;
    end;
}

codeunit 98661 "NHL N21"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Hits: Integer;
        Zero: Integer;

    local procedure Messages(Count: Integer)
    begin
        if Count >= 1 then
            Message('m1');
        if Count >= 2 then
            Message('m2');
    end;

    local procedure MessageThenFail()
    begin
        Messages(1);
        Error('boom');
    end;

    local procedure Ask()
    begin
        if Confirm('q1') then;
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
    procedure MsgH4(Msg: Text[1024])
    begin
        Hits += 1000;
    end;

    [MessageHandler]
    procedure MsgBoom(Msg: Text[1024])
    begin
        Error('handler boom');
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

    [ConfirmHandler]
    procedure CfmMaybe(Question: Text[1024]; var Reply: Boolean)
    begin
        Reply := true;
    end;

    [StrMenuHandler]
    procedure MenuA(Options: Text[1024]; var Choice: Integer; Instruction: Text[1024])
    begin
        Choice := 1;
    end;

    // The Confirm listed first.
    [Test]
    [HandlerFunctions('CfmYes,MsgH2,MsgH1')]
    procedure Mixed_ConfirmFirstInList()
    begin
        Messages(1);
        if Confirm('q1') then;
    end;
}

codeunit 98662 "NHL N22"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Hits: Integer;
        Zero: Integer;

    local procedure Messages(Count: Integer)
    begin
        if Count >= 1 then
            Message('m1');
        if Count >= 2 then
            Message('m2');
    end;

    local procedure MessageThenFail()
    begin
        Messages(1);
        Error('boom');
    end;

    local procedure Ask()
    begin
        if Confirm('q1') then;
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
    procedure MsgH4(Msg: Text[1024])
    begin
        Hits += 1000;
    end;

    [MessageHandler]
    procedure MsgBoom(Msg: Text[1024])
    begin
        Error('handler boom');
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

    [ConfirmHandler]
    procedure CfmMaybe(Question: Text[1024]; var Reply: Boolean)
    begin
        Reply := true;
    end;

    [StrMenuHandler]
    procedure MenuA(Options: Text[1024]; var Choice: Integer; Instruction: Text[1024])
    begin
        Choice := 1;
    end;

    // The Confirm is raised by a local procedure.
    [Test]
    [HandlerFunctions('MsgH2,CfmYes,MsgH1')]
    procedure Mixed_ConfirmFromLocalProcedure()
    begin
        Messages(1);
        Ask();
    end;
}

codeunit 98663 "NHL N23"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Hits: Integer;
        Zero: Integer;

    local procedure Messages(Count: Integer)
    begin
        if Count >= 1 then
            Message('m1');
        if Count >= 2 then
            Message('m2');
    end;

    local procedure MessageThenFail()
    begin
        Messages(1);
        Error('boom');
    end;

    local procedure Ask()
    begin
        if Confirm('q1') then;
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
    procedure MsgH4(Msg: Text[1024])
    begin
        Hits += 1000;
    end;

    [MessageHandler]
    procedure MsgBoom(Msg: Text[1024])
    begin
        Error('handler boom');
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

    [ConfirmHandler]
    procedure CfmMaybe(Question: Text[1024]; var Reply: Boolean)
    begin
        Reply := true;
    end;

    [StrMenuHandler]
    procedure MenuA(Options: Text[1024]; var Choice: Integer; Instruction: Text[1024])
    begin
        Choice := 1;
    end;

    // One Message, then an error, under the mixed list.
    [Test]
    [HandlerFunctions('MsgH2,CfmYes,MsgH1')]
    procedure Mixed_ThenError()
    begin
        Messages(1);
        Error('boom');
    end;
}

codeunit 98664 "NHL N24"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Hits: Integer;
        Zero: Integer;

    local procedure Messages(Count: Integer)
    begin
        if Count >= 1 then
            Message('m1');
        if Count >= 2 then
            Message('m2');
    end;

    local procedure MessageThenFail()
    begin
        Messages(1);
        Error('boom');
    end;

    local procedure Ask()
    begin
        if Confirm('q1') then;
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
    procedure MsgH4(Msg: Text[1024])
    begin
        Hits += 1000;
    end;

    [MessageHandler]
    procedure MsgBoom(Msg: Text[1024])
    begin
        Error('handler boom');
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

    [ConfirmHandler]
    procedure CfmMaybe(Question: Text[1024]; var Reply: Boolean)
    begin
        Reply := true;
    end;

    [StrMenuHandler]
    procedure MenuA(Options: Text[1024]; var Choice: Integer; Instruction: Text[1024])
    begin
        Choice := 1;
    end;

    // A Message and a Confirm handler, the Confirm listed first (main's text).
    [Test]
    [HandlerFunctions('CfmYes,MsgH1')]
    procedure Kinds_ConfirmListedFirst()
    begin
        Messages(0);
    end;
}

codeunit 98665 "NHL N25"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Hits: Integer;
        Zero: Integer;

    local procedure Messages(Count: Integer)
    begin
        if Count >= 1 then
            Message('m1');
        if Count >= 2 then
            Message('m2');
    end;

    local procedure MessageThenFail()
    begin
        Messages(1);
        Error('boom');
    end;

    local procedure Ask()
    begin
        if Confirm('q1') then;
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
    procedure MsgH4(Msg: Text[1024])
    begin
        Hits += 1000;
    end;

    [MessageHandler]
    procedure MsgBoom(Msg: Text[1024])
    begin
        Error('handler boom');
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

    [ConfirmHandler]
    procedure CfmMaybe(Question: Text[1024]; var Reply: Boolean)
    begin
        Reply := true;
    end;

    [StrMenuHandler]
    procedure MenuA(Options: Text[1024]; var Choice: Integer; Instruction: Text[1024])
    begin
        Choice := 1;
    end;

    // The cell MixedKinds_NoneRaised with a Message raised: one handler is left (main's text).
    [Test]
    [HandlerFunctions('MsgH1,CfmYes')]
    procedure Kinds_MessageRaised()
    begin
        Messages(1);
    end;
}

codeunit 98666 "NHL N26"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Hits: Integer;
        Zero: Integer;

    local procedure Messages(Count: Integer)
    begin
        if Count >= 1 then
            Message('m1');
        if Count >= 2 then
            Message('m2');
    end;

    local procedure MessageThenFail()
    begin
        Messages(1);
        Error('boom');
    end;

    local procedure Ask()
    begin
        if Confirm('q1') then;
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
    procedure MsgH4(Msg: Text[1024])
    begin
        Hits += 1000;
    end;

    [MessageHandler]
    procedure MsgBoom(Msg: Text[1024])
    begin
        Error('handler boom');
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

    [ConfirmHandler]
    procedure CfmMaybe(Question: Text[1024]; var Reply: Boolean)
    begin
        Reply := true;
    end;

    [StrMenuHandler]
    procedure MenuA(Options: Text[1024]; var Choice: Integer; Instruction: Text[1024])
    begin
        Choice := 1;
    end;

    // The cell MixedKinds_NoneRaised under TransactionModel AutoRollback (main's text).
    [Test]
    [TransactionModel(TransactionModel::AutoRollback)]
    [HandlerFunctions('MsgH1,CfmYes')]
    procedure Kinds_AutoRollback()
    begin
        Messages(0);
    end;
}

codeunit 98667 "NHL N27"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Hits: Integer;
        Zero: Integer;

    local procedure Messages(Count: Integer)
    begin
        if Count >= 1 then
            Message('m1');
        if Count >= 2 then
            Message('m2');
    end;

    local procedure MessageThenFail()
    begin
        Messages(1);
        Error('boom');
    end;

    local procedure Ask()
    begin
        if Confirm('q1') then;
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
    procedure MsgH4(Msg: Text[1024])
    begin
        Hits += 1000;
    end;

    [MessageHandler]
    procedure MsgBoom(Msg: Text[1024])
    begin
        Error('handler boom');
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

    [ConfirmHandler]
    procedure CfmMaybe(Question: Text[1024]; var Reply: Boolean)
    begin
        Reply := true;
    end;

    [StrMenuHandler]
    procedure MenuA(Options: Text[1024]; var Choice: Integer; Instruction: Text[1024])
    begin
        Choice := 1;
    end;

    // A Message, a Confirm and a StrMenu handler (main's text).
    [Test]
    [HandlerFunctions('MsgH1,CfmYes,MenuA')]
    procedure Kinds_ThreeKinds()
    begin
        Messages(0);
    end;
}

codeunit 98668 "NHL N28"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Hits: Integer;
        Zero: Integer;

    local procedure Messages(Count: Integer)
    begin
        if Count >= 1 then
            Message('m1');
        if Count >= 2 then
            Message('m2');
    end;

    local procedure MessageThenFail()
    begin
        Messages(1);
        Error('boom');
    end;

    local procedure Ask()
    begin
        if Confirm('q1') then;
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
    procedure MsgH4(Msg: Text[1024])
    begin
        Hits += 1000;
    end;

    [MessageHandler]
    procedure MsgBoom(Msg: Text[1024])
    begin
        Error('handler boom');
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

    [ConfirmHandler]
    procedure CfmMaybe(Question: Text[1024]; var Reply: Boolean)
    begin
        Reply := true;
    end;

    [StrMenuHandler]
    procedure MenuA(Options: Text[1024]; var Choice: Integer; Instruction: Text[1024])
    begin
        Choice := 1;
    end;

    // A Message and a StrMenu handler (main's text).
    [Test]
    [HandlerFunctions('MsgH1,MenuA')]
    procedure Kinds_MessageAndMenu()
    begin
        Messages(0);
    end;
}

codeunit 98669 "NHL N29"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Hits: Integer;
        Zero: Integer;

    local procedure Messages(Count: Integer)
    begin
        if Count >= 1 then
            Message('m1');
        if Count >= 2 then
            Message('m2');
    end;

    local procedure MessageThenFail()
    begin
        Messages(1);
        Error('boom');
    end;

    local procedure Ask()
    begin
        if Confirm('q1') then;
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
    procedure MsgH4(Msg: Text[1024])
    begin
        Hits += 1000;
    end;

    [MessageHandler]
    procedure MsgBoom(Msg: Text[1024])
    begin
        Error('handler boom');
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

    [ConfirmHandler]
    procedure CfmMaybe(Question: Text[1024]; var Reply: Boolean)
    begin
        Reply := true;
    end;

    [StrMenuHandler]
    procedure MenuA(Options: Text[1024]; var Choice: Integer; Instruction: Text[1024])
    begin
        Choice := 1;
    end;

    // The cell MixedKinds_NoneRaised with a Confirm raised by the test method: one handler is left (main's text).
    [Test]
    [HandlerFunctions('MsgH1,CfmYes')]
    procedure Kinds_ConfirmRaised()
    begin
        if Confirm('q1') then;
    end;
}

codeunit 98670 "NHL N30"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Hits: Integer;
        Zero: Integer;

    local procedure Messages(Count: Integer)
    begin
        if Count >= 1 then
            Message('m1');
        if Count >= 2 then
            Message('m2');
    end;

    local procedure MessageThenFail()
    begin
        Messages(1);
        Error('boom');
    end;

    local procedure Ask()
    begin
        if Confirm('q1') then;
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
    procedure MsgH4(Msg: Text[1024])
    begin
        Hits += 1000;
    end;

    [MessageHandler]
    procedure MsgBoom(Msg: Text[1024])
    begin
        Error('handler boom');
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

    [ConfirmHandler]
    procedure CfmMaybe(Question: Text[1024]; var Reply: Boolean)
    begin
        Reply := true;
    end;

    [StrMenuHandler]
    procedure MenuA(Options: Text[1024]; var Choice: Integer; Instruction: Text[1024])
    begin
        Choice := 1;
    end;

    // A Confirm and a Message handler, the Confirm listed first, a Message raised (main's text).
    [Test]
    [HandlerFunctions('CfmYes,MsgH1')]
    procedure Kinds_ConfirmFirstMessageRaised()
    begin
        Messages(1);
    end;
}

codeunit 98671 "NHL N31"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Hits: Integer;
        Zero: Integer;

    local procedure Messages(Count: Integer)
    begin
        if Count >= 1 then
            Message('m1');
        if Count >= 2 then
            Message('m2');
    end;

    local procedure MessageThenFail()
    begin
        Messages(1);
        Error('boom');
    end;

    local procedure Ask()
    begin
        if Confirm('q1') then;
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
    procedure MsgH4(Msg: Text[1024])
    begin
        Hits += 1000;
    end;

    [MessageHandler]
    procedure MsgBoom(Msg: Text[1024])
    begin
        Error('handler boom');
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

    [ConfirmHandler]
    procedure CfmMaybe(Question: Text[1024]; var Reply: Boolean)
    begin
        Reply := true;
    end;

    [StrMenuHandler]
    procedure MenuA(Options: Text[1024]; var Choice: Integer; Instruction: Text[1024])
    begin
        Choice := 1;
    end;

    // A Confirm and a Message handler, the Confirm listed first, a Confirm raised (main's text).
    [Test]
    [HandlerFunctions('CfmYes,MsgH1')]
    procedure Kinds_ConfirmFirstConfirmRaised()
    begin
        if Confirm('q1') then;
    end;
}

codeunit 98672 "NHL N32"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Hits: Integer;
        Zero: Integer;

    local procedure Messages(Count: Integer)
    begin
        if Count >= 1 then
            Message('m1');
        if Count >= 2 then
            Message('m2');
    end;

    local procedure MessageThenFail()
    begin
        Messages(1);
        Error('boom');
    end;

    local procedure Ask()
    begin
        if Confirm('q1') then;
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
    procedure MsgH4(Msg: Text[1024])
    begin
        Hits += 1000;
    end;

    [MessageHandler]
    procedure MsgBoom(Msg: Text[1024])
    begin
        Error('handler boom');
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

    [ConfirmHandler]
    procedure CfmMaybe(Question: Text[1024]; var Reply: Boolean)
    begin
        Reply := true;
    end;

    [StrMenuHandler]
    procedure MenuA(Options: Text[1024]; var Choice: Integer; Instruction: Text[1024])
    begin
        Choice := 1;
    end;

    // One Message, then the test method's own error with a Text argument (an argument is not measured: main's refusal).
    [Test]
    [HandlerFunctions('MsgH1,MsgH2')]
    procedure Err_WithTextArgument()
    begin
        Messages(1);
        Error('boom %1', 'x');
    end;
}

codeunit 98673 "NHL N33"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Hits: Integer;
        Zero: Integer;

    local procedure Messages(Count: Integer)
    begin
        if Count >= 1 then
            Message('m1');
        if Count >= 2 then
            Message('m2');
    end;

    local procedure MessageThenFail()
    begin
        Messages(1);
        Error('boom');
    end;

    local procedure Ask()
    begin
        if Confirm('q1') then;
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
    procedure MsgH4(Msg: Text[1024])
    begin
        Hits += 1000;
    end;

    [MessageHandler]
    procedure MsgBoom(Msg: Text[1024])
    begin
        Error('handler boom');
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

    [ConfirmHandler]
    procedure CfmMaybe(Question: Text[1024]; var Reply: Boolean)
    begin
        Reply := true;
    end;

    [StrMenuHandler]
    procedure MenuA(Options: Text[1024]; var Choice: Integer; Instruction: Text[1024])
    begin
        Choice := 1;
    end;

    // One Message, then the test method's own error with a literal that holds a percent sign (not measured: main's refusal).
    [Test]
    [HandlerFunctions('MsgH1,MsgH2')]
    procedure Err_PercentOnly()
    begin
        Messages(1);
        Error('100%');
    end;
}
