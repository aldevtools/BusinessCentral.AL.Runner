codeunit 50102 "FRB Write Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Lib: Codeunit "FRB Lib";

    [Test]
    procedure Assign_False_Big()
    var
        RR: RecordRef;
        FR: FieldRef;
        X: Boolean;
    begin
        RR.Open(Database::"FRB Row");
        X := false;
        FR := RR.Field(2);
        FR.Value := X;
        Lib.Want(Format(RR.Field(2).Value(), 0, 9), '0');
    end;

    [Test]
    procedure Validate_False_Big()
    var
        RR: RecordRef;
        FR: FieldRef;
        X: Boolean;
    begin
        RR.Open(Database::"FRB Row");
        X := false;
        FR := RR.Field(2);
        FR.Validate(X);
        Lib.Want(Format(RR.Field(2).Value(), 0, 9), '0');
    end;

    [Test]
    procedure Assign_False_Int()
    var
        RR: RecordRef;
        FR: FieldRef;
        X: Boolean;
    begin
        RR.Open(Database::"FRB Row");
        X := false;
        FR := RR.Field(3);
        FR.Value := X;
        Lib.Want(Format(RR.Field(3).Value(), 0, 9), '0');
    end;

    [Test]
    procedure Validate_False_Int()
    var
        RR: RecordRef;
        FR: FieldRef;
        X: Boolean;
    begin
        RR.Open(Database::"FRB Row");
        X := false;
        FR := RR.Field(3);
        FR.Validate(X);
        Lib.Want(Format(RR.Field(3).Value(), 0, 9), '0');
    end;

    [Test]
    procedure Assign_False_Dec()
    var
        RR: RecordRef;
        FR: FieldRef;
        X: Boolean;
    begin
        RR.Open(Database::"FRB Row");
        X := false;
        FR := RR.Field(4);
        FR.Value := X;
        Lib.Want(Format(RR.Field(4).Value(), 0, 9), '0');
    end;

    [Test]
    procedure Validate_False_Dec()
    var
        RR: RecordRef;
        FR: FieldRef;
        X: Boolean;
    begin
        RR.Open(Database::"FRB Row");
        X := false;
        FR := RR.Field(4);
        FR.Validate(X);
        Lib.Want(Format(RR.Field(4).Value(), 0, 9), '0');
    end;

    [Test]
    procedure Assign_False_Opt()
    var
        RR: RecordRef;
        FR: FieldRef;
        X: Boolean;
    begin
        RR.Open(Database::"FRB Row");
        X := false;
        FR := RR.Field(5);
        FR.Value := X;
        Lib.Want(Format(RR.Field(5).Value(), 0, 9), '0');
    end;

    [Test]
    procedure Validate_False_Opt()
    var
        RR: RecordRef;
        FR: FieldRef;
        X: Boolean;
    begin
        RR.Open(Database::"FRB Row");
        X := false;
        FR := RR.Field(5);
        FR.Validate(X);
        Lib.Want(Format(RR.Field(5).Value(), 0, 9), '0');
    end;

    [Test]
    procedure ValueCall_False_Int()
    var
        RR: RecordRef;
        FR: FieldRef;
        X: Boolean;
    begin
        RR.Open(Database::"FRB Row");
        FR := RR.Field(3);
        FR.Value(X);
        Lib.Want(Format(RR.Field(3).Value(), 0, 9), '0');
    end;

    [Test]
    procedure ValidateAssign_False_Int()
    var
        RR: RecordRef;
        FR: FieldRef;
        X: Boolean;
    begin
        RR.Open(Database::"FRB Row");
        FR := RR.Field(3);
        FR.Validate := X;
        Lib.Want(Format(RR.Field(3).Value(), 0, 9), '0');
    end;

    [Test]
    procedure Assign_OverAValue()
    var
        RR: RecordRef;
        FR: FieldRef;
        X: Boolean;
    begin
        RR.Open(Database::"FRB Row");
        FR := RR.Field(3);
        FR.Value := 7;
        FR.Value := X;
        Lib.Want(Format(RR.Field(3).Value(), 0, 9), '0');
    end;

    [Test]
    procedure Validate_RunsOnValidate()
    var
        RR: RecordRef;
        FR: FieldRef;
        X: Boolean;
    begin
        RR.Open(Database::"FRB Row");
        FR := RR.Field(19);
        FR.Validate(X);
        Lib.Want(Format(RR.Field(4).Value(), 0, 9), '10');
    end;

    [Test]
    procedure Assign_SecondaryKeyField()
    var
        RR: RecordRef;
        FR: FieldRef;
        X: Boolean;
    begin
        RR.Open(Database::"FRB Row");
        FR := RR.Field(17);
        FR.Value := X;
        Lib.Want(Format(RR.Field(17).Value(), 0, 9), '0');
    end;
}
