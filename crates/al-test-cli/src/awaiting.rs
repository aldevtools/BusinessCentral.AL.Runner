//! `--awaiting-assumptions [--summary]`: the assumptions that wait for a corpus pin (`Info::awaiting` in
//! `al-builtins/src/assumptions.rs`; one entry per file in `al-builtins/src/assumptions/<id>.rs`), checked against the
//! pinned corpus.
//!
//! An awaited case is a key, not a path: a pending citation (`corpus-pr<N>:"<test codeunit>"`, `/<test>` for one
//! test, `<kind>:"<object>"` for a file without a test codeunit; `citation.rs`) or `must-not-compile:<stem>` (`mnc.rs`);
//! `no-open-probe:<stem>` while the probe has no open corpus pull request (it never lands; every run warns).
//! A citation is present when it resolves as a pinned one at the checkout, by kind and name wherever its file sits, so
//! a moved file does not leave its entry waiting forever; a name that two objects of the kind share is an error, not a
//! case that waits. When an entry's cases are all present, `main.rs` `awaiting_assumptions` runs the test codeunits
//! they name (by id) and compiles the must-not-compile cases they name (`compiled`, `mnc::run_case`) on every selected
//! BC version, and gives one verdict per entry (ADR-081): CONTRADICTED, "the pin contradicts the assumption",
//! when an awaited test ends otherwise than on real BC or a must-not-compile case gets other codes on any version;
//! PENDING-SERVE when some awaited tests do not run yet (listed per area, the entry stays, `awaiting_pending.rs` keeps
//! its id); REMOVE, "the pin landed: remove the assumption", when all pass (`awaiting_remove.rs` prints the edits).
//! CONTRADICTED is a warning when every wrong case is on its not-passing list and the entry has a `contradicted` row
//! with a `wrong-result` issue (ADR-081 amendment 2, point 3; `awaiting_contradicted.rs`); else it fails the check, as
//! `NoCases` does. The others do not fail (owner, 2026-12-13): a REMOVE the bump tool cannot apply changes no test
//! result, so it goes to a row of `metrics/awaiting-pending.txt` (`awaiting_pending_removal.rs`) with a `pending-remove`
//! line per area and the check prints its edits; a REMOVE it can apply is applied under `--apply-removals` (without the
//! flag the run is a dry run that names it and fails). Some present
//! is a warning, and so are landed test codeunits, tests or must-not-compile cases that no oracle or case header of the
//! selected versions covers (the entry stays). `--summary` prints one line for a
//! status report, the oldest entry first. `tools/corpus_bump.sh` prints it after the baselines;
//! `tests/suite/awaiting_assumptions.rs` checks its mechanics on entries it injects (`AL_AWAITING_EXTRA` replaces the
//! registry); `tests/awaiting_registry.rs` runs the real registry once, over the real pin, against the release binary.
//! Entry points: `entries_or_injected`, `Pin`, `presence`, `keys`, `compiled`, `verdict`, `message`, `summary`.

use std::collections::{BTreeMap, BTreeSet};
use std::path::Path;

use crate::awaiting_contradicted as contradicted;
use crate::citation::{self, Citation, Corpus, Resolved, Status};
use crate::citation_scan;
use crate::mnc;
use al_testrun::assumptions::{Assumption, Awaiting};
use al_testrun::{CaseId, Outcome};

/// An assumption that waits for a corpus pin.
#[derive(Debug, Clone, Copy)]
pub struct Entry {
    pub id: &'static str,
    pub awaiting: Awaiting,
    /// `Info::awaited_cover_gates`: the awaited cases measure every shape the entry's gates run, so the bump removes a
    /// REMOVE entry by itself (`awaiting_remove::plan`).
    pub cover_gates: bool,
}

/// Every registry entry with `awaiting`, the oldest first (by `since`, then id).
pub fn entries() -> Vec<Entry> {
    sorted(
        Assumption::ALL
            .iter()
            .filter_map(|a| {
                let i = a.info();
                i.awaiting.map(|awaiting| Entry {
                    id: i.id,
                    awaiting,
                    cover_gates: i.awaited_cover_gates,
                })
            })
            .collect(),
    )
}

/// The entries to check: [`entries`] (the registry), or when `injected` is set (the value of `AL_AWAITING_EXTRA`, for
/// the tests of this check) only its entries, `id;issue,issue;since;case,case` joined by `|`; an empty value injects
/// none. A fifth field `cover-gates` sets `awaited_cover_gates` (an automatic removal). The registry stays out of an injecting test: its landed entries would run on every call, and its result
/// would change with every corpus pin.
pub fn entries_or_injected(injected: Option<&str>) -> Result<Vec<Entry>, String> {
    let Some(extra) = injected else {
        return Ok(entries());
    };
    let mut v = Vec::new();
    for e in extra.split('|').filter(|e| !e.is_empty()) {
        let bad = || format!("AL_AWAITING_EXTRA: `{e}` is not `id;issue,issue;since;case,case[;cover-gates]`");
        let fields = e.split(';').collect::<Vec<_>>();
        let (id, issues, since, cases, gates) = match fields[..] {
            [id, issues, since, cases] => (id, issues, since, cases, ""),
            [id, issues, since, cases, gates @ "cover-gates"] => (id, issues, since, cases, gates),
            _ => return Err(bad()),
        };
        let issues: Vec<u32> = issues
            .split(',')
            .map(str::parse)
            .collect::<Result<_, _>>()
            .map_err(|_| bad())?;
        let cases: Vec<&'static str> = cases
            .split(',')
            .map(|f| &*Box::leak(f.to_string().into_boxed_str()))
            .collect();
        v.push(Entry {
            id: Box::leak(id.to_string().into_boxed_str()),
            awaiting: Awaiting {
                issues: Box::leak(issues.into_boxed_slice()),
                cases: Box::leak(cases.into_boxed_slice()),
                since: Box::leak(since.to_string().into_boxed_str()),
            },
            cover_gates: !gates.is_empty(),
        });
    }
    Ok(sorted(v))
}

fn sorted(mut v: Vec<Entry>) -> Vec<Entry> {
    v.sort_by(|a, b| (a.awaiting.since, a.id).cmp(&(b.awaiting.since, b.id)));
    v
}

/// How much of an entry's pin is in the pinned corpus.
#[derive(Debug, Clone, PartialEq, Eq)]
pub enum Presence {
    /// No awaited case is there yet.
    Waiting,
    /// Some are: the pin is landing in parts.
    Partial {
        present: Vec<&'static str>,
        missing: Vec<&'static str>,
    },
    /// Every awaited case is there.
    Landed,
}

/// The first word of an awaited must-not-compile case; the rest is its stem, the case key of `mnc.rs`.
pub const MUST_NOT_COMPILE: &str = "must-not-compile:";
/// The folder of the must-not-compile cases in a corpus checkout (`mnc.rs`).
const MUST_NOT_COMPILE_DIR: &str = "tests/must-not-compile/cases";
/// The first word of an awaited case whose probe has no open corpus pull request (never opened, or closed without
/// landing); the rest is the file stem the entry planned. It never lands, and every run of the check names it.
pub const NO_OPEN_PROBE: &str = "no-open-probe:";

/// The pin an awaited case is looked up in: the objects of the corpus sources (`citation.rs`) and the stems of the
/// must-not-compile cases (`tests/must-not-compile/cases/<stem>.al`, `mnc.rs`).
#[derive(Debug, Default)]
pub struct Pin {
    pub corpus: Corpus,
    pub must_not_compile: BTreeSet<String>,
}

