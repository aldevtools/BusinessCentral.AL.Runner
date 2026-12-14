//! The text of a Decimal column in the report dataset (al-runner issues 7440 and 7958): the value with the decimals it holds,
//! except zero, one and minus one, which are written without decimals (al-builtins `decimal_scale.rs`).
//! reports/dataset/DatasetDecimalPlacesValueOrigins.al pins one as `1` in every source shape (:241-247, :364, :397, :425-570),
//! and an expression column with the scale of the calculation (corpus:"Probe Col SaveAs"/SaveAs_Xml_ColumnsOfEveryType_ExactText
//! `Dec * 1.5` is `18.5185170`).

use al_testkit::text;

const FIXTURE: &str = r#"
table 50970 "DC Row"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; D; Decimal) { DecimalPlaces = 0 : 5; }
        field(3; B; Blob) { }
        field(4; S; Decimal) { FieldClass = FlowField; CalcFormula = sum("DC Row".D); }
        field(5; D2; Decimal) { DecimalPlaces = 0 : 5; }
    }
    keys { key(PK; Id) { Clustered = true; } }
}

codeunit 50971 "DC Helper"
{
    procedure GetV(): Decimal
    begin
        exit(Round(1, 0.00001));
    end;
}

report 50972 "DC Dec"
{
    UsageCategory = None;
    dataset
    {
        dataitem(Row; "DC Row")
        {
            DataItemTableView = sorting(Id) where(Id = const(1));
            column(Name; D) { }
            column(Qualified; Row.D) { }
            column(Times1; D * 1) { }
            column(GlobalRecord; Mem.D) { }
            column(VarName; V) { }
            column(GetName; G.D) { }
            column(GetTimes2; G.D * 2) { }
            column(VarTimes1; V * 1) { }
            column(ArrElem; Arr[1]) { }
            column(Neg; -V) { }
            column(Paren; (V)) { }
            column(CallNoParens; GetV) { }
            column(CallParens; GetV()) { }
            column(MemberCall; Helper.GetV) { }
            column(SetInTrigger; W * 1) { }
            column(FlowTimes1; S * 1) { }
            column(FlowName; S) { }
            trigger OnAfterGetRecord()
            begin
                G.Get(2);
                V := Round(1, 0.00001);
                Arr[1] := Round(1, 0.00001);
                W := 2.50;
                CalcFields(S);
            end;
        }
    }
    trigger OnPreReport()
    begin
        Mem.D := Round(1, 0.00001);
    end;
    var
        G: Record "DC Row";
        Mem: Record "DC Row";
        Helper: Codeunit "DC Helper";
        V: Decimal;
        W: Decimal;
        Arr: array[2] of Decimal;

    procedure GetV(): Decimal
    begin
        exit(Round(1, 0.00001));
    end;
}

report 50973 "DC Temp"
{
    UsageCategory = None;
    dataset
    {
        dataitem(Tmp; "DC Row")
        {
            UseTemporary = true;
            column(TmpName; D) { }
            column(TmpTimes1; D * 1) { }
        }
    }
    trigger OnPreReport()
    begin
        Tmp.Id := 1;
        Tmp.D := Round(1, 0.00001);
        Tmp.Insert();
    end;
}

codeunit 50974 "DC Tests"
{
    local procedure Cols(var Tmp: Record "DC Row" temporary): Text
    var
        InS: InStream;
        Line: Text;
        R: Text;
    begin
        Tmp.B.CreateInStream(InS);
        while not InS.EOS() do begin
            InS.ReadText(Line);
            if Line.Contains('<Column ') then
                R += Line.Trim() + '|';
        end;
        exit(R);
    end;

    procedure Dec(): Text
    var
        Row: Record "DC Row";
        Tmp: Record "DC Row" temporary;
        OutS: OutStream;
    begin
        Row.Id := 1;
        Row.D := Round(1, 0.00001);
        Row.Insert();
        Row.Id := 2;
        Row.D := 1.50;
        Row.Insert();
        Tmp.B.CreateOutStream(OutS);
        Report.SaveAs(Report::"DC Dec", '', ReportFormat::Xml, OutS);
        exit(Cols(Tmp));
    end;

    procedure Temp(): Text
    var
        Tmp: Record "DC Row" temporary;
        OutS: OutStream;
    begin
        Tmp.B.CreateOutStream(OutS);
        Report.SaveAs(Report::"DC Temp", '', ReportFormat::Xml, OutS);
        exit(Cols(Tmp));
    end;

    procedure Sum(): Text
    var
        Tmp: Record "DC Row" temporary;
        OutS: OutStream;
    begin
        Tmp.B.CreateOutStream(OutS);
        Report.SaveAs(Report::"DC Sum", '', ReportFormat::Xml, OutS);
        exit(Cols(Tmp));
    end;

    procedure Kept(): Text
    var
        Tmp: Record "DC Row" temporary;
        OutS: OutStream;
    begin
        Tmp.B.CreateOutStream(OutS);
        Report.SaveAs(Report::"DC Kept", '', ReportFormat::Xml, OutS);
        exit(Cols(Tmp));
    end;
}

