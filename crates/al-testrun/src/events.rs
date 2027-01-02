//! What a run tells while it runs: one event per test as it finishes, and a flag that stops the run after the current
//! test (`al-runner serve`, ADR-028). Installed per thread by the code that runs a test codeunit, so the signatures of
//! the run functions did not change.

use crate::Outcome;
use std::cell::RefCell;
use std::sync::Arc;
use std::sync::atomic::{AtomicBool, AtomicU64, Ordering};

/// Where a statement is: the position the capture names a statement by.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct Loc {
    /// The app that holds the file, as the caller numbered the apps of the run.
    pub app: usize,
    /// The path of the file inside its app.
    pub file: String,
    pub line: u32,
    pub column: u32,
    pub end_line: u32,
}

impl Loc {
    /// Where statement position `id` of `program` is; `order` maps an app index of the program to the caller's. `None`
    /// for a position the program has no source file for.
    pub fn of(program: &al_ir::Program, order: &[usize], id: u32) -> Option<Loc> {
        let p = program.pos(id)?;
        let f = program.sources.get(p.file as usize)?;
        Some(Loc {
            app: order.get(f.app as usize).copied().unwrap_or(f.app as usize),
            file: f.path.clone(),
            line: p.line,
            column: p.col,
            end_line: p.end_line,
        })
    }
}

/// One frame of a failed test's call stack, innermost first, as a tool reads it (issue 9985): the routine and where its
/// running statement is. One per line of the stack text (`al_builtins::native::AlError::frames`).
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct FrameAt {
    pub object_kind: al_ir::ObjKind,
    pub object_id: Option<u32>,
    pub object_name: String,
    pub routine: String,
    /// `None` where the program has no source of the statement (an object of a package without source).
    pub at: Option<Loc>,
}

impl FrameAt {
    /// The frames of an error, placed in `program`; `order` as for [`Loc::of`].
    pub fn of_error(program: &al_ir::Program, order: &[usize], e: &al_builtins::native::AlError) -> Vec<FrameAt> {
        (e.frames().iter())
            .filter_map(|f| {
                let o = program.objects.get(f.object as usize)?;
                Some(FrameAt {
                    object_kind: o.kind,
                    object_id: o.id,
                    object_name: o.name.clone(),
                    routine: o.routines.get(f.routine as usize)?.name.clone(),
                    at: Loc::of(program, order, f.pos),
                })
            })
            .collect()
    }
}

/// What a capture saw (`RunOptions::capture`), with where the statements it names are.
#[derive(Debug, Clone, Default, PartialEq)]
pub struct CapturedAt {
    pub captured: al_vm::Captured,
    /// With `CaptureConfig::events`: the writes of records and the transaction ends (al-runner issue 10894).
    pub events: Option<al_vm::RecordEvents>,
    /// By position id: every statement the capture names.
    pub locations: std::collections::BTreeMap<u32, Loc>,
}

/// A test that finished.
#[derive(Debug, Clone)]
pub struct TestEvent {
    pub codeunit: u32,
    pub codeunit_name: String,
    pub test: String,
    pub outcome: Outcome,
    pub call_stack: String,
    /// The frames of `call_stack`, placed (issue 9985).
    pub frames: Vec<FrameAt>,
    pub time: std::time::Duration,
    /// The time the test's `Sleep` calls asked for, in milliseconds (`TestResult::slept_ms`).
    pub slept_ms: u64,
    /// With `RunOptions::coverage`: the statements the test ran (position id, runs).
    pub coverage: Vec<(u32, u32)>,
    /// With `RunOptions::capture`: what the test's code did, statement by statement.
    pub captured: Option<CapturedAt>,
    /// `--tdd` (ADR-051 decision 5): the stubs that ran while the test ran, sorted (`TestResult::stubs`).
    pub stubs: Vec<String>,
    /// `--dev-endpoint-ui`: the UI calls answered for the test (`TestResult::ui_answered`).
    pub ui_answered: Vec<String>,
    /// The entry of the run the test ran for (`RunOptions::entries`), as the caller's hook sets it; `None` otherwise.
    pub entry: Option<usize>,
    /// The unprobed assumptions the test ran through (`TestResult::assumptions`).
    pub assumptions: Vec<al_builtins::assumptions::Assumption>,
    /// ADR-083 decision 5: the reporter line of a test after a refused step (`TestResult::ran_after_refused`).
    pub ran_after_refused: Option<String>,
    /// The errors before a failure on an unhandled UI call (`TestResult::errors_before_failure`).
    pub errors_before_failure: Vec<String>,
    /// Where a not-run test was refused (`TestResult::refusal`).
    pub refusal: Option<std::sync::Arc<crate::explain::TestDetail>>,
}

