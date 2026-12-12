//! The host the command line gives a session (ADR-006): the clock of its run (one instant for every
//! session of the run, or the wall clock under `ALRUNNER_REAL_CLOCK`), and AL Runner's identity. The
//! core crates read both through `al-host`; only this crate touches the OS.
//!
//! Entry points: `SystemClock`, `RunClock` (the clock of a run, ADR-045: begun once per run, so per
//! request of a server, al-runner issue 8457), `set_files_dir`, `real_clock` (`ALRUNNER_REAL_CLOCK`,
//! read once per process), `host_perturbed` and `host_in_company` (a session's host on a given
//! `RunClock`), `DirFileSystem`.

use al_host::{AlRunnerIdentity, Clock, FileSystem, Host, SessionCulture};
use std::path::{Component, PathBuf};
use std::sync::OnceLock;
use std::time::{SystemTime, UNIX_EPOCH};

/// The wall clock, read at each read: the clock of [`RunClock::Wall`] (`ALRUNNER_REAL_CLOCK=1`).
pub struct SystemClock;

/// Milliseconds in a day.
const MS_PER_DAY: i64 = 86_400_000;

/// The time of day the run clock starts at, in ms after midnight UTC: 12:34:56.789 (ADR-045 amendment, 2026-11-15). Not a
/// round time, so a test that compares `Time` with a constant a person would write (noon) does not pass by chance.
pub const RUN_CLOCK_TIME_OF_DAY: i64 = ((12 * 60 + 34) * 60 + 56) * 1000 + 789;

/// Where the run clock starts when the wall clock reads `wall` (Unix milliseconds): [`RUN_CLOCK_TIME_OF_DAY`] of that UTC
/// day. The time of day is the same in every run, so an outcome that depends on `Time` (a generator seeded with
/// `Randomize(Time - 000000T)`, as `Any.SetDefaultSeed` and `LibraryRandom.Init` of Microsoft's test libraries do, or
/// a second boundary that `Format(Time)` crosses between two reads) does not depend on when the run began, and so not
/// on which other test codeunits a run selected (ADR-043 condition 1). The date stays the wall clock's, so `Today` is
/// today.
pub fn run_clock_start(wall: i64) -> i64 {
    wall.div_euclid(MS_PER_DAY) * MS_PER_DAY + RUN_CLOCK_TIME_OF_DAY
}

impl SystemClock {
    /// The wall clock, read now.
    pub fn wall() -> i64 {
        match SystemTime::now().duration_since(UNIX_EPOCH) {
            Ok(d) => d.as_millis() as i64,
            // A clock set before 1970: the same distance on the other side.
            Err(e) => -(e.duration().as_millis() as i64),
        }
    }
}

impl Clock for SystemClock {
    fn now_utc_millis(&self) -> i64 {
        SystemClock::wall()
    }
}

/// The clock of one run (ADR-045), begun once when the run begins ([`RunClock::begin`]) and read by every session of
/// the run, by the key of its install baseline and by the baseline's file. A run is one command line, or one request of
/// a server: a server kept past midnight begins its next request on the new day (al-runner issue 8457), and a request
/// that runs across midnight keeps the day it began.
///
/// The clock does not run with the wall: every session starts at the run's instant (the session adds 1 ms per read and
/// the time `Sleep` has waited, ADR-045, and keeps system stamps strictly increasing, see `al-host`). A clock that ran
/// with the wall would make an outcome depend on the load of the machine: `Item.OnModify` sets "Last Time Modified" to
/// `Time`, and `Format(xRec) <> Format(Rec)` is then true only when a second passed between the insert and the modify,
/// which decides whether Base Application's workflow subscriber runs. A clock that started at the wall time of the run's
/// beginning would make it depend on when the run began (ADR-045 amendment, 2026-10-19).
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum RunClock {
    /// Every session starts at this instant (Unix milliseconds).
    At(i64),
    /// `ALRUNNER_REAL_CLOCK=1`: the wall clock, read at each read.
    Wall,
}

