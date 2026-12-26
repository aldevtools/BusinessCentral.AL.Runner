// Neighbors of the narrowed assumptions of al-runner issue 10765: Evaluate of a short US date with a time after it, `<Number>` on an
// Option, a text into FieldRef.Validate and FieldRef.Value, SetFilter by caption, and an Option field in a Variant.
// "NBR Option Pinned" holds the cells a corpus test pins (clean here), "NBR Option Open" the cells beside them that keep an entry,
// "NBR Option Refused" those that stay refused (last, so that no other test runs after a refused one).
table 50100 "NBR Option Row"
{
    fields
    {
        field(1; K; Integer) { }
        field(2; Capt; Option)
        {
            OptionMembers = " ",Open,Closed;
            OptionCaption = ' ,Open Cap,Closed Cap';
        }
        field(3; Plain; Option)
        {
            OptionMembers = " ",Open,Closed;
        }
        field(4; Size; Option)
        {
            OptionMembers = Small,Medium,Large;
            OptionCaption = 'Small Cap,Medium Cap,Large Cap';
        }
        field(5; Kind; Enum "NBR Option Kind") { }
        field(6; Mid; Option)
        {
            OptionMembers = Open," ",Closed;
            OptionCaption = 'Open Cap, ,Closed Cap';
        }
        field(7; Bare; Option)
        {
            OptionMembers = Small,Medium,Large;
        }
        field(8; Loose; Enum "NBR Option Loose") { }
    }
    keys
    {
        key(PK; K) { Clustered = true; }
    }
}

enum 50101 "NBR Option Kind"
{
    value(0; First) { Caption = 'First Cap'; }
    value(7; Seventh) { Caption = 'Seventh Cap'; }
}

enum 50106 "NBR Option Loose"
{
    value(0; " ") { Caption = ' '; }
    value(1; Tight) { Caption = 'Tight Cap'; }
}

codeunit 50102 "NBR Option Helper"
{
    procedure Shown(V: Variant): Text
    begin
        exit(Format(V));
    end;

    procedure ShownNumber(V: Variant): Text
    begin
        exit(Format(V, 0, '<Number,5>') + '|');
    end;

    procedure ShownInLength(V: Variant): Text
    begin
        exit(Format(V, 5));
    end;

    procedure IsEqual(Expected: Text; Actual: Text)
    begin
        if Expected <> Actual then
            Error('expected [%1], got [%2]', Expected, Actual);
    end;

    procedure ErrorIs(Expected: Text; Code: Text)
    begin
        IsEqual(Expected + '|' + Code, GetLastErrorText() + '|' + GetLastErrorCode());
    end;

    procedure Fill()
    var
        R: Record "NBR Option Row";
        i: Integer;
    begin
        R.DeleteAll();
        for i := 0 to 2 do begin
            R.K := i;
            R.Capt := i;
            R.Plain := i;
            R.Size := i;
            R.Mid := i;
            if i > 0 then
                R.Kind := R.Kind::Seventh;
            R.Insert();
        end;
    end;
}

