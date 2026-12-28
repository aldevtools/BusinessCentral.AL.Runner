//! `RecordRef.SetTable` of a RecordRef that took a by-value copy whose view is not pinned ([`BY_VALUE_VIEW`]): the record it
//! fills takes the fields and the mark, so its fields read and every method that reads the unknown view refuses, as on the
//! copy itself (assumption `by-value-ref-set-table`, al-runner issue 12371). Entry points:
//! [`Session::by_value_set_table_measured`] (the gate, by `refs.rs` `open_ref_by_value`) and
//! [`Session::by_value_set_table_handed`] (by `rr_set_table_into`).

use super::*;

impl Session {
    /// Whether `RecordRef.SetTable(args)` runs on the RecordRef record `rec` though it holds the mark, each fact by
    /// equality: one argument, a record of the same table that is not temporary and holds no other mark, from a record that
    /// is not temporary, called by a codeunit's code. Every other shape keeps the refusal of [`Session::by_value_ref_runs`].
    pub(crate) fn by_value_set_table_measured(&self, rec: &Rec, args: &[Value]) -> bool {
        let source = rec.borrow();
        let [Value::Record(target)] = args else {
            return false;
        };
        let target = target.borrow();
        source.unpinned_buffer == Some(BY_VALUE_VIEW)
            && !source.temporary
            && !target.temporary
            && target.table == source.table
            && matches!(target.unpinned_buffer, None | Some(BY_VALUE_VIEW))
            && self
                .frames
                .last()
                .is_some_and(|&o| self.engine.program.objects[o].kind == ObjKind::Codeunit)
    }

    /// Puts the mark of `source`, the record of a RecordRef, on `target`, which `SetTable` just filled from it.
    pub(crate) fn by_value_set_table_handed(&self, source: &RecordState, target: &mut RecordState) {
        if source.unpinned_buffer == Some(BY_VALUE_VIEW) {
            assumptions::assume(Assumption::ByValueRefSetTable);
            target.unpinned_buffer = Some(BY_VALUE_VIEW);
            target.by_value_ref_source = Default::default();
        }
    }
}