impl Pin {
    /// The pin of the corpus checkout `corpus_root` (the folder holding `tests/`).
    pub fn at_checkout(corpus_root: &Path) -> Result<Pin, String> {
        let cases = corpus_root.join(MUST_NOT_COMPILE_DIR);
        let must_not_compile = std::fs::read_dir(&cases)
            .map_err(|e| format!("{}: {e}", cases.display()))?
            .filter_map(|e| e.ok().map(|e| e.path()))
            .filter(|p| p.extension().is_some_and(|x| x == "al"))
            .filter_map(|p| p.file_stem().map(|s| s.to_string_lossy().into_owned()))
            .collect();
        Ok(Pin {
            corpus: citation_scan::corpus_at_checkout(corpus_root)?,
            must_not_compile,
        })
    }
}

/// One awaited case, as an entry writes it.
#[derive(Debug, Clone, PartialEq, Eq)]
pub enum Awaited<'a> {
    /// A pending citation (`citation.rs`): a test codeunit (all its tests), one test of it, or another object
    /// (present or not, nothing to run).
    Citation(Citation),
    /// A must-not-compile case by its stem.
    MustNotCompile(&'a str),
    /// A probe with no open corpus pull request, by the file stem the entry planned.
    NoOpenProbe(&'a str),
}

/// `case` read as a pending citation, `must-not-compile:<stem>` or `no-open-probe:<stem>`; anything else is an error
/// naming the forms.
pub fn parse(case: &str) -> Result<Awaited<'_>, String> {
    let stem = |prefix: &str| {
        case.strip_prefix(prefix)
            .filter(|s| !s.is_empty() && !s.contains(['/', '\\', ' ']))
    };
    if let Some(stem) = stem(MUST_NOT_COMPILE) {
        return Ok(Awaited::MustNotCompile(stem));
    }
    if let Some(stem) = stem(NO_OPEN_PROBE) {
        return Ok(Awaited::NoOpenProbe(stem));
    }
    match &citation::find(case)[..] {
        [f] if f.at == (0..case.len()) => match &f.citation {
            Ok(c) if matches!(c.status, Status::Pending(_)) => return Ok(Awaited::Citation(c.clone())),
            Ok(_) => {}
            Err(e) => return Err(format!("awaited case `{case}`: {e}")),
        },
        _ => {}
    }
    Err(format!(
        "awaited case `{case}` is not a pending corpus citation (`{}-pr<N>:\"<codeunit>\"`, `/<test>` for one test) \
         or `{MUST_NOT_COMPILE}<stem>` (`{NO_OPEN_PROBE}<stem>` while its probe has no open pull request)",
        citation::PREFIX
    ))
}

/// What a landed case runs: every test of a test codeunit, one test, a must-not-compile case (by its stem), or nothing
/// (an object that is not a test codeunit).
#[derive(Debug, Clone, PartialEq, Eq)]
pub enum Landed {
    Codeunit(u32),
    Case(CaseId),
    MustNotCompile(String),
    Nothing,
}

impl Landed {
    /// The codeunit the case runs, if it runs one.
    pub fn codeunit(&self) -> Option<u32> {
        match self {
            Landed::Codeunit(cu) => Some(*cu),
            Landed::Case(k) => Some(k.codeunit),
            Landed::MustNotCompile(_) | Landed::Nothing => None,
        }
    }

    /// The must-not-compile case the key names, if it names one.
    pub fn stem(&self) -> Option<&str> {
        match self {
            Landed::MustNotCompile(stem) => Some(stem),
            Landed::Codeunit(_) | Landed::Case(_) | Landed::Nothing => None,
        }
    }
}

/// Whether awaited `case` is at `pin`, and what it then runs. A citation is there when it resolves as a pinned one
/// (`citation::resolve`): the object by kind and name, wherever its file sits, and the member when it names one. It
/// runs every test of a test codeunit cited without a member; any other codeunit runs nothing. An error when two
/// objects of its kind share its name (`Corpus::named`): which one lands is not known.
pub fn landed(pin: &Pin, case: &str) -> Result<Option<Landed>, String> {
    let c = match parse(case)? {
        Awaited::MustNotCompile(stem) => {
            return Ok(pin
                .must_not_compile
                .contains(stem)
                .then(|| Landed::MustNotCompile(stem.to_string())));
        }
        Awaited::NoOpenProbe(_) => return Ok(None),
        Awaited::Citation(c) => c,
    };
    let pinned = Citation {
        status: Status::Pinned,
        ..c.clone()
    };
    if let n @ 2.. = pin.corpus.named(&c.kind, &c.object) {
        return Err(format!(
            "awaited case `{case}`: {n} objects of kind {} are named \"{}\" in the pinned corpus",
            c.kind, c.object
        ));
    }
    Ok(match citation::resolve(&pinned, &pin.corpus, &BTreeSet::new()) {
        Err(_) => None,
        Ok(Resolved::Case(k)) => Some(Landed::Case(k)),
        Ok(Resolved::Object { kind, id: Some(id) })
            if kind == "codeunit" && c.member.is_none() && pin.corpus.is_test_codeunit(id) =>
        {
            Some(Landed::Codeunit(id))
        }
        Ok(_) => Some(Landed::Nothing),
    })
}

/// Which of `w`'s cases are at `pin`.
pub fn presence(pin: &Pin, w: &Awaiting) -> Result<Presence, String> {
    let (mut present, mut missing) = (Vec::new(), Vec::new());
    for &case in w.cases {
        match landed(pin, case)? {
            Some(_) => present.push(case),
            None => missing.push(case),
        }
    }
    Ok(if missing.is_empty() {
        Presence::Landed
    } else if present.is_empty() {
        Presence::Waiting
    } else {
        Presence::Partial { present, missing }
    })
}

/// The cases of `w` whose probe has no open corpus pull request (`NO_OPEN_PROBE`).
pub fn without_probe(w: &Awaiting) -> Vec<&'static str> {
    w.cases
        .iter()
        .copied()
        .filter(|c| matches!(parse(c), Ok(Awaited::NoOpenProbe(_))))
        .collect()
}

/// The warning for an entry with cases whose probe has no open corpus pull request: they never land, so the entry
/// waits until someone opens the probe (CLAUDE.md hard rule 3).
pub fn no_probe_warning(e: &Entry, cases: &[&str]) -> String {
    format!(
        "warning: assumption `{}` ({}): no open corpus probe pull request for {}: open the probe and write its \
         pending citation in `awaiting.cases`",
        e.id,
        issues(&e.awaiting),
        cases.join(", ")
    )
}

/// What the cases of a landed entry `w` run at `pin`.
pub fn keys(pin: &Pin, w: &Awaiting) -> Result<Vec<Landed>, String> {
    let mut out = Vec::new();
    for &case in w.cases {
        out.extend(landed(pin, case)?);
    }
    Ok(out)
}

/// One oracle case of a landed entry's codeunits, as the runtime ran it.
#[derive(Debug, Clone)]
pub struct AwaitedCase {
    /// The BC version whose oracle has the case, and its major.
    pub bc_version: String,
    pub major: u16,
    /// The suite whose oracle has the case; empty for the main app.
    pub suite: String,
    pub codeunit: u32,
    /// The codeunit's name, for the messages.
    pub codeunit_name: String,
    pub name: String,
    pub outcome: Outcome,
    /// Real BC failed the case on purpose: the runtime must fail it too.
    pub bc_failed: bool,
    /// Real BC skipped the case on this version (the CI run never ran it): the oracle measured nothing there.
    pub bc_skipped: bool,
    /// The not-passing list of its version and test app names the case.
    pub listed: bool,
    /// The assumption ids the case ran through; `None` when the run recorded no marks for it.
    pub marks: Option<Vec<&'static str>>,
    /// The corpus area folder of its codeunit (`CorpusIndex::area_of`): the area issue of a pending case (ADR-081).
    pub area: String,
}

/// One landed must-not-compile case of an entry, as the front end compiled it on one selected BC version.
#[derive(Debug, Clone)]
pub struct AwaitedCompile {
    pub stem: String,
    /// The BC version it was compiled for (its major decides; the label names the version).
    pub bc_version: String,
    pub verdict: mnc::Verdict,
}