codeunit 50103 "NBR Option Pinned"
{
    Subtype = Test;

    var
        H: Codeunit "NBR Option Helper";

    [Test]
    procedure Date_Used_Noon()
    var
        D: Date;
    begin
        if not Evaluate(D, '01/04/25 noon') then
            Error('not evaluated');
        H.IsEqual('2025-01-04', Format(D, 0, 9));
    end;

    [Test]
    procedure Date_Used_OneDigit()
    var
        D: Date;
    begin
        if not Evaluate(D, '1/4/25 1:20 AM') then
            Error('not evaluated');
        H.IsEqual('2025-01-04', Format(D, 0, 9));
    end;

    [Test]
    procedure Date_Used_FourDigitYear()
    var
        D: Date;
    begin
        if not Evaluate(D, '01/04/2025 12:00 PM') then
            Error('not evaluated');
        H.IsEqual('2025-01-04', Format(D, 0, 9));
    end;

    [Test]
    procedure Date_Statement_Pm1200()
    var
        D: Date;
    begin
        Evaluate(D, '01/04/25 12:00 PM');
        H.IsEqual('2025-01-04', Format(D, 0, 9));
    end;

    [Test]
    procedure Date_Rejected_Day30()
    var
        D: Date;
    begin
        ClearLastError();
        if Evaluate(D, '02/30/25') then
            Error('evaluated');
        H.IsEqual('Evaluate', GetLastErrorCode());
    end;

    [Test]
    procedure Date_Rejected_Month13_WithTime()
    var
        D: Date;
    begin
        ClearLastError();
        if Evaluate(D, '13/04/25 12:00 PM') then
            Error('evaluated');
        H.IsEqual('Evaluate', GetLastErrorCode());
    end;

    [Test]
    procedure DateTime_Used_T1200()
    var
        DT: DateTime;
    begin
        if not Evaluate(DT, '01/04/25T12:00') then
            Error('not evaluated');
        H.IsEqual('2025-01-04', Format(DT2Date(DT), 0, 9));
    end;

    [Test]
    procedure DateTime_Rejected_Pm1300()
    var
        DT: DateTime;
    begin
        ClearLastError();
        if Evaluate(DT, '01/04/25 13:00 PM') then
            Error('evaluated');
        H.IsEqual('DateInvalid', GetLastErrorCode());
    end;

    [Test]
    procedure DateTime_Rejected_Month00()
    var
        DT: DateTime;
    begin
        ClearLastError();
        if Evaluate(DT, '00/01/25') then
            Error('evaluated');
        H.IsEqual('Evaluate', GetLastErrorCode());
    end;

    [Test]
    procedure Number_Option()
    var
        O: Option Zero,One,Two;
    begin
        O := O::Two;
        H.IsEqual('2|', Format(O, 0, '<Number>') + '|');
        H.IsEqual('2    |', Format(O, 0, '<Number,5>') + '|');
    end;

    [Test]
    procedure Number_InLength()
    var
        R: Record "NBR Option Row";
    begin
        R.Capt := R.Capt::Closed;
        H.IsEqual('2    |', Format(R.Capt, 5, '<Number>') + '|');
    end;

    [Test]
    procedure Number_Enum()
    var
        E: Enum "NBR Option Kind";
    begin
        E := E::Seventh;
        H.IsEqual('7', Format(E, 0, '<Number>'));
    end;

    [Test]
    procedure Variant_Assigned_Text()
    var
        R: Record "NBR Option Row";
        V: Variant;
    begin
        R.Capt := R.Capt::Closed;
        V := R.Capt;
        H.IsEqual('Closed Cap', Format(V));
        H.IsEqual('Closed Cap', Format(V, 0, 1));
    end;

    [Test]
    procedure Variant_Assigned_InLength()
    var
        R: Record "NBR Option Row";
        V: Variant;
    begin
        R.Capt := R.Capt::Open;
        V := R.Capt;
        H.IsEqual('Open ', Format(V, 5));
        H.IsEqual('Open Cap', Format(V, 0, '<Text>'));
    end;

    [Test]
    procedure Variant_CodeunitParameter()
    var
        R: Record "NBR Option Row";
    begin
        R.Capt := R.Capt::Closed;
        H.IsEqual('Closed Cap', H.Shown(R.Capt));
    end;

    [Test]
    procedure Validate_CaptionOtherCase()
    var
        R: Record "NBR Option Row";
        RR: RecordRef;
        FR: FieldRef;
    begin
        R.Init();
        RR.GetTable(R);
        FR := RR.Field(2);
        asserterror FR.Validate('closed cap');
        H.ErrorIs('The value "closed cap" can''t be evaluated into type Option.', 'Evaluate:Format');
    end;

    [Test]
    procedure Validate_Negative()
    var
        R: Record "NBR Option Row";
        RR: RecordRef;
        FR: FieldRef;
    begin
        RR.GetTable(R);
        FR := RR.Field(2);
        FR.Validate('-1');
        H.IsEqual('-1', Format(FR.Value, 0, 2));
    end;

    [Test]
    procedure Validate_PlainName()
    var
        R: Record "NBR Option Row";
        RR: RecordRef;
        FR: FieldRef;
    begin
        R.Init();
        RR.GetTable(R);
        FR := RR.Field(3);
        asserterror FR.Validate('Closed');
        H.ErrorIs('The value "Closed" can''t be evaluated into type Option.', 'Evaluate:Format');
    end;

    [Test]
    procedure Validate_EnumCaption()
    var
        R: Record "NBR Option Row";
        RR: RecordRef;
        FR: FieldRef;
    begin
        R.Init();
        RR.GetTable(R);
        FR := RR.Field(5);
        asserterror FR.Validate('Seventh Cap');
        H.ErrorIs('The value "Seventh Cap" can''t be evaluated into type Option.', 'Evaluate:Format');
    end;

    [Test]
    procedure Assign_EnumName()
    var
        R: Record "NBR Option Row";
        RR: RecordRef;
        FR: FieldRef;
    begin
        R.Init();
        RR.GetTable(R);
        FR := RR.Field(5);
        asserterror FR.Value := 'Seventh';
        H.ErrorIs('The value "Seventh" can''t be evaluated into type Option.', 'Evaluate:Format');
    end;

    [Test]
    procedure Filter_BlankFirst_Range()
    var
        R: Record "NBR Option Row";
    begin
        H.Fill();
        R.SetFilter(Capt, 'Open Cap..Closed Cap');
        H.IsEqual('2', Format(R.Count()));
    end;

    [Test]
    procedure Filter_BlankFirst_NotEqual()
    var
        R: Record "NBR Option Row";
    begin
        H.Fill();
        R.SetFilter(Capt, '<>Closed Cap');
        H.IsEqual('2', Format(R.Count()));
    end;

    [Test]
    procedure Filter_BlankFirst_OtherCase()
    var
        R: Record "NBR Option Row";
    begin
        H.Fill();
        R.SetFilter(Capt, 'closed cap');
        H.IsEqual('1', Format(R.Count()));
    end;

    [Test]
    procedure Filter_BlankFirst_List()
    var
        R: Record "NBR Option Row";
    begin
        H.Fill();
        R.SetFilter(Capt, 'Open Cap|Closed Cap');
        H.IsEqual('2', Format(R.Count()));
    end;

    [Test]
    procedure Filter_FieldRef_Caption()
    var
        RR: RecordRef;
        FR: FieldRef;
    begin
        H.Fill();
        RR.Open(Database::"NBR Option Row");
        FR := RR.Field(2);
        FR.SetFilter('Closed Cap');
        H.IsEqual('1', Format(RR.Count()));
    end;

    [Test]
    procedure Filter_BlankFirst_Unknown()
    var
        R: Record "NBR Option Row";
    begin
        asserterror R.SetFilter(Capt, 'Nonsense');
        H.ErrorIs('The filter "Nonsense" is not valid for the Capt field on the NBR Option Row table. ''Nonsense'' is not an option. The existing options are:  ,Open Cap,Closed Cap', 'Filter:CSide');
    end;

    [Test]
    procedure Filter_Plain_UnknownWords()
    var
        R: Record "NBR Option Row";
    begin
        asserterror R.SetFilter(Plain, 'Closed Cap');
        H.ErrorIs('The filter "Closed Cap" is not valid for the Plain field on the NBR Option Row table. ''Closed Cap'' is not an option. The existing options are:  ,Open,Closed', 'Filter:CSide');
    end;

    [Test]
    procedure Filter_FieldRef_Unknown()
    var
        RR: RecordRef;
        FR: FieldRef;
    begin
        RR.Open(Database::"NBR Option Row");
        FR := RR.Field(2);
        asserterror FR.SetFilter('Nonsense');
        H.ErrorIs('The filter "Nonsense" is not valid for the Capt field on the NBR Option Row table. ''Nonsense'' is not an option. The existing options are:  ,Open Cap,Closed Cap', 'Filter:CSide');
    end;
}

