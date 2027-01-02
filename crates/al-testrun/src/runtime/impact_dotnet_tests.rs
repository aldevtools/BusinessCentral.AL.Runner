//! Which .NET calls the impact trace counts (`--affected`, ADR-050 decision 6): the harness's own rule, which the corpus
//! cannot reach. The company open sets no mark. The calls of the Microsoft apps in other code no test started (install
//! baseline, a test runner step, the database trigger setup ask) are no test's (al-vm `Session::note_dotnet`).
use super::*;

/// The dependency app. `Run` reaches the .NET call of `CallDotNet` through its own event.
const DEP: &str = "dotnet { assembly(\"mscorlib\") { type(\"System.UriBuilder\"; \"UriBuilder\") { } } }
    codeunit 50110 Step {
        procedure CallDotNet() var B: DotNet UriBuilder; begin B := B.UriBuilder(); end;
        procedure Run() begin OnOpen(); end;
        [IntegrationEvent(false, false)] local procedure OnOpen() begin end;
    }";
/// The app under test: a subscriber that calls the dependency's .NET procedure.
const THROUGH_DEP: &str = "codeunit 50120 Sub {
    [EventSubscriber(ObjectType::Codeunit, Codeunit::Step, 'OnOpen', '', false, false)]
    local procedure OnOpen() var S: Codeunit Step; begin S.CallDotNet(); end;
}";
/// The app under test: a subscriber that makes its own .NET call.
const OWN_CALL: &str = "dotnet { assembly(\"mscorlib\") { type(\"System.Version\"; \"Version\") { } } }
    codeunit 50120 Sub {
        [EventSubscriber(ObjectType::Codeunit, Codeunit::Step, 'OnOpen', '', false, false)]
        local procedure OnOpen() var V: DotNet Version; begin V := V.Version(); end;
    }";

#[derive(Clone, Copy, Debug)]
enum Phase {
    Test,
    Install,
    CompanyOpen,
    /// One of the test runner's steps around a test method (`Session::in_runner_step`).
    RunnerStep,
}

/// Whether the trace says .NET was reached after `Step.<procedure>`, run in `phase`. The call itself has no .NET host
/// here: it is noted before it is made.
fn noted(ws: &str, procedure: &str, phase: Phase) -> bool {
    traced(DEP, ws, "Step", procedure, phase)
}

/// [`noted`] for `<object>.<procedure>` with `dep` as the dependency app's source.
fn traced(dep: &str, ws: &str, object: &str, procedure: &str, phase: Phase) -> bool {
    touched(dep, ws, object, procedure, phase).0.dotnet
}

/// The trace of `<object>.<procedure>` run in `phase`, and the names of the objects it entered.
fn touched(dep: &str, ws: &str, object: &str, procedure: &str, phase: Phase) -> (al_vm::impact::Touches, Vec<String>) {
    let (program, mut l) = al_sema::lower::compile(
        [("dep", Vec::new(), dep), ("ws", vec!["dep".to_string()], ws)]
            .into_iter()
            .map(|(id, dependencies, src)| al_sema::workspace::AppSource {
                id: id.into(),
                name: id.into(),
                dependencies,
                files: vec![(format!("{id}.al"), src.into())],
            })
            .collect(),
        &Default::default(),
    );
    assert!(program.diagnostics.is_empty(), "{:?}", program.diagnostics);
    let blocked = (l.unsupported.iter())
        .map(|o| o.iter().map(|r| r.first().map(|r| r.to_string())).collect())
        .collect();
    let o = (l.program.objects.iter()).position(|o| o.name == object).expect(object);
    let r = (l.program.objects[o].routines.iter())
        .position(|r| r.name.eq_ignore_ascii_case(procedure))
        .expect(procedure);
    // Marked after lowering: a dependency app's own routines are otherwise lowered only when a test reaches them.
    for app in &mut std::sync::Arc::make_mut(&mut l.program).apps {
        app.dependency = app.name == "dep";
    }
    let mut session = Session::new(Engine::new(l.program.clone(), blocked));
    session.enable_impact_trace();
    session.set_install_scope(matches!(phase, Phase::Install));
    session.opening_company = matches!(phase, Phase::CompanyOpen);
    let inst = session.instance(o);
    let _ = match phase {
        Phase::RunnerStep => session.in_runner_step(|s| s.call(o, r, inst, Vec::new())),
        _ => session.call(o, r, inst, Vec::new()),
    };
    let t = session.take_impact_trace();
    let entered = (t.entered.iter()).map(|&o| l.program.objects[o].name.clone()).collect();
    (t, entered)
}

