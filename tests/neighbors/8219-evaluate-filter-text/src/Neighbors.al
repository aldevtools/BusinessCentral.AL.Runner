table 50100 "EFT Row"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; Dec; Decimal) { }
        field(3; "Dec Quoted"; Decimal) { }
        field(4; Int; Integer) { }
        field(5; Big; BigInteger) { }
    }
    keys { key(PK; Id) { Clustered = true; } }

    procedure IntoOwn(): Boolean
    begin
        exit(Evaluate(Dec, '<300') or Evaluate(Rec.Int, '<300'));
    end;

    procedure IntoXRec(): Boolean
    begin
        exit(Evaluate(xRec.Dec, '<300'));
    end;
}

page 50103 "EFT Card"
{
    SourceTable = "EFT Row";

    procedure IntoRec(): Boolean
    begin
        exit(Evaluate(Rec.Dec, '<300'));
    end;

    procedure IntoXRec(): Boolean
    begin
        exit(Evaluate(xRec.Dec, '<300'));
    end;
}

report 50104 "EFT Report"
{
    ProcessingOnly = true;

    dataset
    {
        dataitem(Item; "EFT Row") { }
    }

    procedure IntoDataItem(): Boolean
    begin
        exit(Evaluate(Item.Dec, '<300'));
    end;
}

codeunit 50101 "EFT On Run"
{
    var
        Result: Text;

    trigger OnRun()
    var
        D: Decimal;
    begin
        D := 7;
        Result := Format(Evaluate(D, '<300')) + ' ' + Format(D, 0, 9);
    end;

    procedure Get(): Text
    begin
        exit(Result);
    end;
}

