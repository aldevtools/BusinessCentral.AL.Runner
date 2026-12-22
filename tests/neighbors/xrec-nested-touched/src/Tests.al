codeunit 50110 "XNT Tests"
{
    Subtype = Test;

    var
        Log: Codeunit "XNT Log";
        Setup: Codeunit "XNT Setup";

    local procedure Start()
    var
        Row: Record "XNT Row";
    begin
        Row.DeleteAll();
        Row.Init();
        Row.K := 'OUT';
        Row.Val := 'stored';
        Row.Insert();
        Log.Reset();
        Setup.Reset();
    end;

    local procedure Expect(Want: Text)
    begin
        if Log.Dump() <> Want then
            Error('GOT %1', Log.Dump());
    end;

    local procedure Touch(Mode: Integer; InExt: Boolean)
    var
        Row: Record "XNT Row";
    begin
        Start();
        Setup.SetTouch(Mode, InExt);
        Row.Init();
        Row.K := 'NEW';
        Row.Val := 'buf';
        Row.Qty := 5;
        Row.Insert(true);
    end;

    local procedure NestStored(Host: Text)
    var
        Row: Record "XNT Row";
    begin
        Start();
        Row.Get('OUT');
        Setup.Arm(Host);
        Row.Validate(Qty, 7);
    end;

    [Test]
    procedure Touch_None_ExtOnInsertReadsXRec()
    begin
        Touch(0, false);
        Expect('EB R=NEW/buf/5 X=NEW/buf/5;T R=NEW/buf/5 X=NEW/buf/5;T after R=NEW/buf/5 X=NEW/buf/5;E R=NEW/buf/5 X=NEW/buf/5;EA R=NEW/buf/5 X=NEW/buf/5;');
    end;

    [Test]
    procedure Touch_FieldNo_ExtOnInsertReadsXRec()
    begin
        Touch(1, false);
        Expect('EB R=NEW/buf/5 X=NEW/buf/5;T R=NEW/buf/5 X=NEW/buf/5;S FieldNo=3;T after R=NEW/buf/5 X=NEW/buf/5;E R=NEW/buf/5 X=NEW/buf/5;EA R=NEW/buf/5 X=NEW/buf/5;');
    end;

    [Test]
    procedure Touch_FieldName_ExtOnInsertReadsXRec()
    begin
        Touch(2, false);
        Expect('EB R=NEW/buf/5 X=NEW/buf/5;T R=NEW/buf/5 X=NEW/buf/5;S FieldName=Qty;T after R=NEW/buf/5 X=NEW/buf/5;E R=NEW/buf/5 X=NEW/buf/5;EA R=NEW/buf/5 X=NEW/buf/5;');
    end;

    [Test]
    procedure Touch_FieldCaption_ExtOnInsertReadsXRec()
    begin
        Touch(3, false);
        Expect('EB R=NEW/buf/5 X=NEW/buf/5;T R=NEW/buf/5 X=NEW/buf/5;S FieldCaption=Quantity Caption;T after R=NEW/buf/5 X=NEW/buf/5;E R=NEW/buf/5 X=NEW/buf/5;EA R=NEW/buf/5 X=NEW/buf/5;');
    end;

    [Test]
    procedure Touch_TableCaption_ExtOnInsertReadsXRec()
    begin
        Touch(4, false);
        Expect('EB R=NEW/buf/5 X=NEW/buf/5;T R=NEW/buf/5 X=NEW/buf/5;S TableCaption=XNT Row;T after R=NEW/buf/5 X=NEW/buf/5;E R=NEW/buf/5 X=NEW/buf/5;EA R=NEW/buf/5 X=NEW/buf/5;');
    end;

    [Test]
    procedure Touch_TableName_ExtOnInsertReadsXRec()
    begin
        Touch(5, false);
        Expect('EB R=NEW/buf/5 X=NEW/buf/5;T R=NEW/buf/5 X=NEW/buf/5;S TableName=XNT Row;T after R=NEW/buf/5 X=NEW/buf/5;E R=NEW/buf/5 X=NEW/buf/5;EA R=NEW/buf/5 X=NEW/buf/5;');
    end;

    [Test]
    procedure Touch_IsTemporary_ExtOnInsertReadsXRec()
    begin
        Touch(6, false);
        Expect('EB R=NEW/buf/5 X=NEW/buf/5;T R=NEW/buf/5 X=NEW/buf/5;S IsTemporary=No;T after R=NEW/buf/5 X=NEW/buf/5;E R=NEW/buf/5 X=NEW/buf/5;EA R=NEW/buf/5 X=NEW/buf/5;');
    end;

    [Test]
    procedure Touch_RecordId_ExtOnInsertReadsXRec()
    begin
        Touch(7, false);
        Expect('EB R=NEW/buf/5 X=NEW/buf/5;T R=NEW/buf/5 X=NEW/buf/5;S RecordId=XNT Row: NEW;T after R=NEW/buf/5 X=NEW/buf/5;E R=NEW/buf/5 X=NEW/buf/5;EA R=NEW/buf/5 X=NEW/buf/5;');
    end;

    [Test]
    procedure Touch_HasFilter_ExtOnInsertReadsXRec()
    begin
        Touch(8, false);
        Expect('EB R=NEW/buf/5 X=NEW/buf/5;T R=NEW/buf/5 X=NEW/buf/5;S HasFilter=No;T after R=NEW/buf/5 X=NEW/buf/5;E R=NEW/buf/5 X=NEW/buf/5;EA R=NEW/buf/5 X=NEW/buf/5;');
    end;

    [Test]
    procedure Touch_GetPosition_ExtOnInsertReadsXRec()
    begin
        Touch(9, false);
        Expect('EB R=NEW/buf/5 X=NEW/buf/5;T R=NEW/buf/5 X=NEW/buf/5;S GetPosition=Field1=0(NEW);T after R=NEW/buf/5 X=NEW/buf/5;E R=NEW/buf/5 X=NEW/buf/5;EA R=NEW/buf/5 X=NEW/buf/5;');
    end;

    [Test]
    procedure Touch_None_ValidateInExtOnInsert()
    begin
        Touch(0, true);
        Expect('EB R=NEW/buf/5 X=NEW/buf/5;T R=NEW/buf/5 X=NEW/buf/5;T after R=NEW/buf/5 X=NEW/buf/5;E R=NEW/buf/5 X=NEW/buf/5;V.Val R=NEW/buf/5 X=NEW/buf/5;EA R=NEW/buf/5 X=NEW/buf/5;');
    end;

    [Test]
    procedure Touch_FieldNo_ValidateInExtOnInsert()
    begin
        Touch(1, true);
        Expect('EB R=NEW/buf/5 X=NEW/buf/5;T R=NEW/buf/5 X=NEW/buf/5;S FieldNo=3;T after R=NEW/buf/5 X=NEW/buf/5;E R=NEW/buf/5 X=NEW/buf/5;V.Val R=NEW/buf/5 X=NEW/buf/5;EA R=NEW/buf/5 X=NEW/buf/5;');
    end;

    [Test]
    procedure Touch_FieldCaption_ValidateInExtOnInsert()
    begin
        Touch(3, true);
        Expect('EB R=NEW/buf/5 X=NEW/buf/5;T R=NEW/buf/5 X=NEW/buf/5;S FieldCaption=Quantity Caption;T after R=NEW/buf/5 X=NEW/buf/5;E R=NEW/buf/5 X=NEW/buf/5;V.Val R=NEW/buf/5 X=NEW/buf/5;EA R=NEW/buf/5 X=NEW/buf/5;');
    end;

    [Test]
    procedure Nest_DIR_StoredOuter()
    begin
        NestStored('DIR');
        Expect('FV R=OUT/stored/7 X=OUT/stored/0;EB R=NEW/buf/0 X=NEW/buf/0;T R=NEW/buf/0 X=NEW/buf/0;E R=NEW/buf/0 X=NEW/buf/0;EA R=NEW/buf/0 X=NEW/buf/0;FV after R=OUT/stored/7 X=OUT/stored/0;');
    end;

    [Test]
    procedure Nest_CU_StoredOuter()
    begin
        NestStored('CU');
        Expect('FV R=OUT/stored/7 X=OUT/stored/0;EB R=NEW/buf/0 X=NEW/buf/0;T R=NEW/buf/0 X=NEW/buf/0;E R=NEW/buf/0 X=NEW/buf/0;EA R=NEW/buf/0 X=NEW/buf/0;FV after R=OUT/stored/7 X=OUT/stored/0;');
    end;

    [Test]
    procedure Nest_TAB_StoredOuter()
    begin
        NestStored('TAB');
        Expect('FV R=OUT/stored/7 X=OUT/stored/0;EB R=NEW/buf/0 X=NEW/buf/0;T R=NEW/buf/0 X=NEW/buf/0;E R=NEW/buf/0 X=NEW/buf/0;EA R=NEW/buf/0 X=NEW/buf/0;FV after R=OUT/stored/7 X=OUT/stored/0;');
    end;

    [Test]
    procedure Nest_TABREC_StoredOuter()
    begin
        NestStored('TABREC');
        Expect('FV R=OUT/stored/7 X=OUT/stored/0;EB R=NEW/buf/0 X=NEW/buf/0;T R=NEW/buf/0 X=NEW/buf/0;E R=NEW/buf/0 X=NEW/buf/0;EA R=NEW/buf/0 X=NEW/buf/0;FV after R=OUT/stored/7 X=OUT/stored/0;');
    end;

    [Test]
    procedure Nest_EXT_StoredOuter()
    begin
        NestStored('EXT');
        Expect('FV R=OUT/stored/7 X=OUT/stored/0;EB R=NEW/buf/0 X=NEW/buf/0;T R=NEW/buf/0 X=NEW/buf/0;E R=NEW/buf/0 X=NEW/buf/0;EA R=NEW/buf/0 X=NEW/buf/0;FV after R=OUT/stored/7 X=OUT/stored/0;');
    end;

    [Test]
    procedure Nest_SUB_StoredOuter()
    begin
        NestStored('SUB');
        Expect('FV R=OUT/stored/7 X=OUT/stored/0;EB R=NEW/buf/0 X=NEW/buf/0;T R=NEW/buf/0 X=NEW/buf/0;E R=NEW/buf/0 X=NEW/buf/0;EA R=NEW/buf/0 X=NEW/buf/0;FV after R=OUT/stored/7 X=OUT/stored/0;');
    end;

    [Test]
    procedure Nest_CHAIN_StoredOuter()
    begin
        NestStored('CHAIN');
        Expect('FV R=OUT/stored/7 X=OUT/stored/0;EB R=NEW/buf/0 X=NEW/buf/0;T R=NEW/buf/0 X=NEW/buf/0;E R=NEW/buf/0 X=NEW/buf/0;EA R=NEW/buf/0 X=NEW/buf/0;FV after R=OUT/stored/7 X=OUT/stored/0;');
    end;

    [Test]
    procedure Nest_XBV_StoredOuter()
    begin
        NestStored('XBV');
        Expect('XBV R=OUT/stored/7 X=OUT/stored/0;EB R=NEW/buf/0 X=NEW/buf/0;T R=NEW/buf/0 X=NEW/buf/0;E R=NEW/buf/0 X=NEW/buf/0;EA R=NEW/buf/0 X=NEW/buf/0;XBV after R=OUT/stored/7 X=OUT/stored/0;FV R=OUT/stored/7 X=OUT/stored/0;FV after R=OUT/stored/7 X=OUT/stored/0;');
    end;

    [Test]
    procedure Nest_XAV_StoredOuter()
    begin
        NestStored('XAV');
        Expect('FV R=OUT/stored/7 X=OUT/stored/0;FV after R=OUT/stored/7 X=OUT/stored/0;XAV R=OUT/stored/7 X=OUT/stored/0;EB R=NEW/buf/0 X=NEW/buf/0;T R=NEW/buf/0 X=NEW/buf/0;E R=NEW/buf/0 X=NEW/buf/0;EA R=NEW/buf/0 X=NEW/buf/0;XAV after R=OUT/stored/7 X=OUT/stored/0;');
    end;

    [Test]
    procedure Nest_XFV_StoredOuter()
    var
        Row: Record "XNT Row";
    begin
        Start();
        Row.Get('OUT');
        Setup.Arm('XFV');
        Row.Validate(XQty, 7);
        Expect('XFV R=OUT/stored/0 X=OUT/stored/0;EB R=NEW/buf/0 X=NEW/buf/0;T R=NEW/buf/0 X=NEW/buf/0;E R=NEW/buf/0 X=NEW/buf/0;EA R=NEW/buf/0 X=NEW/buf/0;XFV after R=OUT/stored/0 X=OUT/stored/0;');
    end;

    [Test]
    procedure Nest_CU_UnstoredOuter()
    var
        Row: Record "XNT Row";
    begin
        Start();
        Row.Init();
        Row.K := 'OUT2';
        Row.Val := 'obuf';
        Setup.Arm('CU');
        Row.Validate(Qty, 7);
        Expect('FV R=OUT2/obuf/7 X=OUT2/obuf/0;EB R=NEW/buf/0 X=NEW/buf/0;T R=NEW/buf/0 X=NEW/buf/0;E R=NEW/buf/0 X=NEW/buf/0;EA R=NEW/buf/0 X=NEW/buf/0;FV after R=OUT2/obuf/7 X=OUT2/obuf/0;');
    end;

    [Test]
    procedure Nest_CHAIN_UnstoredOuter()
    var
        Row: Record "XNT Row";
    begin
        Start();
        Row.Init();
        Row.K := 'OUT2';
        Row.Val := 'obuf';
        Setup.Arm('CHAIN');
        Row.Validate(Qty, 7);
        Expect('FV R=OUT2/obuf/7 X=OUT2/obuf/0;EB R=NEW/buf/0 X=NEW/buf/0;T R=NEW/buf/0 X=NEW/buf/0;E R=NEW/buf/0 X=NEW/buf/0;EA R=NEW/buf/0 X=NEW/buf/0;FV after R=OUT2/obuf/7 X=OUT2/obuf/0;');
    end;

    [Test]
    procedure Keep_Nest_Delete()
    begin
        NestStored('DEL');
        Expect('');
    end;

    [Test]
    procedure Keep_Nest_Temporary()
    begin
        NestStored('TEMP');
        Expect('');
    end;

    [Test]
    procedure Keep_Nest_ArrayElement()
    begin
        NestStored('ARR');
        Expect('');
    end;

    [Test]
    procedure Keep_Nest_TryFunction()
    begin
        NestStored('TRY');
        Expect('');
    end;

    [Test]
    procedure Keep_Nest_XRecOfValidate()
    begin
        NestStored('XREC');
        Expect('');
    end;

    [Test]
    procedure Keep_Nest_OwnRec()
    var
        Row: Record "XNT Row";
    begin
        Start();
        Row.K := 'OUT2';
        Setup.Arm('OWN');
        Row.Validate(Qty, 7);
        Expect('');
    end;

    [Test]
    procedure Keep_Touch_Mark()
    begin
        Touch(10, false);
        Expect('');
    end;

    [Test]
    procedure Keep_Touch_SetRecFilter()
    begin
        Touch(11, false);
        Expect('');
    end;

    [Test]
    procedure Keep_Touch_FieldName_OnModify()
    var
        Row: Record "XNT Row";
    begin
        Start();
        Setup.SetTouch(2, false);
        Row.Get('OUT');
        Row.Modify(true);
        Expect('M R=OUT/stored/0 X=OUT/stored/0;S FieldName=Qty;M after R=OUT/stored/0 X=OUT/stored/0;');
    end;

    [Test]
    procedure Keep_Touch_FieldName_OnDelete()
    var
        Row: Record "XNT Row";
    begin
        Start();
        Setup.SetTouch(2, false);
        Row.Get('OUT');
        Row.Delete(true);
        Expect('');
    end;
}
