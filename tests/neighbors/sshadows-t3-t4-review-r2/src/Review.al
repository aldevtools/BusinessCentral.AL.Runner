// Review round 2 of the SShadowS Evaluate/Json change: the cells corpus PR 1863 (commit 6414e3624) measures, and the shapes
// next to them it does not. EvaluateRecordIdTableNumberReaders.al (R) and EvaluateGuidHexGroupsBlanks.al (G) give the
// expected values; a test named *_KeepsMain asserts main's answer for a shape the probe does not measure.
table 50490 "SXS Row"
{
    fields { field(1; Code; Code[20]) { } }
    keys { key(PK; Code) { Clustered = true; } }
}

table 50491 "SXS Composite"
{
    fields { field(1; Code; Code[20]) { } field(2; Line; Integer) { } }
    keys { key(PK; Code, Line) { Clustered = true; } }
}

table 50492 "SXS IntCode"
{
    fields { field(1; Line; Integer) { } field(2; Code; Code[20]) { } }
    keys { key(PK; Line, Code) { Clustered = true; } }
}

table 50495 "SXS Three"
{
    fields { field(1; Code; Code[20]) { } field(2; Code2; Code[20]) { } field(3; Line; Integer) { } }
    keys { key(PK; Code, Code2, Line) { Clustered = true; } }
}

table 50493 "SXS Holder"
{
    fields { field(1; No; Integer) { } field(2; R; RecordId) { } field(3; G; Guid) { } }
    keys { key(PK; No) { Clustered = true; } }
}