codeunit 50104 "NBR Option Open"
{
    Subtype = Test;

    var
        H: Codeunit "NBR Option Helper";

    [Test]
    procedure Date_Used_OneDigit_Pm1200()
    var
        D: Date;
    begin
        if not Evaluate(D, '1/4/25 12:00 PM') then
            Error('not evaluated');
        H.IsEqual('2025-01-04', Format(D, 0, 9));
    end;

    [Test]
    procedure Date_Statement_Am0120()
    var
        D: Date;
    begin
        Evaluate(D, '01/04/25 1:20 AM');
        H.IsEqual('2025-01-04', Format(D, 0, 9));
    end;

    [Test]
    procedure Date_Statement_OneDigit()
    var
        D: Date;
    begin
        Evaluate(D, '1/4/25 1:20 AM');
        H.IsEqual('2025-01-04', Format(D, 0, 9));
    end;

    [Test]
    procedure Date_Rejected_Day30_WithTime()
    var
        D: Date;
    begin
        ClearLastError();
        if Evaluate(D, '02/30/25 12:00 PM') then
            Error('evaluated');
        H.IsEqual('Evaluate', GetLastErrorCode());
    end;

    [Test]
    procedure DateTime_Rejected_Month00_WithTime()
    var
        DT: DateTime;
    begin
        ClearLastError();
        if Evaluate(DT, '00/01/25 12:00 PM') then
            Error('evaluated');
        H.IsEqual('Evaluate', GetLastErrorCode());
    end;

    [Test]
    procedure DateTime_Statement_T1200()
    var
        DT: DateTime;
    begin
        Evaluate(DT, '01/04/25T12:00');
        H.IsEqual('2025-01-04', Format(DT2Date(DT), 0, 9));
    end;

    [Test]
    procedure Number_Negative()
    var
        O: Option Zero,One,Two;
    begin
        O := -1;
        H.IsEqual('-1', Format(O, 0, '<Number>'));
    end;

    [Test]
    procedure Number_BesideText()
    var
        O: Option Zero,One,Two;
    begin
        O := O::Two;
        H.IsEqual('x2', Format(O, 0, 'x<Number>'));
    end;

    [Test]
    procedure Number_Twice()
    var
        O: Option Zero,One,Two;
    begin
        O := O::Two;
        H.IsEqual('22', Format(O, 0, '<Number><Number>'));
    end;

    [Test]
    procedure Variant_LocalParameter()
    var
        R: Record "NBR Option Row";
    begin
        R.Capt := R.Capt::Closed;
        H.IsEqual('Closed Cap', LocalShown(R.Capt));
    end;

    [Test]
    procedure Variant_CodeunitParameter_InLength()
    var
        R: Record "NBR Option Row";
    begin
        R.Capt := R.Capt::Open;
        H.IsEqual('Open ', H.ShownInLength(R.Capt));
    end;

    [Test]
    procedure Variant_CodeunitParameter_Number()
    var
        R: Record "NBR Option Row";
    begin
        R.Capt := R.Capt::Closed;
        H.IsEqual('2    |', H.ShownNumber(R.Capt));
    end;

    [Test]
    procedure Validate_PlainOtherCase()
    var
        R: Record "NBR Option Row";
        RR: RecordRef;
        FR: FieldRef;
    begin
        R.Init();
        RR.GetTable(R);
        FR := RR.Field(3);
        asserterror FR.Validate('closed');
        H.ErrorIs('The value "closed" can''t be evaluated into type Option.', 'Evaluate:Format');
    end;

    [Test]
    procedure Validate_PlainBlank()
    var
        R: Record "NBR Option Row";
        RR: RecordRef;
        FR: FieldRef;
    begin
        R.Init();
        RR.GetTable(R);
        FR := RR.Field(3);
        asserterror FR.Validate(' ');
        H.ErrorIs('The value " " can''t be evaluated into type Option.', 'Evaluate:Format');
    end;

    [Test]
    procedure Validate_PlainNegative()
    var
        R: Record "NBR Option Row";
        RR: RecordRef;
        FR: FieldRef;
    begin
        RR.GetTable(R);
        FR := RR.Field(3);
        FR.Validate('-1');
        H.IsEqual('-1', Format(FR.Value, 0, 2));
    end;

    [Test]
    procedure Validate_EnumOtherCase()
    var
        R: Record "NBR Option Row";
        RR: RecordRef;
        FR: FieldRef;
    begin
        R.Init();
        RR.GetTable(R);
        FR := RR.Field(5);
        asserterror FR.Validate('seventh cap');
        H.ErrorIs('The value "seventh cap" can''t be evaluated into type Option.', 'Evaluate:Format');
    end;

    [Test]
    procedure Assign_EnumOtherCase()
    var
        R: Record "NBR Option Row";
        RR: RecordRef;
        FR: FieldRef;
    begin
        R.Init();
        RR.GetTable(R);
        FR := RR.Field(5);
        asserterror FR.Value := 'seventh';
        H.ErrorIs('The value "seventh" can''t be evaluated into type Option.', 'Evaluate:Format');
    end;

    [Test]
    procedure Filter_Size_Range()
    var
        R: Record "NBR Option Row";
    begin
        H.Fill();
        R.SetFilter(Size, 'Medium Cap..Large Cap');
        H.IsEqual('2', Format(R.Count()));
    end;

    [Test]
    procedure Filter_Size_OtherCase()
    var
        R: Record "NBR Option Row";
    begin
        H.Fill();
        R.SetFilter(Size, 'large cap');
        H.IsEqual('1', Format(R.Count()));
    end;

    [Test]
    procedure Filter_BlankFirst_OtherCaseList()
    var
        R: Record "NBR Option Row";
    begin
        H.Fill();
        R.SetFilter(Capt, 'open cap|closed cap');
        H.IsEqual('2', Format(R.Count()));
    end;

    [Test]
    procedure Filter_FieldRef_Range()
    var
        RR: RecordRef;
        FR: FieldRef;
    begin
        H.Fill();
        RR.Open(Database::"NBR Option Row");
        FR := RR.Field(2);
        FR.SetFilter('Open Cap..Closed Cap');
        H.IsEqual('2', Format(RR.Count()));
    end;

    [Test]
    procedure Filter_FieldRef_OtherCase()
    var
        RR: RecordRef;
        FR: FieldRef;
    begin
        H.Fill();
        RR.Open(Database::"NBR Option Row");
        FR := RR.Field(2);
        FR.SetFilter('closed cap');
        H.IsEqual('1', Format(RR.Count()));
    end;

    [Test]
    procedure Filter_FieldRef_Size()
    var
        RR: RecordRef;
        FR: FieldRef;
    begin
        H.Fill();
        RR.Open(Database::"NBR Option Row");
        FR := RR.Field(4);
        FR.SetFilter('Large Cap');
        H.IsEqual('1', Format(RR.Count()));
    end;

    [Test]
    procedure Filter_FieldRef_PlainUnknown()
    var
        RR: RecordRef;
        FR: FieldRef;
    begin
        RR.Open(Database::"NBR Option Row");
        FR := RR.Field(3);
        asserterror FR.SetFilter('Nonsense');
        H.ErrorIs('The filter "Nonsense" is not valid for the Plain field on the NBR Option Row table. ''Nonsense'' is not an option. The existing options are:  ,Open,Closed', 'Filter:CSide');
    end;

    [Test]
    procedure Filter_FieldRef_SizeUnknown()
    var
        RR: RecordRef;
        FR: FieldRef;
    begin
        RR.Open(Database::"NBR Option Row");
        FR := RR.Field(4);
        asserterror FR.SetFilter('Nonsense');
        H.ErrorIs('The filter "Nonsense" is not valid for the Size field on the NBR Option Row table. ''Nonsense'' is not an option. The existing options are: Small Cap,Medium Cap,Large Cap', 'Filter:CSide');
    end;

    [Test]
    procedure DateTime_Statement_Pm1300()
    var
        DT: DateTime;
    begin
        asserterror Evaluate(DT, '01/04/25 13:00 PM');
        H.IsEqual('DateInvalid', GetLastErrorCode());
    end;

    [Test]
    procedure Date_Rejected_TextRead()
    var
        D: Date;
    begin
        if Evaluate(D, '02/30/25') then;
        H.IsEqual('The format of the Date', CopyStr(GetLastErrorText(), 1, 22));
    end;

    [Test]
    procedure Date_Used_Day32_Text()
    var
        D: Date;
    begin
        ClearLastError();
        if Evaluate(D, '01/32/25') then
            Error('evaluated');
        H.IsEqual('Evaluate', GetLastErrorCode());
        H.IsEqual('The format of the Date ''01/32/25''', CopyStr(GetLastErrorText(), 1, 33));
    end;

    [Test]
    procedure Date_Used_Month13_Noon()
    var
        D: Date;
    begin
        ClearLastError();
        if Evaluate(D, '13/04/25 noon') then
            Error('evaluated');
        H.IsEqual('Evaluate', GetLastErrorCode());
        H.IsEqual('The format of the Date ''13/04/25 noon''', CopyStr(GetLastErrorText(), 1, 38));
    end;

    [Test]
    procedure DateTime_Used_Month13_Noon()
    var
        DT: DateTime;
    begin
        ClearLastError();
        if Evaluate(DT, '13/04/25 noon') then
            Error('evaluated');
        H.IsEqual('Evaluate', GetLastErrorCode());
        H.IsEqual('The format of the Date ''13/04/25''', CopyStr(GetLastErrorText(), 1, 33));
    end;

    [Test]
    procedure DateTime_Used_H2500_Text()
    var
        DT: DateTime;
    begin
        ClearLastError();
        if Evaluate(DT, '01/04/25 25:00') then
            Error('evaluated');
        H.IsEqual('Evaluate', GetLastErrorCode());
        H.IsEqual('The value " 25:00" can''t be evaluated into type Time.', CopyStr(GetLastErrorText(), 1, 53));
    end;

    [Test]
    procedure DateTime_Used_OneDigit_Pm1300()
    var
        DT: DateTime;
    begin
        ClearLastError();
        if Evaluate(DT, '1/4/25 13:00 PM') then
            Error('evaluated');
        H.IsEqual('DateInvalid', GetLastErrorCode());
        H.IsEqual('The date is not valid.', CopyStr(GetLastErrorText(), 1, 22));
    end;

    [Test]
    procedure Date_Used_OneDigit_Noon()
    var
        D: Date;
    begin
        if not Evaluate(D, '1/4/25 noon') then
            Error('not evaluated');
        H.IsEqual('2025-01-04', Format(D, 0, 9));
    end;

    [Test]
    procedure Date_Used_OtherMinute()
    var
        D: Date;
    begin
        if not Evaluate(D, '01/04/25 11:59 PM') then
            Error('not evaluated');
        H.IsEqual('2025-01-04', Format(D, 0, 9));
    end;

    [Test]
    procedure Date_Used_FourDigitYear_Month13()
    var
        D: Date;
    begin
        if Evaluate(D, '13/04/2025 noon') then
            Error('evaluated');
    end;

    [Test]
    procedure DateTime_Used_Noon_NoLastError()
    var
        DT: DateTime;
    begin
        ClearLastError();
        if Evaluate(DT, '01/04/25 noon') then
            Error('evaluated');
        H.IsEqual('', GetLastErrorText());
    end;

    [Test]
    procedure Date_Used_Am0120()
    var
        D: Date;
    begin
        if not Evaluate(D, '01/04/25 1:20 AM') then
            Error('not evaluated');
        H.IsEqual('2025-01-04', Format(D, 0, 9));
    end;

    [Test]
    procedure Number_Action()
    var
        A: Action;
    begin
        A := Action::OK;
        H.IsEqual('1', Format(A, 0, '<Number>'));
    end;

    [Test]
    procedure Number_FieldClass()
    var
        C: FieldClass;
    begin
        C := FieldClass::FlowField;
        H.IsEqual('1', Format(C, 0, '<Number>'));
    end;

    [Test]
    procedure Number_NoMember()
    var
        O: Option Small,Medium,Large;
    begin
        O := 99;
        H.IsEqual('99', Format(O, 0, '<Number>'));
    end;

    [Test]
    procedure Number_EnumNoMember()
    var
        E: Enum "NBR Option Kind";
    begin
        E := Enum::"NBR Option Kind".FromInteger(99);
        H.IsEqual('99', Format(E, 0, '<Number>'));
    end;

    [Test]
    procedure Filter_BlankFirst_BlankInList()
    var
        R: Record "NBR Option Row";
    begin
        H.Fill();
        R.SetFilter(Capt, 'Open Cap | Closed Cap');
        H.IsEqual('2', Format(R.Count()));
    end;

    [Test]
    procedure Filter_BlankFirst_BlankInRange()
    var
        R: Record "NBR Option Row";
    begin
        H.Fill();
        R.SetFilter(Capt, 'Open Cap .. Closed Cap');
        H.IsEqual('2', Format(R.Count()));
    end;

    [Test]
    procedure Filter_BlankFirst_BlankInNotEqual()
    var
        R: Record "NBR Option Row";
    begin
        H.Fill();
        R.SetFilter(Capt, '<> Closed Cap');
        H.IsEqual('2', Format(R.Count()));
    end;

    [Test]
    procedure Filter_BlankFirst_BlankInEnds()
    var
        R: Record "NBR Option Row";
    begin
        H.Fill();
        R.SetFilter(Capt, ' Closed Cap ');
        H.IsEqual('1', Format(R.Count()));
    end;

    [Test]
    procedure Validate_CaptionNoBlankMember()
    var
        R: Record "NBR Option Row";
        RR: RecordRef;
        FR: FieldRef;
    begin
        R.Init();
        RR.GetTable(R);
        FR := RR.Field(4);
        asserterror FR.Validate('Large Cap');
        H.ErrorIs('The value "Large Cap" can''t be evaluated into type Option.', 'Evaluate:Format');
    end;

    [Test]
    procedure Validate_CaptionNoBlankMember_Negative()
    var
        R: Record "NBR Option Row";
        RR: RecordRef;
        FR: FieldRef;
    begin
        R.Init();
        RR.GetTable(R);
        FR := RR.Field(4);
        FR.Validate('-1');
        RR.SetTable(R);
        H.IsEqual('-1', Format(R.Size, 0, 9));
    end;

    [Test]
    procedure Date_Used_Month13_Noon_Code()
    var
        D: Date;
    begin
        ClearLastError();
        if Evaluate(D, '13/04/25 noon') then
            Error('evaluated');
        H.IsEqual('Evaluate', GetLastErrorCode());
    end;

    [Test]
    procedure DateTime_Used_Month13_T1200_Code()
    var
        DT: DateTime;
    begin
        ClearLastError();
        if Evaluate(DT, '13/04/25T12:00') then
            Error('evaluated');
        H.IsEqual('Evaluate', GetLastErrorCode());
    end;

    [Test]
    procedure Date_Statement_Month13_Noon()
    var
        D: Date;
    begin
        asserterror Evaluate(D, '13/04/25 noon');
        H.IsEqual('Evaluate', GetLastErrorCode());
    end;

    [Test]
    procedure DateTime_Statement_Month13_Noon()
    var
        DT: DateTime;
    begin
        asserterror Evaluate(DT, '13/04/25 noon');
        H.IsEqual('Evaluate', GetLastErrorCode());
    end;

    [Test]
    procedure DateTime_Used_OneDigit_H2500_Code()
    var
        DT: DateTime;
    begin
        ClearLastError();
        if Evaluate(DT, '1/4/25 25:00') then
            Error('evaluated');
        H.IsEqual('Evaluate', GetLastErrorCode());
    end;

    [Test]
    procedure Date_Used_Year1700()
    var
        D: Date;
    begin
        if Evaluate(D, '01/04/1700 noon') then
            H.IsEqual('1700-01-04', Format(D, 0, 9));
    end;

    local procedure LocalShown(V: Variant): Text
    begin
        exit(Format(V));
    end;

    [Test]
    procedure Filter_BlankMiddle_OtherCase()
    var
        R: Record "NBR Option Row";
    begin
        H.Fill();
        R.SetFilter(Mid, 'closed cap');
        H.IsEqual('1', Format(R.Count()));
    end;

    [Test]
    procedure Filter_BlankMiddle_Range()
    var
        R: Record "NBR Option Row";
    begin
        H.Fill();
        R.SetFilter(Mid, 'Open Cap..Closed Cap');
        H.IsEqual('3', Format(R.Count()));
    end;

    [Test]
    procedure Filter_BlankMiddle_NotEqual()
    var
        R: Record "NBR Option Row";
    begin
        H.Fill();
        R.SetFilter(Mid, '<>Closed Cap');
        H.IsEqual('2', Format(R.Count()));
    end;

    [Test]
    procedure Filter_BlankMiddle_Caption()
    var
        R: Record "NBR Option Row";
    begin
        H.Fill();
        R.SetFilter(Mid, 'Closed Cap');
        H.IsEqual('1', Format(R.Count()));
    end;

    [Test]
    procedure Filter_BlankMiddle_Unknown()
    var
        R: Record "NBR Option Row";
    begin
        asserterror R.SetFilter(Mid, 'Nonsense');
        H.ErrorIs('The filter "Nonsense" is not valid for the Mid field on the NBR Option Row table. ''Nonsense'' is not an option. The existing options are: Open Cap, ,Closed Cap', 'Filter:CSide');
    end;

    [Test]
    procedure Filter_BlankMiddle_FieldRef_Unknown()
    var
        RR: RecordRef;
        FR: FieldRef;
    begin
        RR.Open(Database::"NBR Option Row");
        FR := RR.Field(6);
        asserterror FR.SetFilter('Nonsense');
        H.ErrorIs('The filter "Nonsense" is not valid for the Mid field on the NBR Option Row table. ''Nonsense'' is not an option. The existing options are: Open Cap, ,Closed Cap', 'Filter:CSide');
    end;

    [Test]
    procedure Filter_BlankMiddle_FieldRef_Caption()
    var
        RR: RecordRef;
        FR: FieldRef;
    begin
        H.Fill();
        RR.Open(Database::"NBR Option Row");
        FR := RR.Field(6);
        FR.SetFilter('Closed Cap');
        H.IsEqual('1', Format(RR.Count()));
    end;

    [Test]
    procedure Validate_BlankMiddle_Caption()
    var
        RR: RecordRef;
        FR: FieldRef;
    begin
        RR.Open(Database::"NBR Option Row");
        FR := RR.Field(6);
        asserterror FR.Validate('Closed Cap');
    end;

    [Test]
    procedure Validate_BlankMiddle_Name()
    var
        RR: RecordRef;
        FR: FieldRef;
    begin
        RR.Open(Database::"NBR Option Row");
        FR := RR.Field(6);
        asserterror FR.Validate('closed');
    end;

    [Test]
    procedure Validate_BlankMiddle_Negative()
    var
        RR: RecordRef;
        FR: FieldRef;
    begin
        RR.Open(Database::"NBR Option Row");
        FR := RR.Field(6);
        FR.Validate('-1');
    end;

    [Test]
    procedure Validate_BareName()
    var
        RR: RecordRef;
        FR: FieldRef;
    begin
        RR.Open(Database::"NBR Option Row");
        FR := RR.Field(7);
        asserterror FR.Validate('Small');
    end;

    [Test]
    procedure Validate_EnumWithBlank_Name()
    var
        RR: RecordRef;
        FR: FieldRef;
    begin
        RR.Open(Database::"NBR Option Row");
        FR := RR.Field(8);
        asserterror FR.Validate('Tight');
    end;

    [Test]
    procedure Assign_EnumWithBlank_Caption()
    var
        RR: RecordRef;
        FR: FieldRef;
    begin
        RR.Open(Database::"NBR Option Row");
        FR := RR.Field(8);
        asserterror FR.Value := 'Tight Cap';
    end;

    [Test]
    procedure Number_SystemTableOption()
    var
        U: Record User;
    begin
        U.State := U.State::Disabled;
        H.IsEqual('1', Format(U.State, 0, '<Number>'));
    end;
}

