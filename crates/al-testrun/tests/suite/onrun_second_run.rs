//! BC's runner 130450 runs a test codeunit's OnRun twice, and the codeunit's own tests find what the second run did
//! (corpus PR 2941, content commit b2e47712b7d6, OnRunIsoRerunCarry.al:17-20: a toggled key is absent, 'first' is
//! 'second'). Behind an earlier codeunit's change of isolated storage the runner does the same (`onrun.rs` `serve`); every
//! other codeunit gets one run (runner issue 12196). A later codeunit finds what the first run of OnRun did.

use al_sema::workspace::AppSource;
use al_testrun::Outcome;
use al_testrun::runtime::{CorpusRuntime, RunOptions, SuiteRun, TestDriver};

/// One run of the setup codeunits, the writer (codeunit 50902) and the later codeunit.
struct Case<'a> {
    /// Whether two earlier codeunits run: `K` is there ('v') after them, `J` was set and is gone.
    setup: bool,
    /// The writer's properties. `TestPermissions = Disabled` puts it on the TestRunnerHub, else it runs on runner 130450.
    properties: &'a str,
    on_run: &'a str,
    members: &'a str,
    /// The body of the later codeunit's test.
    later: &'a str,
    /// More objects.
    objects: &'a str,
    strict_order: bool,
    driver: TestDriver,
}

impl Default for Case<'_> {
    fn default() -> Self {
        Case {
            setup: true,
            properties: RUN,
            on_run: "",
            members: "",
            later: "",
            objects: "",
            strict_order: true,
            driver: TestDriver::BcLinux,
        }
    }
}

const SETUP: &str = r#"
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
        if IsolatedStorage.Delete('J', DataScope::Module) then;
    end;
    [Test] procedure Deletes() begin end;
}
"#;

/// A test's name, its outcome and the ids of the assumptions it ran through.
type Row = (String, Outcome, Vec<&'static str>);

impl Case<'_> {
    fn run(&self) -> Vec<Row> {
        self.run_with(Default::default())
    }

    /// The outcomes told as each test ends (`--events`, `al-runner serve`), in order.
    fn told(&self) -> Vec<(String, Outcome)> {
        let told: std::sync::Arc<std::sync::Mutex<Vec<(String, Outcome)>>> = Default::default();
        let sink = told.clone();
        self.run_with(al_testrun::events::Hooks {
            on_test: Some(std::sync::Arc::new(move |e: al_testrun::events::TestEvent| {
                sink.lock().unwrap().push((e.test, e.outcome));
            })),
            ..Default::default()
        });
        let told = told.lock().unwrap();
        told.clone()
    }

    fn run_with(&self, hooks: al_testrun::events::Hooks) -> Vec<Row> {
        let Case {
            properties,
            on_run,
            members,
            later,
            objects,
            ..
        } = self;
        let setup = if self.setup { SETUP } else { "" };
        let src = format!(
            r#"{setup}
table 50900 "OS Row" {{ fields {{ field(1; K; Code[20]) {{ }} }} keys {{ key(PK; K) {{ }} }} }}
table 50901 "OS Copy" {{ fields {{ field(1; K; Text[20]) {{ }} }} keys {{ key(PK; K) {{ }} }} }}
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
    [Test] procedure LaterReads() var V: Text; Copy: Record "OS Copy"; begin {later} end;
}}
{objects}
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
                strict_order: self.strict_order,
                test_driver: self.driver,
                hooks,
                ..Default::default()
            },
        );
        let results = rt.results().iter();
        results
            .map(|r| {
                let ids = r.assumptions.iter().map(|a| a.info().id).collect();
                (r.test.clone(), r.outcome.clone(), ids)
            })
            .collect()
    }
}

/// `permissions` puts the writer on the TestRunnerHub or, when empty, on runner 130450; `test` is the body of its test.
fn run(setup: bool, permissions: &str, on_run: &str, test: &str) -> Vec<Row> {
    let properties = format!("{permissions}\n    {RUN}");
    run_writer(setup, &properties, on_run, &reads(test))
}

/// The writer's test with body `test`.
fn reads(test: &str) -> String {
    format!("[Test] procedure WriterReads() var V: Text; Copy: Record \"OS Copy\"; begin {test} end;")
}

/// `run` with the writer's properties and members given.
fn run_writer(setup: bool, properties: &str, on_run: &str, members: &str) -> Vec<Row> {
    // What the later codeunit finds: `K` is gone after one run of the toggle, and there after the earlier codeunit alone.
    let later = setup != on_run.contains("Delete('K'");
    let later = format!("if IsolatedStorage.Contains('K', DataScope::Module) <> {later} then Error('K');");
    run_later(setup, properties, on_run, members, &later)
}

/// `run_writer` with the body of the later codeunit's test given.
fn run_later(setup: bool, properties: &str, on_run: &str, members: &str, later: &str) -> Vec<Row> {
    Case {
        setup,
        properties,
        on_run,
        members,
        later,
        ..Default::default()
    }
    .run()
}

const HUB: &str = "TestPermissions = Disabled;";
const RUN: &str = "RequiredTestIsolation = Disabled;";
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
/// Reads `J`, which `BY_ROW` set, into `V`.
const GET_J: &str = "if IsolatedStorage.Get('J', DataScope::Module, V) then;";

fn expect(key: &str, want: &str) -> String {
    format!(
        "if not IsolatedStorage.Get('{key}', DataScope::Module, V) then V := 'absent'; \
         if V <> '{want}' then Error('{key} is %1', V);"
    )
}

fn row<'a>(o: &'a [Row], test: &str) -> &'a Row {
    (o.iter().find(|(n, ..)| n == test)).unwrap_or_else(|| panic!("no {test} in {o:?}"))
}

fn outcome<'a>(o: &'a [Row], test: &str) -> &'a Outcome {
    &row(o, test).1
}

fn writer(o: &[Row]) -> &Outcome {
    outcome(o, "WriterReads")
}

fn not_run(o: &[Row]) -> bool {
    matches!(writer(o), Outcome::NotRun(why) if why.contains("isolated storage"))
}

fn later_not_run(o: &[Row]) -> bool {
    matches!(outcome(o, "LaterReads"), Outcome::NotRun(_))
}

/// Whether the result of `test` rests on the second run of OnRun.
fn second_run(o: &[Row], test: &str) -> bool {
    row(o, test).2.contains(&"test-codeunit-onrun-second-run")
}

