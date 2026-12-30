//! What the install code of the apps leaves that this runtime cannot know (ADR-046): the tables whose install rows a test
//! may not read or reads as an assumption. The runner fills it once (`al-testrun` `install.rs`); the VM reads it on a
//! record read. Entry point: [`InstallFacts`].

use std::sync::Arc;

/// The tables whose install rows a test may not read (ADR-046), found from the static closures of the install routines.
#[derive(Debug, Default, Clone)]
pub struct InstallFacts {
    /// Table object -> why its rows are not known: a table whose rows depend on the order of the install routines of one
    /// app and part (amendment 1, A2 items a to c). (Decision 4c, a shared table that per-company install code writes, is
    /// gone: the default mode models a database with one company, amendment 4.) A read whose answer depends on the rows
    /// is refused outside install code, as for `Engine::unseeded`.
    pub unknown: std::collections::HashMap<usize, String>,
    /// The tables of the apps under test (ADR-046 decision 5): under the opt-in, the only per-company tables answered in
    /// a declared company other than the session company.
    pub under_test_tables: std::collections::HashSet<usize>,
    /// Table object -> why the order of its install rows is not known: tables an app with two or more install routines
    /// in one part writes (A2 item d). A read of `SystemRowVersion`, `SystemCreatedAt` or `SystemModifiedAt` of a row
    /// install code wrote is refused.
    pub row_order: std::collections::HashMap<usize, String>,
    /// Table object -> the assumptions its install rows rely on: the install session of an app under test raises Company
    /// Triggers OnCompanyOpen(Completed) to the subscribers of every installed app (ADR-046 amendment 1, A4 item 4, owner
    /// decision 2026-10-19), an assumption until probe Q3; the install order of ids above the probed range; an install
    /// subscriber written with the bare id (al-testrun `install::assume_by_id_install_tables`). A test that touches the
    /// table outside install code is a flagged pass, through each of them.
    pub assumed: std::collections::HashMap<usize, std::collections::BTreeSet<al_builtins::assumptions::Assumption>>,
    /// Tables of the apps under test refused in a declared company other than the session company (decision 5): see
    /// al-testrun `install::refuse_company_open_elsewhere`.
    pub company_open_elsewhere: std::collections::HashSet<usize>,
    /// App (index in `Program::apps`) -> the assumptions every test of its test codeunits carries: the apps whose
    /// install rests on an assumption (al-testrun `install::assume_implied_install_order`).
    pub assumed_apps: std::collections::HashMap<u32, std::collections::BTreeSet<al_builtins::assumptions::Assumption>>,
    /// What the Company Triggers subscribers of other apps changed in each app's install session, as the install run saw
    /// it (al-testrun `company_open_marks::OtherOpens`); the run's end turns it into `company_triggers_marks`.
    pub opened_by_others: Arc<std::sync::Mutex<OpenedByOthers>>,
    /// The tables the install run followed `install-company-triggers-all-apps` to: set by the end of the install run.
    /// Until then, and where the run could not follow, `assumed` marks it (`InstallFacts::assumed_for`).
    pub company_triggers_marks: std::sync::OnceLock<std::collections::BTreeSet<u32>>,
    /// The routines (object, routine) whose filter group 1 sets corpus:"LT G1S Install Session Tests" measured to end with
    /// their install session: the install codeunits' per-company triggers and the OnAfterLogin subscribers.
    pub pinned_group1_sets: std::collections::HashSet<(usize, usize)>,
}

/// The tables (object indexes) the Company Triggers subscribers of apps other than the installing one changed, per
/// installing app (index in `Program::apps`), in every install session of the run.
#[derive(Debug, Default, Clone)]
pub struct OpenedByOthers {
    pub changed: std::collections::BTreeMap<u32, std::collections::BTreeSet<u32>>,
    /// Installing apps where a subscriber of another app did not run to its end: its writes cannot be followed.
    pub unfollowed: std::collections::BTreeSet<u32>,
}

impl OpenedByOthers {
    /// What the other apps' subscribers changed in the install sessions of `app`; `None` when the run did not see one run
    /// there, or one of them did not run to its end.
    pub fn followed(&self, app: u32) -> Option<&std::collections::BTreeSet<u32>> {
        match self.unfollowed.contains(&app) {
            true => None,
            false => self.changed.get(&app),
        }
    }
}

impl InstallFacts {
    /// The assumptions the install rows of table `object` rely on (`assumed`). `install-company-triggers-all-apps` follows
    /// what the install run saw the subscribers write once it ended (`company_triggers_marks`).
    pub fn assumed_for(&self, object: u32) -> impl Iterator<Item = al_builtins::assumptions::Assumption> + '_ {
        use al_builtins::assumptions::Assumption::InstallCompanyTriggersAllApps as Triggers;
        let followed = self.company_triggers_marks.get();
        let all = self.assumed.get(&(object as usize)).into_iter().flatten().copied();
        let others = all.filter(move |&a| followed.is_none() || a != Triggers);
        let own = followed.is_some_and(|m| m.contains(&object)).then_some(Triggers);
        others.chain(own)
    }
}
