// Review round 1, part B: the shapes corpus PR 1877 measures since 960425f3d (RecordRefGetNoTableForms.al,
// EvaluateRecordIdValueForms.al, EvaluateRecordIdFormat9.al) and their neighbors.

table 51306 "NB10128R OptBlank"
{
    fields { field(1; O; Option) { OptionMembers = " ",Alpha,Beta; } }
    keys { key(PK; O) { Clustered = true; } }
}

table 51307 "NB10128R CO"
{
    fields { field(1; C; Code[20]) { } field(2; O; Option) { OptionMembers = Alpha,Beta; } }
    keys { key(PK; C, O) { Clustered = true; } }
}

table 51308 "NB10128R Bool"
{
    fields { field(1; B; Boolean) { } }
    keys { key(PK; B) { Clustered = true; } }
}

table 51309 "NB10128R Dec"
{
    fields { field(1; D; Decimal) { } }
    keys { key(PK; D) { Clustered = true; } }
}

codeunit 51313 "NB10128R B Tests"
{
    Subtype = Test;

    local procedure Expect(Actual: Text; Wanted: Text)
    begin
        if Actual <> Wanted then
            Error('got <%1>, wanted <%2>', Actual, Wanted);
    end;

    local procedure GetInProc(var RecRef: RecordRef; Rid: RecordId): Boolean
    begin
        exit(RecRef.Get(Rid));
    end;

    // RecordRef.Get of a RecordId of no table: the statement forms.
    [Test]
    procedure RecRefGet_NoTable_AssertError_Text()
    var
        Rid: RecordId;
        RecRef: RecordRef;
    begin
        Evaluate(Rid, '98765');
        asserterror RecRef.Get(Rid);
        Expect(GetLastErrorCode(), 'AL:MetadataNotFound');
        Expect(Format(GetLastErrorText().StartsWith('You tried to invoke the Table object with the ID 98765 from the object NB10128R B Tests.')), 'Yes');
    end;

    [Test]
    procedure RecRefGet_NoTable_CodeunitRun()
    var
        Rid: RecordId;
        Runner: Codeunit "NB10128R B Run";
    begin
        Evaluate(Rid, '2000000000');
        Runner.SetUp(Rid);
        Expect(Format(Runner.Run()), 'No');
        Expect(Format(GetLastErrorText().StartsWith('You tried to invoke the Table object with the ID 2000000000 from the object NB10128R B Tests.')), 'Yes');
        Expect(GetLastErrorCallStack(), '');
    end;

    // The used forms.
    [Test]
    procedure RecRefGet_NoTable_UsedInProc_TextTrue()
    var
        Rid: RecordId;
        RecRef: RecordRef;
    begin
        Evaluate(Rid, '98765');
        Expect(Format(GetInProc(RecRef, Rid)), 'No');
        Expect(Format(GetLastErrorText(true) = GetLastErrorText()), 'Yes');
        Expect(GetLastErrorCode(), 'MetadataNotFound');
    end;

    [Test]
    procedure RecRefGet_Blank_Used_NoLastError()
    var
        Rid: RecordId;
        RecRef: RecordRef;
    begin
        ClearLastError();
        if RecRef.Get(Rid) then;
        Expect(GetLastErrorCode(), '');
        Expect(GetLastErrorText(), '');
    end;

    // Format number 9.
    [Test]
    procedure Format9_Boolean_No()
    var
        Rid: RecordId;
    begin
        Expect(Format(Evaluate(Rid, 'NB10128R Bool: No', 9)), 'No');
    end;

    [Test]
    procedure Format9_Boolean_true()
    var
        Rid: RecordId;
    begin
        Expect(Format(Evaluate(Rid, 'NB10128R Bool: true', 9)), 'Yes');
        Expect(Format(Rid), 'NB10128R Bool: Yes');
    end;

    [Test]
    procedure Format9_Decimal_Comma()
    var
        Rid: RecordId;
    begin
        Expect(Format(Evaluate(Rid, 'NB10128R Dec: "1,000"', 9)), 'No');
    end;

    [Test]
    procedure Format0_Decimal_Comma()
    var
        Rid: RecordId;
    begin
        Expect(Format(Evaluate(Rid, 'NB10128R Dec: "1,000"')), 'Yes');
        Expect(Format(Rid, 0, 9), 'NB10128R Dec: 1000');
    end;

    // Empty key values.
    [Test]
    procedure Var_OneInteger_QuotedEmpty_Stmt_KeepsPrior()
    var
        Rid: RecordId;
    begin
        Evaluate(Rid, 'NB10128R Int: 7');
        asserterror Evaluate(Rid, 'NB10128R Int: ""');
        Expect(GetLastErrorText(), 'The value "" can''t be evaluated into type Integer.');
        Expect(Format(Rid), 'NB10128R Int: 7');
    end;

    [Test]
    procedure Var_OneInteger_QuotedBlank_Used()
    var
        Rid: RecordId;
    begin
        Expect(Format(Evaluate(Rid, 'NB10128R Int: " "')), 'No');
        Expect(GetLastErrorText(), 'The value " " can''t be evaluated into type Integer.');
    end;

    [Test]
    procedure Var_OneBoolean_QuotedBlank_Used()
    var
        Rid: RecordId;
    begin
        Expect(Format(Evaluate(Rid, 'NB10128R Bool: " "')), 'No');
        Expect(GetLastErrorText(), 'The value "" can''t be evaluated into type Boolean.');
    end;

    [Test]
    procedure Var_CodeOption_QuotedEmpty_AssertError()
    var
        Rid: RecordId;
    begin
        Evaluate(Rid, 'NB10128R CO: P,Beta');
        asserterror Evaluate(Rid, 'NB10128R CO: A,""');
        Expect(GetLastErrorCode(), 'InvalidOptionString');
        Expect(GetLastErrorText(), ''''' is not an option. The existing options are: Alpha,Beta');
        Expect(Format(Rid), 'NB10128R CO: P,Beta');
    end;

    [Test]
    procedure Var_OneOptionBlank_BlanksOnly()
    var
        Rid: RecordId;
    begin
        Expect(Format(Evaluate(Rid, 'NB10128R OptBlank:  ')), 'Yes');
        Expect(Format(Rid), 'NB10128R OptBlank');
    end;

    [Test]
    procedure Var_OneOptionBlank_QuotedEmpty()
    var
        Rid: RecordId;
    begin
        Expect(Format(Evaluate(Rid, 'NB10128R OptBlank: ""')), 'Yes');
        Expect(Format(Rid), 'NB10128R OptBlank: " "');
    end;

    // Neighbors the reader does not take: an Option without a blank member, blanks only; format number 1.
    [Test]
    procedure Var_OneOption_BlanksOnly()
    var
        Rid: RecordId;
    begin
        if Evaluate(Rid, 'NB10128R Opt:  ') then;
    end;

    [Test]
    procedure Var_OneInteger_FormatNumber1()
    var
        Rid: RecordId;
    begin
        if Evaluate(Rid, 'NB10128R Int: 5', 1) then;
    end;
}

// Runs RecordRef.Get(R) as a statement in its OnRun.
codeunit 51314 "NB10128R B Run"
{
    var
        Rid: RecordId;

    trigger OnRun()
    var
        RecRef: RecordRef;
    begin
        RecRef.Get(Rid);
    end;

    procedure SetUp(NewRid: RecordId)
    begin
        Rid := NewRid;
    end;
}

// Main refuses this shape: a codeunit of its own, so it marks no other test.
codeunit 51315 "NB10128R B Own 1"
{
    Subtype = Test;

    local procedure Expect(Actual: Text; Wanted: Text)
    begin
        if Actual <> Wanted then
            Error('got <%1>, wanted <%2>', Actual, Wanted);
    end;

    [Test]
    procedure RecRefGet_NoTable_AssertError_TextTrue()
    var
        Rid: RecordId;
        RecRef: RecordRef;
    begin
        Evaluate(Rid, '98765');
        asserterror RecRef.Get(Rid);
        Expect(Format(GetLastErrorText(true) = GetLastErrorText()), 'Yes');
    end;
}

// Main refuses this shape: a codeunit of its own, so it marks no other test.
codeunit 51316 "NB10128R B Own 2"
{
    Subtype = Test;

    local procedure Expect(Actual: Text; Wanted: Text)
    begin
        if Actual <> Wanted then
            Error('got <%1>, wanted <%2>', Actual, Wanted);
    end;

    [Test]
    procedure RecRefGet_NoTable_AssertError_OpenRef_CallStack()
    var
        Rid: RecordId;
        RecRef: RecordRef;
    begin
        Evaluate(Rid, '98765');
        RecRef.Open(Database::"NB10128R Int");
        asserterror RecRef.Get(Rid);
        Expect(Format(RecRef.Number), '51304');
        Expect(GetLastErrorCallStack(), '');
    end;
}

// Main refuses this shape: a codeunit of its own, so it marks no other test.
codeunit 51317 "NB10128R B Own 3"
{
    Subtype = Test;

    local procedure Expect(Actual: Text; Wanted: Text)
    begin
        if Actual <> Wanted then
            Error('got <%1>, wanted <%2>', Actual, Wanted);
    end;

    [Test]
    procedure RecRefGet_Blank_AssertError_TextTrue()
    var
        Rid: RecordId;
        RecRef: RecordRef;
    begin
        asserterror RecRef.Get(Rid);
        Expect(Format(GetLastErrorText(true) = GetLastErrorText()), 'Yes');
    end;
}