/// `test` passes, and only because of what the second run of OnRun did.
#[track_caller]
fn passes_by_second_run(o: &[Row], test: &str) {
    assert_eq!(outcome(o, test), &Outcome::Pass, "{o:?}");
    assert!(second_run(o, test), "{o:?}");
}

/// `test` passes, and its result does not rest on a second run of OnRun.
#[track_caller]
fn passes_by_one_run(o: &[Row], test: &str) {
    assert_eq!(outcome(o, test), &Outcome::Pass, "{o:?}");
    assert!(!second_run(o, test), "{o:?}");
}

/// The cell "toggle, K set by an earlier codeunit's OnRun": the first run deletes the key, the second sets it.
#[test]
fn a_toggle_of_an_earlier_key_runs_twice_on_130450() {
    let o = run(true, "", TOGGLE, &expect("K", "v"));
    passes_by_second_run(&o, "WriterReads");
    let o = run(true, "", TOGGLE, &expect("K", "absent"));
    assert!(matches!(writer(&o), Outcome::Fail(_)), "{o:?}");
    // Without an earlier codeunit: one run, as before (runner issue 12196).
    let o = run(false, "", TOGGLE, &expect("K", "v"));
    passes_by_one_run(&o, "WriterReads");
}

#[test]
fn a_later_codeunit_finds_what_one_run_did() {
    let o = run(true, "", TOGGLE, "");
    // The writer's empty test passes with one run and with two.
    passes_by_one_run(&o, "WriterReads");
    passes_by_one_run(&o, "LaterReads");
}

#[test]
fn a_key_derived_from_an_earlier_one_runs_on_130450() {
    let on_run = r#"IsolatedStorage.Get('K', DataScope::Module, V);
        IsolatedStorage.Set('X', V, DataScope::Module);"#;
    let o = run(true, "", on_run, &expect("X", "v"));
    assert_eq!(writer(&o), &Outcome::Pass, "{o:?}");
}

/// The cells "'first'/'second'" and the same with a Commit at the end of OnRun.
#[test]
fn a_write_of_an_earlier_key_without_a_read_is_the_second_one_on_130450() {
    for on_run in [BY_ROW, &format!("{BY_ROW} Commit();")] {
        let test = reads(&expect("J", "second"));
        let o = run_later(true, RUN, on_run, &test, &expect("J", "first"));
        passes_by_second_run(&o, "WriterReads");
        passes_by_one_run(&o, "LaterReads");
    }
    let o = run(false, "", BY_ROW, &expect("J", "first"));
    passes_by_one_run(&o, "WriterReads");
}

#[test]
fn the_hub_runs_on_run_once_and_the_key_stays_followed() {
    let o = run(true, HUB, TOGGLE, &expect("K", "absent"));
    passes_by_one_run(&o, "WriterReads");
    let o = run(true, HUB, BY_ROW, &expect("J", "first"));
    passes_by_one_run(&o, "WriterReads");
}

/// OnRun changes no key an earlier codeunit set, and the second run would still give the test another value than our one
/// run: neighbor row "OK W Run Alone" (tests/neighbors/bump-disabled-onrun-writer-alone), measured on BC 28.5 and 29.0.
#[test]
fn a_change_of_another_key_runs_on_130450_after_an_earlier_change() {
    let on_run = "IsolatedStorage.Set('Y', 'y', DataScope::Module);";
    let o = run(true, "", on_run, &expect("K", "v"));
    assert_eq!(writer(&o), &Outcome::Pass, "{o:?}");
    let o = run(false, "", on_run, &expect("Y", "y"));
    assert_eq!(writer(&o), &Outcome::Pass, "{o:?}");
}

/// OnRun looks for a key that no earlier codeunit changed: the second run finds what the first one set.
#[test]
fn a_toggle_of_a_new_key_runs_twice_after_an_earlier_change() {
    let on_run = TOGGLE.replace("'K'", "'Z'");
    let o = run(true, "", &on_run, &expect("Z", "absent"));
    passes_by_second_run(&o, "WriterReads");
}

/// Runner 130450 runs a codeunit with handler functions, also one with TestPermissions = Disabled.
#[test]
fn a_writer_with_handlers_runs_twice() {
    let read = expect("K", "v");
    let handled = format!(
        "[Test] [HandlerFunctions('Msg')] procedure WriterReads() var V: Text; begin Message('m'); {read} end;\n    \
         [MessageHandler] procedure Msg(M: Text[1024]) begin end;"
    );
    let o = run_writer(true, &format!("{HUB}\n    {RUN}"), TOGGLE, &handled);
    passes_by_second_run(&o, "WriterReads");
}

/// The default order runs the chain first and the other codeunits after it (`corpus.rs`): the same answers.
#[test]
fn the_default_order_runs_on_run_twice_too() {
    let new_key = TOGGLE.replace("'K'", "'Z'");
    for (on_run, test) in [(TOGGLE, expect("K", "v")), (&new_key, expect("Z", "absent"))] {
        let o = Case {
            on_run,
            members: &reads(&test),
            strict_order: false,
            ..Default::default()
        }
        .run();
        passes_by_second_run(&o, "WriterReads");
    }
    let o = Case {
        on_run: BY_ROW,
        members: &reads(""),
        later: &expect("J", "first"),
        strict_order: false,
        ..Default::default()
    }
    .run();
    passes_by_one_run(&o, "WriterReads");
    passes_by_one_run(&o, "LaterReads");
}

/// A test is told again when its codeunit runs again, and the last time is the one reported: for the second run of OnRun
/// as for the run again of a codeunit that read what an earlier one left (`corpus.rs`, default order).
#[test]
fn a_second_run_tells_its_tests_again() {
    let told = |case: Case| -> Vec<bool> {
        let told = case.told().into_iter().filter(|(t, _)| t == "WriterReads");
        told.map(|(_, o)| o == Outcome::Pass).collect()
    };
    let second = Case {
        on_run: TOGGLE,
        members: &reads(&expect("K", "v")),
        ..Default::default()
    };
    assert_eq!(told(second), [false, true]);
    // On the hub: OnRun runs once per run.
    let again = Case {
        properties: HUB,
        members: &reads(&expect("K", "v")),
        strict_order: false,
        ..Default::default()
    };
    assert_eq!(told(again), [false, true]);
}

