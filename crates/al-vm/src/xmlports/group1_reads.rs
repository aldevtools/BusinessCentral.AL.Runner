//! What a pass of an export's table element does with the group 1 set of its table: it reads its rows in the set, which has to stay
//! as it is while the pass runs (`group1_sessions/running_export.rs`), and leaves the record with the group 1 filters it had.

use super::*;
use crate::group1_sessions::group1_signature;

impl Session {
    /// A set of views of the pass's table was written since its rows were read: the caller drops the rows read ahead, and `more`
    /// reads on after the key `rec` holds, one row at a time, in the set as it is now (assumption `group-one-set-every-call`,
    /// cells X_*, XN_*).
    pub(super) fn xp_set_rewritten(
        &mut self,
        inst: &Inst,
        n: &ir::XmlNode,
        rec: &Rec,
        more: &mut Option<Vec<Value>>,
    ) -> Result<bool, Signal> {
        if !self.take_export_reread() {
            return Ok(false);
        }
        if !self.group1_export_reread(rec)? {
            return Ok(false);
        }
        al_builtins::assumptions::assume(al_builtins::assumptions::Assumption::GroupOneSetEveryCall);
        let row = rec.borrow().fields.clone();
        *more = Some(self.xp_row_position(inst, n, &row)?);
        Ok(true)
    }

    /// Runs `pass`, one pass of the table element whose record is `rec`, of any format and also when it ends early or in an error:
    /// afterwards the record holds no filter that only the reads of the pass took from the set.
    pub(super) fn xp_in_pass<T>(
        &mut self,
        rec: &Rec,
        pass: impl FnOnce(&mut Self) -> Result<T, Signal>,
    ) -> Result<T, Signal> {
        let (table, own, own_from_set) = {
            let r = rec.borrow();
            let own: Vec<_> = r.filters.iter().filter(|f| f.group == 1).cloned().collect();
            (r.table, own, r.filters.group1_from_set.clone())
        };
        self.enter_export_pass(table);
        let result = pass(self);
        self.leave_export_pass();
        let mut r = rec.borrow_mut();
        let from_set = r.filters.group1_from_set.take();
        if from_set.is_some_and(|set| *set == *group1_signature(&r)) {
            r.filters.retain(|f| f.group != 1);
            r.filters.extend(own);
            r.filters.group1_from_set = own_from_set;
        }
        result
    }
}
