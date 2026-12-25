//! `ErrorInfo.AddAction` on codeunits that declare a procedure of the method's name (al-runner issue 11351, assumption
//! `errorinfo-add-action-own-procedure`, corpus PR 2753) and on ones that do not (corpus:"LT EnT ErrorInfo Run Action").

use al_sema::check::Roots;
use al_sema::workspace::AppKind;

const HANDLERS: &str = r#"
codeunit 50101 "Bare" { }
codeunit 50102 "Own Run" { procedure Run(Info: ErrorInfo) begin end; procedure FixIt(Info: ErrorInfo) begin end; }
codeunit 50103 "Own Run Variant" { internal procedure run(var V: Variant) begin end; }
codeunit 50104 "Local Run" { local procedure Run(Info: ErrorInfo) begin end; }
codeunit 50105 "Two Parameters" { procedure Run(Info: ErrorInfo; N: Integer) begin end; }
codeunit 50106 "Other Types" { procedure Run(V: Text) begin end; procedure Run(V: List of [ErrorInfo]) begin end; procedure Run(V: ErrorType) begin end; }
codeunit 50107 "Text First" { procedure Run(V: Text) begin end; procedure Run(Info: ErrorInfo) begin end; }
codeunit 50108 "Array First" { procedure Run(V: array[2] of Integer) begin end; procedure Run(Info: ErrorInfo) begin end; }
codeunit 50109 "Array Last" { procedure Run(Info: ErrorInfo) begin end; procedure Run(V: array[2] of Integer) begin end; }
codeunit 50110 "Longer Name" { procedure "Run it"(Info: ErrorInfo) begin end; }
codeunit 50111 "Glued Name" { procedure RunIt(Info: ErrorInfo) begin end; }
codeunit 50112 "Names" { procedure Aa_b(V: array[2] of Integer) begin end; procedure Aa_a(Info: ErrorInfo) begin end;
    procedure Ba_b(Info: ErrorInfo) begin end; procedure Ba_a(V: array[2] of Integer) begin end;
    procedure OfVerbosity(V: Verbosity) begin end; procedure OfPromptMode(V: PromptMode) begin end; procedure OfEncoding(V: TextEncoding) begin end;
    procedure OfUserVerbosity(V: Option Critical,Error,Warning,Normal,Verbose) begin end; procedure OfPlane(V: array[2, 2] of Integer) begin end;
    procedure OfText(V: Text) begin end; procedure None() begin end; }
codeunit 50113 "Members" { procedure ToString(Info: ErrorInfo) begin end; procedure CompareTo() begin end; }
codeunit 50114 "On Run" { trigger OnRun() begin end; }
codeunit 50115 "A Subtype" { Subtype = Upgrade; }
codeunit 50116 "A Test" { Subtype = Test; }
table 50100 "Row" { fields { field(1; "No."; Integer) { } } }
query 50100 "Pairs" { elements { dataitem(A; "Row") { column(ANo; "No.") { } dataitem(B; "Row") { column(BNo; "No.") { } } } } }
codeunit 50119 "Public" { Access = Public; procedure RunCell() begin end; }
codeunit 50120 "Not Public" { Access = Internal; }
codeunit 50118 "Single" { SingleInstance = true; }
codeunit 50117 "Unknown Type" { procedure Run(V: Query "Pairs") begin end; procedure OfQuery(V: Query "Pairs") begin end; }
"#;

/// The answer to one AddAction call: `taken`, the raised text or the refusal, with ` *` when it ran through the assumption.
fn add(codeunit: i32, method: &str, description: &str) -> String {
    let src = format!(
        "{HANDLERS}codeunit 50100 C {{ procedure F(): Text var E: ErrorInfo; begin
            E.AddAction('Fix it', {codeunit}, '{method}'{description}); exit('taken'); end; }}"
    );
    answer(al_testkit::compile(&src))
}