/// BcContainerHelper runs OnRun in a pass of its own: main's answer.
#[test]
fn another_driver_keeps_mains_answer() {
    let o = Case {
        on_run: TOGGLE,
        members: &reads(&expect("K", "v")),
        driver: TestDriver::BcContainerHelper,
        ..Default::default()
    }
    .run();
    assert!(matches!(writer(&o), Outcome::NotRun(_)), "{o:?}");
}

/// Main names only the key the earlier codeunit changed: a test that reads no such key runs.
#[test]
fn a_writer_whose_run_reads_no_earlier_key_runs_on_130450() {
    let on_run = "IsolatedStorage.Set('Y', 'y', DataScope::Module);";
    for test in ["", &expect("U", "absent")] {
        let o = run(true, "", on_run, test);
        passes_by_one_run(&o, "WriterReads");
    }
}

/// The first run of OnRun reads the earlier key and changes none.
#[test]
fn an_on_run_that_only_reads_an_earlier_key_runs_on_130450() {
    let insert = "begin Row.K := 'R'; Row.Insert(); end";
    let on_run = format!("if IsolatedStorage.Contains('K', DataScope::Module) then if not Row.Get('R') then {insert};");
    let o = run(true, "", &on_run, &expect("K", "v"));
    assert_eq!(writer(&o), &Outcome::Pass, "{o:?}");
    passes_by_one_run(&o, "LaterReads");
    // Only the second run deletes it, and only the writer's own test finds that.
    let on_run = format!("if not Row.Get('R') then {insert} else IsolatedStorage.Delete('K', DataScope::Module);");
    let test = reads(&expect("K", "absent"));
    let o = run_later(true, RUN, &on_run, &test, &expect("K", "v"));
    passes_by_second_run(&o, "WriterReads");
    passes_by_one_run(&o, "LaterReads");
}

/// The cell "count of a SingleInstance codeunit": the second run counts from the start, it is another session.
#[test]
fn a_single_instance_counts_from_the_start_in_the_second_run() {
    let members = format!(
        "{} local procedure Counted(): Text var C: Codeunit \"OS Count\"; begin exit(C.Next()); end;",
        reads(&expect("J", "1"))
    );
    let o = Case {
        on_run: "IsolatedStorage.Set('J', Counted(), DataScope::Module);",
        members: &members,
        later: &expect("J", "1"),
        objects: "codeunit 50904 \"OS Count\" { SingleInstance = true; var N: Integer; \
                  procedure Next(): Text begin N += 1; exit(Format(N)); end; }",
        ..Default::default()
    }
    .run();
    assert_eq!(writer(&o), &Outcome::Pass, "{o:?}");
    assert_eq!(outcome(&o, "LaterReads"), &Outcome::Pass, "{o:?}");
}

/// What BC does when the second run raises is not measured: main's answer, for the writer and for a later codeunit.
#[test]
fn an_on_run_that_raises_only_in_the_second_run_keeps_mains_answer() {
    let on_run = "if Row.Get('R') then Error('again'); Row.K := 'R'; Row.Insert(); \
                  IsolatedStorage.Set('J', 'first', DataScope::Module);";
    let test = reads(&expect("J", "first"));
    let o = run_later(true, RUN, on_run, &test, &expect("J", "first"));
    assert!(not_run(&o), "{o:?}");
    assert!(later_not_run(&o), "{o:?}");
}

/// A test before the first one that main does not run keeps the result of the first run.
#[test]
fn a_test_before_the_one_that_reads_keeps_its_first_result() {
    let members = format!(
        "[Test] procedure Quiet() begin end;\n    {}\n    [Test] procedure After() begin end;",
        reads(&expect("J", "second"))
    );
    let on_run = "if Row.Get('R') then IsolatedStorage.Set('J', 'second', DataScope::Module) \
                  else begin Row.K := 'R'; Row.Insert(); end;";
    let o = run_later(true, RUN, on_run, &members, "");
    passes_by_one_run(&o, "Quiet");
    passes_by_second_run(&o, "WriterReads");
    // It passes in both runs.
    passes_by_one_run(&o, "After");
}

/// A test of the writer that failed changes nothing about what a later codeunit finds of its OnRun (the standalone runs
/// on BC 28.5 and 29.0 had failing writer tests and gave the same later values).
#[test]
fn a_failed_test_does_not_hide_what_on_run_did() {
    for setup in [true, false] {
        let test = reads("Error('stop');");
        let o = run_later(setup, RUN, BY_ROW, &test, &expect("J", "first"));
        assert!(matches!(writer(&o), Outcome::Fail(_)), "{o:?}");
        passes_by_one_run(&o, "LaterReads");
    }
}

/// What a stopped test had not run yet can set a key, and that key is not there on runner 130450 (corpus PR 2941,
/// OnRunIsoSeqCarry.al:27): a later codeunit runs, and every isolated storage call of it is flagged. One on runner 130450
/// that reads such a key gets its second run.
#[test]
fn a_key_a_stopped_test_could_set_is_not_there_later() {
    let toggle = TOGGLE.replace("'K'", "'X'");
    let twice = format!(
        "codeunit 50905 \"OS Toggles\" {{ Subtype = Test; {RUN} trigger OnRun() begin {toggle} end; \
         [Test] procedure Toggled() var V: Text; begin {} end; }}",
        expect("X", "absent")
    );
    let o = Case {
        setup: false,
        on_run: BY_ROW,
        members: &reads("Error('stop'); IsolatedStorage.Set('X', 'x', DataScope::Module);"),
        later: &expect("X", "absent"),
        objects: &twice,
        ..Default::default()
    }
    .run();
    assert!(matches!(writer(&o), Outcome::Fail(_)), "{o:?}");
    passes_by_one_run(&o, "LaterReads");
    let ids = &row(&o, "LaterReads").2;
    assert!(ids.contains(&"disabled-test-isolated-key-next-codeunit"), "{o:?}");
    passes_by_second_run(&o, "Toggled");
}

