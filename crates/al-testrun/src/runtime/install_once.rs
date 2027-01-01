//! The install code of the apps under test for a test codeunit that starts from no install baseline (no dependency app,
//! or no selected test can observe the baseline, `observe.rs`). Publishing the app runs it once, in a session of its own
//! (`blocked.rs` `run_install_codeunits`).
//!
//! The install code of the apps under test for a test codeunit that starts from no install baseline
//! (al-runner issue 8144, ADR-046 amendment 2026-11-15): `run_installs_in` (in the codeunit's
//! session) and `start_installed` (run once per run in a session of its own, shared by every test
//! thread through `RunInstalls` in `Unit` and `Scratch`, frozen with `Baseline::freeze`; again for
//! other texts of the resource files it read; the codeunit's session restores what
//! `Session::install_left` returned; when that is an error the session the install code ran in becomes
//! the first codeunit's session and every later codeunit runs the install code itself).
//! `installs_for` is the install step of `run_codeunit_inner`. `begin_pass` and `end_run` set and
//! clear the entries' resource texts; `end_run` also gives the first reason noted that the install's run cannot be
//! shared (`Rerun`, the `--timings` line). Entry points: `installs_for`, `run_installs_in`, `RunInstalls`, `begin_pass`,
//! `end_run`.
use super::*;

/// Runs the install code of the apps under test in `session`, as the codeunit's session does when no install baseline ran
/// it: the tables of the routines that could not run, and why. `installs` counts the run.
pub(super) fn run_installs_in(
    lowered: &Lowered,
    session: &mut Session,
    scratch: &Scratch,
) -> Vec<al_vm::SkippedInstall> {
    let installs = &scratch.installs;
    // As the baseline does (`baseline::run_traced`, ADR-046 amendment 4): the corpus CI database's session company is an
    // evaluation company.
    if session.engine.test_data.is_none() && session.companies().len() > 1 {
        session.mark_evaluation_company();
    }
    installs.runs.fetch_add(1, std::sync::atomic::Ordering::Relaxed);
    session.set_install_scope(true);
    let skipped = run_install_codeunits(lowered, session, scratch.perturb.install_order);
    session.set_install_scope(false);
    // The rows carry what the install code used (`Session::mark_tables_written_by`): the session, and a capture of it, start
    // with no hit of it.
    al_builtins::assumptions::clear_hits();
    skipped
}

/// What the install step of a codeunit's session ([`installs_for`]) reads of the install baseline the session starts
/// from. Unlike the baseline, any thread may read it: the login replay check's twin repeats the step on a thread of its
/// own (`run.rs` `Steps::twin`).
#[derive(Clone, Copy)]
pub(super) enum FromBaseline<'a> {
    /// The session starts from no baseline.
    NoBaseline,
    /// The install codeunits ran on the baseline: the routines that could not run (`Baseline::workspace_installs`).
    Installed(&'a [al_vm::SkippedInstall]),
    /// A baseline the install codeunits did not run on.
    NotInstalled,
}

