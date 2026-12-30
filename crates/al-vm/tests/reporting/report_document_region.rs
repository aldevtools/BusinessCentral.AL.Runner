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
                Step = 'V': Log.Add(Format(Dec));
                Step = 'M': Log.Add(Format(Int, 0, '<integer thousand>'));
                Step = 'Y':
                    begin
                        Ok := Evaluate(D, Format(DMY2Date(5, 3, 2024)));
                        if Ok and (D = DMY2Date(5, 3, 2024)) then
                            Log.Add('5 March')
                        else
                            Log.Add('other');
                    end;
                Step = 'W':
                    begin
                        Ok := Evaluate(DT, Format(CreateDateTime(DMY2Date(5, 3, 2024), 143000T)));
                        if Ok and (DT = CreateDateTime(DMY2Date(5, 3, 2024), 143000T)) then Log.Add('14:30') else Log.Add('other');
                    end;
                Step = 'H': Read(Log, Format(Dec), 0);
                Step = 'J': Read(Log, Format(Dec), 9);
                Step = 'A': Evaluate(Dec, Format(Dec));
                Step = 'X': Log.Add(Format(Dec, 0, 9));
                Step.StartsWith('K'): Read(Log, Step.Substring(2), 0);
                Step.StartsWith('P'): Read(Log, Step.Substring(2), 9);
                Step.StartsWith('Z'): Evaluate(Dec, Step.Substring(2));
                Step.StartsWith('Q'): Evaluate(Dec, Step.Substring(2), 9);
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

    local procedure Read(var Log: Codeunit "DR Log"; Source: Text; Number: Integer)
    var
        Back: Decimal;
    begin
        if not Evaluate(Back, Source, Number) then
            Log.Add('false')
        else
            if Back = 12345 then
                Log.Add('12345')
            else
                if Back = 1234.5 then
                    Log.Add('1234.5')
                else
                    Log.Add('other');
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
fn en_us_reads_back_every_time_it_is_set_after_a_document() {
    // BC 28.5, standalone app: the value stays `en-US` whatever number of times it is set and whatever document was before.
    for (document, _, _) in DOCUMENTS {
        for language in ["L1033", "L1031", "L1036"] {
            let script = format!("{document} {language} Ren-US G Ren-US G Ren-US G V");
            assert_eq!(text(show(&script)), "[en-US];[en-US];[en-US];1,234.5;", "{script}");
        }
    }
    assert_eq!(
        text(show("L2067 Rnl-BE L1033 Ren-US G L2060 Rfr-BE G L1033 Ren-US G V")),
        "[en-US];[fr-BE];[en-US];1,234.5;"
    );
    assert_eq!(
        text(show("L2067 Rnl-BE L1033 Ren-US L1031 Ren-US G L1036 G Ren-US G")),
        "[en-US];[en-US];[en-US];"
    );
    assert_eq!(text(show("L1031 Rde-DE Ren-US G Ren-US G")), "[en-US];[en-US];");
    // No region before: it stays empty.
    for language in ["L1031", "L1033"] {
        assert_eq!(text(show(&format!("{language} Ren-US G Ren-US G"))), "[];[];");
    }
}

#[test]
fn a_grouped_integer_takes_the_regions_separator_in_any_spelling() {
    for (document, group, _) in DOCUMENTS {
        for script in [format!("{document} N M"), format!("{document} L1031 N M")] {
            let n = format!("1{group}234{group}567;");
            assert_eq!(text(show(&script)), format!("{n}{n}"), "{script}");
        }
    }
    assert_eq!(text(show("L2067 Rnl-BE L1030 M V")), "1.234.567;1.234,5;");
    assert_eq!(text(show("Rnl-BE L2067 N M S")), "1.234.567;1.234.567;1.234,5;");
}

#[test]
fn a_format_string_in_a_language_that_is_not_measured_is_refused() {
    for (document, _, _) in DOCUMENTS {
        refused(&format!("{document} L1044 S"));
        refused(&format!("{document} L1044 M"));
        refused(&format!("{document} L1044 N"));
    }
}

#[test]
fn a_decimal_keeps_the_regions_separators_after_the_language_changed() {
    for (document, group, point) in DOCUMENTS {
        let script = format!("{document} L1031 V");
        assert_eq!(text(show(&script)), format!("1{group}234{point}5;"), "{script}");
    }
}

#[test]
fn evaluate_of_a_decimal_in_a_document_reads_as_without_a_region() {
    for (document, _, _) in DOCUMENTS {
        for script in [
            format!("{document} H K1234,5 K1.234,5 K1234.5"),
            format!("{document} L1031 H K1234,5 K1.234,5 K1234.5"),
        ] {
            assert_eq!(text(show(&script)), "false;12345;false;1234.5;", "{script}");
        }
        let script = format!("{document} K1,234.5 K1\u{2019}234.5");
        assert_eq!(text(show(&script)), "1234.5;false;", "{script}");
    }
}