codeunit 50494 "SXS Review"
{
    Subtype = Test;

    local procedure Check(Got: Text; Want: Text)
    begin
        if Got <> Want then
            Error('got [%1], want [%2]', Got, Want);
    end;

    local procedure Ev(Txt: Text): Text
    var
        R: RecordId;
    begin
        exit(Format(Evaluate(R, Txt)) + '|' + Format(R) + '|' + Format(R.TableNo()));
    end;

    local procedure EvGuid(Txt: Text): Text
    var
        G: Guid;
    begin
        exit(Format(Evaluate(G, Txt)) + '|' + Format(G, 0, 9));
    end;

    local procedure EvGuidN(Txt: Text; Number: Integer): Text
    var
        G: Guid;
    begin
        exit(Format(Evaluate(G, Txt, Number)) + '|' + Format(G, 0, 9));
    end;

    local procedure NoTable(var R: RecordId; Txt: Text)
    begin
        if not Evaluate(R, Txt) then
            Error('not evaluated: %1', Txt);
    end;

    [TryFunction]
    local procedure TryRecGetStmt(var Rec: Record "SXS Row"; R: RecordId)
    begin
        Rec.Get(R);
    end;

    [TryFunction]
    local procedure TryRefGetStmt(var RR: RecordRef; R: RecordId)
    begin
        RR.Get(R);
    end;

    // R:302-326, R:332-356: a number no table has, in and outside 50000-99999.
    [Test]
    procedure NoTable_Numbers()
    begin
        Check(Ev('98765: E1') + ' ' + Ev('12345: 7') + ' ' + Ev('1: E1'), 'Yes|Table 98765|98765 Yes|Table 12345|12345 Yes|Table 1|1');
    end;

    // R:362-404: up to 2147483647; 2147483648 is false.
    [Test]
    procedure NoTable_BigNumbers()
    begin
        Check(Ev('2000000000: E1') + ' ' + Ev('2147483647: E1') + ' ' + Ev('2147483648: E1'),
          'Yes|Table 2000000000|2000000000 Yes|Table 2147483647|2147483647 No||0');
    end;

    // R:182-296: the key text is ignored, whatever it is.
    [Test]
    procedure NoTable_KeyShapes()
    begin
        Check(Ev('99999: A1B2') + ' ' + Ev('99999') + ' ' + Ev('99999: "A') + ' ' + Ev('99999: ') + ' ' + Ev('99999: ,5'),
          'Yes|Table 99999|99999 Yes|Table 99999|99999 Yes|Table 99999|99999 Yes|Table 99999|99999 Yes|Table 99999|99999');
    end;

    // Not measured: a plus sign, a leading zero, no blank after the colon, the number quoted.
    [Test]
    procedure NoTable_OtherNumberForms_KeepsMain()
    begin
        Check(Ev('+99999: E1') + ' ' + Ev('099999: E1') + ' ' + Ev('99999:E1') + ' ' + Ev('"99999": E1'),
          'No||0 No||0 No||0 No||0');
    end;

    // Not measured: a format number.
    [Test]
    procedure NoTable_FormatNumber9_KeepsMain()
    var
        R: RecordId;
    begin
        Check(Format(Evaluate(R, '99999: E1', 9)), 'No');
    end;

    // Not measured: a RecordId field of a record.
    [Test]
    procedure NoTable_RecordField_KeepsMain()
    var
        H: Record "SXS Holder";
    begin
        Check(Format(Evaluate(H.R, '98765: E1')), 'No');
    end;

    // R:137: Record.Get with the result used is false and leaves no last error.
    [Test]
    procedure Reader_RecordGetUsed()
    var
        R: RecordId;
        Rec: Record "SXS Row";
    begin
        NoTable(R, '98765: E1');
        ClearLastError();
        Check(Format(Rec.Get(R)) + '|' + GetLastErrorText(), 'No|');
    end;

    // R:138: Record.Get as a statement raises DB:Ok, the missing table named ''.
    [Test]
    procedure Reader_RecordGetStatement()
    var
        R: RecordId;
        Rec: Record "SXS Row";
    begin
        NoTable(R, '98765: E1');
        Check(Format(TryRecGetStmt(Rec, R)) + '|' + GetLastErrorCode() + '|' + GetLastErrorText(),
          'No|DB:Ok|A RecordID from table '''' cannot be used with a record from table ''SXS Row''.');
    end;

    // R:139: RecordRef.Get with the result used on a ref never opened: false, the ref not opened.
    [Test]
    procedure Reader_RecordRefGetUnopened()
    var
        R: RecordId;
        RR: RecordRef;
    begin
        NoTable(R, '98765: E1');
        Check(Format(RR.Get(R)) + '|' + Format(RR.Number()), 'No|0');
    end;

    // R:140: on a ref open on a table, the ref stays on it.
    [Test]
    procedure Reader_RecordRefGetOpen()
    var
        R: RecordId;
        RR: RecordRef;
    begin
        NoTable(R, '98765: E1');
        RR.Open(Database::"SXS Row");
        Check(Format(RR.Get(R)) + '|' + Format(RR.Number()), 'No|50490');
    end;

    // R:385: a number from 2000000000.
    [Test]
    procedure Reader_RecordRefGetSystemNumber()
    var
        R: RecordId;
        RR: RecordRef;
    begin
        NoTable(R, '2000000000: E1');
        Check(Format(RR.Get(R)) + '|' + Format(RR.Number()), 'No|0');
    end;

    // R:139 measures the code and that the text holds this sentence; the full text is not measured. Head leaves the last
    // error as main does, so this fails on main and on head (follow-up probe issue).
    [Test]
    procedure Reader_RecordRefGet_ExactLastErrorText()
    var
        R: RecordId;
        RR: RecordRef;
        T: Text;
    begin
        NoTable(R, '98765: E1');
        ClearLastError();
        if RR.Get(R) then;
        T := GetLastErrorText();
        Check(GetLastErrorCode() + '|' + T + '|' + Format(StrLen(T)),
          'MetadataNotFound|The metadata object Table 98765 was not found.|46');
    end;

    // R:141: as a statement on a ref never opened: AL:MetadataNotFound, the missing-object text.
    [Test]
    procedure Reader_RecordRefGetStatement()
    var
        R: RecordId;
        RR: RecordRef;
    begin
        NoTable(R, '98765: E1');
        Check(Format(TryRefGetStmt(RR, R)) + '|' + GetLastErrorCode() + '|' +
          Format(StrPos(GetLastErrorText(), 'You tried to invoke the Table object with the ID 98765 from the object') = 1),
          'No|AL:MetadataNotFound|Yes');
    end;

    // Not measured: the statement on a ref that is open; refused.
    [Test]
    procedure Reader_RecordRefGetStatementOpen_Refused()
    var
        R: RecordId;
        RR: RecordRef;
    begin
        NoTable(R, '98765: E1');
        RR.Open(Database::"SXS Row");
        Check(Format(TryRefGetStmt(RR, R)), 'No');
    end;

    // R:517 measures false by name, not the last error: main's refusal.
    [Test]
    procedure Key_UnclosedQuote_Name_KeepsMain()
    begin
        Check(Ev('SXS Row: "A'), 'No||0');
    end;

    // Not measured: the error of the statement by name; main's refusal.
    [Test]
    procedure Key_UnclosedQuote_StatementError()
    var
        R: RecordId;
    begin
        asserterror Evaluate(R, 'SXS Row: "A');
        Check(GetLastErrorCode(), 'Evaluate');
    end;

    // Not measured: the last error by name with the result used; main's refusal.
    [Test]
    procedure Key_UnclosedQuote_LastErrorText()
    var
        R: RecordId;
    begin
        ClearLastError();
        if Evaluate(R, 'SXS Row: "A') then;
        Check(GetLastErrorCode(), 'Evaluate');
    end;

    // R:542-584: an empty last value is dropped, an empty Code value before it is "".
    [Test]
    procedure Key_EmptyValues()
    begin
        Check(Ev('50491: A,') + ' ' + Ev('50491: ,5') + ' ' + Ev('50491: ,') + ' ' + Ev('SXS Composite: A,'),
          'Yes|SXS Composite: A|50491 Yes|SXS Composite: "",5|50491 Yes|SXS Composite: ""|50491 Yes|SXS Composite: A|50491');
    end;

    [Test]
    procedure Key_NameEmptyCodeThenBadInteger_KeepsMain()
    begin
        Check(Ev('SXS Composite: ,x'), 'not run on main');
    end;

    // Not measured: an empty value next to a quoted value.
    [Test]
    procedure Key_EmptyAfterQuoted_KeepsMain()
    begin
        Check(Ev('SXS Composite: "A",'), 'not run on main');
    end;

    // Not measured: empty values of a key of three fields (only a key of two is, R:542-584).
    [Test]
    procedure Key_EmptyValues_ThreeFieldKey()
    begin
        Check(Ev('SXS Three: A,,5') + ' ' + Ev('SXS Three: A,B,'), 'not run on main');
    end;

    // Not measured: an empty Integer value before a Code value.
    [Test]
    procedure Key_EmptyIntegerFirst_KeepsMain()
    begin
        Check(Ev('SXS IntCode: ,A'), 'not run on main');
    end;

    // Not measured: an empty last Code value.
    [Test]
    procedure Key_EmptyLastCode_KeepsMain()
    begin
        Check(Ev('SXS IntCode: 5,'), 'not run on main');
    end;

    // Not measured: the empty values into a RecordId field.
    [Test]
    procedure Key_EmptyValuesRecordField_KeepsMain()
    var
        H: Record "SXS Holder";
    begin
        Check(Format(Evaluate(H.R, 'SXS Composite: A,')), 'not run on main');
    end;

    // G:56-85: a blank anywhere.
    [Test]
    procedure Guid_Blanks()
    begin
        Check(EvGuid('{ 0x6B1F3C2E, 0x8D4A,0x4F6B ,{ 0x9A,0x1E,0x91,0x55,0x0C,0x0D,0xE0,0x01 } }') + ' ' +
          EvGuid('{0x 6B1F 3C2E,0x8D4A,0x4F6B,{0x9A,0x1E,0x91,0x55,0x0C,0x0D,0xE0,  0x01}}'),
          'Yes|{6B1F3C2E-8D4A-4F6B-9A1E-91550C0DE001} Yes|{6B1F3C2E-8D4A-4F6B-9A1E-91550C0DE001}');
    end;

    // G:96: a tab after a comma.
    [Test]
    procedure Guid_TabAfterComma()
    var
        Tab: Text[1];
    begin
        Tab[1] := 9;
        Check(EvGuid('{0x6B1F3C2E,' + Tab + '0x8D4A,0x4F6B,{0x9A,0x1E,0x91,0x55,0x0C,0x0D,0xE0,0x01}}'),
          'Yes|{6B1F3C2E-8D4A-4F6B-9A1E-91550C0DE001}');
    end;

    // Not measured: a tab after a brace.
    [Test]
    procedure Guid_TabAfterBrace_KeepsMain()
    var
        Tab: Text[1];
    begin
        Tab[1] := 9;
        Check(EvGuid('{' + Tab + '0x6B1F3C2E,0x8D4A,0x4F6B,{0x9A,0x1E,0x91,0x55,0x0C,0x0D,0xE0,0x01}}'),
          'No|{00000000-0000-0000-0000-000000000000}');
    end;

    // Not measured: a tab after a blank after a comma, two tabs after a comma (only a tab right after a comma, G:96).
    [Test]
    procedure Guid_TabAfterBlankOrTab_KeepsMain()
    var
        Tab: Text[1];
    begin
        Tab[1] := 9;
        Check(EvGuid('{0x6B1F3C2E, ' + Tab + '0x8D4A,0x4F6B,{0x9A,0x1E,0x91,0x55,0x0C,0x0D,0xE0,0x01}}') + '|' +
          EvGuid('{0x6B1F3C2E,' + Tab + Tab + '0x8D4A,0x4F6B,{0x9A,0x1E,0x91,0x55,0x0C,0x0D,0xE0,0x01}}'),
          'No|{00000000-0000-0000-0000-000000000000}|No|{00000000-0000-0000-0000-000000000000}');
    end;

    // G:98-103: leading zeros past the length of a part.
    [Test]
    procedure Guid_Lengths()
    begin
        Check(EvGuid('{0x06B1F3C2E,0x008D4A,0x14F6B,{0x09A,0x1E,0x91,0x55,0x0C,0x0D,0xE0,0x01}}') + ' ' +
          EvGuid('{0x6B1F3C2E,0x8D4A,0x004F6B,{0x9A,0x1E,0x91,0x55,0x0C,0x0D,0xE0,0x01}}'),
          'Yes|{6B1F3C2E-8D4A-4F6B-9A1E-91550C0DE001} Yes|{6B1F3C2E-8D4A-4F6B-9A1E-91550C0DE001}');
    end;

    // Not measured: six digits in the second group that do not start with 00.
    [Test]
    procedure Guid_SixDigitsNonZero_KeepsMain()
    begin
        Check(EvGuid('{0x6B1F3C2E,0x108D4A,0x4F6B,{0x9A,0x1E,0x91,0x55,0x0C,0x0D,0xE0,0x01}}'),
          'No|{00000000-0000-0000-0000-000000000000}');
    end;

    // G:116-141: numbers 10, 0, 1, 2 and 9 read the hex groups.
    [Test]
    procedure Guid_FormatNumbers()
    var
        T: Text;
    begin
        T := '{0x6B1F3C2E,0x8D4A,0x4F6B,{0x9A,0x1E,0x91,0x55,0x0C,0x0D,0xE0,0x01}}';
        Check(EvGuidN(T, 10) + ' ' + EvGuidN(T, 1) + ' ' + EvGuidN(T, 2) + ' ' +
          EvGuidN('{0x6B1F3C2E,0x8D4A,0x4F6B,{ 0x9A,0x1E,0x91,0x55,0x0C,0x0D,0xE0,0x01}}', 9),
          'Yes|{6B1F3C2E-8D4A-4F6B-9A1E-91550C0DE001} Yes|{6B1F3C2E-8D4A-4F6B-9A1E-91550C0DE001} ' +
          'Yes|{6B1F3C2E-8D4A-4F6B-9A1E-91550C0DE001} Yes|{6B1F3C2E-8D4A-4F6B-9A1E-91550C0DE001}');
    end;

    // G:124: number 10 without 0x is false.
    [Test]
    procedure Guid_Number10NoPrefix()
    begin
        Check(EvGuidN('{6B1F3C2E,8D4A,4F6B,{9A,1E,91,55,0C,0D,E0,01}}', 10), 'No|{00000000-0000-0000-0000-000000000000}');
    end;

    // Not measured: number 3.
    [Test]
    procedure Guid_Number3_KeepsMain()
    begin
        Check(EvGuidN('{0x6B1F3C2E,0x8D4A,0x4F6B,{0x9A,0x1E,0x91,0x55,0x0C,0x0D,0xE0,0x01}}', 3), 'not run on main');
    end;

    // Not measured: a Guid field of a record.
    [Test]
    procedure Guid_RecordField_KeepsMain()
    var
        H: Record "SXS Holder";
    begin
        Check(Format(Evaluate(H.G, '{0x6B1F3C2E,0x8D4A,0x4F6B,{ 0x9A,0x1E,0x91,0x55,0x0C,0x0D,0xE0,0x01}}')), 'No');
    end;
}

// The number-path shapes where head keeps main's clean answer, in a codeunit without a refused test (so no test here runs
// after a refused one).
codeunit 50496 "SXS Review Main"
{
    Subtype = Test;

    local procedure Check(Got: Text; Want: Text)
    begin
        if Got <> Want then
            Error('got [%1], want [%2]', Got, Want);
    end;

    local procedure Ev(Txt: Text): Text
    var
        R: RecordId;
    begin
        exit(Format(Evaluate(R, Txt)) + '|' + Format(R) + '|' + Format(R.TableNo()));
    end;

    // R:489, :518: an unclosed quote by number is false; main's answer, clean.
    [Test]
    procedure Key_UnclosedQuote_Number()
    begin
        Check(Ev('50490: "A') + ' ' + Ev('50491: "A,5'), 'No||0 No||0');
    end;

    // Not measured: the last error of an unclosed quote by number; main's text.
    [Test]
    procedure Key_UnclosedQuote_NumberLastError_KeepsMain()
    var
        R: RecordId;
    begin
        ClearLastError();
        if Evaluate(R, '50490: "A') then;
        Check(GetLastErrorCode() + '|' + GetLastErrorText(), 'Evaluate|The value "50490: "A" can''t be evaluated into type RecordID.');
    end;

    // An empty Code value, then an Integer value that is none: main's answer (by number false, clean; by name refused).
    [Test]
    procedure RecordId_NumberEmptyCodeThenBadInteger_KeepsMainClean()
    begin
        Check(Ev('50491: ,x'), 'No||0');
    end;

    // The same by number: main's false, clean.
    [Test]
    procedure Key_EmptyValues_ThreeFieldKeyNumber_KeepsMainClean()
    begin
        Check(Ev('50495: A,,5') + ' ' + Ev('50495: A,B,') + ' ' + Ev('50495: ,,'), 'No||0 No||0 No||0');
    end;
}
