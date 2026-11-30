//! The install code of an app (ADR-046 step A): its `Subtype = Install` codeunits' `OnInstallAppPerCompany` and
//! `OnInstallAppPerDatabase` triggers, and its subscribers to the same two events of `Extension Triggers` (decision 1;
//! corpus:"LT V Subs"/ExtInstallPerCompany, corpus:"LT V Subs"/ExtInstallPerDatabase, corpus:"LT V Platform Event Tests"/EventLog_RowsWrittenBeforeTheTestSessionStarted). [`plan`] lists them per app and part,
//! [`facts`] works out which tables a test may not read because the runtime cannot know their install rows, and
//! [`run_apps_under_test`] runs the apps under test one after the other.
//!
//! What BC does (amendment 1, A1): one app's whole install ends before the next app's begins
//! (corpus:"LT BF Install Tests"/InstallOrder_AllInstallRows_InSystemRowVersionOrder); each app installs in a session of its own, not the test
//! session (`:142-144`, `:168`); per company the install session raises Company Triggers OnCompanyOpen and
//! OnCompanyOpenCompleted (to every installed app's subscribers, see [`company_open`]), then runs the routines (`:125-140`,
//! `company open calls`); SingleInstance state starts again in
//! each company and in the per-database part, and carries between the routines of one company (`counter`); the
//! per-database part runs last, with `CompanyName()` empty (`:138-140`). Inside one app and part the routines run in
//! ascending codeunit id, across the 65536 id boundary (amendment 3, [`order_of`]); only the order of two subscribers of
//! one codeunit is not pinned, and every test that can see it is refused (A2).
//!
//! The install code of each app (ADR-046 step A): install codeunit triggers and `Extension Triggers`
//! subscribers per app and part (`plan`), the tables whose install rows tests may not read (`facts`:
//! decision 4c, amendment 1 A2; `AL_INSTALL_FACTS=1` prints them), and the run of the apps under test
//! one after the other (`run_apps_under_test`: install session id, SingleInstance reset, the app's
//! own Company Triggers subscribers; under `--companies` the per-company part once per declared
//! company, ADR-046 step B, and `refuse` for a routine that stops in another company; in the session
//! company `skipped_at_home` splits its tables into `tables` and the `assumed` ones only the table-
//! event subscribers of a table it only reads add). `not_ended_before_first_test` is the one reason
//! text for code that runs as the test session opens the company (own and partner login subscribers,
//! Company Triggers subscribers) and did not end: it names the event and, for a refusal, ends with
//! `explain::site_suffix`; `runtime/run.rs` `observed_not_run` gives each test of the codeunit that
//! stack under `--explain` (tests: `runtime/login_explain_tests.rs`). Entry points: `plan`, `facts`,
//! `ensure_facts`, `run_apps_under_test`, `not_ended_before_first_test`.

use al_builtins::describe::Describe;
use al_builtins::native::Signal;
use al_builtins::value::Value;
use al_sema::lower::Lowered;
use al_vm::group1_sessions::Group1InstallShape;
use al_vm::{Engine, InstallFacts, Session};
use std::cell::RefCell;
use std::collections::{BTreeMap, BTreeSet};
use std::rc::Rc;
use std::sync::atomic::{AtomicU64, Ordering};
use std::sync::{Mutex, PoisonError};

/// One part of an app's install: the per-company code, or the per-database code.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub(crate) enum Part {
    Company,
    Database,
}

impl Part {
    fn event(self) -> &'static str {
        match self {
            Part::Company => "OnInstallAppPerCompany",
            Part::Database => "OnInstallAppPerDatabase",
        }
    }
    fn label(self) -> &'static str {
        match self {
            Part::Company => "per-company",
            Part::Database => "per-database",
        }
    }
}

/// The install routines of one app, per part, in ascending object id (ADR-046 amendment 3).
#[derive(Debug, Clone, Default)]
pub(crate) struct AppInstall {
    /// The app's index in `Program::apps` (dependency order).
    pub app: usize,
    pub company: Vec<(usize, usize)>,
    pub database: Vec<(usize, usize)>,
}

impl AppInstall {
    pub(crate) fn part(&self, p: Part) -> &[(usize, usize)] {
        match p {
            Part::Company => &self.company,
            Part::Database => &self.database,
        }
    }
}

fn is_install(o: &al_ir::ObjectHead) -> bool {
    o.is_kind(al_ir::ObjKind::Codeunit)
        && o.properties
            .iter()
            .any(|(k, v)| k.eq_ignore_ascii_case("Subtype") && v.trim().eq_ignore_ascii_case("Install"))
}

fn is_upgrade(o: &al_ir::ObjectHead) -> bool {
    o.is_kind(al_ir::ObjKind::Codeunit)
        && o.properties
            .iter()
            .any(|(k, v)| k.eq_ignore_ascii_case("Subtype") && v.trim().eq_ignore_ascii_case("Upgrade"))
}

/// The tables (object indexes) the install and upgrade code of the apps under test may write: every routine of their
/// Install and Upgrade codeunits, their install subscribers and Company Triggers subscribers, what those call and the
/// subscribers they reach. A subscriber whose install order is not known and that stops unless it finds a row of an empty
/// table of its own app outside this set does nothing in either order (al-vm empty_reads.rs; al-runner issue 6924).
/// `Err` with the first routine that code reaches that holds a RecordRef or a DataTransfer, which may write any table.
pub(crate) fn tables_install_code_may_write(lowered: &Lowered, engine: &Engine) -> al_vm::InstallWritten {
    tables_install_code_of_may_write(lowered, engine, |o| !lowered.dependency[o])
}

/// [`tables_install_code_may_write`] for the install code of the objects `of` accepts: the partner dependency apps whose
/// install order is open in the install baseline (al-runner issue 6972, al-vm order_trial.rs).
pub(crate) fn tables_install_code_of_may_write(
    lowered: &Lowered,
    engine: &Engine,
    of: impl Fn(usize) -> bool + Copy,
) -> al_vm::InstallWritten {
    use al_builtins::library_kind::LibraryKind;
    use al_builtins::value::RtType;
    let objs = &lowered.program.objects;
    let all = install_roots_and_subscribers(lowered, engine, of);
    // Every routine those reach through calls, for the slots that may write any table.
    let mut seen = BTreeSet::new();
    let mut stack: Vec<(usize, usize)> = all.iter().copied().collect();
    while let Some((o, r)) = stack.pop() {
        if !seen.insert((o, r)) {
            continue;
        }
        let obj = &objs[o];
        let dynamic = |t: &RtType| matches!(t, RtType::Library(LibraryKind::RecordRef | LibraryKind::DataTransfer));
        if obj
            .routines
            .get(r)
            .is_none_or(|rt| rt.locals.iter().chain(&obj.globals).any(|s| dynamic(&s.ty)))
        {
            return Err((o, r));
        }
        lowered.calls_into(o, r, &mut stack);
    }
    let mut out = BTreeSet::new();
    for &(o, r) in &all {
        out.extend(crate::baseline::tables_written(lowered, o, r));
    }
    Ok(out)
}

/// The Install and Upgrade codeunit routines of the objects `of` accepts, their install and Company Triggers subscribers,
/// and the subscribers those reach.
fn install_roots_and_subscribers(
    lowered: &Lowered,
    engine: &Engine,
    of: impl Fn(usize) -> bool + Copy,
) -> BTreeSet<(usize, usize)> {
    let objs = &lowered.program.objects;
    let mut roots: Vec<(usize, usize)> = Vec::new();
    for (oi, o) in objs.heads().iter().enumerate() {
        if of(oi) && (is_install(o) || is_upgrade(o)) {
            roots.extend((0..objs[oi].routines.len()).map(|ri| (oi, ri)));
        }
    }
    roots.extend(
        engine
            .events
            .install_subscribers
            .iter()
            .filter(|(so, _, _)| of(*so))
            .map(|&(so, sr, _)| (so, sr)),
    );
    roots.extend(company_open_subscribers(lowered, &engine.events, of));
    let mut all: BTreeSet<(usize, usize)> = roots.iter().copied().collect();
    all.extend(crate::runtime::subscribers_reached_from(engine, lowered, &roots));
    all
}

/// Every routine the install code of the objects `of` accepts can run (`install_roots_and_subscribers` and what those call;
/// install_rows.rs).
pub(crate) fn install_code_of(
    lowered: &Lowered,
    engine: &Engine,
    of: impl Fn(usize) -> bool + Copy,
) -> BTreeSet<(usize, usize)> {
    let mut seen = BTreeSet::new();
    let mut stack: Vec<(usize, usize)> = install_roots_and_subscribers(lowered, engine, of).into_iter().collect();
    while let Some((o, r)) = stack.pop() {
        if seen.insert((o, r)) {
            lowered.calls_into(o, r, &mut stack);
        }
    }
    seen
}

pub(crate) fn is_single_instance(o: &al_ir::ObjectHead) -> bool {
    o.is_kind(al_ir::ObjKind::Codeunit) && al_ir::ObjectFacts::of_properties(&o.properties).single_instance
}

fn per_company(o: &al_ir::ObjectHead) -> bool {
    !o.properties
        .iter()
        .any(|(k, v)| k.eq_ignore_ascii_case("DataPerCompany") && v.trim().eq_ignore_ascii_case("false"))
}

/// The install routines of every app whose objects `dependency` selects (the dependency apps, or the apps under test),
/// in dependency order. A routine of an app under test that a lean compile left out (`Lowered::left_out`) is not listed:
/// that compile is lean only for tests that read no data (`observe.rs`).
pub(crate) fn plan(lowered: &Lowered, events: &al_vm::events::Registry, dependency: bool) -> Vec<AppInstall> {
    let objs = &lowered.program.objects;
    let mut by_app: BTreeMap<usize, AppInstall> = BTreeMap::new();
    // The dependency apps' install code runs in the baseline whatever the lean compile left out (as before ADR-046).
    let usable = |oi: usize| {
        lowered.dependency[oi] == dependency && (dependency || !lowered.left_out.get(oi).copied().unwrap_or(false))
    };
    let mut routines: Vec<(usize, usize, Part)> = Vec::new();
    for (oi, o) in objs.heads().iter().enumerate() {
        if !usable(oi) || !is_install(o) {
            continue;
        }
        for part in [Part::Company, Part::Database] {
            if let Some(ri) = objs[oi]
                .routines
                .iter()
                .position(|r| r.is_trigger && r.name.eq_ignore_ascii_case(part.event()))
            {
                routines.push((oi, ri, part));
            }
        }
    }
    for (so, sr, event) in &events.install_subscribers {
        if !usable(*so) {
            continue;
        }
        let part = if event == "oninstallapppercompany" {
            Part::Company
        } else {
            Part::Database
        };
        routines.push((*so, *sr, part));
    }
    // Amendment 3: ascending codeunit id across the 65536 boundary ([`order_of`]).
    routines.sort_by_key(|&(o, r, _)| (object_id(lowered, o), o, r));
    for (o, r, part) in routines {
        let app = objs[o].app as usize;
        let e = by_app.entry(app).or_insert_with(|| AppInstall {
            app,
            ..Default::default()
        });
        match part {
            Part::Company => e.company.push((o, r)),
            Part::Database => e.database.push((o, r)),
        }
    }
    by_app.into_values().collect()
}

/// `codeunit "Name".Routine`, for notes and reasons (al-vm `routine_label`).
pub(crate) fn label(lowered: &Lowered, object: usize, routine: usize) -> String {
    al_vm::routine_label(&lowered.program, object, routine)
}

/// What one install routine's static closure touches: the tables it writes (`tables_written`), the tables it has a
/// record of (read), the SingleInstance codeunits it reaches, and the objects whose routines it runs.
pub(crate) struct Closure {
    pub(crate) root: (usize, usize),
    pub(crate) written: BTreeSet<u32>,
    pub(crate) read: BTreeSet<u32>,
    pub(crate) singles: BTreeSet<usize>,
    pub(crate) objects: BTreeSet<usize>,
}

impl Closure {
    /// It reads a table of `written` or reaches a SingleInstance codeunit of `singles`.
    pub(crate) fn touches(&self, written: &BTreeSet<u32>, singles: &BTreeSet<usize>) -> bool {
        self.read.intersection(written).next().is_some() || self.singles.intersection(singles).next().is_some()
    }
}

pub(crate) fn closure(lowered: &Lowered, object: usize, routine: usize) -> Closure {
    let objs = &lowered.program.objects;
    let mut read = BTreeSet::new();
    let mut singles = BTreeSet::new();
    let mut objects = BTreeSet::new();
    let mut seen = BTreeSet::new();
    let mut stack = vec![(object, routine)];
    while let Some((o, r)) = stack.pop() {
        if !seen.insert((o, r)) {
            continue;
        }
        objects.insert(o);
        let obj = &objs[o];
        if is_single_instance(&objs.heads()[o]) {
            singles.insert(o);
        }
        for s in obj.routines[r].locals.iter().chain(&obj.globals) {
            if let al_builtins::value::RtType::Record(t, false) = &s.ty {
                read.insert(*t);
            }
            if let al_builtins::value::RtType::Codeunit(c) = &s.ty {
                if objs.heads().get(*c as usize).is_some_and(is_single_instance) {
                    singles.insert(*c as usize);
                }
            }
        }
        lowered.calls_into(o, r, &mut stack);
    }
    Closure {
        root: (object, routine),
        written: crate::baseline::tables_written(lowered, object, routine),
        read,
        singles,
        objects,
    }
}

