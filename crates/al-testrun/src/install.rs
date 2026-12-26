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
//! ascending codeunit id, across the 65536 id boundary (amendment 3), and the routines of one codeunit by the character
//! codes of their names (amendment 10); [`order_of`] says what each order rests on.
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

use crate::install_ranks::{arranged_ranks, install_ranks};
use crate::stability::MethodOrder;
use crate::write_reach::{Bodies, Counted, WriteReach};
use al_builtins::assumptions::Assumption;
use al_builtins::describe::Describe;
use al_builtins::native::Signal;
use al_builtins::value::Value;
use al_sema::lower::Lowered;
use al_vm::app_graph::{AppGraph, View};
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

pub(crate) fn is_single_instance(o: &al_ir::ObjectHead) -> bool {
    o.is_kind(al_ir::ObjKind::Codeunit) && al_ir::ObjectFacts::of_properties(&o.properties).single_instance
}

fn per_company(o: &al_ir::ObjectHead) -> bool {
    !o.properties
        .iter()
        .any(|(k, v)| k.eq_ignore_ascii_case("DataPerCompany") && v.trim().eq_ignore_ascii_case("false"))
}

/// The install routines of every app whose objects `dependency` selects (the dependency apps, or the apps under test),
/// in the install order of `view` (ADR-082). A routine of an app under test that a lean compile left out (`Lowered::left_out`) is not listed:
/// that compile is lean only for tests that read no data (`observe.rs`).
pub(crate) fn plan(
    lowered: &Lowered,
    events: &al_vm::events::Registry,
    dependency: bool,
    view: &InstallView,
) -> Vec<AppInstall> {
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
    // The run order of [`order_of`]: ascending codeunit id, then the UTF-16 codes of the routine names.
    routines.sort_by_cached_key(|&(o, r, _)| {
        let name = &lowered.program.objects[o].routines[r].name;
        (object_id(lowered, o), o, name.encode_utf16().collect::<Vec<_>>())
    });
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
    let mut out: Vec<AppInstall> = by_app.into_values().collect();
    out.sort_by_key(|a| view.rank_of(a.app as u32));
    out
}

