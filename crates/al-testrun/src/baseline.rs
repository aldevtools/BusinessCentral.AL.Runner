//! The install baseline (ADR-013 decision 5), mirroring AL Runner (`InstallTriggerRunner`,
//! `CompanyInitializer`, `TestExecutor`): once per run, before the first test,
//!
//! 1. every dependency app's install code (install codeunit triggers and `Extension Triggers` subscribers, ADR-046
//!    decision 1), in dependency order; per app every `OnInstallAppPerCompany`, then every `OnInstallAppPerDatabase`;
//! 2. Base Application's `Company-Initialize` (codeunit 2), once, after the dependency installs;
//! 3. the install code of the apps under test, one app after the other (`install.rs`, ADR-046 step A);
//! 4. a capture of the data ([`Baseline`], ADR-004), put back at the start of every test codeunit.
//!
//! Only install triggers run, never upgrade triggers. A trigger that cannot run stops where it
//! stops: `Company-Initialize` keeps the rows it wrote before (as AL Runner's partial company
//! initialization does), an install trigger is rolled back. What did not run is recorded in the
//! engine's `unseeded` set, so that a `Get` that finds nothing in dependency code is refused for
//! exactly those tables instead of answered.
//!
//! The install baseline (ADR-013 decision 5, ADR-046): the dependency apps' install code
//! (`install::plan`), Company-Initialize, the company data codeunit if any (`company_data.rs`), then
//! the apps under test (`install::run_apps_under_test`), captured once. The tables install code writes:
//! `write_reach.rs`. Entry points: `BaselineRun`, `run`. `BaselineRun::read_resources`: whether the install
//! code read a resource file, kept in the cache file and with a kept baseline, so an entry with
//! resources of its own is refused alike whether the baseline ran or was kept (al-runner issue 8206).

use crate::company_data::CompanyData;
use al_sema::lower::Lowered;
use al_vm::{Baseline, Engine, Session};
use std::collections::{BTreeMap, BTreeSet};
use std::sync::Arc;

/// What the baseline run leaves.
#[derive(Clone)]
pub struct BaselineRun {
    pub baseline: Baseline,
    /// Tables the roots that did not run (or stopped early) would have written rows to (a record
    /// variable's Insert, Modify, Rename or ModifyAll in the root's own call closure), and that hold no row in the baseline or
    /// belong to a root that was rolled back (al-runner issue 6973), unless the restored company holds their rows: object
    /// indexes, each with the root that should have written it and why it stopped (`StoppedRoot::cause`).
    pub unseeded: BTreeMap<u32, String>,
    /// How many tables hold a row in the baseline.
    pub filled: usize,
    /// One line per root that could not run to its end.
    pub notes: Vec<String>,
    /// Roots that ran to their end, and all roots.
    pub ran: usize,
    pub total: usize,
    /// Changes the roots made to rows the restored company holds (allowed, ADR-020 amendment).
    pub restored: Vec<al_data::memory::RestoredChange>,
    /// With [`run_traced`]: what the install code raised and touched (`impact_trace::keys`).
    pub trace: Option<Vec<String>>,
    /// With [`run_traced`]: the workspace objects the install code entered (`affected::entered_keys`).
    pub entered: Vec<String>,
    /// The recorded runs of the login code over this baseline (`install::login_work_date`), kept in its file of the
    /// compile cache so that a later run replays them instead of running the code again.
    pub login: Vec<LoginRecord>,
    /// The tables `install-company-triggers-all-apps` marks, followed from what the install code wrote
    /// (`company_open_marks::OtherOpens::finish`; `InstallFacts::company_triggers_marks`).
    pub company_triggers_marks: Option<BTreeSet<u32>>,
    /// The install code read a resource file (`Engine::resources_read`, set while it ran): an entry with resource files of
    /// its own is then not run, whether this baseline ran for the request or was kept (al-runner issues 5635, 8206).
    pub read_resources: bool,
}