/// Compiles the must-not-compile cases of `keys` from the corpus checkout `corpus_root` on BC `bc_major`
/// (`mnc::run_case`, the check `--must-not-compile` runs), labelled `bc_version`.
pub fn compiled(
    corpus_root: &Path,
    keys: &[Landed],
    bc_major: u16,
    bc_version: &str,
) -> Result<Vec<AwaitedCompile>, String> {
    let dir = corpus_root.join(MUST_NOT_COMPILE_DIR);
    keys.iter()
        .filter_map(Landed::stem)
        .map(|stem| {
            let case = mnc::read_case(&dir, stem)?;
            Ok(AwaitedCompile {
                stem: stem.to_string(),
                bc_version: bc_version.to_string(),
                verdict: mnc::run_case(&case, bc_major).verdict,
            })
        })
        .collect()
}

/// Whether the case ran after a refused step (ADR-083 `ran-after-refused-step`, the mark the run records): a failure
/// of it may come from the missing state, so it does not show the assumption wrong.
fn after_refused(c: &AwaitedCase) -> bool {
    c.marks
        .as_ref()
        .is_some_and(|m| m.contains(&Assumption::RanAfterRefusedStep.info().id))
}

/// Whether the case ran through assumption `id`: only then can its failure show the assumption wrong. A case that
/// fails without touching it (setup data the corpus run lacks, such as the Cronus rows of XRecSitesAssignTests.al,
/// ADR-047) is a plain failing new case. A case whose marks were not recorded counts as run through (ADR-081
/// amendment 1, point 2).
fn ran_through(c: &AwaitedCase, id: &str) -> bool {
    c.marks.as_ref().is_none_or(|m| m.contains(&id))
}

/// What the pinned corpus says about a landed entry.
#[derive(Debug, Clone, PartialEq, Eq)]
pub enum Verdict {
    /// Every awaited case ends as on real BC: delete the entry and cite the pin. `through` of `total` cases (by
    /// codeunit and test name, over every version and suite) still ran through the assumption.
    /// `areas` are the corpus areas of the cases (`pending-remove` lines when the tool cannot apply the removal).
    /// `unmeasured` are the cases real BC skipped on a version (`bc_skipped`): the removal rests on the versions whose
    /// oracle has a result, so a skipped cell of a served shape leaves its mark without a pin there (`main.rs`
    /// `remove` applies such a removal by hand only).
    Remove {
        total: usize,
        through: usize,
        areas: BTreeSet<String>,
        unmeasured: Vec<String>,
    },
    /// CONTRADICTED (ADR-081 amendment 2, point 3): awaited cases the runtime ends otherwise than real BC; the
    /// assumption is wrong. `unlisted` are those of `cases` that no not-passing list names: a case main passes, a test
    /// real BC failed on purpose and a must-not-compile case have no line, so they always fail the check. `rows` are the
    /// oracle cases among them, each a row of `metrics/awaiting-pending.txt`. `by_area` as in `PendingServe`: the cases
    /// of the entry that do not run yet, which its contradiction does not hide.
    Contradicted {
        cases: Vec<String>,
        unlisted: Vec<String>,
        rows: BTreeSet<contradicted::Case>,
        by_area: BTreeMap<String, Vec<String>>,
    },
    /// PENDING-SERVE (ADR-081 decision 2): awaited cases the runtime does not run yet, by the area of their codeunit
    /// (`must-not-compile` for a must-not-compile case). They are new cases on the not-passing lists; the entry stays
    /// until the area issue serves them.
    PendingServe { by_area: BTreeMap<String, Vec<String>> },
    /// The landed cases run nothing (objects that are not test codeunits): the check has nothing to compare.
    NoCases,
    /// Landed test codeunits or tests that no oracle of the selected versions has a case of (recorded before the pin),
    /// or must-not-compile cases whose header excludes every selected major: a warning, and the entry stays until an
    /// oracle records them. `missing` names them (`without_oracle_case`, `without_compile`).
    NoOracleCase { missing: Vec<String> },
}

impl Verdict {
    /// Whether the verdict compares awaited tests with real BC (a result, a wrong value or a test not run):
    /// only then may it change the entry's id or rows in `metrics/awaiting-pending.txt` (`awaiting_pending::Run`).
    /// `NoOracleCase` and `NoCases` compared nothing.
    pub fn compared(&self) -> bool {
        matches!(
            self,
            Verdict::Remove { .. } | Verdict::Contradicted { .. } | Verdict::PendingServe { .. }
        )
    }

    /// Whether the verdict fails the check by itself (ADR-081 amendment 2, point 3): a wrong value no not-passing list
    /// names, or an entry whose cases run nothing. A listed wrong value also needs its row with a `wrong-result` issue
    /// (`awaiting_contradicted::problems`, asked by `main.rs`). `Remove` changes no test result: `main.rs` `remove` applies it, lists it (`awaiting_pending_removal.rs`)
    /// or, as a dry run, fails. `PendingServe` and `NoOracleCase` keep the entry and do not fail.
    pub fn blocks(&self) -> bool {
        match self {
            Verdict::Contradicted { unlisted, .. } => !unlisted.is_empty(),
            Verdict::NoCases => true,
            Verdict::Remove { .. } | Verdict::PendingServe { .. } | Verdict::NoOracleCase { .. } => false,
        }
    }
}

/// The area of a test codeunit that lies in the root of its app (`CorpusIndex::area_of` gives it an empty name): the
/// area lines and the list of `awaiting_pending_removal.rs` hold one word per area.
pub const ROOT_AREA: &str = "(root)";

/// The area name of an `AwaitedCase`: the corpus area folder, or [`ROOT_AREA`].
pub fn area_label(area: &str) -> String {
    if area.is_empty() { ROOT_AREA.into() } else { area.into() }
}

/// Whether the run holds a result (`cases`) of every oracle case of the codeunits and tests `keys` name, on every version
/// whose oracle has it (`oracle`: BC version and case). A run that stopped early or selected some tests (`--explain`, a
/// dependency fetch) holds fewer, and compared the entry's awaited tests only in part: it may judge nothing (the
/// evidence rule of `awaiting_pending::Run`).
pub fn ran_every_oracle_case(keys: &[Landed], cases: &[AwaitedCase], oracle: &[(String, al_testrun::CaseId)]) -> bool {
    oracle
        .iter()
        .filter(|(_, id)| {
            keys.iter().any(|k| match k {
                Landed::Codeunit(cu) => *cu == id.codeunit,
                Landed::Case(k) => k.codeunit == id.codeunit && k.name.eq_ignore_ascii_case(&id.name),
                Landed::MustNotCompile(_) | Landed::Nothing => false,
            })
        })
        .all(|(version, id)| {
            cases
                .iter()
                .any(|c| c.bc_version == *version && c.codeunit == id.codeunit && c.name.eq_ignore_ascii_case(&id.name))
        })
}

/// The area of a pending must-not-compile case.
const MUST_NOT_COMPILE_AREA: &str = "must-not-compile";

/// The test codeunits and tests of `keys` that no case of `cases` (codeunit id, test name) is, by codeunit id and test
/// name. Must-not-compile cases have no oracle case: `without_compile` decides them.
pub fn without_oracle_case<'a>(keys: &[Landed], cases: impl Iterator<Item = (u32, &'a str)> + Clone) -> Vec<String> {
    let has = |cu: u32, test: Option<&str>| {
        cases
            .clone()
            .any(|(c, name)| c == cu && test.is_none_or(|t| t.eq_ignore_ascii_case(name)))
    };
    keys.iter()
        .filter_map(|k| match k {
            Landed::Codeunit(cu) => (!has(*cu, None)).then(|| format!("codeunit {cu}")),
            Landed::Case(k) => {
                (!has(k.codeunit, Some(&k.name))).then(|| format!("codeunit {} test {}", k.codeunit, k.name))
            }
            Landed::MustNotCompile(_) | Landed::Nothing => None,
        })
        .collect()
}