report 50976 "DC Sum"
{
    UsageCategory = None;
    dataset
    {
        dataitem(Tmp; "DC Row")
        {
            UseTemporary = true;
            column(SumOfHalves; Half + Half) { }
            trigger OnAfterGetRecord()
            begin
                Half := 0.50;
            end;
        }
    }
    trigger OnPreReport()
    begin
        Tmp.Id := 1;
        Tmp.Insert();
    end;
    var
        Half: Decimal;
}

report 50975 "DC Kept"
{
    UsageCategory = None;
    dataset
    {
        dataitem(Tmp; "DC Row")
        {
            UseTemporary = true;
            column(VarRound; VR) { }
            column(VarRoundPlaces; VR) { DecimalPlaces = 0 : 5; }
            column(VarLiteral; VL) { }
            column(VarZero; VZ) { }
            column(VarMinusOne; VM) { }
            column(VarOne; VO) { }
            column(OneThenTimes; VT) { }
            trigger OnAfterGetRecord()
            begin
                VR := Round(3, 0.25);
                VL := 2.50;
                VZ := 0.00;
                VM := -1.00;
                VO := 1.0;
                Half := 0.50;
                Two := 2;
                VT := Half * Two;
                VT := VT * 2.50;
            end;
        }
    }
    trigger OnPreReport()
    begin
        Tmp.Id := 1;
        Tmp.Insert();
    end;
    var
        VR: Decimal;
        VL: Decimal;
        VZ: Decimal;
        VM: Decimal;
        VO: Decimal;
        VT: Decimal;
        Half: Decimal;
        Two: Decimal;
}
"#;

fn column(lines: &str, name: &str) -> String {
    let start = format!("<Column name=\"{name}\"");
    lines
        .split('|')
        .find(|l| l.starts_with(&start))
        .unwrap_or_else(|| panic!("no column {name} in {lines}"))
        .to_string()
}

fn value(lines: &str, name: &str) -> String {
    let line = column(lines, name);
    let open = line.find('>').expect("a column line has a tag") + 1;
    let close = line.rfind("</Column>").expect("a column line ends");
    line[open..close].to_string()
}

/// corpus:"RPT DecCol Tests"/Dataset_Decimal_StoredField_RoundOf1 (`D05`, `D05Qualified`, `D05Times1` over the stored `Round(1, 0.00001)`), corpus:"RPT DecCol Tests"/Dataset_Decimal_NeverStored_GlobalRecordFields
/// (`RecRounded.D05` of a global record) and corpus:"RPT DecCol Tests"/Dataset_Decimal_NeverStored_GlobalVariables (`VarRounded`, a global variable): each is `1`.
#[test]
fn the_pinned_source_shapes_write_no_trailing_zeros() {
    let lines = text(al_testkit::run_in(FIXTURE, "DC Tests", "Dec"));
    for name in ["Name", "Qualified", "Times1", "GlobalRecord", "VarName"] {
        assert_eq!(value(&lines, name), "1", "{name}: {lines}");
    }
    // `Global.Field` of a global Record variable read by Get: the shape of :364, the value 1.50 stored.
    assert_eq!(value(&lines, "GetName"), "1.5", "{lines}");
}

/// The other source shapes write what the value holds (corpus:"RPT DecCol Tests"/Dataset_Decimal_Matrix_VariableTimesOne, corpus:"RPT DecCol Tests"/Dataset_Decimal_Matrix_ArrayElement, corpus:"RPT DecCol Tests"/Dataset_Decimal_Matrix_UnaryMinus, corpus:"RPT DecCol Tests"/Dataset_Decimal_Matrix_Parentheses, corpus:"RPT DecCol Tests"/Dataset_Decimal_Matrix_ProcedureCallWithParentheses, corpus:"RPT DecCol Tests"/Dataset_Decimal_Matrix_ProcedureCallWithoutParentheses, corpus:"RPT DecCol Tests"/Dataset_Decimal_Matrix_CodeunitMethodWithoutParentheses, corpus:"RPT DecCol Tests"/Dataset_Decimal_Matrix_RecordReadByGet_Field, corpus:"RPT DecCol Tests"/Dataset_Decimal_Matrix_RecordReadByGet_FieldTimesTwo, corpus:"RPT DecCol Tests"/Dataset_Decimal_Matrix_TriggerAssignedField, corpus:"RPT DecCol Tests"/Dataset_Decimal_Matrix_TriggerAssignedFieldTimesOne, corpus:"RPT DecCol Tests"/Dataset_Decimal_Matrix_FlowFieldAfterCalcFields, corpus:"RPT DecCol Tests"/Dataset_Decimal_Matrix_FlowFieldAfterCalcFieldsTimesOne): `Round(1, 0.00001)` is one,
/// written `1`, so a variable, an array element, unary minus, parentheses and the calls give `1` and `-1`; a row read from
/// the database has no trailing zeros (al-data `MemStore::as_database`), so the stored 1.50 read by Get times two is `3.0` and the
/// FlowField over the rows 1 and 1.50 is `2.5`. A variable set from the literal 2.50 keeps its scale (`W * 1`).
#[test]
fn the_other_source_shapes_write_what_the_value_holds() {
    let lines = text(al_testkit::run_in(FIXTURE, "DC Tests", "Dec"));
    for (name, want) in [
        ("GetTimes2", "3.0"),
        ("VarTimes1", "1"),
        ("ArrElem", "1"),
        ("Neg", "-1"),
        ("Paren", "1"),
        ("CallNoParens", "1"),
        ("CallParens", "1"),
        ("MemberCall", "1"),
        ("SetInTrigger", "2.50"),
        ("FlowTimes1", "2.5"),
        ("FlowName", "2.5"),
    ] {
        assert_eq!(value(&lines, name), want, "{name}: {lines}");
    }
}

