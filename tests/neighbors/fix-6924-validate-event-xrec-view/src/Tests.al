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

    // The OnBeforeValidateEvent of a base field without a trigger and without extension triggers (`Pre`): served.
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
    // Views on a temporary record that code reads (differences from main), and shapes that keep main's answer.
    [Test]
    procedure View_Temporary_BeforeEvent()
    var
        T: Record "NVX Row" temporary;
    begin
        Util.SeedTemp(T);
        T.SetRange(Val, 'a');
        T.Validate(BefTmp, 'x');
        Util.Check('B [] k=Code asc=Yes mo=No mk=No n=3 A/A/n0 | [Val: A] k=Code asc=Yes mo=No mk=No n=2 A/A/n0');
    end;

    [Test]
    procedure View_Temporary_DecimalField()
    var
        T: Record "NVX Row" temporary;
    begin
        Util.SeedTemp(T);
        T.SetRange(Val, 'a');
        T.Validate(Dec, 5);
        Util.Check('A [] k=Code asc=Yes mo=No mk=No n=3 A/A/n0 | [Val: A] k=Code asc=Yes mo=No mk=No n=2 A/A/n0');
    end;

    [Test]
    procedure View_Temporary_TwoExtensionsOnOneField()
    var
        T: Record "NVX Row" temporary;
    begin
        Util.SeedTemp(T);
        T.SetRange(Val, 'a');
        T.Validate(Dual, 'x');
        Util.Check('A [] k=Code asc=Yes mo=No mk=No n=3 A/A/n0 | [Val: A] k=Code asc=Yes mo=No mk=No n=2 A/A/n0');
    end;

    [Test]
    procedure View_Temporary_DurationField()
    var
        T: Record "NVX Row" temporary;
    begin
        Util.SeedTemp(T);
        T.SetRange(Val, 'a');
        T.Validate(Dur, 5);
        Util.Check('A [] k=Code asc=Yes mo=No mk=No n=3 A/A/n0 | [Val: A] k=Code asc=Yes mo=No mk=No n=2 A/A/n0');
    end;

    [Test]
    procedure View_Temporary_FieldRefValidate()
    var
        T: Record "NVX Row" temporary;
        Ref: RecordRef;
        F: FieldRef;
    begin
        Util.SeedTemp(T);
        T.SetRange(Val, 'a');
        Ref.GetTable(T);
        F := Ref.Field(16);
        F.Validate(5);
        Util.Check('A [] k=Code asc=Yes mo=No mk=No n=3 A/A/n0 | [Val: A] k=Code asc=Yes mo=No mk=No n=2 A/A/n0');
    end;

    [Test]
    procedure View_Temporary_FieldWithOneExtensionPair()
    var
        T: Record "NVX Row" temporary;
    begin
        Util.SeedTemp(T);
        T.SetRange(Val, 'a');
        T.Validate(ExtV, 'x');
        Util.Check('A [] k=Code asc=Yes mo=No mk=No n=3 A/A/n0 | [Val: A] k=Code asc=Yes mo=No mk=No n=2 A/A/n0');
    end;

    [Test]
    procedure View_Temporary_SubscriberChangesXRecView()
    var
        T: Record "NVX Row" temporary;
    begin
        Util.SeedTemp(T);
        T.SetRange(Val, 'a');
        T.Validate(XChg, 'x');
        Util.Check('A [Val: B] k=Code asc=Yes mo=No mk=No n=1 A/A/n0 | [Val: A] k=Code asc=Yes mo=No mk=No n=2 A/A/n0');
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
    procedure Served_ExtValidateTriggersOnField()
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
    procedure Served_ManualSubscriber()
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
    procedure OwnCode_BlankXRec_SameAsMain()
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

// Tests whose result is the same on main and head (a clean pass on main stays clean). Their own codeunit: a refusal on main in
// another codeunit marks the tests that run after it (ran-after-refused-step).
codeunit 56366 "NVX Clean"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Log: Codeunit "NVX Log";
        Util: Codeunit "NVX Util";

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
    procedure View_Stored_BeforeEvent()
    var
        R: Record "NVX Row";
    begin
        Util.Seed(R);
        R.Get('A');
        R.SetRange(Val, 'a');
        R.Validate(BefTmp, 'x');
        Util.Check('B [Val: A] k=Code asc=Yes mo=No mk=No n=2 A/A/n0 | [Val: A] k=Code asc=Yes mo=No mk=No n=2 A/A/n0');
    end;

    [Test]
    procedure View_Temporary_SubscriberByValue()
    var
        T: Record "NVX Row" temporary;
    begin
        Util.SeedTemp(T);
        T.SetRange(Val, 'a');
        T.Validate(ByVal, 'x');
        if Log.Take() = '' then
            Error('no log');
    end;

    // The same procedure called on a copy of Rec: no cell measures it, so no value is asserted; main's answer is kept.
    [Test]
    procedure ExtTrigger_TableProcedureOnCopy()
    var
        R: Record "NVX Row";
        Before: Record "NVX Row";
    begin
        Util.Seed(R);
        R.Get('A');
        Before := R;
        R.Validate(ExtOther, 'x');
        Log.Take();
    end;

}

