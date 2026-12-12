codeunit 56310 "NXS Help"
{
    var
        Log: Codeunit "NXS Log";

    procedure Stored(var R: Record "NXS Row")
    begin
        Log.Reset();
        R.DeleteAll();
        R.Init();
        R."Code" := 'A';
        R.Val := 'v0';
        R.Region := 'r0';
        R.Name := 'n0';
        R.Insert();
    end;

    procedure ResetLog()
    begin
        Log.Reset();
    end;

    procedure Expect(Want: Text)
    begin
        if Log.Value() <> Want then
            Error('xRec read %1, expected %2', Log.Value(), Want);
    end;
}

codeunit 56311 "NXS A Tests"
{
    Subtype = Test;

    var
        H: Codeunit "NXS Help";

    [Test]
    procedure A_AfterInsert_ValFromTest()
    var
        R: Record "NXS Row";
    begin
        H.Stored(R);
        R.Name := 'mid';
        R.Validate(Val, 'v1');
        H.Expect('V0/R0/mid////;');
    end;

    [Test]
    procedure A_AfterGet_RegionFromTest()
    var
        R: Record "NXS Row";
    begin
        H.Stored(R);
        R.Get('A');
        R.Validate(Region, 'r1');
        H.Expect('V0/R0/n0////;');
    end;

    [Test]
    procedure A_RegionThenVal_FromTest()
    var
        R: Record "NXS Row";
    begin
        H.Stored(R);
        R.Validate(Region, 'r1');
        R.Validate(Val, 'v1');
        H.Expect('V0/R0/n0////;V0/R1/n0////;');
    end;

    [Test]
    procedure A_OwnCreate_InsertTrueThenValidates()
    var
        R: Record "NXS Row";
    begin
        H.Stored(R);
        CreateOwn(R);
        H.Expect('//OWN////;/BE/OWN////;');
    end;

    [Test]
    procedure A_Library_InsertTrueValidatesModify()
    var
        R: Record "NXS Row";
        Lib: Codeunit "NXS Library";
    begin
        H.Stored(R);
        Lib.CreateRowWithAddress(R);
        H.Expect('//LIB////;/BE/LIB////;');
    end;

    [Test]
    procedure A_Library_CreateThenTestValidates()
    var
        R: Record "NXS Row";
        Lib: Codeunit "NXS Library";
    begin
        H.Stored(R);
        Lib.CreateRow(R);
        R.Validate(Val, 'v1');
        H.Expect('//INS////;');
    end;

    [Test]
    procedure A_SubscriberDeclaresAllThree()
    var
        R: Record "NXS Row";
    begin
        H.Stored(R);
        R.Validate(Full, 'x1');
        H.Expect('V0/R0/n0////;');
    end;

    [Test]
    procedure A_SubscriberDeclaresOnlyTheRecord()
    var
        R: Record "NXS Row";
    begin
        H.Stored(R);
        R.Validate(OnlyRec, 'x1');
        H.Expect('V0/R0/n0////;');
    end;

    [Test]
    procedure A_SubscriberLeavesOutTheMiddleParam()
    var
        R: Record "NXS Row";
    begin
        H.Stored(R);
        R.Validate(Skip, 'x1');
        H.Expect('V0/R0/n0////;');
    end;

    [Test]
    procedure A_TwoSubscribers_ReaderLeavesOutOne()
    var
        R: Record "NXS Row";
    begin
        H.Stored(R);
        R.Validate(Two, 'x1');
        H.Expect('V0/R0/n0////;');
    end;

    // Two static subscribers, one leaving out the trailing parameter, and a codeunit bound manually that nothing binds: the
    // shape of corpus PR 2020's cells :682 and :698. Served.
    [Test]
    procedure A_TwoSubscribers_LeadingReader_UnboundManualSubscriber()
    var
        R: Record "NXS Row";
    begin
        H.Stored(R);
        R.Validate(TwoUnbound, 'x1');
        H.Expect('V0/R0/n0////;');
    end;

    // The same event with the manual subscriber bound: it runs, so the shape is not measured.
    [Test]
    procedure A_TwoSubscribers_LeadingReader_BoundManualSubscriber()
    var
        R: Record "NXS Row";
        Unbound: Codeunit "NXS Subs Unbound";
    begin
        H.Stored(R);
        BindSubscription(Unbound);
        R.Validate(TwoUnbound, 'x1');
        H.Expect('V0/R0/n0////;');
    end;

    // Subscribers that declare every parameter, with an unbound manual one: no leading one runs, main's answer.
    [Test]
    procedure A_TwoSubscribers_AllParams_UnboundManualSubscriber()
    var
        R: Record "NXS Row";
    begin
        H.Stored(R);
        R.Validate(TwoUnboundFull, 'x1');
        H.Expect('V0/R0/n0////;');
    end;

    [Test]
    procedure A_ManualSubscriberDeclaresOnlyTheRecord()
    var
        R: Record "NXS Row";
        Man: Codeunit "NXS Subs Manual";
    begin
        H.Stored(R);
        BindSubscription(Man);
        R.Validate(Man, 'x1');
        H.Expect('V0/R0/n0////;');
    end;

    local procedure CreateOwn(var R: Record "NXS Row")
    begin
        R.Init();
        R."Code" := 'O1';
        R.Insert(true);
        R.Validate(Name, 'OWN');
        R.Validate(Region, 'BE');
        R.Validate(Val, 'V1');
        R.Modify(true);
    end;

    [Test]
    [HandlerFunctions('ConfirmYes,MessageHandler')]
    procedure A_HandlerTest_AfterInsert_ValFromTest()
    var
        R: Record "NXS Row";
    begin
        H.Stored(R);
        if Confirm('go') then
            Message('done');
        R.Name := 'mid';
        R.Validate(Val, 'v1');
        H.Expect('V0/R0/mid////;');
    end;

    [ConfirmHandler]
    procedure ConfirmYes(Question: Text[1024]; var Reply: Boolean)
    begin
        Reply := true;
    end;

    [MessageHandler]
    procedure MessageHandler(Message: Text[1024])
    begin
    end;
}