/// What a test writes after an OnRun that BC runs twice can come from the second run, and a key a test sets is not there
/// on runner 130450 (corpus PR 2941, OnRunIsoSeqCarry.al:27): it is not followed. OnRun's own key is. A row that a test
/// writes has main's answer: a later codeunit reads it.
#[test]
fn what_a_test_leaves_after_an_on_run_on_130450() {
    let test = |body: &str| reads(&format!("{GET_J} {body}"));
    let set_x = test("IsolatedStorage.Set('X', V, DataScope::Module);");
    for setup in [true, false] {
        // The cell "sets a key, passes": BC 28.5 and 29.0 find no key.
        let o = run_later(setup, RUN, BY_ROW, &set_x, &expect("X", "absent"));
        assert_eq!(outcome(&o, "LaterReads"), &Outcome::Pass, "{o:?}");
        let o = run_later(setup, RUN, BY_ROW, &set_x, &expect("J", "first"));
        assert_eq!(outcome(&o, "LaterReads"), &Outcome::Pass, "{o:?}");
        let fill = test("Copy.K := CopyStr(V, 1, 20); Copy.Insert();");
        let o = run_later(setup, RUN, BY_ROW, &fill, "Copy.Get('first');");
        assert_eq!(outcome(&o, "LaterReads"), &Outcome::Pass, "{o:?}");
        // On the hub a later codeunit also finds what the test set.
        let o = run_later(setup, &format!("{HUB} {RUN}"), BY_ROW, &set_x, &expect("X", "first"));
        assert_eq!(outcome(&o, "LaterReads"), &Outcome::Pass, "{o:?}");
    }
}

/// The writer's test finds the value of the first run of OnRun and BC's test that of the second (runner issue 12196): a row
/// it writes from that value is not BC's. A later codeunit that reads isolated storage and the row has main's answer.
#[test]
fn a_row_a_test_wrote_from_a_key_of_on_run_is_not_served() {
    let later = format!("{} Copy.Get('first');", expect("J", "first"));
    let fill = reads(&format!("{GET_J} Copy.K := CopyStr(V, 1, 20); if Copy.Insert() then;"));
    let o = run_later(false, RUN, BY_ROW, &fill, &later);
    assert!(later_not_run(&o), "{o:?}");
    // The control: the test reads no key.
    let fill = reads("Copy.K := 'first'; if Copy.Insert() then;");
    let o = run_later(false, RUN, BY_ROW, &fill, &later);
    passes_by_one_run(&o, "LaterReads");
}

/// A test that ran to its end before the first stopped one did on the hub what it did here. On 130450 it can have taken
/// the other branch: its writes count as not known too.
#[test]
fn a_test_before_the_stopped_one_is_not_known_on_130450() {
    let members = format!(
        "[Test] procedure WriterReads() var V: Text; Copy: Record \"OS Copy\"; \
         begin {GET_J} if V = 'second' then Copy.Insert(); end;\n    \
         [Test] procedure Stops() begin Error('stop'); end;"
    );
    let later = "if not Copy.IsEmpty() then Error('row');";
    let o = run_later(false, RUN, BY_ROW, &members, later);
    assert!(later_not_run(&o), "{o:?}");
    let o = run_later(false, &format!("{HUB} {RUN}"), BY_ROW, &members, later);
    assert_eq!(outcome(&o, "LaterReads"), &Outcome::Pass, "{o:?}");
}

/// One cell of the table measured on BC 28.5 and 29.0 (tests/neighbors/bump-disabled-onrun-failed-writer): on runner 130450
/// the writer's OnRun sets 'ON', its test does `body` and then passes or fails, and a later codeunit finds `key` as `want`,
/// what it was after OnRun. That result is flagged.
#[track_caller]
fn cell(body: &str, passes: bool, key: &str, want: &str) {
    let end = if passes { "" } else { "Error('fails on purpose');" };
    let on_run = "IsolatedStorage.Set('ON', 'onrun', DataScope::Module);";
    let test = reads(&format!("{body} {end}"));
    let o = run_later(true, RUN, on_run, &test, &expect(key, want));
    assert_eq!(writer(&o) == &Outcome::Pass, passes, "{o:?}");
    passes_by_one_run(&o, "LaterReads");
    let ids = &row(&o, "LaterReads").2;
    assert!(ids.contains(&"disabled-test-isolated-key-next-codeunit"), "{o:?}");
}

const SET_BODY: &str = "IsolatedStorage.Set('BODY', 'test', DataScope::Module);";
const DELETE_ON: &str = "IsolatedStorage.Delete('ON', DataScope::Module);";

#[test]
fn cell_a_test_sets_a_key_and_passes() {
    cell(SET_BODY, true, "BODY", "absent");
}

#[test]
fn cell_a_test_sets_a_key_and_fails() {
    cell(SET_BODY, false, "BODY", "absent");
}

#[test]
fn cell_a_test_sets_a_key_commits_and_fails() {
    cell(&format!("{SET_BODY} Commit();"), false, "BODY", "absent");
}

#[test]
fn cell_a_test_deletes_a_key_of_on_run_and_passes() {
    cell(DELETE_ON, true, "ON", "onrun");
}

#[test]
fn cell_a_test_deletes_a_key_of_on_run_and_fails() {
    cell(DELETE_ON, false, "ON", "onrun");
}

#[test]
fn cell_a_test_deletes_a_key_of_on_run_commits_and_fails() {
    cell(&format!("{DELETE_ON} Commit();"), false, "ON", "onrun");
}

#[test]
fn cell_a_test_changes_a_key_of_an_earlier_codeunit_and_fails() {
    cell("IsolatedStorage.Delete('K', DataScope::Module);", false, "K", "v");
    cell("IsolatedStorage.Set('K', 'test', DataScope::Module);", false, "K", "v");
}

/// A later codeunit on runner 130450 that looks at a key a test of the writer changed gets its second run too.
#[test]
fn a_toggle_of_a_key_a_test_changed_runs_twice() {
    for (on_run, body, key, want) in [
        ("", SET_BODY, "BODY", "absent"),
        (
            "IsolatedStorage.Set('ON', 'v', DataScope::Module);",
            DELETE_ON,
            "ON",
            "v",
        ),
    ] {
        let toggle = TOGGLE.replace("'K'", &format!("'{key}'"));
        let toggles = format!(
            "codeunit 50905 \"OS Toggles\" {{ Subtype = Test; {RUN} trigger OnRun() begin {toggle} end; \
             [Test] procedure Toggled() var V: Text; begin {} end; }}",
            expect(key, want)
        );
        let o = Case {
            setup: false,
            on_run,
            members: &reads(body),
            objects: &toggles,
            ..Default::default()
        }
        .run();
        passes_by_second_run(&o, "Toggled");
    }
}

