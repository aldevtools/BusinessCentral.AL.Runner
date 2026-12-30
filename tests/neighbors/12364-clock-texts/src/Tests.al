codeunit 50000 "NB Clock Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure PageTime_ColonNoSuffix()
    begin
        PageTime('12:34', 123400T);
    end;

    [Test]
    procedure PageTime_DotAndSuffix()
    begin
        PageTime('9.05 PM', 210500T);
    end;

    [Test]
    procedure PageTime_HourAndP()
    begin
        PageTime('9p', 210000T);
    end;

    [Test]
    procedure PageTime_SixDigits()
    begin
        PageTime('123456', 123456T);
    end;

    [Test]
    procedure PageTime_Milliseconds()
    begin
        PageTime('12:34:56.789', 123456T + 790);
    end;

    [Test]
    procedure PageTime_EndOfDayRounds()
    begin
        PageTime('23:59:59.999', 000000T);
    end;

    [Test]
    procedure PageTime_ShownForm_Kept()
    begin
        PageTime('12:34 PM', 123400T);
    end;

    [Test]
    procedure PageTime_ThreeDigits_Refused()
    begin
        PageTimeRefused('930');
    end;

    [Test]
    procedure PageTime_Hour13Pm_Refused()
    begin
        PageTimeRefused('13 PM');
    end;

    [Test]
    procedure PageTime_DottedSuffix_Refused()
    begin
        PageTimeRefused('9:05 a.m.');
    end;

    [Test]
    procedure PageTime_Language1031_Kept()
    var
        P: TestPage "NB Clock Card";
    begin
        Seed();
        GlobalLanguage(1031);
        P.OpenEdit();
        asserterror P.T.SetValue('12:34');
    end;

    [Test]
    procedure PageVariable_Time()
    var
        P: TestPage "NB Clock Card";
    begin
        GlobalLanguage(1033);
        Seed();
        P.OpenEdit();
        P.TVar.SetValue('1234');
        if P.TVar.AsTime() <> 123400T then
            Error('variable %1', P.TVar.Value());
    end;

    [Test]
    procedure PageVariable_DateTime()
    var
        P: TestPage "NB Clock Card";
    begin
        GlobalLanguage(1033);
        Seed();
        P.OpenEdit();
        P.DTVar.SetValue(Format(DMY2Date(5, 3, 2025)) + ' 12.34');
        if P.DTVar.AsDateTime() <> CreateDateTime(DMY2Date(5, 3, 2025), 123400T) then
            Error('variable %1', P.DTVar.Value());
    end;

    [Test]
    procedure PagePart_Time()
    var
        P: TestPage "NB Clock Card";
    begin
        GlobalLanguage(1033);
        Seed();
        P.OpenEdit();
        P.Lines.PartT.SetValue('12-34');
        if P.Lines.PartT.AsTime() <> 123400T then
            Error('part %1', P.Lines.PartT.Value());
    end;

    [Test]
    procedure PageDateTime_Dot()
    begin
        PageDateTime(' 12.34', 123400T);
    end;

    [Test]
    procedure PageDateTime_HourPm()
    begin
        PageDateTime(' 9 PM', 210000T);
    end;

    [Test]
    procedure PageDateTime_HourAlone()
    begin
        PageDateTime(' 9', 090000T);
    end;

    [Test]
    procedure PageDateTime_Comma()
    begin
        PageDateTime(' 12,34', 123400T);
    end;

    [Test]
    procedure PageDateTime_ClockAlone_Refused()
    var
        P: TestPage "NB Clock Card";
    begin
        GlobalLanguage(1033);
        Seed();
        P.OpenEdit();
        asserterror P.DT.SetValue('12.34');
    end;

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

    local procedure Seed()
    var
        Rec: Record "NB Clock";
    begin
        Rec.DeleteAll();
        Rec."Code" := 'X';
        Rec.Insert();
    end;

    local procedure PageTime(Txt: Text; Expected: Time)
    var
        P: TestPage "NB Clock Card";
        Rec: Record "NB Clock";
    begin
        GlobalLanguage(1033);
        Seed();
        P.OpenEdit();
        P.T.SetValue(Txt);
        P.Close();
        Rec.Get('X');
        if Rec.T <> Expected then
            Error('%1 stored %2', Txt, Format(Rec.T, 0, 9));
    end;

    local procedure PageTimeRefused(Txt: Text)
    var
        P: TestPage "NB Clock Card";
    begin
        GlobalLanguage(1033);
        Seed();
        P.OpenEdit();
        asserterror P.T.SetValue(Txt);
    end;

    local procedure PageDateTime(Clock: Text; Expected: Time)
    var
        P: TestPage "NB Clock Card";
        Rec: Record "NB Clock";
    begin
        GlobalLanguage(1033);
        Seed();
        P.OpenEdit();
        P.DT.SetValue(Format(DMY2Date(5, 3, 2025)) + Clock);
        P.Close();
        Rec.Get('X');
        if Rec.DT <> CreateDateTime(DMY2Date(5, 3, 2025), Expected) then
            Error('%1 stored %2', Clock, Format(Rec.DT, 0, 9));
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
