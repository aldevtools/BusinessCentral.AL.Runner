// Its own codeunit: a test that main does not run flags every later test of its codeunit.
codeunit 50001 "NB Clock FieldRef Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure FieldRefValidate_TextTime()
    begin
        RefText(2, '12.34', false, 'The value "12.34" can''t be evaluated into type Time.');
    end;

    [Test]
    procedure FieldRefValue_TextTime()
    begin
        RefText(2, '9.05 PM', true, 'The value "9.05 PM" can''t be evaluated into type Time.');
    end;

    [Test]
    procedure FieldRefValidate_CodeTime()
    var
        C: Code[20];
        V: Variant;
    begin
        C := '9.05 pm';
        V := C;
        RefText(2, V, false, 'The value "9.05 PM" can''t be evaluated into type Time.');
    end;

    [Test]
    procedure FieldRefValidate_TextDateTime()
    begin
        RefText(3, '2025-03-05T12:34:56Z', false, 'The value "2025-03-05T12:34:56Z" can''t be evaluated into type DateTime.');
    end;

    [Test]
    procedure FieldRefValidate_TextDate()
    var
        Rec: Record "NB Clock";
        RecRef: RecordRef;
        FRef: FieldRef;
    begin
        GlobalLanguage(1033);
        RecRef.GetTable(Rec);
        FRef := RecRef.Field(4);
        asserterror FRef.Validate('2025-03-05');
        if GetLastErrorCode() <> 'Evaluate:Conversion' then
            Error('%1 %2', GetLastErrorCode(), GetLastErrorText());
    end;

    [Test]
    procedure FieldRefValidate_Language1031_Kept()
    var
        Rec: Record "NB Clock";
        RecRef: RecordRef;
        FRef: FieldRef;
    begin
        GlobalLanguage(1031);
        RecRef.GetTable(Rec);
        FRef := RecRef.Field(2);
        asserterror FRef.Validate('12.34');
    end;

    [Test]
    procedure SetRange_TextTime_Kept()
    var
        Rec: Record "NB Clock";
        RecRef: RecordRef;
        FRef: FieldRef;
    begin
        GlobalLanguage(1033);
        RecRef.GetTable(Rec);
        FRef := RecRef.Field(2);
        FRef.SetRange('12.34');
    end;

    [Test]
    procedure Evaluate_Text_Kept()
    var
        T: Time;
    begin
        GlobalLanguage(1033);
        Evaluate(T, '12.34');
        if T <> 123400T then
            Error('%1', T);
    end;

    local procedure RefText(FieldNo: Integer; V: Variant; Assign: Boolean; Expected: Text)
    var
        Rec: Record "NB Clock";
        RecRef: RecordRef;
        FRef: FieldRef;
    begin
        GlobalLanguage(1033);
        RecRef.GetTable(Rec);
        FRef := RecRef.Field(FieldNo);
        if Assign then
            asserterror FRef.Value := V
        else
            asserterror FRef.Validate(V);
        if (GetLastErrorCode() <> 'Evaluate:Conversion') or (GetLastErrorText() <> Expected) then
            Error('%1 %2', GetLastErrorCode(), GetLastErrorText());
    end;
}
