//! A CalcFormula `filter('...')`: blank contents, an operator without a value, an empty side of `|` and `&`, the session
//! language, and what `Validate` on the sum gives the new row (corpus-pr3151:"QCF Quoted Filter Tests").

const TABLES: &str = r#"
table 50120 "QB Row"
{
    fields
    {
        field(1; Id; Integer) { AutoIncrement = true; }
        field(2; C; Code[10]) { }
        field(3; T; Text[10]) { }
        field(4; O; Option) { OptionMembers = " ",A,B; }
        field(5; W; Integer) { }
        field(6; B; Boolean) { }
        field(7; Amount; Decimal) { }
        field(8; N; Option) { OptionMembers = Alpha,Beta; }
    }
    keys { key(PK; Id) { } }
}
table 50121 "QB Head"
{
    fields
    {
        field(1; "No."; Integer) { }
        field(2; CodeBlank; Decimal) { FieldClass = FlowField; CalcFormula = sum("QB Row".Amount where(C = filter(' '))); }
        field(3; OptBlank; Decimal) { FieldClass = FlowField; CalcFormula = sum("QB Row".Amount where(O = filter(' '))); }
        field(4; OptEmpty; Decimal) { FieldClass = FlowField; CalcFormula = sum("QB Row".Amount where(O = filter(''))); }
        field(5; TextLead; Decimal) { FieldClass = FlowField; CalcFormula = sum("QB Row".Amount where(T = filter(' A'))); }
        field(6; IntBlank; Decimal) { FieldClass = FlowField; CalcFormula = sum("QB Row".Amount where(W = filter(' '))); }
        field(7; CodeGe; Decimal) { FieldClass = FlowField; CalcFormula = sum("QB Row".Amount where(C = filter('>='))); }
        field(8; IntNe; Decimal) { FieldClass = FlowField; CalcFormula = sum("QB Row".Amount where(W = filter(' <> '))); }
        field(9; LeftOr; Decimal) { FieldClass = FlowField; CalcFormula = sum("QB Row".Amount where(C = filter(' |A'))); }
        field(10; LeftAnd; Decimal) { FieldClass = FlowField; CalcFormula = sum("QB Row".Amount where(C = filter('&A'))); }
        field(11; MidOr; Decimal) { FieldClass = FlowField; CalcFormula = sum("QB Row".Amount where(C = filter('A||B'))); }
        field(12; CodeEq; Decimal) { FieldClass = FlowField; CalcFormula = sum("QB Row".Amount where(C = filter('=A'))); }
        field(13; BoolYes; Decimal) { FieldClass = FlowField; CalcFormula = sum("QB Row".Amount where(B = filter('Yes'))); }
        field(14; CodeLong; Decimal) { FieldClass = FlowField; CalcFormula = sum("QB Row".Amount where(C = filter('12345678901'))); }
        field(15; OptNone; Decimal) { FieldClass = FlowField; CalcFormula = sum("QB Row".Amount where(N = filter(' '))); }
        field(16; BoolBad; Decimal) { FieldClass = FlowField; CalcFormula = sum("QB Row".Amount where(B = filter('zz'))); }
        field(20; VAnd; Decimal) { FieldClass = FlowField; CalcFormula = sum("QB Row".Amount where(T = filter('>=A&<=C'))); }
        field(21; VOr; Decimal) { FieldClass = FlowField; CalcFormula = sum("QB Row".Amount where(T = filter('<B|C'))); }
        field(22; VTwo; Decimal) { FieldClass = FlowField; CalcFormula = sum("QB Row".Amount where(T = filter('A&B'))); }
        field(23; VEmpty; Decimal) { FieldClass = FlowField; CalcFormula = sum("QB Row".Amount where(T = filter(''))); }
        field(24; VRanges; Decimal) { FieldClass = FlowField; CalcFormula = sum("QB Row".Amount where(T = filter('A..C&B..D'))); }
        field(25; PRange; Decimal) { FieldClass = FlowField; CalcFormula = sum("QB Row".Amount where(C = filter('(A-B..AB)&<>A-B'))); }
        field(26; PUnion; Decimal) { FieldClass = FlowField; CalcFormula = sum("QB Row".Amount where(C = filter('(..A-B|AB)'))); }
    }
    keys { key(PK; "No.") { } }
}
"#;

