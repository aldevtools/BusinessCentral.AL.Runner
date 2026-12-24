codeunit 50102 "FRB Write Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Lib: Codeunit "FRB Lib";
        GlobalFlag: Boolean;

    local procedure AFlag(): Boolean
    begin
        exit(false);
    end;

    local procedure WriteVar(var FR: FieldRef; var X: Boolean)
    begin
        FR.Value := X;
    end;

    local procedure WriteByValue(FR: FieldRef; X: Boolean)
    begin
        FR.Value := X;
    end;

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
    procedure Assign_True_Dec()
    var
        RR: RecordRef;
        FR: FieldRef;
        X: Boolean;
    begin
        RR.Open(Database::"FRB Row");
        X := true;
        FR := RR.Field(4);
        FR.Value := X;
        Lib.Want(Format(RR.Field(4).Value(), 0, 9), '1');
    end;

    [Test]
    procedure Validate_True_Dec()
    var
        RR: RecordRef;
        FR: FieldRef;
        X: Boolean;
    begin
        RR.Open(Database::"FRB Row");
        X := true;
        FR := RR.Field(4);
        FR.Validate(X);
        Lib.Want(Format(RR.Field(4).Value(), 0, 9), '1');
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
    procedure Assign_True_Opt()
    var
        RR: RecordRef;
        FR: FieldRef;
        X: Boolean;
    begin
        RR.Open(Database::"FRB Row");
        X := true;
        FR := RR.Field(5);
        FR.Value := X;
        Lib.Want(Format(RR.Field(5).Value(), 0, 9), '1');
    end;

    [Test]
    procedure Validate_True_Opt()
    var
        RR: RecordRef;
        FR: FieldRef;
        X: Boolean;
    begin
        RR.Open(Database::"FRB Row");
        X := true;
        FR := RR.Field(5);
        FR.Validate(X);
        Lib.Want(Format(RR.Field(5).Value(), 0, 9), '1');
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

    [Test]
    procedure Assign_Guid_AssertError()
    var
        RR: RecordRef;
        FR: FieldRef;
        X: Boolean;
    begin
        RR.Open(Database::"FRB Row");
        FR := RR.Field(6);
        asserterror FR.Value := X;
        Lib.Show(Lib.LastError());
    end;

    [Test]
    procedure Assign_Date_AssertError()
    var
        RR: RecordRef;
        FR: FieldRef;
        X: Boolean;
    begin
        RR.Open(Database::"FRB Row");
        FR := RR.Field(7);
        asserterror FR.Value := X;
        Lib.Show(Lib.LastError());
    end;

    [Test]
    procedure Validate_Guid_AssertError()
    var
        RR: RecordRef;
        FR: FieldRef;
        X: Boolean;
    begin
        RR.Open(Database::"FRB Row");
        FR := RR.Field(6);
        asserterror FR.Validate(X);
        Lib.Show(Lib.LastError());
    end;

    [Test]
    procedure Validate_Date_AssertError()
    var
        RR: RecordRef;
        FR: FieldRef;
        X: Boolean;
    begin
        RR.Open(Database::"FRB Row");
        FR := RR.Field(7);
        asserterror FR.Validate(X);
        Lib.Show(Lib.LastError());
    end;

    [Test]
    procedure Assign_Guid_AssertErrorBlock()
    var
        RR: RecordRef;
        FR: FieldRef;
        X: Boolean;
    begin
        RR.Open(Database::"FRB Row");
        FR := RR.Field(6);
        asserterror begin
            FR.Value := X;
        end;
        Lib.Show(Lib.LastError());
    end;

    [Test]
    procedure Assign_Guid_NoTrap()
    var
        RR: RecordRef;
        FR: FieldRef;
        X: Boolean;
    begin
        RR.Open(Database::"FRB Row");
        FR := RR.Field(6);
        FR.Value := X;
    end;

    [Test]
    procedure Assign_Guid_KeepsTheOldValue()
    var
        RR: RecordRef;
        FR: FieldRef;
        X: Boolean;
    begin
        RR.Open(Database::"FRB Row");
        FR := RR.Field(6);
        FR.Value := CreateGuid();
        asserterror FR.Value := X;
        Lib.Show(Format(IsNullGuid(FR.Value())));
    end;

    [Test]
    procedure Main_Literal_Assign()
    var
        RR: RecordRef;
        FR: FieldRef;
        X: Boolean;
    begin
        RR.Open(Database::"FRB Row");
        FR := RR.Field(3);
        FR.Value := false;
        Lib.Show(Format(RR.Field(3).Value(), 0, 9));
    end;

    [Test]
    procedure Main_Literal_Validate()
    var
        RR: RecordRef;
        FR: FieldRef;
        X: Boolean;
    begin
        RR.Open(Database::"FRB Row");
        FR := RR.Field(3);
        FR.Validate(false);
        Lib.Show(Format(RR.Field(3).Value(), 0, 9));
    end;

    [Test]
    procedure Main_Literal_True_Assign()
    var
        RR: RecordRef;
        FR: FieldRef;
        X: Boolean;
    begin
        RR.Open(Database::"FRB Row");
        FR := RR.Field(3);
        FR.Value := true;
        Lib.Show(Format(RR.Field(3).Value(), 0, 9));
    end;

    [Test]
    procedure Main_Literal_Guid_Assign()
    var
        RR: RecordRef;
        FR: FieldRef;
        X: Boolean;
    begin
        RR.Open(Database::"FRB Row");
        FR := RR.Field(6);
        asserterror FR.Value := false;
        Lib.Show(Lib.LastError());
    end;

    [Test]
    procedure Main_Parentheses()
    var
        RR: RecordRef;
        FR: FieldRef;
        X: Boolean;
    begin
        RR.Open(Database::"FRB Row");
        FR := RR.Field(3);
        FR.Value := (X);
        Lib.Show(Format(RR.Field(3).Value(), 0, 9));
    end;

    [Test]
    procedure Main_Expression()
    var
        RR: RecordRef;
        FR: FieldRef;
        X: Boolean;
    begin
        RR.Open(Database::"FRB Row");
        FR := RR.Field(3);
        FR.Value := not X;
        Lib.Show(Format(RR.Field(3).Value(), 0, 9));
    end;

    [Test]
    procedure Main_Global()
    var
        RR: RecordRef;
        FR: FieldRef;
        X: Boolean;
    begin
        RR.Open(Database::"FRB Row");
        FR := RR.Field(3);
        FR.Value := GlobalFlag;
        Lib.Show(Format(RR.Field(3).Value(), 0, 9));
    end;

    [Test]
    procedure Main_RecordField()
    var
        RR: RecordRef;
        FR: FieldRef;
        X: Boolean;
        R: Record "FRB Row";
    begin
        RR.Open(Database::"FRB Row");
        FR := RR.Field(3);
        FR.Value := R.Flag;
        Lib.Show(Format(RR.Field(3).Value(), 0, 9));
    end;

    [Test]
    procedure Main_FunctionResult()
    var
        RR: RecordRef;
        FR: FieldRef;
        X: Boolean;
    begin
        RR.Open(Database::"FRB Row");
        FR := RR.Field(3);
        FR.Value := AFlag();
        Lib.Show(Format(RR.Field(3).Value(), 0, 9));
    end;

    [Test]
    procedure Main_VarParameter()
    var
        RR: RecordRef;
        FR: FieldRef;
        X: Boolean;
    begin
        RR.Open(Database::"FRB Row");
        FR := RR.Field(3);
        WriteVar(FR, X);
        Lib.Show(Format(RR.Field(3).Value(), 0, 9));
    end;

    [Test]
    procedure Main_ByValueFieldRef()
    var
        RR: RecordRef;
        FR: FieldRef;
        X: Boolean;
    begin
        RR.Open(Database::"FRB Row");
        FR := RR.Field(3);
        WriteByValue(FR, X);
        Lib.Show(Format(RR.Field(3).Value(), 0, 9));
    end;

    [Test]
    procedure Main_ReceiverCall()
    var
        RR: RecordRef;
        FR: FieldRef;
        X: Boolean;
    begin
        RR.Open(Database::"FRB Row");
        RR.Field(3).Value := X;
        Lib.Show(Format(RR.Field(3).Value(), 0, 9));
    end;

    [Test]
    procedure Main_Variant_False()
    var
        RR: RecordRef;
        FR: FieldRef;
        X: Boolean;
        V: Variant;
    begin
        RR.Open(Database::"FRB Row");
        V := X;
        FR := RR.Field(3);
        FR.Value := V;
        Lib.Show(Format(RR.Field(3).Value(), 0, 9));
    end;

    [Test]
    procedure Main_Variant_Guid()
    var
        RR: RecordRef;
        FR: FieldRef;
        X: Boolean;
        V: Variant;
    begin
        RR.Open(Database::"FRB Row");
        V := X;
        FR := RR.Field(6);
        asserterror FR.Validate(V);
        Lib.Show(Lib.LastError());
    end;

    [Test]
    procedure Main_FieldRefArgument_Big()
    var
        RR: RecordRef;
        FR: FieldRef;
        X: Boolean;
    begin
        RR.Open(Database::"FRB Row");
        FR := RR.Field(2);
        FR.Value := RR.Field(16);
        Lib.Show(Format(RR.Field(2).Value(), 0, 9));
    end;

    [Test]
    procedure Main_FieldRefValueArgument()
    var
        RR: RecordRef;
        FR: FieldRef;
        X: Boolean;
    begin
        RR.Open(Database::"FRB Row");
        FR := RR.Field(2);
        FR.Value := RR.Field(16).Value();
        Lib.Show(Format(RR.Field(2).Value(), 0, 9));
    end;

    [Test]
    procedure Main_PrimaryKeyField()
    var
        RR: RecordRef;
        FR: FieldRef;
        X: Boolean;
    begin
        RR.Open(Database::"FRB Row");
        FR := RR.Field(1);
        FR.Value := X;
        Lib.Show(Format(RR.Field(1).Value(), 0, 9));
    end;

    [Test]
    procedure Main_Temporary()
    var
        RR: RecordRef;
        FR: FieldRef;
        X: Boolean;
    begin
        RR.Open(Database::"FRB Row");
        RR.Close();
        RR.Open(Database::"FRB Row", true);
        FR := RR.Field(3);
        FR.Value := X;
        Lib.Show(Format(RR.Field(3).Value(), 0, 9));
    end;

    [Test]
    procedure Main_Temporary_True()
    var
        RR: RecordRef;
        FR: FieldRef;
        X: Boolean;
    begin
        RR.Open(Database::"FRB Row");
        RR.Close();
        RR.Open(Database::"FRB Row", true);
        FR := RR.Field(3);
        X := true;
        FR.Validate(X);
        Lib.Show(Format(RR.Field(3).Value(), 0, 9));
    end;

    [Test]
    procedure Main_FlowField()
    var
        RR: RecordRef;
        FR: FieldRef;
        X: Boolean;
    begin
        RR.Open(Database::"FRB Row");
        FR := RR.Field(15);
        FR.Value := X;
        Lib.Show(Format(RR.Field(15).Value(), 0, 9));
    end;

    [Test]
    procedure Main_Danish_Guid()
    var
        RR: RecordRef;
        FR: FieldRef;
        X: Boolean;
    begin
        RR.Open(Database::"FRB Row");
        GlobalLanguage(1030);
        FR := RR.Field(6);
        asserterror FR.Value := X;
        Lib.Show(Lib.LastError());
    end;

    [Test]
    procedure Main_Enum()
    var
        RR: RecordRef;
        FR: FieldRef;
        X: Boolean;
    begin
        RR.Open(Database::"FRB Row");
        FR := RR.Field(11);
        FR.Value := X;
        Lib.Show(Format(RR.Field(11).Value(), 0, 9));
    end;

    [Test]
    procedure Main_Duration()
    var
        RR: RecordRef;
        FR: FieldRef;
        X: Boolean;
    begin
        RR.Open(Database::"FRB Row");
        FR := RR.Field(10);
        FR.Value := X;
        Lib.Show(Format(RR.Field(10).Value(), 0, 9));
    end;

    [Test]
    procedure Main_CaptionedOption()
    var
        RR: RecordRef;
        FR: FieldRef;
        X: Boolean;
    begin
        RR.Open(Database::"FRB Row");
        FR := RR.Field(12);
        FR.Value := X;
        Lib.Show(Format(RR.Field(12).Value(), 0, 9));
    end;

    [Test]
    procedure Main_BlankMember()
    var
        RR: RecordRef;
        FR: FieldRef;
        X: Boolean;
    begin
        RR.Open(Database::"FRB Row");
        FR := RR.Field(13);
        FR.Value := X;
        Lib.Show(Format(RR.Field(13).Value(), 0, 9));
    end;

    [Test]
    procedure Main_OneMember_True()
    var
        RR: RecordRef;
        FR: FieldRef;
        X: Boolean;
    begin
        RR.Open(Database::"FRB Row");
        X := true;
        FR := RR.Field(14);
        FR.Value := X;
        Lib.Show(Format(RR.Field(14).Value(), 0, 9));
    end;

    [Test]
    procedure Main_Time_False()
    var
        RR: RecordRef;
        FR: FieldRef;
        X: Boolean;
    begin
        RR.Open(Database::"FRB Row");
        FR := RR.Field(8);
        asserterror FR.Value := X;
        Lib.Show(Lib.LastError());
    end;

    [Test]
    procedure Main_BooleanField()
    var
        RR: RecordRef;
        FR: FieldRef;
        X: Boolean;
    begin
        RR.Open(Database::"FRB Row");
        RR.Field(3).Value := 1;
        X := true;
        FR := RR.Field(16);
        FR.Value := X;
        Lib.Show(Format(RR.Field(16).Value(), 0, 9));
    end;

    [Test]
    procedure Main_RecordValidate_Variant()
    var
        RR: RecordRef;
        FR: FieldRef;
        X: Boolean;
        V: Variant;
        R: Record "FRB Row";
    begin
        RR.Open(Database::"FRB Row");
        V := X;
        R.Validate(Int, V);
        Lib.Show(Format(R.Int));
    end;

    [Test]
    procedure Main_IntegerIntoGuid()
    var
        RR: RecordRef;
        FR: FieldRef;
        X: Boolean;
        I: Integer;
    begin
        RR.Open(Database::"FRB Row");
        FR := RR.Field(6);
        I := 5;
        asserterror FR.Value := I;
        Lib.Show(Lib.LastError());
    end;
}
