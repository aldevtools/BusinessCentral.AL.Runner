//! `ErrorInfo.AddAction` with the method `Run` against a stub session: which codeunit shapes raise, take the action or
//! refuse (assumption `errorinfo-add-action-run`, corpus PR 1601 EnTErrorInfoRunAction.al).

use super::{add_action, add_run_action};
use crate::native::tests::TestCtx;
use crate::native::{CodeunitShape, Signal};
use crate::value::Value;

fn run_action(shape: Option<CodeunitShape>, codeunit: i32, method: &str) -> Result<(), Signal> {
    let mut c = TestCtx::default();
    c.codeunit_shape = shape;
    add_run_action(&c, codeunit, method)
}

fn refusal(r: Result<(), Signal>) -> String {
    match r {
        Err(Signal::Unsupported(why)) => why.to_string(),
        other => panic!("expected a refusal, got {other:?}"),
    }
}

#[test]
fn run_on_a_normal_codeunit_raises_the_unknown_type_error() {
    match run_action(Some(CodeunitShape::Normal { on_run: false }), 50100, "Run") {
        Err(Signal::Error(e)) => {
            assert_eq!(e.message, "The type Microsoft.Dynamics.Nav.Types.DataError is unknown.");
            assert_eq!(e.code, "NotSupportedType");
        }
        other => panic!("expected the unknown-type error, got {other:?}"),
    }
}

#[test]
fn run_on_codeunit_zero_or_a_missing_id_takes_the_action() {
    assert!(run_action(None, 0, "Run").is_ok());
    assert!(run_action(Some(CodeunitShape::Missing), 50100, "Run").is_ok());
}

#[test]
fn other_spellings_negative_ids_and_other_shapes_refuse() {
    let upper = refusal(run_action(Some(CodeunitShape::Normal { on_run: false }), 50100, "RUN"));
    assert!(
        upper.starts_with("ErrorInfo.AddAction with the method 'RUN' on codeunit 50100"),
        "{upper}"
    );
    let negative = refusal(run_action(Some(CodeunitShape::Normal { on_run: false }), -1, "Run"));
    assert!(
        negative.starts_with("ErrorInfo.AddAction with the method 'Run' on codeunit -1"),
        "{negative}"
    );
    let other = refusal(run_action(
        Some(CodeunitShape::Other("a codeunit that declares a Subtype")),
        50100,
        "Run",
    ));
    assert!(
        other.contains("on codeunit 50100, a codeunit that declares a Subtype"),
        "{other}"
    );
}

#[test]
fn add_action_with_run_raises_before_it_touches_the_error_info() {
    let mut c = TestCtx::default();
    c.codeunit_shape = Some(CodeunitShape::Normal { on_run: false });
    let mut args = [
        Value::Text("Fix it".to_string().into()),
        Value::Integer(50100),
        Value::Text("Run".to_string().into()),
    ];
    assert!(matches!(add_action(&mut c, None, &mut args), Err(Signal::Error(_))));
}

#[test]
fn a_session_without_a_program_refuses_run() {
    let why = refusal(run_action(None, 50100, "Run"));
    assert!(why.contains("on codeunit 50100, no program in this session"), "{why}");
}

/// The procedures of codeunit 73027 of the probe's test app (EnTErrorInfoRaise.al:9).
const PROBE_PROCEDURES: &[&str] = &["DoAction", "Other"];

const BARE: Option<CodeunitShape> = Some(CodeunitShape::Normal { on_run: false });

fn add(shape: Option<CodeunitShape>, method: &str, description: bool) -> Result<Value, Signal> {
    add_on(shape, Some((PROBE_PROCEDURES, true)), 73027, method, description)
}

fn add_on(
    shape: Option<CodeunitShape>,
    procedures: Option<(&'static [&'static str], bool)>,
    codeunit: i32,
    method: &str,
    description: bool,
) -> Result<Value, Signal> {
    let mut c = TestCtx::default();
    c.codeunit_shape = shape;
    c.procedures = procedures;
    let mut args = vec![
        Value::Text("Fix it".to_string().into()),
        Value::Integer(codeunit),
        Value::Text(method.to_string().into()),
    ];
    if description {
        args.push(Value::Text("Why".to_string().into()));
    }
    let mut info = Value::Library(
        "ErrorInfo".into(),
        std::rc::Rc::new(std::cell::RefCell::new(crate::value::LibraryValue::Empty)),
    );
    add_action(&mut c, Some(&mut info), &mut args)
}

fn refused(r: Result<Value, Signal>) -> String {
    match r {
        Err(Signal::Unsupported(why)) => why.to_string(),
        other => panic!("expected a refusal, got {other:?}"),
    }
}

