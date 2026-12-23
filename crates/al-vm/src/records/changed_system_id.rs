//! The error of a `Modify` or `Rename` of a record whose SystemId is not the one of the row its buffer holds: "You cannot
//! change the value of the SystemId field.". A rule of the buffer alone: no running operation, place of the statement or key is
//! a fact of it. An `Insert` meets it most often, because it gives Rec a new SystemId before its triggers run.

use super::Rec;
use crate::Session;
use crate::version_entry::{row_version, system_id_of};
use al_builtins::assumptions::{Assumption, assume};
use al_builtins::native::{AlError, Signal};
use al_data::TableDef;

impl Session {
    /// The code of the error [`Session::changed_system_id`] raises.
    pub(crate) const SYSTEM_ID_ERROR: &str = "19@1438";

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

    /// Before the write of a `Modify`, `Modify(true)` or `Rename` of `rec` (table `t`), after its events and triggers, also
    /// with the result used: raises the SystemId error, code `19@1438`, while `rec`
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
    pub(super) fn changed_system_id(&self, t: &TableDef, rec: &Rec) -> Result<(), Signal> {
        if !Self::holds_other_system_id(t, rec) {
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
            code: Self::SYSTEM_ID_ERROR.into(),
            call_stack: String::new(),
            ..Default::default()
        })))
    }
}
