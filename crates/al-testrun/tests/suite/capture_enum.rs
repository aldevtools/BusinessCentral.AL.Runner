//! An Enum value in a capture is the name of its member, as an Option is (ADR-030, decision 4), for a variable and for an
//! assigned field alike. The caption is what `Format` gives; a capture is for the reader of the code.

use super::capture::{VALUES, run};
use al_sema::workspace::AppSource;
use al_testrun::runtime::{CorpusRuntime, Manifest, RunOptions, SuiteRun};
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
enum 50102 "EC Bare" { value(0; " ") { } value(1; "") { } value(2; Full) { } value(3; "") { Caption = 'Captioned'; } value(10; "") { Caption = 'Ten'; } }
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

/// A translated caption in force (`Format` gives it, which shows that the file is read) does not reach the capture, and another
/// language, which changes the caption but not the value, is no change of the local.
#[test]
fn a_translated_caption_does_not_change_the_captured_name() {
    let unit = [("Enum", "EC Shade"), ("EnumValue", "Red"), ("Property", "Caption")]
        .map(|(kind, name)| al_ir::xliff_part(kind, name))
        .join(" - ");
    let manifest = Manifest {
        publisher: "AL Harness".into(),
        version: "1.0.0.0".into(),
        translations: true,
        translation_files: vec![al_ir::TranslationFile {
            name: "Translations/a.nl-BE.xlf".into(),
            target_language: "nl-BE".into(),
            units: vec![(unit, "Karmozijn".into())],
            error: None,
            states: Vec::new(),
            irregular: false,
        }],
        ..Default::default()
    };
    let code = format!(
        "{OBJECTS}\ncodeunit 50100 X {{ trigger OnRun() var S: Enum \"EC Shade\"; R: Record \"EC Row\"; T: Text; begin
         GlobalLanguage(2067); S := S::Red; R.Shade := R.Shade::Red; T := Format(S); GlobalLanguage(1033); end; }}"
    );
    let rt = CorpusRuntime::try_run_suites_with(
        vec![AppSource {
            id: "a".into(),
            name: "a".into(),
            dependencies: vec![],
            files: vec![("a.al".into(), code)],
        }],
        vec![al_sema::AppKind::Workspace],
        &[manifest],
        &Default::default(),
        None,
        Default::default(),
        &[SuiteRun {
            name: String::new(),
            apps: Some(vec![0]),
            runner: None,
            driver: None,
        }],
        &RunOptions {
            execute: true,
            capture: VALUES,
            ..Default::default()
        },
    )
    .unwrap();
    let r = &rt.results()[0];
    assert!(matches!(r.outcome, al_testrun::Outcome::Pass), "{:?}", r.outcome);
    let values = &r.captured.as_ref().unwrap().captured.values;
    let got: Vec<_> = values
        .iter()
        .map(|v| {
            (
                v.variable.as_str(),
                v.value.clone(),
                v.field.as_ref().map(|f| f.value.clone()),
            )
        })
        .collect();
    assert_eq!(
        got,
        vec![
            ("S", text("Red"), None),
            ("R", text("1"), Some(text("Red"))),
            ("T", text("Karmozijn"), None),
        ]
    );
}

/// A second enum with names of `EC Shade`: `Red` with another Caption and ordinal, `Blue` with neither.
const PAINT: &str = r#"
enum 50103 "EC Paint" { value(2; Blue) { } value(7; Red) { Caption = 'Scarlet'; } }
"#;

/// The records of OnRun's locals for `Ok := Replace(V)`, where the call gives the Variant `V` the value `to` in place of
/// `from`. The statement writes only `Ok` by its shape, so `V` has a record when its value is another one.
fn replaced(from: &str, to: &str) -> Vec<(String, Rendered)> {
    let r = run(
        &format!(
            "{OBJECTS}{PAINT}
            codeunit 50100 X
            {{
                trigger OnRun() var V: Variant; Ok: Boolean; O: Option None,Red; begin O := O::Red; V := {from}; Ok := Replace(V); end;
                local procedure Replace(var Target: Variant): Boolean var P: Option None,Red; begin P := P::Red; Target := {to}; exit(true); end;
            }}",
            to = to.replace("O::", "P::"),
        ),
        VALUES,
    );
    assert!(matches!(r.outcome, al_testrun::Outcome::Pass), "{:?}", r.outcome);
    let values = r.captured.unwrap().captured.values;
    // Without the records of `O` and of Replace.
    values
        .into_iter()
        .filter(|v| v.scope == "OnRun" && v.variable != "O")
        .map(|v| (v.variable, v.value))
        .collect()
}

