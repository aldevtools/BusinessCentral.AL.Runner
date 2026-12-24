// The Option shapes that are served, the used TryFunction and the content after an error. The shapes main runs come first.
codeunit 50105 "FRB Shape Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Lib: Codeunit "FRB Lib";

    local procedure EarlierGuid(): Guid
    var
        G: Guid;
    begin
        Evaluate(G, '{11111111-2222-3333-4444-555555555555}');
        exit(G);
    end;

    [TryFunction]
    local procedure TryRange(var FR: FieldRef; X: Boolean)
    begin
        FR.SetRange(X);
    end;

    [TryFunction]
    local procedure TryFilter(var FR: FieldRef; X: Boolean)
    begin
        FR.SetFilter('%1', X);
    end;

    [TryFunction]
    local procedure TryAssign(var FR: FieldRef; X: Boolean)
    begin
        FR.Value := X;
    end;

    [TryFunction]
    local procedure TryValidate(var FR: FieldRef; X: Boolean)
    begin
        FR.Validate(X);
    end;

    [Test]
    procedure Assign_True_TwoMembers()
    var
        RR: RecordRef;
        FR: FieldRef;
        X: Boolean;
    begin
        RR.Open(Database::"FRB Row");
        X := true;
        FR := RR.Field(20);
        FR.Value := X;
        Lib.Want(Format(FR.Value(), 0, 9), '1');
    end;

    [Test]
    procedure Validate_True_TwoMembers()
    var
        RR: RecordRef;
        FR: FieldRef;
        X: Boolean;
    begin
        RR.Open(Database::"FRB Row");
        X := true;
        FR := RR.Field(20);
        FR.Validate(X);
        Lib.Want(Format(FR.Value(), 0, 9), '1');
    end;

    [Test]
    procedure Assign_True_SixMembers()
    var
        RR: RecordRef;
        FR: FieldRef;
        X: Boolean;
    begin
        RR.Open(Database::"FRB Row");
        X := true;
        FR := RR.Field(21);
        FR.Value := X;
        Lib.Want(Format(FR.Value(), 0, 9), '1');
    end;

    [Test]
    procedure Validate_True_SixMembers()
    var
        RR: RecordRef;
        FR: FieldRef;
        X: Boolean;
    begin
        RR.Open(Database::"FRB Row");
        X := true;
        FR := RR.Field(21);
        FR.Validate(X);
        Lib.Want(Format(FR.Value(), 0, 9), '1');
    end;

    [Test]
    procedure Assign_True_BlankFirst()
    var
        RR: RecordRef;
        FR: FieldRef;
        X: Boolean;
    begin
        RR.Open(Database::"FRB Row");
        X := true;
        FR := RR.Field(13);
        FR.Value := X;
        Lib.Want(Format(FR.Value(), 0, 9), '1');
    end;

    [Test]
    procedure Validate_True_BlankFirst()
    var
        RR: RecordRef;
        FR: FieldRef;
        X: Boolean;
    begin
        RR.Open(Database::"FRB Row");
        X := true;
        FR := RR.Field(13);
        FR.Validate(X);
        Lib.Want(Format(FR.Value(), 0, 9), '1');
    end;

    [Test]
    procedure Assign_True_BlankLast()
    var
        RR: RecordRef;
        FR: FieldRef;
        X: Boolean;
    begin
        RR.Open(Database::"FRB Row");
        X := true;
        FR := RR.Field(23);
        FR.Value := X;
        Lib.Want(Format(FR.Value(), 0, 9), '1');
    end;

    [Test]
    procedure Validate_True_BlankLast()
    var
        RR: RecordRef;
        FR: FieldRef;
        X: Boolean;
    begin
        RR.Open(Database::"FRB Row");
        X := true;
        FR := RR.Field(23);
        FR.Validate(X);
        Lib.Want(Format(FR.Value(), 0, 9), '1');
    end;

    [Test]
    procedure Assign_Guid_UsedTry()
    var
        RR: RecordRef;
        FR: FieldRef;
        X: Boolean;
    begin
        RR.Open(Database::"FRB Row");
        FR := RR.Field(6);
        if TryAssign(FR, X) then
            Error('no error');
        Lib.Show(Lib.LastError());
    end;

    [Test]
    procedure Assign_Guid_UsedTry_EarlierValue()
    var
        RR: RecordRef;
        FR: FieldRef;
        X: Boolean;
    begin
        RR.Open(Database::"FRB Row");
        FR := RR.Field(6);
        FR.Value := EarlierGuid();
        if TryAssign(FR, X) then
            Error('no error');
        Lib.Want(Format(FR.Value()), Format(EarlierGuid()));
    end;

    [Test]
    procedure Validate_Guid_UsedTry()
    var
        RR: RecordRef;
        FR: FieldRef;
        X: Boolean;
    begin
        RR.Open(Database::"FRB Row");
        FR := RR.Field(6);
        if TryValidate(FR, X) then
            Error('no error');
        Lib.Show(Lib.LastError());
    end;

    [Test]
    procedure Validate_Guid_UsedTry_EarlierValue()
    var
        RR: RecordRef;
        FR: FieldRef;
        X: Boolean;
    begin
        RR.Open(Database::"FRB Row");
        FR := RR.Field(6);
        FR.Value := EarlierGuid();
        if TryValidate(FR, X) then
            Error('no error');
        Lib.Want(Format(FR.Value()), Format(EarlierGuid()));
    end;

    [Test]
    procedure Range_False_OneMember()
    var
        RR: RecordRef;
        FR: FieldRef;
        X: Boolean;
    begin
        RR.Open(Database::"FRB Row");
        FR := RR.Field(14);
        FR.SetRange(X);
        Lib.Want(FR.GetFilter(), 'A');
    end;

    [Test]
    procedure Filter_False_OneMember()
    var
        RR: RecordRef;
        FR: FieldRef;
        X: Boolean;
    begin
        RR.Open(Database::"FRB Row");
        FR := RR.Field(14);
        FR.SetFilter('%1', X);
        Lib.Want(FR.GetFilter(), 'A');
    end;

    [Test]
    procedure Range_False_TwoMembers()
    var
        RR: RecordRef;
        FR: FieldRef;
        X: Boolean;
    begin
        RR.Open(Database::"FRB Row");
        FR := RR.Field(20);
        FR.SetRange(X);
        Lib.Want(FR.GetFilter(), 'A');
    end;

    [Test]
    procedure Filter_False_TwoMembers()
    var
        RR: RecordRef;
        FR: FieldRef;
        X: Boolean;
    begin
        RR.Open(Database::"FRB Row");
        FR := RR.Field(20);
        FR.SetFilter('%1', X);
        Lib.Want(FR.GetFilter(), 'A');
    end;

    [Test]
    procedure Range_True_TwoMembers()
    var
        RR: RecordRef;
        FR: FieldRef;
        X: Boolean;
    begin
        RR.Open(Database::"FRB Row");
        X := true;
        FR := RR.Field(20);
        FR.SetRange(X);
        Lib.Want(FR.GetFilter(), 'B');
    end;

    [Test]
    procedure Filter_True_TwoMembers()
    var
        RR: RecordRef;
        FR: FieldRef;
        X: Boolean;
    begin
        RR.Open(Database::"FRB Row");
        X := true;
        FR := RR.Field(20);
        FR.SetFilter('%1', X);
        Lib.Want(FR.GetFilter(), 'B');
    end;

    [Test]
    procedure Range_False_SixMembers()
    var
        RR: RecordRef;
        FR: FieldRef;
        X: Boolean;
    begin
        RR.Open(Database::"FRB Row");
        FR := RR.Field(21);
        FR.SetRange(X);
        Lib.Want(FR.GetFilter(), 'A');
    end;

    [Test]
    procedure Filter_False_SixMembers()
    var
        RR: RecordRef;
        FR: FieldRef;
        X: Boolean;
    begin
        RR.Open(Database::"FRB Row");
        FR := RR.Field(21);
        FR.SetFilter('%1', X);
        Lib.Want(FR.GetFilter(), 'A');
    end;

    [Test]
    procedure Range_True_SixMembers()
    var
        RR: RecordRef;
        FR: FieldRef;
        X: Boolean;
    begin
        RR.Open(Database::"FRB Row");
        X := true;
        FR := RR.Field(21);
        FR.SetRange(X);
        Lib.Want(FR.GetFilter(), 'B');
    end;

    [Test]
    procedure Filter_True_SixMembers()
    var
        RR: RecordRef;
        FR: FieldRef;
        X: Boolean;
    begin
        RR.Open(Database::"FRB Row");
        X := true;
        FR := RR.Field(21);
        FR.SetFilter('%1', X);
        Lib.Want(FR.GetFilter(), 'B');
    end;

    [Test]
    procedure Range_True_BlankFirst()
    var
        RR: RecordRef;
        FR: FieldRef;
        X: Boolean;
    begin
        RR.Open(Database::"FRB Row");
        X := true;
        FR := RR.Field(13);
        FR.SetRange(X);
        Lib.Want(FR.GetFilter(), 'B');
    end;

    [Test]
    procedure Filter_True_BlankFirst()
    var
        RR: RecordRef;
        FR: FieldRef;
        X: Boolean;
    begin
        RR.Open(Database::"FRB Row");
        X := true;
        FR := RR.Field(13);
        FR.SetFilter('%1', X);
        Lib.Want(FR.GetFilter(), 'B');
    end;

    [Test]
    procedure Range_False_BlankSecond()
    var
        RR: RecordRef;
        FR: FieldRef;
        X: Boolean;
    begin
        RR.Open(Database::"FRB Row");
        FR := RR.Field(22);
        FR.SetRange(X);
        Lib.Want(FR.GetFilter(), 'A');
    end;

    [Test]
    procedure Filter_False_BlankSecond()
    var
        RR: RecordRef;
        FR: FieldRef;
        X: Boolean;
    begin
        RR.Open(Database::"FRB Row");
        FR := RR.Field(22);
        FR.SetFilter('%1', X);
        Lib.Want(FR.GetFilter(), 'A');
    end;

    [Test]
    procedure Range_False_BlankLast()
    var
        RR: RecordRef;
        FR: FieldRef;
        X: Boolean;
    begin
        RR.Open(Database::"FRB Row");
        FR := RR.Field(23);
        FR.SetRange(X);
        Lib.Want(FR.GetFilter(), 'A');
    end;

    [Test]
    procedure Filter_False_BlankLast()
    var
        RR: RecordRef;
        FR: FieldRef;
        X: Boolean;
    begin
        RR.Open(Database::"FRB Row");
        FR := RR.Field(23);
        FR.SetFilter('%1', X);
        Lib.Want(FR.GetFilter(), 'A');
    end;

    [Test]
    procedure Range_True_BlankLast()
    var
        RR: RecordRef;
        FR: FieldRef;
        X: Boolean;
    begin
        RR.Open(Database::"FRB Row");
        X := true;
        FR := RR.Field(23);
        FR.SetRange(X);
        Lib.Want(FR.GetFilter(), 'B');
    end;

    [Test]
    procedure Filter_True_BlankLast()
    var
        RR: RecordRef;
        FR: FieldRef;
        X: Boolean;
    begin
        RR.Open(Database::"FRB Row");
        X := true;
        FR := RR.Field(23);
        FR.SetFilter('%1', X);
        Lib.Want(FR.GetFilter(), 'B');
    end;

    [Test]
    procedure Assign_False_OneMember()
    var
        RR: RecordRef;
        FR: FieldRef;
        X: Boolean;
    begin
        RR.Open(Database::"FRB Row");
        FR := RR.Field(14);
        FR.Value := X;
        Lib.Want(Format(FR.Value(), 0, 9), '0');
    end;

    [Test]
    procedure Validate_False_OneMember()
    var
        RR: RecordRef;
        FR: FieldRef;
        X: Boolean;
    begin
        RR.Open(Database::"FRB Row");
        FR := RR.Field(14);
        FR.Validate(X);
        Lib.Want(Format(FR.Value(), 0, 9), '0');
    end;

    [Test]
    procedure Assign_False_TwoMembers()
    var
        RR: RecordRef;
        FR: FieldRef;
        X: Boolean;
    begin
        RR.Open(Database::"FRB Row");
        FR := RR.Field(20);
        FR.Value := X;
        Lib.Want(Format(FR.Value(), 0, 9), '0');
    end;

    [Test]
    procedure Validate_False_TwoMembers()
    var
        RR: RecordRef;
        FR: FieldRef;
        X: Boolean;
    begin
        RR.Open(Database::"FRB Row");
        FR := RR.Field(20);
        FR.Validate(X);
        Lib.Want(Format(FR.Value(), 0, 9), '0');
    end;

    [Test]
    procedure Assign_False_SixMembers()
    var
        RR: RecordRef;
        FR: FieldRef;
        X: Boolean;
    begin
        RR.Open(Database::"FRB Row");
        FR := RR.Field(21);
        FR.Value := X;
        Lib.Want(Format(FR.Value(), 0, 9), '0');
    end;

    [Test]
    procedure Validate_False_SixMembers()
    var
        RR: RecordRef;
        FR: FieldRef;
        X: Boolean;
    begin
        RR.Open(Database::"FRB Row");
        FR := RR.Field(21);
        FR.Validate(X);
        Lib.Want(Format(FR.Value(), 0, 9), '0');
    end;

    [Test]
    procedure Assign_False_BlankSecond()
    var
        RR: RecordRef;
        FR: FieldRef;
        X: Boolean;
    begin
        RR.Open(Database::"FRB Row");
        FR := RR.Field(22);
        FR.Value := X;
        Lib.Want(Format(FR.Value(), 0, 9), '0');
    end;

    [Test]
    procedure Validate_False_BlankSecond()
    var
        RR: RecordRef;
        FR: FieldRef;
        X: Boolean;
    begin
        RR.Open(Database::"FRB Row");
        FR := RR.Field(22);
        FR.Validate(X);
        Lib.Want(Format(FR.Value(), 0, 9), '0');
    end;

    [Test]
    procedure Assign_False_BlankLast()
    var
        RR: RecordRef;
        FR: FieldRef;
        X: Boolean;
    begin
        RR.Open(Database::"FRB Row");
        FR := RR.Field(23);
        FR.Value := X;
        Lib.Want(Format(FR.Value(), 0, 9), '0');
    end;

    [Test]
    procedure Validate_False_BlankLast()
    var
        RR: RecordRef;
        FR: FieldRef;
        X: Boolean;
    begin
        RR.Open(Database::"FRB Row");
        FR := RR.Field(23);
        FR.Validate(X);
        Lib.Want(Format(FR.Value(), 0, 9), '0');
    end;

    [Test]
    procedure Range_Guid_UsedTry()
    var
        RR: RecordRef;
        FR: FieldRef;
        X: Boolean;
    begin
        RR.Open(Database::"FRB Row");
        FR := RR.Field(6);
        if TryRange(FR, X) then
            Error('no error');
        Lib.Show(Lib.LastError());
    end;

    [Test]
    procedure Range_Guid_UsedTry_EarlierFilter()
    var
        RR: RecordRef;
        FR: FieldRef;
        X: Boolean;
    begin
        RR.Open(Database::"FRB Row");
        FR := RR.Field(6);
        FR.SetRange(EarlierGuid());
        if TryRange(FR, X) then
            Error('no error');
        Lib.Want(FR.GetFilter(), Format(EarlierGuid()));
    end;

    [Test]
    procedure Filter_Guid_UsedTry()
    var
        RR: RecordRef;
        FR: FieldRef;
        X: Boolean;
    begin
        RR.Open(Database::"FRB Row");
        FR := RR.Field(6);
        if TryFilter(FR, X) then
            Error('no error');
        Lib.Show(Lib.LastError());
    end;

    [Test]
    procedure Filter_Guid_UsedTry_EarlierFilter()
    var
        RR: RecordRef;
        FR: FieldRef;
        X: Boolean;
    begin
        RR.Open(Database::"FRB Row");
        FR := RR.Field(6);
        FR.SetRange(EarlierGuid());
        if TryFilter(FR, X) then
            Error('no error');
        Lib.Want(FR.GetFilter(), Format(EarlierGuid()));
    end;

    [Test]
    procedure Assign_False_NamedYesNo()
    var
        RR: RecordRef;
        FR: FieldRef;
        X: Boolean;
    begin
        RR.Open(Database::"FRB Row");
        FR := RR.Field(24);
        X := false;
        FR.Value := X;
        Lib.Want(Format(FR.Value(), 0, 9), '0');
    end;

    [Test]
    procedure Validate_False_NamedYesNo()
    var
        RR: RecordRef;
        FR: FieldRef;
        X: Boolean;
    begin
        RR.Open(Database::"FRB Row");
        FR := RR.Field(24);
        X := false;
        FR.Validate(X);
        Lib.Want(Format(FR.Value(), 0, 9), '0');
    end;

    [Test]
    procedure Range_False_NamedYesNo()
    var
        RR: RecordRef;
        FR: FieldRef;
        X: Boolean;
    begin
        RR.Open(Database::"FRB Row");
        FR := RR.Field(24);
        X := false;
        FR.SetRange(X);
        Lib.Want(FR.GetFilter(), 'First Member');
    end;

    [Test]
    procedure Filter_False_NamedYesNo()
    var
        RR: RecordRef;
        FR: FieldRef;
        X: Boolean;
    begin
        RR.Open(Database::"FRB Row");
        FR := RR.Field(24);
        X := false;
        FR.SetFilter('%1', X);
        Lib.Want(FR.GetFilter(), 'First Member');
    end;

    [Test]
    procedure Assign_True_NamedYesNo()
    var
        RR: RecordRef;
        FR: FieldRef;
        X: Boolean;
    begin
        RR.Open(Database::"FRB Row");
        FR := RR.Field(24);
        X := true;
        FR.Value := X;
        Lib.Want(Format(FR.Value(), 0, 9), '1');
    end;

    [Test]
    procedure Validate_True_NamedYesNo()
    var
        RR: RecordRef;
        FR: FieldRef;
        X: Boolean;
    begin
        RR.Open(Database::"FRB Row");
        FR := RR.Field(24);
        X := true;
        FR.Validate(X);
        Lib.Want(Format(FR.Value(), 0, 9), '1');
    end;

    [Test]
    procedure Range_True_NamedYesNo()
    var
        RR: RecordRef;
        FR: FieldRef;
        X: Boolean;
    begin
        RR.Open(Database::"FRB Row");
        FR := RR.Field(24);
        X := true;
        FR.SetRange(X);
        Lib.Want(FR.GetFilter(), 'Yes');
    end;

    [Test]
    procedure Filter_True_NamedYesNo()
    var
        RR: RecordRef;
        FR: FieldRef;
        X: Boolean;
    begin
        RR.Open(Database::"FRB Row");
        FR := RR.Field(24);
        X := true;
        FR.SetFilter('%1', X);
        Lib.Want(FR.GetFilter(), 'Yes');
    end;

    [Test]
    procedure Assign_NamedCompany()
    var
        RR: RecordRef;
        FR: FieldRef;
        X: Boolean;
    begin
        RR.Open(Database::"FRB Row", false, CompanyName());
        FR := RR.Field(3);
        X := true;
        FR.Value := X;
        Lib.Want(Format(FR.Value(), 0, 9), '1');
    end;

    [Test]
    procedure Validate_NamedCompany()
    var
        RR: RecordRef;
        FR: FieldRef;
        X: Boolean;
    begin
        RR.Open(Database::"FRB Row", false, CompanyName());
        FR := RR.Field(3);
        X := true;
        FR.Validate(X);
        Lib.Want(Format(FR.Value(), 0, 9), '1');
    end;

    [Test]
    procedure Range_NamedCompany()
    var
        RR: RecordRef;
        FR: FieldRef;
        X: Boolean;
    begin
        RR.Open(Database::"FRB Row", false, CompanyName());
        FR := RR.Field(3);
        X := true;
        FR.SetRange(X);
        Lib.Want(FR.GetFilter(), '1');
    end;

    [Test]
    procedure Filter_NamedCompany()
    var
        RR: RecordRef;
        FR: FieldRef;
        X: Boolean;
    begin
        RR.Open(Database::"FRB Row", false, CompanyName());
        FR := RR.Field(3);
        X := true;
        FR.SetFilter('%1', X);
        Lib.Want(FR.GetFilter(), '1');
    end;
}

