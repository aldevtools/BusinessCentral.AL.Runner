//! The edges of the measured blank-text shapes of `Evaluate` into Option fields and Enums with blank captions (al-runner issues
//! 8354, 8356): the error text of a rejected blank text, the format number, and the kinds of blank members measured together.

use al_testkit::text;

const SRC: &str = r#"
enum 69831 "NB G Last" { Extensible = false; value(0; Alpha) { Caption = 'Alpha cap'; } value(5; Beta) { Caption = 'Beta cap'; } value(10; Blank) { Caption = ''; } }
enum 69832 "NB G Mid" { value(0; Alpha) { Caption = 'Alpha cap'; } value(1; None) { Caption = ' '; } value(2; Beta) { Caption = 'Beta cap'; } }
enum 69833 "NB G Two" { value(0; Alpha) { Caption = 'Alpha cap'; } value(1; N1) { Caption = ''; } value(2; N2) { Caption = ' '; } value(3; Beta) { Caption = 'Beta cap'; } }
enum 69835 "NB G Rev" { value(7; N1) { Caption = ''; } value(3; N2) { Caption = ' '; } value(1; Beta) { Caption = 'Beta cap'; } }
enum 69836 "NB G Ext" { Extensible = true; value(0; Alpha) { Caption = 'Alpha cap'; } }
enumextension 69837 "NB G Ext Value" extends "NB G Ext" { value(10; ExtS) { Caption = ' '; } }
table 69830 "NB G Row"
{
    TableType = Temporary;
    fields
    {
        field(1; Id; Integer) { }
        field(2; NamedEmptyCap; Option) { OptionMembers = None,A,B; OptionCaption = ',A cap,B cap'; }
        field(3; FirstEmpty; Option) { OptionMembers = "",A,B; OptionCaption = ',A cap,B cap'; }
        field(4; MixNoneEmpty; Option) { OptionMembers = None,"",B; OptionCaption = ',Blank1,B cap'; }
        field(5; Mid; Enum "NB G Mid") { }
        field(6; Two; Enum "NB G Two") { }
        field(8; MixNoNames; Option) { OptionMembers = "",A,""; OptionCaption = ',A cap,Blank2'; }
        field(9; Rev; Enum "NB G Rev") { }
        field(10; Kind; Enum "NB G Ext") { }
        field(7; Short; Option) { OptionMembers = A,"",B; OptionCaption = 'A cap,'; }
    }
    keys { key(PK; Id) { Clustered = true; } }
}
codeunit 69834 C
{
    procedure NamedEmptyCapStatement(): Text
    var Row: Record "NB G Row";
    begin
        Evaluate(Row.NamedEmptyCap, '');
        exit('no error');
    end;

    procedure FirstEmptyFormat(N: Integer): Text
    var Row: Record "NB G Row"; R: Boolean;
    begin
        R := Evaluate(Row.FirstEmpty, '', N);
        exit(Format(R));
    end;

    procedure LastFormat(N: Integer): Text
    var E: Enum "NB G Last"; R: Boolean;
    begin
        R := Evaluate(E, '', N);
        exit(Format(R));
    end;

    procedure MixNoneEmpty(): Text
    var Row: Record "NB G Row"; R: Boolean;
    begin
        R := Evaluate(Row.MixNoneEmpty, '');
        exit(Format(R));
    end;

    procedure MidField(): Text
    var Row: Record "NB G Row"; R: Boolean;
    begin
        R := Evaluate(Row.Mid, '');
        exit(Format(R));
    end;

    procedure TwoField(): Text
    var Row: Record "NB G Row"; R: Boolean;
    begin
        R := Evaluate(Row.Two, '');
        exit(Format(R));
    end;

    procedure MixNoNames(): Text
    var Row: Record "NB G Row"; R: Boolean;
    begin
        R := Evaluate(Row.MixNoNames, '');
        exit(Format(R));
    end;

    procedure RevField(): Text
    var Row: Record "NB G Row"; R: Boolean;
    begin
        R := Evaluate(Row.Rev, '');
        exit(Format(R));
    end;

    procedure ExtField(): Text
    var Row: Record "NB G Row"; R: Boolean;
    begin
        R := Evaluate(Row.Kind, '');
        exit(Format(R));
    end;

    procedure ExtVariable(): Text
    var E: Enum "NB G Ext"; R: Boolean;
    begin
        R := Evaluate(E, '');
        exit(Format(R) + '|' + Format(E.AsInteger()));
    end;

    procedure Short(): Text
    var Row: Record "NB G Row"; R: Boolean;
    begin
        R := Evaluate(Row.Short, '');
        exit(Format(R));
    end;

    procedure ShortFieldRef(): Text
    var RecRef: RecordRef; FRef: FieldRef; R: Boolean;
    begin
        RecRef.Open(Database::"NB G Row");
        FRef := RecRef.Field(7);
        R := Evaluate(FRef, '');
        exit(Format(R));
    end;
}
"#;

