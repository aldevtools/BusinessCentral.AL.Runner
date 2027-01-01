//! What a compile produces and keeps (`Compiled`), the warm slot (`Warm`), and what a run asks for.
//!
//! What a compile produces and keeps (`Compiled`, `into_apps` for another compile of the same run),
//! the warm slot (`Warm`; the engines a request kept for the next one over the same compile,
//! `KeptEngines`, issue 5856; the install baseline it read is kept per thread by
//! `baseline_cache::read_kept`, and across an edit the install code cannot reach by
//! `baseline_cache::carry`), and what a run asks for. Entry points: `RunOptions`, `Compiled`, `Warm`,
//! `SuiteRun`.
use super::*;
pub use crate::login_start::LoginReplayLimits;

/// How the `OnRun` trigger of a test codeunit shows in the results of a run: what Microsoft's test runner reports, which
/// AL code does not see.
#[derive(Debug, Clone, Copy, Default, PartialEq, Eq)]
pub enum OnRunRows {
    /// No row of its own: an OnRun that raises makes every test of the codeunit not run. The corpus job: the oracle
    /// leaves the runner's `OnRun` row out (`al-test-cli` `oracle::RUNNER_PSEUDO_CASE`).
    #[default]
    PerTest,
    /// Microsoft's Test Runner app (page 130455, runner codeunit 130450, as BcContainerHelper and AL-Go run it) on every
    /// major (ADR-055): no `OnRun` row; a codeunit whose OnRun raises is Skipped and has no rows at all. Measured on BC 29.0
    /// by the reporter of al-runner issue 5859 and on BC 27.5 by corpus writer RL (probe commit c69419f6); flagged with the
    /// assumption `test-codeunit-onrun-rows` until the corpus pins it.
    TestRunner,
}

/// Which test runner runs the test codeunits (ADR-066 decision 5, `al-runner test --test-runner`).
#[derive(Debug, Clone, Copy, Default, PartialEq, Eq)]
pub enum TestRunner {
    /// Al-runner's own runner, which replays the Test Runner app's steps (`runner_reset.rs`). The corpus harness's
    /// runner (ADR-066 decision 6) and `--test-runner builtin`.
    #[default]
    Builtin,
    /// Microsoft's runner codeunit for the isolation: 130450 "Test Runner - Isol. Codeunit" under Codeunit isolation,
    /// 130451 "Test Runner - Isol. Disabled" under Disabled, run as BcContainerHelper runs it; al-runner's own runner
    /// under Function isolation, on the TestRunnerHub, and when the Test Runner app is not loaded. `al-runner`'s default.
    Microsoft,
    /// A runner codeunit of the compiled apps, by id, that reads its tests from "Test Method Line" rows.
    Codeunit(u32),
}

impl TestRunner {
    /// The runner codeunit's id of `--test-runner ID`.
    pub fn codeunit(self) -> Option<u32> {
        match self {
            TestRunner::Codeunit(id) => Some(id),
            _ => None,
        }
    }

    /// The dependency runner codeunits whose triggers the compile must lower (`al_sema::check::Roots::test_runners`).
    pub fn root_ids(self) -> Vec<u32> {
        match self {
            TestRunner::Builtin => Vec::new(),
            TestRunner::Microsoft => vec![MICROSOFT_ISOL_CODEUNIT, MICROSOFT_ISOL_DISABLED],
            TestRunner::Codeunit(id) => vec![id],
        }
    }
}

/// Codeunit 130450 "Test Runner - Isol. Codeunit" of Microsoft's Test Runner app.
pub const MICROSOFT_ISOL_CODEUNIT: u32 = 130_450;
/// Codeunit 130451 "Test Runner - Isol. Disabled".
pub const MICROSOFT_ISOL_DISABLED: u32 = 130_451;

/// Test codeunits that run once more in BC's order over the compile of the run (ADR-066 amendment 12, owner decision
/// of 2026-11-09), and take the outcomes of that run (`CorpusRuntime::adopt_cases`).
#[derive(Debug, Clone, Default)]
pub struct StrictAfter {
    /// As `RunOptions::only` numbers them: (app index, codeunit id).
    pub only: Vec<(usize, u32)>,
    /// (run name, codeunit id) of each, for `CorpusRuntime::adopt_cases`.
    pub listed: BTreeSet<(String, u32)>,
}