codeunit 56312 "NXS B Tests"
{
    Subtype = Test;

    var
        H: Codeunit "NXS Help";

    [Test]
    procedure B_AfterValidate_ExtFieldOwnTrigger_AfterInsert()
    var
        R: Record "NXS Row";
    begin
        H.Stored(R);
        R.Name := 'mid';
        R.Validate("Ext Trig", 'e1');
        H.Expect('V0/R0/mid////;');
    end;

    [Test]
    procedure B_AfterValidate_ExtFieldOwnTrigger_AfterGet()
    var
        R: Record "NXS Row";
    begin
        H.Stored(R);
        R.Get('A');
        R.Validate("Ext Trig", 'e1');
        H.Expect('V0/R0/n0////;');
    end;

    [Test]
    procedure B_AfterValidate_ExtFieldOwnTrigger_LibraryRow()
    var
        R: Record "NXS Row";
        Lib: Codeunit "NXS Library";
    begin
        H.Stored(R);
        Lib.CreateRowWithAddress(R);
        H.ResetLog();
        R.Validate("Ext Trig", 'e1');
        H.Expect('V1/BE/LIB////;');
    end;

    [Test]
    procedure B_AfterValidate_ExtFieldNoTrigger_AfterInsert()
    var
        R: Record "NXS Row";
    begin
        H.Stored(R);
        R.Name := 'mid';
        R.Validate("Ext Plain", 'e1');
        H.Expect('V0/R0/mid////;');
    end;

    [Test]
    procedure B_BeforeValidate_ExtFieldOwnTrigger_AfterInsert()
    var
        R: Record "NXS Row";
    begin
        H.Stored(R);
        R.Name := 'mid';
        R.Validate("Ext Before", 'e1');
        H.Expect('V0/R0/mid////;');
    end;

    [Test]
    procedure B_AfterValidate_BaseFieldNoTrigger_AfterInsert()
    var
        R: Record "NXS Row";
    begin
        H.Stored(R);
        R.Name := 'mid';
        R.Validate(Plain, 'p1');
        H.Expect('V0/R0/mid////;');
    end;

    [Test]
    procedure B_BeforeValidate_ExtFieldNoTrigger_AfterInsert()
    var
        R: Record "NXS Row";
    begin
        H.Stored(R);
        R.Name := 'mid';
        R.Validate("Ext PlainB", 'e1');
        H.Expect('V0/R0/mid////;');
    end;

    [Test]
    procedure B_AfterValidate_ExtFieldOwnTrigger_SubscriberDeclaresOnlyRec()
    var
        R: Record "NXS Row";
    begin
        H.Stored(R);
        R.Name := 'mid';
        R.Validate("Ext TrigRec", 'e1');
        H.Expect('V0/R0/mid////;');
    end;

    [Test]
    procedure B_AfterValidate_ExtFieldNoTrigger_SubscriberDeclaresOnlyRec()
    var
        R: Record "NXS Row";
    begin
        H.Stored(R);
        R.Name := 'mid';
        R.Validate("Ext PlainRec", 'e1');
        H.Expect('V0/R0/mid////;');
    end;

    [Test]
    procedure B_AfterValidate_ExtFieldOwnTrigger_SingleInstanceRecAndXRec()
    var
        R: Record "NXS Row";
    begin
        H.Stored(R);
        R.Name := 'mid';
        R.Validate("Ext TrigSI", 'e1');
        H.Expect('V0/R0/mid////;');
    end;

    [Test]
    procedure B_AfterValidate_BaseFieldNoTrigger_SingleInstanceRecAndXRec()
    var
        R: Record "NXS Row";
    begin
        H.Stored(R);
        R.Name := 'mid';
        R.Validate(PlainSI, 'e1');
        H.Expect('V0/R0/mid////;');
    end;

    [Test]
    procedure B_AfterValidate_ExtFieldNoTrigger_SingleInstanceRecAndXRec()
    var
        R: Record "NXS Row";
    begin
        H.Stored(R);
        R.Name := 'mid';
        R.Validate("Ext PlainSI", 'e1');
        H.Expect('V0/R0/mid////;');
    end;

    [Test]
    procedure B_AfterValidate_ExtFieldNoTrigger_ThroughHelper()
    var
        R: Record "NXS Row";
    begin
        H.Stored(R);
        R.Name := 'mid';
        R.Validate("Ext PlainHelp", 'e1');
        H.Expect('V0/R0/mid////;');
    end;

    [Test]
    procedure B_AfterValidate_ExtFieldNoTrigger_SubscriberChangesRecFirst()
    var
        R: Record "NXS Row";
    begin
        H.Stored(R);
        R.Name := 'mid';
        R.Validate("Ext PlainChg", 'e1');
        H.Expect('V0/R0/mid////;');
    end;

    [Test]
    procedure B_AfterValidate_ExtFieldOwnTrigger_RecAndXRecNotSingleInstance()
    var
        R: Record "NXS Row";
    begin
        H.Stored(R);
        R.Name := 'mid';
        R.Validate("Ext Trig2", 'e1');
        H.Expect('V0/R0/mid////;');
    end;

    [Test]
    procedure B_AfterValidate_ExtFieldNoTrigger_ManualSubscriber()
    var
        R: Record "NXS Row";
        Man: Codeunit "NXS Subs B Manual";
    begin
        H.Stored(R);
        BindSubscription(Man);
        R.Name := 'mid';
        R.Validate("Ext PlainMan", 'e1');
        H.Expect('V0/R0/mid////;');
    end;

    [Test]
    procedure B_AfterValidate_ExtFieldNoTrigger_AfterGet()
    var
        R: Record "NXS Row";
    begin
        H.Stored(R);
        R.Get('A');
        R.Validate("Ext Plain", 'e1');
        H.Expect('V0/R0/n0////;');
    end;

    [Test]
    [HandlerFunctions('ConfirmYes,MessageHandler')]
    procedure B_HandlerTest_AfterValidate_ExtFieldOwnTrigger_AfterInsert()
    var
        R: Record "NXS Row";
    begin
        H.Stored(R);
        if Confirm('go') then
            Message('done');
        R.Name := 'mid';
        R.Validate("Ext Trig", 'e1');
        H.Expect('V0/R0/mid////;');
    end;

    [Test]
    [HandlerFunctions('ConfirmYes,MessageHandler')]
    procedure B_HandlerTest_AfterValidate_ExtFieldNoTrigger_AfterInsert()
    var
        R: Record "NXS Row";
    begin
        H.Stored(R);
        if Confirm('go') then
            Message('done');
        R.Name := 'mid';
        R.Validate("Ext Plain", 'e1');
        H.Expect('V0/R0/mid////;');
    end;

    [ConfirmHandler]
    procedure ConfirmYes(Question: Text[1024]; var Reply: Boolean)
    begin
        Reply := true;
    end;

    [MessageHandler]
    procedure MessageHandler(Message: Text[1024])
    begin
    end;
}

