//! The setup ask of a permanent table's first Insert in the test session, as open corpus PR 1869 measured it (al-runner
//! issue 9977; tests/al-language-login-a to -f with tests/al-language-login-session/LoginSession.al, the same values on
//! BC 27.5, 28.5 and 29.0). Two cells, each through its own assumption entry until the probe is pinned:
//! - An Insert that runs while the subscribers of `Global Triggers` `GetDatabaseTableTriggerSetup` answer for another
//!   table, in an ask raised while the test session opens the company (`Session::opening_company`), asks nothing for
//!   its own table (LoginA.al:393, read by LoginSession.al:412 and :446): entry
//!   `setup-ask-insert-inside-ask`. A later write of the table asks nothing either, as on main, where the nested ask
//!   had noted the table as asked (the probe writes the table only inside asks).
//! - The `Error` statement of a `GetDatabaseTableTriggerSetup` subscriber (code `Dialog`) in the ask of the first Insert,
//!   which an `asserterror` of the Insert's own procedure traps, is the Insert's error; a later plain Insert of the
//!   table in the same call of that procedure then asks nothing and raises nothing (LoginF.al:84, read by LoginSession.al:1628-1632): entry
//!   `setup-ask-failed-stays-asked`. Only that later Insert reads the failed ask (`EventState::failed_asks`); a
//!   Modify, Delete or Rename, and every other reader, see the table as not asked and ask again, as on main.
//!
//! Both need every measured fact: the test session (the host's session, not an install session), a company open, a
//! Record statement `Insert()` of AL code (return value not used) with RunTrigger false, not through a RecordRef (every Insert of the probe), of
//! a row of a permanent table of a partner app (publisher known and not Microsoft; the probe's apps are published apps
//! the test app depends on, which the corpus run compiles from source), the table's setup not asked yet in the session,
//! and no subscriber of `GetGlobalTableTriggerMask`, `OnDatabaseInsert`, `OnDatabaseModify`, `OnDatabaseDelete` or
//! `OnDatabaseRename` in the program (the probe has none, so it cannot tell "every event off" from the flags an
//! earlier subscriber set). Any other shape asks as before (`Session::global_setup`). Entry point:
//! `Session::insert_setup`.

use crate::Session;
use crate::globaltriggers::GlobalSetup;
use al_builtins::assumptions::{Assumption, assume};
use al_builtins::native::Signal;
use al_data::TableDef;

/// The `Global Triggers` events no app of the probe subscribes to (see the module header).
const UNSUBSCRIBED: [&str; 5] = [
    "getglobaltabletriggermask",
    "ondatabaseinsert",
    "ondatabasemodify",
    "ondatabasedelete",
    "ondatabaserename",
];

/// The call of an Insert whose setup ask failed (`Session::ask_frame`): only a later Insert in the same call reads it.
pub(crate) type AskFrame = (usize, u64);

/// The error code of an AL `Error` statement, as the probe reads it (LoginSession.al:1629).
const DIALOG: &str = "Dialog";

impl Session {
    /// The setup of table `t` for the Insert of a permanent row (`globaltriggers::global_trigger_of`; `plain`: a Record
    /// statement `Insert()` of AL code (its return value not used, read before any subscriber runs) with RunTrigger false; not through a RecordRef is read here): the two measured cells of the module header, else [`Session::global_setup`].
    pub(crate) fn insert_setup(&mut self, t: &TableDef, plain: bool) -> Result<GlobalSetup, Signal> {
        let table = t.object as usize;
        // In an ask of the login the cells below do not decide: `Session::global_setup` answers.
        if self.in_login_ask() || !(plain && !self.through_recordref && self.measured_ask_shape(table)) {
            return self.global_setup(t);
        }
        // The probe's nested Inserts run in asks raised while the test session opens the company (LoginA.al:393, :473,
        // :553: each holder acts on the first ask of its phase around A's OnAfterLogin).
        if self.events.db_setup_ask.is_some() && self.opening_company {
            assume(Assumption::SetupAskInsertInsideAsk);
            // Noted as asked with no event on, as main's nested ask noted it: no subscriber can turn one on here.
            self.events.global_setups.insert(table, GlobalSetup::default());
            return Ok(GlobalSetup::default());
        }
        // The probe's later Insert runs in the procedure of the failed one (LoginSession.al:1628-1631).
        let frame = self.ask_frame();
        if let Some((uses, at)) = self.events.failed_asks.get(&table)
            && *at == frame
        {
            assume(Assumption::SetupAskFailedStaysAsked);
            return Ok(GlobalSetup {
                uses: uses.clone(),
                ..GlobalSetup::default()
            });
        }
        let trapped_here = self.tx.assert_frames.last() == Some(&self.call_stack.len());
        let (asked, uses) = self.marked_uses_in(|s| s.global_setup(t));
        // With no mask subscriber (`measured_ask_shape`), the one AL raise of the ask is `GetDatabaseTableTriggerSetup`.
        if let Err(Signal::Error(e)) = &asked
            && e.code == DIALOG
            && trapped_here
        {
            self.events.failed_asks.insert(table, (uses, frame));
        }
        asked
    }

    /// The call the Insert runs in: its depth and its serial (`CallFrame::serial`), which tells two calls apart.
    fn ask_frame(&self) -> AskFrame {
        (self.call_stack.len(), self.call_stack.last().map_or(0, |f| f.serial))
    }

    /// Every fact the cells share: the host's session (no install session id), a company open, a partner app's table,
    /// its setup not asked yet, no subscriber of the events in [`UNSUBSCRIBED`].
    fn measured_ask_shape(&self, table: usize) -> bool {
        // The cheap facts first: most Inserts are of a table already asked.
        let program = &self.engine.program;
        let partner = || {
            let app = program.objects.get(table).map(|o| o.app as usize);
            app.and_then(|a| program.apps.get(a))
                .is_some_and(|a| !al_ir::is_microsoft_publisher(&a.publisher))
        };
        let events = &self.engine.events;
        let unsubscribed = || UNSUBSCRIBED.iter().all(|e| !events.is_subscribed(events.global_key, e));
        !self.events.global_setups.contains_key(&table)
            && self.session_id_override.is_none()
            && !self.cx.company.is_empty()
            && partner()
            && unsubscribed()
    }
}