/// What a run is asked to do beyond running everything.
#[derive(Debug, Clone, Default)]
pub struct RunOptions {
    /// Codeunits that run again with `strict_order` after the run, over the same compile (no second compile). `None`
    /// or empty `only`: no second run. A run with `strict_order` runs nothing again (`CorpusRuntime::run_then_strict`).
    pub strict_after: Option<StrictAfter>,
    /// The test runner (ADR-066). Default: al-runner's own.
    pub test_runner: TestRunner,
    /// The driver whose behavior the run models (ADR-074, `discovery.rs`): bc-linux by default; a suite may name its
    /// own (`SuiteRun::driver`).
    pub test_driver: super::TestDriver,
    /// Only these test codeunits (app index of the compile, object id) are roots of the compile
    /// and are run. `None`: all of them.
    pub only: Option<Vec<(usize, u32)>>,
    /// Record where tests are refused or fail (`--explain`).
    pub trace: bool,
    /// Rows of a restored company, read when a session first touches a table (ADR-020). `None`:
    /// a run without test data, as every corpus run is.
    pub test_data: Option<al_host::testdata::TestData>,
    /// The BC license of the run (ADR-060): the artifacts' license or `--license FILE`, parsed by the command line.
    /// `None`: no license; License Permission serves only the pinned rows.
    pub license: Option<std::sync::Arc<al_host::license::License>>,
    /// The emit version of the run's build, which the missing-object error names (`crate::emit_version`). Default: none
    /// known, and that error's text is not read.
    pub emit_version: al_vm::emit_version::EmitVersion,
    /// Use the compile cache of the dependency apps (ADR-022). `None`: the demand-driven compile
    /// of every run, which is the reference path.
    pub compile_cache: Option<crate::compile_cache::CompileCache>,
    /// Use the workspace layer of the compile cache too (ADR-022 amendment 2026-11-15), with `compile_cache`.
    /// `None`: off.
    pub workspace_cache: Option<crate::workspace_cache::WorkspaceCacheOptions>,
    /// A test that runs longer than this is stopped and reported as not run. `None`: no limit.
    pub test_time_limit: Option<std::time::Duration>,
    /// Per app (in the order given to the run): a dependency app whose files hold no text yet, and how
    /// to read them (`deps::load_project_with`). The run reads what it needs; a missing entry means
    /// the app has its text.
    pub lazy: Vec<Option<al_sema::LazySource>>,
    /// `al-runner test --isolation`: the isolation of every test codeunit, instead of the runner's property (`None`: the runner's,
    /// else Codeunit).
    pub isolation: Option<TestIsolation>,
    /// Each test codeunit of a suite without a runner runs under its own `RequiredTestIsolation`, as BC's TestRunnerHub
    /// runs a test codeunit that has no handlers: the corpus CI on BC 28 and later. Off: under Codeunit isolation, as
    /// Microsoft's runner 130450 runs every codeunit (the corpus CI on BC 27), whatever the property says
    /// (corpus codeunits/run-onrun/QuCommitIsolation.al:10-16 and 36-39).
    pub required_isolation: bool,
    /// With `required_isolation`, the corpus CI script chooses the hub, not the property alone: a test codeunit goes there
    /// only with TestPermissions = Disabled (`al-test-cli`; ADR-074; the file header of corpus:"LT RQ Codeunit A"). Off,
    /// every codeunit without handlers that sets `RequiredTestIsolation = Function` or `Disabled` goes there
    /// (`al-runner --isolation required`; which route it should copy is al-runner issue 12152).
    pub hub_by_ci_script: bool,
    /// The verification of the rule that skips the install baseline (`observe.rs`, `tools/baseline_rule_check.sh`; also
    /// `AL_CHECK_BASELINE_RULE=1`): the baseline runs, but each test codeunit the rule calls free of it starts on an empty
    /// store.
    pub check_baseline_rule: bool,
    /// Count how often each statement of the workspace's apps runs, per test (`al-runner test --coverage`).
    /// Off, a run pays one branch per statement.
    pub coverage: bool,
    /// A scratch run (`al-runner serve`'s `execute`): the `OnRun` trigger of one codeunit per `SuiteRun`'s app runs
    /// instead of the tests, and the text of its `Message` calls is kept in `TestResult::messages`.
    pub execute: bool,
    /// Capture the values of the locals and the loops of the apps' code, per test (`al-runner serve`, ADR-030). Off,
    /// a run pays nothing for it.
    pub capture: al_vm::CaptureConfig,
    /// Callbacks while the run goes on: a line per test as it finishes, and a flag that stops the run after the
    /// current test (`al-runner serve`).
    pub hooks: crate::events::Hooks,
    /// The day a test codeunit runs on (codeunit id to an instant of that UTC day, Unix milliseconds), instead of the run's:
    /// the corpus oracle recorded values derived from `Today` on the day real BC ran, so the harness gives each codeunit the
    /// time of its suite in the oracle. The clock starts at the time of day of every run ([`RunOptions::codeunit_clock`]).
    pub clock_starts: Option<Arc<std::collections::HashMap<u32, i64>>>,
    /// The clock of the run (`host::RunClock`), when it began before the run phase; `None`: the run phase begins it
    /// (`CorpusRuntime::run_compiled`), so each request of a server begins its own. Set once for the passes of one run
    /// ([`RunOptions::with_run_clock`]).
    pub run_clock: Option<crate::host::RunClock>,
    /// Do not print the `baseline:` detail lines to stderr (`al-runner test` prints them only with `--verbose`). The counts
    /// stay in `Phases::baseline_roots`. Default `false`: print, as the corpus job does.
    pub quiet_baseline: bool,
    /// `al-runner impact-index build` (ADR-043 step 2): note per test what it raised and touched
    /// (`TestResult::impact`), and what the install baseline raised and touched (`CorpusRuntime::impact_baseline`).
    /// The baseline then runs instead of being read from the compile cache. Off, a run pays one branch per raise and
    /// record operation.
    pub impact_trace: bool,
    /// Count, per test, the `Expect` cells of the corpus fixture codeunit 69160 that matched (`TestResult::cells`, report only;
    /// `al-test-cli --cell-report`).
    pub cell_tap: bool,
    /// Called once the compile is done and the install baseline has run, before any test runs: it may narrow the test
    /// codeunits to run (an impact run that selects the codeunits that reach the extension's impact points). The
    /// baseline then runs with the trace on (`NarrowInput::baseline`) instead of being read from the compile cache.
    /// `None`: the selection stays.
    pub narrow: Option<Narrow>,
    /// How the `OnRun` trigger of a test codeunit shows in the results (`al-runner test` picks it by the BC major).
    pub on_run_rows: OnRunRows,
    /// `al-runner test --tdd` (ADR-051): a call in a test app of a procedure that does not exist runs as a stub.
    pub tdd: bool,
    /// `al-runner test --affected` (ADR-050 decision 3): lowering hashes the symbolic form of each workspace object
    /// (`Lowered::object_hashes`, `Roots::object_hashes`), and the compile is never lean, so every workspace object
    /// has its hash.
    pub object_hashes: bool,
    /// `al-runner debug` (ADR-048): called once the compile is done and the install baseline has run, before any test
    /// runs; it returns when the tests may start. The tests then run on one thread, one after the other, with the
    /// debugger of `hooks.debugger`.
    pub debug_ready: Option<DebugReadyHook>,
    /// Run no test when an app under test does not compile (`CorpusRuntime::compile_errors`): the AL compiler would not
    /// publish it (`al-runner test`, al-runner issue 5602). Off, the errors are printed and the run goes on, as the
    /// corpus job does.
    pub stop_on_compile_errors: bool,
    /// `al-runner test --run-selected-only` (issue 5611): of each test codeunit that runs, only these tests run, as
    /// (codeunit id, test name in lower case); the others are left out as BC's test tool leaves out the test methods
    /// that are not enabled. `None`: every test of the codeunit runs.
    pub run_only: Option<Arc<std::collections::BTreeSet<(u32, String)>>>,
    /// `al-runner test --parity` (issue 9744): Microsoft's list of disabled tests. A test it names does not run, in every
    /// entry: BCApps' CI passes the list to BcContainerHelper (BCApps build/scripts/RunTestsInBcContainer.ps1:109), and
    /// Microsoft's Test Runner then sets `Run = false` on the method line (page 130455 `FindAndDisableTestMethod`), which
    /// codeunit "Test Runner - Mgt" skips (`if not TestMethodLineFunction.Run then exit(false)`). `None`: no list.
    pub disabled_tests: Option<Arc<crate::disabled::DisabledTests>>,
    /// `al-runner test --exclude-test` and `--exclude-test-exact` (al-runner issue 9941): a test it holds for does not run,
    /// as BC's test tool skips a test method that is not enabled (`disabled_tests`). `None`: no exclusion.
    pub left_out: Option<LeftOut>,
    /// A dependency codeunit that builds the company's data in the install baseline, after Company-Initialize
    /// (`al-runner test --company-data demotool`, `company_data.rs`). The baseline then always runs, and a codeunit that
    /// does not run to its end leaves every test not run. `None`: the company is what the installs leave.
    pub company_data: Option<crate::company_data::CompanyData>,
    /// Several passes over the same compile and install baseline (a `serve` request with `entries`, issue 5635): each
    /// entry runs its own tests with its own resource files, from the same database. Empty: one pass, as `only`,
    /// `run_only` and `hooks` say.
    pub entries: Vec<EntryRun>,
    /// The dependency apps the run skipped, as the log names them (`deps::Dependencies::skipped`): a lookup by id of an
    /// object no loaded app declares is then refused, as it may land in one of them (`al_vm::Engine::skipped_apps`).
    pub skipped_dependencies: Vec<String>,
    /// What the packages without AL source of the run list (`deps::Dependencies::unsourced`), for what the engine names.
    pub unsourced_objects: std::sync::Arc<al_ir::UnsourcedObjects>,
    /// Per dependency app (by app id), the reader of its package's layout files (`deps::Dependencies::layout_sources`): a
    /// Microsoft app keeps its layout files in the package, and `Media.ExportStream` of a Report Layout List layout reads one
    /// when it is asked for.
    pub layout_sources: Vec<(String, al_ir::LayoutSourceRef)>,
    /// The process ends right after this run (the one-shot command lines `al-test-cli` and `al-runner test`): the
    /// compile and the engines are not freed at the end of the run (`retire_at_end`). Never set by a server or by a
    /// caller that runs again in the same process. Default `false`: they are freed on another thread.
    pub process_ends_after: bool,
    /// `al-runner test --ignore-permission-mock`: a test that lowers its own permissions runs with every access granted
    /// instead of being refused; each such test hits the assumption `permissions-not-enforced` (a flagged pass).
    pub ignore_permission_mock: bool,
    /// `ALRUNNER_REPORT_UNPINNED_ERRORS=1` (al-runner issue 6487, opt-in): a test that fails with an error whose text is not
    /// pinned is reported as failed, its message marked "[error text not pinned]", instead of not run. The test did run and
    /// fail; only the wording BC gives is not known, so a run with it set is not a conformance result. Default `false`.
    pub report_unpinned_errors: bool,
    /// `--skip-after-timeout` (al-runner issue 7517, opt-in, tooling): once a test is stopped at the time limit, the later tests
    /// of its codeunit are not run and end as not run, naming that test. Default `false`: a later pass is still reported.
    pub skip_after_timeout: bool,
    /// `--stop-after-first-failure` and serve's `stopAfterFirstFailure` (al-runner issue 8210, opt-in, tooling): once a
    /// test fails, the later tests of its codeunit and every later entry (`entries`) are not run and end as not run,
    /// naming that test (`stop::Stop::after`). Each test codeunit stops on its own; every other test
    /// codeunit of the same entry (or of a request without entries) still runs, also with one thread. Default `false`: every test runs.
    pub stop_after_first_failure: bool,
    /// `--stop-after-timeout` and serve's `stopAfterTimeout` (al-runner issue 9213, opt-in, tooling): once the time limit
    /// stops a test (or a test codeunit's OnRun), the later tests of its codeunit and every later entry are not run and
    /// end as not run, naming that test (`stop::Stop::after`). As `stop_after_first_failure` otherwise, whose scope
    /// (`EntryRun::stop_group`) it shares. Default `false`: every test runs.
    pub stop_after_timeout: bool,
    /// `al-runner test --permissions off` (ADR-062 section 5): no access kind is enforced, whatever stages are on by
    /// default. While no stage is on (today) it changes nothing.
    pub permissions_off: bool,
    /// `al-runner test --dev-endpoint-ui` (al-runner issue 3697): a UI call no handler takes gets the answer of Business
    /// Central's dev-endpoint test runner, for the shapes measured there (`al_vm` `dev_endpoint_ui.rs`), instead of
    /// "Unhandled UI". Each such test hits the assumption `dev-endpoint-ui` (a flagged pass), and its answered calls are in
    /// `TestResult::ui_answered`. Default `false`: the TestRunner codeunit mode, as the corpus runs.
    pub dev_endpoint_ui: bool,
    /// `al-runner test --no-client` (al-runner issues 7564, 8154): the test session is a web-service session, as a user
    /// measured it on BC 28.4 (`al_vm` `clientless.rs`): on that major the handlers answer the dialogs; a call not measured there,
    /// and the new answers on the other majors, are refused. Each pass through such an answer is flagged (`no-client-session`).
    /// Default `false`.
    pub no_client: bool,
    /// `al-runner test --allow-write-in-try-functions` (al-runner issue 7143): the service-tier setting
    /// DisableWriteInsideTryFunctions is off, as on Business Central online (`al_vm::Engine::write_in_try_allowed`). Default
    /// `false`: the setting's default, as the corpus CI runs.
    pub allow_write_in_try_functions: bool,
    /// `al-runner test --dependencies-published-global`: "Published As" of "NAV App Installed App" is Global for a dependency
    /// app by another publisher than Microsoft (`al_vm::Engine::dependencies_published_global`). Default `false`: Dev.
    pub dependencies_published_global: bool,
    /// A variant of a stability run (ADR-058): what the runner changes in its steps around each test and in the
    /// session's host values. The default is a normal run.
    pub perturb: crate::stability::Perturb,
    /// The run seed (ADR-061): each test method's `Random` seed and Guid key derive from it. The default is
    /// `al-test-cli`'s fixed seed 1.
    pub run_seed: crate::seed::RunSeed,
    /// `al-runner test --strict-order` (ADR-070): one plain sequential run per BC session (`strict_walk.rs`). Each BC
    /// session runs all its test codeunits one after the other on one thread in BC's order, the single instances, rows,
    /// sequence values and storage moving along; BC sessions run in parallel with each other. Default `false` (ADR-070,
    /// the isolated mode): every test codeunit starts with fresh single instances and from the install baseline's
    /// sequence values, nothing runs again, and a failed test that read state another codeunit would have set gets a
    /// hint (`TestResult::order_hint`). Within one codeunit BC's order is always kept, and Disabled isolation and OnRun
    /// writers still carry their rows.
    pub strict_order: bool,
    /// `al-runner test --test-suites FILE` (ADR-066 amendment 6, al-runner issue 6924): each suite is a BC session of
    /// its own for order dependence, the codeunits in the suite's order. No SingleInstance link, serial re-run or
    /// chain crosses a suite; a codeunit in no suite is a session of its own. `None`: the whole run is one session.
    pub test_suites: Option<std::sync::Arc<crate::test_suites::TestSuites>>,
    /// The memory the run may use (ADR-066 amendment 9, `runtime::memory`). `None`: no budget, the threads
    /// `AL_TEST_THREADS` or the cores say.
    pub memory: Option<super::memory::MemoryBudget>,
    /// ADR-069 decision 11: each test thread reads its own copy of the install baseline from bytes and builds its own
    /// rows of the test data (`Engine::private_test_rows`), as before the
    /// shared baseline, instead of sharing one frozen baseline. The reference side of the differential check
    /// (`AL_PRIVATE_BASELINE=1`, read by the front ends); not documented for users. Only time and memory depend on it.
    pub private_baseline: bool,
    /// Compares what each test session holds after the raised login with the first session of the same inputs, and
    /// reports it in `Phases::login_replay` (`login_replay.rs`, al-runner issue 8211; `ALRUNNER_LOGIN_REPLAY_CHECK=1`,
    /// read by the front ends). Outcomes do not depend on it.
    pub login_replay_check: bool,
    /// A test session takes a login start in place of running its login when it can (`login_start.rs`, al-runner issue
    /// 8211; `ALRUNNER_LOGIN_REPLAY=1`, read by the front ends). Default `false`: off, until the key costs less than the
    /// Login on every shape (install code that runs in every session gives every table a new stamp, so
    /// the key digests every row). Outcomes must not depend on it: every input the login reads is a key field
    /// (`login_replay::Key`), and the login replay check is its differential test.
    pub login_replay: bool,
    /// The caps of the login starts an engine keeps (`login_start/limits.rs`; `ALRUNNER_LOGIN_REPLAY_MAX_IMAGES` and
    /// `ALRUNNER_LOGIN_REPLAY_MAX_MB`, read by the front ends). Default: 8 starts and 64 MB. Only time and memory
    /// depend on them.
    pub login_replay_limits: LoginReplayLimits,
}

