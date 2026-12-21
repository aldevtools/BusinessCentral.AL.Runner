//! The read of SystemCreatedAt, SystemModifiedAt and SystemRowVersion of a row install code wrote: the refusal while the
//! order of the install routines that write the table is not known, and the mark of a read of SystemCreatedAt of a row of a
//! table of one routine (assumption `install-row-created-at`). Entry: `Session::install_row_order`.

use crate::Session;
use al_builtins::value::Value;

impl Session {
    /// The refusal of a read of field `pos` of a row of table `table` (`fields`, the record's values) when that field is
    /// `SystemRowVersion` or `SystemModifiedAt`, the row was written by install code, and the order of the install
    /// routines that write the table is not known (ADR-046 amendment 1, A2 item d; the row version orders rows across
    /// tables: the file header of corpus:"LT BF Install Tests", corpus:"LT BF Install Tests"/InstallOrder_AllInstallRows_InSystemRowVersionOrder).
    /// `SystemCreatedAt` of a row of a table of one routine is answered as on main and noted for the flag
    /// (`EventStats::note_login_compare`); the order of two rows of one app is not measured, so a table of two routines refuses.
    pub(crate) fn install_row_order(
        &self,
        table: u32,
        temporary: bool,
        pos: usize,
        fields: &[Value],
    ) -> Option<String> {
        if temporary || self.install_scope || self.install_row_version <= self.restored_row_version {
            return None;
        }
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
                let order = self
                    .engine
                    .install_facts
                    .get()
                    .and_then(|f| f.row_order.get(&(table as usize)));
                if field.id == 2_000_000_001 && order.is_none() {
                    self.events.event_stats.note_login_compare(false);
                    return None;
                }
                let why = order?;
                Some(format!(
                    "{name} of a row of {} that install code wrote: {why}",
                    def.name
                ))
            }
            _ => None,
        }
    }
}
