codeunit 51290 "NB10128 Tests"
{
    Subtype = Test;

    var
        GlobalRid: RecordId;

    local procedure Expect(Actual: Text; Wanted: Text)
    begin
        if Actual <> Wanted then
            Error('got <%1>, wanted <%2>', Actual, Wanted);
    end;

    // Inside the new gate, the answer main gave: not flagged.
    [Test]
    procedure Var_OneInteger_Value()
    var
        Rid: RecordId;
    begin
        Expect(Format(Evaluate(Rid, 'NB10128 Int: 7')), 'Yes');
        Expect(Format(Rid), 'NB10128 Int: 7');
    end;

    [Test]
    procedure Var_OneInteger_RejectedValue_Used()
    var
        Rid: RecordId;
    begin
        Expect(Format(Evaluate(Rid, 'NB10128 Int: abc')), 'No');
    end;

    [Test]
    procedure Var_CodeInteger_Values()
    var
        Rid: RecordId;
    begin
        Expect(Format(Evaluate(Rid, 'NB10128 CI: A,5')), 'Yes');
        Expect(Format(Rid), 'NB10128 CI: A,5');
    end;

    // Inside the new gate, an answer main did not give: flagged.
    [Test]
    procedure Var_CodeInteger_TrailingEmptyDropped()
    var
        Rid: RecordId;
    begin
        Expect(Format(Evaluate(Rid, 'NB10128 CI: A,')), 'Yes');
        Expect(Format(Rid), 'NB10128 CI: A');
    end;

    [Test]
    procedure Var_OneInteger_QuotedEmpty_Used()
    var
        Rid: RecordId;
    begin
        Expect(Format(Evaluate(Rid, 'NB10128 Int: ""')), 'No');
    end;

    [Test]
    procedure Var_OneInteger_QuotedEmpty_Used_LastErrorText()
    var
        Rid: RecordId;
    begin
        if Evaluate(Rid, 'NB10128 Int: ""') then;
        Expect(GetLastErrorText(), 'not measured');
    end;

    [Test]
    procedure Var_OneInteger_QuotedEmpty_Stmt()
    var
        Rid: RecordId;
    begin
        asserterror Evaluate(Rid, 'NB10128 Int: ""');
    end;

    [Test]
    procedure Var_OneBoolean_One()
    var
        Rid: RecordId;
    begin
        Expect(Format(Evaluate(Rid, 'NB10128 Bool: 1')), 'Yes');
        Expect(Format(Rid), 'NB10128 Bool: Yes');
    end;

    // By number: the measured reader's answer.
    [Test]
    procedure Number_OneInteger_RejectedValue_LastError()
    var
        Rid: RecordId;
    begin
        Expect(Format(Evaluate(Rid, '51280: abc')), 'No');
        Expect(Format(GetLastErrorText() <> ''), 'Yes');
    end;

    // Outside the gate: main's reader.
    [Test]
    procedure Var_TwoIntegers_Layout()
    var
        Rid: RecordId;
    begin
        Expect(Format(Evaluate(Rid, 'NB10128 II: 1,2')), 'Yes');
        Expect(Format(Rid), 'NB10128 II: 1,2');
    end;

    [Test]
    procedure Var_IntIntCode_Layout()
    var
        Rid: RecordId;
    begin
        Expect(Format(Evaluate(Rid, 'NB10128 IIC: 1,2,X')), 'Yes');
        Expect(Format(Rid), 'NB10128 IIC: 1,2,X');
    end;

    [Test]
    procedure Var_UnquotedValueWithBlanks()
    var
        Rid: RecordId;
    begin
        Expect(Format(Evaluate(Rid, 'NB10128 Code:  X ')), 'Yes');
        Expect(Format(Rid), 'NB10128 Code: X');
    end;

    [Test]
    procedure Var_OptionWithBlankMember()
    var
        Rid: RecordId;
    begin
        Expect(Format(Evaluate(Rid, 'NB10128 OptBlank: A')), 'Yes');
        Expect(Format(Rid), 'NB10128 OptBlank: A');
    end;

    [Test]
    procedure RecordField_Target()
    var
        H: Record "NB10128 Holder";
    begin
        Expect(Format(Evaluate(H.Rid, 'NB10128 CI: A,')), 'Yes');
    end;

    [Test]
    procedure Global_Target()
    begin
        Expect(Format(Evaluate(GlobalRid, 'NB10128 CI: A,')), 'Yes');
    end;

    // RecordRef.Get of a RecordId of no table.
    [Test]
    procedure RecRefGet_NoTable_Used_LastErrorText()
    var
        Rid: RecordId;
        RecRef: RecordRef;
    begin
        Evaluate(Rid, '98765');
        Expect(Format(RecRef.Get(Rid)), 'No');
        Expect(Format(GetLastErrorText().Contains('The metadata object Table 98765 was not found.')), 'Yes');
        Expect(GetLastErrorCode(), 'MetadataNotFound');
    end;

    [Test]
    procedure RecRefGet_NoTable_Used_CallStack()
    var
        Rid: RecordId;
        RecRef: RecordRef;
    begin
        Evaluate(Rid, '98765');
        if RecRef.Get(Rid) then;
        Expect(GetLastErrorCallStack(), '');
    end;

    [Test]
    procedure RecRefGet_BlankRecordId_Stmt_CallStack()
    var
        Rid: RecordId;
        RecRef: RecordRef;
    begin
        asserterror RecRef.Get(Rid);
        Expect(GetLastErrorCallStack(), '');
    end;

    [Test]
    procedure RecRefGet_BlankRecordId_Stmt_LastErrorText()
    var
        Rid: RecordId;
        RecRef: RecordRef;
    begin
        asserterror RecRef.Get(Rid);
        Expect(Format(GetLastErrorText() <> ''), 'Yes');
    end;

    // An empty value main refused (not quoted): the unmeasured forms.

    [Test]
    procedure Number_IntegerCode_UnquotedEmptyInteger_Used()
    var
        Rid: RecordId;
    begin
        Expect(Format(Evaluate(Rid, '51288: ,A')), 'No');
    end;

    [Test]
    procedure Number_OneInteger_QuotedEmpty_Used()
    var
        Rid: RecordId;
    begin
        Expect(Format(Evaluate(Rid, '51280: ""')), 'No');
    end;
}