impl RunOptions {
    /// Whether the run keeps login starts: the replay (`login_replay`) or its check (`login_replay_check`), which keeps
    /// the starts it compares with.
    pub fn keeps_login_starts(&self) -> bool {
        self.login_replay || self.login_replay_check
    }

    /// These options with the run's clock begun, for a run that runs its program more than once (a second pass, a
    /// redo, the variants of a stability run): every pass then reads the one clock of the run.
    pub(crate) fn with_run_clock(&self) -> std::borrow::Cow<'_, RunOptions> {
        match self.run_clock {
            Some(_) => std::borrow::Cow::Borrowed(self),
            None => std::borrow::Cow::Owned(RunOptions {
                run_clock: Some(crate::host::RunClock::begin()),
                ..self.clone()
            }),
        }
    }

    /// The clock of test codeunit `id`'s sessions in a run whose clock is `run`: the run clock of the day `clock_starts`
    /// gives it (`host::run_clock_start`), else the clock of the install baseline. Only the day is the oracle's: codeunits of
    /// one day start at one instant, so one login start serves them all (`login_replay::Key::clock`; ADR-045 amendment
    /// 2026-12-23).
    pub(crate) fn codeunit_clock(&self, id: u32, run: crate::host::RunClock) -> crate::host::RunClock {
        match self.clock_starts.as_ref().and_then(|m| m.get(&id)) {
            Some(&at) => crate::host::RunClock::At(crate::host::run_clock_start(at)),
            None => self.install_clock(run),
        }
    }

    /// The clock of the install baseline in a run whose clock is `run`: the start of the earliest codeunit of `clock_starts`,
    /// so the install code ends before the login of every codeunit, on the day of the first; without `clock_starts` the
    /// run's (ADR-045 amendment 2026-12-24, point 4). A selection of codeunits does not change it: `clock_starts` names all
    /// that the oracle ran.
    pub(crate) fn install_clock(&self, run: crate::host::RunClock) -> crate::host::RunClock {
        match self.clock_starts.as_ref().and_then(|m| m.values().min()) {
            Some(&at) => crate::host::RunClock::At(crate::host::run_clock_start(at)),
            None => run,
        }
    }
}