/// The must-not-compile cases of `keys` that no compile of `compiles` checked (each was `mnc::Verdict::Skipped` on
/// every selected major, or none ran), as `must-not-compile:<stem>`.
fn without_compile(keys: &[Landed], compiles: &[&AwaitedCompile]) -> Vec<String> {
    keys.iter()
        .filter_map(Landed::stem)
        .filter(|stem| !compiles.iter().any(|c| c.stem == *stem))
        .map(|stem| format!("{MUST_NOT_COMPILE}{stem}"))
        .collect()
}

/// The verdict on `id`, from the oracle cases of every run version (`cases`) that the entry's landed cases `keys`
/// (`keys`) name. A failing or not-run case on any version decides first; then a landed key without an oracle case
/// keeps the entry (`Verdict::NoOracleCase`), so `Remove` speaks only for keys that were compared. The compiled
/// must-not-compile cases among them (`compiles`, every version) decide alike: `mnc::Verdict::Match` agrees with real
/// BC, `Mismatch` contradicts it, `NotChecked` is not run, and `Skipped` is no case of that major.
pub fn verdict(id: &str, keys: &[Landed], cases: &[AwaitedCase], compiles: &[AwaitedCompile]) -> Verdict {
    let names = |k: &Landed, cu: u32, name: &str| match k {
        Landed::Codeunit(c) => *c == cu,
        Landed::Case(k) => k.codeunit == cu && k.name.eq_ignore_ascii_case(name),
        Landed::MustNotCompile(_) | Landed::Nothing => false,
    };
    // A case real BC skipped on a version is no oracle case there (like one the oracle lacks): the runtime is compared
    // on the versions whose oracle has a result (oracle/27/junit.xml:18671 skipped codeunit 97185 on BC 27.5).
    let mine: Vec<&AwaitedCase> = cases
        .iter()
        .filter(|c| !c.bc_skipped && keys.iter().any(|k| names(k, c.codeunit, &c.name)))
        .collect();
    let compiled: Vec<&AwaitedCompile> = compiles
        .iter()
        .filter(|c| !matches!(c.verdict, mnc::Verdict::Skipped(_)))
        .filter(|c| keys.contains(&Landed::MustNotCompile(c.stem.clone())))
        .collect();
    // The case as a pinned citation, so a search finds it in the code, and the version whose oracle has it.
    let label = |c: &AwaitedCase| {
        let token = Citation {
            status: Status::Pinned,
            kind: "codeunit".into(),
            object: c.codeunit_name.clone(),
            member: Some(c.name.clone()),
            cell: None,
        };
        format!("{token} on BC {}", c.bc_version)
    };
    let compile_label =
        |c: &AwaitedCompile, why: &str| format!("{MUST_NOT_COMPILE}{} on BC {} ({why})", c.stem, c.bc_version);
    let wrong_cases = mine.iter().filter(|c| match c.outcome {
        Outcome::Pass => c.bc_failed,
        Outcome::Fail(_) => !c.bc_failed && ran_through(c, id) && !after_refused(c),
        Outcome::NotRun(_) | Outcome::Skipped(_) => false,
    });
    let rows = wrong_cases
        .clone()
        .map(|c| contradicted::Case {
            major: c.major,
            suite: c.suite.clone(),
            codeunit: c.codeunit,
            test: c.name.clone(),
        })
        .collect();
    // (the case, whether a not-passing list names it)
    let wrong: Vec<(String, bool)> = wrong_cases
        .map(|c| (label(c), c.listed))
        .chain(compiled.iter().filter_map(|c| match &c.verdict {
            mnc::Verdict::Mismatch(why) => Some((compile_label(c, why), false)),
            _ => None,
        }))
        .collect();
    let mut by_area: BTreeMap<String, Vec<String>> = BTreeMap::new();
    for c in mine.iter().filter(|c| matches!(c.outcome, Outcome::NotRun(_))) {
        by_area.entry(c.area.clone()).or_default().push(label(c));
    }
    // A failure after a refused step (ADR-083), or one that never ran through the assumption (ADR-081 amendment 2), is
    // listed like a test not run, with the step its last line names or the reason.
    for c in mine
        .iter()
        .filter(|c| matches!(c.outcome, Outcome::Fail(_)) && !c.bc_failed && (after_refused(c) || !ran_through(c, id)))
    {
        let why = match &c.outcome {
            Outcome::Fail(m) if after_refused(c) => m.lines().last().unwrap_or_default(),
            _ => "fails without running through the assumption",
        };
        by_area
            .entry(c.area.clone())
            .or_default()
            .push(format!("{} ({why})", label(c)));
    }
    for c in &compiled {
        if let mnc::Verdict::NotChecked(why) = &c.verdict {
            by_area
                .entry(MUST_NOT_COMPILE_AREA.to_string())
                .or_default()
                .push(compile_label(c, why));
        }
    }
    if !wrong.is_empty() {
        return Verdict::Contradicted {
            unlisted: wrong.iter().filter(|(_, l)| !l).map(|(c, _)| c.clone()).collect(),
            cases: wrong.into_iter().map(|(c, _)| c).collect(),
            rows,
            by_area,
        };
    }
    if !by_area.is_empty() {
        return Verdict::PendingServe { by_area };
    }
    let mut missing = without_oracle_case(keys, mine.iter().map(|c| (c.codeunit, c.name.as_str())));
    missing.extend(without_compile(keys, &compiled));
    if !missing.is_empty() {
        return Verdict::NoOracleCase { missing };
    }
    if mine.is_empty() && compiled.is_empty() {
        return Verdict::NoCases;
    }
    // A case is counted once, whatever number of versions and suites ran it.
    let key = |c: &&AwaitedCase| (c.codeunit, c.name.to_lowercase());
    let total: BTreeSet<_> = mine.iter().map(key).collect();
    let through: BTreeSet<_> = mine
        .iter()
        .filter(|c| c.marks.as_ref().is_some_and(|m| m.contains(&id)))
        .map(key)
        .collect();
    let stems: BTreeSet<&str> = compiled.iter().map(|c| c.stem.as_str()).collect();
    let mut areas: BTreeSet<String> = mine.iter().map(|c| c.area.clone()).collect();
    if !stems.is_empty() {
        areas.insert(MUST_NOT_COMPILE_AREA.to_string());
    }
    let unmeasured: BTreeSet<String> = cases
        .iter()
        .filter(|c| c.bc_skipped && keys.iter().any(|k| names(k, c.codeunit, &c.name)))
        .map(label)
        .collect();
    Verdict::Remove {
        total: total.len() + stems.len(),
        through: through.len(),
        areas,
        unmeasured: unmeasured.into_iter().collect(),
    }
}

fn issues(w: &Awaiting) -> String {
    if w.issues.is_empty() {
        return "no al-runner issue".into();
    }
    let n: Vec<String> = w.issues.iter().map(|i| format!("#{i}")).collect();
    format!("al-runner {}", n.join(", "))
}

/// The first word of each per-area line of a `Verdict::PendingServe` message (`tools/corpus_bump.sh` collects them).
pub const PENDING_SERVE: &str = "pending-serve";
/// The first word of each per-area line of a removal the tool cannot apply (`tools/corpus_bump_area_issues.py` reads
/// them like the `pending-serve` lines).
pub const PENDING_REMOVE: &str = "pending-remove";

/// The `pending-remove <area>: <awaited cases> (assumption `<id>`)` line of each of `areas`.
pub fn pending_remove_lines(e: &Entry, areas: &BTreeSet<String>) -> String {
    areas
        .iter()
        .map(|a| {
            format!(
                "{PENDING_REMOVE} {a}: {} (assumption `{}`)\n",
                e.awaiting.cases.join(", "),
                e.id
            )
        })
        .collect()
}

/// The `pending-serve <area>: <cases> (assumption `<id>`)` line of each area, each after a line break.
fn pending_serve_lines(e: &Entry, by_area: &BTreeMap<String, Vec<String>>) -> String {
    by_area
        .iter()
        .map(|(area, cases)| format!("\n{PENDING_SERVE} {area}: {} (assumption `{}`)", cases.join(", "), e.id))
        .collect()
}