impl<'a> FromBaseline<'a> {
    /// What the install step reads of `baseline`.
    pub(super) fn of(baseline: Option<&'a al_vm::Baseline>) -> FromBaseline<'a> {
        match baseline {
            None => FromBaseline::NoBaseline,
            Some(b) => b
                .workspace_installs
                .as_deref()
                .map_or(FromBaseline::NotInstalled, FromBaseline::Installed),
        }
    }
}

/// What publishing the app does first for a test codeunit's `session`: run its install codeunits, then commit. Returns the
/// routines that could not run. With an install baseline that ran them, the session started from it; a session that starts
/// from no baseline takes what they left from their run once per run ([`start_installed`]); one that starts from a
/// baseline they did not run on runs them on that baseline.
pub(super) fn installs_for(
    lowered: &Lowered,
    session: &mut Session,
    baseline: FromBaseline,
    scratch: &Scratch,
    execute: bool,
    observed: bool,
    as_made_here: bool,
) -> Vec<al_vm::SkippedInstall> {
    match baseline {
        FromBaseline::Installed(skipped) => skipped.to_vec(),
        FromBaseline::NoBaseline => start_installed(lowered, session, scratch, execute, observed, as_made_here)
            .unwrap_or_else(|| run_installs_in(lowered, session, scratch)),
        FromBaseline::NotInstalled => run_installs_in(lowered, session, scratch),
    }
}

/// What the install code left for the codeunits of one run, shared by every test thread of the run ([`start_installed`]).
/// The run makes one (`corpus.rs`) and hands it to each codeunit (`Unit`, `Scratch`); it ends with the run.
#[derive(Default)]
pub(crate) struct RunInstalls {
    /// What the logins of other sessions left on the installed data (`login_settled.rs`).
    pub(super) logins: super::login_settled::RunLogins,
    /// The company the run builds before its tests (`RunOptions::company_data`), which a replay builds too.
    company: Option<crate::company_data::CompanyData>,
    /// What the install code left the last time it ran for the run. Held while the install code runs, so that a second
    /// thread waits for it instead of running it too.
    kept: std::sync::Mutex<Option<Installed>>,
    /// How many times the install code ran for the run's codeunits (`Phases::install_runs`).
    runs: std::sync::atomic::AtomicUsize,
    /// The first reason noted that the install's run cannot be shared with a codeunit of the run, by whichever thread
    /// noted one first; the first codeunit notes one too ([`start_installed`]; `Phases::install_rerun`).
    rerun: std::sync::OnceLock<Rerun>,
}

/// Why the install code ran again for a test codeunit instead of the codeunit's session starting from what it left on
/// its last run for the run: the first term of [`start_installed`] that fails, in the order it tries them. A diagnostic
/// only: the `--timings` line of the first one names it (a shape whose install never shares is read from it).
#[derive(Clone, Copy, Debug, PartialEq)]
enum Rerun {
    /// A scratch run (`execute`).
    Scratch,
    /// A run that follows the code it runs (coverage, the impact trace, `--explain`, the profiler).
    FollowsCode,
    /// The codeunit's session is made otherwise than the session of the last run ([`Key`]).
    Key,
    /// The texts of the resource files the last run read differ now (`TextsRead::same_now`).
    TextsRead,
    /// Files on a real folder (`--files-dir`): the install code does not run in a session of its own.
    FilesDir,
    /// The install code left this session field other than a new session holds it (`Session::install_left`).
    Left(&'static str),
    /// Its data cannot be frozen for every thread (`Baseline::freeze`).
    Freeze,
}

impl Rerun {
    /// The reason, for the `--timings` line.
    fn describe(self) -> String {
        match self {
            Rerun::Scratch => "a scratch run".into(),
            Rerun::FollowsCode => "the run follows the code it runs".into(),
            Rerun::Key => "another session key than its last run's".into(),
            Rerun::TextsRead => "other texts of the resource files it read".into(),
            Rerun::FilesDir => "files on a real folder".into(),
            Rerun::Left(field) => format!("it left `{field}` not as a new session holds it"),
            Rerun::Freeze => "its data cannot be frozen for every thread".into(),
        }
    }
}

impl RunInstalls {
    pub(super) fn of(company: Option<crate::company_data::CompanyData>) -> RunInstalls {
        RunInstalls {
            company,
            ..Default::default()
        }
    }

    /// The install run of the run once more, aside, with `at_point` where BC logs in (`login_points.rs`): what it left;
    /// `None`: nothing to replay, or the run stopped meanwhile.
    pub(super) fn replay(
        &self,
        (engine, lowered): (&std::sync::Arc<Engine>, &Lowered),
        scratch: &Scratch,
        at_point: &mut dyn FnMut(&mut Session),
    ) -> Option<al_vm::Baseline> {
        let (company, perturb) = (self.company.as_ref(), &scratch.perturb);
        let run = crate::baseline::run_with_points(
            engine,
            lowered,
            false,
            company,
            perturb,
            scratch.clock,
            crate::events::halt_flag(),
            Some(at_point),
        )?;
        crate::events::halted().is_none().then_some(run.baseline)
    }

