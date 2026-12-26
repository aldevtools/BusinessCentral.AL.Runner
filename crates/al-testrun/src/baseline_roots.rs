//! One root of the dependency apps' install baseline (`baseline::run_traced`): an install routine, Company-Initialize or a
//! step of the company build, run with what the session sees set by the caller. Split from `baseline.rs`, so that the
//! partner apps' roots can run again in another install order (`install_orders.rs`, ADR-046 amendment 7).
//!
//! One root of the dependency baseline (`RootRun::run_root`: install routine, Company-Initialize or a
//! company build step), and the partner apps' roots as `install_orders::AppInstalls`
//! (`DependencyInstalls`), whose install session raises the Company Triggers before their per-company roots
//! (`RootRun::run_app`). Entry points: `RootRun`, `DependencyInstalls`.

use al_builtins::native::Signal;
use al_sema::lower::Lowered;
use al_vm::Session;
use std::collections::BTreeSet;

/// A root that stopped, or was not run.
pub(crate) struct StoppedRoot {
    /// The tables it writes.
    pub tables: BTreeSet<u32>,
    /// Whether its rows before the stop are kept.
    pub kept: bool,
    /// The root and why it stopped, without the site of the stop (`Installer.OnInstallAppPerCompany stopped: <reason>`): the
    /// refusal of a test that reads one of its tables names it (al-runner issue 8104).
    pub cause: String,
}

/// What the roots of one baseline run share and count.
pub(crate) struct RootRun<'a> {
    pub lowered: &'a Lowered,
    /// (object, routine, keep what it wrote when it stops early, no company chosen)
    pub roots: &'a [(usize, usize, bool, bool)],
    /// The positions in `roots` of the steps that build the company.
    pub company_roots: &'a [usize],
    pub company_initialize_root: Option<usize>,
    /// The roots from the first to the last of the pair run without a client (`CompanyData::no_client`).
    pub no_client: Option<(Option<usize>, Option<usize>)>,
    pub company_name: String,
    pub notes: &'a mut Vec<String>,
    /// The roots that stopped or were not run.
    pub stopped: &'a mut Vec<StoppedRoot>,
    /// The roots that ran to their end, and those that stopped, in any company (a root of an app's install session runs
    /// once per company, so these are positions in `roots`, not runs: a count of runs passed the count of roots).
    pub ran: BTreeSet<usize>,
    pub stopped_roots: BTreeSet<usize>,
    pub steps_built: usize,
    pub step_failed: bool,
    /// The app whose install session holds a language or WorkDate the runner does not know, and why
    /// (`stopped_state::roll_back_stopped_install`): its later install roots are not run.
    pub unknown_session: Option<(u32, String)>,
    /// The app whose install session the last root ran in; `None` after a root of no install session (al-vm
    /// `group1_sessions.rs`).
    pub install_app: Option<u32>,
}

/// Runs `run`, the Company Triggers of an app's install session, in a session with a SOAP client. BC's install session of
/// every app has one, and System Application's System Initialization writes `Signup Context Values` only for a client of
/// the Web, Windows, Desktop, Tablet or Phone type (assumption `install-company-open-soap-client`).
fn in_install_session<T>(session: &mut Session, run: impl FnOnce(&mut Session) -> T) -> T {
    al_builtins::assumptions::assume(al_builtins::assumptions::Assumption::InstallCompanyOpenSoapClient);
    session.set_install_without_client(true);
    let out = run(session);
    session.set_install_without_client(false);
    out
}

