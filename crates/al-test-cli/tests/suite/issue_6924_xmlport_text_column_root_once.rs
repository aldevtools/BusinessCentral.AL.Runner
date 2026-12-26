//! The refusals, marks and two texts of the XmlPort export of a text element column (VariableText) and of a root table element with
//! MaxOccurs = Once and MinOccurs = Zero (al-runner issue 6924; corpus PR 2016, XpTextTableDelimiterAndStates.al and
//! XpRootTableOnceZeroRows.al). The values are the neighbor app's and the corpus cases'; this file reaches the refusal texts and the
//! assumption marks, which no corpus case can. The two texts are the ones BC 28.5 wrote for exactly these ports.

use al_builtins::assumptions::Assumption;
use al_testkit::outcomes_and_marks_in;
use al_testrun::Outcome;

const SRC: &str = r#"
table 50100 "Row"
{
    fields { field(1; Id; Integer) { } field(2; Name; Text[30]) { } }
    keys { key(PK; Id) { Clustered = true; } }
}
table 50101 "Row2"
{
    fields { field(1; Id; Integer) { } }
    keys { key(PK; Id) { Clustered = true; } }
}
table 50102 "Blob"
{
    fields { field(1; Id; Integer) { } field(2; Data; Blob) { } }
    keys { key(PK; Id) { Clustered = true; } }
}
xmlport 50100 "Pinned"
{
    Direction = Export; Format = VariableText; UseRequestPage = false; FieldDelimiter = '<None>'; FieldSeparator = ',';
    schema { textelement(Root) { tableelement(R; "Row") {
        fieldelement(Id; R.Id) { }
        textelement(Extra) { trigger OnBeforePassVariable() begin Extra := 'x'; end; }
    } } }
}
xmlport 50101 "DefaultDelimiter"
{
    Direction = Export; Format = VariableText; UseRequestPage = false; FieldSeparator = ',';
    schema { textelement(Root) { tableelement(R; "Row") {
        fieldelement(Id; R.Id) { }
        textelement(Extra) { trigger OnBeforePassVariable() begin Extra := 'x'; end; }
    } } }
}
xmlport 50102 "TwoCharDelimiter"
{
    Direction = Export; Format = VariableText; UseRequestPage = false; FieldDelimiter = 'ab'; FieldSeparator = ',';
    schema { textelement(Root) { tableelement(R; "Row") {
        fieldelement(Id; R.Id) { }
        textelement(Extra) { trigger OnBeforePassVariable() begin Extra := 'x'; end; }
    } } }
}
xmlport 50103 "SkipInPassVariable"
{
    Direction = Export; Format = VariableText; UseRequestPage = false; FieldDelimiter = '<None>'; FieldSeparator = ',';
    schema { textelement(Root) { tableelement(R; "Row") {
        fieldelement(Id; R.Id) { }
        textelement(Extra) { trigger OnBeforePassVariable() begin currXMLport.Skip(); end; }
    } } }
}
xmlport 50104 "BesideSecondTable"
{
    Direction = Export; Format = VariableText; UseRequestPage = false; FieldDelimiter = '<None>'; FieldSeparator = ',';
    schema { textelement(Root) {
        tableelement(R; "Row") {
            fieldelement(Id; R.Id) { }
            textelement(Extra) { trigger OnBeforePassVariable() begin Extra := 'x'; end; }
        }
        tableelement(S; "Row2") { fieldelement(Id; S.Id) { } }
    } }
}
xmlport 50105 "RootNoTrigger"
{
    Format = Xml; FormatEvaluate = Legacy; Direction = Export; Encoding = UTF8; UseRequestPage = false;
    schema { tableelement(Party; "Row") { MaxOccurs = Once; MinOccurs = Zero; fieldelement(Id; Party.Id) { } } }
}
xmlport 50106 "RootEmptyTrigger"
{
    Format = Xml; FormatEvaluate = Legacy; Direction = Export; Encoding = UTF8; UseRequestPage = false;
    schema { tableelement(Party; "Row") { MaxOccurs = Once; MinOccurs = Zero; fieldelement(Id; Party.Id) { }
        trigger OnAfterGetRecord() begin end; } }
}
xmlport 50107 "RootSkip"
{
    Format = Xml; FormatEvaluate = Legacy; Direction = Export; Encoding = UTF8; UseRequestPage = false;
    schema { tableelement(Party; "Row") { MaxOccurs = Once; MinOccurs = Zero; fieldelement(Id; Party.Id) { }
        trigger OnAfterGetRecord() begin currXMLport.Skip(); end; } }
}
xmlport 50108 "RootTextUnbounded"
{
    Format = Xml; FormatEvaluate = Legacy; Direction = Export; Encoding = UTF8; UseRequestPage = false;
    schema { tableelement(Party; "Row") { MaxOccurs = Once; MinOccurs = Zero; fieldelement(Id; Party.Id) { }
        textelement(Extra) { MaxOccurs = Unbounded; }
        trigger OnAfterGetRecord() begin end; } }
}
"#;