/// A local is compared by its value, not by what is shown of it: an Enum that becomes a value with the same shown text,
/// and the other way round, is a change (ADR-030 decision 3).
#[test]
fn another_value_with_the_shown_name_of_an_enum_is_a_change() {
    let cases = [
        // Another enum, with another Caption and with no Caption at all.
        ("\"EC Shade\"::Red", "\"EC Paint\"::Red", "Red"),
        ("\"EC Shade\"::Blue", "\"EC Paint\"::Blue", "Blue"),
        ("\"EC Shade\"::Red", "'Red'", "Red"),
        // The number shown for want of a name, and the Text of it.
        ("Enum::\"EC Bare\".FromInteger(10)", "'10'", "10"),
        ("Enum::\"EC Bare\".FromInteger(99)", "'99'", "99"),
        (
            "Enum::\"EC Bare\".FromInteger(99)",
            "Enum::\"EC Shade\".FromInteger(99)",
            "99",
        ),
    ];
    let mut dropped = Vec::new();
    for (a, b, shown) in cases {
        for (from, to) in [(a, b), (b, a)] {
            let want = vec![
                ("V".to_string(), text(shown)),
                ("V".to_string(), text(shown)),
                ("Ok".to_string(), Rendered::Bool(true)),
            ];
            let got = replaced(from, to);
            if got != want {
                dropped.push(format!("{from} to {to}: {got:?}"));
            }
        }
    }
    assert!(dropped.is_empty(), "{}", dropped.join("\n"));
}

/// An Integer, and an Option (a Variant holds its number), are shown as a number and never as the text of an Enum.
#[test]
fn an_enum_and_a_number_are_a_change() {
    for (from, shown, to, number) in [
        ("Enum::\"EC Bare\".FromInteger(3)", "3", "3", 3),
        ("\"EC Shade\"::Red", "Red", "O::Red", 1),
    ] {
        assert_eq!(
            replaced(from, to),
            vec![
                ("V".to_string(), text(shown)),
                ("V".to_string(), Rendered::Int(number)),
                ("Ok".to_string(), Rendered::Bool(true)),
            ],
            "{from} to {to}"
        );
    }
}

#[test]
fn the_same_enum_value_again_is_no_change() {
    assert_eq!(
        replaced("\"EC Shade\"::Red", "\"EC Shade\"::Red"),
        vec![("V".to_string(), text("Red")), ("Ok".to_string(), Rendered::Bool(true))]
    );
}

/// What a routine starts with and what a loop gives its variable are values seen too: no second record for the next statement.
#[test]
fn a_parameter_and_a_loop_variable_that_hold_an_enum_are_recorded_once() {
    let r = run(
        &format!(
            "{OBJECTS}
            codeunit 50100 X
            {{
                trigger OnRun() begin P(\"EC Shade\"::Red); end;
                local procedure P(S: Enum \"EC Shade\") var L: List of [Enum \"EC Shade\"]; E: Enum \"EC Shade\"; N: Integer;
                begin
                    L.Add(S);
                    foreach E in L do
                        N := 1;
                end;
            }}"
        ),
        VALUES,
    );
    assert!(matches!(r.outcome, al_testrun::Outcome::Pass), "{:?}", r.outcome);
    let values = r.captured.unwrap().captured.values;
    let got: Vec<_> = values.iter().map(|v| (v.variable.as_str(), v.value.clone())).collect();
    assert_eq!(
        got,
        vec![
            ("L", Rendered::Unrendered("a List is not rendered yet".into())),
            ("E", text("Red")),
            ("N", Rendered::Int(1)),
        ]
    );
}
