//! TestPage `OpenNew()` of a top-level List, Card, Document or ListPlus host whose part controls are the measured kinds
//! (`host_moves_quiet_parts.rs` `measured_part_controls`; al-runner issue 10448, from 10394). Probe testpage/parts/
//! FirstStayParts.al (corpus pull request 2005, merged, not pinned yet) FSP_Card_NewLastStays, FSP_Doc_NewLastStays, FSP_ListPlus_NewLastStays
//! (cells 39-41) and FSP_List_NewDirtyFirst (cell 51), through the assumption `host-move-unlinked-parts-keep`. Every other
//! shape opens as main did. Entry points: `linked_list_part_of_new_host` (from `open/landing.rs`), `open_new_answer` (from
//! `first_last_stays.rs` `stay_answer_or_move`, before the call), `open_new_store_reads_linked_only` (from `draft.rs`, as the new
//! row is stored).

use super::pinned_shape::TestCall;
use super::*;
use al_builtins::assumptions::{Assumption, assume};
use al_builtins::page_op::PageMethod;
use al_ir::PageType;

/// BC's answer to a First or Last on a measured host the test opened with OpenNew (`open_new_answer`).
#[derive(Clone, Copy, PartialEq, Debug)]
pub(super) enum OpenNewAnswer {
    /// No: the host keeps its new row and nothing runs.
    No,
    /// Yes, and nothing runs.
    Yes,
    /// The host's own move runs, and no part reads.
    HostMoves,
}

impl Session {
    /// Whether `st` is a ListPart linked by field terms whose host page is the cells' (`measured_part_controls`), top-level and
    /// opened by the test's OpenNew, standing on the new row it started and nobody stored yet: BC runs the part's
    /// OnAfterGetCurrRecord once on its blank row, after the host's (FSP_Card_NewLastStays, FSP_Doc_NewLastStays,
    /// FSP_ListPlus_NewLastStays `open log` `H.AGCR0;L.AGCR0;...`, FSP_List_NewDirtyFirst `H.AGCR0;S.AGCR;S.Sub;L.AGCR0;...`).
    pub(super) fn linked_list_part_of_new_host(&self, st: &St) -> bool {
        let Some((host, control)) = st
            .borrow()
            .host
            .as_ref()
            .and_then(|(h, c)| h.upgrade().map(|h| (h, *c)))
        else {
            return false;
        };
        let new_row = new_row_unstored(&host.borrow());
        let linked = super::host_moves_quiet_parts::link_kind(
            page_of(&self.engine(), &host).controls[control].part_link.as_ref(),
        ) == super::host_moves_quiet_parts::LinkKind::Fields;
        // At the open only: the test has made no call on the host yet (a later re-landing, after a SetValue on a link field,
        // is not measured).
        let at_open = matches!(super::pinned_shape::test_moves(&host.borrow()).as_deref(), Some([]));
        let measured = new_row && linked && at_open && self.has_repeater(st) && self.open_new_host(&host);
        if measured {
            assume(Assumption::HostMoveUnlinkedPartsKeep);
        }
        measured
    }