/// A temporary data item keeps its rows in memory: its field set to `Round(1, 0.00001)` is `1`, by name and times one
/// (corpus:"RPT DecCol Tests"/Dataset_Decimal_Matrix_TemporaryDataItem).
#[test]
fn a_temporary_data_item_writes_what_the_value_holds() {
    let lines = text(al_testkit::run_in(FIXTURE, "DC Tests", "Temp"));
    assert_eq!(value(&lines, "TmpName"), "1", "{lines}");
    assert_eq!(value(&lines, "TmpTimes1"), "1", "{lines}");
}

/// A global Decimal variable by name writes the zeros the value holds, with or without the column's own DecimalPlaces, except
/// zero, one and minus one; a one that keeps its decimals carries them into a product (al-runner issue 7958;
/// corpus:"RPT DecRound Source Tests"/Dataset_Decimal_RoundScale_Variable_Round_AfterGetRecord, corpus:"RPT DecRound Source Tests"/Dataset_Decimal_RoundScale_Variable_Round_AfterGetRecord_OwnDecimalPlaces, corpus:"RPT DecRound Source Tests"/Dataset_Decimal_RoundScale_Variable_RoundWhole_AfterGetRecord, corpus:"RPT DecRound Source Tests"/Dataset_Decimal_RoundScale_Variable_RoundWhole_AfterGetRecord_OwnDecimalPlaces, corpus:"RPT DecRound Source Tests"/Dataset_Decimal_RoundScale_Variable_Literal_AfterGetRecord, corpus:"RPT DecRound Source Tests"/Dataset_Decimal_RoundScale_Variable_Literal_AfterGetRecord_OwnDecimalPlaces, corpus:"RPT DecRound Source Tests"/Dataset_Decimal_RoundScale_Variable_LiteralWhole_AfterGetRecord, corpus:"RPT DecRound Source Tests"/Dataset_Decimal_RoundScale_Variable_LiteralWhole_AfterGetRecord_OwnDecimalPlaces, corpus:"RPT DecRound Source Tests"/Dataset_Decimal_RoundScale_Variable_Literal_PreReport, corpus:"RPT DecRound Source Tests"/Dataset_Decimal_RoundScale_Variable_Literal_PreReport_OwnDecimalPlaces, corpus:"RPT DecRound Source Tests"/Dataset_Decimal_RoundScale_Variable_RoundWhole_PreReport, corpus:"RPT DecRound Source Tests"/Dataset_Decimal_RoundScale_Variable_RoundWhole_PreReport_OwnDecimalPlaces, corpus:"RPT DecRound Source Tests"/Dataset_Decimal_RoundScale_Variable_LiteralWhole_PreReport, corpus:"RPT DecRound Source Tests"/Dataset_Decimal_RoundScale_Variable_LiteralWhole_PreReport_OwnDecimalPlaces, corpus:"RPT DecRound Source Tests"/Dataset_Decimal_RoundScale_VariableColumnWithDecimalPlaces_FourRows).
#[test]
fn a_variable_writes_the_zeros_it_holds_except_zero_one_and_minus_one() {
    let lines = text(al_testkit::run_in(FIXTURE, "DC Tests", "Kept"));
    for (name, want) in [
        ("VarRound", "3.00"),
        ("VarRoundPlaces", "3.00"),
        ("VarLiteral", "2.50"),
        ("VarZero", "0"),
        ("VarMinusOne", "-1"),
        ("VarOne", "1"),
        ("OneThenTimes", "2.5000"),
    ] {
        assert_eq!(value(&lines, name), want, "{name}: {lines}");
    }
}

/// An expression column holding one with zeros (`Half + Half`, Half 0.50) writes `1`: tests/al-language/reports/dataset/
/// corpus:"RPT DecRound Source Tests"/Dataset_Decimal_RoundScale_Origin_SumWhole (`SumWholeExpr`).
#[test]
fn an_expression_holding_one_with_zeros_writes_1_unmarked() {
    use al_builtins::assumptions::{clear_hits, take_hits};
    clear_hits();
    let lines = text(al_testkit::run_in(FIXTURE, "DC Tests", "Sum"));
    assert_eq!(value(&lines, "SumOfHalves"), "1", "{lines}");
    assert!(take_hits().is_empty());
}