/// The baseline of `run` with its trace and the workspace objects its install code entered.
pub(crate) fn parts(run: Option<BaselineRun>) -> (Option<Baseline>, Option<Vec<String>>, Vec<String>) {
    match run {
        Some(run) => (Some(run.baseline), run.trace, run.entered),
        None => (None, None, Vec::new()),
    }
}

/// One recorded run of the login code that sets WorkDate when a test session opens the company
/// (`install::login_work_date`), over a baseline no table of which changed since: the state it was recorded in (the
/// company and the WorkDate before it ran) and what it left.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct LoginRecord {
    pub company: String,
    pub work_date: i32,
    /// The WorkDate the login code answered.
    pub day: i32,
    /// The globals of LogInManagement the run may have changed (global index), and their Date values after it.
    pub globals: Vec<(usize, i32, bool)>,
    /// The assumption marks the run made.
    pub hits: al_builtins::assumptions::HitBits,
}

impl BaselineRun {
    /// One line per table the roots changed restored rows of: how many by kind, and how many
    /// Modify wrote the values the row already had.
    pub fn restored_lines(&self) -> Vec<String> {
        let mut by_table: std::collections::BTreeMap<&str, (usize, usize, usize, usize)> = Default::default();
        let mut fields: std::collections::BTreeMap<&str, std::collections::BTreeSet<&str>> = Default::default();
        for c in &self.restored {
            fields
                .entry(&c.table)
                .or_default()
                .extend(c.fields.iter().map(String::as_str));
            let e = by_table.entry(&c.table).or_default();
            match (c.op, c.same) {
                ("Modify", true) => e.0 += 1,
                ("Modify", false) => e.1 += 1,
                ("Rename", _) => e.2 += 1,
                _ => e.3 += 1,
            }
        }
        by_table
            .into_iter()
            .map(|(t, (same, other, rename, delete))| {
                let names = fields[t].iter().copied().collect::<Vec<_>>().join(", ");
                format!(
                    "install code changed restored rows of {t}: {same} Modify with the values the row has, {other} Modify with other values{}, {rename} Rename, {delete} Delete",
                    if names.is_empty() { String::new() } else { format!(" (fields: {names})") }
                )
            })
            .collect()
    }
}

pub(crate) fn is_install(o: &al_ir::Object) -> bool {
    o.is_kind(al_ir::ObjKind::Codeunit)
        && o.properties
            .iter()
            .any(|(k, v)| k.eq_ignore_ascii_case("Subtype") && v.trim().eq_ignore_ascii_case("Install"))
}

pub(crate) fn trigger(o: &al_ir::Object, name: &str) -> Option<usize> {
    o.routines
        .iter()
        .position(|r| r.is_trigger && r.name.eq_ignore_ascii_case(name))
}

const ASSUMPTION_NOTE: &str = "the baseline relied on the unprobed assumption ";

/// What the run reports from the baseline notes besides the notes themselves.
#[derive(Debug, Clone, Default)]
pub struct NoteFacts {
    /// [`assumption_ids`].
    pub assumptions: Vec<String>,
}

impl NoteFacts {
    pub fn of(notes: &[String]) -> NoteFacts {
        NoteFacts {
            assumptions: assumption_ids(notes),
        }
    }
}

/// Prints `notes` to stderr, each after `label` (`--verbose`; `quiet` without it).
pub fn print_notes(label: &str, notes: &[String], quiet: bool) {
    if !quiet {
        for n in notes {
            eprintln!("{label}: {n}");
        }
    }
}

/// The assumption ids named by the notes of a baseline run (they survive the baseline cache as text).
pub fn assumption_ids(notes: &[String]) -> Vec<String> {
    notes
        .iter()
        .filter_map(|n| n.strip_prefix(ASSUMPTION_NOTE))
        .filter_map(|r| r.strip_prefix('`')?.split('`').next().map(String::from))
        .collect()
}

