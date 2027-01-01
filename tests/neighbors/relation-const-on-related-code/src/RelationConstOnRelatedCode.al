table 77320 "NB RC Target"
{
    fields { field(1; "Code"; Code[20]) { } }
    keys { key(PK; "Code") { } }
}

table 77321 "NB RC Pair"
{
    fields { field(1; "Code"; Code[20]) { } field(2; Loc; Code[10]) { } }
    keys { key(PK; "Code", Loc) { } }
}

table 77324 "NB RC Temp Target"
{
    TableType = Temporary;

    fields { field(1; "Code"; Code[20]) { } }
    keys { key(PK; "Code") { } }
}

table 77322 "NB RC Source"
{
    fields
    {
        field(1; PK; Code[10]) { }
        field(20; Kind; Code[10]) { }
        field(21; Sort; Option) { OptionMembers = A,B; }
        field(2; PlainConst; Code[20]) { TableRelation = "NB RC Target".Code where(Code = const('ZZZ')); }
        field(3; PlainFilter; Code[20]) { TableRelation = "NB RC Target".Code where(Code = filter('ZZZ')); }
        field(4; ElseConst; Code[20]) { TableRelation = if (Kind = const('A')) "NB RC Target".Code else "NB RC Target".Code where(Code = const('ZZZ')); }
        field(5; IfConst; Code[20]) { TableRelation = if (Kind = const('')) "NB RC Target".Code where(Code = const('ZZZ')); }
        field(6; ElseFilter; Code[20]) { TableRelation = if (Kind = const('A')) "NB RC Target".Code else "NB RC Target".Code where(Code = filter('ZZZ')); }
        field(7; Compound; Code[20]) { TableRelation = "NB RC Target".Code where(Code = filter('ZZZ|YYY')); }
        field(8; BlankConst; Code[20]) { TableRelation = "NB RC Target".Code where(Code = const('')); }
        field(10; ThreeArms; Code[20]) { TableRelation = if (Kind = const('A')) "NB RC Target".Code else if (Kind = const('B')) "NB RC Target".Code else "NB RC Target".Code where(Code = const('ZZZ')); }
        field(11; TempTarget; Code[20]) { TableRelation = "NB RC Temp Target".Code where(Code = const('ZZZ')); }
        field(12; OptionElse; Code[20]) { TableRelation = if (Sort = const(B)) "NB RC Target".Code else "NB RC Target".Code where(Code = const('ZZZ')); }
        field(13; OwnFilterElse; Code[20]) { TableRelation = if (OwnFilterElse = filter('AAA|BBB')) "NB RC Target".Code else "NB RC Target".Code where(Code = const('ZZZ')); }
        field(14; TableOnlyConst; Code[20]) { TableRelation = "NB RC Target" where(Code = const('ZZZ')); }
        field(15; TableOnlyFilter; Code[20]) { TableRelation = "NB RC Target" where(Code = filter('ZZZ')); }
        field(16; TableOnlyElse; Code[20]) { TableRelation = if (Kind = const('A')) "NB RC Target" else "NB RC Target" where(Code = const('ZZZ')); }
        field(17; TableOnlyOwnElse; Code[20]) { TableRelation = if (TableOnlyOwnElse = filter('AAA|BBB')) "NB RC Target" else "NB RC Target" where(Code = const('ZZZ')); }
        field(9; TwoKey; Code[20]) { TableRelation = "NB RC Pair".Code where(Code = const('ZZZ'), Loc = const('L')); }
    }
    keys { key(PK; PK) { } }
}