/// One entry of a run (`RunOptions::entries`).
#[derive(Debug, Clone, Default)]
pub struct EntryRun {
    /// The test codeunits of the entry, as `RunOptions::only` numbers them; `None`: those of `RunOptions::only`.
    pub only: Option<Vec<(usize, u32)>>,
    /// As `RunOptions::run_only`, for this entry.
    pub run_only: Option<Arc<std::collections::BTreeSet<(u32, String)>>>,
    /// As `RunOptions::left_out`, for this entry.
    pub left_out: Option<LeftOut>,
    /// The callbacks of this entry's tests.
    pub hooks: crate::events::Hooks,
    /// The resource files this entry replaces in some apps: (app as the caller numbered it, the replaced files only).
    /// The app's other files are read from the program, which every entry shares (al-runner issue 8026).
    pub resources: Vec<(usize, ResourceFiles)>,
    /// The time limit of this entry's tests (al-runner issue 8125): `None`: `RunOptions::test_time_limit`;
    /// `Some(None)`: no limit.
    pub test_time_limit: Option<Option<std::time::Duration>>,
    /// With `RunOptions::stop_after_first_failure` (issue 8210), a failure stops only the later entries with the same
    /// `stop_group`; `None` is one group, so with no group anywhere a failure stops every later entry (al-runner issue
    /// 8210). The serve protocol refuses a mix of entries with and without a group.
    pub stop_group: Option<String>,
}

/// Whether a test (codeunit id, test method name as the program declares it) is left out of the run
/// (`RunOptions::left_out`). The caller owns the match.
#[derive(Clone)]
pub struct LeftOut(pub Arc<LeftOutFn>);

/// The match of [`LeftOut`]: (codeunit id, test method name) to whether the test is left out.
pub type LeftOutFn = dyn Fn(u32, &str) -> bool + Send + Sync;

impl std::fmt::Debug for LeftOut {
    fn fmt(&self, f: &mut std::fmt::Formatter<'_>) -> std::fmt::Result {
        f.write_str("LeftOut")
    }
}

/// The test methods of a codeunit that run: those `only` names (`RunOptions::run_only`, `EntryRun::run_only`; `None`:
/// every one) that `disabled` does not name (`RunOptions::disabled_tests`) and `left_out` does not hold for
/// (`RunOptions::left_out`, `EntryRun::left_out`). The one reader of all three ([`RunOnly::keeps`]).
#[derive(Debug, Clone, Default)]
pub(crate) struct RunOnly {
    pub(crate) only: Option<Arc<std::collections::BTreeSet<(u32, String)>>>,
    pub(crate) disabled: Option<Arc<crate::disabled::DisabledTests>>,
    pub(crate) left_out: Option<LeftOut>,
}

impl RunOnly {
    /// No test method runs (a codeunit that runs only its OnRun).
    pub(crate) fn nothing() -> RunOnly {
        RunOnly {
            only: Some(Arc::new(std::collections::BTreeSet::new())),
            disabled: None,
            left_out: None,
        }
    }

    /// Whether test method `name` of codeunit `codeunit` runs.
    pub(crate) fn keeps(&self, codeunit: u32, name: &str) -> bool {
        self.only
            .as_ref()
            .is_none_or(|k| k.contains(&(codeunit, name.to_lowercase())))
            && !self.disabled.as_ref().is_some_and(|d| d.is_disabled(codeunit, name))
            && !self.left_out.as_ref().is_some_and(|l| (l.0)(codeunit, name))
    }
}

/// One pass of `CorpusRuntime::run_compiled` (an entry, or the whole run), in program order.
pub(crate) struct Pass {
    pub(crate) only: Option<Vec<(usize, u32)>>,
    pub(crate) run_only: RunOnly,
    pub(crate) hooks: crate::events::Hooks,
    pub(crate) resources: al_vm::ResourceOverrides,
    /// The time limit of the pass's tests (`RunOptions::test_time_limit`, or the entry's own).
    pub(crate) limit: Option<std::time::Duration>,
    /// The stop of this pass (`stop.rs`; `pass_stopped` compares scopes by equality, so the entries without a group
    /// share one); `None`: no stop is on.
    pub(crate) stop: Option<super::stop::Stop>,
}