    /// BC's answer to the test's First or Last `name` on a host the test opened with OpenNew whose new row was not left
    /// (`OpenNewAnswer`), or `None` for any other call or shape (main's way).
    pub(super) fn open_new_answer(&mut self, st: &St, name: PageMethod) -> Result<Option<OpenNewAnswer>, Signal> {
        // Every cell only reads the parts (FSP_*_NewLastStays, FSP_List_NewDirtyFirst).
        if !matches!(name, PageMethod::First | PageMethod::Last) || !self.open_new_host(st) || !self.parts_only_read(st)
        {
            return Ok(None);
        }
        use PageMethod::{First, Last};
        use TestCall::{Page, Write};
        let calls = super::pinned_shape::test_calls_but_reads(&st.borrow());
        let page_type = self.engine.object_facts[st.borrow().object as usize].page_type.clone();
        let list_plus = page_type == Some(PageType::ListPlus);
        let card = matches!(page_type, Some(PageType::Card | PageType::Document));
        let list = page_type == Some(PageType::List);
        let (new_row, stored_by_part, dirty) = {
            let s = st.borrow();
            (
                new_row_unstored(&s),
                s.host_stored_blank_key && s.draft_from_open,
                s.dirty,
            )
        };
        // The row states the cells have: the first Last on the new row nobody stored; on the Card and Document host the later
        // calls after the read of a part field stored it (`new_host_on_part_access`), on the ListPlus host still on the new row.
        let later = (card && stored_by_part) || (list_plus && new_row);
        let answer = match calls.as_deref() {
            // FSP_Card_NewLastStays, FSP_Doc_NewLastStays, FSP_ListPlus_NewLastStays `last ok` No, `last log` empty, `last row` 0
            // and `last2` the same: the host keeps its new row.
            Some([Page(Last)]) if (card || list_plus) && !dirty && new_row => OpenNewAnswer::No,
            Some([Page(Last), Page(Last)]) if !dirty && later => OpenNewAnswer::No,
            // `first ok` Yes, `first log` `H.AGR0;H.AGCR0;`, `first linked` empty, `rows` 4: the new row is stored (on the
            // ListPlus host by the First), the host reads it as the first row and no part reads.
            Some([Page(Last), Page(Last), Page(First)])
                if !dirty && later && self.gate_read(|s| s.new_row_sorts_first(st))? =>
            {
                if new_row {
                    self.store_new_row(st)?;
                }
                OpenNewAnswer::HostMoves
            }
            // FSP_List_NewDirtyFirst `first ok` Yes, `first log` empty, `first row` 0, `first code` NEW, `rows` 4: the First
            // stores the changed new row, which sorts first, and nothing runs; `first2` the same.
            Some([Write(c), Page(First)])
                if list
                    && dirty
                    && st.borrow().draft_from_open
                    && self.plain_write(st, *c)?
                    && self.gate_read(|s| s.new_row_sorts_first(st))? =>
            {
                self.store_new_row(st)?;
                OpenNewAnswer::Yes
            }
            Some([Write(c), Page(First), Page(First)])
                if list
                    && !dirty
                    && st.borrow().draft_from_open
                    && self.plain_write(st, *c)?
                    && self.gate_read(|s| s.page_row_stored(st))?
                    && self.gate_read(|s| s.new_row_sorts_first(st))? =>
            {
                OpenNewAnswer::Yes
            }
            _ => return Ok(None),
        };
        assume(Assumption::HostMoveUnlinkedPartsKeep);
        Ok(Some(answer))
    }

    /// The control at `control` of `st` is bound to a field outside the primary key and has no trigger, and the write and the
    /// insert of the row run no table code (FSP_List_NewDirtyFirst sets `ParentCode` of ALT Parent, which has none).
    fn plain_write(&mut self, st: &St, control: usize) -> Result<bool, Signal> {
        let (pos, triggers) = {
            let engine = self.engine();
            let c = &page_of(&engine, st).controls[control];
            let ir::Binding::Field(pos) = c.binding else {
                return Ok(false);
            };
            (pos, !c.triggers.is_empty() || !c.ext_triggers.is_empty())
        };
        let rec = self.page_rec(st);
        let table = rec.borrow().table as usize;
        Ok(!triggers && !self.table(&rec)?.keys[0].contains(&pos) && self.table_runs_no_code_for(table, pos))
    }

    /// The new row `st` stands on sorts first in its view (sorted by its primary key ascending): no row of the view comes before
    /// it (FSP_*_NewLastStays, FSP_List_NewDirtyFirst: the blank key 0 before rows 1 to 3).
    fn new_row_sorts_first(&mut self, st: &St) -> Result<bool, Signal> {
        let rec = self.page_rec(st);
        if !super::host_moves_quiet_parts::sorted_by_primary_key(&rec.borrow()) {
            return Ok(false);
        }
        let key = self.row_key(&rec)?;
        let positions = self.table(&rec)?.keys[0].clone();
        let Some(first) = self.view_rows(&rec, 1)?.into_iter().next() else {
            return Ok(true);
        };
        let first_key: Vec<Value> = positions.iter().map(|&p| first[p].clone()).collect();
        Ok(al_builtins::filter::key_cmp(&key, &first_key) != std::cmp::Ordering::Greater)
    }

    /// The test made no call on a part of `st` but reads: on the Card and Document host a read of a part field is what stores
    /// the new row (`new_host_on_part_access`; FSP_Card_NewLastStays, FSP_Doc_NewLastStays `last linked`).
    fn parts_only_read(&self, st: &St) -> bool {
        st.borrow()
            .parts
            .iter()
            .all(|(_, c)| super::pinned_shape::test_calls_only_reads(&c.borrow()))
    }