/// The rule of the cells also holds when al-runner refuses a test of the writer and runs another one after it: BC rolls
/// back every change that a test makes to isolated storage, so what the refused test would have done is not left.
#[test]
fn a_refused_test_before_another_one_leaves_what_on_run_did() {
    let members = format!(
        "[Test] procedure Refused() begin {SET_BODY} Sleep(-1); end;\n    {}",
        reads("")
    );
    let o = Case {
        setup: true,
        on_run: "IsolatedStorage.Set('ON', 'onrun', DataScope::Module);",
        members: &members,
        later: &format!("{} {}", expect("BODY", "absent"), expect("ON", "onrun")),
        ..Default::default()
    }
    .run();
    assert!(matches!(outcome(&o, "Refused"), Outcome::NotRun(_)), "{o:?}");
    assert_eq!(writer(&o), &Outcome::Pass, "{o:?}");
    passes_by_one_run(&o, "LaterReads");
    let ids = &row(&o, "LaterReads").2;
    assert!(ids.contains(&"disabled-test-isolated-key-next-codeunit"), "{o:?}");
}

/// Corpus codeunit 74673 "LT DO Cell B": its first test only inserts a row and passes, the next one reads what BC's second
/// OnRun did and fails here, as on main (runner issue 12196): neither names a key an earlier codeunit changed.
#[test]
fn a_test_that_only_inserts_a_row_runs_beside_one_that_fails() {
    let members = format!(
        "[Test] procedure Marks() var Copy: Record \"OS Copy\"; begin Copy.Insert(); end;\n    {}",
        reads(&expect("Y", "second"))
    );
    let o = run_writer(true, RUN, "IsolatedStorage.Set('Y', 'y', DataScope::Module);", &members);
    assert_eq!(outcome(&o, "Marks"), &Outcome::Pass, "{o:?}");
    assert!(matches!(writer(&o), Outcome::Fail(_)), "{o:?}");
}

/// A data source for the writer's data-driven procedure [`DATA`]: `list` runs in ListTestCases, `get` in GetTestCase.
fn source(list: &str, get: &str) -> String {
    format!(
        r#"
interface ITestContext {{ }}
interface ITestDataSource
{{
    procedure ListTestCases(DataSetIdentifier: Text; context: DataSourceContext): List of [Text];
    procedure GetTestCase(DataSetIdentifier: Text; TestCaseIndex: Integer; TestCaseIdentifier: Text; context: DataSourceContext): Interface ITestContext;
}}
codeunit 50906 "OS Case" implements ITestContext {{ }}
codeunit 50907 "OS Source" implements ITestDataSource
{{
    procedure ListTestCases(DataSetIdentifier: Text; context: DataSourceContext): List of [Text]
    var Cases: List of [Text]; V: Text;
    begin {list} Cases.Add('one'); exit(Cases); end;

    procedure GetTestCase(DataSetIdentifier: Text; TestCaseIndex: Integer; TestCaseIdentifier: Text; context: DataSourceContext): Interface ITestContext
    var TestCase: Codeunit "OS Case"; V: Text;
    begin {get} exit(TestCase); end;
}}
"#
    )
}

const DATA: &str = "[TestDataSource(50907, 'Set')] procedure Rows(Context: Interface ITestContext) begin end;";
const SETS_ON: &str = "IsolatedStorage.Set('ON', 'onrun', DataScope::Module);";

/// A data source's change after OnRun is no test's change, and whether BC rolls it back is not measured: main's answer.
#[test]
fn a_key_a_data_source_changes_keeps_mains_answer() {
    let set = "IsolatedStorage.Set('L', 'l', DataScope::Module);";
    for (list, get, later) in [
        (set, "", expect("L", "absent")),
        ("IsolatedStorage.Delete('K', DataScope::Module);", "", expect("K", "v")),
        ("", set, expect("L", "absent")),
    ] {
        let objects = source(list, get);
        let o = Case {
            on_run: SETS_ON,
            members: DATA,
            later: &later,
            objects: &objects,
            ..Default::default()
        }
        .run();
        assert_eq!(outcome(&o, "Rows[one]"), &Outcome::Pass, "{o:?}");
        assert!(later_not_run(&o), "{list}{get}: {o:?}");
    }
    // A key of OnRun that the source deletes is again as the codeunit started: main names it as unchanged and the later
    // codeunit finds it absent, not flagged.
    let objects = source(DELETE_ON, "");
    let o = Case {
        on_run: SETS_ON,
        members: DATA,
        later: &expect("ON", "absent"),
        objects: &objects,
        ..Default::default()
    }
    .run();
    assert_eq!(outcome(&o, "LaterReads"), &Outcome::Pass, "{o:?}");
    assert!(row(&o, "LaterReads").2.is_empty(), "{o:?}");
    // The control: a source that changes no key.
    let objects = source("", "");
    let o = Case {
        on_run: SETS_ON,
        members: DATA,
        later: &expect("ON", "onrun"),
        objects: &objects,
        ..Default::default()
    }
    .run();
    passes_by_one_run(&o, "LaterReads");
}

/// A data source's set is no test's set, also for a writer on the TestRunnerHub whose keys are followed one by one, with or
/// without OnRun: main's answer.
#[test]
fn a_key_get_test_case_sets_on_the_hub_is_not_followed() {
    let properties = format!("{HUB}\n    {RUN}");
    let objects = source("", "IsolatedStorage.Set('G', 'g', DataScope::Module);");
    for on_run in [SETS_ON, ""] {
        let o = Case {
            properties: &properties,
            on_run,
            members: DATA,
            later: &expect("G", "g"),
            objects: &objects,
            ..Default::default()
        }
        .run();
        assert_eq!(outcome(&o, "Rows[one]"), &Outcome::Pass, "{o:?}");
        assert!(later_not_run(&o), "{on_run}: {o:?}");
    }
}

/// An OnRun without Disabled that takes its branch by an earlier codeunit's key: the next codeunit finds the key of the branch
/// it took, and neither the key of the other branch nor a key nobody named (local BC, the 28 series, minor 5: the same
/// app, cell "PW Branches Reader"). What a later codeunit finds rests on the assumption; a test without a call does not.
#[test]
fn what_a_later_codeunit_finds_after_such_an_on_run_is_flagged() {
    let on_run = r#"if IsolatedStorage.Contains('K', DataScope::Module) then
            IsolatedStorage.Set('L', 'x', DataScope::Module)
        else
            IsolatedStorage.Set('M', 'x', DataScope::Module);"#;
    // The reader declares no isolation either: our run puts the codeunits under Disabled ("OS Reads Later") before the others.
    let run_plain = |on_run: &str, body: &str| {
        let objects = format!(
            "codeunit 50904 \"OS Reads Plain\" {{ Subtype = Test;
                [Test] procedure PlainReads() var V: Text; begin {body} end; }}"
        );
        Case {
            properties: "",
            on_run,
            members: &reads(""),
            objects: &objects,
            ..Default::default()
        }
        .run()
    };
    for (key, want) in [("L", "x"), ("M", "absent"), ("N", "absent")] {
        passes_by_second_run(&run_plain(on_run, &expect(key, want)), "PlainReads");
    }
    passes_by_one_run(&run_plain(on_run, ""), "PlainReads");
    // An OnRun that names no key an earlier codeunit changed leaves its reader as it was.
    let own = "IsolatedStorage.Set('L', 'x', DataScope::Module);";
    passes_by_one_run(&run_plain(own, &expect("N", "absent")), "PlainReads");
}