impl Pass {
    /// The passes of a run: one, or one per entry (issue 5635), each over the same compile and install baseline. `only`:
    /// the run's selection in program order; `in_program_order` puts an entry's selection in program order; `order`:
    /// per app of the program, its index as the caller gave it.
    pub(crate) fn of_run<F>(
        opts: &RunOptions,
        only: &Option<Vec<(usize, u32)>>,
        memory: &super::memory::Plan,
        order: &[usize],
        in_program_order: F,
    ) -> Vec<Pass>
    where
        F: Fn(&[(usize, u32)]) -> Vec<(usize, u32)>,
    {
        if opts.entries.is_empty() {
            return vec![Pass {
                only: only.clone(),
                run_only: RunOnly {
                    only: opts.run_only.clone(),
                    disabled: opts.disabled_tests.clone(),
                    left_out: opts.left_out.clone(),
                },
                hooks: memory.hooks(&opts.hooks),
                resources: Default::default(),
                limit: opts.test_time_limit,
                stop: super::stop::Stop::of(opts.stop_after_first_failure, opts.stop_after_timeout, None),
            }];
        }
        let resources = |e: &EntryRun| {
            e.resources
                .iter()
                .filter_map(|(caller, r)| {
                    let p = order.iter().position(|o| o == caller)?;
                    Some((p, Arc::new(r.clone())))
                })
                .collect()
        };
        opts.entries
            .iter()
            .map(|e| Pass {
                only: e.only.as_deref().map(&in_program_order).or_else(|| only.clone()),
                run_only: RunOnly {
                    only: e.run_only.clone(),
                    disabled: opts.disabled_tests.clone(),
                    left_out: e.left_out.clone(),
                },
                hooks: memory.hooks(&e.hooks),
                resources: resources(e),
                limit: e.test_time_limit.unwrap_or(opts.test_time_limit),
                stop: super::stop::Stop::of(
                    opts.stop_after_first_failure,
                    opts.stop_after_timeout,
                    e.stop_group.as_deref(),
                ),
            })
            .collect()
    }
}

/// What [`RunOptions::debug_ready`] sees of the compile.
pub struct DebugReady<'a> {
    pub program: &'a Arc<al_ir::Program>,
    /// Per app of the program: its index as the caller gave it.
    pub order: &'a [usize],
    /// The first error the AL compiler would give for the workspace's code (code, file and message), if any.
    pub first_error: Option<String>,
}

/// See [`RunOptions::debug_ready`].
#[derive(Clone)]
pub struct DebugReadyHook(pub Arc<dyn Fn(&DebugReady) + Send + Sync>);

impl std::fmt::Debug for DebugReadyHook {
    fn fmt(&self, f: &mut std::fmt::Formatter<'_>) -> std::fmt::Result {
        f.write_str("DebugReadyHook(..)")
    }
}

/// What [`RunOptions::narrow`] sees of the compile.
pub struct NarrowInput<'a> {
    pub program: &'a al_ir::Program,
    /// The lowering `program` is part of: its call graph and why routines are refused (static selection).
    pub lowered: &'a Lowered,
    /// The engine built from `program`.
    pub engine: &'a al_vm::Engine,
    /// Per app of the program: its index as the caller gave it.
    pub order: &'a [usize],
    /// The test codeunits the run would run (caller's app index, codeunit id); `None`: all.
    pub only: Option<&'a [(usize, u32)]>,
    /// What the install baseline raised and touched (`impact_trace::keys`); `None`: it did not run.
    pub baseline: Option<&'a [String]>,
    /// The workspace objects the install baseline entered (`affected::entered_keys`); empty: it did not run.
    pub baseline_entered: &'a [String],
}

/// The test codeunits to run instead, as (caller's app index, codeunit id); `None` keeps the selection.
pub type NarrowFn = dyn Fn(&NarrowInput) -> Option<Vec<(usize, u32)>> + Send + Sync;

/// See [`RunOptions::narrow`].
#[derive(Clone)]
pub struct Narrow(pub Arc<NarrowFn>);

impl std::fmt::Debug for Narrow {
    fn fmt(&self, f: &mut std::fmt::Formatter<'_>) -> std::fmt::Result {
        f.write_str("Narrow(..)")
    }
}

/// What the compile phase of a run leaves for its run phase (`CorpusRuntime::compile_suites`).
pub struct Compiled {
    #[allow(dead_code)] // kept alive with `lowered`: a warm server keeps both
    pub(crate) ws: al_sema::Workspace,
    pub(crate) lowered: Lowered,
    pub(crate) cache_report: Option<crate::compile_cache::CacheReport>,
    /// What the workspace layer of the compile cache did (ADR-022 amendment 2026-11-15); `None`: the run did not ask for it.
    pub(crate) workspace_cache: Option<crate::workspace_cache::WorkspaceReport>,
    pub(crate) baseline_wanted: bool,
    pub(crate) baseline: bool,
    pub(crate) baseline_note: Option<String>,
    pub(crate) order: Vec<usize>,
    pub(crate) suites: Vec<SuiteRun>,
    pub(crate) opts_only: Option<Vec<(usize, u32)>>,
    pub(crate) compile_cache_skipped: bool,
    pub(crate) source_index: Option<&'static str>,
    pub(crate) compile_time: std::time::Duration,
    /// The compile is lean (`al_sema::check::Roots::lean`): (workspace objects it left out, workspace objects).
    pub(crate) lean: Option<(usize, usize)>,
    /// How many compiles it took (`Phases::compiles`).
    pub(crate) compiles: usize,
    /// What the incremental update needs, when the compile used the dependency cache (`update_files`).
    pub(crate) incr: Option<Incr>,
    /// A warm server: the engines the last request ran on, for the next request over this compile (al-runner issue
    /// 5856). An engine is built from the program alone; what a run sets on it is set again (`KeptEngines::take`).
    pub(crate) kept: std::sync::Mutex<Option<KeptEngines>>,
    /// The part of the compile a later run grows by apps (ADR-063), with the symbols of each dependency app, when the
    /// run asked to keep it and the compile can be grown.
    pub(crate) grow_kept: Option<super::grow::GrowKept>,
    /// What the install baseline key holds of the apps no layer of the compile cache covers; `None` when the
    /// compile did not use the cache (no baseline is kept then).
    pub(crate) uncovered: Option<Vec<super::baseline_key::UncoveredApp>>,
}

/// The engines of a request of a warm server, kept for the next one over the same compile ([`Compiled::kept`]).
pub(crate) struct KeptEngines {
    /// What the engines were built for besides the program: they serve only a run with the same.
    pub(crate) key: String,
    /// The engine the install baseline ran on.
    pub(crate) install: Arc<al_vm::Engine>,
    /// The engine the tests ran on, when it was another one (several test threads).
    pub(crate) tests: Option<Arc<al_vm::Engine>>,
}

impl Compiled {
    /// Drops the kept engines: they share the program, which is about to change.
    pub(crate) fn forget_engines(&mut self) {
        if let Ok(k) = self.kept.get_mut() {
            if let Some(old) = k.take() {
                retire(old);
            }
        }
        // A kept baseline over test data holds the program too.
        crate::baseline_cache::forget_kept();
    }
}

/// What [`Compiled::update_files`] needs of the compile it renews.
pub(crate) struct Incr {
    pub(crate) layers: crate::compile_cache::Layers,
    pub(crate) roots: al_sema::check::Roots,
    pub(crate) catalog: al_builtins::catalog::Catalog,
    /// Whether the weighing of the install baseline was on (`compile_suites`).
    pub(crate) try_skip: bool,
    pub(crate) symbols: BTreeSet<String>,
}