codeunit 50102 "EFT Tests"
{
    Subtype = Test;

    var
        GlobalRow: Record "EFT Row";
        GlobalDec: Decimal;
        GlobalInt: Integer;

    local procedure Same(Expected: Text; Actual: Text)
    begin
        if Expected <> Actual then
            Error('expected [%1], got [%2]', Expected, Actual);
    end;

    // A text into the three number types, both forms.
    local procedure Rejected(T: Text)
    begin
        RejectedDecimal(T);
        RejectedInteger(T);
        RejectedBigInteger(T);
    end;

    local procedure RejectedDecimal(T: Text)
    var
        D: Decimal;
    begin
        D := 7;
        Same('No 7', Format(Evaluate(D, T)) + ' ' + Format(D, 0, 9));
        asserterror Evaluate(D, T);
        Same('The value "' + T + '" can''t be evaluated into type Decimal.', GetLastErrorText());
        Same('Evaluate', GetLastErrorCode());
        Same('7', Format(D, 0, 9));
    end;

    local procedure RejectedInteger(T: Text)
    var
        I: Integer;
    begin
        I := 7;
        Same('No 7', Format(Evaluate(I, T)) + ' ' + Format(I, 0, 9));
        asserterror Evaluate(I, T);
        Same('The value "' + T + '" can''t be evaluated into type Integer.', GetLastErrorText());
        Same('Evaluate', GetLastErrorCode());
        Same('7', Format(I, 0, 9));
    end;

    local procedure RejectedBigInteger(T: Text)
    var
        B: BigInteger;
    begin
        B := 7;
        Same('No 7', Format(Evaluate(B, T)) + ' ' + Format(B, 0, 9));
        asserterror Evaluate(B, T);
        Same('The value "' + T + '" can''t be evaluated into type BigInteger.', GetLastErrorText());
        Same('Evaluate', GetLastErrorCode());
        Same('7', Format(B, 0, 9));
    end;

    local procedure IntoVar(var D: Decimal): Boolean
    begin
        exit(Evaluate(D, '<300'));
    end;

    local procedure IntoValue(D: Decimal): Boolean
    begin
        exit(Evaluate(D, '<300'));
    end;

    local procedure IntoReturn() D: Decimal
    begin
        if Evaluate(D, '<300') then;
    end;

    local procedure IntoValueArray(A: array[2] of Decimal): Boolean
    begin
        exit(Evaluate(A[1], '<300'));
    end;

    local procedure IntoValueFieldRef(F: FieldRef): Boolean
    begin
        exit(Evaluate(F, '<300'));
    end;

    // Answered by main.
    [Test]
    procedure Main_BlankInside()
    begin
        RejectedDecimal('< 300');
    end;

    [Test]
    procedure Main_Equal_Decimal()
    begin
        RejectedDecimal('=300');
    end;

    [Test]
    procedure Main_Star_Integer()
    begin
        RejectedInteger('300*');
    end;

    [Test]
    procedure Main_Range_BigInteger()
    begin
        RejectedBigInteger('300..400');
    end;

    [Test]
    procedure Main_NumbersRead()
    var
        D: Decimal;
        I: Integer;
        B: BigInteger;
    begin
        Evaluate(D, '1,234.5');
        Evaluate(I, ' 300');
        Evaluate(B, '300 ');
        Same('1234.5 300 300', Format(D, 0, 9) + ' ' + Format(I, 0, 9) + ' ' + Format(B, 0, 9));
    end;

    [Test]
    procedure Main_LastErrorAfterUsedFalse_EqualIntoDecimal()
    var
        D: Decimal;
    begin
        ClearLastError();
        if Evaluate(D, '=300') then;
        Same('', GetLastErrorText());
    end;

    // Served. They run before the refused ones: a test after a refused one is flagged `ran-after-refused-step`.
    [Test]
    procedure Text_Less()
    begin
        Rejected('<300');
    end;

    [Test]
    procedure Text_LessOtherNumber()
    begin
        Rejected('<500');
    end;

    [Test]
    procedure Text_NotZero()
    begin
        Rejected('<>0');
    end;

    [Test]
    procedure Text_GreaterOrEqual()
    begin
        Rejected('>=12345');
    end;

    [Test]
    procedure Text_LessAlone()
    begin
        Rejected('<');
    end;

    [Test]
    procedure Text_LessNegativeDecimal()
    begin
        Rejected('<-1.5');
        Rejected('<-12.75');
    end;

    [Test]
    procedure Text_NumberStar_BigInteger()
    begin
        RejectedBigInteger('42*');
    end;

    [Test]
    procedure Target_VarParameter()
    var
        D: Decimal;
    begin
        Same('No', Format(IntoVar(D)));
    end;

    [Test]
    procedure Target_VarParameterOfGlobal()
    begin
        GlobalDec := 7;
        Same('No 7', Format(IntoVar(GlobalDec)) + ' ' + Format(GlobalDec, 0, 9));
    end;

    [Test]
    procedure Target_QuotedField()
    var
        Row: Record "EFT Row";
    begin
        Row."Dec Quoted" := 7;
        Same('No 7', Format(Evaluate(Row."Dec Quoted", '<300')) + ' ' + Format(Row."Dec Quoted", 0, 9));
    end;

    [Test]
    procedure Target_TemporaryRecordField()
    var
        TempRow: Record "EFT Row" temporary;
    begin
        TempRow.Dec := 7;
        Same('No 7', Format(Evaluate(TempRow.Dec, '<300')) + ' ' + Format(TempRow.Dec, 0, 9));
    end;

    [Test]
    procedure Target_LocalOfTrigger()
    var
        OnRunner: Codeunit "EFT On Run";
    begin
        OnRunner.Run();
        Same('No 7', OnRunner.Get());
    end;

    [Test]
    procedure LastError_ClearedAfterUsedFalse()
    var
        D: Decimal;
    begin
        if Evaluate(D, '<300') then;
        ClearLastError();
        Same('', GetLastErrorText());
    end;

    [Test]
    procedure LastError_ReplacedAfterUsedFalse()
    var
        D: Decimal;
    begin
        if Evaluate(D, '<300') then;
        asserterror Error('later');
        Same('later', GetLastErrorText());
    end;

    [Test]
    procedure Text_GreaterAlone()
    begin
        RejectedDecimal('>');
    end;

    [Test]
    procedure Text_NotEqualAlone()
    begin
        RejectedDecimal('<>');
    end;

    [Test]
    procedure Text_LessDecimal()
    begin
        RejectedDecimal('<1.5');
    end;

    [Test]
    procedure Text_LessNegativeWhole()
    begin
        RejectedInteger('<-1');
    end;

    [Test]
    procedure Text_GreaterNegativeDecimal()
    begin
        RejectedDecimal('>-1.5');
    end;

    [Test]
    procedure Text_TenDigits()
    begin
        RejectedBigInteger('<1234567890');
    end;

    [Test]
    procedure Target_GlobalDecimal()
    begin
        Same('No', Format(Evaluate(GlobalDec, '<300')));
    end;

    [Test]
    procedure Target_GlobalInteger()
    begin
        Same('No', Format(Evaluate(GlobalInt, '<300')));
    end;

    [Test]
    procedure Target_ValueParameter()
    begin
        Same('No', Format(IntoValue(7)));
    end;

    [Test]
    procedure Target_NamedReturnValue()
    begin
        Same('0', Format(IntoReturn()));
    end;

    [Test]
    procedure Target_ArrayElement()
    var
        A: array[2] of Decimal;
    begin
        Same('No', Format(Evaluate(A[1], '<300')));
    end;

    [Test]
    procedure Target_IntegerField()
    var
        Row: Record "EFT Row";
    begin
        Same('No', Format(Evaluate(Row.Int, '<300')));
    end;

    [Test]
    procedure Target_BigIntegerField()
    var
        Row: Record "EFT Row";
    begin
        Same('No', Format(Evaluate(Row.Big, '<300')));
    end;

    [Test]
    procedure Target_FieldOfGlobalRecord()
    begin
        Same('No', Format(Evaluate(GlobalRow.Dec, '<300')));
    end;

    [Test]
    procedure Target_FieldOfRecordArray()
    var
        Rows: array[2] of Record "EFT Row";
    begin
        Same('No', Format(Evaluate(Rows[1].Dec, '<300')));
    end;

    [Test]
    procedure Target_FieldRef()
    var
        Row: Record "EFT Row";
        RecRef: RecordRef;
        FldRef: FieldRef;
    begin
        RecRef.GetTable(Row);
        FldRef := RecRef.Field(2);
        Same('No', Format(Evaluate(FldRef, '<300')));
    end;

    [Test]
    procedure LastErrorText_AfterUsedFalse()
    var
        D: Decimal;
    begin
        ClearLastError();
        if Evaluate(D, '<300') then;
        Same('', GetLastErrorText());
    end;

    [Test]
    procedure LastErrorCode_AfterUsedFalse()
    var
        D: Decimal;
    begin
        ClearLastError();
        if Evaluate(D, '<300') then;
        Same('', GetLastErrorCode());
    end;

    [Test]
    procedure Text_HundredDigits()
    begin
        Rejected('<' + PadStr('', 100, '9'));
    end;

    [Test]
    procedure Text_PastTheTypes()
    begin
        Rejected('<2147483648');
        Rejected('<9223372036854775808');
        Rejected('<79228162514264337593543950336');
    end;

    [Test]
    procedure Text_ZeroAndLeadingZeros()
    begin
        Rejected('<0');
        Rejected('<007');
        Rejected('<>-0.50');
    end;

    [Test]
    procedure LastError_EarlierStaysAfterUsedFalse()
    var
        D: Decimal;
    begin
        asserterror Error('earlier');
        if Evaluate(D, '<300') then;
        Same('earlier', GetLastErrorText());
    end;

    [Test]
    procedure Target_OwnFieldOfTable()
    var
        Row: Record "EFT Row";
    begin
        Same('No', Format(Row.IntoOwn()));
    end;

    // No cell measures these: main's refusal stays.
    [Test]
    procedure Text_BlankBefore()
    begin
        RejectedBigInteger(' <300');
    end;

    [Test]
    procedure Text_BlankAfter()
    begin
        RejectedInteger('<300 ');
    end;

    [Test]
    procedure Text_TwoFilters()
    begin
        RejectedDecimal('<300|>400');
    end;

    [Test]
    procedure Text_StarBefore_BigInteger()
    begin
        RejectedBigInteger('*300');
    end;

    [Test]
    procedure Text_Ampersand_BigInteger()
    begin
        RejectedBigInteger('&300');
    end;

    [Test]
    procedure Text_At_BigInteger()
    begin
        RejectedBigInteger('@300');
    end;

    [Test]
    procedure Text_Hash_BigInteger()
    begin
        RejectedBigInteger('#300');
    end;

    [Test]
    procedure Target_RecordIdKeyPart()
    var
        Rid: RecordId;
    begin
        Same('No', Format(Evaluate(Rid, 'EFT Row: <300')));
    end;

    [Test]
    procedure Number_Zero()
    var
        D: Decimal;
    begin
        Same('No', Format(Evaluate(D, '<300', 0)));
    end;

    [Test]
    procedure Number_Nine()
    var
        B: BigInteger;
    begin
        Same('No', Format(Evaluate(B, '<300', 9)));
    end;

    [Test]
    procedure Session_German()
    var
        D: Decimal;
        Ok: Boolean;
        Before: Integer;
    begin
        Before := GlobalLanguage();
        GlobalLanguage(1031);
        Ok := Evaluate(D, '<300');
        GlobalLanguage(Before);
        Same('No', Format(Ok));
    end;

    [Test]
    procedure Text_HundredAndOneDigits()
    begin
        RejectedDecimal('<' + PadStr('', 101, '9'));
    end;

    [Test]
    procedure Text_PlusSign()
    begin
        RejectedDecimal('<+300');
    end;

    [Test]
    procedure Text_PointAtTheEnd()
    begin
        RejectedDecimal('<300.');
    end;

    [Test]
    procedure Text_Grouping()
    begin
        RejectedDecimal('<1,000');
    end;

    [Test]
    procedure Text_OperatorAndStar()
    begin
        RejectedDecimal('<300*');
    end;

    [Test]
    procedure Target_ElementOfValueArray()
    var
        A: array[2] of Decimal;
    begin
        Same('No', Format(IntoValueArray(A)));
    end;

    [Test]
    procedure Target_FieldRefValueParameter()
    var
        Row: Record "EFT Row";
        RecRef: RecordRef;
    begin
        RecRef.GetTable(Row);
        Same('No', Format(IntoValueFieldRef(RecRef.Field(2))));
    end;

    [Test]
    procedure Target_XRecOfTable()
    var
        Row: Record "EFT Row";
    begin
        Same('No', Format(Row.IntoXRec()));
    end;

    [Test]
    procedure Target_RecOfPage()
    var
        Card: Page "EFT Card";
    begin
        Same('No', Format(Card.IntoRec()));
    end;

    [Test]
    procedure Target_XRecOfPage()
    var
        Card: Page "EFT Card";
    begin
        Same('No', Format(Card.IntoXRec()));
    end;

    [Test]
    procedure Target_ReportDataItem()
    var
        Rep: Report "EFT Report";
    begin
        Same('No', Format(Rep.IntoDataItem()));
    end;
}
