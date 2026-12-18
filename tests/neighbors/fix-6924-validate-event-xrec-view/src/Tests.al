// One test per neighbor row. The expected texts are real BC's (the subscriber and the table procedure read the xRec the
// Validate hands the event: the before-image, with the view of the variable on a stored record and the default view on a
// temporary one).
codeunit 56360 "NVX Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Log: Codeunit "NVX Log";
        Util: Codeunit "NVX Util";

    [Test]
    procedure Kind_BaseWithTrigger_Pinned()
    var
        R: Record "NVX Row";
        Before: Record "NVX Row";
    begin
        Util.Seed(R);
        R.Get('A');
        Before := R;
        R.Validate(Trig, 'x');
        Util.SameXRec(Before, R);
    end;

    [Test]
    procedure Kind_BaseWithTrigger_SingleInstanceSubscriber()
    var
        R: Record "NVX Row";
        Before: Record "NVX Row";
    begin
        Util.Seed(R);
        R.Get('A');
        Before := R;
        R.Validate(TrigSingle, 'x');
        Util.SameXRec(Before, R);
    end;

    [Test]
    procedure Kind_BaseNoTrigger_RecOnly()
    var
        R: Record "NVX Row";
        Before: Record "NVX Row";
    begin
        Util.Seed(R);
        R.Get('A');
        Before := R;
        R.Validate(OnlyRec, 'x');
        Util.Check('A ' + Log.Fmt(R) + ' ## X ' + Log.Fmt(Before) + ' | ' + Log.Fmt(R));
    end;

    [Test]
    procedure Kind_BaseNoTrigger_ThreeParameters()
    var
        R: Record "NVX Row";
        Before: Record "NVX Row";
    begin
        Util.Seed(R);
        R.Get('A');
        Before := R;
        R.Validate(Code, 'A');
        Util.SameXRec(Before, R);
    end;

    [Test]
    procedure Kind_BaseNoTrigger_TwoParameters()
    var
        R: Record "NVX Row";
        Before: Record "NVX Row";
    begin
        Util.Seed(R);
        R.Get('A');
        Before := R;
        R.Validate(Two, 'x');
        Util.SameXRec(Before, R);
    end;

    [Test]
    procedure Kind_BaseNoTrigger_SingleInstanceTwoParameters()
    var
        R: Record "NVX Row";
        Before: Record "NVX Row";
    begin
        Util.Seed(R);
        R.Get('A');
        Before := R;
        R.Validate(Series, 'x');
        Util.SameXRec(Before, R);
    end;

    [Test]
    procedure Kind_ExtNoTrigger()
    var
        R: Record "NVX Row";
        Before: Record "NVX Row";
    begin
        Util.Seed(R);
        R.Get('A');
        Before := R;
        R.Validate(ExtPlain, 'x');
        Util.SameXRec(Before, R);
    end;

    [Test]
    procedure Kind_ExtWithTrigger()
    var
        R: Record "NVX Row";
        Before: Record "NVX Row";
    begin
        Util.Seed(R);
        R.Get('A');
        Before := R;
        R.Validate(ExtTrig, 'x');
        Util.SameXRec(Before, R);
    end;

    [Test]
    procedure Kind_ExtNoTrigger_SingleInstanceTwoParameters()
    var
        R: Record "NVX Row";
        Before: Record "NVX Row";
    begin
        Util.Seed(R);
        R.Get('A');
        Before := R;
        R.Validate(ExtSingle, 'x');
        Util.SameXRec(Before, R);
    end;

    // The field has a table extension OnBeforeValidate and OnAfterValidate: main's refusal stays.
    [Test]
    procedure Event_Before_BaseNoTrigger()
    var
        R: Record "NVX Row";
        Before: Record "NVX Row";
    begin
        Util.Seed(R);
        R.Get('A');
        Before := R;
        R.Validate(Pre, 'x');
        Util.SameXRec(Before, R);
    end;

    // Buffers.
    [Test]
    procedure Buffer_AfterInsert()
    var
        R: Record "NVX Row";
        Before: Record "NVX Row";
    begin
        Util.Seed(R);
        R.Init();
        R."Code" := 'N';
        R.Insert();
        Before := R;
        R.Validate(Two, 'x');
        Util.SameXRec(Before, R);
    end;

    [Test]
    procedure Buffer_NeverRead_OverStoredRow()
    var
        R: Record "NVX Row";
        Before: Record "NVX Row";
    begin
        Util.Seed(R);
        R."Code" := 'A';
        Before := R;
        R.Validate(Two, 'x');
        Util.SameXRec(Before, R);
    end;

    [Test]
    procedure Buffer_AfterCommit()
    var
        R: Record "NVX Row";
        Before: Record "NVX Row";
    begin
        Util.Seed(R);
        R.Get('A');
        Commit();
        Before := R;
        R.Validate(Two, 'x');
        Util.SameXRec(Before, R);
    end;

    [Test]
    procedure Buffer_PartlyFilled()
    var
        R: Record "NVX Row";
        Before: Record "NVX Row";
    begin
        Util.Seed(R);
        R.Init();
        R."Code" := 'Q';
        R.Name := 'half';
        Before := R;
        R.Validate(Two, 'x');
        Util.SameXRec(Before, R);
    end;

    [Test]
    procedure Buffer_Temporary()
    var
        T: Record "NVX Row" temporary;
        Before: Record "NVX Row";
    begin
        Log.Take();
        T.Init();
        T."Code" := 'T';
        T.Insert();
        Before := T;
        T.Validate(Two, 'x');
        Util.SameXRec(Before, T);
    end;

    // The view of the handed xRec (probe XRecViewOfHandedXRec.al).
    [Test]
    procedure View_Stored_Range()
    var
        R: Record "NVX Row";
    begin
        Util.Seed(R);
        R.Get('A');
        R.SetRange(Val, 'a');
        R.Validate(Name, 'n');
        Util.Check('A [Val: A] k=Code asc=Yes mo=No mk=No n=2 A/A/n0 | [Val: A] k=Code asc=Yes mo=No mk=No n=2 A/A/n ## X [Val: A] k=Code asc=Yes mo=No mk=No n=2 A/A/n0 | [Val: A] k=Code asc=Yes mo=No mk=No n=2 A/A/n');
    end;

    [Test]
    procedure View_Stored_KeyDescending()
    var
        R: Record "NVX Row";
    begin
        Util.Seed(R);
        R.Get('A');
        R.SetCurrentKey(Val);
        R.Ascending(false);
        R.Validate(Name, 'n');
        Util.Check('A [] k=Val asc=No mo=No mk=No n=3 A/A/n0 | [] k=Val asc=No mo=No mk=No n=3 A/A/n ## X [] k=Val asc=No mo=No mk=No n=3 A/A/n0 | [] k=Val asc=No mo=No mk=No n=3 A/A/n');
    end;

    [Test]
    procedure View_Stored_NoView()
    var
        R: Record "NVX Row";
    begin
        Util.Seed(R);
        R.Get('A');
        R.Validate(Name, 'n');
        Util.Check('A [] k=Code asc=Yes mo=No mk=No n=3 A/A/n0 | [] k=Code asc=Yes mo=No mk=No n=3 A/A/n ## X [] k=Code asc=Yes mo=No mk=No n=3 A/A/n0 | [] k=Code asc=Yes mo=No mk=No n=3 A/A/n');
    end;

    [Test]
    procedure View_Temporary_Range()
    var
        T: Record "NVX Row" temporary;
    begin
        Util.SeedTemp(T);
        T.SetRange(Val, 'a');
        T.Validate(Name, 'n');
        Util.CheckTemp('[Val: A] k=Code asc=Yes mo=No mk=No n=2');
    end;

    [Test]
    procedure View_Temporary_KeyDescending()
    var
        T: Record "NVX Row" temporary;
    begin
        Util.SeedTemp(T);
        T.SetCurrentKey(Val);
        T.Ascending(false);
        T.Validate(Name, 'n');
        Util.CheckTemp('[] k=Val asc=No mo=No mk=No n=3');
    end;

    [Test]
    procedure View_Temporary_MarkedOnly()
    var
        T: Record "NVX Row" temporary;
    begin
        Util.SeedTemp(T);
        T.Mark(true);
        T.MarkedOnly(true);
        T.Validate(Name, 'n');
        Util.CheckTemp('[Marked: Yes] k=Code asc=Yes mo=Yes mk=Yes n=1');
    end;

    // The pinned field and form (a clean pass on main): the xRec's view is not read, the answer is the same.
    [Test]
    procedure View_Temporary_PinnedKind_ViewNotRead()
    var
        T: Record "NVX Row" temporary;
        Before: Record "NVX Row";
    begin
        Util.SeedTemp(T);
        T.SetRange(Val, 'a');
        Before := T;
        T.Validate(Trig, 'x');
        Util.SameXRec(Before, T);
    end;

    [Test]
    procedure View_Temporary_NoView()
    var
        T: Record "NVX Row" temporary;
    begin
        Util.SeedTemp(T);
        T.Validate(Name, 'n');
        Util.CheckTemp('[] k=Code asc=Yes mo=No mk=No n=3');
    end;

    // The key field: xRec keeps the old key, Rec has the new one.
    [Test]
    procedure KeyField_NewKeyStored()
    var
        R: Record "NVX Row";
        Before: Record "NVX Row";
    begin
        Util.Seed(R);
        R.Get('A');
        Before := R;
        R.Validate(Code, 'B');
        Util.SameXRec(Before, R);
    end;

    [Test]
    procedure KeyField_NewKeyNotStored()
    var
        R: Record "NVX Row";
        Before: Record "NVX Row";
    begin
        Util.Seed(R);
        R.Get('A');
        Before := R;
        R.Validate(Code, 'Z');
        Util.SameXRec(Before, R);
    end;

    // Callers and shapes outside the served ones keep main's answer.
    [Test]
    procedure Caller_FieldRefValidate_BaseNoTrigger()
    var
        R: Record "NVX Row";
        Before: Record "NVX Row";
        Ref: RecordRef;
        F: FieldRef;
    begin
        Util.Seed(R);
        R.Get('A');
        Before := R;
        Ref.GetTable(R);
        F := Ref.Field(R.FieldNo(Two));
        F.Validate('x');
        Ref.SetTable(R);
        Util.SameXRec(Before, R);
    end;
}

