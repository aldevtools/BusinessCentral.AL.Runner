//! TestPage SetValue into a control with a TableRelation (al-runner issue 9336, corpus PR 1646): the served completion, the
//! shapes a Code variable or a table field leaves on main's path, and the Text-variable shapes the probe does not measure
//! (`pages/relation_text_entry.rs`).

/// A Card without a source table with one control `Ctl` (its own properties `control`) bound to a variable of type `var`,
/// over the related tables "RT Book" (key Code[10], rows `books`) and "RT Pair" (a compound key), and a card "RT Host Card"
/// over "RT Host", whose Code[3] field relates to "RT Book". `body` ends the test procedure.
fn src(control: &str, var: &str, books: &[(&str, bool)], body: &str) -> String {
    let inserts: String = books
        .iter()
        .map(|(c, a)| format!("Book.\"Code\" := '{c}'; Book.Active := {a}; Book.Insert();\n"))
        .collect();
    format!(
        r#"
table 69960 "RT Book"
{{
    fields {{ field(1; "Code"; Code[10]) {{ }} field(2; Name; Text[30]) {{ }} field(3; Active; Boolean) {{ }} }}
    keys {{ key(PK; "Code") {{ Clustered = true; }} }}
}}
table 69961 "RT Pair"
{{
    fields {{ field(1; "Group"; Code[10]) {{ }} field(2; "Code"; Code[10]) {{ }} }}
    keys {{ key(PK; "Group", "Code") {{ Clustered = true; }} }}
}}
table 69964 "RT Host"
{{
    fields {{ field(1; Id; Integer) {{ }} field(2; "Short Code"; Code[3]) {{ TableRelation = "RT Book"; }} }}
    keys {{ key(PK; Id) {{ Clustered = true; }} }}
}}
page 69962 "RT Page"
{{
    PageType = Card;
    layout {{ area(Content) {{ field(Ctl; V) {{ {control} }} }} }}
    var V: {var};
}}
page 69965 "RT Host Card"
{{
    PageType = Card;
    SourceTable = "RT Host";
    layout {{ area(Content) {{ field(ShortCtl; Rec."Short Code") {{ }} }} }}
}}
codeunit 69963 C
{{
    procedure Run(): Text
    var
        Book: Record "RT Book";
        Pair: Record "RT Pair";
        Host: Record "RT Host";
        P: TestPage "RT Page";
        H: TestPage "RT Host Card";
    begin
        Book.DeleteAll();
        Pair.DeleteAll();
        Host.DeleteAll();
        {inserts}
        Pair."Group" := 'G';
        Pair."Code" := 'MNO';
        Pair.Insert();
        Host.Id := 1;
        Host.Insert();
        {body}
    end;
}}
"#
    )
}

/// SetValue(`typed`) on the variable control, then its value.
fn set_var(typed: &str) -> String {
    format!("P.OpenEdit();\n        P.Ctl.SetValue({typed});\n        exit(P.Ctl.Value());")
}

const MNO: &[(&str, bool)] = &[("MNO", true)];
const BOOK: &str = r#"TableRelation = "RT Book";"#;

fn run(src: &str) -> Result<al_builtins::value::Value, al_builtins::native::Signal> {
    al_testkit::run_in(src, "C", "Run")
}

fn refused(src: &str) {
    match run(src) {
        Err(al_builtins::native::Signal::Unsupported(why)) => {
            assert!(why.contains("a shape the corpus does not measure"), "{why}")
        }
        other => panic!("expected a refusal, got {other:?}"),
    }
}

#[test]
fn a_code_variable_completes_a_lower_case_prefix_of_the_key() {
    assert_eq!(
        al_testkit::text(run(&src(BOOK, "Code[10]", MNO, &set_var("'mn'")))),
        "MNO"
    );
}

#[test]
fn a_code_variable_without_a_row_raises_the_does_not_exist_error() {
    assert_eq!(
        al_testkit::error_message(run(&src(BOOK, "Code[10]", MNO, &set_var("'ZZZ'")))),
        "Validation error for Field: Ctl,  Message = 'The RT Book does not exist. Identification fields and values: Code='ZZZ''"
    );
}

// A Code variable keeps main's answer, the typed text, in every shape no cell measures.

