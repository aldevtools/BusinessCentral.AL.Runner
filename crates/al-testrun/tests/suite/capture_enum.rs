//! An Enum value in a capture is the name of its member, as an Option is (ADR-030, decision 4), for a variable and for an
//! assigned field alike. The caption is what `Format` gives; a capture is for the reader of the code.

use super::capture::{VALUES, run};
use al_vm::Rendered;

/// `EC Shade`: a member with a Caption and one without, a name that needs quotes, one that holds a quote, the blank name
/// with a Caption, and the members of an extension. `EC Bare`: the blank name, and the empty name without and with a Caption.
const OBJECTS: &str = r#"
enum 50100 "EC Shade"
{
    Extensible = true;
    value(0; " ") { Caption = 'Nothing'; }
    value(1; Red) { Caption = 'Crimson'; }
    value(2; Blue) { }
    value(3; "Dark Red") { Caption = 'Maroon'; }
    value(4; "19"" wide") { Caption = 'Screen'; }
}
enumextension 50101 "EC Shade Ext" extends "EC Shade"
{
    value(50; Added) { Caption = 'From the extension'; }
    value(51; Bare) { }
}
enum 50102 "EC Bare" { value(0; " ") { } value(1; "") { } value(2; Full) { } value(3; "") { Caption = 'Captioned'; } }
table 50100 "EC Row"
{
    fields
    {
        field(1; Shade; Enum "EC Shade") { }
        field(2; Kind; Option) { OptionMembers = None,"Very Big"; OptionCaption = 'Nothing,Large'; }
    }
    keys { key(PK; Shade) { } }
}
"#;

/// The value records of an OnRun with `vars` and `body`: the variable's value, and the assigned field's when there is one.
fn seen(vars: &str, body: &str) -> Vec<(Rendered, Option<Rendered>)> {
    let r = run(
        &format!("{OBJECTS}\ncodeunit 50100 X {{ trigger OnRun() var {vars} begin {body} end; }}"),
        VALUES,
    );
    assert!(matches!(r.outcome, al_testrun::Outcome::Pass), "{:?}", r.outcome);
    let values = r.captured.unwrap().captured.values;
    values
        .into_iter()
        .map(|v| (v.value, v.field.map(|f| f.value)))
        .collect()
}

fn text(t: &str) -> Rendered {
    Rendered::Text(t.into())
}

/// Each member of `EC Shade` as AL code writes it, and what a capture shows.
const SHADES: &[(&str, &str)] = &[
    ("\"EC Shade\"::Red", "Red"),
    ("\"EC Shade\"::Blue", "Blue"),
    // The name as it is, without the quotes the code needs, as for an Option.
    ("\"EC Shade\"::\"Dark Red\"", "Dark Red"),
    ("\"EC Shade\"::\"19\"\" wide\"", "19\" wide"),
    ("\"EC Shade\"::\" \"", " "),
    ("\"EC Shade\"::Added", "Added"),
    ("\"EC Shade\"::Bare", "Bare"),
    // No member has the ordinal, so there is no name: the number, as `Format` gives it
    // (corpus:"LT OB Enum"/EnumBlank_FS_Format `f3`).
    ("Enum::\"EC Shade\".FromInteger(99)", "99"),
];

#[test]
fn an_enum_variable_shows_the_name_of_its_member() {
    for (code, want) in SHADES {
        assert_eq!(
            seen("S: Enum \"EC Shade\";", &format!("S := {code};")),
            vec![(text(want), None)],
            "{code}"
        );
    }
}

#[test]
fn an_enum_field_shows_the_name_and_the_key_of_the_record_stays_the_ordinal() {
    let keys = ["1", "2", "3", "4", "0", "50", "51", "99"];
    for ((code, want), key) in SHADES.iter().zip(keys) {
        assert_eq!(
            seen("R: Record \"EC Row\";", &format!("R.Shade := {code};")),
            vec![(text(key), Some(text(want)))],
            "{code}"
        );
    }
}

/// `value(1; "")` has no name to show: the number, as `Format` gives it (corpus:"LT OB Enum"/EnumBlank_MQ_Format).
/// A Caption on such a member is not shown either, though `Format` gives it.
#[test]
fn the_blank_name_is_a_space_and_the_empty_name_is_the_number() {
    assert_eq!(
        seen(
            "B: Enum \"EC Bare\";",
            "B := B::\" \"; B := Enum::\"EC Bare\".FromInteger(1); B := B::Full; B := Enum::\"EC Bare\".FromInteger(3);",
        ),
        vec![
            (text(" "), None),
            (text("1"), None),
            (text("Full"), None),
            (text("3"), None)
        ]
    );
}

#[test]
fn an_enum_in_a_variant_shows_the_name() {
    assert_eq!(
        seen("V: Variant;", "V := \"EC Shade\"::Red;"),
        vec![(text("Red"), None)]
    );
}

/// An Option was and is the name of its member, with no quotes and not its OptionCaption.
#[test]
fn an_option_is_the_name_of_its_member() {
    assert_eq!(
        seen(
            "R: Record \"EC Row\"; O: Option None,\"Very Big\";",
            "R.Kind := R.Kind::\"Very Big\"; O := O::\"Very Big\"; O := 7;",
        ),
        vec![
            (text("0"), Some(text("Very Big"))),
            (text("Very Big"), None),
            (text("7"), None),
        ]
    );
}

/// A List, a Dictionary and an array are not rendered, whatever they hold.
#[test]
fn a_collection_of_enums_is_not_rendered() {
    let got = seen(
        "L: List of [Enum \"EC Shade\"]; D: Dictionary of [Integer, Enum \"EC Shade\"]; A: array[2] of Enum \"EC Shade\";",
        "L.Add(\"EC Shade\"::Red); D.Add(1, \"EC Shade\"::Red); A[1] := \"EC Shade\"::Red;",
    );
    let not = |what: &str| (Rendered::Unrendered(format!("{what} is not rendered yet")), None);
    assert_eq!(got, vec![not("a List"), not("a Dictionary"), not("an array")]);
}

/// The caption stays what AL code sees.
#[test]
fn format_of_the_captured_enum_gives_the_caption() {
    assert_eq!(
        seen("S: Enum \"EC Shade\"; T: Text;", "S := S::Red; T := Format(S);"),
        vec![(text("Red"), None), (text("Crimson"), None)]
    );
}