/// The object id of object `o` (0 for an object without one).
fn object_id(lowered: &Lowered, o: usize) -> u32 {
    lowered.program.objects.heads()[o].id.unwrap_or(0)
}

/// The highest codeunit id the order probes could publish: the sandbox refused 120000 (corpus PR 810, writer UR,
/// the file header of corpus:"LT UR Block Order Tests").
const HIGHEST_PROBED_ID: u32 = 99_999;

/// What is known of BC's order of the install routines `a` and `b` of one app and part (ADR-046 amendment 3).
///
/// Install codeunit triggers and Extension Triggers subscribers of one app run as one sequence in ascending codeunit id,
/// in each company and in the per-database part, across the 65536 id boundary (install-upgrade/install-order/
/// UrBlockOrderTests.al:59-81, 50300 50301 50302 before 90511 90512 90515, corpus PR 810, writer UR, branch
/// al-runtime-rs-staging-ur 1ac158e1; inside one block corpus:"LT UM Install Order Tests"/InstallCodeunits_OneApp_RunOrderPerPart, corpus PR
/// 807). Both are in the pinned corpus. Ids above 99999 could not be published there: the same integer comparison is an
/// assumption. Two subscribers of one codeunit are not
/// pinned (every pin has one routine per codeunit and event). The earlier contradiction,
/// corpus:"LT BF Install Tests"/InstallOrder_AllInstallRows_InSystemRowVersionOrder, is SystemRowVersion of buffered plain Inserts (corpus:"LT UR Block Order Tests"/MainApp_InstallPlainInsert_RowVersionAgainstLaterInsert, corpus:"LT UR Block Order Tests"/TestSession_PlainInsert_RowVersionAgainstLaterInserts),
/// not the run order.
fn order_of(lowered: &Lowered, a: (usize, usize), b: (usize, usize)) -> Order {
    if a.0 == b.0 {
        return Order::Unknown;
    }
    if object_id(lowered, a.0).max(object_id(lowered, b.0)) > HIGHEST_PROBED_ID {
        Order::Assumed(al_builtins::assumptions::Assumption::InstallOrderIdsAboveProbedRange)
    } else {
        Order::Pinned
    }
}

/// What is known of the order of two install routines.
#[derive(Clone, Copy)]
enum Order {
    /// The corpus pins it.
    Pinned,
    /// It rests on an unprobed assumption.
    Assumed(al_builtins::assumptions::Assumption),
    /// Not pinned: what depends on it is refused.
    Unknown,
}

/// The tables whose install rows a test may not read (ADR-046 amendment 1, A2 items a to d), from the
/// static closures of the install routines of the apps under test. The answer depends on the sources only.
///
/// The owner decided that the dependency apps get the refusals of A2 too, whatever they cost. Applied, they lose the
/// baseline case 60293 `RetenPolAllowedTables_IsAllowedTable_UnregisteredTable_IsFalse` (System Application's "Email
/// Installer" and "Retention Policy Installer" both write Retention Policy Allowed Table), so they are worked out and
/// counted (`AL_INSTALL_FACTS=1`, [`facts_of`] with `dependency`) but not applied: docs/owner-review.md.
pub fn facts(lowered: &Lowered, events: &al_vm::events::Registry) -> InstallFacts {
    facts_of(lowered, events, false)
}

/// [`facts`] of the dependency apps (`dependency`) or of the apps under test.
pub fn facts_of(lowered: &Lowered, events: &al_vm::events::Registry, dependency: bool) -> InstallFacts {
    let objs = &lowered.program.objects;
    let app_name = |a: usize| lowered.program.apps.get(a).map_or_else(String::new, |x| x.name.clone());
    let mut out = InstallFacts::default();
    if !dependency {
        // Decision 5: the tables of the apps under test.
        out.under_test_tables = objs
            .heads()
            .iter()
            .enumerate()
            .filter(|(oi, o)| !lowered.dependency[*oi] && o.table.is_some())
            .map(|(oi, _)| oi)
            .collect();
    }
    let add = |map: &mut std::collections::HashMap<usize, String>, t: u32, why: String| {
        map.entry(t as usize).or_insert(why);
    };
    {
        for app in plan(lowered, events, dependency) {
            let name = app_name(app.app);
            for part in [Part::Company, Part::Database] {
                let routines = app.part(part);
                let closures: Vec<Closure> = routines.iter().map(|&(o, r)| closure(lowered, o, r)).collect();
                // A4 item 4: the Company Triggers subscribers of every installed app run in the install session, per company and
                // before the per-company routines ([`company_open`], pinned: see [`cross_app_order`]). Their order against the
                // subscribers of another app is not: what relies on it is a flagged pass.
                if !dependency && part == Part::Company {
                    assume_cross_app_order(lowered, events, &closures, |o| installed(lowered, o, app.app), &mut out);
                }
                if routines.len() < 2 {
                    continue;
                }
                // Amendment 3: the routines run in ascending codeunit id ([`order_of`]); only two subscribers of one
                // codeunit have no known order. A table the order shows is refused only through such a pair; through
                // any other pair it is a flagged pass.
                let order = |i: usize, j: usize| {
                    format!(
                        "{} and {} of {name} are install subscribers of one codeunit in the {} part, and the order BC runs them in is not pinned (ADR-046 amendment 3)",
                        label(lowered, routines[i].0, routines[i].1),
                        label(lowered, routines[j].0, routines[j].1),
                        part.label()
                    )
                };
                // A2 d, kept by amendment 3: BC gives a row a plain Insert wrote its SystemRowVersion only when it writes
                // its insert buffer, later than rows of routines that ran after it
                // (corpus:"LT UR Block Order Tests"/MainApp_InstallPlainInsert_RowVersionAgainstLaterInsert, corpus:"LT UR Block Order Tests"/TestSession_PlainInsert_RowVersionAgainstLaterInserts, the cause of corpus:"LT BF Install Tests"/InstallOrder_AllInstallRows_InSystemRowVersionOrder); this
                // runtime stamps at the Insert. So the row versions of install rows do not follow the run order.
                let rows = format!(
                    "{name} has {} install routines in the {} part, and BC gives a row a plain Insert wrote its SystemRowVersion only when it writes its insert buffer, which this runtime does not model, so the row versions of their rows are not pinned (ADR-046 amendment 3)",
                    routines.len(),
                    part.label()
                );
                for c in &closures {
                    for &t in &c.written {
                        add(&mut out.row_order, t, rows.clone());
                    }
                }
                for (i, c) in closures.iter().enumerate() {
                    for (j, d) in closures.iter().enumerate() {
                        if i == j {
                            continue;
                        }
                        let known = order_of(lowered, routines[i], routines[j]);
                        let hit = |map: &mut InstallFacts, t: u32, why: String| match known {
                            Order::Pinned => {}
                            Order::Assumed(assumption) => {
                                map.assumed.entry(t as usize).or_default().insert(assumption);
                            }
                            Order::Unknown => {
                                map.unknown.entry(t as usize).or_insert(why);
                            }
                        };
                        // A2 a: two routines write one table.
                        for t in c.written.intersection(&d.written) {
                            hit(
                                &mut out,
                                *t,
                                format!("two of its install routines write this table: {}", order(i, j)),
                            );
                        }
                        // A2 b: one reads what another writes; what the reader writes depends on the order.
                        if c.read.intersection(&d.written).next().is_some() {
                            for &t in &c.written {
                                hit(
                                    &mut out,
                                    t,
                                    format!("it reads a table another install routine writes: {}", order(i, j)),
                                );
                            }
                        }
                        // A2 c: a SingleInstance codeunit carries state from one routine to the next.
                        if let Some(&shared) = c.singles.intersection(&d.singles).next() {
                            for &t in c.written.iter().chain(&d.written) {
                                hit(
                                    &mut out,
                                    t,
                                    format!(
                                        "two of its install routines share the SingleInstance codeunit \"{}\": {}",
                                        objs[shared].name,
                                        order(i, j)
                                    ),
                                );
                            }
                        }
                    }
                }
            }
        }
    }
    out
}

/// A4 item 4 (owner decision 2026-10-19): the Company Triggers subscribers of the apps installed before app `app`, and its
/// own, run in its install session before its per-company routines (`closures`, [`company_open`]; pinned, see
/// [`cross_app_order`]). Their order across apps is the assumption `install-company-triggers-cross-app-order`: what the
/// subscribers whose order shows write (`installed_in_session` selects the subscribers of the session), and what a
/// per-company routine that reads it or shares a SingleInstance codeunit with them writes ([`relying_on`]), relies on it.
/// A test that touches such a table is a flagged pass. When one of them cannot run there, the routines do not run.
fn assume_cross_app_order(
    lowered: &Lowered,
    events: &al_vm::events::Registry,
    closures: &[Closure],
    installed_in_session: impl Fn(usize) -> bool,
    out: &mut InstallFacts,
) {
    if closures.is_empty() {
        return;
    }
    let others = cross_app_order(lowered, events, installed_in_session);
    let written: BTreeSet<u32> = others.iter().flat_map(|c| c.written.iter().copied()).collect();
    let singles: BTreeSet<usize> = others.iter().flat_map(|c| c.singles.iter().copied()).collect();
    for t in relying_on(lowered, &written, &singles, closures)
        .into_iter()
        .chain(written.iter().copied())
    {
        (out.assumed.entry(t as usize).or_default())
            .insert(al_builtins::assumptions::Assumption::InstallCompanyTriggersCrossAppOrder);
    }
}

/// The tables the code of `closures` writes where a write depends on other code that runs before it (`written`,
/// `singles`: the tables it changes and the SingleInstance codeunits it reaches), write by write
/// (`install_reliance::relying_writes`; review of PR 9620, round 2).
fn relying_on(
    lowered: &Lowered,
    written: &BTreeSet<u32>,
    singles: &BTreeSet<usize>,
    closures: &[Closure],
) -> BTreeSet<u32> {
    let mut writers: BTreeMap<u32, usize> = BTreeMap::new();
    for t in closures.iter().flat_map(|c| &c.written) {
        *writers.entry(*t).or_default() += 1;
    }
    let sources = crate::install_reliance::Sources { written, singles };
    (closures.iter())
        .filter(|c| c.touches(written, singles))
        .flat_map(|c| crate::install_reliance::relying_writes(lowered, &sources, c, |t| writers.get(&t) == Some(&1)))
        .collect()
}

/// [`assume_cross_app_order`] for the partner dependency apps, whose install session raises the Company Triggers
/// too (`baseline_roots::RootRun::run_app`): installed before one are Microsoft's apps and the partner apps it depends on.
/// A company data recipe that installs a partner app late keeps its marks (a flagged pass where a clean one would do).
fn assume_partner_dependency_company_triggers(
    lowered: &Lowered,
    events: &al_vm::events::Registry,
    out: &mut InstallFacts,
) {
    let objs = &lowered.program.objects;
    let view = InstallView::new(lowered, false);
    let (toolkit, application, partner) = crate::install_orders::dependency_groups(lowered, &view, &BTreeSet::new());
    let deps = depends_on(lowered);
    for app in plan(lowered, events, true)
        .iter()
        .filter(|a| partner.contains(&(a.app as u32)))
    {
        let closures: Vec<Closure> = app.company.iter().map(|&(o, r)| closure(lowered, o, r)).collect();
        let in_session = |o: usize| {
            let of = objs[o].app;
            lowered.dependency[o]
                && (of as usize == app.app
                    || toolkit.contains(&of)
                    || application.contains(&of)
                    || deps[app.app].contains(&of))
        };
        assume_cross_app_order(lowered, events, &closures, in_session, out);
    }
}

/// Issue 9470 item 2 (owner decision 2026-11-29: refuse): in every company the install session of an app under test
/// raises the Company Triggers, and System Application's subscribers raise OnAfterInitialization and OnAfterLogin there
/// (corpus PR 1589, IsInstallSessionTests.al:65). Without backup data the dependency apps' Company Triggers subscribers run
/// only in the session company (decision 5, `install_app_under_test`), so in another declared company neither they nor
/// the subscribers of the two login events run. The tables of the apps under test whose rows there depend on them are
/// `InstallFacts::company_open_elsewhere`, refused in the other declared companies outside install code (al-vm
/// `companies.rs`): what those subscribers can change, and what the apps under test's per-company install code and own
/// Company Triggers subscribers write after they read such a table or reach a SingleInstance codeunit those subscribers
/// reach ([`relying_on`]). Every other table keeps main's answer: install code writes it there as on BC
/// (record/BfInstallTests.al:125-140).
fn refuse_company_open_elsewhere(lowered: &Lowered, events: &al_vm::events::Registry, out: &mut InstallFacts) {
    let missing = company_open_subscribers(lowered, events, |o| lowered.dependency[o]);
    if missing.is_empty() {
        return;
    }
    let missing: Vec<(usize, usize)> = missing
        .into_iter()
        .chain(crate::login::install_login_subscribers(lowered, events))
        .collect();
    let written: BTreeSet<u32> = (missing.iter())
        .flat_map(|&(o, r)| crate::baseline::tables_changed_or_loaded(lowered, o, r))
        .collect();
    let singles: BTreeSet<usize> = (missing.iter())
        .flat_map(|&(o, r)| closure(lowered, o, r).singles)
        .collect();
    let own: Vec<Closure> = (plan(lowered, events, false).into_iter().flat_map(|a| a.company))
        .chain(company_open_subscribers(lowered, events, |o| !lowered.dependency[o]))
        .map(|(o, r)| closure(lowered, o, r))
        .collect();
    let relying = relying_on(lowered, &written, &singles, &own);
    let under_test = &out.under_test_tables;
    out.company_open_elsewhere = (written.iter().chain(&relying))
        .map(|&t| t as usize)
        .filter(|t| under_test.contains(t))
        .collect();
}

