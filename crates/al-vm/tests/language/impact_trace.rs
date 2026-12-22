//! The per-test record of what code raised and touched, for the impact index (ADR-043 section 2.2): events raised
//! (also when no subscriber listens), tables a record operation used, tables written, pages and reports used.

use al_testkit::Built;

const SRC: &str = r#"
table 50960 "IT Row"
{
    fields { field(1; Id; Integer) { } field(2; V; Integer) { } }
    keys { key(PK; Id) { } }
}
table 50961 "IT Read"
{
    fields { field(1; Id; Integer) { } }
    keys { key(PK; Id) { } }
}
table 50962 "IT Untouched"
{
    fields { field(1; Id; Integer) { } }
    keys { key(PK; Id) { } }
}
codeunit 50963 "IT Pub"
{
    procedure Raise()
    begin
        OnNobodyListens(1);
    end;

    [IntegrationEvent(false, false)]
    local procedure OnNobodyListens(X: Integer)
    begin
    end;
}
codeunit 50964 C
{
    procedure Work()
    var
        Row: Record "IT Row";
        Other: Record "IT Read";
        Ref: RecordRef;
        Pub: Codeunit "IT Pub";
    begin
        Pub.Raise();
        Row.Id := 1;
        Row.Insert(true);
        Row.Validate(V, 3);
        if Other.Get(7) then;
        Ref.Open(Database::"IT Row");
        Ref.FindFirst();
        Ref.Delete();
    end;

    procedure Nothing()
    begin
    end;
}
"#;

#[test]
fn the_trace_holds_the_raises_and_touches_of_the_code_that_ran() {
    let mut b = Built::from_source(SRC);
    let obj = |name: &str| b.lowered.program.objects.iter().position(|o| o.name == name).unwrap();
    let (row, read, untouched, publ) = (obj("IT Row"), obj("IT Read"), obj("IT Untouched"), obj("IT Pub"));
    // Off: nothing is kept.
    b.run_in("C", "Work").unwrap();
    assert!(b.session.take_impact_trace().is_empty());

    b.session.enable_impact_trace();
    b.run_in("C", "Work").unwrap();
    let t = b.session.take_impact_trace();
    // A publisher with no subscriber is still raised, and so are the table events nobody subscribes to.
    assert!(t.events.contains(&(publ, "onnobodylistens".to_string())), "{t:?}");
    for e in [
        "onbeforeinsertevent",
        "onafterinsertevent",
        "onbeforevalidateevent",
        "onbeforevalidateevent/v",
        "onaftervalidateevent/v",
        "onbeforedeleteevent",
    ] {
        assert!(t.events.contains(&(row, e.to_string())), "{e}: {t:?}");
    }
    // Tables used, written (also through a RecordRef), and read only.
    assert!(
        t.tables.contains(&(row as u32)) && t.tables.contains(&(read as u32)),
        "{t:?}"
    );
    assert!(!t.tables.contains(&(untouched as u32)), "{t:?}");
    assert!(
        t.writes.contains(&(row as u32)) && !t.writes.contains(&(read as u32)),
        "{t:?}"
    );

    // Taking it starts a new record.
    b.run_in("C", "Nothing").unwrap();
    assert!(b.session.take_impact_trace().is_empty());
}

// `--affected` (ADR-050 decision 4): the objects whose code ran, also a routine with no statement and a codeunit
// run that has no OnRun trigger, and whether a DotNet operation ran.
const ENTERED: &str = r#"
dotnet { assembly("mscorlib") { type("System.Text.StringBuilder"; B) { } } }
codeunit 50970 "EN Empty"
{
    procedure Nothing() begin end;
}
codeunit 50971 "EN NoRun"
{
}
codeunit 50972 "EN Never"
{
    procedure P() begin end;
}
codeunit 50973 "EN C"
{
    procedure Work()
    var
        E: Codeunit "EN Empty";
    begin
        E.Nothing();
        Codeunit.Run(Codeunit::"EN NoRun");
    end;

    procedure UseDotNet()
    var
        Sb: DotNet B;
    begin
        Sb := Sb.StringBuilder();
    end;
}
"#;

#[test]
fn the_trace_holds_the_objects_whose_code_ran_and_dotnet_use() {
    let mut b = Built::from_source(ENTERED);
    let obj = |name: &str| b.lowered.program.objects.iter().position(|o| o.name == name).unwrap();
    let (empty, norun, never, c) = (obj("EN Empty"), obj("EN NoRun"), obj("EN Never"), obj("EN C"));
    b.session.enable_impact_trace();
    b.run_in("EN C", "Work").unwrap();
    let t = b.session.take_impact_trace();
    for o in [empty, norun, c] {
        assert!(t.entered.contains(&o), "{o}: {t:?}");
    }
    assert!(!t.entered.contains(&never), "{t:?}");
    assert!(!t.dotnet, "{t:?}");
    // Entering code is not a raise or a touch.
    assert!(t.is_empty(), "{t:?}");

    let _ = b.run_in("EN C", "UseDotNet");
    assert!(b.session.take_impact_trace().dotnet);
}

const ENUM_READS: &str = r#"
enum 50980 "ER Shade"
{
    value(0; None) { }
    value(1; Red) { Caption = 'Crimson'; }
}
codeunit 50981 "ER C"
{
    procedure Shows(): Text
    begin
        exit(Format("ER Shade"::Red));
    end;

    procedure ShowsName(): Text
    begin
        exit(Format("ER Shade"::None));
    end;

    procedure Assigns()
    var
        S: Enum "ER Shade";
    begin
        S := S::Red;
    end;
}
"#;

/// An Enum's text depends on the enum, so each read of it is noted: `Format` that gives the caption, `Format` that gives the
/// name for lack of a caption, and a capture, which gives the name (ADR-030 decision 4).
#[test]
fn the_trace_holds_an_enum_whose_value_was_formatted_or_captured() {
    let mut b = Built::from_source(ENUM_READS);
    let shade = b
        .lowered
        .program
        .objects
        .iter()
        .position(|o| o.name == "ER Shade")
        .unwrap() as u32;
    b.session.enable_impact_trace();

    // Only the read counts: an assignment reads no name.
    b.run_in("ER C", "Assigns").unwrap();
    assert!(!b.session.take_impact_trace().enums.contains(&shade));

    for proc in ["Shows", "ShowsName"] {
        b.run_in("ER C", proc).unwrap();
        assert!(b.session.take_impact_trace().enums.contains(&shade), "{proc}");
    }

    b.session.enable_capture(al_vm::CaptureConfig {
        values: true,
        loops: false,
        events: false,
    });
    b.run_in("ER C", "Assigns").unwrap();
    assert!(b.session.take_impact_trace().enums.contains(&shade), "captured");
    let values = b.session.take_capture().values;
    assert_eq!(values.len(), 1);
    assert_eq!(values[0].value, al_vm::Rendered::Text("Red".into()));
}
