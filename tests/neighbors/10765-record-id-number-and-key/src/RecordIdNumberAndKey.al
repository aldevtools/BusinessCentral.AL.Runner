table 50100 "NBR Code"
{
    DataClassification = SystemMetadata;
    fields
    {
        field(1; F1; Code[20]) { }
        field(9; R; RecordId) { }
    }
    keys { key(PK; F1) { Clustered = true; } }
}

table 50101 "NBR Code Int"
{
    DataClassification = SystemMetadata;
    fields
    {
        field(1; F1; Code[20]) { }
        field(2; F2; Integer) { }
    }
    keys { key(PK; F1, F2) { Clustered = true; } }
}

table 50102 "NBR Decimal"
{
    DataClassification = SystemMetadata;
    fields
    {
        field(1; F1; Decimal) { }
    }
    keys { key(PK; F1) { Clustered = true; } }
}

table 50103 "NBR Int"
{
    DataClassification = SystemMetadata;
    fields
    {
        field(1; F1; Integer) { }
    }
    keys { key(PK; F1) { Clustered = true; } }
}

table 50104 "NBR Option Code"
{
    DataClassification = SystemMetadata;
    fields
    {
        field(1; F1; Option) { OptionMembers = Alpha,Beta; }
        field(2; F2; Code[20]) { }
    }
    keys { key(PK; F1, F2) { Clustered = true; } }
}

table 50105 "NBR Three Codes"
{
    DataClassification = SystemMetadata;
    fields
    {
        field(1; F1; Code[20]) { }
        field(2; F2; Code[20]) { }
        field(3; F3; Code[20]) { }
    }
    keys { key(PK; F1, F2, F3) { Clustered = true; } }
}

table 50106 "NBR Int Text"
{
    DataClassification = SystemMetadata;
    fields
    {
        field(1; F1; Integer) { }
        field(2; F2; Text[20]) { }
    }
    keys { key(PK; F1, F2) { Clustered = true; } }
}

table 50107 "NBR Date"
{
    DataClassification = SystemMetadata;
    fields
    {
        field(1; F1; Date) { }
    }
    keys { key(PK; F1) { Clustered = true; } }
}

table 50108 "NBR Boolean Code"
{
    DataClassification = SystemMetadata;
    fields
    {
        field(1; F1; Boolean) { }
        field(2; F2; Code[20]) { }
    }
    keys { key(PK; F1, F2) { Clustered = true; } }
}

