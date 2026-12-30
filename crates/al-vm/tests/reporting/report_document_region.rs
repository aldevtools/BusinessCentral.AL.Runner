//! A report document whose region a trigger set after the language (assumption `report-document-culture-pairs`, corpus
//! PR 3087): the words for true and false, `en-US` read back, format strings, `Evaluate` of a Date and the invalid-format error.

use al_builtins::native::Signal;
use al_builtins::value::Value;
use al_testkit::text;

/// Steps, split at blanks: `L<id>` language, `R<name>` region, `G` region read back, `T` and `F` a Boolean, `S` and `C` a format
/// string on a Decimal without and with `<Comma,.>`, `I` the string of `S` on an Integer, `N` a grouped Integer, `E` the
/// short date read back, `E<text>` that text read as a Date, `O<text>` as a DateTime, `9` a date in format 9.
const FIXTURE: &str = r#"
codeunit 50980 "DR Log"
{
    SingleInstance = true;
    var Script: Text; Seen: Text;
    procedure Start(NewScript: Text) begin Script := NewScript; Seen := ''; end;
    procedure Take(): Text begin exit(Script); end;
    procedure Add(Entry: Text) begin Seen += Entry + ';'; end;
    procedure Result(): Text begin exit(Seen); end;
}

report 50981 "DR Run"
{
    UseRequestPage = false;
    ProcessingOnly = true;
    trigger OnPreReport()
    var
        Log: Codeunit "DR Log";
        Step: Text;
        LanguageId: Integer;
        Dec: Decimal;
        Int: Integer;
        D: Date;
        DT: DateTime;
        Ok: Boolean;
    begin
        Dec := 1234.5;
        Int := 1234567;
        foreach Step in Log.Take().Split(' ') do
            case true of
                Step = 'G': Log.Add('[' + CurrReport.FormatRegion + ']');
                Step = 'T': Log.Add(Format(true));
                Step = 'F': Log.Add(Format(false));
                Step = 'S': Log.Add(Format(Dec, 0, '<Integer Thousand><Decimals>'));
                Step = 'C': Log.Add(Format(Dec, 0, '<Integer Thousand><Decimals><Comma,.>'));
                Step = 'I': Log.Add(Format(Int, 0, '<Integer Thousand><Decimals>'));
                Step = 'N': Log.Add(Format(Int, 0, '<Integer Thousand>'));
                Step = '9':
                    begin
                        Ok := Evaluate(D, '2024-03-05', 9);
                        Log.Add(Format(D, 0, 9));
                    end;
                Step = 'E':
                    begin
                        Ok := Evaluate(D, Format(DMY2Date(5, 3, 2024)));
                        Log.Add(Format(Ok, 0, 9) + '|' + Format(D, 0, 9));
                    end;
                Step.StartsWith('E'):
                    begin
                        Ok := Evaluate(D, Step.Substring(2));
                        if Ok and (D = DMY2Date(3, 5, 2024)) then
                            Log.Add('3 May')
                        else
                            Log.Add('other');
                    end;
                Step.StartsWith('O'):
                    begin
                        Ok := Evaluate(DT, Step.Substring(2));
                        Log.Add(Format(Ok, 0, 9) + '|' + Format(DT, 0, 9));
                    end;
                Step.StartsWith('L'):
                    begin
                        Evaluate(LanguageId, Step.Substring(2));
                        CurrReport.Language := LanguageId;
                    end;
                Step.StartsWith('R'): CurrReport.FormatRegion := Step.Substring(2);
            end;
    end;
}

codeunit 50982 "DR Tests"
{
    procedure Show(Script: Text): Text
    var
        Log: Codeunit "DR Log";
    begin
        Log.Start(Script);
        Report.Run(Report::"DR Run", false);
        exit(Log.Result());
    end;
}
"#;

fn show(script: &str) -> Result<Value, Signal> {
    al_testkit::run_with(FIXTURE, "DR Tests", "Show", vec![Value::Text(script.into())]).map(|(v, _)| v)
}

fn refused(script: &str) {
    match show(script) {
        Err(Signal::Unsupported(_)) => {}
        other => panic!("{script}: expected a refusal, got {other:?}"),
    }
}