/// A workspace file whose text is not the one the compile has.
pub struct FileChange<'a> {
    /// The app, as the caller numbered the apps of the run.
    pub app: usize,
    pub path: &'a str,
    pub text: &'a str,
}

impl Compiled {
    /// The apps of the compile in the order the caller gave them, with their kinds: what another compile of the same
    /// run starts from. A file of a lazily read app that was not read yet is read when that compile needs it.
    pub(crate) fn into_apps(self) -> (Vec<al_sema::workspace::AppSource>, Vec<al_sema::AppKind>) {
        let Compiled {
            mut ws, lowered, order, ..
        } = self;
        let apps = std::mem::take(&mut ws.apps);
        let kinds = std::mem::take(&mut ws.kinds);
        retire((ws, lowered));
        // `order` maps the program's app index to the caller's.
        let mut slots: Vec<Option<(al_sema::workspace::AppSource, al_sema::AppKind)>> =
            (0..order.len()).map(|_| None).collect();
        for ((app, kind), &caller) in apps.into_iter().zip(kinds).zip(&order) {
            slots[caller] = Some((app, kind));
        }
        slots.into_iter().map(|s| s.expect("each app once")).unzip()
    }

    /// The lowered program of the compile.
    pub fn lowered(&self) -> &Lowered {
        &self.lowered
    }

    /// Whether `other` holds the same lowering as this one: the program, why routines are refused, the
    /// calls and the diagnostics. An error names the first thing that differs. What the incremental update
    /// has to give (ADR-029).
    pub fn same_lowering_as(&self, other: &Compiled) -> Result<(), String> {
        let (a, b) = (&self.lowered, &other.lowered);
        if a.program != b.program {
            let objects = a
                .program
                .objects
                .iter()
                .zip(&b.program.objects)
                .position(|(x, y)| x != y);
            return Err(format!(
                "the program differs (first object that differs: {:?}; positions equal: {}; counts {} and {})",
                objects.map(|i| format!("{} {}", a.program.objects[i].kind, a.program.objects[i].name)),
                a.program.positions == b.program.positions,
                a.program.objects.len(),
                b.program.objects.len()
            ));
        }
        if a.unsupported != b.unsupported {
            return Err("the reasons routines are refused differ".into());
        }
        if a.calls != b.calls {
            return Err("the calls differ".into());
        }
        if a.al_diagnostics != b.al_diagnostics {
            return Err(format!(
                "the diagnostics differ: {:?} and {:?}",
                a.al_diagnostics, b.al_diagnostics
            ));
        }
        if (&a.dependency, &a.provided) != (&b.dependency, &b.provided) {
            return Err("the object flags differ".into());
        }
        if (self.baseline, &self.baseline_note) != (other.baseline, &other.baseline_note) {
            return Err(format!(
                "the baseline decision differs: {:?} {:?} and {:?} {:?}",
                self.baseline, self.baseline_note, other.baseline, other.baseline_note
            ));
        }
        Ok(())
    }

    /// Takes new texts of workspace files into the compile without compiling everything again
    /// (ADR-029): when the files differ from the old ones only in the code of routines of codeunits,
    /// only the objects of those files are checked and lowered again, and the result is what a complete
    /// compile of the new texts gives. An error says why not (a declaration changed, another kind of
    /// object, the compile did not use the dependency cache, ...); the compile is then in no usable
    /// state and the caller compiles again.
    pub fn update_files(&mut self, changes: &[FileChange]) -> Result<(), String> {
        let started = std::time::Instant::now();
        // The install baseline a request kept, taken out before the program changes: it stays only when the edit
        // cannot change what the install code does (`install_reach`).
        let kept_baseline = crate::baseline_cache::take_for_edit();
        self.forget_engines();
        let Compiled {
            ws,
            lowered,
            baseline,
            baseline_note,
            order,
            suites,
            opts_only,
            incr,
            compile_time,
            ..
        } = self;
        let incr = incr.as_ref().ok_or("the compile did not use the dependency cache")?;
        let mut files = Vec::new();
        for c in changes {
            let app = order
                .iter()
                .position(|&o| o == c.app)
                .ok_or("an app the compile does not have")?;
            let fi = ws
                .files
                .iter()
                .position(|f| f.app == app && f.path == c.path)
                .ok_or("a file the compile does not have")?;
            files.push((fi, c.text));
        }
        let mut dirty: Vec<usize> = (0..ws.objects.len())
            .filter(|&oi| files.iter().any(|&(fi, _)| ws.objects[oi].file == fi))
            .collect();
        let t_replace = std::time::Instant::now();
        // (A text the update cannot take leaves the workspace half changed: the caller compiles all of it again.)
        let mut declared = false;
        for &(fi, text) in &files {
            declared |= ws.replace_file_declared(fi, text.to_string())?.1;
        }
        let t_replace = t_replace.elapsed();
        if declared {
            // A declaration changed: the objects that name or call the changed ones may have read it, so they are
            // checked and lowered again with them (ADR-033 step 5). One with a call or member that did not resolve
            // before is an error (`incremental::readers`): the caller compiles everything again.
            al_sema::incremental::eligible_for_declarations(ws, &dirty)?;
            let limit = ws.objects.len() / 5 + 20;
            let readers = al_sema::incremental::readers(ws, lowered, &dirty, limit)?;
            dirty.extend(readers);
            dirty.sort_unstable();
        } else {
            al_sema::incremental::eligible(ws, &dirty)?;
        }
        // A complete compile of tests that look free of data would try the demand-driven compile first.
        if incr.try_skip && crate::observe::text_looks_pure(&ws.apps, &ws.kinds, &incr.symbols, opts_only.as_deref()) {
            return Err("the tests look free of data: a complete compile weighs the baseline first".into());
        }
        let src = incr.layers.stack().map_err(|why| format!("compile cache: {why}"))?;
        let reach_before = kept_baseline
            .is_some()
            .then(|| crate::install_reach::before(ws, lowered, &dirty));
        al_sema::lower::relower_objects(ws, &incr.catalog, incr.roots.clone(), &src, lowered, &dirty)?;
        // `--tdd` (ADR-051 decision 10): stub declarations are made by a complete compile, and one that has them makes
        // them again from the new texts (a declaration the code no longer needs goes).
        if incr.roots.tdd
            && (!lowered.tdd_needs.is_empty() || ws.files.iter().any(|f| f.path == al_sema::check::tdd_decl::TDD_FILE))
        {
            return Err("--tdd: the stub declarations are made again by a complete compile".into());
        }
        if incr.try_skip {
            let selected = selected_tests(lowered, suites, opts_only);
            *baseline_note = crate::observe::may_observe_baseline(lowered, &selected);
            *baseline = baseline_note.is_some();
        }
        // The source lines of an app that includes its source in the symbols.
        {
            let program = std::sync::Arc::make_mut(&mut lowered.program);
            for sf in &mut program.sources {
                let Some(_) = program.apps.get(sf.app as usize).filter(|a| a.include_source) else {
                    continue;
                };
                if !files
                    .iter()
                    .any(|&(fi, _)| ws.files[fi].path == sf.path && ws.files[fi].app == sf.app as usize)
                {
                    continue;
                }
                if let Some((_, text)) = ws
                    .apps
                    .get(sf.app as usize)
                    .and_then(|a| a.files.iter().find(|(p, _)| *p == sf.path))
                {
                    sf.lines = text.split('\n').map(|l| l.trim_end_matches('\r').to_string()).collect();
                }
            }
        }
        // The compile errors are the caller's to print (`CorpusRuntime::compile_errors`): only `al-runner serve` renews a
        // compile.
        if let (Some(kept), Some(before)) = (kept_baseline, reach_before) {
            match before.and_then(|b| crate::install_reach::after(ws, lowered, b)) {
                Ok(()) => crate::baseline_cache::carry(kept),
                Err(why) => {
                    if std::env::var_os("ALRUNNER_INCR_TIMINGS").is_some() {
                        eprintln!("incremental: the install baseline runs again: {why}");
                    }
                }
            }
        }
        *compile_time = started.elapsed();
        if std::env::var_os("ALRUNNER_INCR_TIMINGS").is_some() {
            eprintln!(
                "incremental: replacing {} file(s) {:.3} s, all {:.3} s",
                files.len(),
                t_replace.as_secs_f64(),
                compile_time.as_secs_f64()
            );
        }
        Ok(())
    }
}

