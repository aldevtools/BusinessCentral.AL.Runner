//! `Evaluate` with the format numbers 0 to 2: the Duration texts of numbers, an empty text and a number past the members
//! into a platform option, a RecordId by a table name prefix, and the numbers 1 and 2 under a report format region
//! (assumption `evaluate-format-one-two`, corpus PR 3064).

fn run(src: &str) -> String {
    match al_testkit::run_with(src, "C", "F", vec![]) {
        Ok((v, _)) => al_testkit::text(Ok(v)),
        Err(e) => panic!("{e:?}"),
    }
}

#[test]
fn a_duration_reads_the_measured_texts_of_numbers_and_words() {
    let src = "codeunit 50100 C { \
        procedure One(T: Text; N: Integer): Text var D: Duration; B: Boolean; begin \
        B := Evaluate(D, T, N); exit(Format(B) + ' ' + Format(D / 1, 0, 9) + ';'); end; \
        procedure F(): Text var I: Integer; R: Text; begin \
        for I := 0 to 1 do R += One('1 4', I) + One('- 2 hours', I) + One('1.5 days', I) + One('2h ', I) \
        + One('2 hours abc', I); \
        R += One('  7 ', 2) + One('1 0 2', 2) + One('2 4', 2) + One('1 0 1 0', 2) + One('- 2 hours', 2); exit(R); end; }";
    let words = "Yes 100800000;Yes -7200000;Yes 129600000;No 0;No 0;";
    let two = "Yes 25200000;Yes 93600000;Yes 120000;No 0;No 0;";
    assert_eq!(run(src), format!("{words}{words}{two}"));
}

#[test]
fn a_platform_option_reads_an_empty_text_as_its_first_member_and_no_number_past_them() {
    let src = "codeunit 50100 C { procedure F(): Text var E: TextEncoding; C: ClientType; R: Text; I: Integer; \
        begin for I := 0 to 2 do begin \
        E := TextEncoding::UTF16; R += Format(Evaluate(E, '99', I)) + ' ' + Format(E) + ' '; \
        R += Format(Evaluate(E, '', I)) + ' ' + Format(E) + ' '; \
        C := ClientType::Web; R += Format(Evaluate(C, '', I)) + ' ' + Format(C = ClientType::Web) + ';'; \
        end; exit(R); end; }";
    assert_eq!(run(src), "No UTF16 Yes MSDos Yes No;".repeat(3));
}

#[test]
fn a_record_id_reads_the_table_with_the_lowest_id_among_the_names_with_that_prefix() {
    let src = "table 50100 \"Zq Pick Zeta\" { fields { field(1; Id; Integer) { } } } \
        table 50101 \"Zq Pick Alpha\" { fields { field(1; Id; Integer) { } } } \
        codeunit 50100 C { procedure F(): Text var Id: RecordId; R: Text; I: Integer; begin \
        for I := 0 to 2 do begin \
        R += Format(Evaluate(Id, 'Zq Pick: 1', I)) + ' ' + Format(Id.TableNo()) + ';'; end; exit(R); end; }";
    assert_eq!(run(src), "Yes 50100;".repeat(3));
}

#[test]
fn the_numbers_one_and_two_read_as_zero_under_the_region_of_a_report() {
    let src = "codeunit 50101 State { SingleInstance = true; var Out: Text; \
        procedure Put(T: Text) begin Out := T; end; procedure Get(): Text begin exit(Out); end; } \
        report 50100 R { UseRequestPage = false; ProcessingOnly = true; trigger OnPreReport() \
        var State: Codeunit State; D: Decimal; N: Integer; B: Boolean; Day: Date; T: Text; I: Integer; begin \
        CurrReport.FormatRegion := 'de-DE'; for I := 0 to 2 do begin \
        T += Format(Evaluate(D, '1,5', I)) + ' ' + Format(D / 1 = 15) + ' '; \
        T += Format(Evaluate(N, '12', I)) + ' ' + Format(Evaluate(B, 'Yes', I)) + ' '; \
        T += Format(Evaluate(Day, '05.04.26', I)) + ' ' + Format(Day = DMY2Date(5, 4, 2026)) + ';'; end; \
        State.Put(T); end; } \
        codeunit 50100 C { procedure F(): Text var State: Codeunit State; begin \
        Report.Run(Report::R, false); exit(State.Get()); end; }";
    assert_eq!(run(src), "Yes Yes Yes Yes Yes Yes;".repeat(3));
}

fn refusal(src: &str) -> String {
    match al_testkit::run_with(src, "C", "F", vec![]) {
        Ok((v, _)) => panic!("served: {}", al_testkit::text(Ok(v))),
        Err(e) => format!("{e:?}"),
    }
}

#[test]
fn a_duration_text_of_numbers_that_was_not_measured_is_refused_with_format_2() {
    for text in [
        "1 0 25 2",
        "1 0 2 10",
        "1.5 0 1 2",
        "1 7 1 0",
        "1 0 2 3 4",
        "1 0 05 2",
        " 1 0 25 2",
        "1 0 2 3 -4",
        "?",
        "1e3",
    ] {
        let src = format!(
            "codeunit 50100 C {{ procedure F(): Boolean var D: Duration; begin exit(Evaluate(D, '{text}', 2)); end; }}"
        );
        let message = refusal(&src);
        assert!(message.contains("format 2 (not pinned)"), "{text}: {message}");
    }
}

#[test]
fn the_numbers_one_and_two_stay_refused_where_the_region_reader_does_not_read() {
    for (globals, locals, target) in [
        ("G: DateTime;", "", "G"),
        ("", "var A: array[2] of DateTime;", "A[1]"),
        ("", "var Row: Record T;", "Row.At"),
    ] {
        for number in [1, 2] {
            let src = format!(
                "table 50100 T {{ fields {{ field(1; Id; Integer) {{ }} field(2; At; DateTime) {{ }} }} }} \
                 report 50100 R {{ UseRequestPage = false; ProcessingOnly = true; var {globals} N: Integer; \
                 trigger OnPreReport() {locals} begin CurrReport.FormatRegion := 'de-DE'; \
                 if Evaluate({target}, '05.04.26 12:00', {number}) then; end; }} \
                 codeunit 50100 C {{ procedure F() begin Report.Run(Report::R, false); end; }}"
            );
            let message = refusal(&src);
            assert!(
                message.contains(&format!("format number {number}")),
                "{target}: {message}"
            );
        }
    }
}
