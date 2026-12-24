//! What the corpus cannot assert about a whole `CopyStream` over longer content (assumption `copystream-cuts-blob`): the
//! refusal of a read of freed memory, and the copies that keep the rest because the runner has one write position per Blob.

use al_builtins::native::Signal;
use al_builtins::value::Value;

/// Runs `body` with `T` on '0123456789abcdef', `O` a new OutStream on it, and `S` an InStream on 'XYZ'.
fn run(body: &str) -> Result<Value, Signal> {
    let src = format!(
        r#"
table 60008 "ALT Blob"
{{
    fields {{ field(1; "Code"; Code[20]) {{ }} field(3; Data; Blob) {{ }} }}
    keys {{ key(PK; "Code") {{ }} }}
}}
codeunit 50100 C
{{
    procedure F(): Text
    var
        T, Source: Record "ALT Blob";
        O, Newer: OutStream;
        S, Before: InStream;
        Found: Text;
    begin
        Source.Data.CreateOutStream(O);
        O.WriteText('XYZ');
        Source.Data.CreateInStream(S);
        T.Data.CreateOutStream(O);
        O.WriteText('0123456789abcdef');
        T.Data.CreateInStream(Before);
        T.Data.CreateOutStream(O);
        {body}
    end;

    local procedure Content(var T: Record "ALT Blob") Found: Text
    var
        I: InStream;
    begin
        T.Data.CreateInStream(I);
        I.ReadText(Found);
    end;
}}"#
    );
    al_testkit::run_in(&src, "C", "F")
}

fn text(body: &str) -> String {
    match run(body) {
        Ok(Value::Text(s)) => s.to_string(),
        other => panic!("{other:?}"),
    }
}

#[test]
fn a_read_beyond_the_new_end_is_refused() {
    let got = run("Before.ReadText(Found, 5); CopyStream(O, S); Before.ReadText(Found); exit(Found);");
    assert!(matches!(got, Err(Signal::Unsupported(_))), "{got:?}");
}

#[test]
fn a_read_beyond_the_kept_end_is_answered_when_a_count_was_given() {
    let got = text("Before.ReadText(Found, 5); CopyStream(O, S, 3); Before.ReadText(Found); exit(Found);");
    assert_eq!(got, "56789abcdef");
}

#[test]
fn a_copy_through_the_newest_out_stream_cuts() {
    assert_eq!(text("CopyStream(O, S); exit(Content(T));"), "XYZ");
}

#[test]
fn a_copy_through_an_older_out_stream_keeps_the_rest() {
    let got = text("T.Data.CreateOutStream(Newer); CopyStream(O, S); exit(Content(T));");
    assert_eq!(got, "XYZ3456789abcdef");
}

#[test]
fn a_copy_after_a_use_of_an_older_out_stream_keeps_the_rest() {
    let got = text("T.Data.CreateOutStream(Newer); O.WriteText('12'); CopyStream(Newer, S); exit(Content(T));");
    assert_eq!(got, "12XYZ56789abcdef");
}