codeunit 50110 "NBR RecordId Served"
{
    Subtype = Test;

    [Test]
    procedure Number_CodeKey()
    var
        R: RecordId;
    begin
        if not Evaluate(R, '50100: E1') then
            Error('not evaluated');
        if Format(R) <> 'NBR Code: E1' then
            Error('got [%1]', Format(R));
    end;

    [Test]
    procedure Number_Alone()
    var
        R: RecordId;
    begin
        if not Evaluate(R, '50100') then
            Error('not evaluated');
        if Format(R) <> 'NBR Code' then
            Error('got [%1]', Format(R));
    end;

    [Test]
    procedure Number_LeadingZero()
    var
        R: RecordId;
    begin
        if not Evaluate(R, '050100: E1') then
            Error('not evaluated');
        if Format(R) <> 'NBR Code: E1' then
            Error('got [%1]', Format(R));
    end;

    [Test]
    procedure Number_PlusSign()
    var
        R: RecordId;
    begin
        if not Evaluate(R, '+50100: E1') then
            Error('not evaluated');
        if Format(R) <> 'NBR Code: E1' then
            Error('got [%1]', Format(R));
    end;

    [Test]
    procedure Number_Quoted()
    var
        R: RecordId;
    begin
        if not Evaluate(R, '"50100": E1') then
            Error('not evaluated');
        if Format(R) <> 'NBR Code: E1' then
            Error('got [%1]', Format(R));
    end;

    [Test]
    procedure Number_CompositeKey()
    var
        R: RecordId;
    begin
        if not Evaluate(R, '50101: A,5') then
            Error('not evaluated');
        if Format(R) <> 'NBR Code Int: A,5' then
            Error('got [%1]', Format(R));
    end;

    [Test]
    procedure Number_FewerValues()
    var
        R: RecordId;
    begin
        if not Evaluate(R, '50101: A') then
            Error('not evaluated');
        if Format(R) <> 'NBR Code Int: A' then
            Error('got [%1]', Format(R));
    end;

    [Test]
    procedure Number_EmptyFirstValue()
    var
        R: RecordId;
    begin
        if not Evaluate(R, '50101: ,5') then
            Error('not evaluated');
        if Format(R) <> 'NBR Code Int: "",5' then
            Error('got [%1]', Format(R));
    end;

    [Test]
    procedure Name_EmptyFirstValue()
    var
        R: RecordId;
    begin
        if not Evaluate(R, 'NBR Code Int: ,5') then
            Error('not evaluated');
        if Format(R) <> 'NBR Code Int: "",5' then
            Error('got [%1]', Format(R));
    end;

    [Test]
    procedure Name_TrailingEmptyValue()
    var
        R: RecordId;
    begin
        if not Evaluate(R, 'NBR Code Int: A,5,') then
            Error('not evaluated');
        if Format(R) <> 'NBR Code Int: A,5' then
            Error('got [%1]', Format(R));
    end;

    [Test]
    procedure Name_DecimalWithComma()
    var
        R: RecordId;
    begin
        if not Evaluate(R, 'NBR Decimal: "1,000"') then
            Error('not evaluated');
        if Format(R) <> 'NBR Decimal: "1,000"' then
            Error('got [%1]', Format(R));
    end;

    [Test]
    procedure Number_DecimalWithComma()
    var
        R: RecordId;
    begin
        if not Evaluate(R, '50102: "1,000"') then
            Error('not evaluated');
        if Format(R) <> 'NBR Decimal: "1,000"' then
            Error('got [%1]', Format(R));
    end;

    [Test]
    procedure Number_OptionByName()
    var
        R: RecordId;
    begin
        if not Evaluate(R, '50104: Beta,A') then
            Error('not evaluated');
        if Format(R) <> 'NBR Option Code: Beta,A' then
            Error('got [%1]', Format(R));
    end;

    [Test]
    procedure Name_EmptyDate()
    var
        R: RecordId;
    begin
        if not Evaluate(R, 'NBR Date: ""') then
            Error('not evaluated');
        if Format(R) <> 'NBR Date: ""' then
            Error('got [%1]', Format(R));
    end;

    [Test]
    procedure Name_BooleanCode()
    var
        R: RecordId;
    begin
        if not Evaluate(R, 'NBR Boolean Code: Yes,A') then
            Error('not evaluated');
        if Format(R) <> 'NBR Boolean Code: Yes,A' then
            Error('got [%1]', Format(R));
    end;

    [Test]
    procedure Number_Format9()
    var
        R: RecordId;
    begin
        if not Evaluate(R, '50100: E1', 9) then
            Error('not evaluated');
        if Format(R) <> 'NBR Code: E1' then
            Error('got [%1]', Format(R));
    end;

    [Test]
    procedure Number_EqualsRecordId()
    var
        R: RecordId;
        Row: Record "NBR Code";
    begin
        Row.F1 := 'E1';
        Row.Insert();
        Evaluate(R, '50100: E1');
        if not Row.Get(R) then
            Error('not found');
        if R <> Row.RecordId() then
            Error('got [%1]', Format(R));
    end;

    [Test]
    procedure Number_BadKey_ErrorRead()
    var
        R: RecordId;
    begin
        ClearLastError();
        if Evaluate(R, '50103: abc') then
            Error('evaluated');
        if GetLastErrorText() <> 'The value "abc" can''t be evaluated into type Integer.' then
            Error('got [%1]', GetLastErrorText());
    end;

    [Test]
    procedure Name_UnclosedQuote_ErrorRead()
    var
        R: RecordId;
    begin
        ClearLastError();
        if Evaluate(R, 'NBR Code: "A') then
            Error('evaluated');
        if GetLastErrorText() <> 'The value "NBR Code: "A" can''t be evaluated into type RecordID.' then
            Error('got [%1]', GetLastErrorText());
    end;

    [Test]
    procedure RecordOfDecimalKey()
    var
        Row: Record "NBR Decimal";
    begin
        Row.F1 := 1000;
        if Format(Row.RecordId()) <> 'NBR Decimal: "1,000"' then
            Error('got [%1]', Format(Row.RecordId()));
    end;

    [Test]
    procedure Number_BlanksAroundValues()
    var
        R: RecordId;
    begin
        if not Evaluate(R, '50101:  A ,5') then
            Error('not evaluated');
        if Format(R) <> 'NBR Code Int: A,5' then
            Error('got [%1]', Format(R));
    end;
}

