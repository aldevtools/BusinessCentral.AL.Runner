// Review round 2, H8: by number, a key text main also rejects keeps main's clean false; only a read of a new error text is
// flagged.
codeunit 51318 "NB10128R R2 Tests"
{
    Subtype = Test;

    local procedure Expect(Actual: Text; Wanted: Text)
    begin
        if Actual <> Wanted then
            Error('got <%1>, wanted <%2>', Actual, Wanted);
    end;

    [Test]
    procedure Number_Unclosed_Used_NoRead()
    var
        R: RecordId;
    begin
        if Evaluate(R, '51320: "A') then
            Error('true');
    end;

    [Test]
    procedure Number_Unclosed_Used_LastErrorText()
    var
        R: RecordId;
    begin
        if Evaluate(R, '51320: "A') then
            Error('true');
        Expect(GetLastErrorText(), 'The value "51320: "A" can''t be evaluated into type RecordID.');
    end;

    [Test]
    procedure Number_AfterQuote_Used_NoRead()
    var
        R: RecordId;
    begin
        if Evaluate(R, '51320: "A"B') then
            Error('true');
    end;

    [Test]
    procedure Number_AfterQuote_Used_LastErrorText()
    var
        R: RecordId;
    begin
        if Evaluate(R, '51320: "A"B') then
            Error('true');
        Expect(GetLastErrorText(), 'The value "51320: "A"B" can''t be evaluated into type RecordID.');
    end;

    [Test]
    procedure Number_IntCode_UnquotedEmpty_NoRead()
    var
        R: RecordId;
    begin
        if Evaluate(R, '51321: ,A') then
            Error('true');
    end;

    [Test]
    procedure Number_IntCode_UnquotedEmpty_LastErrorText()
    var
        R: RecordId;
    begin
        if Evaluate(R, '51321: ,A') then
            Error('true');
        Expect(GetLastErrorText(), 'The value "" can''t be evaluated into type Integer.');
    end;

    [Test]
    procedure Number_CodeOpt_QuotedEmpty_NoRead()
    var
        R: RecordId;
    begin
        if Evaluate(R, '51307: A,""') then
            Error('true');
    end;

    [Test]
    procedure Number_CodeOpt_Gamma_NoRead()
    var
        R: RecordId;
    begin
        if Evaluate(R, '51307: A,Gamma') then
            Error('true');
    end;
}

// By name main refused a quote not closed: the answer is the assumption's. Main refuses it: a codeunit of its own, so it
// marks no other test.
codeunit 51319 "NB10128R R2 Name"
{
    Subtype = Test;

    [Test]
    procedure Name_Unclosed_Used_NoRead()
    var
        R: RecordId;
    begin
        if Evaluate(R, 'NB10128R Code: "A') then
            Error('true');
    end;
}