/// The facts of `engine`'s program, worked out at the first ask. `AL_INSTALL_FACTS=1` prints them, and the shared
/// tables the dependency apps' per-company install code writes (ADR-046 decision 4, "Not decided": not refused).
pub(crate) fn ensure_facts<'a>(engine: &'a Engine, lowered: &Lowered) -> &'a InstallFacts {
    engine.install_facts.get_or_init(|| {
        let mut f = facts(lowered, &engine.events);
        assume_partner_dependency_company_triggers(lowered, &engine.events, &mut f);
        if engine.test_data.is_none() {
            refuse_company_open_elsewhere(lowered, &engine.events, &mut f);
        }
        if std::env::var_os("AL_INSTALL_FACTS").is_some() {
            print_facts(lowered, &engine.events, &f);
        }
        f
    })
}

fn print_facts(lowered: &Lowered, events: &al_vm::events::Registry, f: &InstallFacts) {
    let objs = &lowered.program.objects;
    let name = |t: usize| objs.get(t).map_or_else(String::new, |o| o.name.clone());
    let d = facts_of(lowered, events, true);
    for (what, map) in [
        ("unknown", &f.unknown),
        ("row order", &f.row_order),
        ("dependency apps, not applied: unknown", &d.unknown),
        ("dependency apps, not applied: row order", &d.row_order),
    ] {
        let mut rows: Vec<(String, &String)> = map.iter().map(|(t, w)| (name(*t), w)).collect();
        rows.sort();
        eprintln!("install facts: {} tables {what}", rows.len());
        for (t, w) in rows {
            eprintln!("install facts: {what}: {t}: {w}");
        }
    }
    let mut shared = BTreeSet::new();
    for app in plan(lowered, events, true) {
        for &(o, r) in &app.company {
            for t in crate::baseline::tables_written(lowered, o, r) {
                if objs.heads().get(t as usize).is_some_and(|x| !per_company(x)) {
                    shared.insert(name(t as usize));
                }
            }
        }
    }
    eprintln!(
        "install facts: {} shared tables written by dependency per-company install code (not refused): {}",
        shared.len(),
        shared.into_iter().collect::<Vec<_>>().join(", ")
    );
    let ids = |a: &BTreeSet<al_builtins::assumptions::Assumption>| a.iter().map(|a| a.info().id).collect::<Vec<_>>();
    let mut assumed: Vec<String> = (f.assumed.iter())
        .map(|(t, a)| format!("{}: {}", name(*t), ids(a).join(", ")))
        .collect();
    assumed.sort();
    eprintln!(
        "install facts: {} tables assumed: {}",
        assumed.len(),
        assumed.join("; ")
    );
}

/// Runs the install code of the apps under test, one app after the other in dependency order (decision 3, steps 4a and
/// 4b; amendment 1, A3 and A4). Returned, per routine that could not run: the tables it touches and why, so tests that
/// touch them are reported not run. Each routine commits when it ends; one that stops is rolled back. Returned too: the
/// notes of the install-order proof, every reason of every tie (al-runner issue 9058; `--verbose` prints them).
pub(crate) fn run_apps_under_test(
    lowered: &Lowered,
    session: &mut Session,
) -> (Vec<al_vm::SkippedInstall>, Vec<String>) {
    let engine = session.engine.clone();
    ensure_facts(&engine, lowered);
    let mut skipped = Vec::new();
    let mut notes = Vec::new();
    let company = session.set_company("");
    session.set_company(&company);
    // BC's install session has no client (`Session::set_install_without_client`).
    session.set_install_without_client(true);
    let view = InstallView::new(lowered, crate::host::publish_order_known());
    let under_test = apps_under_test(lowered);
    if under_test.len() > 1 {
        let written = tables_install_code_may_write(lowered, &engine);
        // A table only its own app's install code writes, with the rows constants show (al-runner issue 6971).
        if written.is_ok() {
            session.set_install_rows(Some(crate::install_rows::install_rows(lowered, &engine)));
        }
        session.set_install_written_tables(Some(written));
    }
    let plans: Vec<AppInstall> = plan(lowered, &engine.events, false);
    // Microsoft's apps under test install before the partner apps under test (ADR-046 amendment 7, `install_orders.rs`).
    let (microsoft, partner) = crate::install_orders::split_microsoft(lowered, &view, &under_test);
    let mut inst = UnderTestInstalls {
        lowered,
        plans: &plans,
        company: &company,
        skipped: &mut skipped,
        notes: &mut notes,
    };
    for app in plans.iter().filter(|a| microsoft.contains(&(a.app as u32))) {
        if app.company.is_empty() && app.database.is_empty() {
            continue;
        }
        // One app at a time: the apps under test after it are not installed yet (`InstallView`).
        view.apply(session, app.app as u32, &microsoft, &partner);
        crate::install_orders::AppInstalls::install(&mut inst, session, app.app as u32);
    }
    let group = crate::install_orders::PartnerGroup {
        view: &view,
        group: partner.clone(),
        held: BTreeSet::new(),
        apps: plans
            .iter()
            .filter(|a| partner.contains(&(a.app as u32)) && !(a.company.is_empty() && a.database.is_empty()))
            .map(|a| a.app as u32)
            .collect(),
    };
    crate::install_orders::install_partner_apps(lowered, session, &group, &mut inst);
    session.set_install_session_id(None);
    // The test session follows: the group 1 filters of the last install session are gone (al-vm `group1_sessions.rs`).
    session.end_group1_install_session();
    session.set_apps_not_installed(None);
    session.set_apps_install_order_unknown(None);
    session.set_install_written_tables(None);
    session.set_install_rows(None);
    session.set_install_without_client(false);
    // The test session does not see the SingleInstance state of the install run (corpus:"LT V Platform Event Tests"/EventLog_RowsWrittenBeforeTheTestSessionStarted, fact 6).
    session.reset_single_instances();
    session.end_install_session_setups();
    session.commit_transaction();
    (skipped, notes)
}

/// The apps under test, for `install_orders::install_partner_apps` and the Microsoft apps before them.
struct UnderTestInstalls<'a> {
    lowered: &'a Lowered,
    plans: &'a [AppInstall],
    company: &'a str,
    skipped: &'a mut Vec<al_vm::SkippedInstall>,
    notes: &'a mut Vec<String>,
}

impl crate::install_orders::AppInstalls for UnderTestInstalls<'_> {
    /// (refusals, notes).
    type Mark = (usize, usize);

    fn mark(&self) -> (usize, usize) {
        (self.skipped.len(), self.notes.len())
    }

    fn rewind(&mut self, &(skipped, notes): &(usize, usize)) {
        self.skipped.truncate(skipped);
        self.notes.truncate(notes);
    }

    fn install(&mut self, session: &mut Session, app: u32) {
        if let Some(k) = self.plans.iter().position(|a| a.app as u32 == app) {
            install_app_under_test(self.lowered, session, &self.plans[k], k, self.company, self.skipped);
        }
    }

    fn refuse(&mut self, tables: BTreeSet<u32>, why: String) {
        self.skipped.push(al_vm::SkippedInstall::new(tables, why));
    }

    fn note(&mut self, line: String) {
        self.notes.push(line);
    }
}

/// Runs the install code of app under test `app` (`k`: its place in the plan), the session's install view set.
fn install_app_under_test(
    lowered: &Lowered,
    session: &mut Session,
    app: &AppInstall,
    k: usize,
    company: &str,
    skipped: &mut Vec<al_vm::SkippedInstall>,
) {
    let engine = session.engine.clone();
    let company = company.to_string();
    // A session of its own (A4 item 1): any id that is positive and not the test session's 1.
    session.set_install_session_id(Some(2 + k as i32));
    // The group 1 filters of the install session before it are gone (al-vm `group1_sessions.rs`).
    session.end_group1_install_session();
    let login = crate::login::after_login_subscribers(lowered, &engine.events);
    // Why the session's language or WorkDate is not known since install code stopped (`stopped_state`): the rest of the
    // app's install code is not run.
    let mut unknown: Option<String> = None;
    for part in [Part::Company, Part::Database] {
        let routines = app.part(part);
        if routines.is_empty() {
            continue;
        }
        // Decision 3, step 4a: the per-company part once in each declared company, in list order (the session
        // company first: corpus:"LT BF Install Tests"/InstallLog_RowsOfThisApp_InIdOrder, rows #1-#6, and
        // corpus:"LT AV Install Order"/InstallCodeunit_PerDatabaseAndPerCompany_OrderAndCount, `first per-company run`); one company completes
        // before the next starts (corpus:"LT BF Install Tests"/InstallOrder_AllInstallRows_InSystemRowVersionOrder). Without `--companies`, the session company only.
        let companies: Vec<String> = match part {
            Part::Database => vec![String::new()],
            Part::Company if session.companies().is_empty() => vec![company.clone()],
            Part::Company => session.companies().to_vec(),
        };
        for in_company in companies {
            // A4 item 2: SingleInstance state starts again in each company and in the per-database part.
            session.reset_single_instances();
            session.set_company(&in_company);
            // A4 item 4: Company Triggers in each company, before the routines. Dependency apps stay in the session
            // company without backup data (decision 5); selected backup companies also run their subscribers
            // (ADR-046 amendment 9).
            let with_dependencies = in_company == company || engine.test_data.is_some();
            if let Some(why) = &unknown {
                let subscribers = if part == Part::Company {
                    company_open_subscribers(lowered, &engine.events, |o| {
                        installed(lowered, o, app.app) && (with_dependencies || !lowered.dependency[o])
                    })
                } else {
                    Vec::new()
                };
                for &(oi, ri) in subscribers.iter().chain(routines) {
                    let why = format!("install code {} was not run: {why}", label(lowered, oi, ri));
                    refuse(lowered, session, skipped, &in_company, &company, ((oi, ri), why));
                }
                continue;
            }
            // The group 1 probe measured the per-company part in the session company (al-vm `group1_sessions.rs`): there the
            // Company Triggers run in the `Login` shape. Off again before the next company or part.
            let measured = part == Part::Company && in_company == company;
            session.set_group1_install_shape(if measured {
                Group1InstallShape::Login(login.clone())
            } else {
                Group1InstallShape::Off
            });
            // The Company Triggers subscribers of the installed apps, for the refusals below (`company_open` runs them).
            let open_subscribers = company_open_subscribers(lowered, &engine.events, |o| {
                installed(lowered, o, app.app) && (with_dependencies || !lowered.dependency[o])
            });
            let open = if part == Part::Company {
                company_open(lowered, session, skipped, with_dependencies, false)
            } else {
                Ok(())
            };
            session.end_group1_install_routine(open.is_ok());
            match open {
                Err(stopped) => {
                    let refused: Vec<_> = open_subscribers.iter().chain(routines).copied().collect();
                    unknown = stopped.roll_back(lowered, session, skipped, (&in_company, &company), &refused);
                    let why = stopped.why;
                    // What the subscribers wrote before the one that could not run is rolled back, and BC would have
                    // kept it: a test that touches what any of them can write is not run either.
                    for &(so, sr) in &open_subscribers {
                        refuse(
                            lowered,
                            session,
                            skipped,
                            &in_company,
                            &company,
                            (
                                (so, sr),
                                format!(
                                    "Company Triggers subscriber {} in the install session of {} could not run: {why}",
                                    label(lowered, so, sr),
                                    lowered
                                        .program
                                        .apps
                                        .get(app.app)
                                        .map(|a| a.name.as_str())
                                        .unwrap_or("an app under test")
                                ),
                            ),
                        );
                    }
                    for &(oi, ri) in routines {
                        refuse(
                            lowered,
                            session,
                            skipped,
                            &in_company,
                            &company,
                            (
                                (oi, ri),
                                format!(
                                    "install routine {} could not run: Company Triggers before it: {why}",
                                    label(lowered, oi, ri)
                                ),
                            ),
                        );
                    }
                }
                Ok(()) => {
                    session.commit_transaction();
                    for &(oi, ri) in routines {
                        session.set_group1_install_shape(group1_trigger_shape(lowered, measured, (oi, ri)));
                        if let Some(why) = &unknown {
                            let why = format!("install code {} was not run: {why}", label(lowered, oi, ri));
                            refuse(lowered, session, skipped, &in_company, &company, ((oi, ri), why));
                        } else if let Err(stopped) = watching_skipped(lowered, session, skipped, &[(oi, ri)], |s| {
                            run_routine(lowered, s, oi, ri)
                        }) {
                            session.end_group1_install_routine(false);
                            unknown =
                                stopped.roll_back(lowered, session, skipped, (&in_company, &company), &[(oi, ri)]);
                            refuse(
                                lowered,
                                session,
                                skipped,
                                &in_company,
                                &company,
                                (
                                    (oi, ri),
                                    format!(
                                        "install routine {} could not run: {}",
                                        label(lowered, oi, ri),
                                        stopped.why
                                    ),
                                ),
                            );
                        } else {
                            session.end_group1_install_routine(true);
                            // A routine that ran is durable before the next one starts: a later one that cannot run
                            // must not take its writes with it.
                            al_builtins::native::Ctx::commit(session).expect("commit");
                        }
                    }
                }
            }
            session.set_group1_install_shape(Group1InstallShape::Off);
        }
        session.set_company(&company);
    }
}

