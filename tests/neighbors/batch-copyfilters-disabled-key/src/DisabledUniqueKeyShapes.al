// A key with Unique = true and Enabled = false, beside corpus "LT DKU Disabled Unique Key" (Code field, table with a Blob,
// Insert and Modify): other field types, composite keys, other tables, other key properties, every writing method.
// BC Documentation: https://learn.microsoft.com/en-us/dynamics365/business-central/dev-itpro/developer/properties/devenv-enabled-property
// Scope: in-scope
// Fixtures used: Assert; own tables 98404 to 98409, page 98404; test codeunit 98404
table 98404 "LT DKS Row"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; T; Text[30]) {  }
        field(3; Cd; Code[20]) {  }
        field(4; I; Integer) {  }
        field(5; Dc; Decimal) {  }
        field(6; Dt; Date) {  }
        field(7; Gu; Guid) {  }
        field(8; Op; Option) { OptionMembers = A,B,C,D; }
    }
    keys
    {
        key(PK; Id) { Clustered = true; }
        key(KT; T) { Unique = true; Enabled = false; }
        key(KCd; Cd) { Unique = true; Enabled = false; }
        key(KI; I) { Unique = true; Enabled = false; }
        key(KDc; Dc) { Unique = true; Enabled = false; }
        key(KDt; Dt) { Unique = true; Enabled = false; }
        key(KGu; Gu) { Unique = true; Enabled = false; }
        key(KOp; Op) { Unique = true; Enabled = false; }
    }
}

table 98405 "LT DKS Comp"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; X; Code[20]) { }
        field(3; Y; Integer) { }
    }
    keys
    {
        key(PK; Id) { Clustered = true; }
        key(CK; X, Y) { Unique = true; Enabled = false; }
    }
}

table 98406 "LT DKS Auto"
{
    fields
    {
        field(1; Id; Integer) { AutoIncrement = true; }
        field(2; T; Text[30]) { }
    }
    keys
    {
        key(PK; Id) { Clustered = true; }
        key(KT; T) { Unique = true; Enabled = false; }
    }
}

table 98407 "LT DKS Bool"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; Bo; Boolean) { }
    }
    keys
    {
        key(PK; Id) { Clustered = true; }
        key(KB; Bo) { Unique = true; Enabled = false; }
    }
}

table 98408 "LT DKS Props"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; SI; Integer) { }
        field(3; MQ; Integer) { }
        field(4; MS; Integer) { }
        field(5; CL; Integer) { }
        field(6; OB; Integer) { }
        field(20; N; Decimal) { }
    }
    keys
    {
        key(PK; Id) { Clustered = true; }
        key(KSI; SI) { Unique = true; Enabled = false; SumIndexFields = N; }
        key(KMQ; MQ) { Unique = true; Enabled = false; MaintainSQLIndex = false; }
        key(KMS; MS) { Unique = true; Enabled = false; MaintainSIFTIndex = false; }
        key(KCL; CL) { Unique = true; Enabled = false; Clustered = false; }
        key(KOB; OB) { Unique = true; Enabled = false; ObsoleteState = Pending; ObsoleteReason = 'x'; ObsoleteTag = '1'; }
    }
}

table 98409 "LT DKS Enabled"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; X; Code[20]) { }
        field(3; Y; Integer) { }
    }
    keys
    {
        key(PK; Id) { Clustered = true; }
        key(CK; X, Y) { Unique = true; }
    }
}

page 98404 "LT DKS Card"
{
    PageType = Card;
    SourceTable = "LT DKS Comp";

    layout
    {
        area(Content)
        {
            field(Id; Rec.Id) { }
            field(X; Rec.X) { }
            field(Y; Rec.Y) { }
        }
    }
}