/// The five member names BC refuses at AddAction, on a codeunit with neither OnRun nor TableNo (corpus PR 1601,
/// EnTErrorInfoRunAction.al RunCell_DotNetToString, RunCell_PlatformMemberNames_1 and _2).
#[test]
fn measured_member_names_raise_the_unknown_type_error() {
    for (name, ty) in [
        ("ToString", "Microsoft.Dynamics.Nav.Runtime.NavSession"),
        ("RunAsync", "Microsoft.Dynamics.Nav.Types.DataError"),
        ("CreateHandle", "Microsoft.Dynamics.Nav.Runtime.ITreeObject"),
        ("CompareTo", "Microsoft.Dynamics.Nav.Runtime.NavValue"),
        ("StoreToBytes", "System.IO.BinaryWriter"),
    ] {
        match add(BARE, name, false) {
            Err(Signal::Error(e)) => {
                assert_eq!(e.message, format!("The type {ty} is unknown."), "{name}");
                assert_eq!(e.code, "NotSupportedType", "{name}");
            }
            other => panic!("{name}: expected the unknown-type error, got {other:?}"),
        }
    }
}

/// The five names in every shape no cell measures refuse (main took the action): another letter case, a description, a
/// codeunit with OnRun and TableNo, another shape, a missing codeunit, codeunit 0, a codeunit that declares the name, one of a
/// dependency app, one that was not compiled.
#[test]
fn refused_member_names_outside_the_measured_shape_refuse() {
    let dep = Some((PROBE_PROCEDURES, false));
    for r in [
        add(BARE, "tostring", false),
        add(BARE, "ToString", true),
        add(Some(CodeunitShape::Normal { on_run: true }), "ToString", false),
        add(
            Some(CodeunitShape::Other("a codeunit that declares a Subtype")),
            "CompareTo",
            false,
        ),
        add_on(Some(CodeunitShape::Missing), None, 73027, "RunAsync", false),
        add_on(None, None, 0, "RunAsync", false),
        add_on(BARE, Some((&["ToString"], true)), 73027, "ToString", false),
        add_on(BARE, dep, 73027, "CreateHandle", false),
        add_on(BARE, None, 73027, "StoreToBytes", false),
    ] {
        let why = refused(r);
        assert!(why.starts_with("ErrorInfo.AddAction with the method '"), "{why}");
    }
}

/// Names BC takes on codeunit 73027 (no Subtype, no OnRun, no TableNo, of the app under test, the name not declared):
/// pinned NoSuchMethod and the empty name (EnTErrorInfoRaise.al:152, :154), the names of corpus PR 1601.
#[test]
fn measured_taken_names_take_the_action() {
    for name in [
        "NoSuchMethod",
        "",
        "Equals",
        "ToText",
        "OnRun",
        "Run ",
        "GetSqlWritableValue",
        "ToInt32",
    ] {
        assert!(add(BARE, name, false).is_ok(), "{name}");
    }
}

/// A declared procedure (any app, any letter case), codeunit 0, a missing id and a codeunit that was not compiled take the
/// action (EnTErrorInfoRaise.al:121-128, :148, :150; TestErrorInfoType.al:536; main's answer for the rest).
#[test]
fn declared_procedures_and_unknown_codeunits_take_the_action() {
    assert!(add(BARE, "DoAction", false).is_ok());
    assert!(add(BARE, "other", true).is_ok());
    assert!(
        add_on(
            Some(CodeunitShape::Other("a codeunit that declares a Subtype")),
            Some((&["Fix"], false)),
            61100,
            "Fix",
            false
        )
        .is_ok()
    );
    assert!(add_on(None, None, 0, "DoAction", false).is_ok());
    assert!(add_on(Some(CodeunitShape::Missing), None, 99999999, "DoAction", false).is_ok());
    assert!(
        add_on(
            Some(CodeunitShape::Other(
                "a codeunit of a dependency app that was not compiled"
            )),
            None,
            61100,
            "Fix",
            false
        )
        .is_ok()
    );
}

/// An undeclared name no cell measures, and a measured name in a shape no cell measures, refuse (main took the action).
#[test]
fn unmeasured_undeclared_names_refuse() {
    for r in [
        add(BARE, "NoSuchMethodTwo", false),
        add(BARE, "equals", false),
        add(BARE, "Equals", true),
        add(Some(CodeunitShape::Normal { on_run: true }), "NoSuchMethod", false),
        add_on(BARE, Some((PROBE_PROCEDURES, false)), 61100, "Equals", false),
    ] {
        let why = refused(r);
        assert!(why.starts_with("ErrorInfo.AddAction with the method '"), "{why}");
    }
}