/// The resource files of an app: name relative to its resource folder, content.
pub type Resources = [(String, Vec<u8>)];
/// The resource files of an app, owned.
pub type ResourceFiles = Vec<(String, Vec<u8>)>;

impl Compiled {
    /// What the workspace layer of the compile cache did for this compile (ADR-022 amendment 2026-11-15).
    pub fn workspace_cache(&self) -> Option<&crate::workspace_cache::WorkspaceReport> {
        self.workspace_cache.as_ref()
    }

    /// The compile of a run that is not edited afterwards (a warm server's is, [`Compiled::update_files`], and keeps its
    /// trees): its workspace drops its parse trees once the program is lowered (`Workspace::drop_trees`). A compile kept
    /// for a later pass that grows it (ADR-063, `grow_kept`) keeps them: that pass reads the trees of most files again
    /// (the test codeunits it leaves out, what its demand newly reaches), and parsing them again cost about a tenth more
    /// instructions on the corpus run (measured 2026-11-11). What needs a tree after the drop (the second compile of
    /// `--tdd`) parses its file again.
    pub(crate) fn for_one_run(mut self) -> Compiled {
        if self.grow_kept.is_none() {
            self.ws.drop_trees();
        }
        self
    }

    /// Gives the apps the resource files `resources[i]` (for the app the caller numbered `i`) where they differ from
    /// those the program has. The program is copied only when something else still holds it.
    pub(crate) fn set_resources(&mut self, resources: &[&Resources]) {
        let changed: Vec<(usize, usize)> = self
            .order
            .iter()
            .enumerate()
            .filter_map(|(p, &caller)| {
                let new = resources.get(caller)?;
                (self.lowered.program.apps.get(p)?.resources.as_slice() != *new).then_some((p, caller))
            })
            .collect();
        if changed.is_empty() {
            return;
        }
        // The kept engines hold the program: with them it would be copied.
        self.forget_engines();
        let program = std::sync::Arc::make_mut(&mut self.lowered.program);
        for (p, caller) in changed {
            program.apps[p].resources = resources[caller].to_vec();
        }
    }
}

/// What a warm server keeps between requests (ADR-028): the last compile.
#[derive(Default)]
pub struct Warm {
    pub(crate) slot: Option<WarmSlot>,
    compiles: u64,
}

pub(crate) struct WarmSlot {
    pub(crate) key: String,
    /// The text of every workspace file the compile was made from: (app, path, hash of the text).
    pub(crate) files: Vec<(usize, String, u64)>,
    /// The runs the compile was made with, as the caller gave them ([`Warm::run_with_resources`]).
    pub(crate) suites: Vec<SuiteRun>,
    pub(crate) compiled: Compiled,
}

/// What a warm run did about the compile.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum WarmUse {
    /// The compile of an earlier request was used as it was.
    Reused,
    /// The code of some routines changed: only the objects of those files were compiled again (ADR-029).
    Updated,
    /// The inputs changed: compiled again.
    Compiled,
}

impl Warm {
    pub fn new() -> Warm {
        Warm::default()
    }

    /// The compile that is kept.
    pub fn compiled(&self) -> Option<&Compiled> {
        self.slot.as_ref().map(|s| &s.compiled)
    }

    /// How often this has compiled, a complete and an incremental compile alike.
    pub fn compiles(&self) -> u64 {
        self.compiles
    }

