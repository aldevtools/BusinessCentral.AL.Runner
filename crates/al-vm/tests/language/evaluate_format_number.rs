//! `Evaluate` with the format numbers 1 and 2 where the corpus file of issue 12491 has no case: a short US date with a
//! time into a local variable, and a Duration's rejected texts with format number 0 (assumption `evaluate-format-one-two`,
//! corpus PR 3064).

fn run(src: &str) -> String {
    match al_testkit::run_with(src, "C", "F", vec![]) {
        Ok((v, _)) => al_testkit::text(Ok(v)),
        Err(e) => panic!("{e:?}"),
    }
}

#[test]
fn a_short_us_date_with_a_time_reads_alike_with_the_formats_0_to_2() {
    let src = "codeunit 50100 C { procedure F(): Text var D: Date; DT: DateTime; R: Text; I: Integer; begin \
        for I := 0 to 2 do begin \
        D := 0D; R += Format(Evaluate(D, '10/16/26 12:00 PM', I)) + ' ' + Format(D, 0, 9) + ';'; \
        DT := 0DT; R += Format(Evaluate(DT, '10/16/26', I)) + ';'; end; exit(R); end; }";
    let got = run(src);
    let one = &got[..got.len() / 3];
    assert_eq!(one, "Yes 2026-10-16;Yes;");
    assert_eq!(got, one.repeat(3));
}

#[test]
fn a_duration_rejects_the_measured_texts_with_the_formats_0_to_2() {
    let src = "codeunit 50100 C { procedure F(): Text var D: Duration; R: Text; I: Integer; begin \
        for I := 0 to 2 do begin D := 7; \
        R += Format(Evaluate(D, 'Name', I)) + Format(Evaluate(D, '1:30', I)) + Format(Evaluate(D, 'P1DT2H3M4.005S', I)) \
        + Format(D / 1) + ';'; end; exit(R); end; }";
    assert_eq!(run(src), "NoNoNo7;".repeat(3));
}