/// The group 1 shape install routine `(oi, ri)` runs in (al-vm `group1_sessions.rs`): `InstallTrigger` of it for an install
/// codeunit's OnInstallAppPerCompany trigger where the probe measured it (`measured`: the per-company part in the session
/// company, corpus:"LT G1S XA Log"/OnAfterLogin); `Off` for every other routine (an "Extension Triggers" subscriber among them).
pub(crate) fn group1_trigger_shape(lowered: &Lowered, measured: bool, (oi, ri): (usize, usize)) -> Group1InstallShape {
    let objs = &lowered.program.objects;
    if measured
        && is_install(&objs.heads()[oi])
        && crate::baseline::trigger(&objs[oi], Part::Company.event()) == Some(ri)
    {
        Group1InstallShape::InstallTrigger((oi, ri))
    } else {
        Group1InstallShape::Off
    }
}

/// Records that install routine `what.0` could not run in company `in_company` (`what.1` says why). In the session
/// company, or in the per-database part, a test that touches a table the routine touches is not run. In another declared
/// company (`--companies`, ADR-046 decision 6) the tables the routine would have written there are not known: a shared one
/// everywhere (a test that touches it is not run), a per-company one only in that company, refused at run time
/// (`Session::mark_company_unknown`).
fn refuse(
    lowered: &Lowered,
    session: &mut Session,
    skipped: &mut Vec<al_vm::SkippedInstall>,
    in_company: &str,
    session_company: &str,
    what: ((usize, usize), String),
) {
    let ((oi, ri), why) = what;
    let engine = session.engine.clone();
    // A routine the compile for a selection left out: the run is redone on the full run's compile, whatever the tests
    // touch (al-runner issue 6924).
    crate::runtime::narrowing::note_install(&engine, &why);
    if in_session_company(in_company, session_company) {
        skipped.push(skipped_at_home(&engine, lowered, (oi, ri), why));
    } else {
        let tables = refused_tables(&engine, lowered, (oi, ri), false);
        refuse_in_other_company(lowered, session, skipped, in_company, tables, why);
    }
}

/// What [`refuse`] records in the session company or the per-database part for install code `(oi, ri)` that could not
/// run (`why`): the tables it touches ([`touched`]), apart. Those it touches when its reach leaves out the subscribers of
/// the ten table events of a table it only reads in a measured shape (`runtime::subscribers_reached_reading`) are
/// `tables`; those only the full reach adds are `assumed` (record/table-events-reads/TiReadEventTests.al; its
/// readers: `runtime::Assumed`).
fn skipped_at_home(engine: &Engine, lowered: &Lowered, (oi, ri): (usize, usize), why: String) -> al_vm::SkippedInstall {
    let all = touched(engine, lowered, oi, ri);
    let reading = crate::runtime::subscribers_reached_reading(engine, lowered, &[(oi, ri)]);
    let tables = touched_through(lowered, oi, ri, reading);
    let assumed = all.difference(&tables).copied().collect();
    al_vm::SkippedInstall { tables, assumed, why }
}

/// The tables [`refuse`] names for install code `(oi, ri)` from its static reach: in the session company or the
/// per-database part (`at_home`) the tables it touches ([`touched`]), in another declared company the tables it and the
/// subscribers it reaches write, through a RecordRef too (`baseline::tables_written_or_loaded`; probe n23 of the review
/// of al-runner PR 8119).
fn refused_tables(engine: &Engine, lowered: &Lowered, (oi, ri): (usize, usize), at_home: bool) -> BTreeSet<u32> {
    if at_home {
        return touched(engine, lowered, oi, ri);
    }
    with_subscribers(engine, lowered, (oi, ri), crate::baseline::tables_written_or_loaded)
}

/// The tables `of` finds for install code `(oi, ri)` and for each subscriber it reaches.
fn with_subscribers(
    engine: &Engine,
    lowered: &Lowered,
    (oi, ri): (usize, usize),
    of: fn(&Lowered, usize, usize) -> BTreeSet<u32>,
) -> BTreeSet<u32> {
    let mut tables = of(lowered, oi, ri);
    for (so, sr) in crate::runtime::subscribers_reached(engine, lowered, oi, ri) {
        tables.extend(of(lowered, so, sr));
    }
    tables
}

/// Whether install code that runs in `in_company` runs in the session company or in the per-database part (`""`).
fn in_session_company(in_company: &str, session_company: &str) -> bool {
    in_company.is_empty() || in_company == session_company
}

/// Records that install code that ran in declared company `in_company`, not the session company, may have written the
/// tables `written` there, which are then not known: a shared one everywhere (a test that touches it is not run), a
/// per-company one only in that company, refused at run time (`Session::mark_company_unknown`).
fn refuse_in_other_company(
    lowered: &Lowered,
    session: &mut Session,
    skipped: &mut Vec<al_vm::SkippedInstall>,
    in_company: &str,
    mut written: BTreeSet<u32>,
    why: String,
) {
    written.retain(|&x| !crate::runtime::listed_from_objects(lowered, x));
    let heads = lowered.program.objects.heads();
    let (per, shared): (BTreeSet<u32>, BTreeSet<u32>) = written
        .into_iter()
        .partition(|&t| heads.get(t as usize).is_some_and(per_company));
    let why = format!("{why} (in company {in_company}, ADR-046 decision 6)");
    for t in per {
        session.mark_company_unknown(in_company, t, why.clone());
    }
    if !shared.is_empty() {
        skipped.push(al_vm::SkippedInstall::new(shared, why));
    }
}

/// Whether the app of object `o` is installed when app `app` (an app under test) installs: a dependency app (the install
/// baseline installs them first), an app under test before it in dependency order, or the app itself.
fn installed(lowered: &Lowered, o: usize, app: usize) -> bool {
    lowered.dependency[o] || lowered.program.objects[o].app as usize <= app
}

/// The apps (indexes in `Program::apps`) each app depends on, directly or through other apps.
fn depends_on(lowered: &Lowered) -> Vec<BTreeSet<u32>> {
    let apps = &lowered.program.apps;
    let norm = |s: &str| {
        s.trim()
            .trim_start_matches('{')
            .trim_end_matches('}')
            .to_ascii_lowercase()
    };
    let direct: Vec<Vec<u32>> = apps
        .iter()
        .map(|a| {
            a.dependencies
                .iter()
                .filter_map(|d| apps.iter().position(|b| norm(&b.id) == norm(d)).map(|i| i as u32))
                .collect()
        })
        .collect();
    (0..apps.len())
        .map(|i| {
            let mut seen = BTreeSet::new();
            let mut stack = direct[i].clone();
            while let Some(d) = stack.pop() {
                if seen.insert(d) {
                    stack.extend(direct[d as usize].iter().copied());
                }
            }
            seen
        })
        .collect()
}

/// What the session sees while app `installing` installs, one of the apps of `group` that install one after the other in
/// dependency order: the apps of `group` that depend on it are not installed yet, nor are the apps of
/// `held`; the apps of `group` with no dependency path to it in either direction have no known order to it. BC installs one
/// app at a time in dependency order and an app's install code sees only the apps installed before it and itself: during
/// XApp A's install no subscriber of XApp B (which depends on A) or of the main app ran and `NavApp.GetModuleInfo` of B
/// was false; during B's install A's and B's subscribers ran, the main app's did not (corpus branch
/// al-runtime-rs-staging-y3: corpus:"LT Install Order Subscribers"/InstallOfA_SubscribersOfDependentApps (A's install), corpus:"LT Install Order Subscribers"/InstallOfA_SeesDependentApp
/// (GetModuleInfo of B), corpus:"LT Install Order Subscribers"/InstallOfB_Subscribers (B's install), corpus:"LT Install Order Subscribers"/TestTime_Subscribers (test time); fixtures corpus:"LT Y3 XA Install",
/// corpus:"LT Y3 XA Self Subs", corpus:"LT Y3 XB Install", corpus:"LT Y3 XB Subs"). Nothing pins the order of two apps with no
/// dependency path between them, so what one of them could see of the other is refused (`Session::set_apps_install_order_unknown`).
///
/// `listed_order`: the run publishes the apps of the group in the order `Program::apps` lists them
/// (`host::publish_order_known`), so two of them with no dependency path between them install in that order.
pub(crate) struct InstallView {
    deps: Vec<BTreeSet<u32>>,
    listed_order: bool,
}

impl InstallView {
    pub(crate) fn new(lowered: &Lowered, listed_order: bool) -> Self {
        InstallView {
            deps: depends_on(lowered),
            listed_order,
        }
    }

    /// (not installed, order unknown) while `installing` installs, with `fixed` an install order the runner chose for some
    /// apps of `group` with no dependency path between them (ADR-046 amendment 7, `install_orders.rs`) and `reads` the
    /// edges "x's install reads from y's" the proof counted (`install_proof::Graph::reads`). An app of `fixed` listed
    /// before `installing` is installed. One listed after it is not installed only when `reads` has the edge
    /// (`installing`, it): then the proof also runs `installing` with it installed first. Every other one stays of
    /// unknown order, so a meet with it is noted (ADR-079 decision 3, clarification of 2026-11-23, review round 2).
    pub(crate) fn of_ordered(
        &self,
        installing: u32,
        group: &BTreeSet<u32>,
        held: &BTreeSet<u32>,
        fixed: &[u32],
        reads: &BTreeSet<(u32, u32)>,
    ) -> (BTreeSet<u32>, BTreeSet<u32>) {
        let mut not_installed = held.clone();
        let mut unknown = BTreeSet::new();
        let at = |a: u32| fixed.iter().position(|&f| f == a);
        for &g in group {
            if g == installing || self.needs(installing, g) {
                continue;
            }
            if self.needs(g, installing) {
                not_installed.insert(g);
            } else if let (Some(i), Some(j)) = (at(installing), at(g)) {
                if j < i {
                    not_installed.remove(&g);
                } else if reads.contains(&(installing, g)) {
                    not_installed.insert(g);
                } else {
                    not_installed.remove(&g);
                    unknown.insert(g);
                }
            } else if self.listed_order && g > installing {
                not_installed.insert(g);
            } else if self.listed_order {
                not_installed.remove(&g);
            } else {
                not_installed.remove(&g);
                unknown.insert(g);
            }
        }
        (not_installed, unknown)
    }

    /// Whether the apps of a group install in the order the run lists them (`host::publish_order_known`).
    pub(crate) fn listed(&self) -> bool {
        self.listed_order
    }

    /// Whether app `a` depends on app `b`, directly or through other apps.
    pub(crate) fn needs(&self, a: u32, b: u32) -> bool {
        self.deps.get(a as usize).is_some_and(|d| d.contains(&b))
    }

    /// Sets what the session sees while `installing` installs.
    pub(crate) fn apply(&self, session: &mut Session, installing: u32, group: &BTreeSet<u32>, held: &BTreeSet<u32>) {
        self.apply_ordered(session, installing, group, held, &[], &BTreeSet::new());
    }

    /// [`InstallView::apply`] with an install order chosen for the apps of `fixed` and the edges `reads` the proof
    /// counted ([`InstallView::of_ordered`]).
    pub(crate) fn apply_ordered(
        &self,
        session: &mut Session,
        installing: u32,
        group: &BTreeSet<u32>,
        held: &BTreeSet<u32>,
        fixed: &[u32],
        reads: &BTreeSet<(u32, u32)>,
    ) {
        let (not_installed, unknown) = self.of_ordered(installing, group, held, fixed, reads);
        session.set_apps_not_installed(Some(not_installed));
        session.set_apps_install_order_unknown(Some(unknown));
        session.set_installing_app(Some(installing));
    }
}

/// The app ids of Microsoft's test-toolkit apps: what BcContainerHelper's `Import-TestToolkitToBcContainer` publishes and
/// installs into a container whose application apps are installed already (BcContainerHelper 6.1.12 HelperFunctions.ps1:381-407,
/// `GetTestToolkitApps`: Permissions Mock, Test Runner, Any, Library Assert, Library Variable Storage, System Application Test
/// Library, Business Foundation Test Libraries, Application Test Library, Tests-TestLibraries, AI Test Toolkit). BCApps' CI
/// builds its test containers the same way. The ids are the apps' manifests' (the same in the three supported majors).
/// Owner decision 2026-10-30 (ADR-046 amendment 6): the application apps install before these.
pub(crate) const TEST_TOOLKIT_APP_IDS: &[&str] = &[
    "40860557-a18d-42ad-aecb-22b7dd80dc80", // Permissions Mock
    "23de40a6-dfe8-4f80-80db-d70f83ce8caf", // Test Runner
    "e7320ebb-08b3-4406-b1ec-b4927d3e280b", // Any
    "dd0be2ea-f733-4d65-bb34-a28f4624fb14", // Library Assert
    "5095f467-0a01-4b99-99d1-9ff1237d286f", // Library Variable Storage
    "9856ae4f-d1a7-46ef-89bb-6ef056398228", // System Application Test Library
    "bee8cf2f-494a-42f4-aabd-650e87934d39", // Business Foundation Test Libraries
    "d852d5d2-a39d-4179-baeb-f99a19e32510", // Application Test Library
    "5d86850b-0d76-4eca-bd7b-951ad998e997", // Tests-TestLibraries
    "2156302a-872f-4568-be0b-60968696f0d5", // AI Test Toolkit
];