/// `body` over the rows 1 (all blank, No), 2 (A, Yes) and 4 (B, No).
fn run(body: &str) -> Result<al_builtins::value::Value, al_builtins::native::Signal> {
    let src = format!(
        r#"{TABLES}
codeunit 50122 C
{{
    procedure Add(C: Code[10]; O: Option; W: Integer; B: Boolean; Amount: Decimal)
    var
        R: Record "QB Row";
    begin
        R.C := C; R.T := C; R.O := O; R.W := W; R.B := B; R.Amount := Amount;
        R.Insert();
    end;

    procedure F(): Text
    var
        H: Record "QB Head";
        R: Record "QB Row";
        S: Text;
    begin
        Add('', 0, 0, false, 1); Add('A', 1, 1, true, 2); Add('B', 2, 2, false, 4);
        H.Insert();
        {body}
        exit(S);
    end;
}}
"#
    );
    al_testkit::run_in(&src, "C", "F")
}

#[test]
fn blank_contents_are_the_empty_value_and_outer_blanks_go() {
    let sums = "H.CalcFields(CodeBlank, OptBlank, OptEmpty, TextLead);
        S := StrSubstNo('%1 %2 %3 %4', H.CodeBlank, H.OptBlank, H.OptEmpty, H.TextLead);";
    assert_eq!(al_testkit::text(run(sums)), "1 1 1 2");
}

#[test]
fn a_content_without_a_value_raises_the_measured_error() {
    let raised = |language: u32, field: &str| {
        run(&format!(
            "GlobalLanguage({language}); asserterror H.CalcFields({field}); S := GetLastErrorText();"
        ))
    };
    for (field, expected) in [
        ("IntBlank", "The value \" \" can't be evaluated into type Integer."),
        ("OptNone", "' ' is not an option. The existing options are: Alpha,Beta"),
        ("CodeGe", "A value is expected after the '>='."),
        ("IntNe", "A value is expected after the '<>'."),
        ("LeftOr", "The left side of '|' operators cannot be empty."),
        ("LeftAnd", "The left side of '&' operators cannot be empty."),
        ("MidOr", "The right side of '|' operators cannot be empty."),
        ("BoolBad", "The value \"zz\" can't be evaluated into type Boolean."),
    ] {
        assert_eq!(al_testkit::text(raised(1033, field)), expected, "{field}");
        // BC writes these in German under 1031 (corpus-pr3151:"QCF Language Tests"); the German texts are not served.
        assert!(
            matches!(raised(1031, field), Err(al_builtins::native::Signal::Unsupported(..))),
            "{field} 1031"
        );
    }
    // The length error stays English under 1031.
    for language in [1033, 1031] {
        assert_eq!(
            al_testkit::text(raised(language, "CodeLong")),
            "The length of the string is 11, but it must be less than or equal to 10 characters. Value: 12345678901",
            "{language}"
        );
    }
}

/// 1031 reads the same rows; `Yes` keeps the answer it had there, since BC's depends on the first language a formula was read in.
/// Any other language runs only what needs no operator.
#[test]
fn the_session_language_decides_what_runs() {
    let one = |language: u32, field: &str| {
        run(&format!(
            "GlobalLanguage({language}); H.CalcFields({field}); S := Format(H.{field});"
        ))
    };
    assert_eq!(al_testkit::text(one(1031, "CodeEq")), "2");
    assert_eq!(al_testkit::text(one(1031, "BoolYes")), "2");
    assert_eq!(al_testkit::text(one(1036, "OptBlank")), "1");
    assert!(matches!(
        one(1036, "CodeEq"),
        Err(al_builtins::native::Signal::Unsupported(..))
    ));
}

#[test]
fn validate_gives_the_new_row_the_lowest_permitted_text() {
    for (field, expected) in [("VAnd", "A"), ("VOr", "C"), ("VEmpty", ""), ("VRanges", "B")] {
        let body = format!("H.Validate({field}, 100); R.FindLast(); S := Format(R.Id) + R.T;");
        assert_eq!(al_testkit::text(run(&body)), format!("4{expected}"), "{field}");
    }
    assert_eq!(
        al_testkit::text(run("asserterror H.Validate(VTwo, 100); S := GetLastErrorText();")),
        "Cannot validate FlowField. The expression 'A&B' must be a single value or an inclusive range of permitted values such as A..Z."
    );
    // BC translates this text; the translation is not served.
    assert!(matches!(
        run("GlobalLanguage(1031); H.Validate(VTwo, 100);"),
        Err(al_builtins::native::Signal::Unsupported(..))
    ));
}

/// A Code content with parentheses did not run before the reader, so `Validate` takes no code point answer where the key
/// order measures none: no cell measures these forms.
#[test]
fn validate_of_a_parenthesized_code_content_takes_no_code_point_answer() {
    for field in ["PRange", "PUnion"] {
        let found = run(&format!("H.Validate({field}, 100); R.FindLast(); S := R.C;"));
        assert!(
            matches!(found, Err(al_builtins::native::Signal::Unsupported(..))),
            "{field}: {found:?}"
        );
    }
}