    /// The row `st` stands on is in the table.
    fn page_row_stored(&mut self, st: &St) -> Result<bool, Signal> {
        let rec = self.page_rec(st);
        Ok(self.stored_row(&rec)?.is_some())
    }

    /// Stores the new row `st` stands on (its page OnInsertRecord and the table's OnInsert), as a field read on a part does
    /// (`new_host_on_part_access`).
    fn store_new_row(&mut self, st: &St) -> Result<(), Signal> {
        st.borrow_mut().dirty = true;
        self.save_row(st)
    }

    /// `st` is a top-level List, Card, Document or ListPlus page with the cells' host code and part controls, over a table that
    /// runs no code when a row is stored and has no property but ALT Parent's, that the test opened with OpenNew and did not
    /// make read-only.
    fn open_new_host(&self, st: &St) -> bool {
        let s = st.borrow();
        let object = s.object as usize;
        s.host.is_none()
            && s.opened_by_test
            && s.mode == PageMode::New
            && !s.modal
            && !s.lookup
            && !s.editable_off
            && s.editable_set_later.is_none()
            && s.hidden_parts.is_empty()
            && self.cells_host_code(st, false)
            && matches!(
                self.engine.object_facts[object].page_type,
                Some(PageType::List | PageType::Card | PageType::Document | PageType::ListPlus)
            )
            && self.measured_part_controls(object)
            && self.has_source(st)
            && self.source_table_plain_runs_no_code(st)
    }

    /// The source table of `st` is as ALT Parent of the cells is when its new row is stored: no table trigger, no table
    /// extension, no subscriber (field triggers run only when a field is validated), and no property on the table or a stored
    /// field but DataClassification and Caption (so no AutoIncrement, InitValue or NotBlank field; FlowFields are not stored).
    fn source_table_plain_runs_no_code(&self, st: &St) -> bool {
        let table = self.page_rec(st).borrow().table as usize;
        // No field has this position, so every field trigger is allowed and every table trigger is not.
        if !self.table_runs_no_code_for(table, usize::MAX) {
            return false;
        }
        let engine = self.engine();
        let object = &engine.program.objects[table];
        let plain =
            |props: &[(String, String)]| super::pinned_shape::props_in(props, &["DataClassification", "Caption"]);
        plain(&object.properties)
            && object.table.as_ref().is_some_and(|t| {
                t.fields
                    .iter()
                    .all(|f| !f.stored || (!f.auto_increment && plain(&f.properties)))
            })
    }

    /// The new row the measured OpenNew host `st` (`open_new_host`) started is stored at the point the cells store it: only
    /// its linked parts read again, the parts without a link keep their rows and run nothing. On the Card and Document host by
    /// a read of a part field after one Last (FSP_Card_NewLastStays, FSP_Doc_NewLastStays `last2 log` empty), on the ListPlus
    /// host by the First after two Lasts (FSP_ListPlus_NewLastStays `first log` `H.AGR0;H.AGCR0;`), on the List host by a
    /// SetValue on a field outside the key or the First after it (FSP_List_NewDirtyFirst `setvalue log`, `first log` empty).
    pub(super) fn open_new_store_reads_linked_only(&mut self, st: &St) -> Result<bool, Signal> {
        if !self.open_new_host(st) || !st.borrow().draft_from_open || !self.parts_only_read(st) {
            return Ok(false);
        }
        use PageMethod::{First, Last};
        use TestCall::{Page, Write};
        let page_type = self.engine.object_facts[st.borrow().object as usize].page_type.clone();
        let calls = super::pinned_shape::test_calls_but_reads(&st.borrow());
        let measured = match (page_type, calls.as_deref()) {
            (Some(PageType::Card | PageType::Document), Some([Page(Last)])) => true,
            (Some(PageType::ListPlus), Some([Page(Last), Page(Last), Page(First)])) => {
                self.gate_read(|s| s.new_row_sorts_first(st))?
            }
            (Some(PageType::List), Some([Write(c)] | [Write(c), Page(First)])) => {
                self.plain_write(st, *c)? && self.gate_read(|s| s.new_row_sorts_first(st))?
            }
            _ => false,
        };
        if measured {
            assume(Assumption::HostMoveUnlinkedPartsKeep);
        }
        Ok(measured)
    }
}

/// The page stands on the new row its OpenNew started, which nobody stored yet.
fn new_row_unstored(s: &PageState) -> bool {
    s.draft && !s.draft_stored && s.draft_from_open
}