/// A text that BC rejects raises in the statement form, the region's own text and `1’234.5` alike (BC standalone app).
#[test]
fn a_rejected_decimal_text_raises_in_the_statement_form() {
    for (document, group, decimal) in DOCUMENTS {
        // de-CH writes `1’234.5`; every document rejects that text too.
        let own = format!("1{group}234{decimal}5");
        for (script, rejected) in [
            (format!("{document} A"), own.as_str()),
            (format!("{document} Z1\u{2019}234.5"), "1\u{2019}234.5"),
            (format!("{document} Q1\u{2019}234.5"), "1\u{2019}234.5"),
            (format!("{document} Q1234,5"), "1234,5"),
            (format!("{document} Q1,234.5"), "1,234.5"),
        ] {
            let message = format!("The value \"{rejected}\" can't be evaluated into type Decimal.");
            match show(&script) {
                Err(Signal::Error(e)) => assert_eq!(e.message.to_string(), message, "{script}"),
                other => panic!("{script}: expected the Evaluate error, got {other:?}"),
            }
        }
        let accepted = format!("{document} Z1234.5 Z1234,5 Z1,234.5 Q1234.5 G");
        show(&accepted).unwrap_or_else(|e| panic!("{accepted}: {e:?}"));
    }
}

/// Every grouped number with `’`, or with the region's own group separator, is rejected (BC standalone app). nl-BE's `.` is
/// the decimal point there, so `1.000` is 1.
#[test]
fn a_grouped_decimal_text_is_rejected_in_a_document_whatever_its_value() {
    for (document, group, decimal) in DOCUMENTS {
        for (g, d) in [("\u{2019}", "."), (group, decimal)] {
            for form in ["1g000", "12g345d5", "1g234g567d5", "-1g234d5", "1g23d5", "1g234g567"] {
                let written = form.replace('g', g).replace('d', d);
                let one = written == "1.000";
                let script = format!("{document} K{written} P{written}");
                // 1 with 0 and 9, a value that `Read` calls `other`.
                let expected = if one { "other;other;" } else { "false;false;" };
                assert_eq!(text(show(&script)), expected, "{script}");
                for statement in [format!("{document} Z{written}"), format!("{document} Q{written}")] {
                    match show(&statement) {
                        Err(Signal::Error(e)) => assert_eq!(
                            e.message.to_string(),
                            format!("The value \"{written}\" can't be evaluated into type Decimal.")
                        ),
                        Ok(_) if one => {}
                        other => panic!("{statement}: expected the Evaluate error, got {other:?}"),
                    }
                }
            }
        }
    }
}

/// Unmeasured mixes of a group and a decimal separator keep the answer of `Evaluate` elsewhere, a refusal.
#[test]
fn an_unmeasured_grouped_decimal_text_stays_refused() {
    for script in [
        "L2055 Rde-CH K1\u{2019}234,5",
        "L2067 Rnl-BE K1\u{2019}234.567.5",
        "L2055 Rde-CH K\u{2019}234",
        "L2055 Rde-CH K1234\u{2019}",
        "K1\u{2019}000",
    ] {
        refused(script);
    }
}

#[test]
fn evaluate_of_a_decimal_with_format_9_in_a_document() {
    for (document, _, _) in DOCUMENTS {
        let script = format!("{document} J P1234.5 P1234,5 P1,234.5 P1\u{2019}234.5");
        assert_eq!(text(show(&script)), "false;1234.5;false;false;false;", "{script}");
    }
}

/// Format 9 writes plain digits, as without a region (BC standalone app: `Format(Back, 0, 9)` in these documents).
#[test]
fn a_decimal_in_format_9_writes_plain_digits_in_a_document() {
    for (document, _, _) in DOCUMENTS {
        let script = format!("{document} X");
        assert_eq!(text(show(&script)), "1234.5;", "{script}");
    }
}

#[test]
fn a_date_under_a_region_set_before_the_language_reads_back() {
    for script in ["Rnl-BE L2067 Y W", "Rde-DE L1031 Y W", "Rde-DE Y W", "Ren-US L1033 Y W"] {
        assert_eq!(text(show(script)), "5 March;14:30;", "{script}");
    }
    // Another text or region: main's answer, the month first.
    assert_eq!(text(show("Rde-DE E05/03/24")), "3 May;");
    assert_eq!(text(show("Rde-CH E05/03/24")), "3 May;");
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
