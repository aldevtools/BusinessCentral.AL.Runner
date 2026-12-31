//! The error of a `Modify` or `Rename` statement of AL code on a record whose SystemId is not the one of the row its buffer holds: "You cannot
//! change the value of the SystemId field.". A rule of the buffer alone: no running operation, place of the statement or key is
//! a fact of it. An `Insert` meets it most often, because it gives Rec a new SystemId before its triggers run.

use super::Rec;
use crate::Session;
use crate::version_entry::{held_row, row_version, system_id_of};
use al_builtins::assumptions::{Assumption, assume};
use al_builtins::native::{AlError, Signal};
use al_data::TableDef;

/// The error code of [`Session::changed_system_id`].
pub(super) const CHANGED_SYSTEM_ID_CODE: &str = "19@1438";

/// The row a record variable holds ([`RecordState::row_id`]) while an `Insert` of it runs, for the end of that Insert on
/// every way out of it. An Insert that stores its row makes the variable hold that one. One that stores none (a queued or
/// raised duplicate, an error of a trigger, a value the column cannot hold) leaves its new SystemId in the variable beside the
/// old row, and ends the hold: no later write raises the SystemId error for it. Pinned for the queued duplicate
/// (errors/error-texts/ErTRollback.al:175-190); the other ways keep main's answer. After a guarded duplicate BC still holds
/// the row (corpus PR 2555 `SidHeld_FailIns`), which is not served yet (al-runner issue 11304).
///
/// A temporary record that still has the version and the SystemId of the row it holds keeps the hold: its Insert stores that same
/// row, and a database variable that takes it holds the database's row
/// (corpus-pr3114:"Write Collation Routes"/ModifyAfterATemporaryVariable).
///
/// [`RecordState::row_id`]: al_builtins::value::RecordState::row_id
pub(super) struct HeldBeforeInsert<'a> {
    t: &'a TableDef,
    rec: &'a Rec,
    row: Option<(i64, [u8; 16])>,
}

impl<'a> HeldBeforeInsert<'a> {
    pub(super) fn of(t: &'a TableDef, rec: &'a Rec) -> Self {
        let row = rec.borrow().row_id;
        Self { t, rec, row }
    }
}

impl Drop for HeldBeforeInsert<'_> {
    fn drop(&mut self) {
        let mut r = self.rec.borrow_mut();
        let same_row = r.temporary && held_row(self.t, &r.fields) == self.row;
        if r.row_id == self.row && !same_row {
            r.row_id = None;
        }
    }
}

impl Session {
    /// Whether `rec` (table `t`) is in the state [`Session::changed_system_id`] raises for. Read before the triggers too: the
    /// stale-row check, which runs before them, then waits until after them (corpus PR 2555 `SidMatrix_GetMoveSid_*`,
    /// `SidMatrix_GetMoveHis_*`: the triggers run, then the SystemId error comes and not the stale-row one).
    pub(super) fn holds_other_system_id(t: &TableDef, rec: &Rec) -> bool {
        let r = rec.borrow();
        let id = system_id_of(t, &r.fields).filter(|_| !r.temporary);
        let version = row_version(t, &r.fields);
        id.is_some_and(|id| {
            r.row_id
                .is_some_and(|(v, held)| (version == 0 || v == version) && held != id)
        })
    }

    /// Before the write of a `Modify`, `Modify(true)` or `Rename` statement of AL code on `rec` (table `t`), on a Record
    /// variable or a RecordRef (`ModifyCaller::is_al_statement`, `TxState::rename_from_al`; a row a page saves or renames keeps
    /// the answer without this check, al-runner issue 11381), after its events and triggers, also with the result used: raises the SystemId error, code `19@1438`, while `rec`
    /// - is not temporary (XRecRecMethodsSTests.al:768-793, the header there),
    /// - holds the version of a stored row ([`RecordState::row_id`]; not another row's, which its version field then shows;
    ///   `Init` empties that field and keeps the row), whatever put it there (corpus PR 2555, not yet pinned,
    ///   `SidSources_*`, `SidHeld_*`, `SidTriggerActs_*`), and
    /// - has a SystemId that is neither the null Guid nor that row's (XRecRecMethodsSTests.al:43-66 and :768-793
    ///   `S_Ins_E1I_Modify`, `S_Ins_E1I_ModifyTrue`; corpus PR 2555 `SidActs_*`).
    ///
    /// Not facts, each measured with every other one (corpus PR 2555 `SidMatrix_*`): whether an `Insert` of `rec` runs and
    /// where the statement stands (a trigger, a subscriber, a called procedure, no Insert at all); whether the key `rec` has
    /// names a stored row; whether the target key of a `Rename` is free, taken or the same. The error comes before the ones of a
    /// row that is not there, a taken key and a stale row, and names the key `rec` has now, for a `Rename` the new one. A
    /// `Delete` never raises it.
    ///
    /// [`RecordState::row_id`]: al_builtins::value::RecordState::row_id
    pub(super) fn changed_system_id(&self, t: &TableDef, rec: &Rec, of_al: bool) -> Result<(), Signal> {
        if !of_al || !Self::holds_other_system_id(t, rec) {
            return Ok(());
        }
        let fields = rec.borrow().fields.clone();
        assume(Assumption::XrecCopyAtCall);
        let br = super::BR;
        Err(Signal::Error(Box::new(AlError {
            message: format!(
                "You cannot change the value of the SystemId field.{br}{br}Table: {}{br}{br}Identification fields and values:{br}{}",
                self.caption(t),
                self.identification(t, &fields)?
            ),
            code: CHANGED_SYSTEM_ID_CODE.into(),
            call_stack: String::new(),
            ..Default::default()
        })))
    }
}