#[test]
fn a_code_variable_related_to_a_compound_key_keeps_the_typed_text() {
    let r = run(&src(r#"TableRelation = "RT Pair";"#, "Code[10]", MNO, &set_var("'mn'")));
    assert_eq!(al_testkit::text(r), "MN");
}

#[test]
fn a_completed_key_longer_than_a_code_variable_gives_the_length_error() {
    assert_eq!(
        al_testkit::error_message(run(&src(BOOK, "Code[2]", MNO, &set_var("'M'")))),
        "Validation error for Field: Ctl,  Message = 'The length of the string is 3, but it must be less than or equal to 2 characters. Value: MNO'"
    );
}

#[test]
fn a_code_variable_with_a_where_keeps_the_typed_text() {
    let control = r#"TableRelation = "RT Book" where(Active = const(true));"#;
    assert_eq!(
        al_testkit::text(run(&src(control, "Code[10]", MNO, &set_var("'mn'")))),
        "MN"
    );
}

#[test]
fn a_code_variable_related_to_a_field_in_no_key_gives_the_primary_key_error() {
    let control = r#"TableRelation = "RT Book".Name;"#;
    assert_eq!(
        al_testkit::error_message(run(&src(control, "Code[10]", MNO, &set_var("'mn'")))),
        "Validation error for Field: Ctl,  Message = 'The following field must be included into the table's primary key: Field: Name Table: RT Book'"
    );
}

#[test]
fn a_code_variable_given_an_integer_keeps_main() {
    assert_eq!(al_testkit::text(run(&src(BOOK, "Code[10]", MNO, &set_var("5")))), "5");
}

#[test]
fn a_code_variable_given_padded_text_keeps_main() {
    // The Code conversion trims the text: main reads MN for ' mn'.
    assert_eq!(
        al_testkit::text(run(&src(BOOK, "Code[10]", MNO, &set_var("' mn'")))),
        "MN"
    );
}

#[test]
fn a_code_variable_without_a_row_names_the_upper_cased_text() {
    assert_eq!(
        al_testkit::error_message(run(&src(BOOK, "Code[10]", MNO, &set_var("'zzz'")))),
        "Validation error for Field: Ctl,  Message = 'The RT Book does not exist. Identification fields and values: Code='ZZZ''"
    );
}

// A blank entry is taken as on main, except into a Text variable related to a field in no key (NameVar_Blank).

#[test]
fn a_blank_entry_into_a_text_variable_related_to_a_compound_key_is_taken() {
    let r = run(&src(r#"TableRelation = "RT Pair";"#, "Text[10]", MNO, &set_var("''")));
    assert_eq!(al_testkit::text(r), "");
}

// Text variables refuse the shapes no cell measures.

// Corpus PR 2041 (assumption test-page-set-value-table-relation-dialogs), corpus-pr2041:"LT SVD Tests" _ShortVar KeyLonger:
// a key longer than the Text variable of the bare relation gives the length error.
#[test]
fn a_key_longer_than_the_text_variable_gives_the_length_error() {
    assert_eq!(
        al_testkit::error_message(run(&src(BOOK, "Text[3]", &[("ABCDE", true)], &set_var("'AB'")))),
        "Validation error for Field: Ctl,  Message = 'The length of the string is 5, but it must be less than or equal to 3 characters. Value: ABCDE'"
    );
}

#[test]
fn a_key_longer_than_the_text_variable_of_a_filtered_relation_is_refused() {
    let control = r#"TableRelation = "RT Book" where(Active = const(true));"#;
    refused(&src(control, "Text[3]", &[("ABCDE", true)], &set_var("'AB'")));
}

#[test]
fn a_prefix_inside_the_filter_wins_over_an_exact_key_outside_it() {
    let control = r#"TableRelation = "RT Book" where(Active = const(true));"#;
    let r = run(&src(
        control,
        "Text[10]",
        &[("XYZ", false), ("XYZA", true)],
        &set_var("'XYZ'"),
    ));
    assert_eq!(al_testkit::text(r), "XYZA");
}

// Corpus PR 2041 (assumption test-page-set-value-table-relation-dialogs), corpus-pr2041:"LT SVD Tests" Card_Filtered
// InsideLower and Card_Project2 Padded, PadLead: the stored key.
#[test]
fn a_lower_case_exact_key_inside_the_filter_gives_the_stored_key() {
    let control = r#"TableRelation = "RT Book" where(Active = const(true));"#;
    assert_eq!(
        al_testkit::text(run(&src(control, "Text[10]", MNO, &set_var("'mno'")))),
        "MNO"
    );
}

#[test]
fn a_padded_text_into_a_text_variable_completes_nothing() {
    assert_eq!(
        al_testkit::error_message(run(&src(BOOK, "Text[10]", MNO, &set_var("' mn'")))),
        "Validation error for Field: Ctl,  Message = 'The RT Book does not exist. Identification fields and values: Code='MN''"
    );
}

#[test]
fn a_padded_exact_key_into_a_text_variable_gives_the_stored_key() {
    assert_eq!(
        al_testkit::text(run(&src(BOOK, "Text[10]", MNO, &set_var("' MNO'")))),
        "MNO"
    );
}

#[test]
fn an_integer_into_a_text_variable_without_a_row_names_its_digits() {
    assert_eq!(
        al_testkit::error_message(run(&src(BOOK, "Text[10]", MNO, &set_var("5")))),
        "Validation error for Field: Ctl,  Message = 'The RT Book does not exist. Identification fields and values: Code='5''"
    );
}

// A completed key longer than the control gives the length error (corpus PR 1668 at 16373dca, corpus-pr1668:"LT TSG SetValue Tests"/ShortVar_CompletedLonger, corpus-pr1668:"LT TSG SetValue Tests"/ShortHost_CompletedLonger).

#[test]
fn a_completed_key_longer_than_a_table_field_gives_the_length_error() {
    let body =
        "H.OpenEdit();\n        H.GoToKey(1);\n        H.ShortCtl.SetValue('AB');\n        exit(H.ShortCtl.Value());";
    assert_eq!(
        al_testkit::error_message(run(&src(BOOK, "Code[10]", &[("ABCDE", true)], body))),
        "Validation error for Field: ShortCtl,  Message = 'The length of the string is 5, but it must be less than or equal to 3 characters. Value: ABCDE (Select Refresh to discard errors)'"
    );
}

#[test]
fn a_text_longer_than_the_key_into_a_longer_text_variable_gives_the_length_error() {
    assert_eq!(
        al_testkit::error_message(run(&src(BOOK, "Text[30]", MNO, &set_var("'ABCDEFGHIJK'")))),
        "Validation error for Field: Ctl,  Message = 'The length of the string is 11, but it must be less than or equal to 10 characters. Value: ABCDEFGHIJK'"
    );
}

#[test]
fn a_blank_entry_into_a_code_variable_related_to_a_field_in_no_key_gives_the_primary_key_error() {
    let control = r#"TableRelation = "RT Book".Name;"#;
    assert_eq!(
        al_testkit::error_message(run(&src(control, "Code[10]", MNO, &set_var("''")))),
        "Validation error for Field: Ctl,  Message = 'The following field must be included into the table's primary key: Field: Name Table: RT Book'"
    );
}

/// A Card with a Code[10] variable related to "RT Num", whose Code key is stored as an Integer (rows 5, 12, 123), and a
/// Text[10] variable related to "RT Ml", whose CaptionML has no ENU entry.
fn numeric_src(control: &str, typed: &str) -> String {
    format!(
        r#"
table 69970 "RT Num"
{{
    fields {{ field(1; "Code"; Code[10]) {{ SQLDataType = Integer; }} }}
    keys {{ key(PK; "Code") {{ Clustered = true; }} }}
}}
table 69971 "RT Ml"
{{
    CaptionML = DAN = 'Bog';
    fields {{ field(1; "Code"; Code[10]) {{ }} }}
    keys {{ key(PK; "Code") {{ Clustered = true; }} }}
}}
page 69972 "RT Num Page"
{{
    PageType = Card;
    layout {{ area(Content) {{ field(NumCtl; NumCode) {{ TableRelation = "RT Num"; }} field(MlCtl; MlText) {{ TableRelation = "RT Ml"; }} }} }}
    var NumCode: Code[10]; MlText: Text[10];
}}
codeunit 69973 C
{{
    procedure Run(): Text
    var
        Num: Record "RT Num";
        P: TestPage "RT Num Page";
    begin
        Num.DeleteAll();
        Num."Code" := '5'; Num.Insert();
        Num."Code" := '12'; Num.Insert();
        Num."Code" := '123'; Num.Insert();
        P.OpenEdit();
        P.{control}.SetValue('{typed}');
        exit(P.{control}.Value());
    end;
}}
"#
    )
}

#[test]
fn an_integer_stored_key_completes_a_digit_prefix_in_number_order() {
    assert_eq!(al_testkit::text(run(&numeric_src("NumCtl", "1"))), "12");
}

#[test]
fn an_integer_stored_key_given_letters_keeps_the_typed_text() {
    assert_eq!(al_testkit::text(run(&numeric_src("NumCtl", "a"))), "A");
}

#[test]
fn an_integer_stored_key_given_a_leading_zero_keeps_the_typed_text() {
    assert_eq!(al_testkit::text(run(&numeric_src("NumCtl", "01"))), "01");
}

#[test]
fn an_integer_stored_key_given_digits_past_the_integer_range_keeps_the_typed_text() {
    assert_eq!(
        al_testkit::text(run(&numeric_src("NumCtl", "9999999999"))),
        "9999999999"
    );
}

#[test]
fn a_text_variable_related_to_a_caption_ml_table_without_enu_is_refused() {
    refused(&numeric_src("MlCtl", "zzz"));
}
