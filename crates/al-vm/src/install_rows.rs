//! The read of SystemCreatedAt, SystemModifiedAt and SystemRowVersion of a row install code wrote: the refusal while the
//! order of the install routines that write the table is not known, and the answer of SystemCreatedAt under assumption
//! `install-row-created-at`. Entry: `Session::install_row_order`.

use crate::Session;
use al_builtins::value::Value;

impl Session {
    /// The refusal of a read of field `pos` of a row of table `table` (`fields`, the record's values) when that field is
    /// `SystemRowVersion` or `SystemModifiedAt`, the row was written by install code, and the order of the install
    /// routines that write the table is not known (ADR-046 amendment 1, A2 item d; the row version orders rows across
    /// tables: the file header of corpus:"LT BF Install Tests", corpus:"LT BF Install Tests"/InstallOrder_AllInstallRows_InSystemRowVersionOrder).
    /// `SystemCreatedAt` is answered, flagged by `install-row-created-at`: what the tests that read it pin is a time against
    /// the login of the test session and against the rows of another app, not an order of rows of one app.
    pub(crate) fn install_row_order(
        &self,
        table: u32,
        temporary: bool,
        pos: usize,
        fields: &[Value],
    ) -> Option<String> {
        if temporary || self.install_scope {
            return None;
        }
        let facts = self.engine.install_facts.get()?;
        if facts.row_order.is_empty() {
            return None;
        }
        let why = facts.row_order.get(&(table as usize))?;
        let def = self.engine.tables.get(table as usize)?.as_ref()?;
        let field = def.fields.get(pos)?;
        let name = match field.id {
            2_000_000_001 => "SystemCreatedAt",
            2_000_000_003 => "SystemModifiedAt",
            2_000_000_005 => "SystemRowVersion",
            _ => return None,
        };
        let version = def.fields.iter().position(|f| f.id == 2_000_000_005)?;
        match fields.get(version) {
            Some(Value::BigInteger(v)) if *v > self.restored_row_version && *v <= self.install_row_version => {
                if field.id == 2_000_000_001 {
                    // Corpus PR 2395 (merged, not pinned): corpus:"LT BW Subscriber Order Tests"/InstallOrder_ThisApp_FiveSubscribersPerCompanyAndPerDatabase,
                    // corpus:"LT IC Install CCT Tests"/XAppAInstall_CanCreateTask_InInstallTriggers.
                    al_builtins::assumptions::assume(al_builtins::assumptions::Assumption::InstallRowCreatedAt);
                    if let Some(Value::DateTime(v)) = fields.get(pos) {
                        let seen = &self.events.event_stats.install_row_time_seen;
                        seen.set(seen.get().max(crate::hostvalues::unix_millis_of_datetime(*v)));
                    }
                    return None;
                }
                Some(format!(
                    "{name} of a row of {} that install code wrote: {why}",
                    def.name
                ))
            }
            _ => None,
        }
    }
}
