//! BC's runner 130450 runs a test codeunit's OnRun twice, and the codeunit's own tests find what the second run did
//! (corpus PR 2941, content commit b2e47712b7d6, OnRunIsoRerunCarry.al:17-20: a toggled key is absent, 'first' is
//! 'second'). We run it once, so those tests are not run when OnRun changes isolated storage after an earlier codeunit
//! changed it, as on main (runner issue 12196 keeps the case without such a codeunit).

use al_sema::workspace::AppSource;
use al_testrun::Outcome;
use al_testrun::runtime::{CorpusRuntime, RunOptions, SuiteRun};

/// The writer under test is codeunit 50902; `permissions` puts it on the TestRunnerHub (`TestPermissions = Disabled;`) or,
/// when empty, on runner 130450.
fn run(setup: bool, permissions: &str, on_run: &str, test: &str) -> Vec<(String, Outcome)> {
    let properties = format!("{permissions}\n    RequiredTestIsolation = Disabled;");
    let test = format!("[Test] procedure WriterReads() var V: Text; begin {test} end;");
    run_writer(setup, &properties, on_run, &test)
}

/// `run` with the writer's properties and members given.
fn run_writer(setup: bool, properties: &str, on_run: &str, members: &str) -> Vec<(String, Outcome)> {
    // What the later codeunit finds: `K` is gone after one run of the toggle, and there after the earlier codeunit alone.
    let later = setup != on_run.contains("Delete('K'");
    let setup = if setup {
        r#"
codeunit 50900 "OS Sets"
{
    Subtype = Test;
    RequiredTestIsolation = Disabled;
    trigger OnRun()
    begin
        IsolatedStorage.Set('K', 'v', DataScope::Module);
        IsolatedStorage.Set('J', 'v', DataScope::Module);
    end;
    [Test] procedure Sets() begin end;
}
codeunit 50901 "OS Deletes"
{
    Subtype = Test;
    RequiredTestIsolation = Disabled;
    trigger OnRun()
    begin
        IsolatedStorage.Delete('J', DataScope::Module);
    end;
    [Test] procedure Deletes() begin end;
}
"#
    } else {
        ""
    };
    let src = format!(
        r#"{setup}
table 50900 "OS Row" {{ fields {{ field(1; K; Code[20]) {{ }} }} keys {{ key(PK; K) {{ }} }} }}
codeunit 50902 "OS Writes"
{{
    Subtype = Test;
    {properties}
    trigger OnRun()
    var
        Row: Record "OS Row";
        V: Text;
    begin
        {on_run}
    end;
    {members}
}}
codeunit 50903 "OS Reads Later"
{{
    Subtype = Test;
    RequiredTestIsolation = Disabled;
    [Test] procedure LaterReads() var V: Text; begin if IsolatedStorage.Contains('K', DataScope::Module) <> {later} then Error('K'); end;
}}
"#
    );
    let rt = CorpusRuntime::run_suites_with(
        vec![AppSource {
            id: "a".into(),
            name: "a".into(),
            dependencies: vec![],
            files: vec![("main.al".into(), src)],
        }],
        vec![al_sema::AppKind::Workspace],
        &[],
        &Default::default(),
        None,
        Default::default(),
        &[SuiteRun::everything()],
        &RunOptions {
            required_isolation: true,
            strict_order: true,
            ..Default::default()
        },
    );
    let results = rt.results().iter();
    results.map(|r| (r.test.clone(), r.outcome.clone())).collect()
}

const HUB: &str = "TestPermissions = Disabled;";
const TOGGLE: &str = r#"if IsolatedStorage.Contains('K', DataScope::Module) then
            IsolatedStorage.Delete('K', DataScope::Module)
        else
            IsolatedStorage.Set('K', 'v', DataScope::Module);"#;
/// 'first' or 'second' by a row it inserts, without reading the key.
const BY_ROW: &str = r#"if Row.Get('R') then
            IsolatedStorage.Set('J', 'second', DataScope::Module)
        else begin
            Row.K := 'R';
            Row.Insert();
            IsolatedStorage.Set('J', 'first', DataScope::Module);
        end;"#;

fn expect(key: &str, want: &str) -> String {
    format!(
        "if not IsolatedStorage.Get('{key}', DataScope::Module, V) then V := 'absent'; \
         if V <> '{want}' then Error('{key} is %1', V);"
    )
}