/// BC runs OnRun twice whatever isolation the codeunit declares: the toggle of a key that an earlier codeunit set leaves
/// it there for the test (local BC, the 28 series, minor 5: a standalone probe app, its cell "PW Toggles").
#[test]
fn a_writer_without_disabled_isolation_runs_on_run_twice() {
    for strict_order in [true, false] {
        let o = Case {
            properties: "",
            on_run: TOGGLE,
            members: &reads(&expect("K", "v")),
            strict_order,
            ..Default::default()
        }
        .run();
        passes_by_second_run(&o, "WriterReads");
    }
}

/// A codeunit that names only a key and a sequence of its own, after a change of isolated storage: its tests find what the
/// second OnRun did (same app, cell "PW Cell B": the OnRun sees its key and takes number 2, the test takes 3). It hides no
/// sequence an earlier codeunit left, and the next codeunit counts both runs and the test: it takes 4.
#[test]
fn a_codeunit_that_names_only_its_own_key_hides_no_other_sequence() {
    let on_run = "if not IsolatedStorage.Contains('Z', DataScope::Module) then begin
            IsolatedStorage.Set('Z', 'z', DataScope::Module);
            NumberSequence.Insert('OWN', 1, 1);
        end;
        NumberSequence.Next('OWN');";
    // The codeunits that declare Disabled run first, so these two declare nothing, as in the cell.
    let objects = "codeunit 50899 \"OS Inserts\" { Subtype = Test;
        trigger OnRun() begin NumberSequence.Insert('EARLIER', 5, 1); end;
        [Test] procedure Inserts() begin end; }
    codeunit 50904 \"OS Reads Numbers\" { Subtype = Test;
        [Test] procedure Earlier() begin if NumberSequence.Next('EARLIER') <> 5 then Error('earlier'); end;
        [Test] procedure Own() begin if NumberSequence.Next('OWN') <> 4 then Error('own'); end; }";
    let o = Case {
        properties: "",
        on_run,
        members: &reads("if NumberSequence.Next('OWN') <> 3 then Error('own');"),
        objects,
        ..Default::default()
    }
    .run();
    passes_by_second_run(&o, "WriterReads");
    passes_by_one_run(&o, "Earlier");
    passes_by_second_run(&o, "Own");
}

/// A number sequence that only the second OnRun creates is there for the codeunit's own tests and gone for the later
/// codeunits (probe app C12189S, the 28 series, minor 5: 'OSHELD-' of the codeunits E and F, read by G).
#[test]
fn a_sequence_only_the_second_run_creates_is_gone_for_later_codeunits() {
    let on_run = format!(
        "{TOGGLE} if Row.Get('R') then NumberSequence.Insert('SECOND') else begin Row.K := 'R'; Row.Insert(); end;"
    );
    let objects = "codeunit 50904 \"OS Reads Numbers\" { Subtype = Test;
        [Test] procedure Gone() begin if NumberSequence.Exists('SECOND') then Error('there'); end; }";
    for properties in ["", RUN] {
        let o = Case {
            properties,
            on_run: &on_run,
            members: &reads("if not NumberSequence.Exists('SECOND') then Error('gone');"),
            objects,
            ..Default::default()
        }
        .run();
        passes_by_second_run(&o, "WriterReads");
        // After a codeunit that declares Disabled the change is not followed: main's answer.
        if properties == RUN {
            assert!(matches!(outcome(&o, "Gone"), Outcome::NotRun(_)), "{o:?}");
        } else {
            passes_by_one_run(&o, "Gone");
        }
    }
}

/// A test read a key of OnRun and left a number sequence: main's answer for the later codeunit (runner issue 12196).
#[test]
fn a_sequence_a_test_left_after_reading_a_key_of_on_run_is_not_served() {
    let draws = reads(&format!("{GET_J} NumberSequence.Insert('OSSEQ');"));
    let o = run_later(false, RUN, BY_ROW, &draws, &expect("J", "first"));
    assert!(later_not_run(&o), "{o:?}");
    // The control: the test reads no key.
    let draws = reads("NumberSequence.Insert('OSSEQ');");
    let o = run_later(false, RUN, BY_ROW, &draws, &expect("J", "first"));
    passes_by_one_run(&o, "LaterReads");
}

/// A data source's read of a key of OnRun counts as a test's: with a row a test left, main's answer.
#[test]
fn a_data_source_that_reads_a_key_of_on_run_counts_as_a_test_that_reads_it() {
    let members = format!("{} {DATA}", reads("Copy.K := 'x'; if Copy.Insert() then;"));
    for (list, served) in [(GET_J, false), ("", true)] {
        let objects = source(list, "");
        let o = Case {
            setup: false,
            on_run: BY_ROW,
            members: &members,
            later: &expect("J", "first"),
            objects: &objects,
            ..Default::default()
        }
        .run();
        assert_eq!(!later_not_run(&o), served, "{list}: {o:?}");
    }
}

