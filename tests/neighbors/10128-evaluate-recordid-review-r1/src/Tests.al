codeunit 51310 "NB10128R Tests"
{
    Subtype = Test;

    local procedure Expect(Actual: Text; Wanted: Text)
    begin
        if Actual <> Wanted then
            Error('got <%1>, wanted <%2>', Actual, Wanted);
    end;

    // Review round 1, H1: an Option key field with a caption property keeps main's reader (OptionCaptionML: own codeunits below).
    [Test]
    procedure Var_OneOption_OptionCaptionSameAsMembers()
    var
        Rid: RecordId;
    begin
        Expect(Format(Evaluate(Rid, 'NB10128R OptCapSame: Beta')), 'Yes');
        Expect(Format(Rid), 'NB10128R OptCapSame: Beta');
    end;

    [Test]
    procedure Var_OneOption_OptionCaptionDiffers()
    var
        Rid: RecordId;
    begin
        Expect(Format(Evaluate(Rid, 'NB10128R OptCapDiff: Beta')), 'Yes');
        Expect(Format(Rid), 'NB10128R OptCapDiff: Second');
    end;

    [Test]
    procedure Var_OneOption_NoCaption()
    var
        Rid: RecordId;
    begin
        Expect(Format(Evaluate(Rid, 'NB10128R Opt: Beta')), 'Yes');
        Expect(Format(Rid), 'NB10128R Opt: Beta');
    end;

    // Review round 1, H2: by number, a rejected key value whose error no reader reads keeps main's clean false.
    [Test]
    procedure Number_OneInteger_RejectedValue_NoRead()
    var
        Rid: RecordId;
    begin
        if Evaluate(Rid, '51304: abc') then
            Error('true');
    end;

    [Test]
    procedure Number_OneInteger_RejectedValue_Stmt_NoRead()
    var
        Rid: RecordId;
    begin
        asserterror Evaluate(Rid, '51304: abc');
    end;

    // A reader of the last error sees the new text: flagged.
    [Test]
    procedure Number_OneInteger_RejectedValue_LastErrorText()
    var
        Rid: RecordId;
    begin
        if Evaluate(Rid, '51304: abc') then
            Error('true');
        Expect(GetLastErrorText(), 'The value "abc" can''t be evaluated into type Integer.');
    end;

    [Test]
    procedure Number_OneInteger_RejectedValue_LastErrorCode()
    var
        Rid: RecordId;
    begin
        if Evaluate(Rid, '51304: abc') then
            Error('true');
        Expect(GetLastErrorCode(), 'Evaluate');
    end;

    [Test]
    procedure Number_OneInteger_RejectedValue_LastErrorCallStack()
    var
        Rid: RecordId;
    begin
        if Evaluate(Rid, '51304: abc') then
            Error('true');
        if GetLastErrorCallStack() = '' then
            Error('no call stack');
    end;

    [Test]
    procedure Number_OneInteger_RejectedValue_Stmt_LastErrorText()
    var
        Rid: RecordId;
    begin
        asserterror Evaluate(Rid, '51304: abc');
        Expect(GetLastErrorText(), 'The value "abc" can''t be evaluated into type Integer.');
    end;

    [Test]
    procedure Number_OneInteger_RejectedValue_ClearedBeforeRead()
    var
        Rid: RecordId;
    begin
        if Evaluate(Rid, '51304: abc') then
            Error('true');
        ClearLastError();
        Expect(GetLastErrorText(), '');
    end;

    // By name: the same rejected value is main's answer, clean.
    [Test]
    procedure Name_OneInteger_RejectedValue_LastErrorText()
    var
        Rid: RecordId;
    begin
        if Evaluate(Rid, 'NB10128R Int: abc') then
            Error('true');
        Expect(GetLastErrorText(), 'The value "abc" can''t be evaluated into type Integer.');
    end;
}

codeunit 51311 "NB10128R OptML"
{
    Subtype = Test;

    local procedure Expect(Actual: Text; Wanted: Text)
    begin
        if Actual <> Wanted then
            Error('got <%1>, wanted <%2>', Actual, Wanted);
    end;

    [Test]
    procedure Var_OneOption_OptionCaptionML()
    var
        Rid: RecordId;
    begin
        Expect(Format(Evaluate(Rid, 'NB10128R OptML: Beta')), 'Yes');
        Expect(Format(Rid), 'NB10128R OptML: Beta');
    end;
}

codeunit 51312 "NB10128R CodeOptML"
{
    Subtype = Test;

    local procedure Expect(Actual: Text; Wanted: Text)
    begin
        if Actual <> Wanted then
            Error('got <%1>, wanted <%2>', Actual, Wanted);
    end;

    [Test]
    procedure Var_CodeOption_OptionCaptionML()
    var
        Rid: RecordId;
    begin
        Expect(Format(Evaluate(Rid, 'NB10128R CodeOptML: A,Beta')), 'Yes');
        Expect(Format(Rid), 'NB10128R CodeOptML: A,Beta');
    end;
}