/// The first word of the line in a CONTRADICTED message, `contradicted-by-pin <id>: <cases>`, which
/// `tools/contradicted_assumptions.py` reads for the warning of the CI job summary.
const CONTRADICTED: &str = "contradicted-by-pin";

/// The message of a landed entry checked on BC `bc_versions` (joined): a failure, or the warning of
/// `Verdict::NoOracleCase`.
pub fn message(e: &Entry, v: &Verdict, bc_versions: &str) -> String {
    let head = format!(
        "assumption `{}` ({}, waiting since {})",
        e.id,
        issues(&e.awaiting),
        e.awaiting.since
    );
    let files = e.awaiting.cases.join(", ");
    match v {
        Verdict::Remove { total, through, .. } => format!(
            "{head}: the pin landed: remove the assumption and cite the pin ({files}). {total} awaited test(s) pass as on real BC, {through} of them still run through the assumption."
        ),
        Verdict::Contradicted {
            cases,
            unlisted,
            rows,
            by_area,
        } => {
            let mut m = format!(
                "{head}: the pin contradicts the assumption: fix the code in its own pull request (ADR-081 amendment 2). \
                 {} awaited test(s) end otherwise than on real BC.",
                cases.len()
            );
            if !unlisted.is_empty() {
                m.push_str(&format!("\n  on no not-passing list: {}", unlisted.join(", ")));
            }
            m.push_str(&format!("\n{CONTRADICTED} {}: {}", e.id, cases.join(", ")));
            // Each wrong case as its row in the list file: `tools/contradicted_assumptions.py` compares main's with it.
            for c in rows {
                m.push_str(&format!("\n{}", contradicted::case_row(e.id, c)));
            }
            m.push_str(&pending_serve_lines(e, by_area));
            m
        }
        Verdict::PendingServe { by_area } => {
            let n: usize = by_area.values().map(Vec::len).sum();
            format!(
                "{head}: the pin landed ({files}); serving pending: {n} awaited test(s) do not run yet. They stay on the \
                 not-passing lists and the assumption stays until the issue of their area serves them (ADR-081).{}",
                pending_serve_lines(e, by_area)
            )
        }
        Verdict::NoCases => format!(
            "{head}: the pin's cases are in the corpus ({files}) but they run nothing: check the awaited cases."
        ),
        Verdict::NoOracleCase { missing } => format!(
            "warning: assumption `{}` ({}): the pin landed ({files}) but no oracle of BC {bc_versions} has a case of \
             {}: the entry stays until an oracle records them",
            e.id,
            issues(&e.awaiting),
            missing.join(", ")
        ),
    }
}

/// The warning for an entry whose pin is partly in the corpus.
pub fn partial_warning(e: &Entry, present: &[&str], missing: &[&str]) -> String {
    format!(
        "warning: assumption `{}` ({}): part of its pin is in the corpus ({}); still missing: {}",
        e.id,
        issues(&e.awaiting),
        present.join(", "),
        missing.join(", ")
    )
}

/// The `--summary` line: how many entries wait, the oldest first, each with its state. `lacking` counts the landed
/// test codeunits and tests of an entry that no oracle has a case of (`without_oracle_case`): such an entry stays.
/// `pending` says whether a landed entry waits for its area issue (`metrics/awaiting-pending.txt`, ADR-081).
pub fn summary(
    entries: &[(Entry, Presence)],
    lacking: impl Fn(&Entry) -> usize,
    pending: impl Fn(&Entry) -> bool,
) -> String {
    if entries.is_empty() {
        return "awaiting assumptions: 0".into();
    }
    let parts: Vec<String> = entries
        .iter()
        .map(|(e, p)| {
            let state = match p {
                Presence::Waiting => "waiting".to_string(),
                Presence::Partial { present, missing } => {
                    format!("{} of {} cases landed", present.len(), present.len() + missing.len())
                }
                Presence::Landed if pending(e) => "pin landed, serving pending".to_string(),
                Presence::Landed => match lacking(e) {
                    0 => "pin landed, act now".to_string(),
                    n => format!("pin landed, {n} of its cases in no oracle yet"),
                },
            };
            let unopened = match without_probe(&e.awaiting).len() {
                0 => String::new(),
                n => format!(", {n} without an open probe"),
            };
            format!(
                "{} ({}, since {}, {state}{unopened})",
                e.id,
                issues(&e.awaiting),
                e.awaiting.since
            )
        })
        .collect();
    let landed: Vec<&Entry> = entries
        .iter()
        .filter(|(_, p)| *p == Presence::Landed)
        .map(|(e, _)| e)
        .collect();
    let serving = landed.iter().filter(|e| pending(e)).count();
    format!(
        "awaiting assumptions: {} ({} with the pin landed, {serving} of them serving pending), oldest first: {}",
        entries.len(),
        landed.len(),
        parts.join("; ")
    )
}

#[cfg(test)]
mod tests {
    use super::*;