/// A codeunit before the others leaves a single instance ("OS State"): its test adds 'A'; `early`: its OnRun. The writer's
/// OnRun toggles `K`, inserts a row with what the single instance holds and adds 'O'; its test wants `view` and the rows.
fn after_a_single_instance(early: &str, view: &str) -> Vec<Row> {
    let members = format!(
        "[Test] procedure WriterReads() var S: Codeunit \"OS State\"; Row: Record \"OS Row\"; begin \
         if S.View() <> '{view}' then Error('view %1', S.View()); S.Add('W'); Row.Get('V'); Row.Get('VA'); \
         if not IsolatedStorage.Contains('K', DataScope::Module) then Error('K'); end;"
    );
    let objects = format!(
        r#"
codeunit 50899 "OS Leaves"
{{
    Subtype = Test;
    {early}
    [Test] procedure Leaves() var S: Codeunit "OS State"; begin S.Add('A'); end;
}}
codeunit 50904 "OS State"
{{
    SingleInstance = true;
    var Seen: Text;
    procedure Add(T: Text) begin Seen += T; end;
    procedure View(): Text begin exit(Seen); end;
}}
codeunit 50905 "OS Notes"
{{
    trigger OnRun() var S: Codeunit "OS State"; Row: Record "OS Row"; begin
        Row.K := CopyStr('V' + S.View(), 1, 20); Row.Insert(); S.Add('O');
    end;
}}
codeunit 50906 "OS Finds"
{{
    Subtype = Test;
    [Test] procedure Finds() var S: Codeunit "OS State"; begin if S.View() <> 'AOW' then Error('finds %1', S.View()); end;
}}"#
    );
    let on_run = format!("{TOGGLE} Codeunit.Run(50905);");
    Case {
        properties: "",
        on_run: &on_run,
        members: &members,
        objects: &objects,
        ..Default::default()
    }
    .run()
}

/// The cells "B None" of the probe app C12189S (28.5): the first OnRun finds nothing of what the tests of an earlier codeunit
/// wrote in a single instance, the second finds it, and the tests and later codeunits find what the second left.
#[test]
fn the_second_run_finds_the_single_instance_an_earlier_codeunit_left() {
    let o = after_a_single_instance("", "AO");
    passes_by_second_run(&o, "WriterReads");
    passes_by_one_run(&o, "Finds");
}

/// The test of a codeunit without OnRun leaves a manual binding. BC's second run hears it (corpus-pr2941:"LT IRR Held Writer E"),
/// so the test before the one that reads `K` fails as on main: it must not keep a pass from the instances of the listing
/// session, where nothing is bound, also when the second OnRun raises.
#[test]
fn a_binding_left_by_a_codeunit_without_on_run_is_heard_before_the_first_refused_test() {
    let objects = r#"
codeunit 50899 "OS Leaves"
{
    Subtype = Test;
    [Test] procedure Leaves() var S: Codeunit "OS State"; begin S.Bind(); end;
}
codeunit 50904 "OS State"
{
    SingleInstance = true;
    procedure Bind() begin BindSubscription(Listener); end;
    var Listener: Codeunit "OS Listener";
}
codeunit 50905 "OS Raises"
{
    procedure Ask() var Heard: Boolean; begin OnAsk(Heard); if Heard then Error('heard'); end;
    [IntegrationEvent(false, false)] local procedure OnAsk(var Heard: Boolean) begin end;
}
codeunit 50906 "OS Listener"
{
    EventSubscriberInstance = Manual;
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"OS Raises", 'OnAsk', '', false, false)]
    local procedure Hear(var Heard: Boolean) begin Heard := true; end;
}"#;
    let reads = reads("if IsolatedStorage.Contains('K', DataScope::Module) then;");
    let members = format!("[Test] procedure Quiet() var R: Codeunit \"OS Raises\"; begin R.Ask(); end;\n    {reads}");
    for on_run in [
        "if Row.Get('R') then Error('again'); Row.K := 'R'; Row.Insert();",
        "if Row.Get('R') then exit; Row.K := 'R'; Row.Insert();",
    ] {
        let o = Case {
            properties: "",
            on_run,
            members: &members,
            objects,
            ..Default::default()
        }
        .run();
        assert!(matches!(outcome(&o, "Quiet"), Outcome::Fail(_)), "{on_run}: {o:?}");
        assert!(not_run(&o), "{on_run}: {o:?}");
    }
}

/// An earlier codeunit left a single instance, and nothing is bound. The second run answers for the first test, but not when
/// another test comes before the one that needs it: then main's answer, one run from the single instances of the test run.
#[test]
fn a_test_before_the_first_refused_one_keeps_mains_answer_after_a_single_instance() {
    let objects = r#"
codeunit 50899 "OS Leaves"
{
    Subtype = Test;
    [Test] procedure Leaves() var S: Codeunit "OS State"; begin S.Add('A'); end;
}
codeunit 50904 "OS State"
{
    SingleInstance = true;
    var Seen: Text;
    procedure Add(T: Text) begin Seen += T; end;
}
codeunit 50905 "OS Notes"
{
    trigger OnRun() var S: Codeunit "OS State"; begin S.Add('W'); end;
}"#;
    // It uses the instance after it read the key: a use before that gives main's answer for another reason.
    let reads = reads(&format!("{} Codeunit.Run(50905);", expect("J", "second")));
    let after_quiet = format!("[Test] procedure Quiet() begin end;\n    {reads}");
    let run = |members: &str| {
        Case {
            properties: "",
            // The first run names no key, so only the test that reads `J` needs the second.
            on_run: "if Row.Get('R') then IsolatedStorage.Set('J', 'second', DataScope::Module) \
                     else begin Row.K := 'R'; Row.Insert(); end;",
            members,
            objects,
            ..Default::default()
        }
        .run()
    };
    passes_by_second_run(&run(&reads), "WriterReads");
    let o = run(&after_quiet);
    passes_by_one_run(&o, "Quiet");
    assert!(not_run(&o), "{o:?}");
}

/// BC's first OnRun finds what the first OnRun of the earlier codeunit wrote, which ran here only once: main's answer.
#[test]
fn a_first_run_that_reads_what_an_earlier_on_run_wrote_keeps_mains_answer() {
    let early = "trigger OnRun() var S: Codeunit \"OS State\"; begin S.Add('E'); end;";
    let o = after_a_single_instance(early, "EAO");
    assert!(not_run(&o), "{o:?}");
}