/// The dependency apps (indexes in `Program::apps`) whose id is in [`TEST_TOOLKIT_APP_IDS`].
pub(crate) fn test_toolkit_apps(lowered: &Lowered) -> BTreeSet<u32> {
    let norm = |s: &str| {
        s.trim()
            .trim_start_matches('{')
            .trim_end_matches('}')
            .to_ascii_lowercase()
    };
    lowered
        .program
        .apps
        .iter()
        .enumerate()
        .filter(|(_, a)| a.dependency && TEST_TOOLKIT_APP_IDS.contains(&norm(&a.id).as_str()))
        .map(|(i, _)| i as u32)
        .collect()
}

/// The apps (indexes in `Program::apps`) that have an object the run treats as under test.
pub(crate) fn apps_under_test(lowered: &Lowered) -> BTreeSet<u32> {
    let objs = &lowered.program.objects;
    (0..objs.len())
        .filter(|&oi| !lowered.dependency[oi])
        .map(|oi| objs[oi].app)
        .collect()
}

/// The subscribers of `Company Triggers` OnCompanyOpen, then OnCompanyOpenCompleted, that are not manual and whose object
/// `keep` selects, each event in ascending codeunit id (across apps an assumption: [`cross_app_order`]).
pub(crate) fn company_open_subscribers(
    lowered: &Lowered,
    events: &al_vm::events::Registry,
    keep: impl Fn(usize) -> bool,
) -> Vec<(usize, usize)> {
    COMPANY_OPEN_EVENTS
        .iter()
        .flat_map(|event| company_trigger_subscribers(lowered, events, event, &keep))
        .collect()
}

/// The two Company Triggers events the install session raises per company, in the order it raises them.
const COMPANY_OPEN_EVENTS: [&str; 2] = ["oncompanyopen", "oncompanyopencompleted"];

/// The subscribers of `Company Triggers` `event` (lower case) that are not manual and whose object `keep` selects, in
/// ascending codeunit id.
fn company_trigger_subscribers(
    lowered: &Lowered,
    events: &al_vm::events::Registry,
    event: &str,
    keep: &impl Fn(usize) -> bool,
) -> Vec<(usize, usize)> {
    let objs = &lowered.program.objects;
    let mut subs: Vec<(usize, usize)> = events
        .subscribers
        .get(&(al_vm::events::COMPANY_TRIGGERS, event.to_string()))
        .into_iter()
        .flatten()
        .filter(|s| !s.manual && keep(s.object))
        .map(|s| (s.object, s.routine))
        .collect();
    subs.sort_by_key(|&(o, _)| objs[o].id.unwrap_or(0));
    subs
}

/// The closures of the Company Triggers subscribers in the install session of app `app` whose order against a subscriber
/// of another installed app to the same event shows: one of the two writes a table the other reads or writes, or both
/// reach one SingleInstance codeunit. That the subscribers of an app installed earlier run there, per company and before
/// the per-company install routines, is pinned by events/subscriber-order/BwSubscriberOrderTests.al:24-33, :74-104 (XApp A's
/// counter) and install-upgrade/IcInstallCanCreateTaskTests.al:180-181 (XApp A, both events); for Microsoft's System
/// Application by install-upgrade/IsInstallSessionTests.al:71 (its OnCompanyOpen and OnCompanyOpenCompleted subscribers
/// alone raise the OnAfterInitialization and OnAfterLogin logged there). The order across apps is the assumption
/// `install-company-triggers-cross-app-order`; inside one app it is ascending codeunit id (record/BfInstallTests.al:125-140).
fn cross_app_order(
    lowered: &Lowered,
    events: &al_vm::events::Registry,
    installed_in_session: impl Fn(usize) -> bool,
) -> Vec<Closure> {
    let objs = &lowered.program.objects;
    let shows = |a: &Closure, b: &Closure| {
        a.written.iter().any(|t| b.written.contains(t) || b.read.contains(t))
            || b.written.iter().any(|t| a.read.contains(t))
            || a.singles.intersection(&b.singles).next().is_some()
    };
    let mut out = Vec::new();
    for event in COMPANY_OPEN_EVENTS {
        let subs: Vec<(u32, Closure)> =
            company_trigger_subscribers(lowered, events, event, &installed_in_session)
                .into_iter()
                .map(|(o, r)| (objs[o].app, closure(lowered, o, r)))
                .collect();
        let mut hit = vec![false; subs.len()];
        for i in 0..subs.len() {
            for j in i + 1..subs.len() {
                if subs[i].0 == subs[j].0 {
                    continue;
                }
                if shows(&subs[i].1, &subs[j].1) {
                    hit[i] = true;
                    hit[j] = true;
                }
            }
        }
        out.extend(subs.into_iter().zip(hit).filter(|(_, h)| *h).map(|((_, c), _)| c));
    }
    out
}

/// Runs the Company Triggers OnCompanyOpen and OnCompanyOpenCompleted subscribers in the install session of app `app`, as
/// BC does in each company before the per-company install routines (corpus:"LT BF Install Tests"/InstallLog_RowsOfThisApp_InIdOrder,
/// subscribers at corpus:"LT BF Company Open Subs"), and to the subscribers of every app installed before it
/// ([`cross_app_order`]); their order across apps is an assumption: the tables that relies on mark the tests that touch them
/// (`facts`, `InstallFacts::assumed`). A subscriber of
/// any app that cannot run here stops the app's per-company install routines, and what it and they touch is refused.
///
/// `with_dependencies` false (a company other than the session company under `--companies`): the dependency apps'
/// subscribers do not run there without backup data (ADR-046 decision 5, amendment 2). Selected backup companies also
/// run their subscribers (ADR-046 amendment 9). They run with the tables of `skipped` watched ([`watching_skipped`]).
///
/// A subscriber of an app whose install order against the installing app is not known (`InstallView`) stops the
/// install code when its app is not a dependency app (an app under test while an app under test installs).
/// `partner_session`: the install session of a partner dependency app (`baseline_roots::RootRun::run_app`), where such
/// a subscriber of a partner dependency app stops it too. Every other caller skips a dependency app's subscriber of
/// unknown order.
pub(crate) fn company_open(
    lowered: &Lowered,
    session: &mut Session,
    skipped: &[al_vm::SkippedInstall],
    with_dependencies: bool,
    partner_session: bool,
) -> Result<(), Stopped> {
    let engine = session.engine.clone();
    // What the session sees while the app installs (`InstallView::apply_ordered`, set by the caller).
    let unknown = session.apps_install_order_unknown().cloned().unwrap_or_default();
    let not_installed = session.apps_not_installed().cloned().unwrap_or_default();
    let objs = &lowered.program.objects;
    if let Some(&(o, r)) = company_open_subscribers(lowered, &engine.events, |o| {
        (partner_session || !lowered.dependency[o]) && unknown.contains(&objs[o].app)
    })
    .first()
    {
        let what = format!("Company Triggers subscriber {} in app", label(lowered, o, r));
        return Err(Stopped {
            why: session.order_unknown_refusal(&what, objs[o].app, None),
            root: (o, r),
            before: session.carried_state(),
            mark: session.store_mut().change_counter(),
            by_runner: true,
            leaves: None,
        });
    }
    let all = company_open_subscribers(lowered, &engine.events, |o| {
        !not_installed.contains(&objs[o].app)
            && (with_dependencies || !lowered.dependency[o])
            && !unknown.contains(&objs[o].app)
    });
    if all.is_empty() {
        return Ok(());
    }
    watching_skipped(lowered, session, skipped, &all, |s| run_subscribers(lowered, s, &all))
}

/// Runs `subs` in order; why the first that cannot run cannot.
fn run_subscribers(lowered: &Lowered, session: &mut Session, subs: &[(usize, usize)]) -> Result<(), Stopped> {
    for &(o, r) in subs {
        if !run_install_code(lowered, session, (o, r), true)? {
            return Ok(());
        }
    }
    Ok(())
}

/// The tables the Company Triggers subscribers of the test session wrote ([`test_session_company_open`]).
#[derive(Debug, Default, Clone)]
pub(crate) struct CompanyOpenWrites {
    /// The first subscriber that wrote, for the reason text.
    pub who: Option<String>,
    pub tables: BTreeSet<u32>,
    /// The first subscriber of the login (a dependency app's, `login.rs`) that wrote: its writes stay in the session.
    pub login: Option<String>,
    /// The tables the login's subscribers (`login`) wrote.
    pub login_tables: BTreeSet<u32>,
    /// What a test may not read in a session that starts from the run's one login a Disabled codeunit on the hub held
    /// (al-testrun runtime/held_login.rs `held_reads`).
    pub held: Option<HeldReads>,
    /// The apps under test's own login subscribers ran where what BC's login does is not known (`login::Login::Own`):
    /// the tables they wrote, and why.
    pub watched_login: Option<(BTreeSet<u32>, &'static str)>,
    /// The tables the apps under test's own login subscribers wrote in the session the pin measured
    /// (`login::Login::Own`): a test that touches one relies on `login-own-registration-reads-alone`.
    pub own_login: BTreeSet<u32>,
    /// What the partner dependency apps' login subscribers left where the session ran them (`partner_login.rs`).
    pub partner_login: crate::partner_login::PartnerLogin,
    /// The login was raised to every subscriber (`login::Login::Raise`): what it left is what `login_replay.rs` checks.
    pub raised: bool,
}

impl CompanyOpenWrites {
    fn reason(&self, what: &str) -> String {
        format!(
            "Company Triggers OnCompanyOpen(Completed) subscriber {} writes the database in the test session before the first test, and {what}: what the test runner does with the writes is not pinned (ADR-046 amendment 1, A4 item 10)",
            self.who.as_deref().unwrap_or("?")
        )
    }

    fn table_name(lowered: &Lowered, t: u32) -> &str {
        lowered.program.objects.get(t as usize).map_or("?", |o| o.name.as_str())
    }

    /// Whether [`CompanyOpenWrites::refuses`] can refuse any routine: a subscriber wrote, or the session starts from the
    /// run's one login (`held`). `false` spares the reach facts.
    pub fn can_refuse(&self) -> bool {
        self.who.is_some() || self.held.is_some()
    }

    /// Why a routine whose static reach is `facts` is not run: its reach can read a table a subscriber wrote. `None` when
    /// no subscriber wrote, the routine cannot see the writes, or its reach is not known: then the routine runs with the
    /// written tables watched, and [`CompanyOpenWrites::touched`] decides after it ran. The tables of `watched_login` are
    /// only watched: in Microsoft's apps the static reach of nearly every write reaches them (`login.rs`).
    pub fn refuses(&self, facts: &crate::runtime::written::ReachFacts, lowered: &Lowered) -> Option<String> {
        if let Some(why) = self.held.as_ref().and_then(|held| held.refuses(facts, lowered)) {
            return Some(why);
        }
        self.who.as_ref()?;
        if facts.unknown.is_some() {
            return None;
        }
        let t = self.tables.intersection(&facts.touched).next()?;
        Some(self.reason(&format!("this test can read table {}", Self::table_name(lowered, *t))))
    }

    /// The tables whose reads and writes a test is watched for: those a subscriber wrote, those of `watched_login`,
    /// `own_login`, and those of `partner_login`.
    pub fn watched(&self) -> BTreeSet<u32> {
        let mut out = self.tables.clone();
        out.extend(self.held.iter().flat_map(|held| held.tables.iter().copied()));
        out.extend(self.watched_login.iter().flat_map(|(t, _)| t.iter().copied()));
        out.extend(self.own_login.iter().copied());
        out.extend(self.partner_login.watched());
        out
    }

    /// After a test that `began`, of the watched tables it touched (`hits`): the one that decides its outcome
    /// ([`CompanyOpenWrites::touched`]), if any. A test that touched a table of `own_login` marks
    /// `login-own-registration-reads-alone`. The other watched tables (an earlier Disabled codeunit's, `run.rs`) are the
    /// caller's to judge on the whole of `hits`: the first table touched can be one of `own_login`.
    pub fn watch_hit(&self, hits: &BTreeSet<u32>, began: bool) -> Option<u32> {
        if !began {
            return None;
        }
        if !self.own_login.is_disjoint(hits) {
            al_builtins::assumptions::assume(al_builtins::assumptions::Assumption::LoginOwnRegistrationReadsAlone);
        }
        let partner = self.partner_login.test_hit(hits);
        (hits.iter())
            .find(|t| {
                self.tables.contains(t)
                    || self.held.as_ref().is_some_and(|held| held.tables.contains(t))
                    || self.watched_login.as_ref().is_some_and(|(w, _)| w.contains(t))
            })
            .copied()
            .or(partner)
    }