/// What `F` of the codeunit C answers, as [`add`] gives it.
fn answer(lowered: al_sema::lower::Lowered) -> String {
    al_builtins::assumptions::clear_hits();
    let answer = match al_testkit::Built::new(lowered).run_in("C", "F") {
        Ok(v) => al_testkit::text(Ok(v)),
        Err(al_builtins::native::Signal::Error(e)) => {
            assert_eq!(e.code, "NotSupportedType");
            e.message
        }
        Err(other) => format!("refused: {other:?}"),
    };
    let flagged = al_builtins::assumptions::take_hits()
        .iter()
        .any(|a| a.info().id == "errorinfo-add-action-own-procedure");
    format!("{answer}{}", if flagged { " *" } else { "" })
}

const DATA_ERROR: &str = "The type Microsoft.Dynamics.Nav.Types.DataError is unknown.";

#[test]
fn a_codeunit_that_declares_no_handler_answers_as_pinned() {
    assert_eq!(add(50101, "Run", ""), DATA_ERROR);
    assert_eq!(add(50101, "rUn", ""), DATA_ERROR);
    assert_eq!(add(50101, "Run", ", 'Why'"), DATA_ERROR);
    assert_eq!(add(50114, "Run", ""), DATA_ERROR);
    assert_eq!(add(50116, "Run", ""), DATA_ERROR);
    assert_eq!(add(50119, "Run", ""), DATA_ERROR);
    assert_eq!(add(50101, "RunAsync", ""), DATA_ERROR);
    for (codeunit, method) in [
        (50101, "Run "),
        (50101, "OnRun"),
        (50101, ""),
        (0, "Run"),
        (99999999, "Run"),
        (0, "ToString"),
    ] {
        assert_eq!(add(codeunit, method, ""), "taken", "{codeunit} {method}");
    }
}

#[test]
fn the_shapes_the_corpus_does_not_pin_yet_are_flagged() {
    let flagged = format!("{DATA_ERROR} *");
    assert_eq!(add(50115, "Run", ""), flagged);
    assert_eq!(add(50118, "Run", ""), flagged);
    assert_eq!(add(50120, "Run", ""), flagged);
    for codeunit in [50114, 50116] {
        assert_eq!(add(codeunit, "RUN", ""), flagged, "{codeunit}");
        assert_eq!(add(codeunit, "Run", ", 'Why'"), flagged, "{codeunit}");
    }
    assert_eq!(add(50101, "RUNASYNC", ""), flagged);
    assert_eq!(add(50101, "RunAsync", ", 'Why'"), flagged);
    assert_eq!(add(50114, "RunAsync", ""), flagged);
    assert_eq!(add(-1, "Run", ""), "taken *");
    assert_eq!(add(-1, "NoSuchMethod", ""), "taken");
}

#[test]
fn an_own_procedure_with_an_error_info_or_variant_parameter_takes_the_action() {
    for (codeunit, method) in [
        (50102, "Run"),
        (50102, "RUN"),
        (50103, "Run"),
        (50107, "Run"),
        (50109, "Run"),
        (50110, "Run"),
        (50112, "Aa"),
        (50113, "ToString"),
    ] {
        assert_eq!(add(codeunit, method, ""), "taken *", "{codeunit} {method}");
    }
    assert_eq!(add(50102, "FixIt", ""), "taken");
}

#[test]
fn own_procedures_that_cannot_handle_the_error_are_passed_over() {
    for codeunit in [50104, 50105, 50106] {
        assert_eq!(add(codeunit, "Run", ""), format!("{DATA_ERROR} *"), "{codeunit}");
    }
    // A name that goes on without a space or an underscore is another name.
    assert_eq!(add(50111, "Run", ""), format!("{DATA_ERROR} *"));
    assert_eq!(add(50112, "OfText", ""), "taken *");
    assert_eq!(add(50112, "None", ""), "taken");
    assert_eq!(add(50112, "NoSuchMethod", ""), "taken");
}

#[test]
fn an_array_parameter_raises_the_error_that_names_it() {
    for (codeunit, method) in [(50108, "Run"), (50112, "Ba"), (50112, "Aa_b")] {
        assert_eq!(
            add(codeunit, method, ""),
            "The type Microsoft.Dynamics.Nav.Runtime.NavArray`1[System.Int32] is unknown. *",
            "{codeunit} {method}"
        );
    }
}