impl RunClock {
    /// The clock of a run that begins now: [`run_clock_start`] of the wall clock, or the wall clock itself under
    /// `ALRUNNER_REAL_CLOCK`.
    pub fn begin() -> RunClock {
        if real_clock() {
            RunClock::Wall
        } else {
            RunClock::At(run_clock_start(SystemClock::wall()))
        }
    }

    /// The instant every session of the run starts at; `None` on the wall clock.
    pub fn start(self) -> Option<i64> {
        match self {
            RunClock::At(ms) => Some(ms),
            RunClock::Wall => None,
        }
    }
}

/// A clock that stands still at one instant.
pub struct FixedClock(pub i64);

impl Clock for FixedClock {
    fn now_utc_millis(&self) -> i64 {
        self.0
    }
}

/// The directory `--files-dir` named, if any. Set once at start-up.
static FILES_DIR: OnceLock<PathBuf> = OnceLock::new();

/// Makes the `File` data type use a real directory instead of memory (`--files-dir DIR`).
pub fn set_files_dir(dir: PathBuf) {
    let _ = FILES_DIR.set(dir);
}

/// The environment `--environment` named. Set once at start-up; the default is the probed SaaS-like sandbox.
static ENVIRONMENT: OnceLock<al_host::Environment> = OnceLock::new();

/// `--environment saas|onprem` (owner decision 2026-10-15, ADR-014 amendment).
pub fn set_environment(environment: al_host::Environment) {
    let _ = ENVIRONMENT.set(environment);
}

/// The session culture `--culture` names (al-runner issue 10456). The default is en-US, the culture the corpus runs
/// in (ADR-013); set once at start-up, and a server sets it per request.
static SESSION_CULTURE: std::sync::RwLock<Option<SessionCulture>> = std::sync::RwLock::new(None);

/// Sets the session culture of the run; `None`, and `en-US`, keep en-US.
pub fn set_culture(culture: Option<SessionCulture>) {
    let culture = culture.filter(|c| c.language != al_host::LCID_EN_US);
    if let Ok(mut w) = SESSION_CULTURE.write() {
        *w = culture;
    }
}

/// The session culture set by [`set_culture`].
pub fn culture() -> Option<SessionCulture> {
    #[cfg(test)]
    if let Some(set) = tests::CULTURE.with(std::cell::Cell::get) {
        return set;
    }
    SESSION_CULTURE.read().ok().and_then(|r| *r)
}

/// The session culture as text, for the install baseline key; `None` for en-US (a normal run's key is unchanged).
pub fn culture_text() -> Option<&'static str> {
    culture().map(SessionCulture::name)
}

/// The culture a `--culture` name names (al-runner issue 10456): the names `al_builtins::format::Region` pins, each
/// with the LCID of its culture from the same table. `zz-ZZ` is no culture, and every name that table does not have,
/// is refused. Both command lines call this, so the names and their LCIDs have one owner.
pub fn parse_culture(name: &str) -> Result<SessionCulture, String> {
    al_builtins::format::Region::parse(name)
        .and_then(|r| {
            r.lcid().map(|lcid| SessionCulture {
                name: r.name(),
                language: lcid,
            })
        })
        .ok_or_else(|| {
            format!(
                "`{name}` is not a culture with a measured behavior: de-DE, en-GB, fr-FR, ja-JP, da-DK, en-US, nl-NL, \
                 de-CH, it-IT, es-ES, es-ES_tradnl, sv-SE, nb-NO, de-AT (al-runner issue 10456)"
            )
        })
}

/// The server base address of the run (`--server-url`, ADR-042). A server sets it per request, so it is not set-once.
static SERVER_URL: std::sync::RwLock<Option<String>> = std::sync::RwLock::new(None);

/// Sets the server base address; `None` is the default of `al_host::DEFAULT_SERVER_URL`.
pub fn set_server_url(url: Option<String>) {
    if let Ok(mut w) = SERVER_URL.write() {
        *w = url;
    }
}

/// The server base address the system host answers `GetUrl` with, and whether it is the default.
pub fn server_url() -> (String, bool) {
    match SERVER_URL.read().ok().and_then(|r| r.clone()) {
        Some(u) => (u, false),
        None => (al_host::DEFAULT_SERVER_URL.to_string(), true),
    }
}

