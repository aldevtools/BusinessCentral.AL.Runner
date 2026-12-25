//! A list or card handed a record whose OnOpenPage then moves Rec (al-runner issues 6924 and 11561).

use super::*;
use al_builtins::assumptions::{Assumption, assume};

impl Session {
    /// The primary key Rec holds before OnOpenPage runs (a page with a source table).
    pub(super) fn rec_key_before_open(&mut self, st: &St) -> Result<Option<Vec<Value>>, Signal> {
        if !self.has_source(st) {
            return Ok(None);
        }
        Ok(Some(self.row_key(&self.page_rec(st))?))
    }

    /// After OnOpenPage of a page: whether OnOpenPage left Rec on a primary key other than the one it was handed.
    pub(super) fn note_handed_rec_moved(&mut self, st: &St, before: Option<Vec<Value>>) -> Result<(), Signal> {
        let moved = match before {
            Some(before) if !Self::same_key(&before, &self.row_key(&self.page_rec(st))?) => Some(before),
            _ => None,
        };
        st.borrow_mut().handed_rec_moved_by_onopenpage = moved;
        Ok(())
    }

    /// A list run with Page.Run(Id, Rec), whose OnOpenPage moved Rec (Get, directly or through a table procedure that hands Rec to a
    /// codeunit), opens on the row OnOpenPage left Rec on, as a list opened without a record does (`rec_moved_by_onopenpage`),
    /// and on the nearest row of the view when that row is outside the view (corpus
    /// corpus:"LT OG Get Chain Tests"/Og_List_PageRun_Mode1 `open log F:;O:C;R:C;R:D;R:C;R:B;R:A;R:C;R:C;C:C;`,
    /// Og_List_PageRunNoBD_Mode1 No. B..D, Og_List_PageRunNoAB_Mode1 `B` for C outside A..B, Og_List_PageRunNameNotBravo_Mode1 `D`
    /// for C outside Name <> bravo, the same with Mode2 and for the extended and the sorted list). Not
    /// run modally, not in lookup mode, without OnNextRecord, over a database table; anything else keeps the open it had.
    pub(super) fn handed_rec_list_opens_on_moved_row(&mut self, st: &St) -> Result<bool, Signal> {
        let rec = self.page_rec(st);
        let shape = {
            let s = st.borrow();
            s.handed_rec_moved_by_onopenpage.is_some() && !s.modal && !s.lookup && s.host.is_none()
        };
        if !shape || !self.is_list(st) || self.declares(st, "onnextrecord") || rec.borrow().temporary {
            return Ok(false);
        }
        if self.stored_row(&rec)?.is_none() {
            return Ok(false);
        }
        // In a key other than the primary key (the sorted list, `SourceTableView = sorting(Name) order(descending)`) the row of
        // Rec's primary key is read first, as for a list opened without a record (Og_ViewList_PageRun_Mode1
        // `F:;O:C;R:C;R:C;R:D;R:C;R:B;R:A;R:C;R:C;R:C;C:C;`).
        self.read_rec_in_its_key(st)?;
        Ok(true)
    }

    /// A card handed a record (SetRecord, Page.Run or Page.RunModal) whose OnOpenPage moved Rec opens on the handed record's
    /// row: Rec goes back to its key, and the open then reads that row. Run modally over any source, or with Page.Run over a
    /// stored one (cells {S,ST,TT}_g{1,2}_* and _static*, corpus PR 2701). Page.Run over a temporary source stays on
    /// OnOpenPage's row, as does a key no row of the source has (cells *_g9_*). A filtered Rec, another key, lookup mode, a
    /// part, a trapped page, an action's run and the find and next triggers are not measured and keep the open they had.
    pub(super) fn restore_card_to_handed_row(&mut self, st: &St) -> Result<(), Signal> {
        let rec = self.page_rec(st);
        let handed = {
            let s = st.borrow();
            let run = s.host.is_none() && !s.lookup && !s.caught_by_trap;
            s.handed_rec_moved_by_onopenpage
                .clone()
                .filter(|_| run && (s.modal || !rec.borrow().temporary))
        };
        let Some(handed) = handed else {
            return Ok(());
        };
        let card = matches!(
            self.engine.object_facts[st.borrow().object as usize].page_type,
            Some(al_ir::PageType::Card)
        );
        let unfiltered = {
            let r = rec.borrow();
            r.filters.is_empty() && r.key == 0
        };
        if !card
            || !unfiltered
            || self.pages.lenient_bind
            || self.declares(st, "onfindrecord")
            || self.declares(st, "onnextrecord")
        {
            return Ok(());
        }
        let probe = Rc::new(RefCell::new(rec.borrow().clone()));
        let table = self.table(&rec)?;
        for (&field, value) in table.keys[0].iter().zip(handed) {
            probe.borrow_mut().fields[field] = value;
        }
        if self.stored_row(&probe)?.is_some() {
            assume(Assumption::CardOpensOnHandedRecord);
            rec.borrow_mut().fields = probe.borrow().fields.clone();
        }
        Ok(())
    }
}
