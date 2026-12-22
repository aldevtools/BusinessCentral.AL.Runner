// The RecordId of a table number no table has (corpus PR 1863): one fact of the served cell flipped per test (the text, the
// format number, the target's place). A *_KeepsMain test keeps main's answer; the texts named without it are measured by
// EvaluateRecordIdTableNumberReaders.al (review round 2). One test per reader of such a RecordId other than Format(R),
// Format(R, 0, 9), TableNo and Get, each refused on the head.
codeunit 50493 "SXN Unknown Table"
{
    Subtype = Test;

    var
        GlobalR: RecordId;

    local procedure Check(Got: Text; Want: Text)
    begin
        if Got <> Want then
            Error('got [%1], want [%2]', Got, Want);
    end;

    local procedure Ev(Txt: Text): Text
    var
        R: RecordId;
    begin
        exit(Format(Evaluate(R, Txt)) + '|' + Format(R.TableNo()));
    end;

    local procedure Unknown(var R: RecordId)
    begin
        if Evaluate(R, '99999: E1') then;
    end;

    [Test]
    procedure Text_LeadingZero_KeepsMain()
    begin
        Check(Ev('099999: E1'), 'No|0');
    end;

    [Test]
    procedure Text_PlusSign_KeepsMain()
    begin
        Check(Ev('+99999: E1'), 'No|0');
    end;

    [Test]
    procedure Text_NumberOnly()
    begin
        Check(Ev('99999'), 'Yes|99999');
    end;

    [Test]
    procedure Text_TwoKeyValues()
    begin
        Check(Ev('99999: A,B'), 'Yes|99999');
    end;

    [Test]
    procedure Text_NoBlankAfterColon_KeepsMain()
    begin
        Check(Ev('99999:E1'), 'No|0');
    end;

    [Test]
    procedure Text_BelowCustomerRange()
    begin
        Check(Ev('49999: E1'), 'Yes|49999');
    end;

    [Test]
    procedure Text_AboveCustomerRange()
    begin
        Check(Ev('100000: E1'), 'Yes|100000');
    end;

    [Test]
    procedure EvaluateFormat9_KeepsMain()
    var
        R: RecordId;
    begin
        Check(Format(Evaluate(R, '99999: E1', 9)), 'No');
    end;

    [Test]
    procedure Global_KeepsMain()
    begin
        Check(Format(Evaluate(GlobalR, '99999: E1')), 'No');
    end;

    [Test]
    procedure RecordField_KeepsMain()
    var
        Rec: Record "SXN Row" temporary;
    begin
        Check(Format(Evaluate(Rec.R, '99999: E1')), 'No');
    end;

    [Test]
    procedure Reader_CopyFormat()
    var
        R: RecordId;
        R2: RecordId;
    begin
        Unknown(R);
        R2 := R;
        Check(Format(R2), 'Table 99999');
    end;

    [Test]
    procedure Reader_FormatNumber1()
    var
        R: RecordId;
    begin
        Unknown(R);
        Check(Format(R, 0, 1), '');
    end;

    [Test]
    procedure Reader_FormatLength()
    var
        R: RecordId;
    begin
        Unknown(R);
        Check(Format(R, 20), '');
    end;

    [Test]
    procedure Reader_StrSubstNo()
    var
        R: RecordId;
    begin
        Unknown(R);
        Check(StrSubstNo('%1', R), '');
    end;

    [Test]
    procedure Reader_FormatVariant()
    var
        R: RecordId;
        V: Variant;
    begin
        Unknown(R);
        V := R;
        Check(Format(V), '');
    end;

    [Test]
    procedure Reader_GetRecord()
    var
        R: RecordId;
        RR: RecordRef;
    begin
        Unknown(R);
        asserterror RR := R.GetRecord();
        Check(GetLastErrorText(), '');
    end;

    [Test]
    procedure Reader_Compare()
    var
        R: RecordId;
        R2: RecordId;
    begin
        Unknown(R);
        Check(Format(R = R2), 'Yes');
    end;

    [Test]
    procedure Reader_RecordGet()
    var
        R: RecordId;
        Rec: Record "SXN Row";
    begin
        Unknown(R);
        Check(Format(Rec.Get(R)), 'No');
    end;

    [Test]
    procedure Reader_RecordRefGet()
    var
        R: RecordId;
        RR: RecordRef;
    begin
        Unknown(R);
        RR.Open(Database::"SXN Row");
        Check(Format(RR.Get(R)), 'No');
    end;

    [Test]
    procedure Reader_OutStreamWrite()
    var
        R: RecordId;
        Rec: Record "SXN Row" temporary;
        Os: OutStream;
    begin
        Unknown(R);
        Rec.B.CreateOutStream(Os);
        Os.Write(R);
        Check('written', 'written');
    end;

    [Test]
    procedure Reader_TestField()
    var
        R: RecordId;
        Rec: Record "SXN Row" temporary;
    begin
        Unknown(R);
        Rec.R := R;
        asserterror Rec.TestField(R);
        Check(GetLastErrorCode(), 'TestField');
    end;

    [Test]
    procedure Reader_VariantIntoRecordRef()
    var
        R: RecordId;
        RR: RecordRef;
        V: Variant;
    begin
        Unknown(R);
        V := R;
        asserterror RR := V;
        Check(GetLastErrorCode(), 'TypeConversion');
    end;
}