/// The four measured documents: language, region, the group and the decimal separator.
const DOCUMENTS: [(&str, &str, &str); 4] = [
    ("L2067 Rnl-BE", ".", ","),
    ("L2060 Rfr-BE", "\u{202F}", ","),
    ("L2055 Rde-CH", "\u{2019}", "."),
    ("L4108 Rfr-CH", "\u{A0}", ","),
];

#[test]
fn the_words_for_true_and_false_are_the_document_languages() {
    for (script, words) in [
        ("L2060 Rfr-BE T F", "Oui;Non;"),
        ("L2060 Rnl-BE T F", "Oui;Non;"),
        ("L4108 Rfr-CH T F", "Oui;Non;"),
        ("L2055 Rde-CH T F", "Ja;Nein;"),
        ("L2067 Rnl-BE T F", "Ja;Nee;"),
        ("L1033 Rnl-BE T F", "Yes;No;"),
    ] {
        assert_eq!(text(show(script)), words, "{script}");
    }
}

#[test]
fn en_us_after_a_document_reads_back() {
    for (document, _, _) in DOCUMENTS {
        for language in ["L1033", "L1031", "L1036"] {
            let script = format!("{document} {language} Ren-US G");
            assert_eq!(text(show(&script)), "[en-US];", "{script}");
        }
    }
    // A region that no document set: empty, as before.
    assert_eq!(text(show("Rde-CH L1031 Ren-US G")), "[];");
}

#[test]
fn a_format_string_keeps_the_region_when_the_language_becomes_german() {
    for (document, group, point) in DOCUMENTS {
        let script = format!("{document} L1031 S C");
        assert_eq!(
            text(show(&script)),
            format!("1{group}234{point}5;1{group}234.5;"),
            "{script}"
        );
    }
}

#[test]
fn a_format_string_in_a_language_or_type_that_is_not_measured_is_refused() {
    for (document, _, _) in DOCUMENTS {
        refused(&format!("{document} L1030 S"));
        refused(&format!("{document} N"));
    }
}

#[test]
fn a_grouped_integer_after_a_region_set_first_keeps_the_en_us_separators() {
    // Nobody measured it: main's answer. The Decimal beside it is measured (corpus PR 3087,
    // `Docs_RegionFirst_Run_AsLanguageFirst`).
    assert_eq!(text(show("Rnl-BE L2067 N S")), "1,234,567;1.234,5;");
}

#[test]
fn a_date_is_read_in_the_order_of_the_region() {
    for (document, _, _) in DOCUMENTS {
        let script = format!("{document} E 9");
        assert_eq!(text(show(&script)), "true|2024-03-05;2024-03-05;", "{script}");
    }
}

#[test]
fn another_date_text_or_state_is_refused() {
    refused("L2067 Rnl-BE E05.03.24");
    refused("L2067 Rnl-BE E05/03/2024");
    refused("L2067 Rnl-BE E03/25/24");
    refused("L2067 Rnl-BE Etoday");
    refused("L2055 Rde-CH E05/03/24");
    refused("L2067 Rnl-BE L1031 E05/03/24");
    refused("L2067 Rnl-BE O05/03/24");
    // No document: main's month first.
    assert_eq!(text(show("E05/03/24")), "3 May;");
    assert_eq!(text(show("Rde-CH E05/03/24")), "3 May;");
}

#[test]
fn the_invalid_format_error_is_english_in_a_document() {
    let message = |script: &str| match show(script) {
        Err(Signal::Error(e)) => e.message,
        other => panic!("{script}: expected an error, got {other:?}"),
    };
    let english =
        "An invalid field or attribute has been specified for the 'Format' property.\\\\<Integer Thousand><Decimals>";
    for (document, _, _) in DOCUMENTS {
        assert_eq!(message(&format!("{document} I")), english);
        assert_eq!(message(&format!("{document} L1031 I")), english);
    }
    // No document: main's German text.
    assert!(message("L1031 I").starts_with("Ein ung\u{fc}ltiges Feld"));
}