    /// Runs like [`CorpusRuntime::try_run_suites_with`], keeping the compile for the next call. `key` names everything
    /// the compile depends on except the runs, the selection and the text of the workspace files (the dependency apps,
    /// the symbols, the target, the names of the files); `files` are those texts. With the same key and the same runs
    /// (`suites`, issue 10210), nothing is compiled when the texts are the same, and only what changed is when they
    /// differ in the code of routines
    /// ([`Compiled::update_files`]). The compile holds every test codeunit, whatever `opts.only` selects; the selection
    /// only chooses what runs, so a request with another selection reuses the compile (al-runner issue 7978: a client
    /// that ran a suite one codeunit per request compiled again on every request). A recipe lane (`--recipe microsoft`,
    /// `test-microsoft`) runs through it too, so each lane compiles every test codeunit of its app (ADR-028 amendment
    /// of 2026-11-13).
    #[allow(clippy::too_many_arguments)]
    pub fn run(
        &mut self,
        key: &str,
        files: &[FileChange<'_>],
        build: impl FnOnce() -> (Vec<al_sema::workspace::AppSource>, Vec<al_sema::AppKind>, Vec<Manifest>),
        symbols: &BTreeSet<String>,
        target: Option<&al_version::Target>,
        dotnet: al_vm::dotnet::DotNetConfig,
        suites: &[SuiteRun],
        opts: &RunOptions,
    ) -> Result<(CorpusRuntime, WarmUse), String> {
        self.run_with_resources(key, files, None, build, symbols, target, dotnet, suites, opts)
    }

    /// [`Warm::run`], with the resource files of the apps as they are now: `resources[i]` for the app the caller
    /// numbered `i` (issue 5635). Resources are run-time data (`NavApp.GetResourceAsText` reads them from the program,
    /// `al-vm` `ctx.rs`), not code, so `key` leaves them out and a change of them reuses the compile. `None` keeps
    /// those of the compile.
    #[allow(clippy::too_many_arguments)]
    pub fn run_with_resources(
        &mut self,
        key: &str,
        files: &[FileChange<'_>],
        resources: Option<&[&Resources]>,
        build: impl FnOnce() -> (Vec<al_sema::workspace::AppSource>, Vec<al_sema::AppKind>, Vec<Manifest>),
        symbols: &BTreeSet<String>,
        target: Option<&al_version::Target>,
        dotnet: al_vm::dotnet::DotNetConfig,
        suites: &[SuiteRun],
        opts: &RunOptions,
    ) -> Result<(CorpusRuntime, WarmUse), String> {
        let compile_started = std::time::Instant::now();
        let used = self.compile_with_resources(key, files, resources, build, symbols, target, suites, opts)?;
        let compile_time = compile_started.elapsed();
        let slot = self.slot.as_ref().expect("a compile is kept");
        // The compile has no selection (`only: None`, not lean), so its outcomes are the full run's: nothing is redone
        // (`narrowing::Narrowing::Full`) and the tests stream as they finish.
        let mut rt = CorpusRuntime::run_compiled_kept(&slot.compiled, target, dotnet, opts, true);
        rt.phases.warm_compile = Some(compile_time);
        Ok((rt, used))
    }

    /// The compile of [`Warm::run_with_resources`] without its run: the same kept compile, so a run with the same
    /// arguments that follows compiles nothing (issue 10393).
    #[allow(clippy::too_many_arguments)]
    pub fn compile_with_resources(
        &mut self,
        key: &str,
        files: &[FileChange<'_>],
        resources: Option<&[&Resources]>,
        build: impl FnOnce() -> (Vec<al_sema::workspace::AppSource>, Vec<al_sema::AppKind>, Vec<Manifest>),
        symbols: &BTreeSet<String>,
        target: Option<&al_version::Target>,
        suites: &[SuiteRun],
        opts: &RunOptions,
    ) -> Result<WarmUse, String> {
        use std::hash::{Hash, Hasher};
        let mut build = Some(build);
        let hashes: Vec<(usize, String, u64)> = files
            .iter()
            .map(|f| {
                let mut h = std::collections::hash_map::DefaultHasher::new();
                f.text.hash(&mut h);
                (f.app, f.path.to_string(), h.finish())
            })
            .collect();
        let mut used = WarmUse::Reused;
        let mut reusable = false;
        let mut broken = false;
        // The kept compile is made for its runs: it reads them (the baseline decision, `may_skip_baseline`; the
        // selected tests, `selected_tests`; the key of the workspace layer) and its run phase runs them
        // (`Compiled::suites`). So it is reused only by a request with the same runs (al-runner issue 10210: a compile
        // made with no runs was reused by the run that followed, which then ran nothing). The runs are compared here,
        // not put in `key`: they are this call's `suites`, numbered by the caller, and the slot keeps them as given
        // (the compile renumbers its copy). The selection (`opts.only`) is not a run: another selection still reuses
        // the compile (issue 7978).
        if let Some(slot) = self.slot.as_mut().filter(|s| s.key == key && s.suites == suites) {
            let same_files = slot.files.len() == hashes.len()
                && slot.files.iter().zip(&hashes).all(|(a, b)| a.0 == b.0 && a.1 == b.1);
            if same_files {
                let changed: Vec<FileChange> = files
                    .iter()
                    .zip(slot.files.iter().zip(&hashes))
                    .filter(|(_, (old, new))| old.2 != new.2)
                    .map(|(f, _)| FileChange {
                        app: f.app,
                        path: f.path,
                        text: f.text,
                    })
                    .collect();
                if changed.is_empty() {
                    reusable = true;
                } else if std::env::var_os("ALRUNNER_NO_INCREMENTAL").is_none() {
                    // (ALRUNNER_NO_INCREMENTAL=1 compiles all of it when a text changed, to measure what the update saves.)
                    opts.hooks
                        .phase_starts(true, crate::events::Phase::Compile { incremental: true });
                    match slot.compiled.update_files(&changed) {
                        Ok(()) => {
                            slot.files = hashes.clone();
                            self.compiles += 1;
                            reusable = true;
                            used = WarmUse::Updated;
                            // ALRUNNER_CHECK_INCREMENTAL=1: a complete compile of the same texts must hold the same
                            // lowering. A run that fails here has found a defect of the update.
                            if std::env::var_os("ALRUNNER_CHECK_INCREMENTAL").is_some() {
                                let (apps, kinds, manifests) = build.take().expect("built once")();
                                let compile_opts = RunOptions {
                                    only: None,
                                    // The reference is a fresh compile: it neither reads nor writes the workspace layer.
                                    workspace_cache: None,
                                    ..opts.clone()
                                };
                                let full = CorpusRuntime::compile_suites(
                                    apps,
                                    kinds,
                                    &manifests,
                                    symbols,
                                    target,
                                    suites,
                                    &compile_opts,
                                )?;
                                slot.compiled.same_lowering_as(&full).map_err(|why| {
                                    format!("the incremental compile differs from the complete one: {why}")
                                })?;
                                retire(full);
                            }
                        }
                        Err(why) => {
                            eprintln!("compile: all of it again ({why})");
                            broken = true;
                        }
                    }
                }
            }
        }
        if broken {
            if let Some(old) = self.slot.take() {
                retire(old.compiled);
            }
        }
        if !reusable {
            used = WarmUse::Compiled;
            let (apps, kinds, manifests) = build.take().expect("built once")();
            let compile_opts = RunOptions {
                only: None,
                ..opts.clone()
            };
            // The old compile goes first: two of them are never in memory together.
            crate::baseline_cache::forget_kept();
            if let Some(old) = self.slot.take() {
                retire(old.compiled);
            }
            let compiled =
                CorpusRuntime::compile_suites(apps, kinds, &manifests, symbols, target, suites, &compile_opts)?;
            self.compiles += 1;
            self.slot = Some(WarmSlot {
                key: key.to_string(),
                files: hashes,
                suites: suites.to_vec(),
                compiled,
            });
        }
        let slot = self.slot.as_mut().expect("a compile is kept");
        if let Some(resources) = resources {
            slot.compiled.set_resources(resources);
        }
        Ok(used)
    }

    /// Drops what is kept.
    pub fn clear(&mut self) {
        crate::baseline_cache::forget_kept();
        if let Some(old) = self.slot.take() {
            retire(old.compiled);
        }
    }
}

/// A test runner run over the test codeunits of some apps (the unit of an oracle file).
#[derive(Debug, Clone, PartialEq)]
pub struct SuiteRun {
    /// The name the report uses; empty for the main corpus app.
    pub name: String,
    /// The test codeunits of the apps at these indices of the apps given to the compiler. `None`:
    /// those of every app that is not a dependency.
    pub apps: Option<Vec<usize>>,
    /// The runner codeunit whose `TestIsolation` the run uses. `None`: Codeunit, which is what
    /// Microsoft's `Test Runner - Isol. Codeunit` the main corpus is recorded under does.
    pub runner: Option<u32>,
    /// The driver the suite's oracle was recorded with (ADR-074); `None`: the run's (`RunOptions::test_driver`).
    pub driver: Option<super::TestDriver>,
}

impl SuiteRun {
    /// Every test codeunit of every non-dependency app, under Codeunit isolation.
    pub fn everything() -> SuiteRun {
        SuiteRun {
            name: String::new(),
            apps: None,
            runner: None,
            driver: None,
        }
    }
}