/// The dependency routine a company step runs: the codeunit by id, checked by name, and its method or `OnRun`.
pub(crate) fn step_routine(
    lowered: &Lowered,
    step: &crate::company_data::CompanyStep,
) -> Result<(usize, usize), String> {
    let objs = &lowered.program.objects;
    let Some(oi) = (0..objs.len()).find(|&oi| {
        lowered.dependency[oi]
            && objs.heads()[oi].is_kind(al_ir::ObjKind::Codeunit)
            && objs.heads()[oi].id == Some(step.codeunit)
    }) else {
        return Err(format!(
            "no dependency app has codeunit {} \"{}\"",
            step.codeunit, step.name
        ));
    };
    if !objs[oi].name.eq_ignore_ascii_case(&step.name) {
        return Err(format!(
            "codeunit {} is \"{}\", not \"{}\"",
            step.codeunit, objs[oi].name, step.name
        ));
    }
    match &step.method {
        None => trigger(&objs[oi], "OnRun")
            .map(|ri| (oi, ri))
            .ok_or_else(|| format!("codeunit {} \"{}\" has no OnRun", step.codeunit, objs[oi].name)),
        Some(m) => objs[oi]
            .routines
            .iter()
            .position(|r| !r.is_trigger && r.name.eq_ignore_ascii_case(m) && r.params == 0)
            .map(|ri| (oi, ri))
            .ok_or_else(|| {
                format!(
                    "codeunit {} \"{}\" has no method {m} without parameters",
                    step.codeunit, objs[oi].name
                )
            }),
    }
}

/// Runs the baseline on a fresh session of `engine`, on the run clock `clock`. `None`: no dependency app has anything to
/// run.
pub fn run(
    engine: &Arc<Engine>,
    lowered: &Lowered,
    company: Option<&CompanyData>,
    clock: crate::host::RunClock,
) -> Option<BaselineRun> {
    run_traced(engine, lowered, false, company, &Default::default(), clock)
}

/// [`run`], and with `trace` what the install code raised and touched (`BaselineRun::trace`, ADR-043 step 2).
///
/// With `company`, the `OnRun` of its codeunit runs last of the dependency roots, after `Company-Initialize`, with the
/// files of its resource folder (`company_data.rs`). When it does not run to its end, or the program has no such
/// codeunit, the notes say why under [`crate::company_data::BLOCKED_NOTE`].
pub fn run_traced(
    engine: &Arc<Engine>,
    lowered: &Lowered,
    trace: bool,
    company: Option<&CompanyData>,
    perturb: &crate::stability::Perturb,
    clock: crate::host::RunClock,
) -> Option<BaselineRun> {
    run_traced_halting(engine, lowered, trace, company, perturb, clock, None)
}

/// [`run_traced`] that stops its install code once `halt` is set: the run stopped at its hard memory limit (ADR-066
/// amendment 10, decision 6).
pub fn run_traced_halting(
    engine: &Arc<Engine>,
    lowered: &Lowered,
    trace: bool,
    company: Option<&CompanyData>,
    perturb: &crate::stability::Perturb,
    clock: crate::host::RunClock,
    halt: Option<Arc<std::sync::atomic::AtomicBool>>,
) -> Option<BaselineRun> {
    run_with_points(engine, lowered, trace, company, perturb, clock, halt, None)
}