impl TestEvent {
    /// The event of a test of codeunit `codeunit` (`name`) that was not run, for `why`.
    pub fn not_run(codeunit: u32, name: &str, test: &str, why: &str) -> TestEvent {
        TestEvent {
            codeunit,
            codeunit_name: name.to_string(),
            test: test.to_string(),
            outcome: crate::Outcome::NotRun(why.to_string()),
            call_stack: String::new(),
            frames: Vec::new(),
            time: std::time::Duration::ZERO,
            slept_ms: 0,
            coverage: Vec::new(),
            captured: None,
            stubs: Vec::new(),
            ui_answered: Vec::new(),
            entry: None,
            assumptions: Vec::new(),
            ran_after_refused: None,
            errors_before_failure: Vec::new(),
            refusal: None,
        }
    }
}

type OnTest = Arc<dyn Fn(TestEvent) + Send + Sync>;
/// What is told when a test is about to run: codeunit id and test name.
pub type OnStart = Arc<dyn Fn(u32, &str) + Send + Sync>;

/// A phase of a request as it starts (`Hooks::on_phase`, al-runner issue 10244): the parts of the `timings` of a serve
/// summary, by the same names.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum Phase {
    /// The options, the apps' sources, the dependency apps, the test data.
    Setup,
    /// Compiling the sources (`incremental: false`, maybe from the compile cache), or updating the routines of a kept
    /// compile whose code changed (`true`). A kept compile that is used as it is has no compile phase.
    Compile { incremental: bool },
    /// Building the engine from the compiled program, or setting up a kept one.
    Engine,
    /// The install baseline: running the install code, or reading it. A run without one has no baseline phase.
    Baseline,
    /// Running the test codeunits.
    Tests,
    /// Building the coverage document.
    Coverage,
}

impl Phase {
    /// The name of the phase: the key of its time in a serve summary's `timings`, without `Ms`.
    pub fn name(self) -> &'static str {
        match self {
            Phase::Setup => "setup",
            Phase::Compile { .. } => "compile",
            Phase::Engine => "engine",
            Phase::Baseline => "baseline",
            Phase::Tests => "tests",
            Phase::Coverage => "coverage",
        }
    }
}

/// What is told when a phase of a request starts.
pub type OnPhase = Arc<dyn Fn(Phase) + Send + Sync>;

/// The callbacks of a run.
#[derive(Clone, Default)]
pub struct Hooks {
    /// Called on the thread that ran the test, as soon as its outcome is known.
    pub on_test: Option<OnTest>,
    /// Called on the worker thread just before a test starts to run (after the cancel check): codeunit id and test name.
    pub on_start: Option<OnStart>,
    /// Called on the thread that runs the request as each phase starts (`Hooks::phase_starts`).
    pub on_phase: Option<OnPhase>,
    /// Set from outside: no test starts after it is set; the running one finishes.
    pub cancel: Option<Arc<AtomicBool>>,
    /// `al-runner debug` (ADR-048): the debugger of each test codeunit's session, attached after the install code ran.
    pub debugger: Option<MakeDebugger>,
    /// With `debugger`: the wall time the tests have spent stopped by it. The per-test time limit does not count it
    /// (ADR-048 decision 9).
    pub paused: Option<Arc<PauseClock>>,
    /// The run's stop for its hard memory limit (ADR-066 amendment 10, decision 6; `runtime::memory::Halt`): once set,
    /// the running test is stopped and no further test starts; the tests not reached are not run, with its reason.
    pub halt: Option<Arc<crate::runtime::memory::Halt>>,
}