fn outcome<'a>(o: &'a [(String, Outcome)], test: &str) -> &'a Outcome {
    &o.iter()
        .find(|(n, _)| n == test)
        .unwrap_or_else(|| panic!("no {test} in {o:?}"))
        .1
}

fn writer(o: &[(String, Outcome)]) -> &Outcome {
    outcome(o, "WriterReads")
}

fn not_run(o: &[(String, Outcome)]) -> bool {
    matches!(writer(o), Outcome::NotRun(why) if why.contains("isolated storage"))
}

#[test]
fn a_toggle_of_an_earlier_key_is_not_run_on_130450() {
    let o = run(true, "", TOGGLE, &expect("K", "absent"));
    assert!(not_run(&o), "{o:?}");
    // Without an earlier codeunit: as before (runner issue 12196).
    let o = run(false, "", TOGGLE, &expect("K", "v"));
    assert_eq!(writer(&o), &Outcome::Pass, "{o:?}");
}

#[test]
fn a_later_codeunit_finds_what_one_run_did() {
    let o = run(true, "", TOGGLE, "");
    assert!(not_run(&o), "{o:?}");
    assert_eq!(outcome(&o, "LaterReads"), &Outcome::Pass, "{o:?}");
}

#[test]
fn a_key_derived_from_an_earlier_one_is_not_run_on_130450() {
    let on_run = r#"IsolatedStorage.Get('K', DataScope::Module, V);
        IsolatedStorage.Set('X', V, DataScope::Module);"#;
    let o = run(true, "", on_run, &expect("X", "v"));
    assert!(not_run(&o), "{o:?}");
}

#[test]
fn a_write_of_an_earlier_key_without_a_read_is_not_run_on_130450() {
    let o = run(true, "", BY_ROW, &expect("J", "second"));
    assert!(not_run(&o), "{o:?}");
    let o = run(false, "", BY_ROW, &expect("J", "first"));
    assert_eq!(writer(&o), &Outcome::Pass, "{o:?}");
}

#[test]
fn the_hub_runs_on_run_once_and_the_key_stays_followed() {
    let o = run(true, HUB, TOGGLE, &expect("K", "absent"));
    assert_eq!(writer(&o), &Outcome::Pass, "{o:?}");
    let o = run(true, HUB, BY_ROW, &expect("J", "first"));
    assert_eq!(writer(&o), &Outcome::Pass, "{o:?}");
}

/// OnRun changes no key an earlier codeunit set, and the second run would still give the test another value than our one
/// run: neighbor row "OK W Run Alone" (tests/neighbors/bump-disabled-onrun-writer-alone), measured on BC 28.5 and 29.0.
/// Main does not run it either.
#[test]
fn a_change_of_another_key_is_not_run_on_130450_after_an_earlier_change() {
    let on_run = "IsolatedStorage.Set('Y', 'y', DataScope::Module);";
    let o = run(true, "", on_run, &expect("K", "v"));
    assert!(not_run(&o), "{o:?}");
    let o = run(false, "", on_run, &expect("Y", "y"));
    assert_eq!(writer(&o), &Outcome::Pass, "{o:?}");
}

/// Runner 130450 runs a codeunit with handler functions, also one with TestPermissions = Disabled, and one without
/// RequiredTestIsolation. Both get main's answer: they are not run after an earlier OnRun changed the key.
#[test]
fn a_writer_with_handlers_or_outside_the_chain_keeps_mains_answer() {
    let read = expect("K", "absent");
    let handled = format!(
        "[Test] [HandlerFunctions('Msg')] procedure WriterReads() var V: Text; begin Message('m'); {read} end;\n    \
         [MessageHandler] procedure Msg(M: Text[1024]) begin end;"
    );
    let properties = format!("{HUB}\n    RequiredTestIsolation = Disabled;");
    let o = run_writer(true, &properties, TOGGLE, &handled);
    assert!(not_run(&o), "{o:?}");
    let plain = format!("[Test] procedure WriterReads() var V: Text; begin {read} end;");
    let o = run_writer(true, "", TOGGLE, &plain);
    assert!(not_run(&o), "{o:?}");
}
