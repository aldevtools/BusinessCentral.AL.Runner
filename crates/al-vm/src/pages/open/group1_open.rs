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
        if !self.global_group1.has_tables() {
            return Ok(());
        }
        let rec = self.page_rec(st);
        // These opens ask a first `Which` BC does not (`=><` where BC asks `=` or `=>`, al-runner issue 11477). With a set
        // another variable wrote, such an open is not served.
        if self.asks_other_which(st, with_record) && self.opens_on_blank(&rec, with_record)? {
            self.group1_refuse_field_written(&rec)?;
        }
        if self.open_reads_group1_set(st, with_record)? {
            self.group1_view_now(&rec, RowReader::Page)?;
        }
        Ok(())
    }

    /// A List with OnFindRecord, or a Card with it that is handed no record.
    fn asks_other_which(&self, st: &St, with_record: bool) -> bool {
        self.declares(st, "onfindrecord") && (self.is_list(st) || !with_record)
    }

    /// The open hands the page no stored row and its record holds a blank key.
    fn opens_on_blank(&mut self, rec: &Rec, with_record: bool) -> Result<bool, Signal> {
        if with_record && self.stored_row(rec)?.is_some() {
            return Ok(false);
        }
        let table = self.table(rec)?;
        Ok(Self::key_is_blank(rec, &table)?)
    }

    /// The opens measured on BC 28.5 (corpus PR 2583): a List with a repeater or a Card without one that AL code runs, answered
    /// by a page handler and not a lookup:
    /// - on a stored row: a Page variable's `RunModal` after SetRecord, with or without SetTableView, and the statement
    ///   `Page.RunModal(Id, Rec)`;
    /// - on a blank record: a Page variable's `RunModal` after SetTableView or after no call; a List also after SetRecord, with
    ///   the statement `Page.RunModal(Id, Rec)` and with `Page.Run(Id, Rec)`.
    ///
    /// A List with OnFindRecord, and a Card with it that is handed no record, are not among these on a blank record: BC asks
    /// `=` or `=>` first there where this runtime may ask `=><`. [`Self::group1_set_at_open`] refuses such an open where
    /// another variable wrote the set.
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
        Ok(run && !self.asks_other_which(st, with_record) && Self::key_is_blank(&rec, &table)?)
    }
}