/// `codeunit "Name".Routine`, for notes and reasons.
pub(crate) fn label(lowered: &Lowered, object: usize, routine: usize) -> String {
    let o = &lowered.program.objects[object];
    let r = o.routines.get(routine).map_or("?", |r| r.name.as_str());
    format!("{} \"{}\".{r}", o.kind, o.name)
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
        written: crate::write_reach::tables_written(lowered, object, routine),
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
/// assumption. The routines of one codeunit run by the character codes of their names, the install trigger at the place of
/// its own name (amendment 10; assumption `install-order-in-one-codeunit`, corpus PR 2614). A trigger not spelled
/// `OnInstallAppPerCompany` or `OnInstallAppPerDatabase` is not measured. Equal names do not compile in AL (AL0155; AL1073
/// for a trigger and a procedure), so the name test below only keeps them unordered. The earlier contradiction,
/// corpus:"LT BF Install Tests"/InstallOrder_AllInstallRows_InSystemRowVersionOrder, is SystemRowVersion of buffered plain Inserts (corpus:"LT UR Block Order Tests"/MainApp_InstallPlainInsert_RowVersionAgainstLaterInsert, corpus:"LT UR Block Order Tests"/TestSession_PlainInsert_RowVersionAgainstLaterInserts),
/// not the run order.
fn order_of(lowered: &Lowered, a: (usize, usize), b: (usize, usize)) -> Order {
    if a.0 == b.0 {
        let routines = &lowered.program.objects[a.0].routines;
        let (a, b) = (&routines[a.1], &routines[b.1]);
        let events = [Part::Company.event(), Part::Database.event()];
        let measured = |r: &al_ir::Routine| !r.is_trigger || events.contains(&r.name.as_str());
        return if a.name != b.name && measured(a) && measured(b) {
            Order::Assumed(al_builtins::assumptions::Assumption::InstallOrderInOneCodeunit)
        } else {
            Order::Unknown
        };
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
/// `order` is the run's install order (the stability dimension `order.installs`, ADR-082 decision 3): the facts read the
/// order the run installs in, never another.
pub fn facts(lowered: &Lowered, events: &al_vm::events::Registry, order: MethodOrder) -> InstallFacts {
    let mut out = facts_of(lowered, events, false, order);
    let of_dependencies = tables_of_several_routines(lowered, events, true, order);
    out.several_routines = of_dependencies.chain(out.row_order.keys().copied()).collect();
    out
}

/// The tables the apps `dependency` selects write in a part with two or more install routines of one app.
fn tables_of_several_routines(
    lowered: &Lowered,
    events: &al_vm::events::Registry,
    dependency: bool,
    order: MethodOrder,
) -> impl Iterator<Item = usize> {
    let view = InstallView::new(lowered, order);
    let mut out = BTreeSet::new();
    for app in plan(lowered, events, dependency, &view) {
        for part in [Part::Company, Part::Database] {
            let routines = app.part(part);
            if routines.len() > 1 {
                let written = routines.iter().flat_map(|&(o, r)| closure(lowered, o, r).written);
                out.extend(written.map(|t| t as usize));
            }
        }
    }
    out.into_iter()
}

/// [`facts`] of the dependency apps (`dependency`) or of the apps under test.
pub fn facts_of(
    lowered: &Lowered,
    events: &al_vm::events::Registry,
    dependency: bool,
    order: MethodOrder,
) -> InstallFacts {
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
    if !dependency {
        assume_under_test_company_triggers(lowered, events, order, None, &mut out);
    }
    {
        let view = InstallView::new(lowered, order);
        for app in plan(lowered, events, dependency, &view) {
            let name = app_name(app.app);
            for part in [Part::Company, Part::Database] {
                let routines = app.part(part);
                let closures: Vec<Closure> = routines.iter().map(|&(o, r)| closure(lowered, o, r)).collect();
                if routines.len() < 2 {
                    continue;
                }
                // Amendments 3 and 10: a table the order shows is refused only through a pair of unknown order
                // ([`order_of`]); through an assumed one it is a flagged pass.
                let order = |i: usize, j: usize| {
                    format!(
                        "{} and {} of {name} are install routines of one codeunit in the {} part, and the order BC runs them in is not measured for equal names or another spelling of the trigger's name (ADR-046 amendment 10)",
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
                        // The stamps of the rows follow the run order, so they are pinned only where the order is
                        // (an install row's stamps are the clock of its insert, corpus:"Probe System Field Stamps").
                        let stamps = match known {
                            Order::Pinned => None,
                            Order::Unknown => Some(order(i, j)),
                            Order::Assumed(_) => Some(format!(
                                "the order of {} and {} of {name} rests on an assumption, so the order of the stamps of their rows is not pinned (ADR-046 amendment 3)",
                                label(lowered, routines[i].0, routines[i].1),
                                label(lowered, routines[j].0, routines[j].1),
                            )),
                        };
                        if let Some(why) = stamps {
                            for &t in &c.written {
                                add(&mut out.stamp_order, t, why.clone());
                            }
                        }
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

/// A4 item 4 (owner decision 2026-10-19): the Company Triggers subscribers of the other installed apps run in app `app`'s
/// install session before its per-company routines (`closures`, [`company_open`]), assumption
/// `install-company-triggers-all-apps`. What they write, and what a per-company routine that reads it or shares a
/// SingleInstance codeunit with them writes ([`relying_on`]), relies on it: a test that touches such a table is a flagged
/// pass. When one of them cannot run there, the routines do not run.
///
/// `followed`: the tables those subscribers changed in the install run (`company_open_marks::OtherOpens`), once it ended
/// and could follow them; else the tables their code can write.
fn assume_other_company_triggers(
    lowered: &Lowered,
    events: &al_vm::events::Registry,
    closures: &[Closure],
    other_installed: impl Fn(usize) -> bool,
    followed: Option<&BTreeSet<u32>>,
    out: &mut InstallFacts,
) {
    if closures.is_empty() {
        return;
    }
    let others: Vec<Closure> = company_open_subscribers(lowered, events, other_installed)
        .into_iter()
        .map(|(o, r)| closure(lowered, o, r))
        .collect();
    let written: BTreeSet<u32> = match followed {
        Some(tables) => tables.clone(),
        None => others.iter().flat_map(|c| c.written.iter().copied()).collect(),
    };
    let singles: BTreeSet<usize> = others.iter().flat_map(|c| c.singles.iter().copied()).collect();
    for t in relying_on(lowered, &written, &singles, closures)
        .into_iter()
        .chain(written.iter().copied())
    {
        (out.assumed.entry(t as usize).or_default())
            .insert(al_builtins::assumptions::Assumption::InstallCompanyTriggersAllApps);
    }
}

/// [`assume_other_company_triggers`] for the apps under test: installed before one are the dependency apps and the apps under
/// test before it. `observed`: what the install run saw ([`company_open_marks::OtherOpens::finish`]).
fn assume_under_test_company_triggers(
    lowered: &Lowered,
    events: &al_vm::events::Registry,
    order: MethodOrder,
    observed: Option<&al_vm::OpenedByOthers>,
    out: &mut InstallFacts,
) {
    let objs = &lowered.program.objects;
    let view = InstallView::new(lowered, order);
    for app in plan(lowered, events, false, &view) {
        let closures: Vec<Closure> = app.company.iter().map(|&(o, r)| closure(lowered, o, r)).collect();
        let other = |o: usize| installed(lowered, &view, o, app.app) && objs[o].app as usize != app.app;
        let followed = observed.and_then(|o| o.followed(app.app as u32));
        assume_other_company_triggers(lowered, events, &closures, other, followed, out);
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

/// [`assume_other_company_triggers`] for the partner dependency apps, whose install session raises the Company Triggers
/// too (`baseline_roots::RootRun::run_app`): installed before one are Microsoft's apps and the partner apps it depends on.
/// A company data recipe that installs a partner app late keeps its marks (a flagged pass where a clean one would do).
fn assume_partner_dependency_company_triggers(
    lowered: &Lowered,
    events: &al_vm::events::Registry,
    order: MethodOrder,
    observed: Option<&al_vm::OpenedByOthers>,
    out: &mut InstallFacts,
) {
    let objs = &lowered.program.objects;
    let view = InstallView::new(lowered, order);
    let (toolkit, application, partner) = crate::install_orders::dependency_groups(lowered, &view, &BTreeSet::new());
    for app in plan(lowered, events, true, &view)
        .iter()
        .filter(|a| partner.contains(&(a.app as u32)))
    {
        let closures: Vec<Closure> = app.company.iter().map(|&(o, r)| closure(lowered, o, r)).collect();
        let other = |o: usize| {
            let of = objs[o].app;
            lowered.dependency[o]
                && (toolkit.contains(&of) || application.contains(&of) || view.needs(app.app as u32, of))
        };
        let followed = observed.and_then(|o| o.followed(app.app as u32));
        assume_other_company_triggers(lowered, events, &closures, other, followed, out);
    }
}

/// Issue 9470 item 2 (owner decision 2026-11-29: refuse): in every company the install session of an app under test
/// raises the Company Triggers, and System Application's subscribers raise OnAfterInitialization and OnAfterLogin there
/// (corpus:"LT IS9 Install Session Tests"/InstallSession_LogSequence_EventsAndInstallCode). Without backup data the dependency
/// apps' Company Triggers subscribers run only in the session company (decision 5, `install_app_under_test`), so in
/// another declared company neither they nor the dependency apps' subscribers of the two login events run; the apps under
/// test's own subscribers of the two events do, raised there ([`Opens::Initialization`]). The tables of the apps under test whose rows there depend on them are
/// `InstallFacts::company_open_elsewhere`, refused in the other declared companies outside install code (al-vm
/// `companies.rs`): what those subscribers can change, and what the apps under test's per-company install code and own
/// Company Triggers subscribers write after they read such a table or reach a SingleInstance codeunit those subscribers
/// reach ([`relying_on`]). Every other table keeps main's answer: install code writes it there as on BC
/// (record/BfInstallTests.al:125-140).
fn refuse_company_open_elsewhere(
    lowered: &Lowered,
    events: &al_vm::events::Registry,
    order: MethodOrder,
    out: &mut InstallFacts,
) {
    let missing = company_open_subscribers(lowered, events, |o| lowered.dependency[o]);
    if missing.is_empty() {
        return;
    }
    let missing: Vec<(usize, usize)> = missing
        .into_iter()
        .chain(crate::login::dependency_login_subscribers(lowered, events))
        .collect();
    let written = crate::write_reach::tables_changed_or_loaded(lowered, &Bodies::default(), missing.iter().copied());
    let singles: BTreeSet<usize> = (missing.iter())
        .flat_map(|&(o, r)| closure(lowered, o, r).singles)
        .collect();
    let own: Vec<Closure> = (plan(lowered, events, false, &InstallView::new(lowered, order))
        .into_iter()
        .flat_map(|a| a.company))
    .chain(company_open_subscribers(lowered, events, |o| !lowered.dependency[o]))
    .chain(
        crate::login::own_events(lowered, events)
            .into_iter()
            .flat_map(|e| e.subscribers),
    )
    .map(|(o, r)| closure(lowered, o, r))
    .collect();
    let relying = relying_on(lowered, &written, &singles, &own);
    let under_test = &out.under_test_tables;
    out.company_open_elsewhere = (written.iter().chain(&relying))
        .map(|&t| t as usize)
        .filter(|t| under_test.contains(t))
        .collect();
}

/// The facts of `engine`'s program in install order `order` (the run's: an engine serves one install order, the kept
/// engines of a warm server included, `kept_engine_key`), worked out at the first ask. `AL_INSTALL_FACTS=1` prints them, and the shared
/// tables the dependency apps' per-company install code writes (ADR-046 decision 4, "Not decided": not refused).
pub(crate) fn ensure_facts<'a>(engine: &'a Engine, lowered: &Lowered, order: MethodOrder) -> &'a InstallFacts {
    engine.install_facts.get_or_init(|| {
        let mut f = facts(lowered, &engine.events, order);
        assume_by_id_install_tables(engine, lowered, order, &mut f);
        assume_partner_dependency_company_triggers(lowered, &engine.events, order, None, &mut f);
        assume_implied_install_order(engine, lowered, order, &mut f);
        if engine.test_data.is_none() {
            refuse_company_open_elsewhere(lowered, &engine.events, order, &mut f);
        }
        if std::env::var_os("AL_INSTALL_FACTS").is_some() {
            print_facts(lowered, &engine.events, order, &f);
        }
        f
    })
}

/// The tables `install-company-triggers-all-apps` marks once the install run ended: where it followed the Company Triggers
/// subscribers of the other apps, what they changed and what the per-company routines that read it or share its
/// SingleInstance codeunits write; else [`facts`]' static set (`company_open_marks::OtherOpens::finish`).
pub(crate) fn company_triggers_marks(
    lowered: &Lowered,
    events: &al_vm::events::Registry,
    order: MethodOrder,
    observed: &al_vm::OpenedByOthers,
) -> BTreeSet<u32> {
    let mut out = InstallFacts::default();
    assume_under_test_company_triggers(lowered, events, order, Some(observed), &mut out);
    assume_partner_dependency_company_triggers(lowered, events, order, Some(observed), &mut out);
    out.assumed.keys().map(|&t| t as u32).collect()
}

fn print_facts(lowered: &Lowered, events: &al_vm::events::Registry, order: MethodOrder, f: &InstallFacts) {
    let objs = &lowered.program.objects;
    let name = |t: usize| objs.get(t).map_or_else(String::new, |o| o.name.clone());
    let d = facts_of(lowered, events, true, order);
    for (what, map) in [
        ("unknown", &f.unknown),
        ("row order", &f.row_order),
        ("stamp order", &f.stamp_order),
        ("dependency apps, not applied: unknown", &d.unknown),
        ("dependency apps, not applied: row order", &d.row_order),
        ("dependency apps, not applied: stamp order", &d.stamp_order),
    ] {
        let mut rows: Vec<(String, &String)> = map.iter().map(|(t, w)| (name(*t), w)).collect();
        rows.sort();
        eprintln!("install facts: {} tables {what}", rows.len());
        for (t, w) in rows {
            eprintln!("install facts: {what}: {t}: {w}");
        }
    }
    let mut marked: Vec<String> = f
        .assumed
        .iter()
        .map(|(t, ids)| {
            format!(
                "{}: {}",
                name(*t),
                ids.iter().map(|a| a.info().id).collect::<Vec<_>>().join(", ")
            )
        })
        .collect();
    marked.sort();
    eprintln!(
        "install facts: {} tables a test that touches them is marked",
        marked.len()
    );
    for row in marked {
        eprintln!("install facts: marked: {row}");
    }
    let mut shared = BTreeSet::new();
    let view = InstallView::new(lowered, order);
    for app in plan(lowered, events, true, &view) {
        for &(o, r) in &app.company {
            for t in crate::write_reach::tables_written(lowered, o, r) {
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
}

/// Runs the install code of the apps under test, one app after the other in dependency order (decision 3, steps 4a and
/// 4b; amendment 1, A3 and A4). Returned, per routine that could not run: the tables it touches and why, so tests that
/// touch them are reported not run. Each routine commits when it ends; one that stops is rolled back.
pub(crate) fn run_apps_under_test(
    lowered: &Lowered,
    session: &mut Session,
    order: MethodOrder,
) -> Vec<al_vm::SkippedInstall> {
    let engine = session.engine.clone();
    ensure_facts(&engine, lowered, order);
    let mut skipped = Vec::new();
    let company = session.set_company("");
    session.set_company(&company);
    // BC's install session has no client (`Session::set_install_without_client`).
    session.set_install_without_client(true);
    let view = InstallView::new(lowered, order);
    let under_test = apps_under_test(lowered);
    let plans: Vec<AppInstall> = plan(lowered, &engine.events, false, &view);
    // Microsoft's apps under test install before the partner apps under test (ADR-046 amendment 7, `install_orders.rs`).
    let (microsoft, partner) = crate::install_orders::split_microsoft(lowered, &view, &under_test);
    let mut inst = UnderTestInstalls {
        lowered,
        plans: &plans,
        company: &company,
        skipped: &mut skipped,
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
    crate::install_orders::install_partner_apps(session, &group, &mut inst);
    session.set_install_session_id(None);
    // The test session follows: the group 1 filters of the last install session are gone (al-vm `group1_sessions.rs`).
    session.end_group1_install_session();
    session.set_apps_not_installed(None);
    session.set_installing_app(None);
    session.set_install_without_client(false);
    // The test session does not see the SingleInstance state of the install run (corpus:"LT V Platform Event Tests"/EventLog_RowsWrittenBeforeTheTestSessionStarted, fact 6).
    session.reset_single_instances();
    session.end_install_session_setups();
    session.commit_transaction();
    skipped
}

/// The apps under test, for `install_orders::install_partner_apps` and the Microsoft apps before them.
struct UnderTestInstalls<'a> {
    lowered: &'a Lowered,
    plans: &'a [AppInstall],
    company: &'a str,
    skipped: &'a mut Vec<al_vm::SkippedInstall>,
}

impl crate::install_orders::AppInstalls for UnderTestInstalls<'_> {
    fn install(&mut self, session: &mut Session, app: u32) {
        if let Some(k) = self.plans.iter().position(|a| a.app as u32 == app) {
            install_app_under_test(self.lowered, session, &self.plans[k], k, self.company, self.skipped);
        }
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
    // Why the session's state outside the database is not known since install code stopped (`stopped_state`) or ran on
    // rows that are not known ([`leaves_outside_rows`]): what the rest of the app's install code writes is watched
    // ([`run_watched`]).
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
            let at = (in_company.as_str(), company.as_str());
            // The group 1 probe measured the per-company part in the session company (al-vm `group1_sessions.rs`): there the
            // Company Triggers run in the `Login` shape. Off again before the next company or part.
            let measured = part == Part::Company && in_company == company;
            session.set_group1_install_shape(if measured {
                Group1InstallShape::Login(login.clone())
            } else {
                Group1InstallShape::Off
            });
            // The Company Triggers subscribers of the installed apps, for the refusals below (`company_open` runs them).
            let order = installed_open_order(lowered, session, with_dependencies);
            let events = if with_dependencies {
                Vec::new()
            } else {
                installed_login_events(lowered, session)
            };
            let open_subscribers: Vec<(usize, usize)> = company_open_subscribers(lowered, &engine.events, |o| {
                installed_now(lowered, session, o) && (with_dependencies || !lowered.dependency[o])
            })
            .into_iter()
            .chain(events.iter().flat_map(|e| e.subscribers.iter().copied()))
            .collect();
            let open = if part == Part::Company {
                let what = "the Company Triggers subscribers of the install session";
                // A subscriber of a raised event that cannot run is rolled back and refused alone, in its company: the other
                // subscribers of the opening ran on BC and run here, and their tables stay answered.
                let mut alone = Vec::new();
                let mut left = None;
                let mut stop_alone = |s: &mut Session, stopped: Stopped, sub: (usize, usize)| {
                    let why = format!(
                        "login event subscriber {} in the install session of {} could not run: {}",
                        label(lowered, sub.0, sub.1),
                        lowered
                            .program
                            .apps
                            .get(app.app)
                            .map_or("an app under test", |a| a.name.as_str()),
                        stopped.why
                    );
                    left = stopped.roll_back(lowered, s, &mut alone, at, &[sub]).or(left.take());
                    refuse(lowered, s, &mut alone, &in_company, &company, (sub, why));
                    None
                };
                let ran = run_watched(
                    lowered,
                    session,
                    skipped,
                    at,
                    (what, &open_subscribers),
                    unknown.as_deref(),
                    |s| run_open(lowered, s, &order, (&events, &mut stop_alone)),
                );
                skipped.extend(alone);
                unknown = left.or(unknown);
                ran
            } else {
                Ok(None)
            };
            session.end_group1_install_routine(open.is_ok());
            // ADR-083 decision 2: the routines run after a Company Triggers subscriber that could not run too; what they
            // write is watched.
            let open_stopped = match open {
                Err(stopped) => {
                    unknown = stopped
                        .roll_back(lowered, session, skipped, at, &open_subscribers)
                        .or(unknown);
                    let why = stopped.why;
                    // What the subscribers wrote before the one that could not run is rolled back, and BC would have
                    // kept it: a test that touches what any of them can write runs marked too (ADR-083 decision 2).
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
                    Some(format!("Company Triggers before it could not run: {why}"))
                }
                Ok(left) => {
                    session.commit_transaction();
                    unknown = left.or(unknown);
                    None
                }
            };
            for &(oi, ri) in routines {
                session.set_group1_install_shape(group1_trigger_shape(lowered, measured, (oi, ri)));
                let after = open_stopped.clone().or_else(|| unknown.clone());
                let what = format!("install code {}", label(lowered, oi, ri));
                match run_watched(
                    lowered,
                    session,
                    skipped,
                    at,
                    (&what, &[(oi, ri)]),
                    after.as_deref(),
                    |s| run_routine(lowered, s, oi, ri),
                ) {
                    Err(stopped) => {
                        session.end_group1_install_routine(false);
                        unknown = stopped
                            .roll_back(lowered, session, skipped, at, &[(oi, ri)])
                            .or(unknown);
                        let why = format!(
                            "install routine {} could not run: {}",
                            label(lowered, oi, ri),
                            stopped.why
                        );
                        refuse(lowered, session, skipped, &in_company, &company, ((oi, ri), why));
                    }
                    Ok(left) => {
                        session.end_group1_install_routine(true);
                        unknown = left.or(unknown);
                        // A routine that ran is durable before the next one starts: a later one that cannot run must
                        // not take its writes with it.
                        al_builtins::native::Ctx::commit(session).expect("commit");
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
/// company, or in the per-database part, a test that touches a table the routine touches runs after it, marked (ADR-083
/// decision 2). In another declared company (`--companies`, ADR-046 decision 6) the tables the routine would have written
/// there are not known: a shared one everywhere (a test that touches it runs marked), a per-company one only in that company, refused at run time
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
    let redone = crate::runtime::narrowing::note_install(&engine, &why);
    if let Some(line) = crate::runtime::after_refused::refused_install_warning(&why, redone, skipped) {
        eprintln!("{line}");
    }
    if in_session_company(in_company, session_company) {
        skipped.push(skipped_at_home(&engine, lowered, (oi, ri), why));
    } else {
        let tables = refused_tables(&engine, lowered, (oi, ri), false);
        refuse_in_other_company(lowered, session, skipped, in_company, tables, why);
    }
}

/// What [`refuse`] records in the session company or the per-database part for install code `(oi, ri)` that could not
/// run (`why`): the tables it can write ([`written_over`]), apart. Those it writes when its reach leaves out the subscribers of
/// the ten table events of a table it only reads in a measured shape (`runtime::SubscriberWalk`) are
/// `tables`; those only the full reach adds are `assumed` (assumption `table-reads-raise-no-table-event`, corpus PR
/// 1431, open; its readers: `runtime::Assumed`).
pub(crate) fn skipped_at_home(
    engine: &Engine,
    lowered: &Lowered,
    (oi, ri): (usize, usize),
    why: String,
) -> al_vm::SkippedInstall {
    let all = written_over(engine, lowered, (oi, ri), false);
    let tables = written_over(engine, lowered, (oi, ri), true);
    let assumed = all.difference(&tables).copied().collect();
    al_vm::SkippedInstall { tables, assumed, why }
}

/// The tables [`refuse`] names for install code `(oi, ri)` from its static reach: in the session company or the
/// per-database part (`at_home`) the tables it can write ([`written_over`]), in another declared company the tables it and the
/// subscribers it reaches write, through a RecordRef too (`write_reach::tables_written_or_loaded`; probe n23 of the review
/// of al-runner PR 8119).
fn refused_tables(engine: &Engine, lowered: &Lowered, (oi, ri): (usize, usize), at_home: bool) -> BTreeSet<u32> {
    if at_home {
        return written_over(engine, lowered, (oi, ri), false);
    }
    with_subscribers(engine, lowered, (oi, ri), Counted::WrittenOrLoaded)
}

/// The tables install code `(oi, ri)` and the subscribers it reaches write, as far as `counted` counts them.
fn with_subscribers(engine: &Engine, lowered: &Lowered, (oi, ri): (usize, usize), counted: Counted) -> BTreeSet<u32> {
    let bodies = engine.derived(Bodies::default);
    let mut reach = WriteReach::new(lowered, &bodies);
    reach.grow([(oi, ri)]);
    reach.grow(crate::runtime::subscribers_reached(engine, lowered, oi, ri));
    reach.tables(counted)
}

/// Assumption `application-floor-implies-dependencies` for the install (al-runner issue 10087): the apps whose install
/// answers differ without the implied dependencies ([`implied_install_apps`], worked out once per run and install order),
/// and the apps whose compile used one (`Program::implied_compile_apps`: their install code is code of that compile).
/// Every test of such an app carries the id, and so does every test that touches a table their install code or the
/// subscribers it reaches change or load ([`with_subscribers`], `write_reach::tables_changed_or_loaded`): those rows are
/// what their install leaves to the tests of the other apps.
fn assume_implied_install_order(engine: &Engine, lowered: &Lowered, order: MethodOrder, out: &mut InstallFacts) {
    let mut apps = implied_install_apps(lowered, &engine.events.apps, order);
    apps.extend(lowered.program.implied_compile_apps.iter().copied());
    if apps.is_empty() {
        return;
    }
    let id = al_builtins::assumptions::Assumption::ApplicationFloorImpliesDependencies;
    let view = InstallView::new(lowered, order);
    let plans = [false, true]
        .into_iter()
        .flat_map(|dependency| plan(lowered, &engine.events, dependency, &view));
    for app in plans.filter(|p| apps.contains(&(p.app as u32))) {
        for &(o, r) in app.company.iter().chain(&app.database) {
            for t in with_subscribers(engine, lowered, (o, r), Counted::ChangedOrLoaded) {
                out.assumed.entry(t as usize).or_default().insert(id);
            }
        }
    }
    for a in apps {
        out.assumed_apps.entry(a).or_default().insert(id);
    }
}

/// The apps whose install answers in the install order `order` differ without the implied dependencies of a corpus run
/// (`AppInfo::implied_dependencies`, assumption `application-floor-implies-dependencies`): none when the program has none.
/// `graph` is the program's (`events::Registry::apps`).
pub(crate) fn implied_install_apps(lowered: &Lowered, graph: &AppGraph, order: MethodOrder) -> BTreeSet<u32> {
    let partner: Vec<bool> = (0..lowered.program.apps.len() as u32)
        .map(|a| crate::install_orders::is_partner(lowered, a))
        .collect();
    differing_apps(graph.both(|v| install_answers(&InstallView::of(lowered, v, order), &partner)))
}

/// Per app, what the install reads of the view: the apps before it in the install order (`rank_of`, `in_order`,
/// `not_installed`), and the partner apps it depends on (`needs`). A dependency on one of Microsoft's apps is left out:
/// Microsoft's apps install before the partner apps (ADR-046 amendment 7, `install_orders::split_microsoft`), and an
/// implied dependency is one on Microsoft's apps; where it moves an app, the apps before it differ.
fn install_answers(view: &InstallView, partner: &[bool]) -> Vec<(BTreeSet<u32>, BTreeSet<u32>)> {
    let n = view.rank.len() as u32;
    (0..n)
        .map(|a| {
            let before = (0..n).filter(|&b| view.rank_of(b) < view.rank_of(a)).collect();
            let needs = (0..n).filter(|&b| partner[b as usize] && view.needs(a, b)).collect();
            (before, needs)
        })
        .collect()
}

/// The apps whose answers differ in `both` (with every edge, with the declared ones only; `None`: no implied edges).
fn differing_apps<T: PartialEq>(both: Option<(Vec<T>, Vec<T>)>) -> BTreeSet<u32> {
    let Some((all, declared)) = both else {
        return BTreeSet::new();
    };
    (0..all.len())
        .filter(|&a| all[a] != declared[a])
        .map(|a| a as u32)
        .collect()
}

/// Assumptions `subscriber-publisher-by-id` and `by-id-codeunit-from-install` for install code: an Extension Triggers install
/// subscriber of an app under test written with the bare id 2000000010 in a variant of corpus PR 1466's cell (SbiSubscriberByIdTests.al:276;
/// al-vm `Registry::is_by_id_install`; a dependency app's one is a refused step every test runs after, `Registry::dependency_platform_by_id`). Its
/// row changes exist only through it, so every table it and the subscribers it reaches insert into, modify, rename or delete
/// from (`write_reach::tables_changed_or_loaded`) marks a test that touches it (`InstallFacts::assumed`).
fn assume_by_id_install_tables(engine: &Engine, lowered: &Lowered, order: MethodOrder, out: &mut InstallFacts) {
    let view = InstallView::new(lowered, order);
    let plans = [false, true]
        .into_iter()
        .flat_map(|dependency| plan(lowered, &engine.events, dependency, &view));
    for app in plans {
        let routines = app.company.iter().chain(&app.database);
        let routines: Vec<_> = routines.copied().collect();
        // A bare-id subscriber of a codeunit event, in a shape corpus PR 2092 measured raised during a test (al-vm
        // `Registry::is_by_id_codeunit`): the install code that raises it is no such cell, so the tables it changes mark too,
        // under the entry of install code, which no cell of 2092 measures.
        let reached = routines
            .iter()
            .flat_map(|&(o, r)| crate::runtime::subscribers_reached(engine, lowered, o, r))
            .filter(|&(so, sr)| engine.events.is_by_id_codeunit(so, sr));
        let by_id = routines
            .iter()
            .copied()
            .filter(|&(o, r)| engine.events.is_by_id_install(o, r));
        for (entry, routine) in by_id
            .map(|r| (Assumption::SubscriberPublisherById, r))
            .chain(reached.map(|r| (Assumption::ByIdCodeunitFromInstall, r)))
        {
            for t in with_subscribers(engine, lowered, routine, Counted::ChangedOrLoaded) {
                out.assumed.entry(t as usize).or_default().insert(entry);
            }
        }
    }
}

/// Whether install code that runs in `in_company` runs in the session company or in the per-database part (`""`).
fn in_session_company(in_company: &str, session_company: &str) -> bool {
    in_company.is_empty() || in_company == session_company
}

/// Records that install code that ran in declared company `in_company`, not the session company, may have written the
/// tables `written` there, which are then not known: a shared one everywhere (a test that touches it runs marked), a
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
/// baseline installs them first), an app under test before it in the install order of `view`, or the app itself.
fn installed(lowered: &Lowered, view: &InstallView, o: usize, app: usize) -> bool {
    lowered.dependency[o] || view.rank_of(lowered.program.objects[o].app) <= view.rank_of(app as u32)
}

/// Whether the app of object `o` is not among the apps the session's install view holds back (`InstallView::apply`): unlike
/// [`installed_now`], a dependency app that is not installed yet counts as not installed.
fn app_installed(lowered: &Lowered, session: &Session, o: usize) -> bool {
    !(session.apps_not_installed()).is_some_and(|n| n.contains(&lowered.program.objects[o].app))
}

/// [`installed`] by the install view the session has (`InstallView::apply`).
fn installed_now(lowered: &Lowered, session: &Session, o: usize) -> bool {
    lowered.dependency[o] || app_installed(lowered, session, o)
}

/// Each app's direct dependencies (indexes in `Program::apps`), in app.json order, by the edges of `graph` (al-vm
/// `app_graph.rs`, the one owner of the app dependencies).
fn direct_dependencies(graph: View<'_>) -> Vec<Vec<u32>> {
    (0..graph.apps())
        .map(|a| graph.listed(a).iter().map(|&d| d as u32).collect())
        .collect()
}

/// What the session sees while app `installing` installs, one of the apps of `group` that install one after the other in
/// the install order (ADR-082): the apps of `group` after it in that order are not installed yet, nor are the apps of
/// `held`. BC installs one app at a time in dependency order and an app's install code sees only the apps installed
/// before it and itself: during XApp A's install no subscriber of XApp B (which depends on A) or of the main app ran and
/// `NavApp.GetModuleInfo` of B was false; during B's install A's and B's subscribers ran, the main app's did not (corpus
/// branch al-runtime-rs-staging-y3:
/// corpus:"LT Install Order Subscribers"/InstallOfA_SubscribersOfDependentApps (A's install),
/// corpus:"LT Install Order Subscribers"/InstallOfA_SeesDependentApp (GetModuleInfo of B),
/// corpus:"LT Install Order Subscribers"/InstallOfB_Subscribers (B's install),
/// corpus:"LT Install Order Subscribers"/TestTime_Subscribers (test time); fixtures corpus:"LT Y3 XA Install",
/// corpus:"LT Y3 XA Self Subs", corpus:"LT Y3 XB Install", corpus:"LT Y3 XB Subs"). Two apps with no dependency path between them install in the order of the sort ([`install_ranks`]; owner
/// decision 2026-12-01, ADR-082 decision 2).
pub(crate) struct InstallView {
    deps: Vec<BTreeSet<u32>>,
    /// Each app's place in the install order ([`install_ranks`]).
    rank: Vec<usize>,
}

impl InstallView {
    /// The view of the run's apps installed in the order of the sort of the run's list ([`install_ranks`]; the list is
    /// `Program::apps` in its order, or the order of `AppInfo::list_position` for a pass that keeps or grows a compile), arranged by
    /// `order` (the stability dimension `order.installs`, [`arranged_ranks`]; `Declared` in a normal run).
    pub(crate) fn new(lowered: &Lowered, order: MethodOrder) -> Self {
        InstallView::of(lowered, AppGraph::new(&lowered.program.apps).view_all(), order)
    }

    /// [`InstallView::new`] by the edges of `graph`.
    fn of(lowered: &Lowered, graph: View<'_>, order: MethodOrder) -> Self {
        let names: Vec<&str> = lowered.program.apps.iter().map(|a| a.name.as_str()).collect();
        // The list the apps are sorted in: the run's list, which a pass that grows a compile does not have as its program
        // order (`AppInfo::list_position`; apps of one position keep the program's order).
        let mut listed: Vec<usize> = (0..names.len()).collect();
        listed.sort_by_key(|&a| lowered.program.apps[a].list_position);
        let mut view = InstallView::declared(graph, &names, &listed);
        if order != MethodOrder::Declared {
            // Only the partner apps change places (ADR-082 decision 3): Microsoft's apps, the apps they depend on and the
            // test-toolkit apps keep the declared order.
            let all: BTreeSet<u32> = (0..names.len() as u32).collect();
            let (microsoft, _) = crate::install_orders::split_microsoft(lowered, &view, &all);
            let toolkit = test_toolkit_apps(lowered);
            let fixed: Vec<bool> = (0..names.len() as u32)
                .map(|a| microsoft.contains(&a) || toolkit.contains(&a))
                .collect();
            view.rank = arranged_ranks(&direct_dependencies(graph), &view.rank, &fixed, order);
        }
        view
    }

    /// The view in the order of the sort of the apps `names` by the listed edges of `graph` ([`install_ranks`]).
    fn declared(graph: View<'_>, names: &[&str], listed: &[usize]) -> Self {
        let deps = (0..graph.apps())
            .map(|a| graph.depends_listed(a).into_iter().map(|d| d as u32).collect())
            .collect();
        InstallView {
            deps,
            rank: install_ranks(&direct_dependencies(graph), names, listed),
        }
    }

    /// Whether the install order `order` differs from the declared one in this program: some two partner apps change
    /// places (ADR-082 decision 3). A stability variant whose order does not reuses the results of the one that keeps it.
    pub(crate) fn changes(lowered: &Lowered, order: MethodOrder) -> bool {
        order != MethodOrder::Declared
            && InstallView::new(lowered, order).rank != InstallView::new(lowered, MethodOrder::Declared).rank
    }

    /// The apps not installed while `installing` installs: the apps of `held`, and the apps of `group` after it in the
    /// install order. An app `installing` depends on keeps its `held` state.
    pub(crate) fn not_installed(&self, installing: u32, group: &BTreeSet<u32>, held: &BTreeSet<u32>) -> BTreeSet<u32> {
        let mut not_installed = held.clone();
        for &g in group {
            if g == installing || self.needs(installing, g) {
                continue;
            }
            if self.needs(g, installing) || self.rank_of(g) > self.rank_of(installing) {
                not_installed.insert(g);
            } else {
                not_installed.remove(&g);
            }
        }
        not_installed
    }

    /// Whether app `a` depends on app `b`, directly or through other apps.
    pub(crate) fn needs(&self, a: u32, b: u32) -> bool {
        self.deps.get(a as usize).is_some_and(|d| d.contains(&b))
    }

    /// App `a`'s place in the install order.
    pub(crate) fn rank_of(&self, a: u32) -> usize {
        self.rank.get(a as usize).copied().unwrap_or(usize::MAX)
    }

    /// `apps` in the install order.
    pub(crate) fn in_order(&self, apps: impl IntoIterator<Item = u32>) -> Vec<u32> {
        let mut v: Vec<u32> = apps.into_iter().collect();
        v.sort_by_key(|&a| (self.rank_of(a), a));
        v
    }

    /// Sets what the session sees while `installing` installs.
    pub(crate) fn apply(&self, session: &mut Session, installing: u32, group: &BTreeSet<u32>, held: &BTreeSet<u32>) {
        session.set_apps_not_installed(Some(self.not_installed(installing, group, held)));
        session.set_installing_app(Some(installing));
    }
}

#[cfg(test)]
#[path = "install_implied_tests.rs"]
mod implied_tests;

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
/// `keep` selects, each event in the order BC raises an event to its subscribers (ascending codeunit id: `al-vm`
/// `dispatch.rs` `event_targets`).
pub(crate) fn company_open_subscribers(
    lowered: &Lowered,
    events: &al_vm::events::Registry,
    keep: impl Fn(usize) -> bool,
) -> Vec<(usize, usize)> {
    let objs = &lowered.program.objects;
    let mut out = Vec::new();
    for event in ["oncompanyopen", "oncompanyopencompleted"] {
        let mut subs: Vec<(usize, usize)> = events
            .subscribers
            .get(&(al_vm::events::COMPANY_TRIGGERS, event.to_string()))
            .into_iter()
            .flatten()
            .filter(|s| !s.manual && keep(s.object))
            .map(|s| (s.object, s.routine))
            .collect();
        subs.sort_by_key(|&(o, _)| objs[o].id.unwrap_or(0));
        out.extend(subs);
    }
    out
}

/// One step of the sequence a company opens with ([`open_order`]).
#[derive(Clone, Copy)]
pub(crate) enum Opens {
    /// A Company Triggers subscriber (object, routine).
    Subscriber(usize, usize),
    /// System Application's `OnCompanyOpen` subscriber ([`crate::login::LOGIN_RAISER`]) raises `OnAfterInitialization`.
    Initialization,
    /// Its `OnCompanyOpenCompleted` subscriber raises the login events.
    Login,
}

/// The sequence a company opens with, the one owner of its order: the Company Triggers `OnCompanyOpen` subscribers that
/// `keep` selects, then the `OnCompanyOpenCompleted` ones, each event in ascending codeunit id, with System Application's
/// own subscribers' two raises among them when the caller raises them itself (`initialization`, `login`): BC raises
/// OnAfterInitialization, OnCompanyOpen, OnAfterLogin and OnCompanyOpenCompleted in that order in each company of the
/// install session and in the test session (corpus:"LT IS9 Install Session Tests"/InstallSession_LogSequence_EventsAndInstallCode,
/// corpus:"LT IS9 Install Session Tests"/TestSession_Control_CallsAndUserLogin).
///
/// `by_apps` (the test session's company): the subscribers of apps under test that depend on one another in a chain run
/// app by app in dependency order ([`crate::open_order_apps`]). The install session keeps the order by codeunit id for every
/// app (assumption `install-company-triggers-all-apps`).
pub(crate) fn open_order(
    lowered: &Lowered,
    events: &al_vm::events::Registry,
    keep: impl Fn(usize, &str) -> bool,
    (initialization, login): (bool, bool),
    by_apps: bool,
) -> Vec<Opens> {
    let objs = &lowered.program.objects;
    let mut out = Vec::new();
    for (event, raise, own) in [
        ("oncompanyopen", initialization, Opens::Initialization),
        ("oncompanyopencompleted", login, Opens::Login),
    ] {
        let mut slots: Vec<(u32, Opens)> = events
            .subscribers
            .get(&(al_vm::events::COMPANY_TRIGGERS, event.to_string()))
            .into_iter()
            .flatten()
            .filter(|s| !s.manual && keep(s.object, event))
            .map(|s| (objs[s.object].id.unwrap_or(0), Opens::Subscriber(s.object, s.routine)))
            .collect();
        if raise {
            slots.push((crate::login::LOGIN_RAISER, own));
        }
        slots.sort_by_key(|&(id, _)| id);
        if by_apps {
            crate::open_order_apps::by_dependencies(lowered, events, &mut slots);
        }
        out.extend(slots.into_iter().map(|(_, slot)| slot));
    }
    out
}

/// Runs the Company Triggers OnCompanyOpen and OnCompanyOpenCompleted subscribers in the install session of app `app`, as
/// BC does in each company before the per-company install routines (corpus:"LT BF Install Tests"/InstallLog_RowsOfThisApp_InIdOrder,
/// subscribers at corpus:"LT BF Company Open Subs"). Pinned for the app's own subscribers; the owner
/// decided that every installed app's subscribers get them (ADR-046 amendment 1, A4 item 4, 2026-10-19), an assumption until
/// probe Q3: the tables that relies on mark the tests that touch them (`facts`, `InstallFacts::assumed`). This runs them
/// for the install baseline (`baseline_roots.rs`): a subscriber of any app that cannot run here stops the app's
/// per-company install routines, and what it and they touch is refused. The apps under test run the same subscribers
/// through [`run_watched`] (`install_app_under_test`, ADR-083 decision 2).
///
/// `with_dependencies` false (a company other than the session company under `--companies`): the dependency apps'
/// subscribers do not run there without backup data (ADR-046 decision 5, amendment 2). Selected backup companies also
/// run their subscribers (ADR-046 amendment 9). They run with the tables of `skipped` watched ([`watching_skipped`]).
/// The subscribers of the apps installed so far run (`InstallView::apply`, set by the caller; ADR-082 decision 2).
pub(crate) fn company_open(
    lowered: &Lowered,
    session: &mut Session,
    skipped: &[al_vm::SkippedInstall],
    with_dependencies: bool,
) -> Result<(), Stopped> {
    let order = installed_open_order(lowered, session, with_dependencies);
    let events = if with_dependencies {
        Vec::new()
    } else {
        installed_login_events(lowered, session)
    };
    let roots = open_roots(&order, &events);
    if roots.is_empty() {
        return Ok(());
    }
    watching_skipped(lowered, session, skipped, &roots, |s| {
        run_open(lowered, s, &order, (&events, &mut |_, stopped, _| Some(stopped)))
    })
}

/// The routines `order` calls and the subscribers of `events` it raises to (object, routine).
fn open_roots(order: &[Opens], events: &[crate::login::OwnEvent]) -> Vec<(usize, usize)> {
    let called = order.iter().filter_map(|slot| match *slot {
        Opens::Subscriber(o, r) => Some((o, r)),
        Opens::Initialization | Opens::Login => None,
    });
    called
        .chain(events.iter().flat_map(|e| e.subscribers.iter().copied()))
        .collect()
}

/// What a company opens with in the install session ([`company_open`]): the Company Triggers subscribers of the installed
/// apps, without the dependency apps' when `with_dependencies` is false. There System Application's subscribers do not
/// run, so their two raises are made to the installed apps under test's own subscribers ([`Opens::Initialization`],
/// [`Opens::Login`], `installed_login_events`).
fn installed_open_order(lowered: &Lowered, session: &Session, with_dependencies: bool) -> Vec<Opens> {
    open_order(
        lowered,
        &session.engine.events,
        // A dependency app that is not installed yet has no subscribers in the session (`InstallView::apply`).
        |o, _| app_installed(lowered, session, o) && (with_dependencies || !lowered.dependency[o]),
        (!with_dependencies, !with_dependencies),
        false,
    )
}

/// The login events of the installed apps under test, as raised in a company where the dependency apps' Company Triggers
/// subscribers do not run: each event with the subscribers of the apps installed so far, in the order BC raises them.
fn installed_login_events(lowered: &Lowered, session: &Session) -> Vec<crate::login::OwnEvent> {
    let mut events = crate::login::own_events(lowered, &session.engine.events);
    // The two events the pin measures in the install session; the registration events are Microsoft's checklist code's
    // (`login::RAISE_ONLY`, assisted setup) and are not raised here.
    events.retain(|e| matches!(e.event, crate::login::INITIALIZATION | "onafterlogin"));
    for e in &mut events {
        e.subscribers.retain(|&(o, _)| installed_now(lowered, session, o));
    }
    events.retain(|e| !e.subscribers.is_empty());
    events
}

/// What happens to a subscriber of a raised login event that stopped ([`run_open`]): `Some` ends the run with it.
type OnStopped<'a> = &'a mut dyn FnMut(&mut Session, Stopped, (usize, usize)) -> Option<Stopped>;

/// Runs the company's `order` in order: the subscribers, and the raises of `events` where System Application's subscribers
/// would raise them, one subscriber at a time. Why the first Company Triggers subscriber that cannot run cannot; a
/// subscriber of a raised event that cannot run is `on_stopped`'s.
fn run_open(
    lowered: &Lowered,
    session: &mut Session,
    order: &[Opens],
    (events, on_stopped): (&[crate::login::OwnEvent], OnStopped<'_>),
) -> Result<(), Stopped> {
    for slot in order {
        let initialization = matches!(slot, Opens::Initialization);
        let ran = match *slot {
            Opens::Subscriber(o, r) => {
                let watch = crate::company_open_marks::OtherOpens::watch(lowered, session, o);
                let ran = run_install_code(lowered, session, (o, r), true);
                crate::company_open_marks::OtherOpens::record(session, watch, matches!(ran, Ok(true)));
                ran?
            }
            Opens::Initialization | Opens::Login => {
                for e in events
                    .iter()
                    .filter(|e| (e.event == crate::login::INITIALIZATION) == initialization)
                {
                    for &sub in &e.subscribers {
                        let one = crate::login::OwnEvent {
                            subscribers: vec![sub],
                            ..e.clone()
                        };
                        // Durable before it starts, so that rolling it back alone takes back nothing before it.
                        session.commit_transaction();
                        if let Err(stopped) = run_raise(lowered, session, &one) {
                            if let Some(stopped) = on_stopped(session, stopped, sub) {
                                return Err(stopped);
                            }
                        }
                    }
                }
                true
            }
        };
        if !ran {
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
    /// The marks of that login, and of the login of the session runner 130450 runs its codeunits in after it, that a
    /// test carries only when it can see what the login did (al-testrun runtime/held_login.rs `held_marks`).
    pub held_marks: Option<HeldMarks>,
    /// The marks of install facts the company-open step read (`company_open_marks`): a test carries them only when it sees
    /// what the step wrote, a table or a SingleInstance codeunit's global.
    pub company_open_marks: Option<HeldMarks>,
    /// The marks of those that a read of the manual event bindings carries too (`company_open_marks`).
    pub company_open_bindings: al_builtins::assumptions::HitBits,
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
        out.extend(self.held_sources().flat_map(|m| m.tables.iter().copied()));
        out.extend(self.partner_login.watched());
        out
    }

    /// The sets of marks a test carries only when it sees what a step wrote: the held login's ([`HeldMarks`]) and the
    /// company-open step's (`company_open_marks`).
    pub fn held_sources(&self) -> impl Iterator<Item = &HeldMarks> {
        self.held_marks.iter().chain(&self.company_open_marks)
    }

    /// After a test that `began`, of the watched tables it touched (`hits`; `read`: those of them it touched other than by
    /// an append, al-data `append_watch.rs`; `again`: those an answer it took again was made from, read for the held
    /// login's marks only, [`Self::held_hit`]): the one that decides its outcome ([`CompanyOpenWrites::touched`]), if any. A
    /// test that touched a table of `own_login` marks `login-own-registration-reads-alone`. The other watched tables (an
    /// earlier Disabled codeunit's, `run.rs`) are the caller's to judge on the whole of `hits`: the first table touched can
    /// be one of `own_login`.
    pub fn watch_hit(
        &self,
        hits: &BTreeSet<u32>,
        read: &BTreeSet<u32>,
        again: &BTreeSet<u32>,
        began: bool,
    ) -> Option<u32> {
        if !began {
            return None;
        }
        if !self.own_login.is_disjoint(hits) {
            al_builtins::assumptions::assume(al_builtins::assumptions::Assumption::LoginOwnRegistrationReadsAlone);
        }
        self.held_hit(hits, again);
        let partner = self.partner_login.test_hit(read);
        (hits.iter())
            .find(|t| {
                self.tables.contains(t)
                    || self.held.as_ref().is_some_and(|held| held.tables.contains(t))
                    || self.watched_login.as_ref().is_some_and(|(w, _)| w.contains(t))
            })
            .copied()
            .or(partner)
    }

    /// Puts the OnRun's watch on `store`: the tables `also`, what the partner dependency apps' login subscribers left
    /// (`partner_login.rs`; their appends watched as such) and what the held login marks ([`HeldMarks::tables`]).
    pub fn watch_on_run(&self, store: &mut al_data::memory::MemStore, mut also: BTreeSet<u32>) {
        also.extend(self.partner_login.watched());
        also.extend(self.held_sources().flat_map(|m| m.tables.iter()));
        store.watch(also);
        store.watch_appends(self.partner_login.tables.clone());
    }

    /// After the OnRun touched the watched tables `hits`: refused where it touched what the partner dependency apps' login
    /// subscribers left (`PartnerLogin::after_on_run`), else marked where it touched what the held login wrote, or took
    /// again an answer made from it (`again`, [`Self::held_hit`]).
    pub fn after_on_run(&self, hits: &BTreeSet<u32>, again: &BTreeSet<u32>, lowered: &Lowered) -> Result<(), String> {
        self.partner_login.after_on_run(hits, lowered)?;
        self.held_hit(hits, again);
        Ok(())
    }

    /// Code that touched the watched tables `hits` (a test, or OnRun for every test), or took again an answer code made
    /// from the watched tables `again` (al-data `MemStore::watch_again`: a cached Global Triggers setup), carries the marks
    /// of the held login ([`HeldMarks`]) when one of them is a table that login wrote.
    pub fn held_hit(&self, hits: &BTreeSet<u32>, again: &BTreeSet<u32>) {
        for m in self.held_sources() {
            if !m.tables.is_disjoint(hits) || !m.tables.is_disjoint(again) {
                al_builtins::assumptions::add_hit_bits(m.marks);
            }
        }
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

/// The marks of a held login a test carries only when it sees what that login did while it runs (al-testrun
/// runtime/held_login.rs `held_marks`): it touched one of `tables` ([`CompanyOpenWrites::held_hit`]) or read a global of a
/// SingleInstance codeunit of `singles` the session held after it opened the company (al-vm `SingleMark::Held`,
/// runtime/held_login.rs `mark_held_singles`), took a Global Triggers setup of `setups`, or, in the session runner 130450 runs its codeunits in (`session`), read
/// the session's identity (al-vm `Session::mark_identity_reads`, runtime/held_login.rs `mark_held_singles`).
#[derive(Debug, Clone)]
pub(crate) struct HeldMarks {
    /// The tables the logins wrote.
    pub tables: BTreeSet<u32>,
    /// The session is the one runner 130450 runs its codeunits in after the held login: its id is its own.
    pub session: bool,
    /// The SingleInstance codeunits (object index) whose globals mark a read; `None`: every one the session holds.
    pub singles: Option<BTreeSet<usize>>,
    /// The tables (object index) whose Global Triggers setup the session took from the held login's image and a login
    /// of its own answers otherwise (runtime/held_login.rs `AgainstFresh::Differs`): a take of one marks.
    pub setups: BTreeSet<usize>,
    pub marks: al_builtins::assumptions::HitBits,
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
    match crate::runtime::watching_skipped_installs(lowered, session, skipped, crate::runtime::Assumed::Marked, |s| {
        s.opening_company = true;
        let opened = al_data::memory::hold_row_marks(|| open_test_session_company(lowered, s, disabled, after_refusal));
        s.opening_company = false;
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
    let mut wrote = CompanyOpenWrites::default();
    // The login (`login.rs`, al-runner issue 7343): raised through the dependency apps' OnCompanyOpenCompleted
    // subscribers, in codeunit id order with the apps under test's own, for a test codeunit that can see what the login
    // leaves; else the apps under test's own login subscribers run where the login is raised, watched in a session the
    // pin does not cover (`login::decide`).
    let watched = crate::login::watched(session, disabled);
    let mut decision = session.test_object_by_content().map_or(crate::login::Login::None, |t| {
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
    let (own, watched, memo_alone): (&[crate::login::OwnEvent], _, _) = match &decision {
        crate::login::Login::Own {
            events,
            watched,
            memo_alone,
        } => (events, *watched, *memo_alone),
        crate::login::Login::Refused(why) => return Err(why.clone().into()),
        _ => (&[], None, false),
    };
    // Microsoft's code raises the login events when it is raised (`raise`); OnAfterInitialization, which its OnCompanyOpen
    // subscriber raises before the apps' own, is always raised here to the apps under test's own subscribers.
    let initialization = crate::login::initialization_event(&engine, lowered);
    let own_events: &[crate::login::OwnEvent] = if raise { &initialization } else { own };
    let steps = crate::partner_login::steps(lowered, &engine.events, own_events, &partner);
    let (init_steps, login_steps): (Vec<_>, Vec<_>) =
        steps.into_iter().partition(|s| s.event == crate::login::INITIALIZATION);
    let order = open_order(
        lowered,
        &engine.events,
        |o, event| !lowered.dependency[o] || (raise && event == "oncompanyopencompleted"),
        (!init_steps.is_empty(), !login_steps.is_empty()),
        true,
    );
    wrote.raised = raise;
    let mut own_wrote = BTreeSet::new();
    let mut followed = crate::company_open_marks::Followed::default();
    let completed = engine
        .events
        .subscribers
        .get(&(al_vm::events::COMPANY_TRIGGERS, "oncompanyopencompleted".into()));
    for slot in order {
        let start = crate::company_open_marks::Followed::begin(session);
        let of_completed = match slot {
            Opens::Login => true,
            Opens::Subscriber(o, r) => completed.into_iter().flatten().any(|s| (s.object, s.routine) == (o, r)),
            Opens::Initialization => false,
        };
        if of_completed {
            session.commit_before_completed_step();
        }
        let (o, r) = match slot {
            Opens::Subscriber(o, r) => (o, r),
            Opens::Initialization => {
                own_wrote.extend(own_login(lowered, session, &init_steps, watched, memo_alone)?.0);
                followed.end(session, start);
                continue;
            }
            Opens::Login => {
                let (written, partner) = own_login(lowered, session, &login_steps, watched, memo_alone)?;
                own_wrote.extend(written);
                wrote.partner_login = partner;
                followed.end(session, start);
                continue;
            }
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
        followed.end(session, start);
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
    followed.finish(&mut wrote);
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
        Err(Signal::Error(e) | Signal::Uncatchable(e)) => Err(NotOpened {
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
    memo_alone: bool,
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
        crate::partner_login::own_step(lowered, session, singles, &mut partner, memo_alone);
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
        Err(Signal::Error(e) | Signal::Uncatchable(e)) => Err(why(format!("failed (not pinned): {}", e.message))),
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
        // The reason and the set-back have read the fault site; AL code cannot (`Session::forget_refusal`).
        session.forget_refusal();
        let why = format!(
            "install code {} did not run to its end and what it wrote was rolled back: {}",
            label(lowered, self.root.0, self.root.1),
            self.why
        );
        watch_written(lowered, session, skipped, (in_company, session_company), written, why);
        unknown
    }
}

/// Records that install code in company `in_company` (`session_company`: the session company) wrote `written`, whose rows
/// are not BC's for reason `why`: in the session company, or the per-database part, the tables join `skipped` (a test that
/// touches one is marked); in another declared company, [`refuse_in_other_company`].
fn watch_written(
    lowered: &Lowered,
    session: &mut Session,
    skipped: &mut Vec<al_vm::SkippedInstall>,
    (in_company, session_company): (&str, &str),
    mut written: BTreeSet<u32>,
    why: String,
) {
    if in_session_company(in_company, session_company) {
        written.retain(|&x| !crate::runtime::listed_from_objects(lowered, x));
        if !written.is_empty() {
            skipped.push(al_vm::SkippedInstall::new(written, why));
        }
    } else {
        refuse_in_other_company(lowered, session, skipped, in_company, written, why);
    }
}

/// Runs install code `what.1` of an app under test (`what.0`: its name; `run` runs it, the first routine first) in company
/// `at.0` (`at.1`: the session company) with the tables of `skipped` watched (`runtime::watching_skipped_installs`): the
/// install code before it that did not run to its end touches them, and on BC it ran to its end (scenario s15 of al-runner
/// issue 8115: B counted 0 rows of A's rolled-back routine, BC 2).
///
/// ADR-083 decision 2: it runs to its end. When it read or wrote one of those tables, through any path, or it runs after
/// install code that left the session's state outside the database unknown (`after`: why), the tables it wrote join
/// `skipped` ([`watch_written`]). `Ok(Some(why))`: it read or wrote one of them and its reach can leave state outside the
/// database ([`leaves_outside_rows`]), so what later install code writes is watched too. `Err`: it did not run to its end;
/// every routine of it is rolled back by the caller, those before the one that stopped too.
fn run_watched(
    lowered: &Lowered,
    session: &mut Session,
    skipped: &mut Vec<al_vm::SkippedInstall>,
    at: (&str, &str),
    (what, roots): (&str, &[(usize, usize)]),
    after: Option<&str>,
    run: impl FnOnce(&mut Session) -> Result<(), Stopped>,
) -> Result<Option<String>, Stopped> {
    let mark = session.store_mut().change_counter();
    let (ran, hit) =
        crate::runtime::watching_skipped_installs(lowered, session, skipped, crate::runtime::Assumed::Refused, run);
    ran.map_err(|stopped| Stopped { mark, ..stopped })?;
    let leaves = hit
        .as_ref()
        .and_then(|_| leaves_outside_rows(&session.engine.clone(), lowered, roots));
    let why = match (hit, after) {
        (Some(hit), _) => format!("{what} ran, but {hit}"),
        (None, Some(after)) => format!("{what} ran after: {after}"),
        (None, None) => return Ok(None),
    };
    let written = session.store_mut().tables_changed_since(mark);
    watch_written(lowered, session, skipped, at, written, why);
    Ok(leaves)
}

/// Runs install code `run` of the install baseline ([`company_open`]; `roots`: the routines it runs, the first of them
/// first) with the tables of `skipped` watched (`runtime::watching_skipped_installs`): the install code before it that
/// could not run touches them, and on BC it ran to its end (scenario s15 of al-runner issue 8115). Install code that read
/// or wrote one, through any path, did not run to its end either: it is rolled back and refused like a routine the runner
/// stopped (main's result; the apps under test run it, [`run_watched`]). No statement stopped it, so nothing of the session language and WorkDate is set back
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
        let single_instance_global = facts
            .globals_written
            .iter()
            .any(|&(g, _)| crate::login::single_instance(lowered, g));
        let leaves = facts.unknown.is_none() && (single_instance_global || facts.state_writes != 0);
        leaves.then(|| {
            format!(
                "install code {} read or wrote a table whose rows are not known, and it can change a SingleInstance \
                 codeunit's global or the session state, which no roll back sets back",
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
    guarded(lowered, session, (oi, ri), &[(oi, ri)], |s| {
        if subscriber {
            s.call_parameterless_subscriber(oi, ri)
        } else {
            let inst = s.instance(oi);
            s.call(oi, ri, inst, Vec::new()).map(|_| ())
        }
    })
}

/// Raises login event `event` to its subscribers in a company of the install session where System Application's
/// Company Triggers subscribers do not run ([`Opens::Initialization`]); `Stopped::root` is the first subscriber.
fn run_raise(lowered: &Lowered, session: &mut Session, event: &crate::login::OwnEvent) -> Result<bool, Stopped> {
    let (po, pr) = event.publisher;
    guarded(lowered, session, event.subscribers[0], &event.subscribers, |s| {
        s.raise_to(po, pr, &event.subscribers)
    })
}

/// Runs `call`, install code whose routines `routines` the runner may have refused at lowering; `root` names it when it
/// stops ([`Stopped`]).
fn guarded(
    lowered: &Lowered,
    session: &mut Session,
    root: (usize, usize),
    routines: &[(usize, usize)],
    call: impl FnOnce(&mut Session) -> Result<(), Signal>,
) -> Result<bool, Stopped> {
    let before = session.carried_state();
    let mark = session.store_mut().change_counter();
    let stopped = |why, by_runner| Stopped {
        why,
        root,
        before,
        mark,
        by_runner,
        leaves: None,
    };
    if let Some(reason) = routines
        .iter()
        .find_map(|&(o, r)| crate::runtime::blocked_reason(lowered, o, r))
    {
        return Err(stopped(reason, true));
    }
    session.clear_fault_site();
    session.note_raised_mark();
    match session.mark_tables_written_by(call) {
        Ok(()) => Ok(true),
        // The reason names the routine and statement the refusal left from (al-runner issue 8142).
        Err(Signal::Unsupported(r)) => {
            let at = crate::explain::site_suffix(&lowered.program, session.refusal_site().unwrap_or_default());
            Err(stopped(format!("{}{at}", r.into_reason()), true))
        }
        Err(Signal::Error(e) | Signal::Uncatchable(e)) => {
            session.forget_uncaught_raise();
            Err(stopped(format!("failed (behaviour not pinned): {}", e.message), false))
        }
        Err(_) => Ok(false),
    }
}

/// The tables install code `root` that could not run can write (ADR-083 decision 2, amendment of 2026-12-13): a table it
/// only reads or declares cannot differ from BC's, so it is not here. The set is transitive: the writes of every procedure and
/// codeunit its static calls reach, of the table triggers of the tables it writes (to a fixpoint) and of the event
/// subscribers it would have set off (`reading`: without those of the tables it only reads in a measured shape,
/// `runtime::SubscriberWalk`; else all of them). A reach with a write whose target it does not name (a
/// run by an id known only at run time, a RecordRef on a table known only at run time, an object that is not
/// compiled: `runtime::writes_unresolved_in`) writes a table it does not name; the declared tables of the reach are here as
/// well (`runtime::tables_touched_not_temporary`, main's answer for it, kept until a probe measures what such a write
/// reaches: marking every table refused the whole BC 27 testlibraries pass, whose install code loads package data by a
/// table id passed as a parameter). A refused statement of the routine is not such a write; what the rest of its body
/// names is its reach, as on main.
fn written_over(engine: &Engine, lowered: &Lowered, root: (usize, usize), reading: bool) -> BTreeSet<u32> {
    let index = engine.derived(|| crate::runtime::written::ReachIndex::new(&engine.events, lowered));
    let bodies = engine.derived(Bodies::default);
    let mut subscribers = crate::runtime::SubscriberWalk::new(engine, lowered, reading);
    let mut writes = WriteReach::new(lowered, &bodies);
    let mut roots = BTreeSet::from([root]);
    let mut routines: Vec<(usize, usize)> = Vec::new();
    let mut added = vec![root];
    let mut written = loop {
        let subscribed = subscribers.grow(&added);
        added.extend(subscribed);
        writes.grow(added.iter().copied());
        routines.append(&mut added);
        // A record declared temporary adds no row to its table (review of al-runner PR 8119, probe n3_temp_only). The
        // tables it writes include those of a `NavApp.LoadPackageData` with a constant table id, which names no record
        // variable (al-runner issue 7359: a test that reads the rows the refused load would have put there), those it
        // writes through a RecordRef (probe n19d of the review of al-runner PR 8119) and those a Delete or DeleteAll
        // changes.
        let mut t = writes.tables(Counted::ChangedOrLoaded);
        // A write runs every trigger of its table, not those of its operation: `WriteReach::tables` carries no operation,
        // so all of them is an upper bound. A `Validate` runs the OnValidate triggers of its table whether or not the
        // routine writes it (`WriteReach::validated`).
        added = (t.iter().map(|&t| (t, None)))
            .chain(writes.validated().iter().map(|&t| (t, Some("Validate"))))
            .flat_map(|(t, word)| index.table_triggers(lowered, t as usize, word))
            .filter(|&trigger| roots.insert(trigger))
            .collect();
        if added.is_empty() {
            if crate::runtime::writes_unresolved_in(engine, lowered, &routines) {
                t.extend(crate::runtime::tables_touched_not_temporary(lowered, &routines));
            }
            break t;
        }
    };
    // AllObj and AllObjWithCaption are listed from the compiled objects alone and cannot be written: nothing an install
    // routine does shows in them, so a test that reads them is not held back.
    written.retain(|&x| !crate::runtime::listed_from_objects(lowered, x));
    written
}