    const A: Awaiting = Awaiting {
        issues: &[5806],
        cases: &[
            concat!("corpus", r#"-pr1:"Cu A""#),
            concat!("corpus", r#"-pr1:"Cu B"/T"#),
        ],
        since: "2026-10-24",
    };

    fn entry(id: &'static str, since: &'static str) -> Entry {
        Entry {
            id,
            awaiting: Awaiting { since, ..A },
            cover_gates: false,
        }
    }

    #[test]
    fn a_codeunit_in_the_app_root_has_a_one_word_area() {
        assert_eq!(area_label(""), ROOT_AREA);
        assert_eq!(area_label("record"), "record");
    }

    fn remove(total: usize, through: usize, areas: &[&str]) -> Verdict {
        Verdict::Remove {
            total,
            through,
            areas: areas.iter().map(|a| a.to_string()).collect(),
            unmeasured: Vec::new(),
        }
    }

    fn case(codeunit: u32, outcome: Outcome, bc_failed: bool, marks: &[&'static str]) -> AwaitedCase {
        AwaitedCase {
            bc_version: "29.1".into(),
            major: 29,
            suite: String::new(),
            codeunit,
            codeunit_name: format!("Cu {codeunit}"),
            name: "T".into(),
            outcome,
            bc_failed,
            bc_skipped: false,
            listed: false,
            marks: Some(marks.to_vec()),
            area: format!("area{codeunit}"),
        }
    }

    /// `v` is the verdict of the wrong values `expected`, which no not-passing list names. Returns its rows and areas.
    fn unlisted(v: Verdict, expected: &[&str]) -> (BTreeSet<contradicted::Case>, BTreeMap<String, Vec<String>>) {
        let Verdict::Contradicted {
            cases,
            unlisted,
            rows,
            by_area,
        } = v
        else {
            panic!("{v:?}")
        };
        assert_eq!(cases, expected);
        assert_eq!(unlisted, expected);
        (rows, by_area)
    }

    fn pin(files: &[&str], must_not_compile: &[&str]) -> Pin {
        Pin {
            corpus: Corpus::from_sources(files.iter().map(|t| ("al-language".to_string(), t.to_string()))).unwrap(),
            must_not_compile: must_not_compile.iter().map(|s| s.to_string()).collect(),
        }
    }

    const CU_A: &str =
        "codeunit 50100 \"Cu A\"\n{\n    Subtype = Test;\n    [Test]\n    procedure T()\n    begin\n    end;\n}\n";
    const CU_B: &str = "codeunit 50101 \"Cu B\"\n{\n    Subtype = Test;\n    [Test]\n    procedure T()\n    begin\n    end;\n    [Test]\n    procedure U()\n    begin\n    end;\n}\n";

    #[test]
    fn presence_says_waiting_partial_or_landed() {
        assert_eq!(presence(&pin(&[], &[]), &A), Ok(Presence::Waiting));
        assert_eq!(
            presence(&pin(&[CU_A], &[]), &A),
            Ok(Presence::Partial {
                present: vec![A.cases[0]],
                missing: vec![A.cases[1]],
            })
        );
        assert_eq!(presence(&pin(&[CU_A, CU_B], &[]), &A), Ok(Presence::Landed));
    }

    /// A codeunit that is there without the awaited test still waits; the test, once there, runs alone.
    #[test]
    fn an_awaited_test_lands_with_the_test_and_runs_alone() {
        let without = CU_B.replace("procedure T()", "procedure V()");
        let p = pin(&[CU_A, &without], &[]);
        assert_eq!(landed(&p, A.cases[1]), Ok(None));
        let p = pin(&[CU_A, CU_B], &[]);
        assert_eq!(
            keys(&p, &A),
            Ok(vec![
                Landed::Codeunit(50100),
                Landed::Case(CaseId {
                    codeunit: 50101,
                    name: "T".into()
                })
            ])
        );
    }

    /// A non-test object is present or not and runs nothing; a must-not-compile case is present or not and compiles.
    #[test]
    fn other_objects_and_must_not_compile_cases_are_presence_only() {
        let p = pin(&["table 50102 \"Tb X\"\n{\n}\n"], &["0001-x"]);
        assert_eq!(
            landed(&p, concat!("corpus", r#"-pr2:table:"Tb X""#)),
            Ok(Some(Landed::Nothing))
        );
        assert_eq!(landed(&p, concat!("corpus", r#"-pr2:"Tb X""#)), Ok(None));
        assert_eq!(
            landed(&p, "must-not-compile:0001-x"),
            Ok(Some(Landed::MustNotCompile("0001-x".into())))
        );
        assert_eq!(landed(&p, "must-not-compile:0002-y"), Ok(None));
        // A codeunit that is no test codeunit runs nothing either, so its entry fails as one without cases instead of
        // waiting for an oracle case forever (review r1 of PR 9637, HIGH 2).
        let p = pin(
            &["codeunit 50103 \"Cu Helper\"\n{\n    procedure H()\n    begin\n    end;\n}\n"],
            &[],
        );
        let helper = landed(&p, concat!("corpus", r#"-pr2:"Cu Helper""#));
        assert_eq!(helper, Ok(Some(Landed::Nothing)));
        assert_eq!(verdict("a", &[Landed::Nothing], &[], &[]), Verdict::NoCases);
    }

    /// Two objects of the awaited kind and name: an error, not an entry that waits (review r1 of PR 9637, MED 2).
    #[test]
    fn an_awaited_name_two_objects_share_is_an_error() {
        let twin = CU_A.replace("50100", "50109");
        let p = pin(&[CU_A, &twin], &[]);
        let r = landed(&p, A.cases[0]);
        assert!(
            r.as_ref()
                .is_err_and(|e| e.contains("2 objects of kind codeunit are named")),
            "{r:?}"
        );
        assert!(presence(&p, &A).is_err());
    }

    /// A case without an open probe never lands, and the summary and the warning name it.
    #[test]
    fn a_case_without_an_open_probe_never_lands_and_is_named() {
        let w = Awaiting {
            cases: &[concat!("corpus", r#"-pr1:"Cu A""#), "no-open-probe:R1Planned"],
            ..A
        };
        assert_eq!(
            presence(&pin(&[CU_A], &["R1Planned"]), &w),
            Ok(Presence::Partial {
                present: vec![A.cases[0]],
                missing: vec!["no-open-probe:R1Planned"],
            })
        );
        let e = Entry {
            id: "a",
            awaiting: w,
            cover_gates: false,
        };
        assert_eq!(without_probe(&e.awaiting), vec!["no-open-probe:R1Planned"]);
        assert!(
            no_probe_warning(&e, &without_probe(&e.awaiting))
                .contains("no open corpus probe pull request for no-open-probe:R1Planned")
        );
        assert!(
            summary(&[(e, Presence::Waiting)], |_| 0, |_| false)
                .contains("since 2026-10-24, waiting, 1 without an open probe)")
        );
    }

    /// A path, a pinned citation or a malformed token is an error, never a case that waits forever.
    #[test]
    fn an_awaited_case_is_a_pending_citation_or_a_must_not_compile_stem() {
        for bad in [
            "tests/al-language/x/A.al",
            "tests/al-language/x/A.al::T",
            concat!("corpus", r#":"Cu A""#),
            concat!("corpus", r#"-pr1:"Cu A" and more"#),
            // Tokens of test code are split (`concat!`) so that the citation check does not read them.
            concat!("corpus", "-pr1:Cu"),
            "must-not-compile:",
            "must-not-compile:cases/0001-x",
            "no-open-probe:",
            "no-open-probe:a b",
        ] {
            assert!(parse(bad).is_err(), "{bad}");
        }
    }

    /// Every awaited case of the registry is one of the two forms.
    #[test]
    fn every_awaited_case_of_the_registry_parses() {
        let bad: Vec<String> = entries()
            .iter()
            .flat_map(|e| {
                e.awaiting
                    .cases
                    .iter()
                    .filter_map(|c| parse(c).err().map(|r| format!("{}: {r}", e.id)))
            })
            .collect();
        assert!(bad.is_empty(), "{}", bad.join("\n"));
    }

    #[test]
    fn passing_awaited_tests_say_remove_the_assumption() {
        let keys = [Landed::Codeunit(1), Landed::Codeunit(2)];
        let cases = [
            case(1, Outcome::Pass, false, &["a"]),
            case(2, Outcome::Fail("e".into()), true, &[]),
            case(3, Outcome::Fail("e".into()), false, &[]),
        ];
        let v = verdict("a", &keys, &cases, &[]);
        assert_eq!(
            v,
            Verdict::Remove {
                total: 2,
                through: 1,
                areas: BTreeSet::from(["area1".to_string(), "area2".to_string()]),
                unmeasured: Vec::new(),
            }
        );
        // Only a wrong value fails the check; a removal waits for `main.rs` `remove` (owner, 2026-12-13).
        assert!(!v.blocks());
        let e = entry("a", "2026-10-24");
        assert_eq!(
            pending_remove_lines(&e, &BTreeSet::from(["area1".to_string(), "area2".to_string()])),
            format!(
                "pending-remove area1: {0} (assumption `a`)\npending-remove area2: {0} (assumption `a`)\n",
                e.awaiting.cases.join(", ")
            )
        );
        let m = message(&entry("a", "2026-10-24"), &v, "29.1");
        assert!(
            m.contains("the pin landed: remove the assumption and cite the pin"),
            "{m}"
        );
        assert!(m.contains("1 of them still run through the assumption"), "{m}");
    }

    #[test]
    fn a_failing_awaited_test_says_fix_the_code() {
        let keys = [
            Landed::Codeunit(1),
            Landed::Case(CaseId {
                codeunit: 2,
                name: "t".into(),
            }),
        ];
        let cases = [
            case(1, Outcome::Fail("e".into()), false, &["a"]),
            case(2, Outcome::Pass, true, &[]),
            case(2, Outcome::NotRun("r".into()), false, &[]),
        ];
        let v = verdict("a", &keys, &cases, &[]);
        assert!(v.blocks());
        let m = message(&entry("a", "2026-10-24"), &v, "29.1");
        assert!(m.contains("the pin contradicts the assumption: fix the code"), "{m}");
        assert!(m.contains("\n  on no not-passing list: "), "{m}");
        assert!(m.contains("\ncontradicted-by-pin a: "), "{m}");
        assert!(
            m.contains("\na contradicted-case 29 - 1 T\na contradicted-case 29 - 2 T\n"),
            "{m}"
        );
        // The case that does not run is not hidden by the wrong values.
        assert!(m.contains("\npending-serve area2: "), "{m}");
        let (rows, by_area) = unlisted(
            v,
            &[
                concat!("corpus", r#":"Cu 1"/T on BC 29.1"#),
                concat!("corpus", r#":"Cu 2"/T on BC 29.1"#),
            ],
        );
        assert_eq!((rows.len(), by_area["area2"].len()), (2, 1));
    }

    /// ADR-081 amendment 2, point 3: a wrong value on the not-passing list does not fail the check by itself; one case
    /// without a line beside it does, and only that one is named.
    #[test]
    fn a_wrong_value_fails_only_without_its_not_passing_line() {
        let keys = [Landed::Codeunit(1), Landed::Codeunit(2)];
        let listed = AwaitedCase {
            listed: true,
            ..case(1, Outcome::Fail("e".into()), false, &["a"])
        };
        let v = verdict("a", &keys, std::slice::from_ref(&listed), &[]);
        assert!(!v.blocks(), "{v:?}");
        assert!(!message(&entry("a", "2026-10-24"), &v, "29.1").contains("on no not-passing list"));
        let v = verdict(
            "a",
            &keys,
            &[listed, case(2, Outcome::Fail("e".into()), false, &["a"])],
            &[],
        );
        assert!(v.blocks());
        let Verdict::Contradicted { cases, unlisted, .. } = v else {
            panic!("{v:?}")
        };
        assert_eq!((cases.len(), unlisted.len()), (2, 1));
        assert!(unlisted[0].contains("Cu 2"), "{unlisted:?}");
    }

    /// ADR-083: a failure that carries `ran-after-refused-step` failed only because an earlier step of its codeunit was
    /// refused: it does not contradict the assumption, so it is listed per area with the step, like a test not run.
    /// A failure without the flag still blocks.
    #[test]
    fn a_failure_after_a_refused_step_is_pending_serve_not_block() {
        let keys = [Landed::Codeunit(1)];
        let line = "ran after refused test T0 (why); the missing state may cause this";
        let flagged = case(
            1,
            Outcome::Fail(format!("e\n{line}")),
            false,
            &[Assumption::RanAfterRefusedStep.info().id],
        );
        let v = verdict("a", &keys, &[flagged], &[]);
        assert!(!v.blocks(), "{v:?}");
        match v {
            Verdict::PendingServe { by_area } => {
                let l = &by_area["area1"][0];
                assert!(l.contains(line), "{l}");
            }
            other => panic!("{other:?}"),
        }
        let plain = case(1, Outcome::Fail("e".into()), false, &["a"]);
        assert!(verdict("a", &keys, &[plain], &[]).blocks());
    }

    /// A failing awaited test whose marks lack the assumption failed for another reason (no Cronus rows in the corpus
    /// run): it is a failing new case, listed per area, not a contradiction.
    #[test]
    fn a_failure_that_never_ran_through_the_assumption_is_not_a_block() {
        let keys = [Landed::Codeunit(1)];
        let plain = case(
            1,
            Outcome::Fail("There is no Vendor within the filter".into()),
            false,
            &[],
        );
        let v = verdict("a", &keys, std::slice::from_ref(&plain), &[]);
        assert!(!v.blocks(), "{v:?}");
        assert!(matches!(v, Verdict::PendingServe { .. }));
        let through = case(1, Outcome::Fail("e".into()), false, &["a"]);
        assert!(verdict("a", &keys, &[through], &[]).blocks());
        // Marks the run did not record: the case counts as run through, so it blocks.
        let unrecorded = AwaitedCase { marks: None, ..plain };
        assert!(verdict("a", &keys, &[unrecorded], &[]).blocks());
        // Marks that name the assumption among others (an incomplete list for the case) block too.
        let among = case(1, Outcome::Fail("e".into()), false, &["z", "a"]);
        assert!(verdict("a", &keys, &[among], &[]).blocks());
    }

    /// A case real BC skipped on a version (oracle/27/junit.xml:18671, codeunit 97185 on BC 27.5) is no oracle case
    /// there: it neither blocks nor counts. The versions whose oracle has a result decide; a case skipped everywhere
    /// is a case without an oracle.
    #[test]
    fn a_case_real_bc_skipped_is_not_measured_on_that_version() {
        let keys = [Landed::Codeunit(1)];
        let skipped = |v: &str| AwaitedCase {
            bc_version: v.into(),
            bc_skipped: true,
            ..case(1, Outcome::Pass, true, &[])
        };
        let on = |v: &str, c: AwaitedCase| AwaitedCase {
            bc_version: v.into(),
            ..c
        };
        let pass29 = on("29.1", case(1, Outcome::Pass, false, &[]));
        let v = verdict("a", &keys, &[skipped("27.5"), pass29.clone()], &[]);
        // The skipped cell stays visible: the removal rests on BC 29 only, so the tool does not apply it by itself.
        let Verdict::Remove {
            total: 1,
            through: 0,
            unmeasured,
            ..
        } = &v
        else {
            panic!("{v:?}")
        };
        assert_eq!(unmeasured.len(), 1, "{unmeasured:?}");
        assert!(unmeasured[0].ends_with("on BC 27.5"), "{unmeasured:?}");
        // Real results on both versions leave nothing unmeasured.
        let pass27 = on("27.5", case(1, Outcome::Pass, false, &[]));
        let Verdict::Remove { unmeasured, .. } = verdict("a", &keys, &[pass27, pass29.clone()], &[]) else {
            panic!("not a removal")
        };
        assert!(unmeasured.is_empty(), "{unmeasured:?}");
        // Where the oracle has a result, a wrong value still blocks.
        let fail28 = on("28.5", case(1, Outcome::Fail("e".into()), false, &["a"]));
        assert!(matches!(
            verdict("a", &keys, &[skipped("27.5"), fail28], &[]),
            Verdict::Contradicted { .. }
        ));
        // A real failure of the oracle is not a skip: the runtime passing it still blocks.
        let failed27 = on("27.5", case(1, Outcome::Pass, true, &[]));
        assert!(matches!(
            verdict("a", &keys, &[failed27], &[]),
            Verdict::Contradicted { .. }
        ));
        assert!(matches!(
            verdict("a", &keys, &[skipped("27.5")], &[]),
            Verdict::NoOracleCase { .. }
        ));
    }

    /// ADR-081: awaited tests the runtime does not run yet do not block; they are listed per area (the corpus area
    /// folder of the test codeunit), and the entry stays.
    #[test]
    fn refused_awaited_tests_are_pending_serve_listed_per_area() {
        let keys = [Landed::Codeunit(1), Landed::Codeunit(2), Landed::Nothing];
        let mut other = case(2, Outcome::NotRun("r".into()), false, &[]);
        other.name = "U".into();
        let cases = [
            case(1, Outcome::NotRun("r".into()), false, &[]),
            case(2, Outcome::Pass, false, &["a"]),
            other,
        ];
        let v = verdict("a", &keys, &cases, &[]);
        assert!(!v.blocks());
        assert_eq!(
            v,
            Verdict::PendingServe {
                by_area: BTreeMap::from([
                    (
                        "area1".to_string(),
                        vec![concat!("corpus", r#":"Cu 1"/T on BC 29.1"#).to_string()]
                    ),
                    (
                        "area2".to_string(),
                        vec![concat!("corpus", r#":"Cu 2"/U on BC 29.1"#).to_string()]
                    ),
                ])
            }
        );
        let m = message(&entry("a", "2026-10-24"), &v, "29.1");
        assert!(m.contains("serving pending: 2 awaited test(s) do not run yet"), "{m}");
        assert!(
            m.contains(concat!(
                "\npending-serve area1: ",
                "corpus",
                r#":"Cu 1"/T on BC 29.1 (assumption `a`)"#
            )),
            "{m}"
        );
        assert_eq!(verdict("a", &[Landed::Nothing], &cases, &[]), Verdict::NoCases);
    }

    /// A wrong value decides before a refusal: one failing awaited test blocks even when others do not run.
    #[test]
    fn a_wrong_value_blocks_even_with_tests_pending() {
        let keys = [Landed::Codeunit(1), Landed::Codeunit(2)];
        let cases = [
            case(1, Outcome::NotRun("r".into()), false, &[]),
            case(2, Outcome::Fail("e".into()), false, &["a"]),
        ];
        assert!(matches!(verdict("a", &keys, &cases, &[]), Verdict::Contradicted { .. }));
    }

    /// Landed codeunits or tests that no oracle of the checked versions has a case of: a warning that names them and
    /// the versions, and the entry stays (the oracle was recorded before the pin).
    #[test]
    fn landed_tests_the_oracles_lack_are_a_warning_that_names_them_and_the_versions() {
        let keys = [Landed::Codeunit(1), Landed::Nothing];
        let other = [case(3, Outcome::Pass, false, &[])];
        let none = Verdict::NoOracleCase {
            missing: vec!["codeunit 1".into()],
        };
        assert_eq!(verdict("a", &keys, &[], &[]), none);
        assert_eq!(verdict("a", &keys, &other, &[]), none);
        let w = message(&entry("a", "2026-10-24"), &none, "27.5, 28.5, 29.1");
        assert!(
            w.starts_with("warning: assumption `a`")
                && w.contains("no oracle of BC 27.5, 28.5, 29.1 has a case of codeunit 1"),
            "{w}"
        );
    }

    fn compile(stem: &str, verdict: mnc::Verdict) -> AwaitedCompile {
        AwaitedCompile {
            stem: stem.into(),
            bc_version: "29.1".into(),
            verdict,
        }
    }

    /// A landed must-not-compile case gets a verdict from its compile (issue 9622): the expected codes say remove the
    /// assumption, other codes say fix the code, an undecided code is not run, and a case whose header excludes the
    /// major is no case of the version.
    #[test]
    fn a_landed_must_not_compile_case_gets_a_verdict_from_its_compile() {
        let keys = [Landed::MustNotCompile("0001-x".into())];
        let v = |m: mnc::Verdict| verdict("a", &keys, &[], &[compile("0001-x", m)]);
        assert_eq!(v(mnc::Verdict::Match), remove(1, 0, &["must-not-compile"]));
        let (rows, _) = unlisted(
            v(mnc::Verdict::Mismatch("expected [AL0161], got []".into())),
            &["must-not-compile:0001-x on BC 29.1 (expected [AL0161], got [])"],
        );
        assert!(rows.is_empty(), "{rows:?}");
        assert_eq!(
            v(mnc::Verdict::NotChecked("AL0175: why".into())),
            Verdict::PendingServe {
                by_area: BTreeMap::from([(
                    "must-not-compile".to_string(),
                    vec!["must-not-compile:0001-x on BC 29.1 (AL0175: why)".to_string()]
                )])
            }
        );
        let skipped = Verdict::NoOracleCase {
            missing: vec!["must-not-compile:0001-x".into()],
        };
        assert_eq!(v(mnc::Verdict::Skipped("BC 28 and earlier".into())), skipped);
        // A compile of a stem the entry does not name is not its verdict.
        assert_eq!(
            verdict("a", &keys, &[], &[compile("0002-y", mnc::Verdict::Match)]),
            skipped
        );
        // Skipped on one selected major and matched on another: the matched compile decides, and the stem counts
        // once whatever number of versions compiled it.
        let mut on28 = compile("0001-x", mnc::Verdict::Skipped("BC 29 and later".into()));
        on28.bc_version = "28.5".into();
        let both = [
            on28,
            compile("0001-x", mnc::Verdict::Match),
            compile("0001-x", mnc::Verdict::Match),
        ];
        assert_eq!(verdict("a", &keys, &[], &both), remove(1, 0, &["must-not-compile"]));
    }

    /// An entry that mixes a test codeunit and a must-not-compile case needs both to agree with real BC.
    #[test]
    fn a_mixed_entry_needs_its_tests_and_its_compiles_to_agree() {
        let keys = [Landed::Codeunit(1), Landed::MustNotCompile("0001-x".into())];
        let pass = [case(1, Outcome::Pass, false, &["a"])];
        assert_eq!(
            verdict("a", &keys, &pass, &[compile("0001-x", mnc::Verdict::Match)]),
            remove(2, 1, &["area1", "must-not-compile"])
        );
        assert!(matches!(
            verdict("a", &keys, &pass, &[compile("0001-x", mnc::Verdict::Mismatch("m".into()))]),
            Verdict::Contradicted { ref cases, .. } if cases == &["must-not-compile:0001-x on BC 29.1 (m)".to_string()]
        ));
    }

    /// A case that only another version's oracle has (the isolation-probe suites of BC 28) decides like any other:
    /// it fails the check (review r1 of PR 9637, HIGH 1).
    #[test]
    fn a_case_of_another_versions_oracle_decides() {
        let keys = [Landed::Codeunit(1)];
        let mut c = case(1, Outcome::Fail("e".into()), false, &["a"]);
        c.bc_version = "28.5".into();
        unlisted(
            verdict("a", &keys, &[c], &[]),
            &[concat!("corpus", r#":"Cu 1"/T on BC 28.5"#)],
        );
    }

    /// One landed key without an oracle case keeps the entry: `Remove` speaks only for compared keys (review r1 of
    /// PR 9637, MED 1).
    #[test]
    fn a_landed_key_without_an_oracle_case_keeps_the_entry() {
        let keys = [Landed::Codeunit(1), Landed::Codeunit(2)];
        let cases = [case(1, Outcome::Pass, false, &["a"])];
        assert_eq!(
            verdict("a", &keys, &cases, &[]),
            Verdict::NoOracleCase {
                missing: vec!["codeunit 2".into()]
            }
        );
        let keys = [
            Landed::Codeunit(1),
            Landed::Case(CaseId {
                codeunit: 1,
                name: "U".into(),
            }),
        ];
        assert_eq!(
            verdict("a", &keys, &cases, &[]),
            Verdict::NoOracleCase {
                missing: vec!["codeunit 1 test U".into()]
            }
        );
    }

    #[test]
    fn the_summary_counts_and_lists_the_oldest_first() {
        assert_eq!(summary(&[], |_| 0, |_| false), "awaiting assumptions: 0");
        let list = sorted(vec![entry("new", "2026-10-24"), entry("old", "2026-10-20")]);
        let with: Vec<(Entry, Presence)> = list
            .into_iter()
            .map(|e| {
                let p = if e.id == "old" {
                    Presence::Landed
                } else {
                    Presence::Waiting
                };
                (e, p)
            })
            .collect();
        assert_eq!(
            summary(&with, |_| 0, |_| false),
            "awaiting assumptions: 2 (1 with the pin landed, 0 of them serving pending), oldest first: old (al-runner #5806, since 2026-10-20, pin landed, act now); new (al-runner #5806, since 2026-10-24, waiting)"
        );
        // ADR-081: a landed entry in `metrics/awaiting-pending.txt` waits for its area issue, and the line counts it.
        let s = summary(&with, |_| 0, |e| e.id == "old");
        assert!(
            s.starts_with("awaiting assumptions: 2 (1 with the pin landed, 1 of them serving pending)")
                && s.contains("old (al-runner #5806, since 2026-10-20, pin landed, serving pending)"),
            "{s}"
        );
        // A landed entry the oracles lack cases of stays: its state says so (review r1 of PR 9637, LOW 3).
        assert!(
            summary(&with, |e| usize::from(e.id == "old"), |_| false)
                .contains("old (al-runner #5806, since 2026-10-20, pin landed, 1 of its cases in no oracle yet)")
        );
    }

    #[test]
    fn a_partial_pin_is_a_warning_naming_both_sides() {
        let w = partial_warning(&entry("a", "2026-10-24"), &["p.al"], &["m.al"]);
        assert!(
            w.starts_with("warning: assumption `a`") && w.contains("p.al") && w.contains("missing: m.al"),
            "{w}"
        );
    }
}
