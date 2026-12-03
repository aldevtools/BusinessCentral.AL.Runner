//! The RecordId `Evaluate` makes from `99999: E1` into a RecordId variable when no table has number 99999 (corpus PR 1863,
//! assumption `evaluate-record-id-unknown-table-number`): the readers it serves are flagged passes, every other reader is
//! refused (still flagged: the `Evaluate` passed the assumption before the reader refuses), and a table number whose key the table rejects or whose quote is not closed keeps main's clean false (assumption
//! `evaluate-record-id-table-number` flags only a RecordId it made).

use crate::record_copy_reports::{PASS, check, run};

const APP: &str = r##"
table 50460 "RN Row"
{
    fields { field(1; No; Integer) { } field(2; R; RecordId) { } field(3; B; Blob) { } }
    keys { key(PK; No) { Clustered = true; } }
}

codeunit 50461 "RN Tests"
{
    Subtype = Test;

    local procedure Check(Got: Text; Want: Text)
    begin
        if Got <> Want then
            Error('got [%1], want [%2]', Got, Want);
    end;

    local procedure Unknown(var R: RecordId)
    begin
        if not Evaluate(R, '99999: E1') then
            Error('not evaluated');
    end;

    [Test]
    procedure Served_Format()
    var
        R: RecordId;
    begin
        Unknown(R);
        Check(Format(R) + '|' + Format(R, 0, 9) + '|' + Format(R.TableNo()), 'Table 99999|Table 99999|99999');
    end;

    [Test]
    procedure Served_RecordGet()
    var
        R: RecordId;
        Rec: Record "RN Row";
    begin
        Unknown(R);
        Check(Format(Rec.Get(R)), 'No');
    end;

    [Test]
    procedure Served_RecordRefGet()
    var
        R: RecordId;
        RR: RecordRef;
    begin
        Unknown(R);
        RR.Open(Database::"RN Row");
        Check(Format(RR.Get(R)) + '|' + Format(RR.Number()), 'No|50460');
    end;

    [Test]
    procedure OtherText_KeepsMain()
    var
        R: RecordId;
    begin
        Check(Format(Evaluate(R, '+99999: E1')) + Format(Evaluate(R, '99999:E1')) + Format(Evaluate(R, '2147483648: E1')), 'NoNoNo');
    end;

    [Test]
    procedure NumberBadKey_Clean()
    var
        R: RecordId;
    begin
        Check(Format(Evaluate(R, '50460: abc')) + Format(Evaluate(R, '50460: 1,2')), 'NoNo');
    end;

    [Test]
    procedure NumberUnclosedQuote_Clean()
    var
        R: RecordId;
    begin
        Check(Format(Evaluate(R, '50460: "1')), 'No');
    end;

    [Test]
    procedure Refused_FormatLength()
    var
        R: RecordId;
    begin
        Unknown(R);
        Check(Format(R, 5), '');
    end;

    [Test]
    procedure Served_RecordGetStatement()
    var
        R: RecordId;
        Rec: Record "RN Row";
    begin
        Unknown(R);
        asserterror Rec.Get(R);
        Check(GetLastErrorCode() + '|' + GetLastErrorText(), 'DB:Ok|A RecordID from table '''' cannot be used with a record from table ''RN Row''.');
    end;

    [Test]
    procedure Served_RecordRefGetStatementOpen()
    var
        R: RecordId;
        RR: RecordRef;
    begin
        Unknown(R);
        RR.Open(Database::"RN Row");
        asserterror RR.Get(R);
        Check(GetLastErrorCode() + '|' + Format(RR.Number()), 'AL:MetadataNotFound|50460');
    end;

    [Test]
    procedure Refused_RecordRefGetStatementOpenUncaught()
    var
        R: RecordId;
        RR: RecordRef;
    begin
        Unknown(R);
        RR.Open(Database::"RN Row");
        RR.Get(R);
    end;

    [Test]
    procedure Refused_GetRecord()
    var
        R: RecordId;
        RR: RecordRef;
    begin
        Unknown(R);
        RR := R.GetRecord();
    end;

    [Test]
    procedure Refused_OutStreamWrite()
    var
        R: RecordId;
        Rec: Record "RN Row" temporary;
        Os: OutStream;
    begin
        Unknown(R);
        Rec.B.CreateOutStream(Os);
        Os.Write(R);
    end;

    [Test]
    procedure Refused_TestField()
    var
        R: RecordId;
        Rec: Record "RN Row" temporary;
    begin
        Unknown(R);
        Rec.R := R;
        Rec.TestField(R);
    end;

    [Test]
    procedure Refused_VariantIntoRecordRef()
    var
        R: RecordId;
        RR: RecordRef;
        V: Variant;
    begin
        Unknown(R);
        V := R;
        RR := V;
    end;
}
"##;

#[test]
fn record_id_of_no_table_readers() {
    let o = run(APP, "RN Tests");
    check(
        &o,
        &[
            ("Served_Format", PASS, true),
            ("Served_RecordGet", PASS, true),
            ("Served_RecordRefGet", PASS, true),
            ("Served_RecordGetStatement", PASS, true),
            ("OtherText_KeepsMain", PASS, false),
            ("NumberBadKey_Clean", PASS, false),
            ("NumberUnclosedQuote_Clean", PASS, false),
            (
                "Refused_FormatLength",
                "formatted other than by Format with format 0 or 9",
                true,
            ),
            // As a statement on an open ref: the missing-object error, the ref unchanged (corpus PR 1877,
            // format-evaluate/RecordRefGetNoTableForms.al:257-263 `open`, code AL:MetadataNotFound).
            ("Served_RecordRefGetStatementOpen", PASS, true),
            // The same statement with no asserterror ends the test with that error (RecordRefGetNoTableForms.al:17), whose
            // text ends with the emit version of the BC build: the run has no build to read it from.
            (
                "Refused_RecordRefGetStatementOpenUncaught",
                "an error whose text is not pinned",
                true,
            ),
            (
                "Refused_GetRecord",
                "RecordId.GetRecord of a RecordId of a table number no table has",
                true,
            ),
            (
                "Refused_OutStreamWrite",
                "OutStream.Write of a RecordId of a table number no table has",
                true,
            ),
            (
                "Refused_TestField",
                "TestField of a RecordId of a table number no table has",
                true,
            ),
            (
                "Refused_VariantIntoRecordRef",
                "a Variant holding a RecordId of a table number no table has",
                true,
            ),
        ],
    );
}