/// The default order gives each codeunit fresh single instances (ADR-070), so a second run would not find what an earlier
/// codeunit left there, which BC's finds (cells "B None" of the probe app C12189S): main's answer when an earlier codeunit
/// can write a global that one of the two runs read, or can bind a subscriber: a binding that a single instance holds stays
/// for BC's second run as well. One that only the codeunit itself writes is no such global.
#[test]
fn the_default_order_keeps_mains_answer_when_a_run_read_a_single_instance_an_earlier_codeunit_writes() {
    for (earlier, view, served) in [
        ("S.Add('A');", "AO", false),
        ("if S.Text() = '' then;", "O", true),
        ("S.Bind();", "O", false),
        ("S.Keep();", "O", false),
    ] {
        let objects = format!(
            r#"
codeunit 50899 "OS Leaves"
{{
    Subtype = Test;
    [Test] procedure Leaves() var S: Codeunit "OS State"; begin {earlier} end;
}}
codeunit 50904 "OS State"
{{
    SingleInstance = true;
    var Seen: Text;
    procedure Add(T: Text) begin Seen += T; end;
    procedure View(): Text begin if Kept.IsEmpty() then exit(Seen); exit(Seen + 'K'); end;
    procedure Bind() begin BindSubscription(Listener); end;
    procedure Keep() begin Kept.Insert(); end;
    procedure Text(): Text begin exit(Seen); end;
    var Listener: Codeunit "OS Listener";
    var Kept: Record "OS Kept" temporary;
}}
table 50907 "OS Kept" {{ fields {{ field(1; K; Integer) {{ }} }} }}
codeunit 50906 "OS Listener" {{ EventSubscriberInstance = Manual; }}
codeunit 50905 "OS Notes" {{ trigger OnRun() var S: Codeunit "OS State"; begin S.Add('O'); end; }}"#
        );
        let members = format!(
            "[Test] procedure WriterReads() var S: Codeunit \"OS State\"; begin \
             if S.View() <> '{view}' then Error('view %1', S.View()); \
             if not IsolatedStorage.Contains('K', DataScope::Module) then Error('K'); end;"
        );
        let on_run = format!("{TOGGLE} Codeunit.Run(50905);");
        let o = Case {
            properties: "",
            on_run: &on_run,
            members: &members,
            objects: &objects,
            strict_order: false,
            ..Default::default()
        }
        .run();
        if served {
            passes_by_second_run(&o, "WriterReads");
        } else {
            assert!(not_run(&o), "{o:?}");
        }
    }
}

/// An earlier test runs a codeunit by an id known only at run time, and that one binds a subscriber: BC's second run finds the
/// binding (probe app `onrun-lazy-binding-cells`, 28.5, "PL After Binding": heard 1), the default order cannot. Main's answer.
#[test]
fn the_default_order_keeps_mains_answer_after_a_codeunit_run_by_a_run_time_id() {
    let objects = r#"
codeunit 50899 "OS Leaves"
{
    Subtype = Test;
    [Test] procedure Leaves() var Id: Integer; begin Id := 50904; Codeunit.Run(Id); end;
}
codeunit 50904 "OS Binder"
{
    SingleInstance = true;
    trigger OnRun() begin BindSubscription(Listener); end;
    var Listener: Codeunit "OS Listener";
}
codeunit 50906 "OS Listener" { EventSubscriberInstance = Manual; }"#;
    let o = Case {
        properties: "",
        on_run: TOGGLE,
        members: "[Test] procedure WriterReads() begin if not IsolatedStorage.Contains('K', DataScope::Module) then Error('K'); end;",
        objects,
        strict_order: false,
        ..Default::default()
    }
    .run();
    assert!(not_run(&o), "{o:?}");
}

/// A single instance looks at isolated storage only when it is first used. With BC's first run, which finds it new, the test
/// names a changed key; with the instance an earlier test left it names none, so one run answers for it as on main (probe
/// app `onrun-lazy-binding-cells`, 28.5, "PL Test Uses Early": view T). No second run, also none that gives the same value.
/// The same when OnRun uses the single instance.
#[test]
fn a_key_read_only_through_a_new_single_instance_needs_no_second_run() {
    let objects = r#"
codeunit 50899 "OS Leaves"
{
    Subtype = Test;
    [Test] procedure Leaves() var S: Codeunit "OS Lazy"; begin S.Prime(); end;
}
codeunit 50904 "OS Lazy"
{
    SingleInstance = true;
    var Told: Text;
    procedure Prime() begin Told := 'T'; end;
    procedure Name(): Text begin exit('lazy'); end;
    procedure View(): Text begin
        if Told = '' then
            if IsolatedStorage.Contains('K', DataScope::Module) then Told := '+' else Told := '-';
        exit(Told);
    end;
}"#;
    for on_run in ["if Lazy.Name() = '' then;", "if Lazy.View() = '' then;"] {
        let o = Case {
            properties: "",
            on_run,
            members: "var Lazy: Codeunit \"OS Lazy\"; \
                      [Test] procedure WriterReads() begin if Lazy.View() <> 'T' then Error('view %1', Lazy.View()); end;",
            objects,
            ..Default::default()
        }
        .run();
        passes_by_one_run(&o, "WriterReads");
    }
}

/// A change made in a session that `StartSession` started is no test's change and no OnRun change: the cells of
/// `disabled-test-isolated-key-next-codeunit` start no session. Main's answer.
#[test]
fn a_key_a_started_session_changes_keeps_mains_answer() {
    const START: &str = "StartSession(Id, Codeunit::\"OS Started\");";
    let hub = format!("{HUB}\n    {RUN}");
    for (change, later) in [
        ("IsolatedStorage.Set('G', 'g', DataScope::Module);", expect("G", "g")),
        ("IsolatedStorage.Delete('K', DataScope::Module);", expect("K", "absent")),
    ] {
        let started = format!("codeunit 50908 \"OS Started\" {{ trigger OnRun() begin {change} end; }}");
        let from_test = format!("[Test] procedure Starts() var Id: Integer; begin {START} end;");
        let on_run = "if StartSession(Sid, Codeunit::\"OS Started\") then;";
        for (properties, on_run, members) in [
            (hub.as_str(), "", from_test.as_str()),
            (hub.as_str(), on_run, "[Test] procedure Starts() begin end;"),
            (RUN, on_run, "[Test] procedure Starts() begin end;"),
        ] {
            let members = format!("var Sid: Integer;\n    {members}");
            let o = Case {
                properties,
                on_run,
                members: &members,
                later: &later,
                objects: &started,
                ..Default::default()
            }
            .run();
            // OnRun names `K` of the earlier codeunit, so its tests take the second run's result, which a change that no
            // test made after the first run turns into main's answer (`served_end`).
            if change.contains("Delete") && !on_run.is_empty() && properties == RUN {
                assert!(
                    matches!(outcome(&o, "Starts"), Outcome::NotRun(_)),
                    "{properties}: {o:?}"
                );
            } else {
                assert_eq!(outcome(&o, "Starts"), &Outcome::Pass, "{change}{on_run}: {o:?}");
            }
            assert!(later_not_run(&o), "{change}{properties}{on_run}: {o:?}");
        }
    }
}