    /// Why a test that read or wrote table `t` while it ran is not run: `None` when `t` is not watched.
    pub fn touched(&self, t: u32, lowered: &Lowered) -> Option<String> {
        let name = Self::table_name(lowered, t);
        if self.tables.contains(&t) {
            return Some(self.reason(&format!("this test read or wrote table {name} while it ran")));
        }
        if let Some(held) = self.held.as_ref().filter(|held| held.tables.contains(&t)) {
            return Some(format!(
                "{}: this test read or wrote table {name} while it ran",
                held.tables_why
            ));
        }
        let Some((_, why)) = self.watched_login.as_ref().filter(|(tables, _)| tables.contains(&t)) else {
            return self.partner_login.touched(t, lowered);
        };
        Some(format!(
            "{why}: the login subscribers of the apps under test ran before the first test and wrote table {name}, which this test read or wrote"
        ))
    }
}

/// What a test of a session that starts from the run's one login a Disabled codeunit on the hub held may not touch, and
/// why (al-testrun runtime/held_login.rs `held_reads`): a test whose static reach touches one of `tables` or reads a global of one of
/// `singles` is not run; one whose reach is not known runs with `tables` watched, and is not run when it touched one.
#[derive(Debug, Default, Clone)]
pub(crate) struct HeldReads {
    pub tables: BTreeSet<u32>,
    /// Why a reader of `tables` is not run.
    pub tables_why: &'static str,
    /// SingleInstance codeunits (object index).
    pub singles: BTreeSet<usize>,
    /// Why a reader of `singles` is not run.
    pub singles_why: &'static str,
}

impl HeldReads {
    fn refuses(&self, facts: &crate::runtime::written::ReachFacts, lowered: &Lowered) -> Option<String> {
        let single = match &facts.unknown {
            Some(_) => self.singles.first(),
            None => facts
                .globals_read
                .iter()
                .map(|(o, _)| o)
                .find(|o| self.singles.contains(o)),
        };
        if let Some(o) = single {
            let name = CompanyOpenWrites::table_name(lowered, *o as u32);
            return Some(format!(
                "{}: this test can read the SingleInstance codeunit {name}",
                self.singles_why
            ));
        }
        if facts.unknown.is_some() {
            return None;
        }
        let t = self.tables.intersection(&facts.touched).next()?;
        Some(format!(
            "{}: this test can read table {}",
            self.tables_why,
            CompanyOpenWrites::table_name(lowered, *t)
        ))
    }
}

/// The test session raises Company Triggers OnCompanyOpen, then OnCompanyOpenCompleted, once, before the first test of a
/// codeunit, and not again for later tests (ADR-046 amendment 1, A4 item 10; corpus:"LT BF Company Open Tests"/CompanyOpen_FirstTest_WhatTheSubscribersSaw,
/// corpus:"LT BF Company Open Tests"/CompanyOpen_SecondTest_NotRaisedAgain; corpus:"LT V Platform Event Tests"/EventLog_RowsWrittenBeforeTheTestSessionStarted). Here the subscribers of the apps under test run. What the runner
/// does with the database writes of a subscriber is not pinned: the tables they wrote while they ran are returned, and a
/// test that can read one is not run (`CompanyOpenWrites::refuses` before it starts, `CompanyOpenWrites::touched` after it
/// ran; al-runner issues 5606, 5641). A subscriber that did not run to its end refuses the codeunit. The subscribers of
/// dependency apps do not run here (A4 item 10 names the apps under test only), except the OnCompanyOpenCompleted ones
/// when the session raises the login; otherwise the apps under test's own login subscribers run among them, watched
/// under RequiredTestIsolation = Disabled (`disabled`) and in a session without a client (`login.rs`, al-runner issues
/// 7343, 7717).
///
/// All of it runs with the tables of `skipped` watched (`runtime::skipped_install_tables`): code that reads or writes the
/// rows of install code that did not run to its end refuses the codeunit (review of al-runner PR 8119, probes n15, n16).
///
/// `after_refusal`: the second open of a codeunit whose first one ended with [`NotOpened::retry_own_login`]
/// (`login::decide`).
pub(crate) fn test_session_company_open(
    lowered: &Lowered,
    session: &mut Session,
    disabled: bool,
    skipped: &[al_vm::SkippedInstall],
    after_refusal: bool,
) -> Result<CompanyOpenWrites, NotOpened> {
    match crate::runtime::watching_skipped_installs(lowered, session, skipped, crate::runtime::Assumed::Runs, |s| {
        let opened = open_test_session_company(lowered, s, disabled, after_refusal);
        // The window the partner dependency apps' login subscribers opened (`partner_login::PartnerLogin::watch_after`)
        // closes on every exit.
        let end = s.store_mut().watch_window_end();
        let wrote = opened?;
        match wrote.partner_login.after_open(end, lowered) {
            Some(why) => Err(why.into()),
            None => Ok(wrote),
        }
    }) {
        (Ok(_), Some(why)) => Err(format!(
            "the code that runs when the test session opens the company (Company Triggers subscribers, the login) {why}"
        )
        .into()),
        (opened, _) => opened,
    }
}

/// [`test_session_company_open`] without the watch.
fn open_test_session_company(
    lowered: &Lowered,
    session: &mut Session,
    disabled: bool,
    after_refusal: bool,
) -> Result<CompanyOpenWrites, NotOpened> {
    let engine = session.engine.clone();
    let objs = &lowered.program.objects;
    let mut wrote = CompanyOpenWrites::default();
    // The login (`login.rs`, al-runner issue 7343): raised through the dependency apps' OnCompanyOpenCompleted
    // subscribers, in codeunit id order with the apps under test's own, for a test codeunit that can see what the login
    // leaves; else the apps under test's own login subscribers run where the login is raised, watched in a session the
    // pin does not cover (`login::decide`).
    let watched = crate::login::watched(session, disabled);
    let mut decision = session.test_object.map_or(crate::login::Login::None, |t| {
        crate::login::decide(&engine, lowered, t, watched, after_refusal)
    });
    // Microsoft's code raises OnRegisterAssistedSetup only while the checklist is not set up (the pin measured a session
    // where it was not, the file header of corpus:"LGN Login Checklist Tests", corpus:"LGN Login Checklist Tests"/LoginChecklist_FirstTest_WhatTheSessionSaw): when it is, Microsoft's code decides (review of al-runner
    // issue 7717, round three, probe p6c).
    if let crate::login::Login::Own { events, .. } = &decision {
        if events.iter().any(|e| e.event == "onregisterassistedsetup")
            && crate::login::checklist_set_up(lowered, session)
        {
            decision = crate::login::Login::Raise { fallback: false };
        }
    }
    let raise = matches!(decision, crate::login::Login::Raise { .. });
    let fallback = matches!(decision, crate::login::Login::Raise { fallback: true });
    // Under `--no-client` which login events a web-service session raises is not measured (assumption `no-client-session`):
    // the raised login is refused, before any login code runs.
    if raise && watched == Some(crate::login::NO_CLIENT) {
        return Err(format!("the login: {}", crate::login::NO_CLIENT_RAISE).into());
    }
    let partner = crate::partner_login::subscribers(lowered, &engine.events, raise, watched);
    let (own, watched): (&[crate::login::OwnEvent], _) = match &decision {
        crate::login::Login::Own { events, watched } => (events, *watched),
        crate::login::Login::Refused(why) => return Err(why.clone().into()),
        _ => (&[], None),
    };
    let steps = crate::partner_login::steps(lowered, &engine.events, own, &partner);
    // The subscribers to run, (object, routine); `None` for the login raised to the apps' own subscribers.
    let mut subs: Vec<Option<(usize, usize)>> = Vec::new();
    for event in ["oncompanyopen", "oncompanyopencompleted"] {
        let mut of_event: Vec<(u32, Option<(usize, usize)>)> = engine
            .events
            .subscribers
            .get(&(al_vm::events::COMPANY_TRIGGERS, event.to_string()))
            .into_iter()
            .flatten()
            .filter(|s| !s.manual && (!lowered.dependency[s.object] || (raise && event == "oncompanyopencompleted")))
            .map(|s| (objs[s.object].id.unwrap_or(0), Some((s.object, s.routine))))
            .collect();
        if event == "oncompanyopencompleted" && !steps.is_empty() {
            of_event.push((crate::login::LOGIN_RAISER, None));
        }
        of_event.sort_by_key(|&(id, _)| id);
        subs.extend(of_event.into_iter().map(|(_, s)| s));
    }
    wrote.raised = raise;
    let mut own_wrote = BTreeSet::new();
    for step in subs {
        let Some((o, r)) = step else {
            (own_wrote, wrote.partner_login) = own_login(lowered, session, &steps, watched)?;
            continue;
        };
        let name = label(lowered, o, r);
        let who = format!("Company Triggers OnCompanyOpen(Completed) subscriber {name}");
        if let Some(reason) = crate::runtime::blocked_reason(lowered, o, r) {
            let not = NotOpened::refused_at_lowering(format!("{who} before the first test: {reason}"), o, r);
            return Err(not.after_microsofts_login(lowered, fallback));
        }
        // The subscriber runs here, so what it wrote is what it wrote while it ran, not what its static reach could write:
        // code it did not run (a routine refused at lowering, a run by an id known only at run time, behind a branch that
        // is not taken) wrote nothing (al-runner issue 5641). Code it ran that is not supported raises `Unsupported`.
        let since = session.store_mut().change_counter();
        call_before_first_test(lowered, session, &who, |s| s.call_parameterless_subscriber(o, r))
            .map_err(|not| not.after_microsofts_login(lowered, fallback))?;
        let store = session.store_mut();
        // A change to a computed (platform) table is not a stored row the watch can follow.
        if store.virtual_write_pending() {
            return Err(format!(
                "{who} changed a platform table in the test session before the first test: what the test runner does with the change is not pinned (ADR-046 amendment 1, A4 item 10)"
            )
            .into());
        }
        let changed = store.tables_changed_since(since);
        if changed.is_empty() {
            continue;
        }
        // What the login wrote is in the session for every test of the codeunit (corpus:"LGN Login Checklist Tests"/LoginChecklist_FirstTest_WhatTheSessionSaw,
        // corpus:"LGN Login Checklist Tests"/LoginChecklist_SecondTest_NotRaisedAgain): it is not refused, only noted for the carry rule of Disabled isolation (`run.rs`).
        if lowered.dependency[o] {
            wrote.login.get_or_insert(name);
            wrote.login_tables.extend(changed);
        } else {
            wrote.tables.extend(changed);
            wrote.who.get_or_insert(name);
        }
    }
    match watched {
        Some(why) => wrote.watched_login = Some((own_wrote, why)),
        None => wrote.own_login = own_wrote,
    }
    Ok(wrote)
}

/// Why the codeunit is not run when the test session opens the company, with what `--explain` shows for each of its tests
/// (al-runner issue 8142): the stack that the call which did not end left from (`site`), or the subscriber refused at
/// lowering (`refused_in`, object and routine). Both are empty for every other reason.
#[derive(Debug, Default)]
pub(crate) struct NotOpened {
    pub why: String,
    pub site: Vec<al_vm::FaultFrame>,
    pub refused_in: Option<(usize, usize)>,
    /// The runner refused (a refusal at lowering or `Signal::Unsupported`), not an AL error or another stop.
    pub refusal: bool,
    /// Microsoft's login code, raised with `login::Login::Raise { fallback: true }`, refused in Microsoft's code: the
    /// codeunit runs again from a new session with the apps under test's own login (`runtime::run`).
    pub retry_own_login: bool,
}

impl From<String> for NotOpened {
    fn from(why: String) -> Self {
        Self { why, ..Self::default() }
    }
}

impl NotOpened {
    /// Subscriber `(o, r)` was refused at lowering (`runtime::blocked_reason`) and not called.
    pub(crate) fn refused_at_lowering(why: String, o: usize, r: usize) -> Self {
        Self {
            why,
            site: Vec::new(),
            refused_in: Some((o, r)),
            refusal: true,
            retry_own_login: false,
        }
    }

