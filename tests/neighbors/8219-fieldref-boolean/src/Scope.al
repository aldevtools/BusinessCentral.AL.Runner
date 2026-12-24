// Fields, records and tables no cell measures: a field of a table extension of this app and of another app's table, a record
// of another company, a platform table, and an Option with digits as members. Main's result stays.
codeunit 50107 "FRB Main Scope Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Lib: Codeunit "FRB Lib";

    [Test]
    procedure Main_Assign_OwnExtensionField()
    var
        RR: RecordRef;
        FR: FieldRef;
        X: Boolean;
    begin
        RR.Open(Database::"FRB Row");
        FR := RR.Field(50190);
        X := true;
        FR.Value := X;
        Lib.Show(Format(FR.Value(), 0, 9));
    end;

    [Test]
    procedure Main_Validate_OwnExtensionField()
    var
        RR: RecordRef;
        FR: FieldRef;
        X: Boolean;
    begin
        RR.Open(Database::"FRB Row");
        FR := RR.Field(50190);
        X := true;
        FR.Validate(X);
        Lib.Show(Format(FR.Value(), 0, 9));
    end;

    [Test]
    procedure Main_Assign_OwnExtensionGuid()
    var
        RR: RecordRef;
        FR: FieldRef;
        X: Boolean;
    begin
        RR.Open(Database::"FRB Row");
        FR := RR.Field(50191);
        X := true;
        FR.Value := X;
        Lib.Show(Format(FR.Value(), 0, 9));
    end;

    [Test]
    procedure Main_Validate_OwnExtensionGuid()
    var
        RR: RecordRef;
        FR: FieldRef;
        X: Boolean;
    begin
        RR.Open(Database::"FRB Row");
        FR := RR.Field(50191);
        X := true;
        FR.Validate(X);
        Lib.Show(Format(FR.Value(), 0, 9));
    end;

    [Test]
    procedure Main_Assign_OtherAppExtensionField()
    var
        RR: RecordRef;
        FR: FieldRef;
        X: Boolean;
    begin
        RR.Open(Database::"FRB Dep Row");
        FR := RR.Field(50190);
        X := true;
        FR.Value := X;
        Lib.Show(Format(FR.Value(), 0, 9));
    end;

    [Test]
    procedure Main_Validate_OtherAppExtensionField()
    var
        RR: RecordRef;
        FR: FieldRef;
        X: Boolean;
    begin
        RR.Open(Database::"FRB Dep Row");
        FR := RR.Field(50190);
        X := true;
        FR.Validate(X);
        Lib.Show(Format(FR.Value(), 0, 9));
    end;

    [Test]
    procedure Main_Assign_OtherCompany()
    var
        RR: RecordRef;
        FR: FieldRef;
        X: Boolean;
    begin
        RR.Open(Database::"FRB Row");
        RR.ChangeCompany('FRB Other Co');
        FR := RR.Field(3);
        X := true;
        FR.Value := X;
        Lib.Show(Format(FR.Value(), 0, 9));
    end;

    [Test]
    procedure Main_Validate_OtherCompany()
    var
        RR: RecordRef;
        FR: FieldRef;
        X: Boolean;
    begin
        RR.Open(Database::"FRB Row");
        RR.ChangeCompany('FRB Other Co');
        FR := RR.Field(3);
        X := true;
        FR.Validate(X);
        Lib.Show(Format(FR.Value(), 0, 9));
    end;

    [Test]
    procedure Main_Assign_DigitMembers()
    var
        RR: RecordRef;
        FR: FieldRef;
        X: Boolean;
    begin
        RR.Open(Database::"FRB Row");
        FR := RR.Field(25);
        X := true;
        FR.Value := X;
        Lib.Show(Format(FR.Value(), 0, 9));
    end;

    [Test]
    procedure Main_Validate_DigitMembers()
    var
        RR: RecordRef;
        FR: FieldRef;
        X: Boolean;
    begin
        RR.Open(Database::"FRB Row");
        FR := RR.Field(25);
        X := true;
        FR.Validate(X);
        Lib.Show(Format(FR.Value(), 0, 9));
    end;

    [Test]
    procedure Main_Range_OwnExtensionField()
    var
        RR: RecordRef;
        FR: FieldRef;
        X: Boolean;
    begin
        RR.Open(Database::"FRB Row");
        FR := RR.Field(50190);
        X := true;
        FR.SetRange(X);
        Lib.Show(FR.GetFilter());
    end;

    [Test]
    procedure Main_Filter_OwnExtensionField()
    var
        RR: RecordRef;
        FR: FieldRef;
        X: Boolean;
    begin
        RR.Open(Database::"FRB Row");
        FR := RR.Field(50190);
        X := true;
        FR.SetFilter('%1', X);
        Lib.Show(FR.GetFilter());
    end;

    [Test]
    procedure Main_Range_OwnExtensionGuid()
    var
        RR: RecordRef;
        FR: FieldRef;
        X: Boolean;
    begin
        RR.Open(Database::"FRB Row");
        FR := RR.Field(50191);
        X := true;
        FR.SetRange(X);
        Lib.Show(FR.GetFilter());
    end;

    [Test]
    procedure Main_Filter_OwnExtensionGuid()
    var
        RR: RecordRef;
        FR: FieldRef;
        X: Boolean;
    begin
        RR.Open(Database::"FRB Row");
        FR := RR.Field(50191);
        X := true;
        FR.SetFilter('%1', X);
        Lib.Show(FR.GetFilter());
    end;

    [Test]
    procedure Main_Range_OtherAppExtensionField()
    var
        RR: RecordRef;
        FR: FieldRef;
        X: Boolean;
    begin
        RR.Open(Database::"FRB Dep Row");
        FR := RR.Field(50190);
        X := true;
        FR.SetRange(X);
        Lib.Show(FR.GetFilter());
    end;

    [Test]
    procedure Main_Filter_OtherAppExtensionField()
    var
        RR: RecordRef;
        FR: FieldRef;
        X: Boolean;
    begin
        RR.Open(Database::"FRB Dep Row");
        FR := RR.Field(50190);
        X := true;
        FR.SetFilter('%1', X);
        Lib.Show(FR.GetFilter());
    end;

    [Test]
    procedure Main_Range_OtherCompany()
    var
        RR: RecordRef;
        FR: FieldRef;
        X: Boolean;
    begin
        RR.Open(Database::"FRB Row");
        RR.ChangeCompany('FRB Other Co');
        FR := RR.Field(3);
        X := true;
        FR.SetRange(X);
        Lib.Show(FR.GetFilter());
    end;

    [Test]
    procedure Main_Filter_OtherCompany()
    var
        RR: RecordRef;
        FR: FieldRef;
        X: Boolean;
    begin
        RR.Open(Database::"FRB Row");
        RR.ChangeCompany('FRB Other Co');
        FR := RR.Field(3);
        X := true;
        FR.SetFilter('%1', X);
        Lib.Show(FR.GetFilter());
    end;

    [Test]
    procedure Main_Range_PlatformTable()
    var
        RR: RecordRef;
        FR: FieldRef;
        X: Boolean;
    begin
        RR.Open(Database::Date);
        FR := RR.Field(4);
        X := true;
        FR.SetRange(X);
        Lib.Show(FR.GetFilter());
    end;

    [Test]
    procedure Main_Filter_PlatformTable()
    var
        RR: RecordRef;
        FR: FieldRef;
        X: Boolean;
    begin
        RR.Open(Database::Date);
        FR := RR.Field(4);
        X := true;
        FR.SetFilter('%1', X);
        Lib.Show(FR.GetFilter());
    end;

    [Test]
    procedure Main_Range_DigitMembers()
    var
        RR: RecordRef;
        FR: FieldRef;
        X: Boolean;
    begin
        RR.Open(Database::"FRB Row");
        FR := RR.Field(25);
        X := true;
        FR.SetRange(X);
        Lib.Show(FR.GetFilter());
    end;

    [Test]
    procedure Main_Filter_DigitMembers()
    var
        RR: RecordRef;
        FR: FieldRef;
        X: Boolean;
    begin
        RR.Open(Database::"FRB Row");
        FR := RR.Field(25);
        X := true;
        FR.SetFilter('%1', X);
        Lib.Show(FR.GetFilter());
    end;
}