codeunit 50105 "NBR Option Refused"
{
    Subtype = Test;

    var
        H: Codeunit "NBR Option Helper";

    [Test]
    procedure Number_NegativeLength()
    var
        O: Option Zero,One,Two;
    begin
        O := O::Two;
        H.IsEqual('2', Format(O, -5, '<Number>'));
    end;

    [Test]
    procedure Number_WidthInLength()
    var
        O: Option Zero,One,Two;
    begin
        O := O::Two;
        H.IsEqual('2  ', Format(O, 3, '<Number,5>'));
    end;

    [Test]
    procedure Validate_Danish()
    var
        R: Record "NBR Option Row";
        RR: RecordRef;
        FR: FieldRef;
    begin
        GlobalLanguage(1030);
        RR.GetTable(R);
        FR := RR.Field(2);
        asserterror FR.Validate('Closed');
        GlobalLanguage(1033);
    end;

    [Test]
    procedure Filter_BlankFirst_UnknownInList()
    var
        R: Record "NBR Option Row";
    begin
        asserterror R.SetFilter(Capt, 'Open Cap|Nonsense');
        H.ErrorIs('The filter "Open Cap|Nonsense" is not valid for the Capt field on the NBR Option Row table. ''Open Cap|Nonsense'' is not an option. The existing options are:  ,Open Cap,Closed Cap', 'Filter:CSide');
    end;

    [Test]
    procedure Filter_BlankFirst_Danish()
    var
        R: Record "NBR Option Row";
    begin
        H.Fill();
        GlobalLanguage(1030);
        asserterror R.SetFilter(Capt, 'Open Cap..Closed Cap');
        GlobalLanguage(1033);
    end;
}