    /// Sets [`NotOpened::retry_own_login`] when `fallback` and the runner refused in a routine of a dependency app
    /// published by Microsoft: the subscriber refused at lowering, else the innermost frame of the refusal's site.
    fn after_microsofts_login(mut self, lowered: &Lowered, fallback: bool) -> Self {
        let at = self.refused_in.map(|(o, _)| o).or(self.site.last().map(|f| f.object));
        self.retry_own_login =
            fallback && self.refusal && at.is_some_and(|o| crate::login_memo::microsoft_dependency(lowered, o));
        self
    }
}

/// Runs `call`, code that runs as the test session opens the company (`who`). `Err` when it did not end: refused by the
/// runner, failed with an AL error, or stopped another way. The fault site is cleared first, so the site kept is the one
/// this call left from. A refusal's reason ends with the routine and statement it left from (`explain::site_suffix`); a
/// refusal's site is recorded with tracing off too, an error's only with tracing on (`--explain`).
pub(crate) fn call_before_first_test(
    lowered: &Lowered,
    session: &mut Session,
    who: &str,
    call: impl FnOnce(&mut Session) -> Result<(), Signal>,
) -> Result<(), NotOpened> {
    session.clear_fault_site();
    match call(session) {
        Ok(()) => Ok(()),
        Err(Signal::Unsupported(why)) => {
            let site = session.refusal_site().unwrap_or_default().to_vec();
            Err(NotOpened {
                why: format!(
                    "{who} before the first test: {why}{}",
                    crate::explain::site_suffix(&lowered.program, &site)
                ),
                site,
                refusal: true,
                ..NotOpened::default()
            })
        }
        Err(Signal::Error(e)) => Err(NotOpened {
            why: format!(
                "{who} failed before the first test (behaviour not pinned): {}",
                e.message
            ),
            site: session.fault_site().to_vec(),
            ..NotOpened::default()
        }),
        Err(_) => Err(format!("{who} stopped before the first test (not pinned)").into()),
    }
}

/// The login events raised to the apps under test's own subscribers only (`login::Login::Own`), through the event code
/// (`Session::raise_to`), so `OnAfterLogin` stays an isolated event (corpus:"Test Isolated Event Sub Error"). What
/// they wrote is the login's, there for every test of the codeunit (corpus:"LGN Login Checklist Tests"/LoginChecklist_FirstTest_WhatTheSessionSaw, corpus:"LGN Login Checklist Tests"/LoginChecklist_SecondTest_NotRaisedAgain); the tables
/// are answered. Where what BC's login does is not known (`watched`), a change of the session's state other than rows
/// refuses the codeunit. The steps of the partner dependency apps' subscribers run among them (`partner_login::raise`):
/// returned is what each side left.
fn own_login(
    lowered: &Lowered,
    session: &mut Session,
    steps: &[crate::partner_login::Step],
    watched: Option<&'static str>,
) -> Result<(BTreeSet<u32>, crate::partner_login::PartnerLogin), NotOpened> {
    let before = watched.map(|_| session.state_stamp());
    let mut wrote = BTreeSet::new();
    let mut partner = crate::partner_login::PartnerLogin::default();
    for step in steps {
        if step.partner {
            crate::partner_login::raise(lowered, session, step, &mut partner)?;
            continue;
        }
        let since = session.store_mut().change_counter();
        for &(o, r) in &step.subscribers {
            if let Some(reason) = crate::runtime::blocked_reason(lowered, o, r) {
                let why = format!(
                    "login subscriber of an app under test {} before the first test: {reason}",
                    label(lowered, o, r)
                );
                return Err(NotOpened::refused_at_lowering(why, o, r));
            }
        }
        let (po, pr) = step.publisher;
        let what = format!(
            "{} raised to the login subscribers of the apps under test",
            lowered.program.objects[po].routines[pr].name
        );
        let at = session.left_stamp();
        call_before_first_test(lowered, session, &what, |s| s.raise_to(po, pr, &step.subscribers))?;
        let mut change = at.changed(&session.left_stamp());
        let singles = std::mem::take(&mut change.singles);
        crate::partner_login::own_step(lowered, session, singles, &mut partner);
        session.mark_declared_form(&change);
        // On BC the registration events are raised inside Base Application's "Checklist Events" subscriber of the
        // isolated OnAfterLogin, whose own transaction commits before the app's OnAfterLogin subscribers run; an isolated
        // event isolates a subscriber only when nothing is pending (the file header of corpus:"Test Isolated Event Sub Error",
        // corpus:"Test Isolated Event Sub Error"/IsolatedEvent_SucceedingSubscriber_StillRunsAndKeepsItsWrite, corpus:"Test Isolated Event Sub Error"/IsolatedEvent_WithCallerWritePending_SubscriberErrorPropagates).
        if step.event != "onafterlogin" {
            session.commit_transaction();
        }
        wrote.extend(session.store_mut().tables_changed_since(since));
    }
    if session.store_mut().virtual_write_pending() {
        return Err(String::from("the login subscribers of the apps under test changed a platform table in the test session before the first test: what the test runner does with the change is not pinned (ADR-046 amendment 1, A4 item 10)").into());
    }
    if let (Some(why), Some(b)) = (watched, &before) {
        if let Some(what) = b.changed(&session.state_stamp()) {
            return Err(format!(
                "{why}: the login subscribers of the apps under test ran before the first test and changed {what}"
            )
            .into());
        }
    }
    Ok((wrote, partner))
}

/// What the login code does to WorkDate when the test session opens the company: Base Application's `LogInManagement`
/// (codeunit 40) sets it to `GetDefaultWorkDate()`, the date of the last G/L entry in a demo company, else the WorkDate it
/// had. Pinned: WorkDate in the test codeunit's OnRun and in its first test is that date in a demo company with G/L
/// entries (corpus:"LT RL WorkDate Start Tests"/WorkDateAtCodeunitStart, al-runner issue 5743); install code still sees today
/// (corpus:"LT RL Install Ui Tests"/InstallSubscriber_PlainMessageAndOtherUi, corpus:"LT RL Install Ui Tests"/InstallSubscriberPerDatabase_PlainMessage). The rest of the login code (language, user personalization,
/// application areas) does not run here, as before. Without the codeunit, or in a session without a client, nothing changes.
pub(crate) fn login_work_date(engine: &Engine, lowered: &Lowered, session: &mut Session) -> Result<(), String> {
    // `--no-client`: the login code is skipped as in every session without a client, but that the session answers
    // GuiAllowed with false is assumed (`no-client-session`): the session marks its WorkDate reads when there is login
    // code that a session with a client would have run.
    let clientless = session.is_clientless_session();
    if !clientless && !session.has_interactive_client() {
        return Ok(());
    }
    let objs = &lowered.program.objects;
    let Some(object) = objs.heads().iter().position(|o| {
        o.is_kind(al_ir::ObjKind::Codeunit)
            && o.id == Some(al_sema::check::demand::LOGIN_MANAGEMENT)
            && o.name.eq_ignore_ascii_case("LogInManagement")
    }) else {
        return Ok(());
    };
    let Some(routine) = objs[object].routines.iter().position(|r| {
        !r.is_trigger && r.params == 0 && r.name.eq_ignore_ascii_case(al_sema::check::demand::LOGIN_WORK_DATE)
    }) else {
        return Ok(());
    };
    if clientless {
        session.note_clientless_login_skipped();
        return Ok(());
    }
    let why =
        |what: String| format!("the login code that sets WorkDate when the test session opens the company: {what}");
    if let Some(reason) = crate::runtime::blocked_reason(lowered, object, routine) {
        return Err(why(reason));
    }
    // LogInManagement is a SingleInstance codeunit: the session's one instance keeps what the call set.
    let fresh = !session.has_single_instance(object);
    let instance = session.codeunit_instance(object);
    let memo = engine.derived(LoginMemo::default);
    let Some(key) = fresh.then(|| memo_key(session)).flatten() else {
        let called = session.call(object, routine, instance, Vec::new());
        return finish(session, called, why);
    };
    // The threads of a run start their first sessions together: one records, the others wait for its run instead of
    // running the same code beside it.
    let recording = memo.recording.lock().unwrap_or_else(PoisonError::into_inner);
    let found = {
        let mut state = memo.state.lock().unwrap_or_else(PoisonError::into_inner);
        // A warm server runs its next request on the same engine, maybe over other test data.
        if state.backing != Some(key.backing) {
            *state = MemoState {
                backing: Some(key.backing),
                ..Default::default()
            };
        }
        if state.gave_up {
            None
        } else {
            Some(state.runs.iter().find(|r| r.key == key).cloned())
        }
    };
    let Some(found) = found else {
        drop(recording);
        let called = session.call(object, routine, instance, Vec::new());
        return finish(session, called, why);
    };
    // A run recorded over the same baseline by an earlier run of the program, kept in the baseline's file
    // ([`keep_login_records`]): it is taken as if this engine had recorded it.
    let found = found.or_else(|| {
        let record = kept_login_record(&key)?;
        let run = MemoRun {
            key: key.clone(),
            day: record.day,
            globals: record.globals,
            hits: record.hits,
        };
        let mut state = memo.state.lock().unwrap_or_else(PoisonError::into_inner);
        if state.runs.len() == MEMO_RUNS {
            state.runs.remove(0);
        }
        state.runs.push(run.clone());
        Some(run)
    });
    if let Some(run) = found {
        drop(recording);
        memo.replays.fetch_add(1, Ordering::Relaxed);
        {
            let mut inst = instance.borrow_mut();
            for &(g, day, flag) in &run.globals {
                inst.globals[g] = Value::Date(day, flag);
            }
        }
        al_builtins::assumptions::add_hit_bits(run.hits);
        session.set_work_date(run.day);
        return Ok(());
    }
    let hits_before = al_builtins::assumptions::take_hit_bits();
    let before = (
        session.store_mut().change_counter(),
        session.work_date(),
        session.clock_offset_ms(),
        session.last_error.clone(),
    );
    session.enable_impact_trace();
    let called = session.call(object, routine, instance.clone(), Vec::new());
    let touches = session.take_impact_trace();
    session.disable_impact_trace();
    let hits = al_builtins::assumptions::take_hit_bits();
    al_builtins::assumptions::add_hit_bits(hits_before | hits);
    let after = (
        session.store_mut().change_counter(),
        session.work_date(),
        session.clock_offset_ms(),
        session.last_error.clone(),
    );
    let recorded = match &called {
        Ok((Value::Date(day, false), _)) if before == after => {
            replayable(engine, lowered, object, session, &touches, &instance).map(|globals| MemoRun {
                key,
                day: *day,
                globals,
                hits,
            })
        }
        _ => None,
    };
    {
        let mut state = memo.state.lock().unwrap_or_else(PoisonError::into_inner);
        match recorded {
            Some(run) => {
                note_login_record(&run);
                if state.runs.len() == MEMO_RUNS {
                    state.runs.remove(0);
                }
                state.runs.push(run);
            }
            // A run whose effects cannot be replayed: later sessions run the code without waiting for each other.
            None => state.gave_up = true,
        }
    }
    drop(recording);
    finish(session, called, why)
}

/// Sets WorkDate to what the login code answered, or says why it cannot run.
fn finish(
    session: &mut Session,
    called: Result<(Value, Vec<Value>), Signal>,
    why: impl Fn(String) -> String,
) -> Result<(), String> {
    match called {
        Ok((Value::Date(day, false), _)) => {
            session.set_work_date(day);
            Ok(())
        }
        Ok((other, _)) => Err(why(format!("GetDefaultWorkDate answered {}", other.describe()))),
        Err(Signal::Unsupported(r)) => Err(why(r.into_reason())),
        Err(Signal::Error(e)) => Err(why(format!("failed (not pinned): {}", e.message))),
        Err(_) => Err(why("stopped (not pinned)".into())),
    }
}

/// The login code's recorded runs per baseline origin, for the process: those read from a kept baseline's file
/// ([`keep_login_records`]) and those recorded in this process ([`login_records`] gives them to the file). The origin
/// names what the baseline holds; the file's key names the program, the test data and the runtime build, so a record
/// is taken only over the baseline it was recorded on. The newest origins are kept.
static LOGIN_RECORDS: Mutex<Vec<(u64, Vec<crate::baseline::LoginRecord>)>> = Mutex::new(Vec::new());

/// How many baseline origins [`LOGIN_RECORDS`] keeps.
const KEPT_ORIGINS: usize = 8;

fn with_origin<R>(origin: u64, f: impl FnOnce(&mut Vec<crate::baseline::LoginRecord>) -> R) -> R {
    let mut all = LOGIN_RECORDS.lock().unwrap_or_else(PoisonError::into_inner);
    let at = match all.iter().position(|(o, _)| *o == origin) {
        Some(at) => at,
        None => {
            if all.len() == KEPT_ORIGINS {
                all.remove(0);
            }
            all.push((origin, Vec::new()));
            all.len() - 1
        }
    };
    f(&mut all[at].1)
}

/// Makes the login runs read from the file of a kept baseline (origin `origin`) available to its sessions.
pub(crate) fn keep_login_records(origin: u64, records: &[crate::baseline::LoginRecord]) {
    if records.is_empty() {
        return;
    }
    with_origin(origin, |kept| {
        for r in records {
            if !kept.contains(r) {
                kept.push(r.clone());
            }
        }
    });
}

/// The login runs known for the baseline of origin `origin`: read from its file or recorded in this process.
pub(crate) fn login_records(origin: u64) -> Vec<crate::baseline::LoginRecord> {
    let all = LOGIN_RECORDS.lock().unwrap_or_else(PoisonError::into_inner);
    all.iter()
        .find(|(o, _)| *o == origin)
        .map(|(_, r)| r.clone())
        .unwrap_or_default()
}

fn note_login_record(run: &MemoRun) {
    let record = crate::baseline::LoginRecord {
        company: run.key.company.clone(),
        work_date: run.key.work_date,
        day: run.day,
        globals: run.globals.clone(),
        hits: run.hits,
    };
    with_origin(run.key.baseline, |kept| {
        kept.retain(|r| !(r.company == record.company && r.work_date == record.work_date));
        kept.push(record);
        if kept.len() > MEMO_RUNS {
            kept.remove(0);
        }
    });
}

fn kept_login_record(key: &MemoKey) -> Option<crate::baseline::LoginRecord> {
    let all = LOGIN_RECORDS.lock().unwrap_or_else(PoisonError::into_inner);
    let (_, records) = all.iter().find(|(o, _)| *o == key.baseline)?;
    records
        .iter()
        .find(|r| r.company == key.company && r.work_date == key.work_date)
        .cloned()
}

/// How many recorded runs of the login code an engine keeps (the oldest goes first): one per state of the database a
/// session starts from, and the sessions of a run usually share one.
const MEMO_RUNS: usize = 8;

/// The login code's recorded runs, per engine (`Engine::derived`). Without them, each of a run's threads builds the
/// tables `GetDefaultWorkDate` reads from the test data (every G/L entry) only to find the last posting date.
#[derive(Default)]
pub(crate) struct LoginMemo {
    state: Mutex<MemoState>,
    /// Held while a session looks for a recorded run and records one.
    recording: Mutex<()>,
    /// How often a recorded run was replayed (for tests).
    pub(crate) replays: AtomicU64,
}

/// The recorded runs over one test data.
#[derive(Default)]
struct MemoState {
    backing: Option<(u64, u64)>,
    runs: Vec<MemoRun>,
    /// A run could not be replayed: the sessions run the code and no longer wait for each other.
    gave_up: bool,
}

/// What a run of the login code can depend on: the database (the baseline the session started from, while no table
/// changed since, and who offers the rows of the untouched tables), the company and WorkDate. LogInManagement's
/// instance is a new one, as the session made no use of it before. The run reads no other session state
/// ([`replayable`]).
#[derive(Clone, PartialEq)]
struct MemoKey {
    baseline: u64,
    backing: (u64, u64),
    company: String,
    work_date: i32,
}

#[derive(Clone)]
struct MemoRun {
    key: MemoKey,
    day: i32,
    /// The globals of LogInManagement the run may have changed, and their Date values after it.
    globals: Vec<(usize, i32, bool)>,
    /// The assumption marks the run made.
    hits: al_builtins::assumptions::HitBits,
}

/// The key of the session's state, whose LogInManagement instance is new; `None` when a run may be neither recorded
/// nor replayed now: the session notes the code it runs (coverage, the impact trace), a table changed since it started
/// from its baseline (install code, what an earlier codeunit left), it has no baseline, or who offers the rows of its
/// untouched tables is not known.
fn memo_key(session: &mut Session) -> Option<MemoKey> {
    if session.notes_code_run() {
        return None;
    }
    let backing = session.store_mut().backing_identity()?;
    let baseline = session.baseline_origin()?;
    Some(MemoKey {
        baseline,
        backing,
        company: session.access_company().to_string(),
        work_date: session.work_date(),
    })
}

/// The globals of LogInManagement a run may have changed and their values after it, when the run can be replayed: it raised no event, wrote nothing,
/// used no page, report or .NET, read only stored tables, and the routines it called read no session state but
/// WorkDate, change none, are all known, and name no global of another codeunit; the globals they may change hold Dates.
fn replayable(
    engine: &Engine,
    lowered: &Lowered,
    object: usize,
    session: &Session,
    touches: &al_vm::impact::Touches,
    instance: &Rc<RefCell<al_builtins::value::Instance>>,
) -> Option<Vec<(usize, i32, bool)>> {
    use crate::runtime::written::state;
    let quiet = touches.events.is_empty()
        && touches.writes.is_empty()
        && touches.pages.is_empty()
        && touches.reports.is_empty()
        && !touches.dotnet
        && touches.tables.iter().all(|&t| session.table_stamp(t).is_some());
    if !quiet {
        return None;
    }
    let mut routines: Vec<(usize, usize)> = touches.routines.iter().copied().collect();
    routines.sort_unstable();
    let index = engine.derived(|| crate::runtime::written::ReachIndex::new(&engine.events, lowered));
    let facts = crate::runtime::written::routines_facts(&engine.events, lowered, &index, &routines);
    let clean = facts.unknown.is_none()
        && facts.writes.is_empty()
        && !facts.writes_any
        && facts.state_writes == 0
        && facts.state_reads & !state::WORK_DATE == 0
        && facts
            .globals_read
            .iter()
            .chain(&facts.globals_written)
            .all(|&(o, _)| o == object);
    if !clean {
        return None;
    }
    // The globals the routines may change (assign, hand to a `var` parameter, call a method on, clear) are taken as
    // they are after the run, and must all hold Dates, which are plain values; the others kept their new instance's
    // values. A record or another handle among them turns the replay off.
    let inst = instance.borrow();
    let mut written: Vec<usize> = facts.globals_written.iter().map(|&(_, g)| g).collect();
    written.sort_unstable();
    written
        .into_iter()
        .map(|g| match inst.globals.get(g) {
            Some(Value::Date(d, f)) => Some((g, *d, *f)),
            _ => None,
        })
        .collect()
}

/// Install code that did not run to its end: why, and what `stopped_state::roll_back_stopped_install` needs.
pub(crate) struct Stopped {
    pub(crate) why: String,
    root: (usize, usize),
    /// The session language and WorkDate right before `root` ran.
    before: al_vm::CarriedState,
    /// The store's change counter when the install code the roll back takes back started: the first of the roots
    /// [`watching_skipped`] ran.
    mark: u64,
    /// The runner refused it (not an AL error).
    by_runner: bool,
    /// What it may have left outside the database, which rolling back its rows does not set back ([`watching_skipped`]).
    leaves: Option<String>,
}

impl Stopped {
    /// Rolls back what it wrote and settles the session state (`stopped_state`); `Some(why)`: the state after it is
    /// not known (`leaves` too). `(in_company, session_company)`: where it ran, as for [`refuse`].
    ///
    /// The roll back takes the rows that code wrote since it started (`mark`), through any path, and on BC it ran to its
    /// end and kept them: those tables join `skipped` too, besides the ones the callers' [`refuse`] names from the static
    /// reach of the install code `refused`, which misses a table written through a RecordRef (review of al-runner PR
    /// 8119, probes n19, n19b and n19c). A table [`refuse`] names keeps that refusal's reason, as on main.
    pub(crate) fn roll_back(
        &self,
        lowered: &Lowered,
        session: &mut Session,
        skipped: &mut Vec<al_vm::SkippedInstall>,
        (in_company, session_company): (&str, &str),
        refused: &[(usize, usize)],
    ) -> Option<String> {
        let mut written = session.store_mut().tables_rolled_back_since(self.mark);
        let engine = session.engine.clone();
        let at_home = in_session_company(in_company, session_company);
        for &code in refused {
            for t in refused_tables(&engine, lowered, code, at_home) {
                written.remove(&t);
            }
        }
        let unknown =
            crate::stopped_state::roll_back_stopped_install(lowered, session, self.root, self.before, self.by_runner)
                .or_else(|| self.leaves.clone());
        let why = format!(
            "install code {} did not run to its end and what it wrote was rolled back: {}",
            label(lowered, self.root.0, self.root.1),
            self.why
        );
        if at_home {
            written.retain(|&x| !crate::runtime::listed_from_objects(lowered, x));
            if !written.is_empty() {
                skipped.push(al_vm::SkippedInstall::new(written, why));
            }
        } else {
            refuse_in_other_company(lowered, session, skipped, in_company, written, why);
        }
        unknown
    }
}

/// Runs install code `run` (`roots`: the routines it runs, the first of them first) with the tables of `skipped` watched
/// (`runtime::watching_skipped_installs`): the install code before it that could not run touches them, and on BC it ran
/// to its end (scenario s15 of al-runner issue 8115: B counted 0 rows of A's rolled-back routine, BC 2). Install code that
/// read or wrote one, through any path, did not run to its end either: it is rolled back and refused like a routine the
/// runner stopped. No statement stopped it, so nothing of the session language and WorkDate is set back
/// (`stopped_state`); and where its reach shows that it can leave something else outside the database (a SingleInstance
/// codeunit's global, other session state), the rest of the app's install code in this install session is not run
/// ([`leaves_outside_rows`]; review of al-runner PR 8119, probe n1b).
fn watching_skipped(
    lowered: &Lowered,
    session: &mut Session,
    skipped: &[al_vm::SkippedInstall],
    roots: &[(usize, usize)],
    run: impl FnOnce(&mut Session) -> Result<(), Stopped>,
) -> Result<(), Stopped> {
    let before = session.carried_state();
    let mark = session.store_mut().change_counter();
    match crate::runtime::watching_skipped_installs(lowered, session, skipped, crate::runtime::Assumed::Refused, run) {
        (Ok(()), Some(why)) => Err(Stopped {
            why,
            root: roots[0],
            before,
            mark,
            by_runner: false,
            leaves: leaves_outside_rows(&session.engine.clone(), lowered, roots),
        }),
        // Every root it ran is rolled back, those before the one that stopped too.
        (ran, _) => ran.map_err(|stopped| Stopped { mark, ..stopped }),
    }
}

/// Why install code `roots`, rolled back after the watch hit, left something besides rows that the roll back does not set
/// back: the reach of one of them is known and writes a global of a SingleInstance codeunit or the session state
/// (`runtime::written::reach_facts`; probe n1b of the review of al-runner PR 8119). A global of another codeunit ends with
/// its instance. A reach that is not known keeps main's result: only its rows are rolled back.
fn leaves_outside_rows(engine: &Engine, lowered: &Lowered, roots: &[(usize, usize)]) -> Option<String> {
    let index = engine.derived(|| crate::runtime::written::ReachIndex::new(&engine.events, lowered));
    roots.iter().find_map(|&(o, r)| {
        let facts = crate::runtime::written::reach_facts(&engine.events, lowered, &index, o, r);
        let single_instance_global = facts.globals_written.iter().any(|&(g, _)| crate::login::single_instance(lowered, g));
        let leaves = facts.unknown.is_none() && (single_instance_global || facts.state_writes != 0);
        leaves.then(|| {
            format!(
                "install code {} read or wrote a table whose rows are not known and was rolled back, but it can change a \
                 SingleInstance codeunit's global or the session state, which the roll back does not set back",
                label(lowered, o, r)
            )
        })
    })
}

/// Runs one install routine; why it did not run to its end, if it did not.
fn run_routine(lowered: &Lowered, session: &mut Session, oi: usize, ri: usize) -> Result<(), Stopped> {
    let subscriber = !is_install(&lowered.program.objects.heads()[oi]);
    run_install_code(lowered, session, (oi, ri), subscriber).map(|_| ())
}

/// Runs install routine or subscriber `(oi, ri)`. `Ok(false)`: another signal left it (main stops the Company Triggers
/// subscribers after it).
fn run_install_code(
    lowered: &Lowered,
    session: &mut Session,
    (oi, ri): (usize, usize),
    subscriber: bool,
) -> Result<bool, Stopped> {
    let before = session.carried_state();
    let mark = session.store_mut().change_counter();
    let stopped = |why, by_runner| Stopped {
        why,
        root: (oi, ri),
        before,
        mark,
        by_runner,
        leaves: None,
    };
    if let Some(reason) = crate::runtime::blocked_reason(lowered, oi, ri) {
        return Err(stopped(reason, true));
    }
    session.clear_fault_site();
    let called = if subscriber {
        session.call_parameterless_subscriber(oi, ri)
    } else {
        let inst = session.instance(oi);
        session.call(oi, ri, inst, Vec::new()).map(|_| ())
    };
    match called {
        Ok(()) => Ok(true),
        // The reason names the routine and statement the refusal left from (al-runner issue 8142).
        Err(Signal::Unsupported(r)) => {
            let at = crate::explain::site_suffix(&lowered.program, session.refusal_site().unwrap_or_default());
            Err(stopped(format!("{}{at}", r.into_reason()), true))
        }
        Err(Signal::Error(e)) => Err(stopped(format!("failed (behaviour not pinned): {}", e.message), false)),
        Err(_) => Ok(false),
    }
}

/// The tables a routine that could not run touches, with those of the event subscribers it would have set off.
fn touched(engine: &Engine, lowered: &Lowered, oi: usize, ri: usize) -> BTreeSet<u32> {
    touched_through(
        lowered,
        oi,
        ri,
        crate::runtime::subscribers_reached(engine, lowered, oi, ri),
    )
}

/// [`touched`] with the event subscribers `subscribers` it would have set off.
fn touched_through(
    lowered: &Lowered,
    oi: usize,
    ri: usize,
    subscribers: impl IntoIterator<Item = (usize, usize)>,
) -> BTreeSet<u32> {
    // A record declared temporary adds no row to its table (`runtime::tables_touched_not_temporary`; review of al-runner
    // PR 8119, probe n3_temp_only).
    let mut t = crate::runtime::tables_touched_not_temporary(lowered, oi, ri);
    // The tables it writes include those of a `NavApp.LoadPackageData` with a constant table id, which names no record
    // variable (al-runner issue 7359: a test that reads the rows the refused load would have put there), and those it
    // writes through a RecordRef (probe n19d of the review of al-runner PR 8119), its subscribers' too.
    t.extend(crate::baseline::tables_written_or_loaded(lowered, oi, ri));
    for (so, sr) in subscribers {
        t.extend(crate::runtime::tables_touched_not_temporary(lowered, so, sr));
        t.extend(crate::baseline::tables_written_or_loaded(lowered, so, sr));
    }
    // AllObj and AllObjWithCaption are listed from the compiled objects alone and cannot be written: nothing an install
    // routine does shows in them, so a test that reads them is not held back.
    t.retain(|&x| !crate::runtime::listed_from_objects(lowered, x));
    t
}