/// The environment of the system host, as text (a key of the install baseline on disk holds it).
pub fn environment_text() -> &'static str {
    match ENVIRONMENT.get().copied().unwrap_or_default() {
        al_host::Environment::Saas => "saas",
        al_host::Environment::OnPrem => "onprem",
    }
}

/// Whether `--files-dir` gave the `File` type a real directory: what a run reads from there is not part of any key.
pub fn uses_real_files() -> bool {
    FILES_DIR.get().is_some()
}

/// Whether the system host reads the wall clock as it goes (`ALRUNNER_REAL_CLOCK`) instead of standing at the instant
/// the run began. Read from the environment once per process: each environment read takes std's environment lock and
/// scans every entry, and nothing sets the variable while a run goes.
pub fn real_clock() -> bool {
    static ON: OnceLock<bool> = OnceLock::new();
    *ON.get_or_init(read_real_clock_env)
}

/// A setting of the process that a run reads and no key holds: what the run reads under it can differ from one run to
/// the next with the same inputs. A run under one keeps no install baseline (`runtime/baseline_key.rs`) and neither
/// takes nor records a login start (`login_start::run_gate`).
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub(crate) enum Unkeyed {
    /// The system host reads the wall clock as it goes ([`real_clock`]): a login that stamps the time it reads would
    /// hand a later session an earlier time.
    RealClock,
    /// `File` reads and writes a real directory ([`uses_real_files`]): code that reads a file another session wrote
    /// reads what no key holds.
    RealFiles,
}

impl Unkeyed {
    /// The setting as a report names it.
    pub(crate) fn reason(self) -> &'static str {
        match self {
            Unkeyed::RealClock => "the real clock (ALRUNNER_REAL_CLOCK)",
            Unkeyed::RealFiles => "a real files directory (--files-dir)",
        }
    }
}

/// The first setting of the process no key holds ([`Unkeyed`]), the one check of the install baseline cache and the
/// login starts.
pub(crate) fn unkeyed() -> Option<Unkeyed> {
    #[cfg(test)]
    if let Some(set) = UNKEYED.with(std::cell::Cell::get) {
        return set;
    }
    if real_clock() {
        Some(Unkeyed::RealClock)
    } else if uses_real_files() {
        Some(Unkeyed::RealFiles)
    } else {
        None
    }
}

#[cfg(test)]
thread_local! {
    /// While `Some`, [`unkeyed`] answers it on this thread: both settings are read once per process, so a test sets
    /// them here.
    pub(crate) static UNKEYED: std::cell::Cell<Option<Option<Unkeyed>>> = const { std::cell::Cell::new(None) };
}

/// The one read of `ALRUNNER_REAL_CLOCK` from the environment, for [`real_clock`].
fn read_real_clock_env() -> bool {
    #[cfg(test)]
    tests::REAL_CLOCK_READS.fetch_add(1, std::sync::atomic::Ordering::Relaxed);
    std::env::var_os("ALRUNNER_REAL_CLOCK").is_some()
}

/// The company name the run answers `CompanyName()` with when the run has no restored company (a lane of Microsoft's
/// recipe names one, for example `Empty Company`). `None` keeps AL Runner's identity.
static COMPANY_NAME: std::sync::RwLock<Option<String>> = std::sync::RwLock::new(None);

/// Sets the company name of the run; `None` is the default of [`AlRunnerIdentity`].
pub fn set_company_name(name: Option<String>) {
    if let Ok(mut w) = COMPANY_NAME.write() {
        *w = name;
    }
}

/// The company name set by [`set_company_name`].
pub fn company_name() -> Option<String> {
    COMPANY_NAME.read().ok().and_then(|r| r.clone())
}

/// The companies of the run's database (`--companies`, ADR-046 decision 2). The default is one company.
static COMPANIES: std::sync::RwLock<al_host::Companies> = std::sync::RwLock::new(al_host::Companies::One);

/// Sets the companies of the run.
pub fn set_companies(companies: al_host::Companies) {
    if let Ok(mut w) = COMPANIES.write() {
        *w = companies;
    }
}

/// The companies set by [`set_companies`].
pub fn companies() -> al_host::Companies {
    COMPANIES.read().map(|r| r.clone()).unwrap_or_default()
}