codeunit 50107 "NBR Option Rejected"
{
    Subtype = Test;

    [Test]
    procedure Date_Used_Day32()
    var
        D: Date;
    begin
        if Evaluate(D, '01/32/25') then
            Error('evaluated');
    end;

    [Test]
    procedure Date_Used_Day00()
    var
        D: Date;
    begin
        if Evaluate(D, '01/00/25') then
            Error('evaluated');
    end;

    [Test]
    procedure Date_Used_Month13_H2500()
    var
        D: Date;
    begin
        if Evaluate(D, '13/04/25 25:00') then
            Error('evaluated');
    end;

    [Test]
    procedure DateTime_Used_Day32()
    var
        D: DateTime;
    begin
        if Evaluate(D, '01/32/25') then
            Error('evaluated');
    end;

    [Test]
    procedure DateTime_Used_Month13_Noon()
    var
        D: DateTime;
    begin
        if Evaluate(D, '13/04/25 noon') then
            Error('evaluated');
    end;

    [Test]
    procedure DateTime_Used_Day32_Pm1200()
    var
        D: DateTime;
    begin
        if Evaluate(D, '01/32/25 12:00 PM') then
            Error('evaluated');
    end;

    [Test]
    procedure DateTime_Used_OneDigit_H2500()
    var
        D: DateTime;
    begin
        if Evaluate(D, '1/4/25 25:00') then
            Error('evaluated');
    end;

    [Test]
    procedure DateTime_Used_OneDigit_Pm1300()
    var
        D: DateTime;
    begin
        if Evaluate(D, '1/4/25 13:00 PM') then
            Error('evaluated');
    end;

    [Test]
    procedure DateTime_Used_FourDigitYear_H2500()
    var
        D: DateTime;
    begin
        if Evaluate(D, '01/04/2025 25:00') then
            Error('evaluated');
    end;

    [Test]
    procedure Date_Statement_Month13_H2500()
    var
        D: Date;
    begin
        asserterror Evaluate(D, '13/04/25 25:00');
        if StrPos(GetLastErrorText(), 'The format of the Date ') <> 1 then
            Error('got [%1]', GetLastErrorText());
    end;

    [Test]
    procedure DateTime_Statement_Month13_Noon()
    var
        D: DateTime;
    begin
        asserterror Evaluate(D, '13/04/25 noon');
        if StrPos(GetLastErrorText(), 'The value "') <> 1 then
            Error('got [%1]', GetLastErrorText());
    end;

    [Test]
    procedure DateTime_Statement_OneDigit_H2500()
    var
        D: DateTime;
    begin
        asserterror Evaluate(D, '1/4/25 25:00');
        if StrPos(GetLastErrorText(), 'The value "') <> 1 then
            Error('got [%1]', GetLastErrorText());
    end;

    [Test]
    procedure DateTime_Statement_FourDigitYear_H2500()
    var
        D: DateTime;
    begin
        asserterror Evaluate(D, '01/04/2025 25:00');
        if StrPos(GetLastErrorText(), 'The value "') <> 1 then
            Error('got [%1]', GetLastErrorText());
    end;
}
