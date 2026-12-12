codeunit 56357 "NXR Help"
{
    var
        Log: Codeunit "NXR Log";

    // The stored row: Val v0, Name n0, Plain p0, Ext Plain e0, Ext Trig t0.
    procedure Stored(var R: Record "NXR Row")
    begin
        R.DeleteAll();
        R.Init();
        R."Code" := 'A';
        R.Val := 'v0';
        R.Name := 'n0';
        R.Plain := 'p0';
        R."Ext Plain" := 'e0';
        R."Ext Trig" := 't0';
        R.Insert();
    end;

    // A record that was never inserted.
    procedure Fresh(var R: Record "NXR Row")
    begin
        R.DeleteAll();
        R.Init();
        R."Code" := 'B';
        R.Val := 'v0';
        R.Name := 'n0';
        R.Plain := 'p0';
        R."Ext Plain" := 'e0';
        R."Ext Trig" := 't0';
    end;

    procedure Expect(Want: Text)
    begin
        if Log.Value() <> Want then
            Error('xRec read %1, expected %2', Log.Value(), Want);
    end;
}

codeunit 56358 "NXR Tests"
{
    Subtype = Test;

    var
        H: Codeunit "NXR Help";
        Log: Codeunit "NXR Log";

    // The Validate runs in the test codeunit's own procedures. Kind 1: the table extension field without trigger, 2: with its
    // own trigger, 3: the base field without trigger.
    local procedure ValidateTwoArguments(var R: Record "NXR Row"; Kind: Integer)
    begin
        case Kind of
            1:
                R.Validate("Ext Plain", 'e1');
            2:
                R.Validate("Ext Trig", 't1');
            3:
                R.Validate(Plain, 'p1');
        end;
    end;

    local procedure ValidateOneArgument(var R: Record "NXR Row"; Kind: Integer)
    begin
        case Kind of
            1:
                begin
                    R."Ext Plain" := 'e1';
                    R.Validate("Ext Plain");
                end;
            2:
                begin
                    R."Ext Trig" := 't1';
                    R.Validate("Ext Trig");
                end;
            3:
                begin
                    R.Plain := 'p1';
                    R.Validate(Plain);
                end;
        end;
    end;

    local procedure ValidateOneArgumentNoAssign(var R: Record "NXR Row"; Kind: Integer)
    begin
        case Kind of
            1:
                R.Validate("Ext Plain");
            2:
                R.Validate("Ext Trig");
            3:
                R.Validate(Plain);
        end;
    end;

    local procedure ValidateFieldRef(var R: Record "NXR Row"; Kind: Integer)
    var
        RR: RecordRef;
    begin
        RR.GetTable(R);
        case Kind of
            1:
                RR.Field(R.FieldNo("Ext Plain")).Validate('e1');
            2:
                RR.Field(R.FieldNo("Ext Trig")).Validate('t1');
            3:
                RR.Field(R.FieldNo(Plain)).Validate('p1');
        end;
        RR.SetTable(R);
    end;

    local procedure ValidateTestPage(Kind: Integer)
    var
        TP: TestPage "NXR Card";
    begin
        TP.OpenEdit();
        TP.GoToKey('A');
        case Kind of
            1:
                TP."Ext Plain".SetValue('e1');
            2:
                TP."Ext Trig".SetValue('t1');
            3:
                TP.Plain.SetValue('p1');
        end;
        TP.Close();
    end;

    local procedure ValidateAction(Kind: Integer)
    var
        TP: TestPage "NXR Card";
    begin
        TP.OpenEdit();
        TP.GoToKey('A');
        TP.Go.Invoke();
        TP.Close();
    end;

    // Controls: Record.Validate(Field, Value) from the test after Insert, as the pinned cells.
    [Test]
    procedure C_ExtPlain_AfterInsert()
    var
        R: Record "NXR Row";
    begin
        H.Stored(R);
        R.Name := 'mid';
        Log.Reset('');
        ValidateTwoArguments(R, 1);
        H.Expect('A x=V0/mid/P0/E0/T0 r=V0/mid/P0/E1/T0;X x=V0/mid/P0/E0/T0 r=V0/mid/P0/E1/T0;');
    end;

    [Test]
    procedure C_ExtTrig_AfterInsert()
    var
        R: Record "NXR Row";
    begin
        H.Stored(R);
        R.Name := 'mid';
        Log.Reset('');
        ValidateTwoArguments(R, 2);
        H.Expect('A x=V0/mid/P0/E0/T0 r=V0/mid/P0/E0/T1;X x=V0/mid/P0/E0/T0 r=V0/mid/P0/E0/T1;');
    end;

    [Test]
    procedure C_Plain_AfterInsert()
    var
        R: Record "NXR Row";
    begin
        H.Stored(R);
        R.Name := 'mid';
        Log.Reset('');
        ValidateTwoArguments(R, 3);
        H.Expect('A x=V0/mid/P0/E0/T0 r=V0/mid/P1/E0/T0;X x=V0/mid/P0/E0/T0 r=V0/mid/P1/E0/T0;');
    end;

    // The callers (H1): the one-argument Validate, FieldRef.Validate, the write of a TestPage control, a page action, a
    // subscriber of the OnAfterModifyEvent.
    [Test]
    procedure Caller_ExtPlain_OneArgument()
    var
        R: Record "NXR Row";
    begin
        H.Stored(R);
        R.Name := 'mid';
        Log.Reset('');
        ValidateOneArgument(R, 1);
        H.Expect('A x=V0/mid/P0/E1/T0 r=V0/mid/P0/E1/T0;X x=V0/mid/P0/E1/T0 r=V0/mid/P0/E1/T0;');
    end;

    [Test]
    procedure Caller_ExtTrig_OneArgument()
    var
        R: Record "NXR Row";
    begin
        H.Stored(R);
        R.Name := 'mid';
        Log.Reset('');
        ValidateOneArgument(R, 2);
        H.Expect('A x=V0/mid/P0/E0/T1 r=V0/mid/P0/E0/T1;X x=V0/mid/P0/E0/T1 r=V0/mid/P0/E0/T1;');
    end;

    [Test]
    procedure Caller_Plain_OneArgument()
    var
        R: Record "NXR Row";
    begin
        H.Stored(R);
        R.Name := 'mid';
        Log.Reset('');
        ValidateOneArgument(R, 3);
        H.Expect('A x=V0/mid/P1/E0/T0 r=V0/mid/P1/E0/T0;X x=V0/mid/P1/E0/T0 r=V0/mid/P1/E0/T0;');
    end;

    [Test]
    procedure Caller_ExtPlain_FieldRef()
    var
        R: Record "NXR Row";
    begin
        H.Stored(R);
        R.Name := 'mid';
        Log.Reset('');
        ValidateFieldRef(R, 1);
        H.Expect('A x=V0/mid/P0/E0/T0 r=V0/mid/P0/E1/T0;X x=V0/mid/P0/E0/T0 r=V0/mid/P0/E1/T0;');
    end;

    [Test]
    procedure Caller_ExtTrig_FieldRef()
    var
        R: Record "NXR Row";
    begin
        H.Stored(R);
        R.Name := 'mid';
        Log.Reset('');
        ValidateFieldRef(R, 2);
        H.Expect('A x=V0/mid/P0/E0/T0 r=V0/mid/P0/E0/T1;X x=V0/mid/P0/E0/T0 r=V0/mid/P0/E0/T1;');
    end;

    [Test]
    procedure Caller_Plain_FieldRef()
    var
        R: Record "NXR Row";
    begin
        H.Stored(R);
        R.Name := 'mid';
        Log.Reset('');
        ValidateFieldRef(R, 3);
        H.Expect('A x=V0/mid/P0/E0/T0 r=V0/mid/P1/E0/T0;X x=V0/mid/P0/E0/T0 r=V0/mid/P1/E0/T0;');
    end;

    [Test]
    procedure Caller_ExtPlain_TestPageSetValue()
    var
        R: Record "NXR Row";
    begin
        H.Stored(R);
        Log.Reset('');
        ValidateTestPage(1);
        H.Expect('A x=V0/n0/P0/E0/T0 r=V0/n0/P0/E1/T0;X x=V0/n0/P0/E0/T0 r=V0/n0/P0/E1/T0;');
    end;

    [Test]
    procedure Caller_ExtTrig_TestPageSetValue()
    var
        R: Record "NXR Row";
    begin
        H.Stored(R);
        Log.Reset('');
        ValidateTestPage(2);
        H.Expect('A x=V0/n0/P0/E0/T0 r=V0/n0/P0/E0/T1;X x=V0/n0/P0/E0/T0 r=V0/n0/P0/E0/T1;');
    end;

    [Test]
    procedure Caller_Plain_TestPageSetValue()
    var
        R: Record "NXR Row";
    begin
        H.Stored(R);
        Log.Reset('');
        ValidateTestPage(3);
        H.Expect('A x=V0/n0/P0/E0/T0 r=V0/n0/P1/E0/T0;X x=V0/n0/P0/E0/T0 r=V0/n0/P1/E0/T0;');
    end;

    [Test]
    procedure Caller_ExtPlain_PageAction()
    var
        R: Record "NXR Row";
    begin
        H.Stored(R);
        Log.Reset('action-ext-plain');
        ValidateAction(1);
        H.Expect('A x=V0/n0/P0/E0/T0 r=V0/n0/P0/E1/T0;X x=V0/n0/P0/E0/T0 r=V0/n0/P0/E1/T0;');
    end;

    [Test]
    procedure Caller_ExtTrig_PageAction()
    var
        R: Record "NXR Row";
    begin
        H.Stored(R);
        Log.Reset('action-ext-trig');
        ValidateAction(2);
        H.Expect('A x=V0/n0/P0/E0/T0 r=V0/n0/P0/E0/T1;X x=V0/n0/P0/E0/T0 r=V0/n0/P0/E0/T1;');
    end;

    [Test]
    procedure Caller_Plain_PageAction()
    var
        R: Record "NXR Row";
    begin
        H.Stored(R);
        Log.Reset('action-plain');
        ValidateAction(3);
        H.Expect('A x=V0/n0/P0/E0/T0 r=V0/n0/P1/E0/T0;X x=V0/n0/P0/E0/T0 r=V0/n0/P1/E0/T0;');
    end;

    [Test]
    procedure Caller_ExtPlain_AfterModifySubscriber()
    var
        R: Record "NXR Row";
    begin
        H.Stored(R);
        R.Name := 'mid';
        Log.Reset('modify-ext-plain');
        R.Modify(true);
        H.Expect('A x=V0/mid/P0/E0/T0 r=V0/mid/P0/E1/T0;X x=V0/mid/P0/E0/T0 r=V0/mid/P0/E1/T0;');
    end;

    [Test]
    procedure Caller_ExtTrig_AfterModifySubscriber()
    var
        R: Record "NXR Row";
    begin
        H.Stored(R);
        R.Name := 'mid';
        Log.Reset('modify-ext-trig');
        R.Modify(true);
        H.Expect('A x=V0/mid/P0/E0/T0 r=V0/mid/P0/E0/T1;X x=V0/mid/P0/E0/T0 r=V0/mid/P0/E0/T1;');
    end;

    [Test]
    procedure Caller_Plain_AfterModifySubscriber()
    var
        R: Record "NXR Row";
    begin
        H.Stored(R);
        R.Name := 'mid';
        Log.Reset('modify-plain');
        R.Modify(true);
        H.Expect('A x=V0/mid/P0/E0/T0 r=V0/mid/P1/E0/T0;X x=V0/mid/P0/E0/T0 r=V0/mid/P1/E0/T0;');
    end;

    // Rename of an own-inserted record, then the Validate (round 1 finding): the record's key changed.

    [Test]
    procedure Rename_ExtPlain_AfterRename()
    var
        R: Record "NXR Row";
    begin
        H.Stored(R);
        R.Rename('Z');
        R.Name := 'mid';
        Log.Reset('rename');
        ValidateTwoArguments(R, 1);
        H.Expect('A x=Z:V0/mid/P0/E0/T0 r=Z:V0/mid/P0/E1/T0;X x=Z:V0/mid/P0/E0/T0 r=Z:V0/mid/P0/E1/T0;');
    end;

    [Test]
    procedure Rename_ExtTrig_AfterRename()
    var
        R: Record "NXR Row";
    begin
        H.Stored(R);
        R.Rename('Z');
        R.Name := 'mid';
        Log.Reset('rename');
        ValidateTwoArguments(R, 2);
        H.Expect('A x=Z:V0/mid/P0/E0/T0 r=Z:V0/mid/P0/E0/T1;X x=Z:V0/mid/P0/E0/T0 r=Z:V0/mid/P0/E0/T1;');
    end;

    [Test]
    procedure Rename_Plain_AfterRename()
    var
        R: Record "NXR Row";
    begin
        H.Stored(R);
        R.Rename('Z');
        R.Name := 'mid';
        Log.Reset('rename');
        ValidateTwoArguments(R, 3);
        H.Expect('A x=Z:V0/mid/P0/E0/T0 r=Z:V0/mid/P1/E0/T0;X x=Z:V0/mid/P0/E0/T0 r=Z:V0/mid/P1/E0/T0;');
    end;

    // Two Renames of an own-inserted record, then the Validate.

    [Test]
    procedure Rename_ExtPlain_AfterTwoRenames()
    var
        R: Record "NXR Row";
    begin
        H.Stored(R);
        R.Rename('Z');
        R.Rename('Y');
        R.Name := 'mid';
        Log.Reset('rename');
        ValidateTwoArguments(R, 1);
        H.Expect('A x=Y:V0/mid/P0/E0/T0 r=Y:V0/mid/P0/E1/T0;X x=Y:V0/mid/P0/E0/T0 r=Y:V0/mid/P0/E1/T0;');
    end;

    [Test]
    procedure Rename_ExtTrig_AfterTwoRenames()
    var
        R: Record "NXR Row";
    begin
        H.Stored(R);
        R.Rename('Z');
        R.Rename('Y');
        R.Name := 'mid';
        Log.Reset('rename');
        ValidateTwoArguments(R, 2);
        H.Expect('A x=Y:V0/mid/P0/E0/T0 r=Y:V0/mid/P0/E0/T1;X x=Y:V0/mid/P0/E0/T0 r=Y:V0/mid/P0/E0/T1;');
    end;

    [Test]
    procedure Rename_Plain_AfterTwoRenames()
    var
        R: Record "NXR Row";
    begin
        H.Stored(R);
        R.Rename('Z');
        R.Rename('Y');
        R.Name := 'mid';
        Log.Reset('rename');
        ValidateTwoArguments(R, 3);
        H.Expect('A x=Y:V0/mid/P0/E0/T0 r=Y:V0/mid/P1/E0/T0;X x=Y:V0/mid/P0/E0/T0 r=Y:V0/mid/P1/E0/T0;');
    end;

    // The record states (H2): after Get (the extension field without trigger is pinned there), a record never inserted, a
    // temporary record, a record read by FindFirst.
    [Test]
    procedure State_ExtTrig_AfterGet()
    var
        R: Record "NXR Row";
    begin
        H.Stored(R);
        Clear(R);
        R.Get('A');
        R.Name := 'mid';
        Log.Reset('');
        ValidateTwoArguments(R, 2);
        H.Expect('A x=V0/mid/P0/E0/T0 r=V0/mid/P0/E0/T1;X x=V0/mid/P0/E0/T0 r=V0/mid/P0/E0/T1;');
    end;

    [Test]
    procedure State_Plain_AfterGet()
    var
        R: Record "NXR Row";
    begin
        H.Stored(R);
        Clear(R);
        R.Get('A');
        R.Name := 'mid';
        Log.Reset('');
        ValidateTwoArguments(R, 3);
        H.Expect('A x=V0/mid/P0/E0/T0 r=V0/mid/P1/E0/T0;X x=V0/mid/P0/E0/T0 r=V0/mid/P1/E0/T0;');
    end;

    [Test]
    procedure State_ExtPlain_Fresh()
    var
        R: Record "NXR Row";
    begin
        H.Fresh(R);
        R.Name := 'mid';
        Log.Reset('');
        ValidateTwoArguments(R, 1);
        H.Expect('A x=V0/mid/P0/E0/T0 r=V0/mid/P0/E1/T0;X x=V0/mid/P0/E0/T0 r=V0/mid/P0/E1/T0;');
    end;

    [Test]
    procedure State_ExtTrig_Fresh()
    var
        R: Record "NXR Row";
    begin
        H.Fresh(R);
        R.Name := 'mid';
        Log.Reset('');
        ValidateTwoArguments(R, 2);
        H.Expect('A x=V0/mid/P0/E0/T0 r=V0/mid/P0/E0/T1;X x=V0/mid/P0/E0/T0 r=V0/mid/P0/E0/T1;');
    end;

    [Test]
    procedure State_Plain_Fresh()
    var
        R: Record "NXR Row";
    begin
        H.Fresh(R);
        R.Name := 'mid';
        Log.Reset('');
        ValidateTwoArguments(R, 3);
        H.Expect('A x=V0/mid/P0/E0/T0 r=V0/mid/P1/E0/T0;X x=V0/mid/P0/E0/T0 r=V0/mid/P1/E0/T0;');
    end;

    [Test]
    procedure State_ExtPlain_Temporary()
    var
        T: Record "NXR Row" temporary;
    begin
        H.Fresh(T);
        T.Insert();
        T.Name := 'mid';
        Log.Reset('');
        ValidateTwoArguments(T, 1);
        H.Expect('A x=V0/mid/P0/E0/T0 r=V0/mid/P0/E1/T0;X x=V0/mid/P0/E0/T0 r=V0/mid/P0/E1/T0;');
    end;

    [Test]
    procedure State_ExtTrig_Temporary()
    var
        T: Record "NXR Row" temporary;
    begin
        H.Fresh(T);
        T.Insert();
        T.Name := 'mid';
        Log.Reset('');
        ValidateTwoArguments(T, 2);
        H.Expect('A x=V0/mid/P0/E0/T0 r=V0/mid/P0/E0/T1;X x=V0/mid/P0/E0/T0 r=V0/mid/P0/E0/T1;');
    end;

    [Test]
    procedure State_Plain_Temporary()
    var
        T: Record "NXR Row" temporary;
    begin
        H.Fresh(T);
        T.Insert();
        T.Name := 'mid';
        Log.Reset('');
        ValidateTwoArguments(T, 3);
        H.Expect('A x=V0/mid/P0/E0/T0 r=V0/mid/P1/E0/T0;X x=V0/mid/P0/E0/T0 r=V0/mid/P1/E0/T0;');
    end;

    [Test]
    procedure State_ExtPlain_Temporary_AfterRename()
    var
        T: Record "NXR Row" temporary;
    begin
        H.Fresh(T);
        T.Insert();
        T.Rename('Z');
        T.Name := 'mid';
        Log.Reset('rename');
        ValidateTwoArguments(T, 1);
        H.Expect('A x=Z:V0/mid/P0/E0/T0 r=Z:V0/mid/P0/E1/T0;X x=Z:V0/mid/P0/E0/T0 r=Z:V0/mid/P0/E1/T0;');
    end;

    [Test]
    procedure State_ExtTrig_Temporary_AfterRename()
    var
        T: Record "NXR Row" temporary;
    begin
        H.Fresh(T);
        T.Insert();
        T.Rename('Z');
        T.Name := 'mid';
        Log.Reset('rename');
        ValidateTwoArguments(T, 2);
        H.Expect('A x=Z:V0/mid/P0/E0/T0 r=Z:V0/mid/P0/E0/T1;X x=Z:V0/mid/P0/E0/T0 r=Z:V0/mid/P0/E0/T1;');
    end;

    [Test]
    procedure State_Plain_Temporary_AfterRename()
    var
        T: Record "NXR Row" temporary;
    begin
        H.Fresh(T);
        T.Insert();
        T.Rename('Z');
        T.Name := 'mid';
        Log.Reset('rename');
        ValidateTwoArguments(T, 3);
        H.Expect('A x=Z:V0/mid/P0/E0/T0 r=Z:V0/mid/P1/E0/T0;X x=Z:V0/mid/P0/E0/T0 r=Z:V0/mid/P1/E0/T0;');
    end;

    [Test]
    procedure State_ExtPlain_Temporary_AfterTwoRenames()
    var
        T: Record "NXR Row" temporary;
    begin
        H.Fresh(T);
        T.Insert();
        T.Rename('Z');
        T.Rename('Y');
        T.Name := 'mid';
        Log.Reset('rename');
        ValidateTwoArguments(T, 1);
        H.Expect('A x=Y:V0/mid/P0/E0/T0 r=Y:V0/mid/P0/E1/T0;X x=Y:V0/mid/P0/E0/T0 r=Y:V0/mid/P0/E1/T0;');
    end;

    [Test]
    procedure State_ExtTrig_Temporary_AfterTwoRenames()
    var
        T: Record "NXR Row" temporary;
    begin
        H.Fresh(T);
        T.Insert();
        T.Rename('Z');
        T.Rename('Y');
        T.Name := 'mid';
        Log.Reset('rename');
        ValidateTwoArguments(T, 2);
        H.Expect('A x=Y:V0/mid/P0/E0/T0 r=Y:V0/mid/P0/E0/T1;X x=Y:V0/mid/P0/E0/T0 r=Y:V0/mid/P0/E0/T1;');
    end;

    [Test]
    procedure State_Plain_Temporary_AfterTwoRenames()
    var
        T: Record "NXR Row" temporary;
    begin
        H.Fresh(T);
        T.Insert();
        T.Rename('Z');
        T.Rename('Y');
        T.Name := 'mid';
        Log.Reset('rename');
        ValidateTwoArguments(T, 3);
        H.Expect('A x=Y:V0/mid/P0/E0/T0 r=Y:V0/mid/P1/E0/T0;X x=Y:V0/mid/P0/E0/T0 r=Y:V0/mid/P1/E0/T0;');
    end;

    [Test]
    procedure State_ExtPlain_Temporary_AfterModify()
    var
        T: Record "NXR Row" temporary;
    begin
        H.Fresh(T);
        T.Insert();
        T.Name := 'm1';
        T.Modify();
        T.Name := 'mid';
        Log.Reset('rename');
        ValidateTwoArguments(T, 1);
        H.Expect('A x=B:V0/mid/P0/E0/T0 r=B:V0/mid/P0/E1/T0;X x=B:V0/mid/P0/E0/T0 r=B:V0/mid/P0/E1/T0;');
    end;

    [Test]
    procedure State_ExtTrig_Temporary_AfterModify()
    var
        T: Record "NXR Row" temporary;
    begin
        H.Fresh(T);
        T.Insert();
        T.Name := 'm1';
        T.Modify();
        T.Name := 'mid';
        Log.Reset('rename');
        ValidateTwoArguments(T, 2);
        H.Expect('A x=B:V0/mid/P0/E0/T0 r=B:V0/mid/P0/E0/T1;X x=B:V0/mid/P0/E0/T0 r=B:V0/mid/P0/E0/T1;');
    end;

    [Test]
    procedure State_Plain_Temporary_AfterModify()
    var
        T: Record "NXR Row" temporary;
    begin
        H.Fresh(T);
        T.Insert();
        T.Name := 'm1';
        T.Modify();
        T.Name := 'mid';
        Log.Reset('rename');
        ValidateTwoArguments(T, 3);
        H.Expect('A x=B:V0/mid/P0/E0/T0 r=B:V0/mid/P1/E0/T0;X x=B:V0/mid/P0/E0/T0 r=B:V0/mid/P1/E0/T0;');
    end;

    [Test]
    procedure State_ExtPlain_FindFirst()
    var
        R: Record "NXR Row";
        Found: Record "NXR Row";
    begin
        H.Stored(R);
        Found.FindFirst();
        Found.Name := 'mid';
        Log.Reset('');
        ValidateTwoArguments(Found, 1);
        H.Expect('A x=V0/mid/P0/E0/T0 r=V0/mid/P0/E1/T0;X x=V0/mid/P0/E0/T0 r=V0/mid/P0/E1/T0;');
    end;

    [Test]
    procedure State_ExtTrig_FindFirst()
    var
        R: Record "NXR Row";
        Found: Record "NXR Row";
    begin
        H.Stored(R);
        Found.FindFirst();
        Found.Name := 'mid';
        Log.Reset('');
        ValidateTwoArguments(Found, 2);
        H.Expect('A x=V0/mid/P0/E0/T0 r=V0/mid/P0/E0/T1;X x=V0/mid/P0/E0/T0 r=V0/mid/P0/E0/T1;');
    end;

    [Test]
    procedure State_Plain_FindFirst()
    var
        R: Record "NXR Row";
        Found: Record "NXR Row";
    begin
        H.Stored(R);
        Found.FindFirst();
        Found.Name := 'mid';
        Log.Reset('');
        ValidateTwoArguments(Found, 3);
        H.Expect('A x=V0/mid/P0/E0/T0 r=V0/mid/P1/E0/T0;X x=V0/mid/P0/E0/T0 r=V0/mid/P1/E0/T0;');
    end;

    // Refusals: a caller on a buffer no cell measured (FieldRef after Get; Validate after Rename). Main refuses them too.

    [Test]
    procedure Refused_ExtPlain_FieldRef_AfterGet()
    var
        R: Record "NXR Row";
    begin
        H.Stored(R);
        R.Get('A');
        Log.Reset('');
        ValidateFieldRef(R, 1);
        H.Expect('unmeasured');
    end;

    [Test]
    procedure Refused_ExtTrig_FieldRef_AfterGet()
    var
        R: Record "NXR Row";
    begin
        H.Stored(R);
        R.Get('A');
        Log.Reset('');
        ValidateFieldRef(R, 2);
        H.Expect('unmeasured');
    end;

    [Test]
    procedure Refused_Plain_FieldRef_AfterGet()
    var
        R: Record "NXR Row";
    begin
        H.Stored(R);
        R.Get('A');
        Log.Reset('');
        ValidateFieldRef(R, 3);
        H.Expect('unmeasured');
    end;

    // More refusals: the one-argument Validate after Get, a Rename of a record read by Get, FieldRef.Validate after a Rename, a Rename
    // that rewrote a related row is a measured cell (`Rename_*_AfterRenameWithRelatedRow`).

    [Test]
    procedure Refused_ExtPlain_OneArgument_AfterGet()
    var
        R: Record "NXR Row";

    begin
        H.Stored(R);
        Clear(R);
        R.Get('A');
        R.Name := 'mid';
        R."Ext Plain" := 'e1';
        Log.Reset('');
        ValidateOneArgumentNoAssign(R, 1);
        H.Expect('unmeasured');
    end;

    [Test]
    procedure Refused_ExtPlain_Rename_AfterGet()
    var
        R: Record "NXR Row";

    begin
        H.Stored(R);
        Clear(R);
        R.Get('A');
        R.Rename('Z');
        R.Name := 'mid';
        Log.Reset('rename');
        ValidateTwoArguments(R, 1);
        H.Expect('unmeasured');
    end;

    [Test]
    procedure Refused_ExtPlain_Temporary_ModifyThenRename()
    var
        T: Record "NXR Row" temporary;
    begin
        H.Fresh(T);
        T.Insert();
        T.Name := 'm1';
        T.Modify();
        T.Rename('Z');
        T.Name := 'mid';
        Log.Reset('rename');
        ValidateTwoArguments(T, 1);
        H.Expect('unmeasured');
    end;

    [Test]
    procedure Refused_ExtPlain_Temporary_RenameThenModify()
    var
        T: Record "NXR Row" temporary;
    begin
        H.Fresh(T);
        T.Insert();
        T.Rename('Z');
        T.Name := 'm1';
        T.Modify();
        T.Name := 'mid';
        Log.Reset('rename');
        ValidateTwoArguments(T, 1);
        H.Expect('unmeasured');
    end;

    [Test]
    procedure Refused_ExtPlain_Temporary_TwoModifies()
    var
        T: Record "NXR Row" temporary;
    begin
        H.Fresh(T);
        T.Insert();
        T.Name := 'm1';
        T.Modify();
        T.Name := 'm2';
        T.Modify();
        T.Name := 'mid';
        Log.Reset('rename');
        ValidateTwoArguments(T, 1);
        H.Expect('unmeasured');
    end;

    [Test]
    procedure Refused_ExtPlain_Temporary_RenameToSameKey()
    var
        T: Record "NXR Row" temporary;
    begin
        H.Fresh(T);
        T.Insert();
        T.Rename('B');
        T.Name := 'mid';
        Log.Reset('rename');
        ValidateTwoArguments(T, 1);
        H.Expect('unmeasured');
    end;

    [Test]
    procedure Refused_ExtPlain_Temporary_ThreeRenames()
    var
        T: Record "NXR Row" temporary;
    begin
        H.Fresh(T);
        T.Insert();
        T.Rename('Z');
        T.Rename('Y');
        T.Rename('X');
        T.Name := 'mid';
        Log.Reset('rename');
        ValidateTwoArguments(T, 1);
        H.Expect('unmeasured');
    end;

    [Test]
    procedure Refused_ExtPlain_Temporary_RenameThroughRecordRef()
    var
        T: Record "NXR Row" temporary;
        RR: RecordRef;
    begin
        H.Fresh(T);
        T.Insert();
        RR.GetTable(T);
        RR.Rename('Z');
        RR.SetTable(T);
        T.Name := 'mid';
        Log.Reset('rename');
        ValidateTwoArguments(T, 1);
        H.Expect('unmeasured');
    end;

    [Test]
    procedure Refused_ExtPlain_FieldRef_AfterRename()
    var
        R: Record "NXR Row";

    begin
        H.Stored(R);
        R.Rename('Z');
        R.Name := 'mid';
        Log.Reset('rename');
        ValidateFieldRef(R, 1);
        H.Expect('unmeasured');
    end;

    [Test]
    procedure Rename_ExtPlain_AfterRenameWithRelatedRow()
    var
        R: Record "NXR Row";
        Child: Record "NXR Child";
    begin
        H.Stored(R);
        Child.DeleteAll();
        Child.Parent := 'A';
        Child.Insert();
        R.Rename('Z');
        R.Name := 'mid';
        Log.Reset('rename');
        ValidateTwoArguments(R, 1);
        H.Expect('A x=Z:V0/mid/P0/E0/T0 r=Z:V0/mid/P0/E1/T0;X x=Z:V0/mid/P0/E0/T0 r=Z:V0/mid/P0/E1/T0;');
    end;

    [Test]
    procedure Refused_ExtTrig_OneArgument_AfterGet()
    var
        R: Record "NXR Row";

    begin
        H.Stored(R);
        Clear(R);
        R.Get('A');
        R.Name := 'mid';
        R."Ext Trig" := 't1';
        Log.Reset('');
        ValidateOneArgumentNoAssign(R, 2);
        H.Expect('unmeasured');
    end;

    [Test]
    procedure Refused_ExtTrig_Rename_AfterGet()
    var
        R: Record "NXR Row";

    begin
        H.Stored(R);
        Clear(R);
        R.Get('A');
        R.Rename('Z');
        R.Name := 'mid';
        Log.Reset('rename');
        ValidateTwoArguments(R, 2);
        H.Expect('unmeasured');
    end;

    [Test]
    procedure Refused_ExtTrig_FieldRef_AfterRename()
    var
        R: Record "NXR Row";

    begin
        H.Stored(R);
        R.Rename('Z');
        R.Name := 'mid';
        Log.Reset('rename');
        ValidateFieldRef(R, 2);
        H.Expect('unmeasured');
    end;

    [Test]
    procedure Rename_ExtTrig_AfterRenameWithRelatedRow()
    var
        R: Record "NXR Row";
        Child: Record "NXR Child";
    begin
        H.Stored(R);
        Child.DeleteAll();
        Child.Parent := 'A';
        Child.Insert();
        R.Rename('Z');
        R.Name := 'mid';
        Log.Reset('rename');
        ValidateTwoArguments(R, 2);
        H.Expect('A x=Z:V0/mid/P0/E0/T0 r=Z:V0/mid/P0/E0/T1;X x=Z:V0/mid/P0/E0/T0 r=Z:V0/mid/P0/E0/T1;');
    end;

    [Test]
    procedure Refused_Plain_OneArgument_AfterGet()
    var
        R: Record "NXR Row";

    begin
        H.Stored(R);
        Clear(R);
        R.Get('A');
        R.Name := 'mid';
        R.Plain := 'p1';
        Log.Reset('');
        ValidateOneArgumentNoAssign(R, 3);
        H.Expect('unmeasured');
    end;

    [Test]
    procedure Refused_Plain_Rename_AfterGet()
    var
        R: Record "NXR Row";

    begin
        H.Stored(R);
        Clear(R);
        R.Get('A');
        R.Rename('Z');
        R.Name := 'mid';
        Log.Reset('rename');
        ValidateTwoArguments(R, 3);
        H.Expect('unmeasured');
    end;

    [Test]
    procedure Refused_Plain_FieldRef_AfterRename()
    var
        R: Record "NXR Row";

    begin
        H.Stored(R);
        R.Rename('Z');
        R.Name := 'mid';
        Log.Reset('rename');
        ValidateFieldRef(R, 3);
        H.Expect('unmeasured');
    end;

    [Test]
    procedure Rename_Plain_AfterRenameWithRelatedRow()
    var
        R: Record "NXR Row";
        Child: Record "NXR Child";
    begin
        H.Stored(R);
        Child.DeleteAll();
        Child.Parent := 'A';
        Child.Insert();
        R.Rename('Z');
        R.Name := 'mid';
        Log.Reset('rename');
        ValidateTwoArguments(R, 3);
        H.Expect('A x=Z:V0/mid/P0/E0/T0 r=Z:V0/mid/P1/E0/T0;X x=Z:V0/mid/P0/E0/T0 r=Z:V0/mid/P1/E0/T0;');
    end;

    // The OnBeforeValidateEvent of a table extension field without trigger is measured after Insert only.
    [Test]
    procedure Refused_ExtBefore_BeforeEvent_AfterGet()
    var
        R: Record "NXR Row";
    begin
        H.Stored(R);
        Clear(R);
        R.Get('A');
        Log.Reset('');
        R.Validate("Ext Before", 'b1');
        H.Expect('unmeasured');
    end;

    [Test]
    procedure State_ExtPlain_Temporary_AfterDelete()
    var
        T: Record "NXR Row" temporary;
    begin
        H.Fresh(T);
        T.Insert();
        T.Delete();
        T.Name := 'mid';
        Log.Reset('rename');
        ValidateTwoArguments(T, 1);
        H.Expect('unmeasured');
    end;

    [Test]
    procedure State_ExtTrig_Temporary_AfterDelete()
    var
        T: Record "NXR Row" temporary;
    begin
        H.Fresh(T);
        T.Insert();
        T.Delete();
        T.Name := 'mid';
        Log.Reset('rename');
        ValidateTwoArguments(T, 2);
        H.Expect('unmeasured');
    end;

    [Test]
    procedure State_Plain_Temporary_AfterDelete()
    var
        T: Record "NXR Row" temporary;
    begin
        H.Fresh(T);
        T.Insert();
        T.Delete();
        T.Name := 'mid';
        Log.Reset('rename');
        ValidateTwoArguments(T, 3);
        H.Expect('unmeasured');
    end;

    [Test]
    procedure State_ExtPlain_Temporary_AfterModifyAll()
    var
        T: Record "NXR Row" temporary;
    begin
        H.Fresh(T);
        T.Insert();
        T.ModifyAll(Name, 'm1');
        T.Name := 'mid';
        Log.Reset('rename');
        ValidateTwoArguments(T, 1);
        H.Expect('unmeasured');
    end;

    [Test]
    procedure State_ExtTrig_Temporary_AfterModifyAll()
    var
        T: Record "NXR Row" temporary;
    begin
        H.Fresh(T);
        T.Insert();
        T.ModifyAll(Name, 'm1');
        T.Name := 'mid';
        Log.Reset('rename');
        ValidateTwoArguments(T, 2);
        H.Expect('unmeasured');
    end;

    [Test]
    procedure State_Plain_Temporary_AfterModifyAll()
    var
        T: Record "NXR Row" temporary;
    begin
        H.Fresh(T);
        T.Insert();
        T.ModifyAll(Name, 'm1');
        T.Name := 'mid';
        Log.Reset('rename');
        ValidateTwoArguments(T, 3);
        H.Expect('unmeasured');
    end;

    [Test]
    procedure State_ExtPlain_Temporary_AfterSecondInsert()
    var
        T: Record "NXR Row" temporary;
    begin
        H.Fresh(T);
        T.Insert();
        T.Rename('Z');
        T."Code" := 'Y';
        T.Insert();
        T.Name := 'mid';
        Log.Reset('rename');
        ValidateTwoArguments(T, 1);
        H.Expect('unmeasured');
    end;

    [Test]
    procedure State_ExtTrig_Temporary_AfterSecondInsert()
    var
        T: Record "NXR Row" temporary;
    begin
        H.Fresh(T);
        T.Insert();
        T.Rename('Z');
        T."Code" := 'Y';
        T.Insert();
        T.Name := 'mid';
        Log.Reset('rename');
        ValidateTwoArguments(T, 2);
        H.Expect('unmeasured');
    end;

    [Test]
    procedure State_Plain_Temporary_AfterSecondInsert()
    var
        T: Record "NXR Row" temporary;
    begin
        H.Fresh(T);
        T.Insert();
        T.Rename('Z');
        T."Code" := 'Y';
        T.Insert();
        T.Name := 'mid';
        Log.Reset('rename');
        ValidateTwoArguments(T, 3);
        H.Expect('unmeasured');
    end;

    [Test]
    procedure State_ExtPlain_Temporary_AfterModifySecondInsert()
    var
        T: Record "NXR Row" temporary;
    begin
        H.Fresh(T);
        T.Insert();
        T.Name := 'm1';
        T.Modify();
        T."Code" := 'Y';
        T.Insert();
        T.Name := 'mid';
        Log.Reset('rename');
        ValidateTwoArguments(T, 1);
        H.Expect('unmeasured');
    end;

    [Test]
    procedure State_ExtTrig_Temporary_AfterModifySecondInsert()
    var
        T: Record "NXR Row" temporary;
    begin
        H.Fresh(T);
        T.Insert();
        T.Name := 'm1';
        T.Modify();
        T."Code" := 'Y';
        T.Insert();
        T.Name := 'mid';
        Log.Reset('rename');
        ValidateTwoArguments(T, 2);
        H.Expect('unmeasured');
    end;

    [Test]
    procedure State_Plain_Temporary_AfterModifySecondInsert()
    var
        T: Record "NXR Row" temporary;
    begin
        H.Fresh(T);
        T.Insert();
        T.Name := 'm1';
        T.Modify();
        T."Code" := 'Y';
        T.Insert();
        T.Name := 'mid';
        Log.Reset('rename');
        ValidateTwoArguments(T, 3);
        H.Expect('unmeasured');
    end;

    [Test]
    procedure State_ExtPlain_Temporary_AfterDeleteAllThenInsert()
    var
        T: Record "NXR Row" temporary;
    begin
        H.Fresh(T);
        T.Insert();
        T.DeleteAll();
        T.Insert();
        T.Name := 'mid';
        Log.Reset('');
        ValidateTwoArguments(T, 1);
        H.Expect('A x=V0/mid/P0/E0/T0 r=V0/mid/P0/E1/T0;X x=V0/mid/P0/E0/T0 r=V0/mid/P0/E1/T0;');
    end;

    [Test]
    procedure State_ExtTrig_Temporary_AfterDeleteAllThenInsert()
    var
        T: Record "NXR Row" temporary;
    begin
        H.Fresh(T);
        T.Insert();
        T.DeleteAll();
        T.Insert();
        T.Name := 'mid';
        Log.Reset('');
        ValidateTwoArguments(T, 2);
        H.Expect('A x=V0/mid/P0/E0/T0 r=V0/mid/P0/E0/T1;X x=V0/mid/P0/E0/T0 r=V0/mid/P0/E0/T1;');
    end;

    [Test]
    procedure State_Plain_Temporary_AfterDeleteAllThenInsert()
    var
        T: Record "NXR Row" temporary;
    begin
        H.Fresh(T);
        T.Insert();
        T.DeleteAll();
        T.Insert();
        T.Name := 'mid';
        Log.Reset('');
        ValidateTwoArguments(T, 3);
        H.Expect('A x=V0/mid/P0/E0/T0 r=V0/mid/P1/E0/T0;X x=V0/mid/P0/E0/T0 r=V0/mid/P1/E0/T0;');
    end;

    // Another variable that shares the temporary table (Copy(x, true)) writes to it: the table's log is not the Insert alone.
    [Test]
    procedure State_ExtPlain_Temporary_AfterSharedCopyWrite()
    var
        T: Record "NXR Row" temporary;
        T2: Record "NXR Row" temporary;
    begin
        H.Fresh(T);
        T.Insert();
        T2.Copy(T, true);
        T2."Code" := 'C';
        T2.Insert();
        T.Name := 'mid';
        Log.Reset('rename');
        ValidateTwoArguments(T, 1);
        H.Expect('unmeasured');
    end;

    // Another variable that shares the temporary table (Copy(x, true)) writes to it: the table's log is not the Insert alone.
    [Test]
    procedure State_ExtTrig_Temporary_AfterSharedCopyWrite()
    var
        T: Record "NXR Row" temporary;
        T2: Record "NXR Row" temporary;
    begin
        H.Fresh(T);
        T.Insert();
        T2.Copy(T, true);
        T2."Code" := 'C';
        T2.Insert();
        T.Name := 'mid';
        Log.Reset('rename');
        ValidateTwoArguments(T, 2);
        H.Expect('unmeasured');
    end;

    // Another variable that shares the temporary table (Copy(x, true)) writes to it: the table's log is not the Insert alone.
    [Test]
    procedure State_Plain_Temporary_AfterSharedCopyWrite()
    var
        T: Record "NXR Row" temporary;
        T2: Record "NXR Row" temporary;
    begin
        H.Fresh(T);
        T.Insert();
        T2.Copy(T, true);
        T2."Code" := 'C';
        T2.Insert();
        T.Name := 'mid';
        Log.Reset('rename');
        ValidateTwoArguments(T, 3);
        H.Expect('unmeasured');
    end;

    // Another variable that shares the temporary table (Copy(x, true)) writes to it: the table's log is not the Insert alone.
    [Test]
    procedure State_ExtPlain_Temporary_AfterDeleteAllWithRows()
    var
        T: Record "NXR Row" temporary;
        T2: Record "NXR Row" temporary;
    begin
        H.Fresh(T);
        T.Insert();
        T2.Copy(T, true);
        T2.DeleteAll();
        T.Name := 'mid';
        Log.Reset('rename');
        ValidateTwoArguments(T, 1);
        H.Expect('unmeasured');
    end;

    // Another variable that shares the temporary table (Copy(x, true)) writes to it: the table's log is not the Insert alone.
    [Test]
    procedure State_ExtTrig_Temporary_AfterDeleteAllWithRows()
    var
        T: Record "NXR Row" temporary;
        T2: Record "NXR Row" temporary;
    begin
        H.Fresh(T);
        T.Insert();
        T2.Copy(T, true);
        T2.DeleteAll();
        T.Name := 'mid';
        Log.Reset('rename');
        ValidateTwoArguments(T, 2);
        H.Expect('unmeasured');
    end;

    // Another variable that shares the temporary table (Copy(x, true)) writes to it: the table's log is not the Insert alone.
    [Test]
    procedure State_Plain_Temporary_AfterDeleteAllWithRows()
    var
        T: Record "NXR Row" temporary;
        T2: Record "NXR Row" temporary;
    begin
        H.Fresh(T);
        T.Insert();
        T2.Copy(T, true);
        T2.DeleteAll();
        T.Name := 'mid';
        Log.Reset('rename');
        ValidateTwoArguments(T, 3);
        H.Expect('unmeasured');
    end;
}