impl RootRun<'_> {
    /// How many roots ran to their end in every company they ran in (never more than there are roots).
    pub(crate) fn roots_ran(&self) -> usize {
        self.ran.difference(&self.stopped_roots).count()
    }

    /// Runs root `k`.
    pub(crate) fn run_root(&mut self, session: &mut Session, k: usize) {
        let company_name = self.company_name.clone();
        self.run_root_in_company(session, k, &company_name);
    }

    fn run_root_in_company(&mut self, session: &mut Session, k: usize, company_name: &str) {
        let objs = &self.lowered.program.objects;
        let (oi, ri, keep_prefix, no_company) = self.roots[k];
        let is_step = self.company_roots.contains(&k);
        if is_step && self.step_failed {
            // BCApps' script stops at the step that failed; the company is blocked already.
            return;
        }
        if is_step && self.company_roots.first() != Some(&k) {
            // Each step is a session of its own (`Invoke-NavContainerCodeunit`): SingleInstance state starts again.
            session.reset_single_instances();
        }
        let without_client = self
            .no_client
            .is_some_and(|(from, to)| from.is_some_and(|f| f <= k) && to.is_some_and(|t| k <= t));
        session.set_no_client(without_client);
        // An app's install code runs in BC's install session, which has no client (`Session::set_install_without_client`);
        // Company-Initialize and the company build keep their own rules.
        session.set_install_without_client(!is_step && self.company_initialize_root != Some(k));
        let label = format!("{}.{}", objs[oi].name, objs[oi].routines[ri].name);
        // The app's install code, which runs in the app's install session (not Company-Initialize or a step).
        let install_session = !is_step && self.company_initialize_root != Some(k);
        let app = objs[oi].app;
        if let Some((_, why)) = self
            .unknown_session
            .as_ref()
            .filter(|(a, _)| install_session && *a == app)
        {
            self.notes.push(format!("{label} was not run: {why}"));
            self.stopped_roots.insert(k);
            self.stopped.push(StoppedRoot {
                tables: crate::write_reach::tables_written_or_loaded(self.lowered, oi, ri),
                kept: false,
                cause: format!("{label} was not run: {why}"),
            });
            return;
        }
        if install_session {
            // Another app's install session begins: the group 1 filters of the one before are gone (al-vm
            // `group1_sessions.rs`). The dependency apps' per-company part runs in the session company.
            self.begin_install_session(session, app);
            session.set_group1_install_shape(crate::install::group1_trigger_shape(
                self.lowered,
                !no_company,
                (oi, ri),
            ));
        } else {
            self.install_app = None;
        }
        if no_company {
            session.set_company("");
        }
        session.clear_fault_site();
        let before = session.carried_state();
        let mark = session.store_mut().change_counter();
        // A Message while the company is built goes to the run log (`company_data::MESSAGE_NOTE`).
        if is_step {
            session.capture_messages();
            session.set_company_build(true);
        }
        let called = session.mark_tables_written_by(|session| {
            if crate::baseline::is_install(&objs[oi]) || keep_prefix {
                let inst = session.instance(oi);
                session.call(oi, ri, inst, Vec::new()).map(|_| ())
            } else {
                session.call_parameterless_subscriber(oi, ri)
            }
        });
        session.set_no_client(false);
        session.set_install_without_client(false);
        session.end_group1_install_routine(called.is_ok());
        if is_step {
            session.set_company_build(false);
            for m in session.stop_capturing_messages() {
                self.notes.push(format!("{}{m}", crate::company_data::MESSAGE_NOTE));
            }
        }
        let by_runner = matches!(called, Err(Signal::Unsupported(_)));
        // Why it stopped, and the same with where: the innermost routine and its source position.
        let why = match called {
            Ok(_) => None,
            Err(Signal::Unsupported(r)) => {
                let reason = r.into_reason();
                let at = crate::explain::site_suffix(&self.lowered.program, session.fault_site());
                Some((reason.clone(), format!("{reason}{at}")))
            }
            Err(Signal::Error(e) | Signal::Uncatchable(e)) => {
                let text = format!("failed with an error: {}", e.message);
                Some((text.clone(), text))
            }
            Err(_) => None,
        };
        session.set_company(company_name);
        match why {
            None => {
                self.ran.insert(k);
                self.steps_built += usize::from(is_step);
                session.commit_transaction();
            }
            Some((reason, why)) => {
                // The rows it wrote before the stop, through any path (a RecordRef too), are rolled back, and on BC it ran
                // to its end and kept them (review of al-runner PR 8119, probe n19c; the same rule as `install.rs`
                // `Stopped::roll_back`).
                let mut tables = crate::write_reach::tables_written_or_loaded(self.lowered, oi, ri);
                if !keep_prefix {
                    tables.extend(session.store_mut().tables_rolled_back_since(mark));
                }
                if keep_prefix {
                    session.commit_transaction();
                } else if let Some(unknown) =
                    crate::stopped_state::roll_back_stopped_install(self.lowered, session, (oi, ri), before, by_runner)
                    && install_session
                {
                    self.unknown_session = Some((app, unknown));
                }
                if is_step {
                    self.step_failed = true;
                    self.notes.push(format!(
                        "{}{label} did not run to its end: {why}",
                        crate::company_data::BLOCKED_NOTE
                    ));
                } else {
                    self.notes.push(format!(
                        "{label} did not run to its end{}: {why}",
                        if keep_prefix {
                            " (the rows before it are kept)"
                        } else {
                            ""
                        }
                    ));
                }
                self.stopped_roots.insert(k);
                self.stopped.push(StoppedRoot {
                    tables,
                    kept: keep_prefix,
                    cause: format!("{label} stopped: {reason}"),
                });
            }
        }
    }

    /// App `app`'s install session begins unless it is the current one: the group 1 filters of the one before are gone
    /// (al-vm `group1_sessions.rs`).
    fn begin_install_session(&mut self, session: &mut Session, app: u32) {
        if self.install_app != Some(app) {
            session.end_group1_install_session();
            self.install_app = Some(app);
        }
    }

    /// The Company Triggers of an app's install session in `company` (`session_company`: the session company), the way
    /// `install::install_app_under_test` raises them: a session without a client (`Session::set_install_without_client`)
    /// and the `Login` shape in the session company (al-vm `group1_sessions.rs`, G1sInstallSessionTests.al:99). The
    /// caller began the app's install session ([`RootRun::begin_install_session`]).
    fn open_company(
        &mut self,
        session: &mut Session,
        skipped: &[al_vm::SkippedInstall],
        session_company: bool,
    ) -> Result<(), crate::install::Stopped> {
        session.set_group1_install_shape(if session_company {
            al_vm::group1_sessions::Group1InstallShape::Login(crate::login::after_login_subscribers(
                self.lowered,
                &session.engine.events,
            ))
        } else {
            al_vm::group1_sessions::Group1InstallShape::Off
        });
        let open = in_install_session(session, |s| {
            crate::install::company_open(self.lowered, s, skipped, true)
        });
        session.end_group1_install_routine(open.is_ok());
        session.set_group1_install_shape(al_vm::group1_sessions::Group1InstallShape::Off);
        open
    }

    /// The Company Triggers of a partner dependency app's install session stopped in the session company `company`, and
    /// the session is set back to `before` (rows, AutoIncrement counters, isolated storage, number sequences, language and
    /// WorkDate) and to the initial SingleInstance state: main's state, where they never ran. The per-company roots
    /// `company_roots` run as on main (what BC does when one fails there is not measured: issue 9470).
    ///
    /// What the subscribers changed that no set-back covers (al-vm `stop_left.rs`, issue 9659): a moved `Random` sequence
    /// marks the session, so later code that draws from it is refused. A session field that the stop changed (a field of
    /// the `refuse` class: a task, a file, the .NET host, ...; what AL code reads of code coverage; a row of the table of
    /// what a later read sees, al-vm `install_left/reads.rs`: the last error, the application areas, ...), manual bindings
    /// or group 1 filters that outlived it have readers no one site sees: the stop is refused as a whole, as outside a
    /// partner app's install session; the reason comes back and nothing runs. A call that only read leaves nothing and
    /// refuses nothing.
    fn open_stopped_in_partner_session(
        &mut self,
        session: &mut Session,
        (company_roots, company): (&[usize], &str),
        before: BeforeOpen,
        why: &str,
    ) -> Option<String> {
        let (random, left) = before.restore(session);
        if let Some(left) = left {
            return Some(format!(
                "{why}; before they stopped they changed {left}, which the runner does not set back"
            ));
        }
        if random {
            session.mark_random_left(why);
        }
        self.notes.push(format!(
            "Company Triggers in the install session of a partner dependency app could not run, and its install code ran without them: {why}"
        ));
        for &k in company_roots {
            self.run_root_in_company(session, k, company);
        }
        None
    }

    /// The Company Triggers subscribers of the apps installed so far, the ones an install session runs.
    fn installed_company_open_subscribers(&self, session: &Session) -> Vec<(usize, usize)> {
        let not_installed = session.apps_not_installed().cloned().unwrap_or_default();
        crate::install::company_open_subscribers(self.lowered, &session.engine.events, |oi| {
            !not_installed.contains(&self.lowered.program.objects[oi].app)
        })
    }

    /// The install roots `roots` of one dependency app. ADR-046 amendment 9: backup-backed dependency installs visit the
    /// selected companies, then the database part. `partner`: the app is one of the partner apps, installed after every
    /// Microsoft app (amendment 7, `install_orders.rs`); its install session raises the Company Triggers in the session
    /// company before its per-company roots, as for an app under test ([`crate::install::company_open`]): its own
    /// subscribers run there (record/BfInstallTests.al:125-140; an OnAfterLogin subscriber of a cross app, raised in its own
    /// install session: install-upgrade/G1sInstallSessionTests.al:99 with tests/al-language-xapp-a/G1sXaInstall.al:116-124),
    /// and those of the apps installed before it (assumption `install-company-triggers-all-apps`). How Microsoft's apps
    /// came into the database is not measured: their install keeps the plain run of the roots, and in backup companies
    /// main's Company Triggers call (no session shape, a client).
    pub(crate) fn run_app(&mut self, session: &mut Session, roots: &[usize], partner: bool) {
        let company_roots: Vec<_> = roots.iter().copied().filter(|&k| !self.roots[k].3).collect();
        let database_roots: Vec<_> = roots.iter().copied().filter(|&k| self.roots[k].3).collect();
        let backup = session.engine.test_data.is_some() && session.companies().len() >= 2;
        if company_roots.is_empty() || !(backup || partner) {
            for k in roots {
                self.run_root(session, *k);
            }
            return;
        }
        let companies = if backup {
            session.companies().to_vec()
        } else {
            vec![self.company_name.clone()]
        };
        let app = self.lowered.program.objects[self.roots[company_roots[0]].0].app;
        for company in companies {
            // Each company of an install session starts from the initial SingleInstance state: a backup company
            // (amendment 9), and a partner app's install session, a session of its own (record/BfInstallTests.al:21-22,
            // :125 `fixture counter=0`).
            session.reset_single_instances();
            session.set_company(&company);
            let mut skipped: Vec<_> = self
                .stopped
                .iter()
                .map(|root| al_vm::SkippedInstall::new(root.tables.clone(), root.cause.clone()))
                .collect();
            // A partner app's install session begins before its Company Triggers, so the group 1 filters of the one before
            // are gone (al-vm `group1_sessions.rs`) before what its stopped Company Triggers leave is taken (review of PR
            // 9620, round 4: else the filters that ended there count as a change of the stop).
            if partner {
                self.begin_install_session(session, app);
            }
            // What a partner app's stopped Company Triggers leave is set back to, without backup data.
            let before = (partner && !backup).then(|| BeforeOpen::take(session));
            // Microsoft's, the toolkit's and the late apps' installs in backup companies keep main's call.
            let open = if partner {
                self.open_company(session, &skipped, company == self.company_name)
            } else {
                in_install_session(session, |s| {
                    crate::install::company_open(self.lowered, s, &skipped, true)
                })
            };
            match open {
                Ok(()) => {
                    session.commit_transaction();
                    for &k in &company_roots {
                        self.run_root_in_company(session, k, &company);
                    }
                }
                Err(stopped) => {
                    // Its roots did not run in this company: they are not complete, whatever they did in another.
                    self.stopped_roots.extend(company_roots.iter().copied());
                    let mut why = stopped.why.clone();
                    let mut tables = BTreeSet::new();
                    for (oi, ri) in self.installed_company_open_subscribers(session) {
                        tables.extend(crate::write_reach::tables_written_or_loaded(self.lowered, oi, ri));
                    }
                    let refused: Vec<_> = company_roots
                        .iter()
                        .map(|&k| {
                            let (oi, ri, _, _) = self.roots[k];
                            (oi, ri)
                        })
                        .collect();
                    let skipped_before = skipped.len();
                    let unknown = stopped.roll_back(
                        self.lowered,
                        session,
                        &mut skipped,
                        (&company, &self.company_name),
                        &refused,
                    );
                    if let Some(before) = before {
                        match self.open_stopped_in_partner_session(session, (&company_roots, &company), before, &why) {
                            None => continue,
                            Some(left) => why = left,
                        }
                    }
                    for s in skipped.drain(skipped_before..) {
                        self.stopped.push(StoppedRoot {
                            tables: s.tables,
                            kept: false,
                            cause: s.why,
                        });
                    }
                    if let Some(why) = unknown {
                        if let Some(&k) = company_roots.first() {
                            let (oi, _, _, _) = self.roots[k];
                            self.unknown_session = Some((self.lowered.program.objects[oi].app, why));
                        }
                    }
                    for &k in &company_roots {
                        let (oi, ri, keep_prefix, _) = self.roots[k];
                        let root_tables = crate::write_reach::tables_written_or_loaded(self.lowered, oi, ri);
                        tables.extend(root_tables.iter().copied());
                        let label = format!(
                            "{}.{}",
                            self.lowered.program.objects[oi].name, self.lowered.program.objects[oi].routines[ri].name
                        );
                        self.notes.push(format!(
                            "{label} did not run to its end: Company Triggers before it could not run: {why}"
                        ));
                        self.stopped.push(StoppedRoot {
                            tables: root_tables,
                            kept: keep_prefix,
                            cause: format!("{label} stopped: Company Triggers before it could not run: {why}"),
                        });
                    }
                    self.stopped.push(StoppedRoot {
                        tables,
                        kept: false,
                        cause: format!("Company Triggers could not run: {why}"),
                    });
                }
            }
        }
        if !database_roots.is_empty() {
            session.reset_single_instances();
            for k in database_roots {
                self.run_root(session, k);
            }
        }
        session.set_company(&self.company_name);
    }
}