/// The wall time a debugger kept the tests stopped: the debugger calls `stop` when it stops a test and `resume` when it
/// lets it go on; the watchdog of the time limit reads `total`, which counts a stop still going on.
#[derive(Debug)]
pub struct PauseClock {
    base: std::time::Instant,
    /// Nanoseconds stopped, of the stops that ended.
    total: AtomicU64,
    /// When the stop going on began, in nanoseconds after `base`, plus one; 0 while nothing is stopped.
    since: AtomicU64,
}

impl Default for PauseClock {
    fn default() -> Self {
        PauseClock {
            base: std::time::Instant::now(),
            total: AtomicU64::new(0),
            since: AtomicU64::new(0),
        }
    }
}

impl PauseClock {
    fn now(&self) -> u64 {
        u64::try_from(self.base.elapsed().as_nanos()).unwrap_or(u64::MAX)
    }

    pub fn stop(&self) {
        self.since.store(self.now().saturating_add(1), Ordering::SeqCst);
    }

    pub fn resume(&self) {
        let since = self.since.swap(0, Ordering::SeqCst);
        if since > 0 {
            self.total
                .fetch_add(self.now().saturating_sub(since - 1), Ordering::SeqCst);
        }
    }

    /// The time stopped so far, the stop going on included.
    pub fn total(&self) -> std::time::Duration {
        let since = self.since.load(Ordering::SeqCst);
        let ongoing = if since > 0 {
            self.now().saturating_sub(since - 1)
        } else {
            0
        };
        std::time::Duration::from_nanos(self.total.load(Ordering::SeqCst).saturating_add(ongoing))
    }
}

/// Makes the debugger of a session (`Hooks::debugger`).
pub type MakeDebugger = Arc<dyn Fn() -> Box<dyn al_vm::DebugHook> + Send + Sync>;

impl std::fmt::Debug for Hooks {
    fn fmt(&self, f: &mut std::fmt::Formatter<'_>) -> std::fmt::Result {
        f.debug_struct("Hooks")
            .field("on_test", &self.on_test.is_some())
            .field("on_start", &self.on_start.is_some())
            .field("on_phase", &self.on_phase.is_some())
            .field("cancel", &self.cancel.is_some())
            .field("debugger", &self.debugger.is_some())
            .field("halt", &self.halt.is_some())
            .finish()
    }
}

impl Hooks {
    /// Tells `on_phase` that `phase` starts, when `starts`; the moment, which the phase's time is measured from.
    pub fn phase_starts(&self, starts: bool, phase: Phase) -> std::time::Instant {
        if let (true, Some(h)) = (starts, &self.on_phase) {
            h(phase);
        }
        std::time::Instant::now()
    }
}

thread_local! {
    static CURRENT: RefCell<(Hooks, Vec<String>)> = RefCell::new((Hooks::default(), Vec::new()));
}

pub(crate) fn install(h: Hooks) {
    CURRENT.with(|c| *c.borrow_mut() = (h, Vec::new()));
}

/// Removes the hooks of this thread and returns the names of the tests already reported.
pub(crate) fn uninstall() -> Vec<String> {
    CURRENT.with(|c| std::mem::take(&mut *c.borrow_mut()).1)
}

pub(crate) fn reported() -> Vec<String> {
    CURRENT.with(|c| c.borrow().1.clone())
}

pub(crate) fn cancelled() -> bool {
    CURRENT.with(|c| c.borrow().0.cancel.as_ref().is_some_and(|f| f.load(Ordering::Relaxed)))
}

