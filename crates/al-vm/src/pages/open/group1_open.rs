//! Which page opens read their first row with the filter group 1 set another variable changed (al-runner issue 10646).
//! The set itself and the filter forms belong to `group1_sessions.rs` (`Session::group1_view_now`).

use super::*;
use crate::group1_sessions::RowReader;
use crate::pages::state::ModalRun;
use al_ir::PageType;

impl Session {
    /// The page takes the set of its table as it stands when the first row is read, on the opens measured on BC. Every other
    /// open reads with the filters its record holds.
    pub(super) fn group1_set_at_open(&mut self, st: &St, with_record: bool) -> Result<(), Signal> {
        if self.global_group1.has_tables() && self.open_reads_group1_set(st, with_record)? {
            let rec = self.page_rec(st);
            self.group1_view_now(&rec, RowReader::Page)?;
        }
        Ok(())
    }

    /// The opens measured on BC 28.5 (corpus PR 2583): a List with a repeater or a Card without one that AL code runs, answered
    /// by a page handler and not a lookup:
    /// - on a stored row: a Page variable's `RunModal` after SetRecord, with or without SetTableView, and the statement
    ///   `Page.RunModal(Id, Rec)`;
    /// - on a blank record: a Page variable's `RunModal` after SetTableView or after no call; a List also after SetRecord, with
    ///   the statement `Page.RunModal(Id, Rec)` and with `Page.Run(Id, Rec)`.
    ///
    /// With OnFindRecord a Page variable without a record, and a List after SetTableView alone, ask `=` or `=>` first on BC
    /// where this runtime asks `=><`; those opens stay as they were, as does a List with OnFindRecord on a blank record.
    fn open_reads_group1_set(&mut self, st: &St, with_record: bool) -> Result<bool, Signal> {
        let list = self.is_list(st);
        let measured_page = match self.page_type(st) {
            Some(PageType::List) => list,
            Some(PageType::Card) => !list,
            _ => false,
        };
        let (plain, variable, statement, page_run, view) = {
            let s = st.borrow();
            (
                s.host.is_none() && !s.lookup && s.lookup_kind == LookupKind::None && !s.run_on_held_row,
                s.modal && !s.caught_by_trap && s.modal_run == ModalRun::Variable,
                s.static_run_modal_with_record() && s.statement_run,
                s.handled_static_run_with_record(),
                s.set_view,
            )
        };
        if !measured_page || !plain || !(variable || statement || page_run) {
            return Ok(false);
        }
        let rec = self.page_rec(st);
        if with_record && self.stored_row(&rec)?.is_some() {
            return Ok(variable || statement);
        }
        let table = self.table(&rec)?;
        let run = list || (variable && view == with_record);
        let finds_itself = self.declares(st, "onfindrecord") && (list || !with_record);
        Ok(run && !finds_itself && Self::key_is_blank(&rec, &table)?)
    }
}
