codeunit 50101 "FRB Filter Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Lib: Codeunit "FRB Lib";
        GlobalFlag: Boolean;

    [Test]
    procedure Range_LiteralFalse_Big()
    var
        RR: RecordRef;
        FR: FieldRef;
        X: Boolean;
    begin
        RR.Open(Database::"FRB Row");
        FR := RR.Field(2);
        FR.SetRange(false);
        Lib.Want(FR.GetFilter(), '0');
    end;

    [Test]
    procedure Filter_LiteralFalse_Big()
    var
        RR: RecordRef;
        FR: FieldRef;
        X: Boolean;
    begin
        RR.Open(Database::"FRB Row");
        FR := RR.Field(2);
        FR.SetFilter('%1', false);
        Lib.Want(FR.GetFilter(), '0');
    end;

    [Test]
    procedure Range_LiteralTrue_Int()
    var
        RR: RecordRef;
        FR: FieldRef;
        X: Boolean;
    begin
        RR.Open(Database::"FRB Row");
        FR := RR.Field(3);
        FR.SetRange(true);
        Lib.Want(FR.GetFilter(), '1');
    end;

    [Test]
    procedure Filter_LiteralTrue_Int()
    var
        RR: RecordRef;
        FR: FieldRef;
        X: Boolean;
    begin
        RR.Open(Database::"FRB Row");
        FR := RR.Field(3);
        FR.SetFilter('%1', true);
        Lib.Want(FR.GetFilter(), '1');
    end;

    [Test]
    procedure Range_LiteralFalse_Dec()
    var
        RR: RecordRef;
        FR: FieldRef;
        X: Boolean;
    begin
        RR.Open(Database::"FRB Row");
        FR := RR.Field(4);
        FR.SetRange(false);
        Lib.Want(FR.GetFilter(), '0');
    end;

    [Test]
    procedure Filter_LiteralFalse_Dec()
    var
        RR: RecordRef;
        FR: FieldRef;
        X: Boolean;
    begin
        RR.Open(Database::"FRB Row");
        FR := RR.Field(4);
        FR.SetFilter('%1', false);
        Lib.Want(FR.GetFilter(), '0');
    end;

    [Test]
    procedure Range_LiteralTrue_Opt()
    var
        RR: RecordRef;
        FR: FieldRef;
        X: Boolean;
    begin
        RR.Open(Database::"FRB Row");
        FR := RR.Field(5);
        FR.SetRange(true);
        Lib.Want(FR.GetFilter(), 'B');
    end;

    [Test]
    procedure Filter_LiteralTrue_Opt()
    var
        RR: RecordRef;
        FR: FieldRef;
        X: Boolean;
    begin
        RR.Open(Database::"FRB Row");
        FR := RR.Field(5);
        FR.SetFilter('%1', true);
        Lib.Want(FR.GetFilter(), 'B');
    end;

    [Test]
    procedure Range_False_FindsTheRow()
    var
        RR: RecordRef;
        FR: FieldRef;
        X: Boolean;
    begin
        RR.Open(Database::"FRB Row");
        Lib.Rows();
        RR.Field(3).SetRange(X);
        Lib.Want(Format(RR.Count()), '1');
        RR.FindFirst();
        Lib.Want(Format(RR.Field(1).Value()), '0');
    end;

    [Test]
    procedure Range_True_Opt_FindsTheRow()
    var
        RR: RecordRef;
        FR: FieldRef;
        X: Boolean;
    begin
        RR.Open(Database::"FRB Row");
        Lib.Rows();
        RR.Field(5).SetRange(true);
        RR.FindFirst();
        Lib.Want(Format(RR.Field(1).Value()), '1');
    end;

    [Test]
    procedure Range_PrimaryKeyField()
    var
        RR: RecordRef;
        FR: FieldRef;
        X: Boolean;
    begin
        RR.Open(Database::"FRB Row");
        RR.Field(1).SetRange(X);
        Lib.Want(RR.GetFilters(), 'Id: 0');
    end;

    [Test]
    procedure Range_SecondaryKeyField()
    var
        RR: RecordRef;
        FR: FieldRef;
        X: Boolean;
    begin
        RR.Open(Database::"FRB Row");
        RR.Field(17).SetRange(X);
        Lib.Want(RR.GetFilters(), 'SecondKey: 0');
    end;

    [Test]
    procedure Range_ReplacesAFilter()
    var
        RR: RecordRef;
        FR: FieldRef;
        X: Boolean;
    begin
        RR.Open(Database::"FRB Row");
        FR := RR.Field(3);
        FR.SetRange(1, 5);
        FR.SetRange(X);
        Lib.Want(FR.GetFilter(), '0');
    end;

    [Test]
    procedure Range_RecordFieldValue()
    var
        RR: RecordRef;
        FR: FieldRef;
        X: Boolean;
        R: Record "FRB Row";
    begin
        RR.Open(Database::"FRB Row");
        RR.Field(2).SetRange(R.Flag);
        Lib.Want(RR.Field(2).GetFilter(), '0');
    end;

    [Test]
    procedure Range_RecordRefOfARecord()
    var
        RR: RecordRef;
        FR: FieldRef;
        X: Boolean;
        R: Record "FRB Row";
    begin
        RR.Open(Database::"FRB Row");
        RR.Close();
        RR.GetTable(R);
        RR.Field(2).SetRange(X);
        Lib.Want(RR.Field(2).GetFilter(), '0');
    end;

    [Test]
    procedure Range_Guid_AssertError()
    var
        RR: RecordRef;
        FR: FieldRef;
        X: Boolean;
    begin
        RR.Open(Database::"FRB Row");
        FR := RR.Field(6);
        asserterror FR.SetRange(X);
        Lib.Show(Lib.LastError());
    end;

    [Test]
    procedure Range_Guid_NoTrap()
    var
        RR: RecordRef;
        FR: FieldRef;
        X: Boolean;
    begin
        RR.Open(Database::"FRB Row");
        RR.Field(6).SetRange(true);
    end;

    [Test]
    procedure Range_Date_AssertError()
    var
        RR: RecordRef;
        FR: FieldRef;
        X: Boolean;
    begin
        RR.Open(Database::"FRB Row");
        FR := RR.Field(7);
        asserterror FR.SetRange(X);
        Lib.Show(Lib.LastError());
    end;

    [Test]
    procedure Range_Global()
    var
        RR: RecordRef;
        FR: FieldRef;
        X: Boolean;
    begin
        RR.Open(Database::"FRB Row");
        FR := RR.Field(3);
        FR.SetRange(GlobalFlag);
        Lib.Want(FR.GetFilter(), '0');
    end;

    [Test]
    procedure Filter_Global()
    var
        RR: RecordRef;
        FR: FieldRef;
        X: Boolean;
    begin
        RR.Open(Database::"FRB Row");
        FR := RR.Field(3);
        FR.SetFilter('%1', GlobalFlag);
        Lib.Want(FR.GetFilter(), '0');
    end;

    [Test]
    procedure Range_FunctionResult()
    var
        RR: RecordRef;
        FR: FieldRef;
        X: Boolean;
    begin
        RR.Open(Database::"FRB Row");
        FR := RR.Field(3);
        FR.SetRange(Flag());
        Lib.Want(FR.GetFilter(), '0');
    end;

    [Test]
    procedure Filter_FunctionResult()
    var
        RR: RecordRef;
        FR: FieldRef;
        X: Boolean;
    begin
        RR.Open(Database::"FRB Row");
        FR := RR.Field(3);
        FR.SetFilter('%1', Flag());
        Lib.Want(FR.GetFilter(), '0');
    end;

    [Test]
    procedure Range_ArrayElement()
    var
        RR: RecordRef;
        FR: FieldRef;
        X: Boolean;
        Flags: array[2] of Boolean;
    begin
        RR.Open(Database::"FRB Row");
        FR := RR.Field(3);
        FR.SetRange(Flags[1]);
        Lib.Want(FR.GetFilter(), '0');
    end;

    [Test]
    procedure Filter_ArrayElement()
    var
        RR: RecordRef;
        FR: FieldRef;
        X: Boolean;
        Flags: array[2] of Boolean;
    begin
        RR.Open(Database::"FRB Row");
        FR := RR.Field(3);
        FR.SetFilter('%1', Flags[1]);
        Lib.Want(FR.GetFilter(), '0');
    end;

    [Test]
    procedure Range_Expression()
    var
        RR: RecordRef;
        FR: FieldRef;
        X: Boolean;
    begin
        RR.Open(Database::"FRB Row");
        FR := RR.Field(3);
        FR.SetRange(not X);
        Lib.Want(FR.GetFilter(), '1');
    end;

    [Test]
    procedure Filter_Expression()
    var
        RR: RecordRef;
        FR: FieldRef;
        X: Boolean;
    begin
        RR.Open(Database::"FRB Row");
        FR := RR.Field(3);
        FR.SetFilter('%1', not X);
        Lib.Want(FR.GetFilter(), '1');
    end;

    [Test]
    procedure Range_Parentheses()
    var
        RR: RecordRef;
        FR: FieldRef;
        X: Boolean;
    begin
        RR.Open(Database::"FRB Row");
        FR := RR.Field(3);
        FR.SetRange((X));
        Lib.Want(FR.GetFilter(), '0');
    end;

    [Test]
    procedure Filter_Parentheses()
    var
        RR: RecordRef;
        FR: FieldRef;
        X: Boolean;
    begin
        RR.Open(Database::"FRB Row");
        FR := RR.Field(3);
        FR.SetFilter('%1', (X));
        Lib.Want(FR.GetFilter(), '0');
    end;

    [Test]
    procedure Filter_RecordFieldValue()
    var
        RR: RecordRef;
        FR: FieldRef;
        X: Boolean;
        R: Record "FRB Row";
    begin
        RR.Open(Database::"FRB Row");
        FR := RR.Field(3);
        FR.SetFilter('%1', R.Flag);
        Lib.Want(FR.GetFilter(), '0');
    end;

    local procedure Flag(): Boolean
    begin
        exit(false);
    end;
}