// One shape per codeunit: main or head refuses it, which must not mark the other tests.
codeunit 51291 "NB10128 Refused 0"
{
    Subtype = Test;

    local procedure Expect(Actual: Text; Wanted: Text)
    begin
        if Actual <> Wanted then
            Error('got <%1>, wanted <%2>', Actual, Wanted);
    end;

    [Test]
    procedure Var_UnclosedQuote_Used()
    var
        Rid: RecordId;
    begin
        Expect(Format(Evaluate(Rid, 'NB10128 Code: "A')), 'No');
    end;
}

// One shape per codeunit: main or head refuses it, which must not mark the other tests.
codeunit 51292 "NB10128 Refused 1"
{
    Subtype = Test;

    local procedure Expect(Actual: Text; Wanted: Text)
    begin
        if Actual <> Wanted then
            Error('got <%1>, wanted <%2>', Actual, Wanted);
    end;

    [Test]
    procedure Var_IntegerCode_UnquotedEmptyInteger_Used()
    var
        Rid: RecordId;
    begin
        Expect(Format(Evaluate(Rid, 'NB10128 IC: ,A')), 'No');
    end;
}

// One shape per codeunit: main or head refuses it, which must not mark the other tests.
codeunit 51293 "NB10128 Refused 2"
{
    Subtype = Test;

    local procedure Expect(Actual: Text; Wanted: Text)
    begin
        if Actual <> Wanted then
            Error('got <%1>, wanted <%2>', Actual, Wanted);
    end;

    [Test]
    procedure Var_IntegerCode_UnquotedEmptyInteger_Stmt()
    var
        Rid: RecordId;
    begin
        asserterror Evaluate(Rid, 'NB10128 IC: ,A');
    end;
}

// One shape per codeunit: main or head refuses it, which must not mark the other tests.
codeunit 51294 "NB10128 Refused 3"
{
    Subtype = Test;

    local procedure Expect(Actual: Text; Wanted: Text)
    begin
        if Actual <> Wanted then
            Error('got <%1>, wanted <%2>', Actual, Wanted);
    end;

    [Test]
    procedure RecRefGet_NoTable_Stmt_OpenRef()
    var
        Rid: RecordId;
        RecRef: RecordRef;
    begin
        Evaluate(Rid, '98765');
        RecRef.Open(Database::"NB10128 Int");
        asserterror RecRef.Get(Rid);
        Expect(Format(RecRef.Number), '51280');
    end;
}

// One shape per codeunit: main or head refuses it, which must not mark the other tests.
codeunit 51295 "NB10128 Refused 4"
{
    Subtype = Test;

    local procedure Expect(Actual: Text; Wanted: Text)
    begin
        if Actual <> Wanted then
            Error('got <%1>, wanted <%2>', Actual, Wanted);
    end;

    [Test]
    procedure RecRefGet_NoTable_Used_LastErrorObject()
    var
        Rid: RecordId;
        RecRef: RecordRef;
        Ex: DotNet NB10128Exc;
    begin
        Evaluate(Rid, '98765');
        if RecRef.Get(Rid) then;
        Ex := GetLastErrorObject();
        Expect(Format(IsNull(Ex)), 'No');
    end;
}

// One shape per codeunit: main or head refuses it, which must not mark the other tests.
codeunit 51296 "NB10128 Refused 5"
{
    Subtype = Test;

    local procedure Expect(Actual: Text; Wanted: Text)
    begin
        if Actual <> Wanted then
            Error('got <%1>, wanted <%2>', Actual, Wanted);
    end;

    [Test]
    procedure RecRefGet_NoTable_Used_LastErrorTextTrue()
    var
        Rid: RecordId;
        RecRef: RecordRef;
    begin
        Evaluate(Rid, '98765');
        if RecRef.Get(Rid) then;
        Expect(Format(GetLastErrorText(true) <> ''), 'Yes');
    end;
}

// One shape per codeunit: main read the empty Option value of a composite key as ordinal 0; BC fails Evaluate.
codeunit 51297 "NB10128 Refused 6"
{
    Subtype = Test;

    [Test]
    procedure Var_CodeOption_QuotedEmptyOption_Stmt()
    var
        Rid: RecordId;
    begin
        asserterror Evaluate(Rid, 'NB10128 CO: X,""');
    end;
}

codeunit 51298 "NB10128 Refused 7"
{
    Subtype = Test;

    [Test]
    procedure Var_CodeOption_QuotedEmptyOption_Used()
    var
        Rid: RecordId;
    begin
        if Evaluate(Rid, 'NB10128 CO: X,""') then
            Error('Evaluate answered true');
    end;
}