#[test]
fn a_procedure_the_runner_refused_counts_with_the_type_it_declares() {
    // The runner refuses the query (no DataItemLink), and so each procedure that has it as a parameter.
    assert_eq!(add(50117, "Run", ""), format!("{DATA_ERROR} *"));
    assert_eq!(add(50117, "OfQuery", ""), "taken *");
}

/// The answer of `add` for the app `lib`, compiled beside the caller's app as `kind` and with `roots`.
fn add_beside(lib: &str, kind: AppKind, roots: Roots, codeunit: &str, method: &str) -> String {
    let caller = format!(
        "codeunit 50100 C {{ Subtype = Test; [Test] procedure T() begin F(); end; procedure F(): Text var E: ErrorInfo; begin
            E.AddAction('Fix it', {codeunit}, '{method}'); exit('taken'); end; }}"
    );
    let mut caller = al_testkit::app_named("caller", &caller);
    caller.id = "b".into();
    caller.dependencies = vec!["a".into()];
    let apps = vec![al_testkit::app_named("lib", lib), caller];
    let kinds = vec![kind, AppKind::Workspace];
    let (ws, lowered) = al_sema::lower::compile_apps_with(apps, kinds, &Default::default(), None, roots);
    assert!(ws.diagnostics.is_empty(), "{:?}", ws.diagnostics);
    answer(lowered)
}

/// corpus PR 2753: ErrorInfo_AddAction_MemberNamesOnDependencyCodeunit_Refuse; corpus PR 9999:
/// ErrorInfo_AddAction_OwnProcedureOfAnotherApp_Counts.
#[test]
fn procedures_nobody_calls_count_in_a_dependency_app_and_in_a_compile_for_selected_tests() {
    let selected = || Roots {
        only_tests: Some(vec![(1, 50100)]),
        reach_only: true,
        ..Default::default()
    };
    for (kind, roots) in [
        (AppKind::Dependency, Roots::default as fn() -> Roots),
        (AppKind::Workspace, selected),
        (AppKind::Dependency, selected),
    ] {
        let add = |codeunit, method| add_beside(HANDLERS, kind, roots(), codeunit, method);
        let refused = format!("{DATA_ERROR} *");
        let array = "The type Microsoft.Dynamics.Nav.Runtime.NavArray`1[System.Int32] is unknown. *";
        assert_eq!(add("Codeunit::\"Own Run\"", "Run"), "taken *", "{kind:?}");
        assert_eq!(add("Codeunit::\"Two Parameters\"", "Run"), refused, "{kind:?}");
        assert_eq!(add("Codeunit::\"Array First\"", "Run"), array, "{kind:?}");
        assert_eq!(add("Codeunit::\"Names\"", "Ba"), array, "{kind:?}");
    }
}

/// An id that is only a number compiles no codeunit of a dependency app, so its procedures are not known.
#[test]
fn a_codeunit_that_was_not_compiled_refuses_the_six_names_and_flags_the_others() {
    let add = |method| add_beside(HANDLERS, AppKind::Dependency, Roots::default(), "50102", method);
    let answer = add("Run");
    assert!(answer.starts_with("refused: "), "{answer}");
    assert!(answer.contains("which was not compiled"), "{answer}");
    assert_eq!(add("FixIt"), "taken *");
}

#[test]
fn a_platform_option_type_raises_the_error_that_names_it() {
    for (method, ty) in [
        ("OfVerbosity", "Types.ALVerbosity"),
        ("OfPromptMode", "Types.Metadata.PromptMode"),
        ("OfEncoding", "Runtime.TextEncoding"),
    ] {
        let expected = format!("The type Microsoft.Dynamics.Nav.{ty} is unknown. *");
        assert_eq!(add(50112, method, ""), expected, "{method}");
    }
    // An Option with the members of Verbosity is another type.
    assert_eq!(add(50112, "OfUserVerbosity", ""), "taken *");
}

/// corpus PR 9999: ErrorInfo_AddAction_ArrayOfOtherShape_RefusesWithTheTypeName.
#[test]
fn an_array_of_two_dimensions_raises_the_same_error() {
    assert_eq!(
        add(50112, "OfPlane", ""),
        "The type Microsoft.Dynamics.Nav.Runtime.NavArray`1[System.Int32] is unknown. *"
    );
}
