//! The table name inside a missing-row or already-exists error text follows the session language, read the way `TableCaption`
//! reads it (assumption `error-text-translated-caption`): under a language whose translation file gives the table's caption,
//! the text names the translated caption instead of marking the whole error text unpinned. Under 1033 it names the source
//! caption; a caption the language gate refuses for another reason (CaptionML) keeps the unpinned mark.

use al_builtins::native::{Signal, UNPINNED_ERROR, text_unpinned};
use al_ir::{TranslationFile, xliff_part};

const SOURCE: &str = r#"
table 69840 "ET Row"
{
    Caption = 'ET Row Source';
    fields
    {
        field(1; Id; Code[10]) { }
        field(2; Data; Blob) { }
    }
    keys { key(PK; Id) { } }
}
table 69841 "ET ML"
{
    CaptionML = ENU = 'ET ML Source';
    fields { field(1; Id; Code[10]) { } }
    keys { key(PK; Id) { } }
}
codeunit 69842 ET
{
    procedure MissingSource(): Text
    var R: Record "ET Row";
    begin
        GlobalLanguage(1033);
        R.Get;
    end;
    procedure MissingTranslated(): Text
    var R: Record "ET Row";
    begin
        GlobalLanguage(1043);
        R.Get;
    end;
    procedure MissingCaptionMl(): Text
    var R: Record "ET ML";
    begin
        GlobalLanguage(1043);
        R.Get;
    end;
    procedure Duplicate(): Text
    var R: Record "ET Row"; R2: Record "ET Row";
    begin
        GlobalLanguage(1043);
        R.Id := 'A';
        R.Insert;
        R2.Id := 'A';
        R2.Insert;
    end;
}
"#;

/// `ET Row` and `ET ML` move to a second app that ships an nl-NL file with a unit for the `ET Row` table caption and for
/// the `ET ML` field, not for the `ET ML` table caption (a table with CaptionML keeps the gate's refusal).
fn built() -> al_testkit::Built {
    let mut lowered = al_testkit::compile(SOURCE);
    let program = std::sync::Arc::make_mut(&mut lowered.program);
    let app = program.apps.len() as u32;
    program.apps.push(al_ir::AppInfo {
        translations: true,
        translation_files: vec![TranslationFile {
            name: "Translations/nl-NL.xlf".into(),
            target_language: "nl-NL".into(),
            units: vec![
                (
                    format!(
                        "{} - {}",
                        xliff_part("Table", "ET Row"),
                        xliff_part("Property", "Caption")
                    ),
                    "ET Zeile".into(),
                ),
                (
                    format!(
                        "{} - {} - {}",
                        xliff_part("Table", "ET ML"),
                        xliff_part("Field", "Id"),
                        xliff_part("Property", "Caption")
                    ),
                    "ML Id".into(),
                ),
            ],
            ..Default::default()
        }],
        ..Default::default()
    });
    for o in &mut program.objects {
        if o.name == "ET Row" || o.name == "ET ML" {
            o.app = app;
        }
    }
    al_testkit::Built::new(lowered)
}

fn error(built: &mut al_testkit::Built, routine: &str) -> al_builtins::native::AlError {
    match built.run_in("ET", routine) {
        Err(Signal::Error(e)) => *e,
        other => panic!("expected an error, got {other:?}"),
    }
}

#[test]
fn a_missing_row_text_names_the_source_caption_under_1033() {
    let e = error(&mut built(), "MissingSource");
    assert_eq!(
        e.message,
        "The ET Row Source does not exist. Identification fields and values: Id=''"
    );
    assert!(!text_unpinned(&e), "{:?}", e.message);
}

#[test]
fn a_missing_row_text_names_the_translated_caption_under_1043() {
    let e = error(&mut built(), "MissingTranslated");
    assert!(!text_unpinned(&e), "still marked: {:?}", e.message);
    assert!(e.message.contains("ET Zeile"), "{:?}", e.message);
    assert_eq!(e.code, "DB:RecordNotFound");
}

#[test]
fn a_caption_ml_table_keeps_the_unpinned_mark() {
    let e = error(&mut built(), "MissingCaptionMl");
    assert!(text_unpinned(&e), "{:?}", e.message);
    assert!(e.message.contains(UNPINNED_ERROR), "{:?}", e.message);
}

#[test]
fn an_already_exists_text_names_the_translated_caption_under_1043() {
    let e = error(&mut built(), "Duplicate");
    assert!(!text_unpinned(&e), "still marked: {:?}", e.message);
    assert!(
        e.message.contains("The record in table ET Zeile already exists"),
        "{:?}",
        e.message
    );
    assert_eq!(e.code, "DB:RecordExists");
}

#[test]
fn the_translated_caption_marks_the_assumption() {
    al_builtins::assumptions::clear_hits();
    let _ = built().run_in("ET", "MissingTranslated");
    let hits = al_builtins::assumptions::take_hits();
    assert!(
        hits.contains(&al_builtins::assumptions::Assumption::ErrorTextTranslatedCaption),
        "{hits:?}"
    );
}