codeunit 77323 "NB RC Tests"
{
    Subtype = Test;

    [Test]
    procedure PlainConst_Code()
    var
        Source: Record "NB RC Source";
    begin
        asserterror Source.Validate(PlainConst, 'NOPE');
        Expect('DB:PrimRecordNotFound');
    end;

    [Test]
    procedure PlainFilter_Code()
    var
        Source: Record "NB RC Source";
    begin
        asserterror Source.Validate(PlainFilter, 'NOPE');
        Expect('DB:PrimRecordNotFound');
    end;

    [Test]
    procedure InsertedRecord_Code()
    var
        Source: Record "NB RC Source";
    begin
        Source.PK := '1';
        Source.Insert();
        Commit();
        asserterror Source.Validate(PlainConst, 'NOPE');
        Expect('DB:RecordNotFound');
    end;

    [Test]
    procedure OtherCompany_Code()
    var
        Source: Record "NB RC Source";
    begin
        Source.ChangeCompany('Other');
        asserterror Source.Validate(PlainConst, 'NOPE');
        Expect('DB:RecordNotFound');
    end;

    [Test]
    procedure OwnFilterElse_Code()
    var
        Source: Record "NB RC Source";
    begin
        asserterror Source.Validate(OwnFilterElse, 'NOPE');
        Expect('DB:PrimRecordNotFound');
    end;

    [Test]
    procedure TableOnlyConst_Code()
    var
        Source: Record "NB RC Source";
    begin
        asserterror Source.Validate(TableOnlyConst, 'NOPE');
        Expect('DB:RecordNotFound');
    end;

    [Test]
    procedure TableOnlyFilter_Code()
    var
        Source: Record "NB RC Source";
    begin
        asserterror Source.Validate(TableOnlyFilter, 'NOPE');
        Expect('DB:RecordNotFound');
    end;

    [Test]
    procedure TableOnlyElse_Code()
    var
        Source: Record "NB RC Source";
    begin
        asserterror Source.Validate(TableOnlyElse, 'NOPE');
        Expect('DB:RecordNotFound');
    end;

    [Test]
    procedure TableOnlyOwnElse_Code()
    var
        Source: Record "NB RC Source";
    begin
        asserterror Source.Validate(TableOnlyOwnElse, 'NOPE');
        Expect('DB:RecordNotFound');
    end;

    [Test]
    procedure OptionElse_Code()
    var
        Source: Record "NB RC Source";
    begin
        asserterror Source.Validate(OptionElse, 'NOPE');
        Expect('DB:RecordNotFound');
    end;

    [Test]
    procedure TemporaryRecord_Code()
    var
        Source: Record "NB RC Source" temporary;
    begin
        asserterror Source.Validate(PlainConst, 'NOPE');
        Expect('DB:RecordNotFound');
    end;

    [Test]
    procedure ThreeArms_Code()
    var
        Source: Record "NB RC Source";
    begin
        asserterror Source.Validate(ThreeArms, 'NOPE');
        Expect('DB:RecordNotFound');
    end;

    [Test]
    procedure TemporaryTarget_Code()
    var
        Source: Record "NB RC Source";
    begin
        asserterror Source.Validate(TempTarget, 'NOPE');
        Expect('DB:RecordNotFound');
    end;

    [Test]
    procedure ElseConst_Code()
    var
        Source: Record "NB RC Source";
    begin
        asserterror Source.Validate(ElseConst, 'NOPE');
        Expect('DB:PrimRecordNotFound');
    end;

    [Test]
    procedure IfConst_Code()
    var
        Source: Record "NB RC Source";
    begin
        asserterror Source.Validate(IfConst, 'NOPE');
        Expect('DB:PrimRecordNotFound');
    end;

    [Test]
    procedure ElseFilter_Code()
    var
        Source: Record "NB RC Source";
    begin
        asserterror Source.Validate(ElseFilter, 'NOPE');
        Expect('DB:PrimRecordNotFound');
    end;

    [Test]
    procedure Compound_Code()
    var
        Source: Record "NB RC Source";
    begin
        asserterror Source.Validate(Compound, 'NOPE');
        Expect('DB:PrimRecordNotFound');
    end;

    [Test]
    procedure BlankConst_Code()
    var
        Source: Record "NB RC Source";
    begin
        asserterror Source.Validate(BlankConst, 'NOPE');
        Expect('DB:PrimRecordNotFound');
    end;

    [Test]
    procedure TwoKey_Code()
    var
        Source: Record "NB RC Source";
    begin
        asserterror Source.Validate(TwoKey, 'NOPE');
        Expect('DB:PrimRecordNotFound');
    end;

    [Test]
    procedure PlainConst_ConstantWithoutRow_Code()
    var
        Source: Record "NB RC Source";
    begin
        asserterror Source.Validate(PlainConst, 'ZZZ');
        Expect('DB:PrimRecordNotFound');
    end;

    [Test]
    procedure PlainConst_ErrorOnly()
    var
        Source: Record "NB RC Source";
    begin
        asserterror Source.Validate(PlainConst, 'NOPE');
    end;

    [Test]
    procedure FieldRefValidate_Code()
    var
        Source: Record "NB RC Source";
        Ref: RecordRef;
        FieldOfRef: FieldRef;
    begin
        Ref.GetTable(Source);
        FieldOfRef := Ref.Field(2);
        asserterror FieldOfRef.Validate('NOPE');
        Expect('DB:PrimRecordNotFound');
    end;

    [Test]
    procedure PlainConst_NoArgument_Code()
    var
        Source: Record "NB RC Source";
    begin
        Source.PlainConst := 'NOPE';
        asserterror Source.Validate(PlainConst);
        Expect('DB:PrimRecordNotFound');
    end;

    local procedure Expect(Code: Text)
    begin
        if GetLastErrorCode() <> Code then
            Error('code %1', GetLastErrorCode());
    end;
}