/// One test codeunit per port: a refused test leaves its state to the next one of the same codeunit. `check` runs after the
/// export.
fn codeunit(name: &str, port: &str, rows: u32, check: &str) -> String {
    format!(
        r#"
codeunit 50199 "{name}"
{{
    Subtype = Test;

    [Test]
    procedure Export()
    var
        R: Record "Row";
        TempBlob: Record "Blob" temporary;
        OutS: OutStream;
        InS: InStream;
        Data: Text;
        CrLf: Text[2];
        i: Integer;
    begin
        for i := 1 to {rows} do begin
            R.Id := i;
            R.Insert();
        end;
        TempBlob.Data.CreateOutStream(OutS);
        Xmlport.Export(Xmlport::"{port}", OutS);
        {check}
    end;
}}
"#
    )
}

fn run(port: &str, rows: u32) -> (Outcome, Vec<Assumption>) {
    run_checked(port, rows, "")
}

fn run_checked(port: &str, rows: u32, check: &str) -> (Outcome, Vec<Assumption>) {
    let name = format!("Run {port} {rows}");
    let src = format!("{SRC}{}", codeunit(&name, port, rows, check));
    let mut out = outcomes_and_marks_in(&src, &name);
    assert_eq!(out.len(), 1);
    let (_, outcome, marks) = out.remove(0);
    (outcome, marks)
}

/// The export writes `text` (a CR LF as `|`) and passes through the assumptions `marks`.
fn writes(port: &str, rows: u32, text: &str, marks: &[Assumption]) {
    let check = format!(
        "CrLf[1] := 13; CrLf[2] := 10; TempBlob.Data.CreateInStream(InS); InS.Read(Data); Data := Data.Replace(CrLf, '|');
        if Data <> '{text}' then Error('wrote %1', Data);"
    );
    let (outcome, got) = run_checked(port, rows, &check);
    assert!(matches!(outcome, Outcome::Pass), "{port}: {outcome:?}");
    assert_eq!(got, marks, "{port}");
}

fn refused(port: &str, rows: u32, text: &str) {
    let (outcome, _) = run(port, rows);
    assert!(
        matches!(&outcome, Outcome::NotRun(w) if w.contains(text)),
        "{port}: {outcome:?}"
    );
}

#[test]
fn text_column_with_a_two_character_delimiter_refuses() {
    refused("TwoCharDelimiter", 2, "FieldDelimiter of two or more characters");
}

#[test]
fn skip_in_pass_variable_leaves_out_the_text_column() {
    writes("SkipInPassVariable", 2, "1|2", &[Assumption::XmlportTextColumnFlow]);
}

#[test]
fn text_column_beside_a_second_table_element_without_a_record_ends_with_the_table_separator() {
    writes(
        "BesideSecondTable",
        2,
        "1,x|2,x||",
        &[
            Assumption::XmlportTextColumnsBesideTables,
            Assumption::XmlportTextTableWithoutRecord,
        ],
    );
}

#[test]
fn text_column_of_the_pinned_shape_is_clean_and_other_delimiters_are_marked() {
    let (outcome, marks) = run("Pinned", 2);
    assert!(matches!(outcome, Outcome::Pass), "{outcome:?}");
    assert!(marks.is_empty(), "{marks:?}");
    let (outcome, marks) = run("DefaultDelimiter", 2);
    assert!(matches!(outcome, Outcome::Pass), "{outcome:?}");
    assert_eq!(marks, vec![Assumption::XmlportTextColumnStates]);
}

#[test]
fn root_once_zero_is_clean_for_the_pinned_cases_and_marked_for_the_rest() {
    for (port, rows, marked) in [
        ("RootEmptyTrigger", 0, false),
        ("RootEmptyTrigger", 1, false),
        ("RootEmptyTrigger", 2, false),
        ("RootEmptyTrigger", 3, true),
        ("RootNoTrigger", 2, true),
        ("RootSkip", 2, true),
    ] {
        let (outcome, marks) = run(port, rows);
        assert!(matches!(outcome, Outcome::Pass), "{port} {rows}: {outcome:?}");
        let want: Vec<Assumption> = if marked {
            vec![Assumption::XmlportRootOnceZeroRows]
        } else {
            vec![]
        };
        assert_eq!(marks, want, "{port} {rows}");
    }
}

#[test]
fn root_once_zero_with_a_text_child_that_declares_max_occurs_keeps_the_refusal() {
    let (outcome, _) = run("RootTextUnbounded", 1);
    assert!(matches!(outcome, Outcome::NotRun(_)), "{outcome:?}");
}
