//! The order in which AL sees the values of an enum with several enum extensions of one app: by the object id of the extension (al-runner
//! issue 10897; corpus PR 2338, table-objects/extensions/extension-list-order/ExtensionListOrder.al).

use al_builtins::assumptions;
use al_testkit::{AppSource, Built, compile_apps, text};

fn app(id: &str, deps: &[&str], src: &str) -> AppSource {
    AppSource {
        id: id.into(),
        name: id.into(),
        dependencies: deps.iter().map(|d| d.to_string()).collect(),
        files: vec![("f.al".into(), src.into())],
    }
}

/// What `procedure` of codeunit C answers, and whether it rests on the assumption.
fn answer(b: &mut Built, procedure: &str) -> (String, bool) {
    assumptions::clear_hits();
    let answer = text(b.run_in("C", procedure));
    let hits = assumptions::take_hits();
    (answer, hits.iter().any(|a| a.info().id == "enum-extension-value-order"))
}

/// Only a read whose answer the order changes is marked: not the first value by index, not the count, not a read by the ordinal.
#[test]
fn only_a_read_that_the_order_changes_is_marked() {
    let mut b = Built::from_source(
        r#"
enum 69890 "EVO Kind" { Extensible = true; value(0; Zero) { } }
enumextension 69892 "EVO Late" extends "EVO Kind" { value(2; Two) { } }
enumextension 69891 "EVO Early" extends "EVO Kind" { value(1; One) { } }
table 69890 "EVO Row" { fields { field(1; Id; Integer) { } field(2; Kind; Enum "EVO Kind") { } } keys { key(PK; Id) { } } }
codeunit 69890 C
{
    procedure Ordinals() Numbers: Text
    var Number: Integer;
    begin
        foreach Number in Enum::"EVO Kind".Ordinals() do Numbers += Format(Number, 0, 9) + ' ';
    end;

    local procedure At(Index: Integer): Text
    var RR: RecordRef;
    begin
        RR.Open(Database::"EVO Row");
        exit(Format(RR.Field(2).GetEnumValueOrdinal(Index), 0, 9));
    end;

    procedure First(): Text begin exit(At(1)); end;
    procedure Second(): Text begin exit(At(2)); end;
    procedure PastTheEnd(): Text begin exit(At(4)); end;

    procedure Values(): Text
    var RR: RecordRef;
    begin
        RR.Open(Database::"EVO Row");
        exit(Format(RR.Field(2).EnumValueCount(), 0, 9) + RR.Field(2).GetEnumValueNameFromOrdinalValue(2));
    end;
}"#,
    );
    for (procedure, want, assumed) in [
        ("Ordinals", "0 1 2 ", true),
        ("First", "0", false),
        ("Second", "1", true),
        ("PastTheEnd", "-1", false),
        ("Values", "3Two", false),
    ] {
        assert_eq!(answer(&mut b, procedure), (want.to_string(), assumed), "{procedure}");
    }
}

/// Extensions of two or more apps, or of another app than the enum's, keep the order of the program without a mark, as on main: no
/// cell measures it (al-runner pull request 10900, review round 1, HIGH 1 and MED 1; the owner's decision for unmeasured shapes).
#[test]
fn extensions_of_other_apps_keep_the_order_of_the_program() {
    let mut b = Built::new(compile_apps(vec![
        app(
            "base",
            &[],
            r#"
enum 69890 "EVO Base" { Extensible = true; value(0; Zero) { } }
enum 69891 "EVO One Each" { Extensible = true; value(0; Zero) { } }
enum 69892 "EVO Two Elsewhere" { Extensible = true; value(0; Zero) { } }
enum 69893 "EVO Single" { Extensible = true; value(0; Zero) { } }"#,
        ),
        app(
            "one",
            &["base"],
            r#"
enumextension 69899 "EVO One" extends "EVO Base" { value(9; Nine) { } }
enumextension 69898 "EVO One Each One" extends "EVO One Each" { value(8; Eight) { } }"#,
        ),
        app(
            "two",
            &["base", "one"],
            r#"
enumextension 69893 "EVO Two Late" extends "EVO Base" { value(3; Three) { } }
enumextension 69892 "EVO Two Early" extends "EVO Base" { value(2; Two) { } }
enumextension 69891 "EVO One Each Two" extends "EVO One Each" { value(1; One) { } }
enumextension 69895 "EVO Elsewhere Late" extends "EVO Two Elsewhere" { value(5; Five) { } }
enumextension 69894 "EVO Elsewhere Early" extends "EVO Two Elsewhere" { value(4; Four) { } }
enumextension 69896 "EVO Single One" extends "EVO Single" { value(6; Six) { } }
codeunit 69890 C
{
    local procedure Join(Ordinals: List of [Integer]) Numbers: Text
    var Number: Integer;
    begin
        foreach Number in Ordinals do Numbers += Format(Number, 0, 9) + ' ';
    end;

    procedure TwoOfOneApp(): Text begin exit(Join(Enum::"EVO Base".Ordinals())); end;
    procedure OneEach(): Text begin exit(Join(Enum::"EVO One Each".Ordinals())); end;
    procedure TwoInAnotherApp(): Text begin exit(Join(Enum::"EVO Two Elsewhere".Ordinals())); end;
    procedure Single(): Text begin exit(Join(Enum::"EVO Single".Ordinals())); end;
}"#,
        ),
    ]));
    for (procedure, want) in [
        ("TwoOfOneApp", "0 9 3 2 "),
        ("OneEach", "0 8 1 "),
        ("TwoInAnotherApp", "0 5 4 "),
        ("Single", "0 6 "),
    ] {
        assert_eq!(answer(&mut b, procedure), (want.to_string(), false), "{procedure}");
    }
}