// Its own codeunit: a refused test marks the tests that run after it in the same codeunit.
codeunit 56367 "NVX Refused 6"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Log: Codeunit "NVX Log";
        Util: Codeunit "NVX Util";

    // An Integer FlowField runs its events and then raises: the xRec of its events is not served.
    [Test]
    procedure Served_IntegerFlowFieldTemporaryView()
    var
        T: Record "NVX Row" temporary;
    begin
        Util.SeedTemp(T);
        T.SetRange(Val, 'a');
        asserterror T.Validate(Cnt, 5);
    end;

    // A field trigger that nests Validates: the outer After event and the table procedure read the outer Validate's xRec,
    // whatever the number of nested Validates (corpus branch p1218-xrec-view, XRecViewOfValidateEvent.al Nest_*, NestAux_*).
    [Test]
    procedure Nest_OneValidate()
    var
        R: Record "NVX Row";
        Before: Record "NVX Row";
    begin
        Util.Seed(R);
        R.Get('A');
        Before := R;
        R.Validate(NestOne, 'x');
        Util.SameXRec(Before, R);
    end;

    [Test]
    procedure Nest_FiveValidates()
    var
        R: Record "NVX Row";
        Before: Record "NVX Row";
    begin
        Util.Seed(R);
        R.Get('A');
        Before := R;
        R.Validate(NestFive, 'x');
        Util.SameXRec(Before, R);
    end;

    [Test]
    procedure Nest_Temporary_FilteredRecord_ValuesOnly()
    var
        T: Record "NVX Row" temporary;
        Before: Record "NVX Row";
    begin
        Util.SeedTemp(T);
        T.SetRange(Val, 'a');
        Before := T;
        T.Validate(NestOne, 'x');
        Util.SameXRec(Before, T);
    end;

    // A procedure that names no xRec: not marked (neighbor of the call-site mark). One that stores xRec: marked.
    [Test]
    procedure Kind_ProcedureNamesNoXRec()
    var
        R: Record "NVX Row";
        Before: Record "NVX Row";
    begin
        Util.Seed(R);
        R.Get('A');
        Before := R;
        R.Validate(PlainP, 'x');
        Util.Check('A ' + Log.Fmt(Before) + ' | ' + Log.Fmt(R) + ' ## P A');
    end;

    [Test]
    procedure Kind_ProcedureStoresXRec()
    var
        R: Record "NVX Row";
        Before: Record "NVX Row";
        After: Record "NVX Row";
    begin
        Util.Seed(R);
        R.Get('A');
        Before := R;
        After := R;
        After.Name := 'STORED';
        R.Validate(StoreP, 'x');
        Util.Check('A ' + Log.Fmt(Before) + ' | ' + Log.Fmt(R) + ' ## S ' + Log.Fmt(After));
    end;

    // A procedure that stores the whole record into xRec (`xRec := Rec`): every later reader sees the stored values, StoreW included.
    [Test]
    procedure Kind_ProcedureStoresWholeXRec()
    var
        R: Record "NVX Row";
        Before: Record "NVX Row";
    begin
        Util.Seed(R);
        R.Get('A');
        Before := R;
        R.Validate(StoreW, 'x');
        Util.Check('A ' + Log.Fmt(Before) + ' | ' + Log.Fmt(R) + ' ## S ' + Log.Fmt(R));
    end;

    // A table procedure called on Rec from the OnBeforeValidate and OnAfterValidate triggers of a table extension reads the
    // xRec of the Validate (Aux_* cells, the EBX and EAX reads).
    [Test]
    procedure ExtTrigger_TableProcedureOnRec()
    var
        R: Record "NVX Row";
        Before: Record "NVX Row";
        Line: Text;
    begin
        Util.Seed(R);
        R.Get('A');
        Before := R;
        R.Validate(ExtT, 'x');
        Line := Log.Fmt(Before) + ' | ' + Log.Fmt(R);
        Util.Check('X ' + Line + ' ## X ' + Line);
    end;

}