/// [`run_traced_halting`]; with `at_point`, the replay of it aside that has logins after each partner app
/// (`runtime/login_points.rs`).
#[allow(clippy::too_many_arguments)]
pub(crate) fn run_with_points(
    engine: &Arc<Engine>,
    lowered: &Lowered,
    trace: bool,
    company: Option<&CompanyData>,
    perturb: &crate::stability::Perturb,
    clock: crate::host::RunClock,
    halt: Option<Arc<std::sync::atomic::AtomicBool>>,
    mut at_point: crate::install_orders::AtPoint,
) -> Option<BaselineRun> {
    let objs = &lowered.program.objects;
    // (object, routine, keep what it wrote when it stops early, no company chosen)
    //
    // Per dependency app, in dependency order: its install code (install codeunit triggers and "Extension Triggers"
    // subscribers, ADR-046 decision 1), every per-company routine, then every per-database routine, which runs last and
    // with CompanyName() empty. Measured on real BC 27.5 (a fresh install with two companies, a scratch app;
    // docs/probes-needed.md) and pinned by corpus:"LT BF Install Tests"/InstallLog_RowsOfThisApp_InIdOrder, corpus:"LT BF Install Tests"/InstallOrder_AllInstallRows_InSystemRowVersionOrder.
    //
    // With a company data codeunit whose recipe installs only some apps first (`CompanyData::installed_first`; Microsoft's
    // Legacy lane, BCApps build/scripts/ImportTestDataInBcContainer.ps1:907-923: `Install-BaseAppsForDemoTool`,
    // `New-TestCompany`, `Invoke-LegacyDemoDataTool`, then `Install-AllApps`), the install code of the other apps runs
    // after the codeunit, and their subscribers do not run before that.
    let late_apps: Option<BTreeSet<u32>> = company.and_then(|c| c.installed_first.as_ref()).map(|first| {
        lowered
            .program
            .apps
            .iter()
            .enumerate()
            .filter(|(_, a)| !first.iter().any(|n| n.eq_ignore_ascii_case(&a.name)))
            .map(|(i, _)| i as u32)
            .collect()
    });
    let is_late = |app: usize| late_apps.as_ref().is_some_and(|l| l.contains(&(app as u32)));
    let mut roots: Vec<(usize, usize, bool, bool)> = Vec::new();
    let mut late_roots: Vec<(usize, usize, bool, bool)> = Vec::new();
    // The test-toolkit apps install after the application apps (`install::TEST_TOOLKIT_APP_IDS`, ADR-046 amendment 6).
    let toolkit = crate::install::test_toolkit_apps(lowered);
    let mut toolkit_roots: Vec<(usize, usize, bool, bool)> = Vec::new();
    // Microsoft's apps install before the partner apps (ADR-046 amendment 7, `install_orders.rs`): the partner apps' roots
    // come after the toolkit's.
    let view = crate::install::InstallView::new(lowered, perturb.install_order);
    let under_test = crate::install::apps_under_test(lowered);
    let late_group = late_apps.clone().unwrap_or_default();
    let (toolkit_group, app_group, partner_group) =
        crate::install_orders::dependency_groups(lowered, &view, &late_group);
    let mut partner_roots: Vec<(usize, usize, bool, bool)> = Vec::new();
    let mut partner_apps: Vec<u32> = Vec::new();
    for app in crate::install::plan(lowered, &engine.events, true, &view) {
        let into = if is_late(app.app) {
            &mut late_roots
        } else if toolkit.contains(&(app.app as u32)) {
            &mut toolkit_roots
        } else if partner_group.contains(&(app.app as u32)) {
            partner_apps.push(app.app as u32);
            &mut partner_roots
        } else {
            &mut roots
        };
        for &(oi, ri) in &app.company {
            into.push((oi, ri, false, false));
        }
        for &(oi, ri) in &app.database {
            into.push((oi, ri, false, true));
        }
    }
    // The dependency install roots that run before Company-Initialize: `roots[..early_installs]`, the application apps' first,
    // the test-toolkit apps' from `toolkit_from`.
    let toolkit_from = roots.len();
    roots.extend(toolkit_roots);
    let partner_from = roots.len();
    roots.extend(partner_roots);
    let early_installs = roots.len();
    let company_initialize = (0..objs.len()).find(|&oi| {
        lowered.dependency[oi]
            && objs.heads()[oi].is_kind(al_ir::ObjKind::Codeunit)
            && objs.heads()[oi].id == Some(2)
            && objs.heads()[oi].name.eq_ignore_ascii_case("Company-Initialize")
    });
    let mut company_initialize_root: Option<usize> = None;
    if let Some(oi) = company_initialize {
        if let Some(ri) = trigger(&objs[oi], "OnRun") {
            company_initialize_root = Some(roots.len());
            roots.push((oi, ri, true, false));
        }
    }
    // The steps that build the company's data, after Company-Initialize (BCApps' CI: `Invoke-LegacyDemoDataTool` runs
    // codeunit 2, then the DemoTool's action; `Invoke-ContosoDemoTool` runs codeunit 2, then each Contoso step).
    let mut company_roots: Vec<usize> = Vec::new();
    let mut company_missing: Option<String> = None;
    for step in company.map(CompanyData::steps).unwrap_or_default() {
        match step_routine(lowered, &step) {
            Ok((oi, ri)) => {
                company_roots.push(roots.len());
                roots.push((oi, ri, false, false));
            }
            Err(why) => {
                company_missing = Some(why);
                break;
            }
        }
    }
    if company_missing.is_some() {
        // No step runs when one is missing: the company could not be built.
        for &k in company_roots.iter().rev() {
            roots.remove(k);
        }
        company_roots.clear();
    }
    // Without a client (`CompanyData::no_client`): from Company-Initialize to the last step.
    let no_client = company.is_some_and(|c| c.no_client);
    let no_client_from = company_initialize_root.or(company_roots.first().copied());
    let no_client_to = company_roots.last().copied();
    // Where the apps installed after the company is built begin.
    let late_from = late_apps.as_ref().map(|_| roots.len());
    roots.extend(late_roots);
    if roots.is_empty() && company_missing.is_none() && at_point.is_none() {
        return None;
    }
    // No point among the apps that install before the partner apps: a login of one of them (a partner app that one of
    // Microsoft's needs, `split_microsoft`) is not replayed.
    let among_first = |&(o, _): &(usize, usize)| app_group.contains(&objs[o].app);
    if at_point.is_some()
        && (crate::partner_login::subscribers(lowered, &engine.events, false, None).iter()).any(among_first)
    {
        return None;
    }

    crate::install::ensure_facts(engine, lowered, perturb.install_order);
    crate::company_open_marks::OtherOpens::begin(engine);
    // A variant of a stability run (ADR-058 section 7): install code sees the variant's host values (clock, seeds,
    // identity, company), as the tests do. The run's clock, as the tests' sessions have it (`RunClock`).
    let host = crate::host::host_perturbed(clock, perturb);
    // The company data codeunit reads its resource files through `File`; the rest of the install code sees them too,
    // as every session of BCApps' CI server does once the files are in the user folder.
    let host = match company.and_then(|c| c.resources.clone()) {
        Some(dir) => host.with_files(crate::company_data::ResourceFiles::new(dir)),
        None => host,
    };
    let mut session = Session::with_host(engine.clone(), host);
    // A run that stops at its hard memory limit stops its install code too (ADR-066 amendment 10, decision 6).
    let _halt = crate::runtime::memory::StopBridge::start(halt, session.stop_flag());
    session.set_install_scope(true);
    if trace {
        session.enable_impact_trace();
    }
    // So that a root that stops can say where (fault sites are noted only on an error or a refusal).
    session.trace_faults(true);
    let mut notes = Vec::new();
    let mut stopped: Vec<crate::baseline_roots::StoppedRoot> = Vec::new();
    al_builtins::assumptions::clear_hits();
    let run_environment = session.environment();
    let company_name = session.set_company("");
    session.set_company(&company_name);
    // The company is built on the server kind its recipe names; the apps under test install, and the tests run, on the
    // run's own.
    if let Some(e) = company.and_then(|c| c.environment) {
        // The logins of a replay have the run's kind only: it does not stand for a company built on another.
        if at_point.is_some() && e != run_environment {
            return None;
        }
        session.set_environment(e);
    }
    // The apps under test install after the company exists: while the dependency apps install, Company-Initialize and the
    // company build run, they are not installed, so none of their subscribers runs there (no `OnCompanyInitialize`
    // subscriber, no `OnGetPerCompanyUpgradeTags` subscriber answering `SetAllUpgradeTags`). Their per-company install code
    // then sees `HasUpgradeTag` = No for its own tag and no row its `OnCompanyInitialize` subscriber writes
    // (corpus:"LT UT Install Tests"/InstallRun_UpgradeTagAndCompanyInitialize_PerCompany).
    let mut held = late_apps.clone().unwrap_or_default();
    held.extend(under_test.iter().copied());
    session.set_apps_not_installed(Some(held.clone()));
    // The dependency apps install one at a time as well (`install::InstallView`): Microsoft's application apps, then the
    // test-toolkit apps with every application app installed (ADR-046 amendment 6, owner 2026-10-30), then the partner
    // apps with every Microsoft app installed (amendment 7), then the late ones among themselves; within a group, in the
    // sort's order (ADR-082).
    let mut held_for_apps = held.clone();
    held_for_apps.extend(toolkit_group.iter().copied());
    held_for_apps.extend(partner_group.iter().copied());
    let mut held_for_toolkit = held.clone();
    held_for_toolkit.extend(partner_group.iter().copied());
    if let Some(why) = &company_missing {
        notes.push(format!("{}{why}", crate::company_data::BLOCKED_NOTE));
    }
    // The company is an evaluation company (`New-TestCompany -EvaluationCompany`) from the start, before any install code.
    if company.is_some_and(|c| c.evaluation_company) {
        session.mark_evaluation_company();
    }
    let mut st = crate::baseline_roots::RootRun {
        lowered,
        roots: &roots,
        company_roots: &company_roots,
        company_initialize_root,
        no_client: no_client.then_some((no_client_from, no_client_to)),
        company_name: company_name.clone(),
        notes: &mut notes,
        stopped: &mut stopped,
        ran: Default::default(),
        stopped_roots: Default::default(),
        steps_built: 0,
        step_failed: false,
        unknown_session: None,
        install_app: None,
    };
    let mut k = 0;
    // A replay has points at partner apps without install code too.
    let mut partner_due = partner_from < early_installs || (at_point.is_some() && !partner_group.is_empty());
    let company_end = late_from.unwrap_or(roots.len());
    while k < company_end || (partner_due && k == partner_from) {
        if k == partner_from && partner_due {
            partner_due = false;
            let group = crate::install_orders::InstallGroup {
                view: &view,
                group: partner_group.clone(),
                held: held.clone(),
                apps: partner_apps.clone(),
            };
            let mut inst = crate::baseline_roots::DependencyInstalls {
                run: &mut st,
                from: partner_from,
                to: early_installs,
                partner: true,
            };
            crate::install_orders::install_group(&mut session, &group, &mut inst, &mut at_point);
            k = early_installs;
            continue;
        }
        if k < early_installs {
            let group_end = if k < toolkit_from { toolkit_from } else { partner_from };
            let app = objs[roots[k].0].app;
            let mut end = k + 1;
            while end < group_end && objs[roots[end].0].app == app {
                end += 1;
            }
            if k < toolkit_from {
                view.apply(&mut session, app, &app_group, &held_for_apps);
            } else {
                view.apply(&mut session, app, &toolkit_group, &held_for_toolkit);
            }
            st.run_app(&mut session, &(k..end).collect::<Vec<_>>(), false);
            k = end;
            continue;
        }
        // Company-Initialize and the company build: every early dependency app is installed, and no app's install session runs.
        session.set_apps_not_installed(Some(held.clone()));
        session.set_installing_app(None);
        st.run_root(&mut session, k);
        if let Some(at_point) = &mut at_point {
            at_point(&mut session);
        }
        k += 1;
    }
    if let Some(from) = late_from {
        let apps = roots[from..].iter().map(|r| objs[r.0].app).collect::<BTreeSet<_>>();
        let group = crate::install_orders::InstallGroup {
            view: &view,
            group: late_group,
            held: under_test,
            apps: apps.into_iter().collect(),
        };
        let mut inst = crate::baseline_roots::DependencyInstalls {
            run: &mut st,
            from,
            to: roots.len(),
            partner: false,
        };
        crate::install_orders::install_group(&mut session, &group, &mut inst, &mut at_point);
    }
    let ran = st.roots_ran();
    let steps_built = st.steps_built;
    let company_built = !company_roots.is_empty() && steps_built == company_roots.len();
    session.set_apps_not_installed(None);
    session.set_installing_app(None);
    session.set_environment(run_environment);
    session.trace_faults(false);
    // ADR-046 amendment 4: under `--companies`, a run without test data models the corpus CI database, whose session
    // company is an evaluation company (corpus:"LT BF Install Tests"/Companies_OfTheDatabase_NamesInKeyOrder). Its Company-Initialize ran
    // with the row of the default mode, which gives Experience Tier Essential there
    // (corpus:"LT P166 Company Setup Rows"/ExperienceTierSetup_RowOfTheCompany_Flags); from here on the apps under test and the tests see the
    // flag. With test data, or with a company the run builds, the row stays as it is.
    if company.is_none() && engine.test_data.is_none() && session.companies().len() > 1 {
        session.mark_evaluation_company();
    }
    // The workspace app's own install codeunits run here, once, so that the data they write is part of what every
    // test codeunit starts from (publishing the app runs them once; they are not re-run for each codeunit).
    let workspace_installs =
        crate::install::run_apps_under_test(lowered, &mut session, perturb.install_order, &mut at_point);
    // The engine keeps the first marks it is given: a replay, which nothing of the run may see, gives none.
    let company_triggers_marks = match at_point {
        Some(_) => None,
        None => crate::company_open_marks::OtherOpens::finish(engine, lowered, perturb.install_order),
    };
    // The baseline is not a test, so no test carries its marks; the run says what the shared start relied on (the
    // apps under test's install code included). Those of an assumed table are on the tables each routine wrote already
    // (`Session::mark_tables_written_by`).
    for a in al_builtins::assumptions::take_hits() {
        notes.push(format!(
            "{ASSUMPTION_NOTE}`{}` (--list-assumptions describes it)",
            a.info().id
        ));
    }
    let restored = session.restored_changes();
    let traced = trace.then(|| session.take_impact_trace());
    let entered = traced.as_ref().map_or_else(Vec::new, |t| {
        crate::affected::entered_keys(&lowered.program, t, &lowered.dependency)
    });
    let trace = traced.map(|t| crate::impact_trace::keys(&lowered.program, &t));
    session.set_install_scope(false);
    let mut baseline = session.capture_baseline();
    baseline.workspace_installs = Some(workspace_installs);
    baseline.company_built = company_built;
    let filled = baseline.nonempty_tables();
    let unseeded = unseeded_tables(&stopped, &filled, &session);
    Some(BaselineRun {
        baseline,
        unseeded,
        filled: filled.len(),
        notes,
        ran,
        total: roots.len(),
        restored,
        trace,
        entered,
        login: Vec::new(),
        company_triggers_marks,
        read_resources: session.engine.resources_read.load(std::sync::atomic::Ordering::Relaxed),
    })
}