codeunit 50111 "NBR RecordId Unchanged"
{
    Subtype = Test;

    [Test]
    procedure Name_CodeKey()
    var
        R: RecordId;
    begin
        if not Evaluate(R, 'NBR Code: E1') then
            Error('not evaluated');
        if Format(R) <> 'NBR Code: E1' then
            Error('got [%1]', Format(R));
    end;

    [Test]
    procedure Name_CompositeKey()
    var
        R: RecordId;
    begin
        if not Evaluate(R, 'NBR Code Int: A,5') then
            Error('not evaluated');
        if Format(R) <> 'NBR Code Int: A,5' then
            Error('got [%1]', Format(R));
    end;

    [Test]
    procedure Number_TooManyValues()
    var
        R: RecordId;
    begin
        if Evaluate(R, '50101: A,5,6') then
            Error('evaluated to [%1]', Format(R));
    end;

    [Test]
    procedure Number_BadKey()
    var
        R: RecordId;
    begin
        if Evaluate(R, '50103: abc') then
            Error('evaluated to [%1]', Format(R));
    end;

    [Test]
    procedure Number_Decimal()
    var
        R: RecordId;
    begin
        if Evaluate(R, '50100.0: E1') then
            Error('evaluated to [%1]', Format(R));
    end;

    [Test]
    procedure Number_Negative()
    var
        R: RecordId;
    begin
        if Evaluate(R, '-50100: E1') then
            Error('evaluated to [%1]', Format(R));
    end;

    [Test]
    procedure Number_Zero()
    var
        R: RecordId;
    begin
        if Evaluate(R, '0: E1') then
            Error('evaluated to [%1]', Format(R));
    end;

    [Test]
    procedure Number_LayoutNotPinned()
    var
        R: RecordId;
    begin
        if Evaluate(R, '50106: 5,A') then
            Error('evaluated to [%1]', Format(R));
    end;

    [Test]
    procedure Name_LayoutNotPinned()
    var
        R: RecordId;
    begin
        if not Evaluate(R, 'NBR Int Text: 5,A') then
            Error('not evaluated');
        if Format(R) <> 'NBR Int Text: 5,A' then
            Error('got [%1]', Format(R));
    end;

    [Test]
    procedure Name_ThreeCodes_EmptyFirst()
    var
        R: RecordId;
    begin
        if not Evaluate(R, 'NBR Three Codes: ,B,C') then
            Error('not evaluated');
        if Format(R) <> 'NBR Three Codes: "",B,C' then
            Error('got [%1]', Format(R));
    end;

    [Test]
    procedure Number_ThreeCodes_EmptyFirst()
    var
        R: RecordId;
    begin
        if Evaluate(R, '50105: ,B,C') then
            Error('evaluated to [%1]', Format(R));
    end;

    [Test]
    procedure Number_LayoutNotPinned_UnclosedQuote()
    var
        R: RecordId;
    begin
        if Evaluate(R, '50106: 5,"A') then
            Error('evaluated to [%1]', Format(R));
    end;

    [Test]
    procedure Number_LayoutNotPinned_AfterQuote()
    var
        R: RecordId;
    begin
        if Evaluate(R, '50106: 5,"A"x') then
            Error('evaluated to [%1]', Format(R));
    end;

    [Test]
    procedure Number_ThreeCodes_UnclosedQuote()
    var
        R: RecordId;
    begin
        if Evaluate(R, '50105: A,"B,C') then
            Error('evaluated to [%1]', Format(R));
    end;

    [Test]
    procedure Number_ThreeCodes_AfterQuote()
    var
        R: RecordId;
    begin
        if Evaluate(R, '50105: A,"B"x,C') then
            Error('evaluated to [%1]', Format(R));
    end;

    [Test]
    procedure Number_BlankValue_UnclosedQuote()
    var
        R: RecordId;
    begin
        if Evaluate(R, '50101:  A ,"5') then
            Error('evaluated to [%1]', Format(R));
    end;

    [Test]
    procedure Number_BlankValue_AfterQuote()
    var
        R: RecordId;
    begin
        if Evaluate(R, '50101:  A ,"5"x') then
            Error('evaluated to [%1]', Format(R));
    end;

    [Test]
    procedure Number_DateNotRead()
    var
        R: RecordId;
    begin
        if Evaluate(R, '50107: 32.13.2025') then
            Error('evaluated to [%1]', Format(R));
    end;

    [Test]
    procedure Number_LayoutNotPinned_Statement()
    var
        R: RecordId;
    begin
        asserterror Evaluate(R, '50106: 5,A');
        if R.TableNo() <> 0 then
            Error('got [%1]', Format(R));
    end;

    [Test]
    procedure Name_BlankAroundValue()
    var
        R: RecordId;
    begin
        if not Evaluate(R, 'NBR Int:  7 ') then
            Error('not evaluated');
        if Format(R) <> 'NBR Int: 7' then
            Error('got [%1]', Format(R));
    end;

    [Test]
    procedure Number_Format2()
    var
        R: RecordId;
    begin
        if Evaluate(R, '50101: ,5', 2) then
            Error('evaluated to [%1]', Format(R));
    end;

    [Test]
    procedure UnknownNumber()
    var
        R: RecordId;
    begin
        if not Evaluate(R, '50199: E1') then
            Error('not evaluated');
        if Format(R) <> 'Table 50199' then
            Error('got [%1]', Format(R));
    end;

    [Test]
    procedure NumberIntoField()
    var
        Row: Record "NBR Code";
    begin
        if Evaluate(Row.R, '50100: E1') then
            Error('evaluated to [%1]', Format(Row.R));
    end;

    [Test]
    procedure NumberIntoFieldRef()
    var
        RR: RecordRef;
        FR: FieldRef;
    begin
        RR.Open(Database::"NBR Code");
        FR := RR.Field(9);
        if Evaluate(FR, '50100: E1') then
            Error('evaluated to [%1]', Format(FR.Value()));
    end;

    [Test]
    procedure RecordOfSmallDecimalKey()
    var
        Row: Record "NBR Decimal";
    begin
        Row.F1 := 12.5;
        if Format(Row.RecordId()) <> 'NBR Decimal: 12.5' then
            Error('got [%1]', Format(Row.RecordId()));
    end;
}

codeunit 50112 "NBR RecordId Global"
{
    Subtype = Test;

    var
        R: RecordId;

    [Test]
    procedure NumberIntoGlobal()
    begin
        if Evaluate(R, '50100: E1') then
            Error('evaluated to [%1]', Format(R));
    end;
}
