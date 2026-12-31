//! The copy of a [`RecordState`] (ADR-088, step 2). Entry point: [`RecordState::transfer`].
//!
//! `RecordState` has no `Clone`, so a copy that names no [`Transfer`] does not compile.

use super::RecordState;
use crate::marks::Transfer;

/// A record state is copied only by [`RecordState::transfer`]. A `Clone` would be a copy that names no transfer:
///
/// ```compile_fail,E0277
/// fn copied<T: Clone>() {}
/// copied::<al_builtins::value::RecordState>();
/// ```
impl RecordState {
    /// [`Transfer::WorkingCopy`]: a copy the runtime makes for its own work, which AL code does not hold.
    #[must_use]
    pub fn working_copy(&self) -> RecordState {
        self.transfer(Transfer::WorkingCopy)
    }

    /// The state `transfer` makes from this one. Every field follows its type's `Clone`; the marks follow
    /// [`crate::marks::on_transfer`].
    #[must_use]
    pub fn transfer(&self, transfer: Transfer) -> RecordState {
        RecordState {
            table: self.table,
            temporary: self.temporary,
            temp_id: self.temp_id.clone(),
            company: self.company.clone(),
            change_company_called: self.change_company_called,
            moved_to_session_company: self.moved_to_session_company,
            crm: self.crm,
            crm_opened: self.crm_opened.clone(),
            fields: self.fields.clone(),
            filters: self.filters.clone(),
            filter_generation: self.filter_generation,
            decimal_cut_filters: self.decimal_cut_filters.clone(),
            filter_group: self.filter_group,
            marks: self.marks.clone(),
            marked_only: self.marked_only,
            read_isolation: self.read_isolation,
            security_filtering: self.security_filtering,
            declared_security_filtering: self.declared_security_filtering,
            declared_security_filtering_unpinned: self.declared_security_filtering_unpinned,
            security_filtering_unpinned: self.security_filtering_unpinned,
            security_filtering_array: self.security_filtering_array,
            key: self.key,
            adhoc: self.adhoc.clone(),
            ascending: self.ascending,
            field_descending: self.field_descending,
            position: self.position.clone(),
            auto_calc: self.auto_calc.clone(),
            load: self.load.clone(),
            touched: self.touched,
            assigned: self.assigned,
            inserted: self.inserted,
            holds_own_insert: self.holds_own_insert,
            row_id: self.row_id,
            free_read: self.free_read,
            fields_from_other: self.fields_from_other,
            copied_in: self.copied_in,
            array_element: self.array_element,
            dirty_base: self.dirty_base.clone(),
            is_dirty_base: self.is_dirty_base.clone(),
            last_modify: self.last_modify.clone(),
            failed_insert: self.failed_insert.clone(),
            row_origin: self.row_origin,
            version_entry: self.version_entry.clone(),
            own_read: self.own_read.clone(),
            rolled_read: self.rolled_read.clone(),
            probed_source: self.probed_source.clone(),
            by_value_ref_source: self.by_value_ref_source.clone(),
            globals: self.globals.clone(),
            unpinned_buffer: self.unpinned_buffer,
            get_table_lookup_key: self.get_table_lookup_key,
            key_walk: self.key_walk.clone(),
            uncreated_import: self.uncreated_import.clone(),
            view_assumptions: self.view_assumptions.clone(),
            buffer_assumption: self.buffer_assumption.clone(),
            innermost_xrec_assumed: self.innermost_xrec_assumed,
            failed_insert_id: self.failed_insert_id,
            auto_calc_dropped: self.auto_calc_dropped,
            flow_key_read: self.flow_key_read.clone(),
            run_page_link: self.run_page_link.clone(),
            page_view: self.page_view.clone(),
            methods: self.methods,
            codeunit_read: self.codeunit_read.clone(),
            row_source: self.row_source,
            request_page_source: self.request_page_source,
            value_marks: self.value_marks.transfer(transfer),
        }
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    use crate::describe::tests::record;
    use crate::marks::Mark;
    use crate::value::Value;

    /// A buffer copied into another record follows the transfer table, as a new copy of the state does.
    #[test]
    fn a_buffer_copy_follows_the_transfer_table() {
        let (Value::Record(src), Value::Record(dst)) = (record(1, false), record(1, false)) else {
            unreachable!("record values")
        };
        src.borrow_mut().value_marks.set(Mark::TestLost);
        for copy in [RecordState::copy_buffer, RecordState::copy_buffer_marks] {
            copy(&dst, &src, Transfer::Assign);
            assert!(!dst.borrow().value_marks.is_empty());
            copy(&dst, &src, Transfer::PageSetRecord);
            assert!(dst.borrow().value_marks.is_empty());
        }
    }
}