// Its own codeunit: a refused test marks the tests that run after it in the same codeunit.
codeunit 56361 "NVX Refused 1"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Log: Codeunit "NVX Log";
        Util: Codeunit "NVX Util";

    [Test]
    procedure Refused_ExtValidateTriggersOnField()
    var
        R: Record "NVX Row";
        Before: Record "NVX Row";
    begin
        Util.Seed(R);
        R.Get('A');
        Before := R;
        R.Validate(Guarded, 'x');
        Util.SameXRec(Before, R);
    end;

    // The before event.
}

// Its own codeunit: a refused test marks the tests that run after it in the same codeunit.
codeunit 56362 "NVX Refused 2"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Log: Codeunit "NVX Log";
        Util: Codeunit "NVX Util";

    [Test]
    procedure Refused_RecordChangedBeforeTheCall()
    var
        R: Record "NVX Row";
    begin
        Util.Seed(R);
        R.Get('A');
        R.Validate(Chg, 'x');
        if Log.Take() = '' then
            Error('no log');
    end;
}

// Its own codeunit: a refused test marks the tests that run after it in the same codeunit.
codeunit 56363 "NVX Refused 3"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Log: Codeunit "NVX Log";
        Util: Codeunit "NVX Util";

    [Test]
    procedure Refused_ThroughHelperProcedure()
    var
        R: Record "NVX Row";
    begin
        Util.Seed(R);
        R.Get('A');
        R.Validate(Help, 'x');
        if Log.Take() = '' then
            Error('no log');
    end;
}

// Its own codeunit: a refused test marks the tests that run after it in the same codeunit.
codeunit 56364 "NVX Refused 4"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Log: Codeunit "NVX Log";
        Util: Codeunit "NVX Util";

    [Test]
    procedure Refused_ManualSubscriber()
    var
        R: Record "NVX Row";
        Manual: Codeunit "NVX Subs Manual";
    begin
        Util.Seed(R);
        R.Get('A');
        BindSubscription(Manual);
        R.Validate(Man, 'x');
        UnbindSubscription(Manual);
        if Log.Take() = '' then
            Error('no log');
    end;
}

// Its own codeunit: a refused test marks the tests that run after it in the same codeunit.
codeunit 56365 "NVX Refused 5"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Log: Codeunit "NVX Log";
        Util: Codeunit "NVX Util";

    [Test]
    procedure Refused_ValidateFromTheTablesOwnCode()
    var
        R: Record "NVX Row";
    begin
        Util.Seed(R);
        R.Get('A');
        R.ValidateOwn();
        if Log.Take() = '' then
            Error('no log');
    end;
}