impl BaselineRun {
    /// [`BaselineRun::unseeded`] as the engine keeps it (`al_vm::Engine::unseeded`).
    pub fn engine_unseeded(&self) -> std::collections::HashMap<usize, Arc<str>> {
        self.unseeded
            .iter()
            .map(|(&t, cause)| (t as usize, cause.as_str().into()))
            .collect()
    }
}

/// The Base Application tables whose rows the corpus database's company holds and the runtime does not: Accounting Period
/// (36 rows, 2025-01-01 to 2027-12-01) and Company Information (one row) (session-system/company/
/// corpus:"LT Company Information Values"/QG_CompanyInformation_CorpusRow QG_CompanyInformation_CorpusRow `count` 1, corpus:"LT Company Information Values"/QG_AccountingPeriod_CorpusRows QG_AccountingPeriod_CorpusRows `count` 36).
/// ADR-047 (seed them) is rejected, so without test data a `Count` or `IsEmpty` of one of them before the test's own code
/// wrote to it is refused, the shape those two tests read (install code may have written a row with other values). Other reads stay answered: refusing every read of those tables lost 116 BC 29
/// baseline cases (reports and pages that read Company Information without asserting its values). General Ledger Setup holds
/// one demo row there too (record/captions/QdCaptionClassAreas.al:804 QF_GLSetup_CorpusRow `count` 1, :815).
/// G/L Entry holds demo entries there (corpus:"LT RL WorkDate Start Tests"/WorkDateAtCodeunitStart#'G/L entries exist' `G/L entries exist` Yes, a company
/// whose Company Information says Demo Company = Yes, corpus:"LT RL WorkDate Start Tests"/WorkDateAtCodeunitStart); the runtime's has none.
/// The platform table Media Resources holds 46 rows there (corpus:"LT PT Cloud Tables"/QX_MediaResources_FreshTenantCodes
/// QX_MediaResources_FreshTenantCodes); al-vm records.rs refuses every read of it, not only Count and IsEmpty.
/// Object indexes of the dependency tables 17, 50, 79, 98 and 2000000182.
pub fn demo_row_tables(lowered: &Lowered) -> std::collections::HashSet<usize> {
    let objs = &lowered.program.objects;
    (0..objs.len())
        .filter(|&oi| {
            lowered.dependency[oi]
                && objs.heads()[oi].table.is_some()
                && matches!(
                    (objs.heads()[oi].id, objs.heads()[oi].name.as_str()),
                    (Some(17), "G/L Entry")
                        | (Some(50), "Accounting Period")
                        | (Some(79), "Company Information")
                        | (Some(98), "General Ledger Setup")
                        | (Some(2_000_000_182), "Media Resources")
                )
        })
        .collect()
}