// Measured in corpus PR 2718 too, but main's result stays: the member of the ordinal is blank or missing.
codeunit 50106 "FRB Main Shape Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Lib: Codeunit "FRB Lib";

    [Test]
    procedure Main_Assign_True_OneMember()
    var
        RR: RecordRef;
        FR: FieldRef;
        X: Boolean;
    begin
        RR.Open(Database::"FRB Row");
        X := true;
        FR := RR.Field(14);
        FR.Value := X;
        Lib.Show(Format(FR.Value(), 0, 9));
    end;

    [Test]
    procedure Main_Validate_True_OneMember()
    var
        RR: RecordRef;
        FR: FieldRef;
        X: Boolean;
    begin
        RR.Open(Database::"FRB Row");
        X := true;
        FR := RR.Field(14);
        FR.Validate(X);
        Lib.Show(Format(FR.Value(), 0, 9));
    end;

    [Test]
    procedure Main_Assign_True_BlankSecond()
    var
        RR: RecordRef;
        FR: FieldRef;
        X: Boolean;
    begin
        RR.Open(Database::"FRB Row");
        X := true;
        FR := RR.Field(22);
        FR.Value := X;
        Lib.Show(Format(FR.Value(), 0, 9));
    end;

    [Test]
    procedure Main_Validate_True_BlankSecond()
    var
        RR: RecordRef;
        FR: FieldRef;
        X: Boolean;
    begin
        RR.Open(Database::"FRB Row");
        X := true;
        FR := RR.Field(22);
        FR.Validate(X);
        Lib.Show(Format(FR.Value(), 0, 9));
    end;

    [Test]
    procedure Main_Range_True_OneMember()
    var
        RR: RecordRef;
        FR: FieldRef;
        X: Boolean;
    begin
        RR.Open(Database::"FRB Row");
        X := true;
        FR := RR.Field(14);
        FR.SetRange(X);
        Lib.Show(FR.GetFilter());
    end;

    [Test]
    procedure Main_Filter_True_OneMember()
    var
        RR: RecordRef;
        FR: FieldRef;
        X: Boolean;
    begin
        RR.Open(Database::"FRB Row");
        X := true;
        FR := RR.Field(14);
        FR.SetFilter('%1', X);
        Lib.Show(FR.GetFilter());
    end;

    [Test]
    procedure Main_Range_False_BlankFirst()
    var
        RR: RecordRef;
        FR: FieldRef;
        X: Boolean;
    begin
        RR.Open(Database::"FRB Row");
        FR := RR.Field(13);
        FR.SetRange(X);
        Lib.Show(FR.GetFilter());
    end;

    [Test]
    procedure Main_Filter_False_BlankFirst()
    var
        RR: RecordRef;
        FR: FieldRef;
        X: Boolean;
    begin
        RR.Open(Database::"FRB Row");
        FR := RR.Field(13);
        FR.SetFilter('%1', X);
        Lib.Show(FR.GetFilter());
    end;

    [Test]
    procedure Main_Range_True_BlankSecond()
    var
        RR: RecordRef;
        FR: FieldRef;
        X: Boolean;
    begin
        RR.Open(Database::"FRB Row");
        X := true;
        FR := RR.Field(22);
        FR.SetRange(X);
        Lib.Show(FR.GetFilter());
    end;

    [Test]
    procedure Main_Filter_True_BlankSecond()
    var
        RR: RecordRef;
        FR: FieldRef;
        X: Boolean;
    begin
        RR.Open(Database::"FRB Row");
        X := true;
        FR := RR.Field(22);
        FR.SetFilter('%1', X);
        Lib.Show(FR.GetFilter());
    end;

    [Test]
    procedure Main_Assign_False_BlankFirst()
    var
        RR: RecordRef;
        FR: FieldRef;
        X: Boolean;
    begin
        RR.Open(Database::"FRB Row");
        FR := RR.Field(13);
        FR.Value := X;
        Lib.Show(Format(FR.Value(), 0, 9));
    end;

    [Test]
    procedure Main_Validate_False_BlankFirst()
    var
        RR: RecordRef;
        FR: FieldRef;
        X: Boolean;
    begin
        RR.Open(Database::"FRB Row");
        FR := RR.Field(13);
        FR.Validate(X);
        Lib.Show(Format(FR.Value(), 0, 9));
    end;
}