/// The partner apps' roots `roots[from..to]`, for `install_orders::install_partner_apps`.
pub(crate) struct DependencyInstalls<'r, 'a> {
    pub run: &'r mut RootRun<'a>,
    pub from: usize,
    pub to: usize,
}

impl crate::install_orders::AppInstalls for DependencyInstalls<'_, '_> {
    fn install(&mut self, session: &mut Session, app: u32) {
        // Each install of an app is an install session of its own.
        self.run.install_app = None;
        let roots: Vec<_> = (self.from..self.to)
            .filter(|&k| self.run.lowered.program.objects[self.run.roots[k].0].app == app)
            .collect();
        self.run.run_app(session, &roots, true);
    }
}

/// The session before the install session of a partner dependency app raises the Company Triggers in a company: the
/// committed rows with the isolated storage and the number sequences (`isolation::Checkpoint`), the AutoIncrement
/// counters, the language and the WorkDate. A stop there sets the session back to it (`RootRun::open_stopped_in_partner_session`).
/// `left` is what tells what the set-back did not cover (al-vm `stop_left.rs` `BeforeCode`: the wider stamp, with the
/// manual bindings, the `Random` sequence and the group 1 filters, and the session fields). It is taken after the app's
/// install session began (`RootRun::run_app`).
struct BeforeOpen {
    data: crate::isolation::Checkpoint,
    auto_increment: al_vm::AutoIncrementCounters,
    carried: al_vm::CarriedState,
    left: al_vm::stop_left::BeforeCode,
}

impl BeforeOpen {
    fn take(session: &mut Session) -> BeforeOpen {
        BeforeOpen {
            data: crate::isolation::Checkpoint::take(session),
            auto_increment: session.auto_increment_counters(),
            carried: session.carried_state(),
            left: session.before_code(),
        }
    }

    /// Sets the session back, and to the initial SingleInstance state. Gives whether the `Random` sequence moved, and the
    /// first other state that still differs: the session state of the stamp, then the session fields (`left_by_stop`),
    /// then the group 1 filters.
    fn restore(self, session: &mut Session) -> (bool, Option<String>) {
        self.data.restore_for_runner(session, None);
        session.restore_auto_increment_counters(self.auto_increment);
        session.restore_carried(self.carried);
        session.reset_single_instances();
        let al_vm::stop_left::CodeLeft { change, group1, fields } = session.left_by_stopped_code(self.left);
        let other = change.number_sequences || change.isolated_storage || !change.singles.is_empty();
        let left = (change.session.map(str::to_string))
            .or_else(|| other.then(|| "session state".to_string()))
            .or(fields)
            .or_else(|| (!group1.is_empty()).then(|| "group 1 filters".to_string()));
        (change.random, left)
    }
}