fn run(
    routine: &str,
    args: Vec<al_builtins::value::Value>,
) -> Result<al_builtins::value::Value, al_builtins::native::Signal> {
    al_testkit::run_with(SRC, "C", routine, args).map(|(v, _)| v)
}

fn refused(routine: &str, args: Vec<al_builtins::value::Value>) -> String {
    match run(routine, args) {
        Err(al_builtins::native::Signal::Unsupported(why)) => why.into_reason(),
        other => panic!("expected a refusal, got {other:?}"),
    }
}

// A member with a name and the caption `''`: the statement error lists its name in place of the empty caption
// (corpus:"LT OBC Evaluate"/OBC_Option_NamedEmptyCap).
#[test]
fn the_statement_error_lists_the_member_name_for_an_empty_caption() {
    match run("NamedEmptyCapStatement", vec![]) {
        Err(al_builtins::native::Signal::Error(e)) => assert_eq!(
            (e.message.as_str(), e.code.as_str()),
            (
                "'' is not an option. The existing options are: None,A cap,B cap",
                "InvalidOptionString"
            )
        ),
        other => panic!("expected the error, got {other:?}"),
    }
}

// The corpus measures the blank texts without a format number only: a format number refuses, for an Option field and an
// Enum.
#[test]
fn a_blank_text_with_a_format_number_is_refused() {
    use al_builtins::value::Value;
    for n in [2, 9] {
        assert!(
            refused("FirstEmptyFormat", vec![Value::Integer(n)]).contains("not pinned"),
            "{n}"
        );
        assert!(
            refused("LastFormat", vec![Value::Integer(n)]).contains("blank caption"),
            "{n}"
        );
    }
    assert_eq!(text(run("FirstEmptyFormat", vec![Value::Integer(0)])), "No");
    assert_eq!(text(run("LastFormat", vec![Value::Integer(0)])), "Yes");
}

// A field that mixes a named member without a caption and a member named `""` with one rejects the blank text
// (corpus:"LT OBC Evaluate More"/OBC_More_MixNoneEmpty); Enum fields of enums with a middle Caption `' '`
// (corpus:"LT OBC Evaluate More"/OBC_More_EnumFieldSpaceMid) or with `''` before `' '`
// (corpus:"LT OBC Evaluate More"/OBC_More_EnumFieldTwoBlank) read it.
#[test]
fn measured_mixes_of_blank_members_read_the_blank_text() {
    assert_eq!(text(run("MixNoneEmpty", vec![])), "No");
    assert_eq!(text(run("MidField", vec![])), "Yes");
    assert_eq!(text(run("TwoField", vec![])), "Yes");
}

// A mix the pinned corpus does not hold rejects the blank text too, on the assumption `option-blank-text-blank-captions`.
#[test]
fn a_mix_of_blank_members_that_is_not_pinned_reads_the_blank_text() {
    assert_eq!(text(run("MixNoNames", vec![])), "No");
}

// An Enum field whose two blank members have descending ordinals, and one whose member an enumextension adds
// with the Caption `' '` refuse. Into a variable the member an enumextension adds is named, on the assumption
// `enum-blank-text-named-blank-caption`.
#[test]
fn unmeasured_enum_fields_with_blank_captions_are_refused() {
    assert!(refused("RevField", vec![]).contains("blank caption"));
    assert!(refused("ExtField", vec![]).contains("blank caption"));
    assert_eq!(text(run("ExtVariable", vec![])), "Yes|10");
}

// An OptionCaption with fewer entries than the field has members is not measured. Named directly, the lowering passes no
// captions and the field reads as one without captions, as on main (al-sema `lower/stmt.rs` `option_field_captions`); through a
// FieldRef the FieldRef refuses the field before the text is read.
#[test]
fn a_blank_text_into_a_field_with_fewer_captions_than_members_is_refused() {
    assert_eq!(text(run("Short", vec![])), "No");
    let why = refused("ShortFieldRef", vec![]);
    assert!(why.contains("as long as the OptionMembers list"), "{why}");
}
