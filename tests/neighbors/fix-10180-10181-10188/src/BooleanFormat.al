// Neighbors of formatstr/boolean_number.rs (corpus PR 1889, FMBooleanNumber.al). One fact flipped per test: the language, the
// length shape, the filler character, the standard format form, the code width form, the type.
codeunit 71882 "NSR Boolean Format"
{
    Subtype = Test;

    local procedure Check(Got: Text; Want: Text)
    begin
        if Got <> Want then
            Error('got [%1], want [%2]', Got, Want);
    end;

    [Test]
    procedure Number_1033_Served()
    begin
        GlobalLanguage(1033);
        Check(Format(true, 0, 'Bool: <Number,3>|<Text>'), 'Bool: 1  |Yes');
    end;

    [Test]
    procedure StandardFormat10_String_Served()
    var
        R: Text;
    begin
        asserterror R := Format(false, 0, '<Standard Format,10>');
        Check(GetLastErrorText(), 'Standard format number 10 does not exist for the type ''Char''.');
    end;

    [Test]
    procedure Length_Format2_NegativeLonger_1033_Served()
    begin
        GlobalLanguage(1033);
        Check(Format(true, -5, 2), '1');
    end;

    [Test]
    procedure Number_French()
    var
        Saved: Integer;
        R: Text;
    begin
        Saved := GlobalLanguage();
        GlobalLanguage(1036);
        R := Format(true, 0, '<Number>');
        GlobalLanguage(Saved);
        Check(R, '1');
    end;

    [Test]
    procedure NumberWidth_WithLength()
    begin
        Check(Format(true, 3, '<Number,5>'), '1  ');
    end;

    [Test]
    procedure Number_NegativeLengthKeepsWidth()
    begin
        Check(Format(true, -8, '<Number,5>'), '1    ');
    end;

    [Test]
    procedure Number_OtherFiller()
    begin
        Check(Format(true, 0, '<Filler Character,#><Number,3>'), '1##');
    end;

    [Test]
    procedure StandardFormat10_NumberForm()
    var
        R: Text;
    begin
        asserterror R := Format(true, 0, 10);
        Check(GetLastErrorText(), 'Standard format number 10 does not exist for the type ''Char''.');
    end;

    [Test]
    procedure MonthWidth_Alone()
    var
        R: Text;
    begin
        asserterror R := Format(true, 0, '<Month,2>');
        Check(GetLastErrorCode(), 'InvalidFormatString');
    end;

    [Test]
    procedure Month_WithLength()
    var
        R: Text;
    begin
        asserterror R := Format(true, 5, '<Month>');
        Check(GetLastErrorCode(), 'InvalidFormatString');
    end;

    [Test]
    procedure Number_OnOption()
    var
        O: Option A,B,C;
    begin
        O := O::C;
        Check(Format(O, 0, '<Number>'), '2');
    end;

    [Test]
    procedure TextAlone_Boolean()
    begin
        Check(Format(true, 0, '<Text>'), 'Yes');
    end;
    [Test]
    procedure Length_Format2_NegativeLonger_German()
    var
        Saved: Integer;
        R: Text;
    begin
        Saved := GlobalLanguage();
        GlobalLanguage(1031);
        R := Format(false, -5, 2);
        GlobalLanguage(Saved);
        Check(R, '0');
    end;

    [Test]
    procedure Length_Format9_NegativeLonger()
    begin
        Check(Format(true, -5, 9), 'true');
    end;

    [Test]
    procedure Length_Format2_NegativeShorter()
    begin
        Check(Format(true, -1, 2), '1');
    end;
    [Test]
    procedure Length_Format0_NegativeLonger_MainRule()
    begin
        Check(Format(false, -5, 0), 'No');
    end;


    [Test]
    procedure StandardFormat2_AfterNumber()
    begin
        Check(CopyStr(Format(true, 0, '<Number><Standard Format,2>'), 1, 1), '1');
    end;

    [Test]
    procedure StandardFormat2_BeforeNumber_Served()
    begin
        Check(Format(true, 0, '<Standard Format,2><Number>'), '11');
    end;

    [Test]
    procedure StandardFormat10_String_1031()
    var
        R: Text;
    begin
        GlobalLanguage(1031);
        asserterror R := Format(false, 0, '<Standard Format,10>');
        GlobalLanguage(1033);
        Check(GetLastErrorText(), 'Standard format number 10 does not exist for the type ''Char''.');
    end;

    [Test]
    procedure StandardFormat5_Composed_Served()
    var
        R: Text;
    begin
        asserterror R := Format(true, 2, 'x <Standard Format,5>');
        Check(GetLastErrorCode(), 'InvalidStandardFormat');
    end;

    [Test]
    procedure StandardFormat5_AfterNumber()
    var
        R: Text;
    begin
        asserterror R := Format(true, 0, '<Number><Standard Format,5>');
        Check(GetLastErrorCode(), 'AL:IndexOutOfRange');
    end;

    [Test]
    procedure NumberWidth_PlusSign()
    begin
        Check(Format(true, 0, '<Number,+3>'), '1  ');
    end;

    [Test]
    procedure NumberWidth_LeadingZero()
    begin
        Check(Format(true, 0, '<Number,03>'), '1  ');
    end;

    [Test]
    procedure NumberWidth_Above30()
    begin
        Check(Format(true, 0, '<Number,31>'), '1' + PadStr('', 30, ' '));
    end;

    [Test]
    procedure InvalidCode_Composed_Served()
    var
        R: Text;
    begin
        asserterror R := Format(true, 0, 'x<Month>');
        Check(GetLastErrorCode(), 'InvalidFormatString');
    end;

    [Test]
    procedure InvalidCode_WithNumber_AndLength()
    var
        R: Text;
    begin
        asserterror R := Format(true, 5, '<Number><Month>');
        Check(GetLastErrorCode(), 'InvalidFormatString');
    end;

    [Test]
    procedure StandardFormat5_ThenMonth_Len0_1033_MainsAnswer()
    var
        R: Text;
    begin
        GlobalLanguage(1033);
        asserterror R := Format(true, 0, '<Standard Format,5><Month>');
        Check(GetLastErrorCode(), 'InvalidStandardFormat');
        GlobalLanguage(1033);
    end;

    [Test]
    procedure StandardFormat5_ThenMonth_Len0_1031_MainsAnswer()
    var
        R: Text;
    begin
        GlobalLanguage(1031);
        asserterror R := Format(true, 0, '<Standard Format,5><Month>');
        Check(GetLastErrorCode(), 'InvalidStandardFormat');
        GlobalLanguage(1033);
    end;

    [Test]
    procedure StandardFormat5_ThenMonth_Len5_1033_MainsAnswer()
    var
        R: Text;
    begin
        GlobalLanguage(1033);
        asserterror R := Format(true, 5, '<Standard Format,5><Month>');
        Check(GetLastErrorCode(), 'InvalidStandardFormat');
        GlobalLanguage(1033);
    end;

    [Test]
    procedure StandardFormat5_ThenMonth_Len5_1031_MainsAnswer()
    var
        R: Text;
    begin
        GlobalLanguage(1031);
        asserterror R := Format(true, 5, '<Standard Format,5><Month>');
        Check(GetLastErrorCode(), 'InvalidStandardFormat');
        GlobalLanguage(1033);
    end;

    [Test]
    procedure StandardFormat5_AfterMonth_Len0_1033_MainsAnswer()
    var
        R: Text;
    begin
        GlobalLanguage(1033);
        asserterror R := Format(true, 0, '<Month><Standard Format,5>');
        Check(GetLastErrorCode(), 'InvalidFormatString');
        GlobalLanguage(1033);
    end;

    [Test]
    procedure StandardFormat5_AfterMonth_Len0_1031_MainsAnswer()
    var
        R: Text;
    begin
        GlobalLanguage(1031);
        asserterror R := Format(true, 0, '<Month><Standard Format,5>');
        Check(GetLastErrorCode(), 'InvalidFormatString');
        GlobalLanguage(1033);
    end;

    [Test]
    procedure StandardFormat5_AfterMonth_Len5_1033_MainsAnswer()
    var
        R: Text;
    begin
        GlobalLanguage(1033);
        asserterror R := Format(true, 5, '<Month><Standard Format,5>');
        Check(GetLastErrorCode(), 'InvalidFormatString');
        GlobalLanguage(1033);
    end;

    [Test]
    procedure StandardFormat5_AfterMonth_Len5_1031_MainsAnswer()
    var
        R: Text;
    begin
        GlobalLanguage(1031);
        asserterror R := Format(true, 5, '<Month><Standard Format,5>');
        Check(GetLastErrorCode(), 'InvalidFormatString');
        GlobalLanguage(1033);
    end;

    [Test]
    procedure StandardFormat2_ThenMonth_Len0_1033_MainsAnswer()
    var
        R: Text;
    begin
        GlobalLanguage(1033);
        asserterror R := Format(true, 0, '<Standard Format,2><Month>');
        Check(GetLastErrorCode(), 'InvalidFormatString');
        GlobalLanguage(1033);
    end;

    [Test]
    procedure StandardFormat2_ThenMonth_Len0_1031_MainsAnswer()
    var
        R: Text;
    begin
        GlobalLanguage(1031);
        asserterror R := Format(true, 0, '<Standard Format,2><Month>');
        Check(GetLastErrorCode(), 'InvalidFormatString');
        GlobalLanguage(1033);
    end;

    [Test]
    procedure StandardFormat2_ThenMonth_Len5_1033_MainsAnswer()
    var
        R: Text;
    begin
        GlobalLanguage(1033);
        asserterror R := Format(true, 5, '<Standard Format,2><Month>');
        Check(GetLastErrorCode(), 'InvalidFormatString');
        GlobalLanguage(1033);
    end;

    [Test]
    procedure StandardFormat2_ThenMonth_Len5_1031_MainsAnswer()
    var
        R: Text;
    begin
        GlobalLanguage(1031);
        asserterror R := Format(true, 5, '<Standard Format,2><Month>');
        Check(GetLastErrorCode(), 'InvalidFormatString');
        GlobalLanguage(1033);
    end;

    [Test]
    procedure StandardFormat2_AfterMonth_Len0_1033_MainsAnswer()
    var
        R: Text;
    begin
        GlobalLanguage(1033);
        asserterror R := Format(true, 0, '<Month><Standard Format,2>');
        Check(GetLastErrorCode(), 'InvalidFormatString');
        GlobalLanguage(1033);
    end;

    [Test]
    procedure StandardFormat2_AfterMonth_Len0_1031_MainsAnswer()
    var
        R: Text;
    begin
        GlobalLanguage(1031);
        asserterror R := Format(true, 0, '<Month><Standard Format,2>');
        Check(GetLastErrorCode(), 'InvalidFormatString');
        GlobalLanguage(1033);
    end;

    [Test]
    procedure StandardFormat2_AfterMonth_Len5_1033_MainsAnswer()
    var
        R: Text;
    begin
        GlobalLanguage(1033);
        asserterror R := Format(true, 5, '<Month><Standard Format,2>');
        Check(GetLastErrorCode(), 'InvalidFormatString');
        GlobalLanguage(1033);
    end;

    [Test]
    procedure StandardFormat2_AfterMonth_Len5_1031_MainsAnswer()
    var
        R: Text;
    begin
        GlobalLanguage(1031);
        asserterror R := Format(true, 5, '<Month><Standard Format,2>');
        Check(GetLastErrorCode(), 'InvalidFormatString');
        GlobalLanguage(1033);
    end;

    [Test]
    procedure Compose_NumberComma_Served()
    begin
        Check(Format(true, 0, '<Number><Comma,.>'), '1');
    end;

    [Test]
    procedure Compose_TextWithLength_1031_Served()
    begin
        GlobalLanguage(1031);
        Check(Format(true, 5, '<Text>'), 'Ja   ');
        GlobalLanguage(1033);
    end;

    [Test]
    procedure Compose_NumberNumber_Served()
    begin
        Check(Format(false, 0, '<Number><Number>'), '00');
    end;

    [Test]
    procedure Compose_NumberNegativeLengthCut()
    begin
        Check(Format(true, -5, 'Bool: <Number>'), 'Bool:');
    end;

    [Test]
    procedure StandardFormat2_AfterNumber_ControlChar_Served()
    var
        Want: Text[2];
        C: Char;
    begin
        C := 2;
        Want[1] := '1';
        Want[2] := C;
        Check(Format(true, 0, '<Number><Standard Format,2>'), Want);
    end;

    [Test]
    procedure StandardFormat5_German_Served()
    var
        R: Text;
    begin
        GlobalLanguage(1031);
        asserterror R := Format(true, 5, '<Standard Format,5>');
        GlobalLanguage(1033);
        Check(GetLastErrorText(), 'Die Standardformatnummer 5 ist für den Typ ''Char'' nicht vorhanden.');
    end;

    [Test]
    procedure Comma_WithLength_Served()
    begin
        Check(Format(true, 5, '<Comma,.>'), '     ');
        Check(Format(true, -5, '<Comma,.>'), '');
    end;

    [Test]
    procedure NumberX_Invalid_Served()
    var
        R: Text;
    begin
        asserterror R := Format(true, 0, '<Number,x>');
        Check(GetLastErrorCode(), 'InvalidFormatString');
    end;

    [Test]
    procedure NumberTwoWidths_Invalid_Served()
    var
        R: Text;
    begin
        asserterror R := Format(false, 0, '<Number,5,3>');
        Check(GetLastErrorCode(), 'InvalidFormatString');
    end;
    [Test]
    procedure LowerStandardFormat5_ThenMonth_Len0_1033_MainsAnswer()
    var
        R: Text;
    begin
        GlobalLanguage(1033);
        asserterror R := Format(true, 0, '<standard format,5><Month>');
        Check(GetLastErrorCode(), 'InvalidStandardFormat');
        GlobalLanguage(1033);
    end;

    [Test]
    procedure LowerStandardFormat5_ThenMonth_Len0_1031_MainsAnswer()
    var
        R: Text;
    begin
        GlobalLanguage(1031);
        asserterror R := Format(true, 0, '<standard format,5><Month>');
        Check(GetLastErrorCode(), 'InvalidStandardFormat');
        GlobalLanguage(1033);
    end;

    [Test]
    procedure LowerStandardFormat5_ThenMonth_Len5_1033_MainsAnswer()
    var
        R: Text;
    begin
        GlobalLanguage(1033);
        asserterror R := Format(true, 5, '<standard format,5><Month>');
        Check(GetLastErrorCode(), 'InvalidStandardFormat');
        GlobalLanguage(1033);
    end;

    [Test]
    procedure LowerStandardFormat5_ThenMonth_Len5_1031_MainsAnswer()
    var
        R: Text;
    begin
        GlobalLanguage(1031);
        asserterror R := Format(true, 5, '<standard format,5><Month>');
        Check(GetLastErrorCode(), 'InvalidStandardFormat');
        GlobalLanguage(1033);
    end;

    [Test]
    procedure LowerStandardFormat5_AfterMonth_Len0_1033_MainsAnswer()
    var
        R: Text;
    begin
        GlobalLanguage(1033);
        asserterror R := Format(true, 0, '<Month><standard format,5>');
        Check(GetLastErrorCode(), 'InvalidFormatString');
        GlobalLanguage(1033);
    end;

    [Test]
    procedure LowerStandardFormat5_AfterMonth_Len0_1031_MainsAnswer()
    var
        R: Text;
    begin
        GlobalLanguage(1031);
        asserterror R := Format(true, 0, '<Month><standard format,5>');
        Check(GetLastErrorCode(), 'InvalidFormatString');
        GlobalLanguage(1033);
    end;

    [Test]
    procedure LowerStandardFormat5_AfterMonth_Len5_1033_MainsAnswer()
    var
        R: Text;
    begin
        GlobalLanguage(1033);
        asserterror R := Format(true, 5, '<Month><standard format,5>');
        Check(GetLastErrorCode(), 'InvalidFormatString');
        GlobalLanguage(1033);
    end;

    [Test]
    procedure LowerStandardFormat5_AfterMonth_Len5_1031_MainsAnswer()
    var
        R: Text;
    begin
        GlobalLanguage(1031);
        asserterror R := Format(true, 5, '<Month><standard format,5>');
        Check(GetLastErrorCode(), 'InvalidFormatString');
        GlobalLanguage(1033);
    end;

    [Test]
    procedure LowerStandardFormat2_ThenMonth_Len0_1033_MainsAnswer()
    var
        R: Text;
    begin
        GlobalLanguage(1033);
        asserterror R := Format(true, 0, '<standard format,2><Month>');
        Check(GetLastErrorCode(), 'InvalidFormatString');
        GlobalLanguage(1033);
    end;

    [Test]
    procedure LowerStandardFormat2_ThenMonth_Len0_1031_MainsAnswer()
    var
        R: Text;
    begin
        GlobalLanguage(1031);
        asserterror R := Format(true, 0, '<standard format,2><Month>');
        Check(GetLastErrorCode(), 'InvalidFormatString');
        GlobalLanguage(1033);
    end;

    [Test]
    procedure LowerStandardFormat2_ThenMonth_Len5_1033_MainsAnswer()
    var
        R: Text;
    begin
        GlobalLanguage(1033);
        asserterror R := Format(true, 5, '<standard format,2><Month>');
        Check(GetLastErrorCode(), 'InvalidFormatString');
        GlobalLanguage(1033);
    end;

    [Test]
    procedure LowerStandardFormat2_ThenMonth_Len5_1031_MainsAnswer()
    var
        R: Text;
    begin
        GlobalLanguage(1031);
        asserterror R := Format(true, 5, '<standard format,2><Month>');
        Check(GetLastErrorCode(), 'InvalidFormatString');
        GlobalLanguage(1033);
    end;

    [Test]
    procedure LowerStandardFormat2_AfterMonth_Len0_1033_MainsAnswer()
    var
        R: Text;
    begin
        GlobalLanguage(1033);
        asserterror R := Format(true, 0, '<Month><standard format,2>');
        Check(GetLastErrorCode(), 'InvalidFormatString');
        GlobalLanguage(1033);
    end;

    [Test]
    procedure LowerStandardFormat2_AfterMonth_Len0_1031_MainsAnswer()
    var
        R: Text;
    begin
        GlobalLanguage(1031);
        asserterror R := Format(true, 0, '<Month><standard format,2>');
        Check(GetLastErrorCode(), 'InvalidFormatString');
        GlobalLanguage(1033);
    end;

    [Test]
    procedure LowerStandardFormat2_AfterMonth_Len5_1033_MainsAnswer()
    var
        R: Text;
    begin
        GlobalLanguage(1033);
        asserterror R := Format(true, 5, '<Month><standard format,2>');
        Check(GetLastErrorCode(), 'InvalidFormatString');
        GlobalLanguage(1033);
    end;

    [Test]
    procedure LowerStandardFormat2_AfterMonth_Len5_1031_MainsAnswer()
    var
        R: Text;
    begin
        GlobalLanguage(1031);
        asserterror R := Format(true, 5, '<Month><standard format,2>');
        Check(GetLastErrorCode(), 'InvalidFormatString');
        GlobalLanguage(1033);
    end;

    [Test]
    procedure LowerMonthAfterNumber_Len0_1033_MainsAnswer()
    var
        R: Text;
    begin
        GlobalLanguage(1033);
        asserterror R := Format(true, 0, '<Number><month>');
        Check(GetLastErrorCode(), 'InvalidFormatString');
        GlobalLanguage(1033);
    end;

    [Test]
    procedure LowerMonthAfterNumber_Len0_1031_MainsAnswer()
    var
        R: Text;
    begin
        GlobalLanguage(1031);
        asserterror R := Format(true, 0, '<Number><month>');
        Check(GetLastErrorCode(), 'InvalidFormatString');
        GlobalLanguage(1033);
    end;

    [Test]
    procedure LowerMonthAfterNumber_Len5_1033_MainsAnswer()
    var
        R: Text;
    begin
        GlobalLanguage(1033);
        asserterror R := Format(true, 5, '<Number><month>');
        Check(GetLastErrorCode(), 'InvalidFormatString');
        GlobalLanguage(1033);
    end;

    [Test]
    procedure LowerMonthAfterNumber_Len5_1031_MainsAnswer()
    var
        R: Text;
    begin
        GlobalLanguage(1031);
        asserterror R := Format(true, 5, '<Number><month>');
        Check(GetLastErrorCode(), 'InvalidFormatString');
        GlobalLanguage(1033);
    end;
}