    /// Keeps `why` when it is the first reason noted in the run.
    fn note(&self, why: Rerun) {
        let _ = self.rerun.set(why);
    }
}

/// What the install code left the last time it ran for a run ([`start_installed`]).
struct Installed {
    /// The engine it ran on (`Engine::uid`) and how the codeunit's session was set up.
    key: Key,
    /// The resource files it read (`Session::resource_reads`) and the digests of their texts when it ran.
    read: al_vm::TextsRead,
    /// What a codeunit's session starts from. An error: why it starts from nothing (the install code left state a new
    /// session does not start from, `Session::install_left`, or data that cannot be shared between threads,
    /// `Baseline::freeze`); each codeunit's session then runs the install code itself, as on a run without this path.
    /// The run keeps that verdict while the key and the texts of the resource files the install code read stay the
    /// same.
    left: Result<Left, Rerun>,
}

impl Installed {
    /// Why a codeunit's session made with `key` does not start from what this run of the install code left: the first
    /// failing term, `Key`, `TextsRead`, then why the run left nothing to start from; `None`: it starts from it.
    fn rerun_why(&self, key: &Key, engine: &Engine) -> Option<Rerun> {
        if self.key != *key {
            return Some(Rerun::Key);
        }
        if !self.read.same_now(engine) {
            return Some(Rerun::TextsRead);
        }
        self.left.as_ref().err().copied()
    }
}

/// What [`Installed`] hands to each codeunit's session.
struct Left {
    /// The data it left, with the routines that could not run (`Baseline::workspace_installs`), frozen for every thread
    /// (`Baseline::freeze`, ADR-069).
    data: al_vm::SharedBaseline,
    /// The install rows the session had (`Baseline::install_rows`, which a thawed baseline does not hold).
    install_rows: BTreeSet<u32>,
    /// The rest the install code left (`Session::install_left`).
    rest: al_vm::InstallLeft,
}

/// Everything a codeunit's session is made from besides the program, the same for every codeunit of a run.
#[derive(PartialEq)]
pub(super) struct Key {
    engine: u64,
    clock: crate::host::RunClock,
    perturb: crate::stability::Perturb,
    run_seed: crate::seed::RunSeed,
    flags: super::session_flags::SessionFlags,
}

impl Key {
    pub(super) fn of(engine: &Engine, scratch: &Scratch) -> Key {
        Key {
            engine: engine.uid,
            clock: scratch.clock,
            perturb: scratch.perturb.clone(),
            run_seed: scratch.run_seed,
            flags: scratch.flags,
        }
    }
}

/// The start of a pass: its entry's resource texts (`Engine::resource_overrides`), of which [`start_installed`] compares
/// those of the files the install code read. Returns the [`resources_digest`] of the texts as installed, where
/// `NavApp.GetResourceAsText` reads them (`PassTime::resources_hash`).
pub(super) fn begin_pass(engine: &Engine, resources: &al_vm::ResourceOverrides) -> Option<[u8; 32]> {
    let mut o = engine.resource_overrides.write().ok()?;
    o.clone_from(resources);
    Some(resources_digest(&o))
}

/// The digest of the resource texts `o` puts in force, as the serve protocol gives it (`resourcesHash`): SHA-256 over
/// the (name, text) pairs of every app, an app's files replaced by the same text counting once, sorted by the bytes of
/// the name (UTF-8) and then of the text; each pair as the u64 little-endian byte length of the name, the name, the
/// u64 little-endian byte length of the text, the text. No texts: the digest of nothing.
pub(crate) fn resources_digest(o: &al_vm::ResourceOverrides) -> [u8; 32] {
    use sha2::{Digest, Sha256};
    let mut pairs: Vec<(&[u8], &[u8])> = o
        .values()
        .flat_map(|files| files.iter())
        .map(|(n, t)| (n.as_bytes(), t.as_slice()))
        .collect();
    pairs.sort_unstable();
    pairs.dedup();
    let mut h = Sha256::new();
    for (name, text) in pairs {
        for part in [name, text] {
            h.update((part.len() as u64).to_le_bytes());
            h.update(part);
        }
    }
    h.finalize().into()
}

/// What [`end_run`] gives of a run's install code.
pub(super) struct RunEnd {
    /// How many times the install code ran for the run's codeunits (`Phases::install_runs`).
    pub(super) runs: usize,
    /// The first reason noted that its run cannot be shared, described (`Phases::install_rerun`); `None`: none was.
    pub(super) rerun: Option<String>,
}

/// The end of a run's passes: the resource texts of its entries are not the next run's.
pub(super) fn end_run(engine: &Engine, installs: &RunInstalls) -> RunEnd {
    if let Ok(mut o) = engine.resource_overrides.write() {
        o.clear();
    }
    RunEnd {
        runs: installs.runs.load(std::sync::atomic::Ordering::Relaxed),
        rerun: installs.rerun.get().map(|r| r.describe()),
    }
}

/// The install code of the apps under test runs once per run, not once per test codeunit (al-runner issue 8144), in a
/// session of its own, as publishing the app runs it (corpus:"LT BF Install Tests"/InstallLog_RowsOfThisApp_InIdOrder; the install baseline does the same,
/// `baseline.rs`). `session`, the codeunit's new session, starts from what it left: the data (`Baseline`) and the rest
/// `Session::install_left` names (language, WorkDate, clock and the counters a later read compares with), which it returns
/// only when every other field of that session still holds what a new session holds. Returned are the routines that could
/// not run, as [`run_installs_in`] returns them. Only for a codeunit whose session starts from no install baseline, as the
/// session the install code runs in here does.
///
/// It runs again for a codeunit whose texts (an entry's, ADR-028 decision 11) of the resource files its last run read
/// differ from those that run read. `None` (the caller runs it in `session`): a scratch run (`execute`), a run that
/// follows the code it runs per codeunit (coverage, the impact trace, `--explain`, the profiler), and install code that left
/// more than `Session::install_left` carries, but for the codeunit whose call ran it:
///
/// for that codeunit, the session the install code ran in becomes its session, if `as_made_here`: the caller made
/// `session` as [`install`] makes its own (`Session::with_host` on the same host, the session flags, no code run), so it
/// is the session the caller would have run the install code in. A run in which no codeunit can start from what the
/// install code left thus runs it once per codeunit, as a run without this path does, unless single instances of an
/// earlier codeunit moved into the codeunit whose call ran it (`as_made_here` false, the strict-order lane): that
/// codeunit then runs it once more in its own session. Otherwise install count and CPU stay as on such a run; wall time
/// does not: this call holds `kept` while the install code runs, so with as many test threads as codeunits the others
/// wait and then each runs it, two install times in a row where a run without this path takes one.
fn start_installed(
    lowered: &Lowered,
    session: &mut Session,
    scratch: &Scratch,
    execute: bool,
    observed: bool,
    as_made_here: bool,
) -> Option<Vec<al_vm::SkippedInstall>> {
    let follows_code = session.notes_code_run() || observed || crate::profiling::active();
    if let Some(why) = (execute.then_some(Rerun::Scratch)).or_else(|| follows_code.then_some(Rerun::FollowsCode)) {
        scratch.installs.note(why);
        return None;
    }
    let engine = session.engine.clone();
    let key = Key::of(&engine, scratch);
    // A panic in the install code leaves the slot as it was (it is set only after the install returned).
    let mut kept = scratch
        .installs
        .kept
        .lock()
        .unwrap_or_else(std::sync::PoisonError::into_inner);
    // Nothing kept: the run's first run of the install code, which is no rerun.
    let stale = match kept.as_ref().map(|i| i.rerun_why(&key, &engine)) {
        None => true,
        Some(Some(why @ (Rerun::Key | Rerun::TextsRead))) => {
            scratch.installs.note(why);
            true
        }
        Some(_) => false,
    };
    if stale {
        let (made, ran_in) = install(lowered, &engine, scratch, key);
        *kept = Some(made);
        if let (Some((own, skipped)), true) = (ran_in, as_made_here) {
            drop(kept);
            *session = own;
            return Some(skipped);
        }
    }
    let left = match &kept.as_ref().expect("kept or made just now").left {
        Ok(left) => left,
        Err(why) => {
            scratch.installs.note(*why);
            return None;
        }
    };
    let mut data = left.data.thaw(Some(&engine));
    data.install_rows = Some(left.install_rows.clone());
    let rest = left.rest.clone();
    drop(kept);
    session.restore_install_left(&data, &rest);
    data.workspace_installs
}

/// The session the install code ran in, with the routines that could not run, when it left more than
/// `Session::install_left` carries; nothing was done to it after the install code returned.
type RanIn = Option<(Session, Vec<al_vm::SkippedInstall>)>;

/// Runs the install code in a session of its own, made as the codeunit's session is (`run.rs` `run_codeunit_inner`).
fn install(lowered: &Lowered, engine: &Arc<Engine>, scratch: &Scratch, key: Key) -> (Installed, RanIn) {
    let mut host = crate::host::host_perturbed(scratch.clock, &scratch.perturb);
    host.run_seed = scratch.run_seed.seed;
    // Files on a real folder (`--files-dir`) outlive the session: a write of this run would be seen by the codeunits'
    // own install runs, so it runs only on the session's own in-memory files.
    if !host.files.in_memory() {
        let none = Installed {
            key,
            read: Default::default(),
            left: Err(Rerun::FilesDir),
        };
        return (none, None);
    }
    let mut s = Session::with_host(engine.clone(), host);
    scratch.flags.apply(&mut s);
    let skipped = run_installs_in(lowered, &mut s, scratch);
    let read = al_vm::TextsRead::now(s.resource_reads(), engine);
    // Before the capture, which commits and clears part of what the check reads.
    let rest = match s.install_left() {
        Ok(rest) => rest,
        Err(field) => {
            let installed = Installed {
                key,
                read,
                left: Err(Rerun::Left(field)),
            };
            return (installed, Some((s, skipped)));
        }
    };
    let mut data = s.capture_baseline();
    data.workspace_installs = Some(skipped);
    let left = data.freeze().map_err(|_| Rerun::Freeze).map(|data| Left {
        data,
        install_rows: s.install_rows(),
        rest,
    });
    let installed = Installed { key, read, left };
    (installed, None)
}

#[cfg(test)]
mod tests {
    use super::{RunInstalls, resources_digest};
    use std::sync::Arc;