/// The tables the roots that stopped would have written rows to, that the tests may not read as they are. A table the
/// restored company holds rows for is seeded, whether or not a root could write it. A root that stopped and was rolled back
/// wrote none of its rows, so a table it writes is unseeded even when other roots put rows in it: a read that finds no row,
/// or a scan, is not BC's answer (al-runner issue 6973: another app's flags in the table, the stopped install's flag
/// missing). A root whose rows before the stop are kept (`keep_prefix`) counts only for tables that hold no row. Each table
/// keeps the cause of the first root that stopped and writes it.
fn unseeded_tables(
    stopped: &[crate::baseline_roots::StoppedRoot],
    filled: &BTreeSet<u32>,
    session: &Session,
) -> BTreeMap<u32, String> {
    let mut out = BTreeMap::new();
    for root in stopped {
        for &t in &root.tables {
            if (!root.kept || !filled.contains(&t)) && !session.backs_rows(t) {
                out.entry(t).or_insert_with(|| root.cause.clone());
            }
        }
    }
    out
}

#[cfg(test)]
mod tests {
    #[test]
    fn assumption_ids_are_read_back_from_the_notes() {
        let notes = vec![
            "Plan Installer.OnInstallAppPerDatabase did not run to its end: x".to_string(),
            "the baseline relied on the unprobed assumption `geturl-web-base-address` (--list-assumptions describes it)".into(),
            "the baseline relied on the unprobed assumption `a-b` (--list-assumptions describes it)".into(),
        ];
        assert_eq!(super::assumption_ids(&notes), vec!["geturl-web-base-address", "a-b"]);
    }
}
