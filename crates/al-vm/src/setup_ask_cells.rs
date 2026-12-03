//! The setup ask of a permanent table's first Insert in the test session, as open corpus PR 1869 measured it (al-runner
//! issue 9977; tests/al-language-login-a to -f with tests/al-language-login-session/LoginSession.al, the same values on
//! BC 27.5, 28.5 and 29.0). Two cells, each through its own assumption entry until the probe is pinned:
//! - An Insert that runs while the subscribers of `Global Triggers` `GetDatabaseTableTriggerSetup` answer for another
//!   table asks nothing for its own table (LoginA.al:393, read by LoginSession.al:412 and :446): entry
//!   `setup-ask-insert-inside-ask`. The table is not noted as asked: a later write outside an ask asks as before.
//! - A subscriber's AL error in the ask of the first Insert is the Insert's error, and the table then counts as asked with
//!   no database event on (LoginF.al:84, read by LoginSession.al:1628-1632): entry `setup-ask-failed-stays-asked`.
//!
//! Both need every measured fact: the test session (the host's session, not an install session), a company open, the
//! Insert of a row of a permanent table of a partner app (publisher known and not Microsoft; the probe's apps are
//! published apps the test app depends on, which the corpus run compiles from source), the table's
//! setup not asked yet in the session. Any other shape asks as before (`Session::global_setup`). Entry point:
//! `Session::insert_setup`.

use crate::Session;
use crate::globaltriggers::GlobalSetup;
use al_builtins::assumptions::{Assumption, assume};
use al_builtins::native::Signal;
use al_data::TableDef;

impl Session {
    /// The setup of table `t` for the Insert of a permanent row (`globaltriggers::global_trigger`): the two measured
    /// cells of the module header, else [`Session::global_setup`].
    pub(crate) fn insert_setup(&mut self, t: &TableDef) -> Result<GlobalSetup, Signal> {
        let table = t.object as usize;
        if !self.measured_ask_shape(table) {
            return self.global_setup(t);
        }
        if self.events.db_setup_table.is_some() {
            assume(Assumption::SetupAskInsertInsideAsk);
            return Ok(GlobalSetup::default());
        }
        let asked = self.global_setup(t);
        if let Err(Signal::Error(_)) = &asked {
            assume(Assumption::SetupAskFailedStaysAsked);
            self.events.global_setups.insert(table, GlobalSetup::default());
        }
        asked
    }

    /// Every fact the cells share: the host's session (no install session id), a company open, a partner app's table,
    /// its setup not asked yet.
    fn measured_ask_shape(&self, table: usize) -> bool {
        // The cheap facts first: most Inserts are of a table already asked.
        let program = &self.engine.program;
        let partner = || {
            let app = program.objects.get(table).map(|o| o.app as usize);
            app.and_then(|a| program.apps.get(a))
                .is_some_and(|a| !crate::is_microsoft_publisher(&a.publisher))
        };
        !self.events.global_setups.contains_key(&table)
            && self.session_id_override.is_none()
            && !self.cx.company.is_empty()
            && partner()
    }
}