/// The wall clock under a variant of a stability run (ADR-058 `clock.date`, `clock.timeOfDay`): its date moved and its
/// time of day set; the step per read stays the session's.
pub struct PerturbedClock(pub crate::stability::Perturb);

impl Clock for PerturbedClock {
    fn now_utc_millis(&self) -> i64 {
        self.0.clock_ms(SystemClock::wall())
    }
}

/// The host of a session of a run whose clock is `clock`: AL Runner's identity, on the file system the command line
/// chose (memory, unless `--files-dir` named a directory), in the run's company and environment, with the host values of
/// a stability variant (ADR-058): clock, seeds, clock step, identity and company. The default
/// [`Perturb`](crate::stability::Perturb) moves nothing.
pub fn host_perturbed(clock: RunClock, p: &crate::stability::Perturb) -> Host {
    let company = p.company_name.clone().or_else(company_name);
    let mut host = host_in_company_perturbed(clock, company.as_deref(), p);
    if p.host_seed.is_some() || p.guid_seed.is_some() {
        // `guid.seed` is its own host value in a variant: moving one seed leaves the other at a normal run's.
        host.random_seed = p.host_seed.unwrap_or(al_host::DEFAULT_RANDOM_SEED);
        host.guid_seed = Some(p.guid_seed.unwrap_or(al_host::DEFAULT_RANDOM_SEED));
    }
    if let Some(step) = p.step_ms {
        host.clock_step_ms = step;
    }
    host.with_identity_overrides(p.identity.clone())
}

/// [`host_perturbed`] with the company name given instead of read from the run setting.
pub fn host_in_company(clock: RunClock, company: Option<&str>) -> Host {
    host_in_company_perturbed(clock, company, &Default::default())
}

fn host_in_company_perturbed(clock: RunClock, company: Option<&str>, p: &crate::stability::Perturb) -> Host {
    let host = match (clock, p.moves_clock()) {
        (RunClock::At(ms), false) => Host::new(FixedClock(ms), AlRunnerIdentity),
        (RunClock::At(ms), true) => Host::new(FixedClock(p.clock_ms(ms)), AlRunnerIdentity),
        (RunClock::Wall, false) => Host::new(SystemClock, AlRunnerIdentity),
        (RunClock::Wall, true) => Host::new(PerturbedClock(p.clone()), AlRunnerIdentity),
    };
    let host = match company {
        Some(c) => host.in_company(c),
        None => host,
    };
    let host = host.with_companies(companies());
    // A cell of the `environment` matrix axis (ADR-058 section 3) names its own; else the run's.
    let host = host.in_environment(
        p.environment
            .unwrap_or_else(|| ENVIRONMENT.get().copied().unwrap_or_default()),
    );
    // `--culture` (al-runner issue 10456): the session's language and locale, en-US unless the run set one.
    let host = match culture() {
        Some(c) => host.with_culture(c),
        None => host,
    };
    let host = host.with_server_url(&server_url().0);
    match FILES_DIR.get() {
        Some(dir) => host.with_files(DirFileSystem::new(dir.clone())),
        None => host,
    }
}

/// Files in one directory. AL paths are taken as relative to it, with `/` or `\` as separators;
/// a path that is absolute or climbs out with `..` names no file (the run cannot touch anything
/// outside the directory the user opted into).
pub struct DirFileSystem {
    root: PathBuf,
    /// [`FileSystem::change_count`].
    changes: u64,
}

impl DirFileSystem {
    pub fn new(root: PathBuf) -> DirFileSystem {
        DirFileSystem { root, changes: 0 }
    }

    fn resolve(&self, path: &str) -> Option<PathBuf> {
        // A leading backslash is the root of the Windows-style `\TEMP\` path AL code gets from TemporaryPath(); it names the files
        // directory's own root. A leading `/` still names no file.
        let rel = PathBuf::from(path.strip_prefix('\\').unwrap_or(path).replace('\\', "/"));
        let mut out = self.root.clone();
        for c in rel.components() {
            match c {
                Component::Normal(p) => out.push(p),
                Component::CurDir => {}
                _ => return None,
            }
        }
        (out != self.root).then_some(out)
    }
}