const SHARED_START: [Phase; 3] = [Phase::Install, Phase::CompanyOpen, Phase::RunnerStep];

#[test]
fn dotnet_of_a_dependency_app_in_the_shared_start_is_no_tests_state() {
    for phase in SHARED_START {
        assert!(
            !noted("", "CallDotNet", phase),
            "Microsoft's start code made every codeunit a .NET one"
        );
    }
}

#[test]
fn dotnet_with_a_workspace_subscriber_on_the_stack_counts() {
    for phase in [Phase::Install, Phase::RunnerStep] {
        assert!(noted(THROUGH_DEP, "Run", phase), "called by a workspace subscriber");
        assert!(noted(OWN_CALL, "Run", phase), "made by a workspace subscriber");
    }
}

// The company open of a test session runs in every session: a workspace subscriber that reaches .NET there would make
// every codeunit a .NET one (measured on the corpus app: a workspace login subscriber, through Microsoft's telemetry
// code, in each of its sessions). The subscriber is in the trace's `entered` instead, which lands in the codeunit's
// record (al-testrun tests/suite/affected_run.rs), so a change that reaches it selects the codeunit.
#[test]
fn dotnet_of_a_workspace_subscriber_in_the_company_open_selects_through_entered() {
    for ws in [THROUGH_DEP, OWN_CALL] {
        let (t, entered) = touched(DEP, ws, "Step", "Run", Phase::CompanyOpen);
        assert!(
            !t.dotnet,
            "a workspace subscriber of the open made every codeunit a .NET one"
        );
        assert!(entered.contains(&"Sub".to_string()), "{entered:?}");
    }
}

#[test]
fn dotnet_in_a_test_counts() {
    assert!(noted("", "CallDotNet", Phase::Test));
}

/// The dependency app answers the trigger setup ask with a .NET call.
const ASKED: &str = "dotnet { assembly(\"mscorlib\") { type(\"System.UriBuilder\"; \"UriBuilder\") { } } }
    table 50111 Row { fields { field(1; Id; Integer) { } } }
    codeunit 50110 Step {
        [EventSubscriber(ObjectType::Codeunit, Codeunit::\"Global Triggers\", 'GetDatabaseTableTriggerSetup', '', false, false)]
        local procedure Setup() var B: DotNet UriBuilder; begin B := B.UriBuilder(); end;
        procedure Run() begin end;
    }";

#[test]
fn dotnet_of_the_trigger_setup_ask_of_a_tests_write_counts_only_for_workspace_code() {
    const WRITE: &str = "codeunit 50120 Sub { procedure Write() var R: Record Row; begin R.Insert(); end; }";
    assert!(
        !traced(ASKED, WRITE, "Sub", "Write", Phase::Test),
        "every first write made its codeunit a .NET one"
    );
    let ws_answers = "dotnet { assembly(\"mscorlib\") { type(\"System.Version\"; \"Version\") { } } }
        codeunit 50120 Sub {
            [EventSubscriber(ObjectType::Codeunit, Codeunit::\"Global Triggers\", 'GetDatabaseTableTriggerSetup', '', false, false)]
            local procedure Setup() var V: DotNet Version; begin V := V.Version(); end;
            procedure Write() var R: Record Row; begin R.Insert(); end;
        }";
    // The dependency answers nothing here: without a .NET host its call would end the ask before the workspace's one.
    let table = "table 50111 Row { fields { field(1; Id; Integer) { } } }";
    assert!(
        traced(table, ws_answers, "Sub", "Write", Phase::Test),
        "a workspace subscriber answered the ask"
    );
    // A workspace routine below the ask is not on the ask's part of the stack, in the shared start too: every corpus
    // session's company open ran a workspace subscriber whose first write of a table asked.
    for phase in SHARED_START {
        assert!(
            !traced(ASKED, WRITE, "Sub", "Write", phase),
            "a workspace write in the shared start made its codeunit a .NET one"
        );
        // In the company open the answering subscriber selects through `entered`.
        let (t, entered) = touched(table, ws_answers, "Sub", "Write", phase);
        assert_eq!(t.dotnet, !matches!(phase, Phase::CompanyOpen), "{phase:?}");
        assert!(entered.contains(&"Sub".to_string()), "{entered:?}");
    }
}