codeunit 98404 "LT DKS Disabled Unique Shapes"
{
    Subtype = Test;

    var
        Assert: Codeunit Assert;

    [Test]
    procedure FieldType_T()
    var
        R: Record "LT DKS Row";
    begin
        R.DeleteAll();
        R.Init();
        R.Id := 1;
        R.T := 'SAME';
        R.Cd := 'X1';
        R.I := 101;
        R.Dc := 101;
        R.Dt := 20260301D;
        R.Gu := CreateGuid();
        R.Op := R.Op::A;
        R.Insert();
        R.Init();
        R.Id := 2;
        R.T := 'SAME';
        R.Cd := 'X2';
        R.I := 102;
        R.Dc := 102;
        R.Dt := 20260302D;
        R.Gu := CreateGuid();
        R.Op := R.Op::B;
        Assert.IsTrue(R.Insert(), 'insert of the value again');
        R.Init();
        R.Id := 3;
        R.T := 'X3';
        R.Cd := 'X3';
        R.I := 103;
        R.Dc := 103;
        R.Dt := 20260303D;
        R.Gu := CreateGuid();
        R.Op := R.Op::D;
        R.Insert();
        R.T := 'SAME';
        Assert.IsTrue(R.Modify(), 'modify to the value');
        Assert.IsTrue(R.Rename(9), 'rename of a row that repeats the value');
        Assert.AreEqual(3, R.Count(), 'rows');
    end;

    [Test]
    procedure FieldType_Cd()
    var
        R: Record "LT DKS Row";
    begin
        R.DeleteAll();
        R.Init();
        R.Id := 1;
        R.T := 'X1';
        R.Cd := 'SAME';
        R.I := 101;
        R.Dc := 101;
        R.Dt := 20260301D;
        R.Gu := CreateGuid();
        R.Op := R.Op::A;
        R.Insert();
        R.Init();
        R.Id := 2;
        R.T := 'X2';
        R.Cd := 'SAME';
        R.I := 102;
        R.Dc := 102;
        R.Dt := 20260302D;
        R.Gu := CreateGuid();
        R.Op := R.Op::B;
        Assert.IsTrue(R.Insert(), 'insert of the value again');
        R.Init();
        R.Id := 3;
        R.T := 'X3';
        R.Cd := 'X3';
        R.I := 103;
        R.Dc := 103;
        R.Dt := 20260303D;
        R.Gu := CreateGuid();
        R.Op := R.Op::D;
        R.Insert();
        R.Cd := 'SAME';
        Assert.IsTrue(R.Modify(), 'modify to the value');
        Assert.IsTrue(R.Rename(9), 'rename of a row that repeats the value');
        Assert.AreEqual(3, R.Count(), 'rows');
    end;

    [Test]
    procedure FieldType_I()
    var
        R: Record "LT DKS Row";
    begin
        R.DeleteAll();
        R.Init();
        R.Id := 1;
        R.T := 'X1';
        R.Cd := 'X1';
        R.I := 7;
        R.Dc := 101;
        R.Dt := 20260301D;
        R.Gu := CreateGuid();
        R.Op := R.Op::A;
        R.Insert();
        R.Init();
        R.Id := 2;
        R.T := 'X2';
        R.Cd := 'X2';
        R.I := 7;
        R.Dc := 102;
        R.Dt := 20260302D;
        R.Gu := CreateGuid();
        R.Op := R.Op::B;
        Assert.IsTrue(R.Insert(), 'insert of the value again');
        R.Init();
        R.Id := 3;
        R.T := 'X3';
        R.Cd := 'X3';
        R.I := 103;
        R.Dc := 103;
        R.Dt := 20260303D;
        R.Gu := CreateGuid();
        R.Op := R.Op::D;
        R.Insert();
        R.I := 7;
        Assert.IsTrue(R.Modify(), 'modify to the value');
        Assert.IsTrue(R.Rename(9), 'rename of a row that repeats the value');
        Assert.AreEqual(3, R.Count(), 'rows');
    end;

    [Test]
    procedure FieldType_Dc()
    var
        R: Record "LT DKS Row";
    begin
        R.DeleteAll();
        R.Init();
        R.Id := 1;
        R.T := 'X1';
        R.Cd := 'X1';
        R.I := 101;
        R.Dc := 7.5;
        R.Dt := 20260301D;
        R.Gu := CreateGuid();
        R.Op := R.Op::A;
        R.Insert();
        R.Init();
        R.Id := 2;
        R.T := 'X2';
        R.Cd := 'X2';
        R.I := 102;
        R.Dc := 7.5;
        R.Dt := 20260302D;
        R.Gu := CreateGuid();
        R.Op := R.Op::B;
        Assert.IsTrue(R.Insert(), 'insert of the value again');
        R.Init();
        R.Id := 3;
        R.T := 'X3';
        R.Cd := 'X3';
        R.I := 103;
        R.Dc := 103;
        R.Dt := 20260303D;
        R.Gu := CreateGuid();
        R.Op := R.Op::D;
        R.Insert();
        R.Dc := 7.5;
        Assert.IsTrue(R.Modify(), 'modify to the value');
        Assert.IsTrue(R.Rename(9), 'rename of a row that repeats the value');
        Assert.AreEqual(3, R.Count(), 'rows');
    end;

    [Test]
    procedure FieldType_Dt()
    var
        R: Record "LT DKS Row";
    begin
        R.DeleteAll();
        R.Init();
        R.Id := 1;
        R.T := 'X1';
        R.Cd := 'X1';
        R.I := 101;
        R.Dc := 101;
        R.Dt := 20260201D;
        R.Gu := CreateGuid();
        R.Op := R.Op::A;
        R.Insert();
        R.Init();
        R.Id := 2;
        R.T := 'X2';
        R.Cd := 'X2';
        R.I := 102;
        R.Dc := 102;
        R.Dt := 20260201D;
        R.Gu := CreateGuid();
        R.Op := R.Op::B;
        Assert.IsTrue(R.Insert(), 'insert of the value again');
        R.Init();
        R.Id := 3;
        R.T := 'X3';
        R.Cd := 'X3';
        R.I := 103;
        R.Dc := 103;
        R.Dt := 20260303D;
        R.Gu := CreateGuid();
        R.Op := R.Op::D;
        R.Insert();
        R.Dt := 20260201D;
        Assert.IsTrue(R.Modify(), 'modify to the value');
        Assert.IsTrue(R.Rename(9), 'rename of a row that repeats the value');
        Assert.AreEqual(3, R.Count(), 'rows');
    end;

    [Test]
    procedure FieldType_Gu()
    var
        R: Record "LT DKS Row";
    begin
        R.DeleteAll();
        R.Init();
        R.Id := 1;
        R.T := 'X1';
        R.Cd := 'X1';
        R.I := 101;
        R.Dc := 101;
        R.Dt := 20260301D;
        R.Gu := '{11111111-1111-1111-1111-111111111111}';
        R.Op := R.Op::A;
        R.Insert();
        R.Init();
        R.Id := 2;
        R.T := 'X2';
        R.Cd := 'X2';
        R.I := 102;
        R.Dc := 102;
        R.Dt := 20260302D;
        R.Gu := '{11111111-1111-1111-1111-111111111111}';
        R.Op := R.Op::B;
        Assert.IsTrue(R.Insert(), 'insert of the value again');
        R.Init();
        R.Id := 3;
        R.T := 'X3';
        R.Cd := 'X3';
        R.I := 103;
        R.Dc := 103;
        R.Dt := 20260303D;
        R.Gu := CreateGuid();
        R.Op := R.Op::D;
        R.Insert();
        R.Gu := '{11111111-1111-1111-1111-111111111111}';
        Assert.IsTrue(R.Modify(), 'modify to the value');
        Assert.IsTrue(R.Rename(9), 'rename of a row that repeats the value');
        Assert.AreEqual(3, R.Count(), 'rows');
    end;

    [Test]
    procedure FieldType_Op()
    var
        R: Record "LT DKS Row";
    begin
        R.DeleteAll();
        R.Init();
        R.Id := 1;
        R.T := 'X1';
        R.Cd := 'X1';
        R.I := 101;
        R.Dc := 101;
        R.Dt := 20260301D;
        R.Gu := CreateGuid();
        R.Op := R.Op::C;
        R.Insert();
        R.Init();
        R.Id := 2;
        R.T := 'X2';
        R.Cd := 'X2';
        R.I := 102;
        R.Dc := 102;
        R.Dt := 20260302D;
        R.Gu := CreateGuid();
        R.Op := R.Op::C;
        Assert.IsTrue(R.Insert(), 'insert of the value again');
        R.Init();
        R.Id := 3;
        R.T := 'X3';
        R.Cd := 'X3';
        R.I := 103;
        R.Dc := 103;
        R.Dt := 20260303D;
        R.Gu := CreateGuid();
        R.Op := R.Op::D;
        R.Insert();
        R.Op := R.Op::C;
        Assert.IsTrue(R.Modify(), 'modify to the value');
        Assert.IsTrue(R.Rename(9), 'rename of a row that repeats the value');
        Assert.AreEqual(3, R.Count(), 'rows');
    end;

    [Test]
    procedure BlankValues()
    var
        R: Record "LT DKS Row";
    begin
        R.DeleteAll();
        R.Id := 1;
        R.Insert();
        R.Id := 2;
        Assert.IsTrue(R.Insert(), 'second blank row');
        Assert.AreEqual(2, R.Count(), 'rows');
    end;

    [Test]
    procedure Composite_InsertResultUsed()
    var
        R: Record "LT DKS Comp";
    begin
        R.DeleteAll();
        R.Init();
        R.Id := 1;
        R.X := 'A';
        R.Y := 1;
        R.Insert();
        R.Init();
        R.Id := 2;
        R.X := 'A';
        R.Y := 1;
        Assert.IsTrue(R.Insert(), 'Insert');
        R.Reset();
        R.SetRange(X, 'A');
        R.SetRange(Y, 1);
        Assert.AreEqual(2, R.Count(), 'rows with the repeated value');
    end;

    [Test]
    procedure Composite_InsertStatement()
    var
        R: Record "LT DKS Comp";
    begin
        R.DeleteAll();
        R.Init();
        R.Id := 1;
        R.X := 'A';
        R.Y := 1;
        R.Insert();
        R.Init();
        R.Id := 2;
        R.X := 'A';
        R.Y := 1;
        R.Insert();
        Commit();
        R.Reset();
        R.SetRange(X, 'A');
        R.SetRange(Y, 1);
        Assert.AreEqual(2, R.Count(), 'rows with the repeated value');
    end;

    [Test]
    procedure Composite_InsertRunTrigger()
    var
        R: Record "LT DKS Comp";
    begin
        R.DeleteAll();
        R.Init();
        R.Id := 1;
        R.X := 'A';
        R.Y := 1;
        R.Insert();
        R.Init();
        R.Id := 2;
        R.X := 'A';
        R.Y := 1;
        Assert.IsTrue(R.Insert(true), 'Insert(true)');
        R.Init();
        R.Id := 3;
        R.X := 'A';
        R.Y := 1;
        R.Insert(true);
        R.Reset();
        R.SetRange(X, 'A');
        R.SetRange(Y, 1);
        Assert.AreEqual(3, R.Count(), 'rows with the repeated value');
    end;

    [Test]
    procedure Composite_ModifyResultUsed()
    var
        R: Record "LT DKS Comp";
    begin
        R.DeleteAll();
        R.Init();
        R.Id := 1;
        R.X := 'A';
        R.Y := 1;
        R.Insert();
        R.Init();
        R.Id := 2;
        R.X := 'B';
        R.Y := 1;
        R.Insert();
        R.X := 'A';
        Assert.IsTrue(R.Modify(), 'Modify');
        R.Reset();
        R.SetRange(X, 'A');
        R.SetRange(Y, 1);
        Assert.AreEqual(2, R.Count(), 'rows with the repeated value');
    end;

    [Test]
    procedure Composite_ModifyStatement()
    var
        R: Record "LT DKS Comp";
    begin
        R.DeleteAll();
        R.Init();
        R.Id := 1;
        R.X := 'A';
        R.Y := 1;
        R.Insert();
        R.Init();
        R.Id := 2;
        R.X := 'B';
        R.Y := 1;
        R.Insert();
        R.X := 'A';
        R.Modify();
        Commit();
        R.Reset();
        R.SetRange(X, 'A');
        R.SetRange(Y, 1);
        Assert.AreEqual(2, R.Count(), 'rows with the repeated value');
    end;

    [Test]
    procedure Composite_ModifyRunTrigger()
    var
        R: Record "LT DKS Comp";
    begin
        R.DeleteAll();
        R.Init();
        R.Id := 1;
        R.X := 'A';
        R.Y := 1;
        R.Insert();
        R.Init();
        R.Id := 2;
        R.X := 'B';
        R.Y := 1;
        R.Insert();
        R.X := 'A';
        Assert.IsTrue(R.Modify(true), 'Modify(true)');
        R.Modify(true);
        R.Reset();
        R.SetRange(X, 'A');
        R.SetRange(Y, 1);
        Assert.AreEqual(2, R.Count(), 'rows with the repeated value');
    end;

    [Test]
    procedure Composite_Rename()
    var
        R: Record "LT DKS Comp";
    begin
        R.DeleteAll();
        R.Init();
        R.Id := 1;
        R.X := 'A';
        R.Y := 1;
        R.Insert();
        R.Init();
        R.Id := 2;
        R.X := 'A';
        R.Y := 1;
        R.Insert();
        Assert.IsTrue(R.Rename(5), 'Rename');
        R.Rename(6);
        R.Reset();
        R.SetRange(X, 'A');
        R.SetRange(Y, 1);
        Assert.AreEqual(2, R.Count(), 'rows with the repeated value');
    end;

    [Test]
    procedure Composite_ModifyAll()
    var
        R: Record "LT DKS Comp";
    begin
        R.DeleteAll();
        R.Init();
        R.Id := 1;
        R.X := 'A';
        R.Y := 1;
        R.Insert();
        R.Init();
        R.Id := 2;
        R.X := 'B';
        R.Y := 1;
        R.Insert();
        R.SetRange(Id, 2);
        R.ModifyAll(X, 'A');
        R.Reset();
        R.SetRange(X, 'A');
        R.SetRange(Y, 1);
        Assert.AreEqual(2, R.Count(), 'rows with the repeated value');
    end;

    [Test]
    procedure Composite_ModifyAllTrigger()
    var
        R: Record "LT DKS Comp";
    begin
        R.DeleteAll();
        R.Init();
        R.Id := 1;
        R.X := 'A';
        R.Y := 1;
        R.Insert();
        R.Init();
        R.Id := 2;
        R.X := 'B';
        R.Y := 1;
        R.Insert();
        R.SetRange(Id, 2);
        R.ModifyAll(X, 'A', true);
        R.Reset();
        R.SetRange(X, 'A');
        R.SetRange(Y, 1);
        Assert.AreEqual(2, R.Count(), 'rows with the repeated value');
    end;

    [Test]
    procedure Composite_RecordRefInsert()
    var
        R: Record "LT DKS Comp";
        Ref: RecordRef;
        Fr: FieldRef;
    begin
        R.DeleteAll();
        R.Init();
        R.Id := 1;
        R.X := 'A';
        R.Y := 1;
        R.Insert();
        Ref.Open(Database::"LT DKS Comp");
        Fr := Ref.Field(1);
        Fr.Value := 2;
        Fr := Ref.Field(2);
        Fr.Value := 'A';
        Fr := Ref.Field(3);
        Fr.Value := 1;
        Assert.IsTrue(Ref.Insert(), 'Insert');
        Fr := Ref.Field(1);
        Fr.Value := 3;
        Ref.Insert();
        Fr.Value := 4;
        Assert.IsTrue(Ref.Insert(true), 'Insert(true)');
        R.Reset();
        R.SetRange(X, 'A');
        R.SetRange(Y, 1);
        Assert.AreEqual(4, R.Count(), 'rows with the repeated value');
    end;

    [Test]
    procedure Composite_RecordRefModifyRename()
    var
        R: Record "LT DKS Comp";
        Ref: RecordRef;
        Fr: FieldRef;
    begin
        R.DeleteAll();
        R.Init();
        R.Id := 1;
        R.X := 'A';
        R.Y := 1;
        R.Insert();
        R.Init();
        R.Id := 2;
        R.X := 'B';
        R.Y := 1;
        R.Insert();
        Ref.GetTable(R);
        Fr := Ref.Field(2);
        Fr.Value := 'A';
        Assert.IsTrue(Ref.Modify(), 'Modify');
        Assert.IsTrue(Ref.Rename(5), 'Rename');
        R.Reset();
        R.SetRange(X, 'A');
        R.SetRange(Y, 1);
        Assert.AreEqual(2, R.Count(), 'rows with the repeated value');
    end;

    [Test]
    procedure Composite_PageSave()
    var
        R: Record "LT DKS Comp";
        P: TestPage "LT DKS Card";
    begin
        R.DeleteAll();
        R.Init();
        R.Id := 1;
        R.X := 'A';
        R.Y := 1;
        R.Insert();
        P.OpenNew();
        P.Id.SetValue(2);
        P.X.SetValue('A');
        P.Y.SetValue(1);
        P.OK().Invoke();
        R.Reset();
        R.SetRange(X, 'A');
        R.SetRange(Y, 1);
        Assert.AreEqual(2, R.Count(), 'rows with the repeated value');
    end;

    [Test]
    procedure AutoIncrementTable()
    var
        R: Record "LT DKS Auto";
    begin
        R.DeleteAll();
        R.Init();
        R.T := 'S';
        Assert.IsTrue(R.Insert(), 'first');
        R.Init();
        R.Id := 0;
        R.T := 'S';
        Assert.IsTrue(R.Insert(), 'repeated value');
        Assert.AreEqual(2, R.Count(), 'rows');
        Assert.IsTrue(R.Modify(), 'modify');
    end;

    [Test]
    procedure BooleanKey()
    var
        R: Record "LT DKS Bool";
    begin
        R.DeleteAll();
        R.Init();
        R.Id := 1;
        R.Bo := true;
        Assert.IsTrue(R.Insert(), 'first');
        R.Init();
        R.Id := 2;
        R.Bo := true;
        Assert.IsTrue(R.Insert(), 'repeated value');
        Assert.AreEqual(2, R.Count(), 'rows');
        Assert.IsTrue(R.Modify(), 'modify');
    end;

    [Test]
    procedure KeyProperty_SumIndexFields()
    var
        R: Record "LT DKS Props";
    begin
        R.DeleteAll();
        R.Init();
        R.Id := 1;
        R.SI := 7;
        R.MQ := 1;
        R.MS := 1;
        R.CL := 1;
        R.OB := 1;
        Assert.IsTrue(R.Insert(), 'insert 1');
        R.Init();
        R.Id := 2;
        R.SI := 7;
        R.MQ := 2;
        R.MS := 2;
        R.CL := 2;
        R.OB := 2;
        Assert.IsTrue(R.Insert(), 'insert 2');
        Assert.AreEqual(2, R.Count(), 'rows');
    end;

    [Test]
    procedure KeyProperty_MaintainSQLIndexFalse()
    var
        R: Record "LT DKS Props";
    begin
        R.DeleteAll();
        R.Init();
        R.Id := 1;
        R.SI := 1;
        R.MQ := 7;
        R.MS := 1;
        R.CL := 1;
        R.OB := 1;
        Assert.IsTrue(R.Insert(), 'insert 1');
        R.Init();
        R.Id := 2;
        R.SI := 2;
        R.MQ := 7;
        R.MS := 2;
        R.CL := 2;
        R.OB := 2;
        Assert.IsTrue(R.Insert(), 'insert 2');
        Assert.AreEqual(2, R.Count(), 'rows');
    end;

    [Test]
    procedure KeyProperty_MaintainSIFTIndexFalse()
    var
        R: Record "LT DKS Props";
    begin
        R.DeleteAll();
        R.Init();
        R.Id := 1;
        R.SI := 1;
        R.MQ := 1;
        R.MS := 7;
        R.CL := 1;
        R.OB := 1;
        Assert.IsTrue(R.Insert(), 'insert 1');
        R.Init();
        R.Id := 2;
        R.SI := 2;
        R.MQ := 2;
        R.MS := 7;
        R.CL := 2;
        R.OB := 2;
        Assert.IsTrue(R.Insert(), 'insert 2');
        Assert.AreEqual(2, R.Count(), 'rows');
    end;

    [Test]
    procedure KeyProperty_ClusteredFalse()
    var
        R: Record "LT DKS Props";
    begin
        R.DeleteAll();
        R.Init();
        R.Id := 1;
        R.SI := 1;
        R.MQ := 1;
        R.MS := 1;
        R.CL := 7;
        R.OB := 1;
        Assert.IsTrue(R.Insert(), 'insert 1');
        R.Init();
        R.Id := 2;
        R.SI := 2;
        R.MQ := 2;
        R.MS := 2;
        R.CL := 7;
        R.OB := 2;
        Assert.IsTrue(R.Insert(), 'insert 2');
        Assert.AreEqual(2, R.Count(), 'rows');
    end;

    [Test]
    procedure KeyProperty_ObsoletePending()
    var
        R: Record "LT DKS Props";
    begin
        R.DeleteAll();
        R.Init();
        R.Id := 1;
        R.SI := 1;
        R.MQ := 1;
        R.MS := 1;
        R.CL := 1;
        R.OB := 7;
        Assert.IsTrue(R.Insert(), 'insert 1');
        R.Init();
        R.Id := 2;
        R.SI := 2;
        R.MQ := 2;
        R.MS := 2;
        R.CL := 2;
        R.OB := 7;
        Assert.IsTrue(R.Insert(), 'insert 2');
        Assert.AreEqual(2, R.Count(), 'rows');
    end;

    [Test]
    procedure EnabledControl()
    var
        R: Record "LT DKS Enabled";
    begin
        R.DeleteAll();
        R.Id := 1;
        R.X := 'A';
        R.Insert();
        R.Id := 2;
        Assert.IsFalse(R.Insert(), 'Insert');
        R.X := 'B';
        R.Insert();
        R.X := 'A';
        Assert.IsFalse(R.Modify(), 'Modify');
    end;

    [Test]
    procedure TemporaryStillRefuses()
    var
        R: Record "LT DKS Comp" temporary;
    begin
        R.Id := 1;
        R.X := 'A';
        R.Y := 1;
        R.Insert();
        R.Id := 2;
        Assert.IsFalse(R.Insert(), 'Insert');
        Assert.IsFalse(R.Insert(true), 'Insert(true)');
        asserterror R.Insert();
        R.Y := 2;
        R.Insert();
        R.Y := 1;
        Assert.IsFalse(R.Modify(), 'Modify');
        Assert.IsFalse(R.Modify(true), 'Modify(true)');
        asserterror R.Rename(5);
        Assert.AreEqual(2, R.Count(), 'rows');
    end;
}