impl FileSystem for DirFileSystem {
    fn read(&self, path: &str) -> Option<Vec<u8>> {
        std::fs::read(self.resolve(path)?).ok()
    }
    fn write(&mut self, path: &str, bytes: &[u8]) -> Result<(), String> {
        self.changes += 1;
        let p = self
            .resolve(path)
            .ok_or_else(|| format!("`{path}` is outside the files directory"))?;
        if let Some(parent) = p.parent() {
            std::fs::create_dir_all(parent).map_err(|e| e.to_string())?;
        }
        std::fs::write(p, bytes).map_err(|e| e.to_string())
    }
    fn exists(&self, path: &str) -> bool {
        self.resolve(path).is_some_and(|p| p.is_file())
    }
    fn remove(&mut self, path: &str) -> bool {
        self.changes += 1;
        self.resolve(path).is_some_and(|p| std::fs::remove_file(p).is_ok())
    }
    fn changed(&self) -> bool {
        self.changes > 0
    }
    fn change_count(&self) -> Option<u64> {
        Some(self.changes)
    }
    /// A folder the user put into the files directory: File.Create and File.Open into a subfolder of TemporaryPath() that
    /// does not exist fail (al-builtins file.rs `missing_folder`).
    fn dir_exists(&self, path: &str) -> bool {
        self.resolve(path).is_some_and(|p| p.is_dir())
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    // While `Some`, [`culture`] answers it on this thread: the setting is read once per process, so a test sets it here.
    thread_local! {
        pub(super) static CULTURE: std::cell::Cell<Option<Option<SessionCulture>>> = const { std::cell::Cell::new(None) };
    }

    /// How often [`read_real_clock_env`] asked the environment.
    pub(super) static REAL_CLOCK_READS: std::sync::atomic::AtomicUsize = std::sync::atomic::AtomicUsize::new(0);

    #[test]
    fn the_run_clock_starts_at_12_34_56_789_utc_of_the_wall_clocks_day() {
        // 2026-10-19T00:00:00.000Z, and the start 12:34:56.789 later.
        let midnight = 1_792_368_000_000;
        let start = midnight + 45_296_789;
        // From 2026-10-19T23:20:55.239Z, from midnight and from the last ms of that day.
        assert_eq!(run_clock_start(1_792_452_055_239), start);
        assert_eq!(run_clock_start(midnight), start);
        assert_eq!(run_clock_start(midnight + MS_PER_DAY - 1), start);
        // The next day starts its own.
        assert_eq!(run_clock_start(midnight + MS_PER_DAY), start + MS_PER_DAY);
        // Before 1970: the day is still the one the instant lies in.
        assert_eq!(run_clock_start(-1), -MS_PER_DAY + 45_296_789);
    }

    #[test]
    fn a_named_company_is_what_company_name_answers() {
        assert_eq!(
            host_in_company(RunClock::At(0), None).identity.company_name(),
            "CRONUS International Ltd."
        );
        assert_eq!(
            host_in_company(RunClock::At(0), Some("Empty Company"))
                .identity
                .company_name(),
            "Empty Company"
        );
    }

    /// `--culture de-DE` (al-runner issue 10456): every session of the run gets the session language and locale 1031,
    /// and the default stays en-US.
    #[test]
    fn a_session_culture_reaches_the_sessions_host() {
        assert_eq!(host_in_company(RunClock::At(0), None).identity.global_language(), 1033);
        CULTURE.with(|c| c.set(Some(Some(SessionCulture::DE_DE))));
        let host = host_in_company(RunClock::At(0), None);
        // The culture sets the session language; the profile locale stays the identity's (1033). The session itself
        // reports the culture's LCID as its locale (`Session::session_locale`, 1031/1031), which
        // `session_settings_init_reports_the_measured_culture_locale` pins at the VM level.
        assert_eq!(host.identity.global_language(), 1031);
        assert_eq!(host.identity.locale_id(), al_host::LCID_EN_US);
        assert_eq!(al_builtins::culture::locale_id("de-DE"), Some(1031));
        assert_eq!(culture_text(), Some("de-DE"));
        CULTURE.with(|c| c.set(Some(None)));
        assert_eq!(host_in_company(RunClock::At(0), None).identity.global_language(), 1033);
        assert_eq!(culture_text(), None);
        CULTURE.with(|c| c.set(None));
    }

    /// `--culture` (al-runner issue 10456): every region the corpus pins is a culture, with the LCID of its culture;
    /// `zz-ZZ` is no culture and an unknown name refuses.
    #[test]
    fn every_pinned_region_is_a_culture_with_its_lcid() {
        for (name, lcid) in [
            ("de-DE", 1031),
            ("en-GB", 2057),
            ("fr-FR", 1036),
            ("ja-JP", 1041),
            ("da-DK", 1030),
            ("en-US", 1033),
            ("nl-NL", 1043),
            ("de-CH", 2055),
            ("it-IT", 1040),
            ("es-ES", 3082),
            ("es-ES_tradnl", 1034),
            ("sv-SE", 1053),
            ("nb-NO", 1044),
            ("de-AT", 3079),
        ] {
            let c = parse_culture(name).unwrap();
            assert_eq!((c.name(), c.language), (name, lcid), "{name}");
            let host = host_in_company(RunClock::At(0), None).with_culture(c);
            // The culture sets the session language; the profile locale stays the identity's. The session reports the
            // culture's LCID as its locale where a probe measured it: de-DE only (1031/1031).
            assert_eq!(host.identity.global_language(), lcid, "{name}");
            assert_eq!(host.identity.locale_id(), al_host::LCID_EN_US, "{name}");
            assert_eq!(
                al_builtins::culture::locale_id(name),
                (name == "de-DE").then_some(1031),
                "{name}"
            );
            // en-US is the default and sets no culture.
            let expected = (lcid != al_host::LCID_EN_US).then_some(c);
            assert_eq!(host.session_culture, expected, "{name}");
        }
        assert!(parse_culture("zz-ZZ").unwrap_err().contains("10456"));
        assert!(parse_culture("ru-RU").unwrap_err().contains("10456"));
    }

    #[test]
    fn the_directory_file_system_keeps_files_under_its_root_only() {
        let dir = tempfile::tempdir().unwrap();
        let mut fs = DirFileSystem::new(dir.path().to_path_buf());
        fs.write("a/b.txt", b"hi").unwrap();
        assert_eq!(std::fs::read(dir.path().join("a/b.txt")).unwrap(), b"hi");
        assert_eq!(fs.read("a\\b.txt").unwrap(), b"hi");
        assert!(fs.exists("a/b.txt") && !fs.exists("a"));
        assert!(fs.write("../escape.txt", b"x").is_err());
        assert!(fs.write("/abs.txt", b"x").is_err());
        assert!(!fs.exists("../escape.txt"));
        assert!(fs.remove("a/b.txt") && !fs.remove("a/b.txt"));
    }

    #[test]
    fn the_system_clock_is_after_2024_and_does_not_run_backwards() {
        let c = SystemClock;
        let (a, b) = (c.now_utc_millis(), c.now_utc_millis());
        assert!(a > 1_704_067_200_000, "{a}");
        assert!(b >= a);
    }

    /// Red before the fix: every read of the clock (one per stamped record insert, 2.7M in one run of a large app) read
    /// `ALRUNNER_REAL_CLOCK` from the environment, which takes std's environment lock and scans every entry.
    #[test]
    fn the_real_clock_switch_is_read_from_the_environment_once() {
        let c = SystemClock;
        for _ in 0..1_000 {
            c.now_utc_millis();
            real_clock();
        }
        let reads = REAL_CLOCK_READS.load(std::sync::atomic::Ordering::Relaxed);
        assert!(reads <= 1, "the environment was read {reads} times");
    }

    /// Red before the fix: the clock followed the wall, so a run on a loaded machine saw other
    /// times than one on a quiet machine.
    #[test]
    fn the_clock_of_a_run_stands_still() {
        let host = host_in_company(RunClock::begin(), None);
        let c = &host.clock;
        let a = c.now_utc_millis();
        std::thread::sleep(std::time::Duration::from_millis(30));
        assert_eq!(c.now_utc_millis(), a);
    }
}