codeunit 56319 "NXS Chain Tests"
{
    Subtype = Test;

    var
        Cfg: Codeunit "NXS Chain Cfg";

    local procedure Stored(var R: Record "NXS Chain")
    begin
        R.DeleteAll();
        R.Init();
        R."Code" := 'A';
        R.Value := 10;
        R.Other := 10;
        R.Insert();
    end;

    local procedure Expect(Want: Text)
    begin
        if Cfg.Value() <> Want then
            Error('xRec read %1, expected %2', Cfg.Value(), Want);
    end;

    // (1) A field trigger calls a codeunit that calls a table procedure on the record: the straight codeunit chain.
    [Test]
    [HandlerFunctions('ConfirmYes,MessageHandler')]
    procedure Chain_HandlerTest_StraightCodeunit_AfterInsert()
    var
        R: Record "NXS Chain";
    begin
        Stored(R);
        if Confirm('go') then
            Message('done');
        Cfg.Set('direct');
        R.Validate(Value, 15);
        Expect('C x=10;');
    end;

    // (2) The OnAfterValidateEvent of a base field with its own OnValidate trigger.
    [Test]
    [HandlerFunctions('ConfirmYes,MessageHandler')]
    procedure Chain_HandlerTest_AfterValidateEvent_BaseFieldWithTrigger()
    var
        R: Record "NXS Chain";
    begin
        Stored(R);
        if Confirm('go') then
            Message('done');
        Cfg.Set('event');
        R.Validate(Other, 15);
        Expect('S x=10;');
    end;

    // (3) The Validate of a FieldRef: the trigger calls a table procedure that calls the codeunit.
    [Test]
    [HandlerFunctions('ConfirmYes,MessageHandler')]
    procedure Chain_HandlerTest_FieldRefValidate_TableProcThenCodeunit()
    var
        R: Record "NXS Chain";
        RecRef: RecordRef;
    begin
        Stored(R);
        Clear(R);
        R.Get('A');
        if Confirm('go') then
            Message('done');
        RecRef.GetTable(R);
        Cfg.Set('tproc');
        RecRef.Field(R.FieldNo(Value)).Validate(15);
        Expect('C x=10;');
    end;

    // (4) A write trigger calls a table procedure that calls the codeunit.
    [Test]
    [HandlerFunctions('ConfirmYes,MessageHandler')]
    procedure Chain_HandlerTest_OnModify_TableProcThenCodeunit()
    var
        R: Record "NXS Chain";
    begin
        Stored(R);
        Clear(R);
        R.Get('A');
        if Confirm('go') then
            Message('done');
        R.Value := 15;
        Cfg.Set('mod-cu');
        R.Modify(true);
        Expect('C x=15;');
    end;

    [ConfirmHandler]
    procedure ConfirmYes(Question: Text[1024]; var Reply: Boolean)
    begin
        Reply := true;
    end;

    [MessageHandler]
    procedure MessageHandler(Message: Text[1024])
    begin
    end;
}