/// The reason of the tests not reached once the run stopped for its hard memory limit (`Hooks::halt`); `None` while
/// it runs on. On a test's thread only (a hook reads it there).
pub fn halted() -> Option<String> {
    CURRENT.with(|c| {
        c.borrow()
            .0
            .halt
            .as_ref()
            .filter(|h| h.is_set())
            .map(|h| h.reason().to_string())
    })
}

/// The flag of `Hooks::halt`, which the watchdog of a running test reads.
pub(crate) fn halt_flag() -> Option<Arc<AtomicBool>> {
    CURRENT.with(|c| c.borrow().0.halt.as_ref().map(|h| h.flag()))
}

/// The flag that stops the run (for a scratch run, whose one routine is stopped while it runs).
pub(crate) fn cancel_flag() -> Option<Arc<AtomicBool>> {
    CURRENT.with(|c| c.borrow().0.cancel.clone())
}

/// A debugger for a session and the clock of the time its tests are stopped.
pub(crate) type SessionDebugger = (Box<dyn al_vm::DebugHook>, Option<Arc<PauseClock>>);

/// A debugger for a test codeunit's session (`Hooks::debugger`), and the clock of the time its tests are stopped.
pub(crate) fn debugger() -> Option<SessionDebugger> {
    let (make, paused) = CURRENT.with(|c| {
        let c = c.borrow();
        (c.0.debugger.clone(), c.0.paused.clone())
    });
    make.map(|f| (f(), paused))
}

/// Tells the run's hook that a test is about to run.
pub(crate) fn starting(codeunit: u32, test: &str) {
    crate::crash::running(codeunit, test);
    let hook = CURRENT.with(|c| c.borrow().0.on_start.clone());
    if let Some(h) = hook {
        h(codeunit, test);
    }
}

pub(crate) fn wants_events() -> bool {
    CURRENT.with(|c| c.borrow().0.on_test.is_some())
}

pub(crate) fn report(e: TestEvent) {
    let hook = CURRENT.with(|c| {
        let mut c = c.borrow_mut();
        c.1.push(e.test.clone());
        c.0.on_test.clone()
    });
    if let Some(h) = hook {
        h(e);
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    use al_builtins::native::{AlError, ErrorFrame};

    /// Issue 9985: a frame names its object and routine; it has a place only where the program has the statement's
    /// source, and a frame of no object of the program is left out.
    #[test]
    fn a_frame_has_a_place_only_where_the_program_has_its_source() {
        let src = "codeunit 50300 ProbeLib\n{\n    procedure Boom()\n    begin\n        Error('boom');\n    end;\n}\n";
        let program = al_sema::lower::compile(
            vec![al_sema::workspace::AppSource {
                id: "a".into(),
                name: "a".into(),
                dependencies: vec![],
                files: vec![("src/Lib.al".into(), src.into())],
            }],
            &Default::default(),
        )
        .1
        .program;
        let object = (0..program.objects.heads().len())
            .find(|&i| program.objects.heads()[i].name == "ProbeLib")
            .unwrap();
        let routines = &program.objects.get(object).unwrap().routines;
        let routine = routines.iter().position(|r| r.name == "Boom").unwrap();
        let frame = |object: usize, pos: u32| ErrorFrame {
            object: object as u32,
            routine: routine as u32,
            pos,
        };
        let mut e = AlError::default();
        e.push_frame(frame(object, routines[routine].pos));
        e.push_frame(frame(object, al_ir::NO_POS));
        e.push_frame(frame(program.objects.heads().len(), 0));
        let frames = FrameAt::of_error(&program, &[7], &e);
        assert_eq!(frames.len(), 2, "{frames:?}");
        assert_eq!(
            (
                frames[0].object_kind,
                frames[0].object_id,
                frames[0].object_name.as_str(),
                frames[0].routine.as_str()
            ),
            (al_ir::ObjKind::Codeunit, Some(50300), "ProbeLib", "Boom")
        );
        let at = frames[0].at.as_ref().unwrap();
        assert_eq!((at.app, at.file.as_str(), at.line, at.column), (7, "src/Lib.al", 3, 5));
        assert_eq!(frames[1].at, None);
    }
}
