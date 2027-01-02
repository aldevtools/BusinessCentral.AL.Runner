//! Format of a JsonValue that holds a value is its WriteTo text at standard formats 0, 1 and 2; standard format 9 raises
//! InvalidStandardFormat (corpus:"LT Y44 Format JsonValue", corpus PR 962).

fn run(body: &str) -> String {
    let src = format!(
        "codeunit 50600 C {{ procedure F(): Text var V: JsonValue; I: Integer; D: Decimal; T: Text; Ch: Char;
            Op: Option A,B,C,D; Dt: Date; Tm: Time; R: Text; begin {body} end; }}"
    );
    al_testkit::text(al_testkit::run_in(&src, "C", "F"))
}

/// corpus:"LT Y44 Format JsonValue" FormatJsonValue_Numbers, _TextLike, _DateTime.
#[test]
fn format_of_a_json_value_is_its_write_to_text() {
    let got = run("I := 42; V.SetValue(I); R := Format(V);
        D := 12.5; V.SetValue(D); R += '|' + Format(V);
        Ch := 'A'; V.SetValue(Ch); R += '|' + Format(V);
        Op := Op::D; V.SetValue(Op); R += '|' + Format(V);
        T := 'x'; V.SetValue(T); R += '|' + Format(V);
        Dt := 20240315D; V.SetValue(Dt); R += '|' + Format(V);
        Tm := 143015.123T; V.SetValue(Tm); R += '|' + Format(V);
        V.SetValue(false); R += '|' + Format(V);
        exit(R);");
    assert_eq!(got, r#"42|12.5|65|3|"x"|"2024-03-15"|"14:30:15.123"|false"#);
}

/// corpus:"LT Y44 Format JsonValue" FormatJsonValue_StandardFormats_Scalars, _DatesAndNull.
#[test]
fn standard_formats_1_and_2_give_the_same_text_and_9_raises() {
    let got = run("T := 'x'; V.SetValue(T); R := Format(V, 0, 1) + '|' + Format(V, 0, 2);
        V.SetValueToNull(); R += '|' + Format(V, 0, 1) + '|' + Format(V, 0, 2);
        I := 42; V.SetValue(I); asserterror Format(V, 0, 9); R += '|' + GetLastErrorText() + '|' + GetLastErrorCode();
        V.SetValueToNull(); asserterror Format(V, 0, 9); R += '|' + GetLastErrorCode();
        exit(R);");
    assert_eq!(
        got,
        r#""x"|"x"|null|null|Standard format number 9 does not exist for the type 'JsonValue'.|InvalidStandardFormat|InvalidStandardFormat"#
    );
}

/// Standard formats 3 to 8 do not exist for a JsonValue (assumption `format-json-any-content`).
#[test]
fn standard_format_4_of_a_json_value_raises() {
    let got = run("I := 42; V.SetValue(I); asserterror Format(V, 0, 4);
        exit(GetLastErrorCode() + '|' + GetLastErrorText());");
    assert_eq!(
        got,
        "InvalidStandardFormat|Standard format number 4 does not exist for the type 'JsonValue'."
    );
}

/// Standard format 9 of a JsonValue or a JsonToken nobody touched raises, as it does for a value set to null (assumption
/// `format-json-standard-formats`); before and after a read gave the variable its null.
#[test]
fn standard_format_9_of_a_never_used_value_or_token_raises() {
    let src = r#"codeunit 50600 C { procedure F(): Text var V: JsonValue; T: JsonToken; R: Text; W: Text; begin
        asserterror Format(V, 0, 9); R := GetLastErrorText(); asserterror Format(T, 0, 9); R += '|' + GetLastErrorText();
        T.WriteTo(W); asserterror Format(T, 0, 9); R += '|' + GetLastErrorCode();
        exit(R + '|' + Format(V) + Format(T)); end; }"#;
    assert_eq!(
        al_testkit::text(al_testkit::run_in(src, "C", "F")),
        "Standard format number 9 does not exist for the type 'JsonValue'.|Standard format number 9 does not exist for \
         the type 'JsonToken'.|InvalidStandardFormat|nullnull"
    );
}
