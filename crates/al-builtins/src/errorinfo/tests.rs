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

fn add(shape: Option<CodeunitShape>, method: &str, description: bool) -> Result<Value, Signal> {
    add_on(shape, Some(PROBE_PROCEDURES), method, description)
}

fn add_on(
    shape: Option<CodeunitShape>,
    own_procedures: Option<&'static [&'static str]>,
    method: &str,
    description: bool,
) -> Result<Value, Signal> {
    let mut c = TestCtx::default();
    c.codeunit_shape = shape;
    c.own_procedures = own_procedures;
    let mut args = vec![
        Value::Text("Fix it".to_string().into()),
        Value::Integer(73027),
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

/// The five member names BC refuses at AddAction, on a codeunit with neither OnRun nor TableNo (corpus PR 1601,
/// EnTErrorInfoRunAction.al RunCell_DotNetToString, RunCell_PlatformMemberNames_1 and _2).
#[test]
fn measured_member_names_raise_the_unknown_type_error() {
    let bare = Some(CodeunitShape::Normal { on_run: false });
    for (name, ty) in [
        ("ToString", "Microsoft.Dynamics.Nav.Runtime.NavSession"),
        ("RunAsync", "Microsoft.Dynamics.Nav.Types.DataError"),
        ("CreateHandle", "Microsoft.Dynamics.Nav.Runtime.ITreeObject"),
        ("CompareTo", "Microsoft.Dynamics.Nav.Runtime.NavValue"),
        ("StoreToBytes", "System.IO.BinaryWriter"),
    ] {
        match add(bare, name, false) {
            Err(Signal::Error(e)) => {
                assert_eq!(e.message, format!("The type {ty} is unknown."), "{name}");
                assert_eq!(e.code, "NotSupportedType", "{name}");
            }
            other => panic!("{name}: expected the unknown-type error, got {other:?}"),
        }
    }
}

/// Shapes the cells do not measure keep main's answer (the action is taken): another letter case, a description, a codeunit
/// with OnRun and TableNo, a codeunit of another shape, a missing codeunit and a session without a program.
#[test]
fn member_names_outside_the_measured_shape_take_the_action() {
    let bare = Some(CodeunitShape::Normal { on_run: false });
    assert!(add(bare, "tostring", false).is_ok());
    assert!(add(bare, "ToString", true).is_ok());
    assert!(add(Some(CodeunitShape::Normal { on_run: true }), "ToString", false).is_ok());
    assert!(
        add(
            Some(CodeunitShape::Other("a codeunit that declares a Subtype")),
            "CompareTo",
            false
        )
        .is_ok()
    );
    assert!(add(Some(CodeunitShape::Missing), "RunAsync", false).is_ok());
    assert!(add(None, "StoreToBytes", false).is_ok());
    // Names BC takes (RunCell_DotNetEquals, RunCell_PlatformMemberNames_1 and _2) keep main's answer.
    assert!(add(bare, "Equals", false).is_ok());
    assert!(add(bare, "ToText", false).is_ok());
}

/// A codeunit that declares a procedure of the member's name (in any letter case), and a codeunit outside the app under test,
/// are measured by no cell: main's answer stays (the action is taken).
#[test]
fn member_names_on_a_codeunit_that_declares_them_or_of_a_dependency_take_the_action() {
    let bare = Some(CodeunitShape::Normal { on_run: false });
    assert!(add_on(bare, Some(&["ToString"]), "ToString", false).is_ok());
    assert!(add_on(bare, Some(&["compareto"]), "CompareTo", false).is_ok());
    assert!(add_on(bare, None, "RunAsync", false).is_ok());
    assert!(add_on(bare, Some(&["ToString"]), "StoreToBytes", false).is_err());
}