    /// A run that stopped at its hard memory limit stops the install code of its replay too (ADR-066 amendment 10,
    /// decision 6), and nothing is read of a replay that did not end. Without the stop this test never ends.
    #[test]
    fn a_stopped_run_stops_the_install_code_of_its_replay() {
        let main =
            "codeunit 60950 Inst { Subtype = Install; trigger OnInstallAppPerCompany() begin while true do; end; }";
        let (engine, lowered) = super::super::app_outcomes_tests::compiled_apps(&[("main", &[], main)], &[]);
        let scratch = super::super::Scratch::new(crate::host::RunClock::At(1_792_101_623_000));
        let halt = Arc::new(super::super::memory::Halt::new("the memory limit".into()));
        halt.set("stopped".into());
        crate::events::install(crate::events::Hooks {
            halt: Some(halt),
            ..Default::default()
        });
        let left = RunInstalls::default().replay((&engine, &lowered), &scratch, &mut |_| ());
        crate::events::install(Default::default());
        assert!(left.is_none());
    }

    fn hex(d: [u8; 32]) -> String {
        d.iter().map(|b| format!("{b:02x}")).collect()
    }

    /// The digest is of the texts as installed: two apps under test whose file of one name the entry replaced count it
    /// once, in any order of the apps, and no texts give the digest of nothing.
    #[test]
    fn the_digest_counts_a_text_two_apps_hold_once_and_none_is_the_empty_digest() {
        let files = |pairs: &[(&str, &str)]| {
            Arc::new(
                pairs
                    .iter()
                    .map(|(n, t)| (n.to_string(), t.as_bytes().to_vec()))
                    .collect::<Vec<_>>(),
            )
        };
        let one = [(0, files(&[("other.txt", "x"), ("active.txt", "M0001")]))]
            .into_iter()
            .collect();
        let two = [
            (3, files(&[("active.txt", "M0001")])),
            (1, files(&[("other.txt", "x"), ("active.txt", "M0001")])),
        ]
        .into_iter()
        .collect();
        let want = "b589aa5cbb6f0ba8c1defc2884eb82e47aeba964108a4736a440d004ccd51acd";
        assert_eq!(hex(resources_digest(&one)), want);
        assert_eq!(hex(resources_digest(&two)), want);
        assert_eq!(
            hex(resources_digest(&Default::default())),
            "e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855"
        );
    }
}
