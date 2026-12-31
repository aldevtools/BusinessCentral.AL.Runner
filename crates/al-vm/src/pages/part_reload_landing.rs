//! The row a linked ListPart lands on when its host reads it again: a Find from the key the part holds, inside the new link
//! filters. `parts.rs` (`sync_part`) asks [`Session::part_held_line`] before it points the part at the host's row and
//! [`Session::land_part_from_held_line`] after.
//!
//! The host moved to another record (the link filters changed): `Find('=><')`, so the line itself, else the next, else the
//! previous one. That Find starts from the row the part read last (`PageState::last_row_read`): the shown line, but after a walk
//! of a part with OnAfterGetRecord alone the top row it read, after its test filter the last row of the view. The host stayed (an action, `CurrPage.Update`): the shown line
//! itself, else a line beside it ([`Session::line_after_action`]). A part on the blank line of an empty view holds the key of that
//! blank line. The part then reads the rows around the landed line (`refill.rs`, `read_reloaded_part_rows_around`).
//!
//! The save of a host edit that an action makes first keeps the load of the part back ([`ActionSave`]). The reload of the
//! action makes it, after `Error('')` the end of the action ([`Session::load_parts_the_save_left`]). A failed action makes no
//! load: the part keeps its row and the next step loads it ([`Session::settle_failed_action`]). After a save that raised a
//! text error behind the action the page never loads it, and a read that raises after the action can close the page.
//!
//! A part linked by const() values alone keeps a later line over a host move and reads nothing
//! ([`Session::part_stays_over_host_move`]). A link with a filter() entry is not served.

use super::parts::LINK_GROUP;
use super::*;
use crate::state::TxWriteKind;
use al_builtins::assumptions::{Assumption, assume};
use al_builtins::filter::{FieldFilter, FilterExpr};
use al_builtins::page_op::PageMethod;
use al_builtins::record_op::RecordOp;

/// The row a part read last, from which a move of its host finds (`PageState::last_row_read`).
#[derive(Clone, Default)]
pub(crate) enum LastRowRead {
    /// The row it shows.
    #[default]
    Shown,
    /// Another row: the top one of the walk that read it again.
    Row(Vec<Value>),
    /// A test call moved in the part since its rows were read: the shown row is not it.
    TestMoved,
    /// A read of the host's walk to another record loaded the part without serving it ([`Session::note_read_passed_by`]): the
    /// shown row is not the one BC finds from at the record the host arrives on.
    PassedBy,
}

/// A linked part around the save of a host edit that an action makes first (`part_host_update.rs`).
#[derive(Clone, Default)]
pub(crate) enum ActionSave {
    #[default]
    None,
    /// The save runs and does not read the part again; the load it kept back, once it came to the part.
    Saving(Option<Vec<FieldFilter>>),
    /// The save kept the load by these link filters back: the reload of the action makes it, else the end of the action
    /// (`load_parts_the_save_left`). A load by its link is still the load of the action, not a move of the host.
    Saved(Vec<FieldFilter>),
    /// The load by these link filters is made now, whatever the host's row says (`load_part_of_action`).
    Loading(Vec<FieldFilter>),
    /// The action failed, so nothing loaded the part: the next step does (`load_part_left_by_failed_action`). Any other
    /// sync of the part that reads it takes this mark, so the load is made once.
    LeftByFailedAction,
    /// On the host: its action failed after the save. The next test call reads the host's row as the rollback left it
    /// (`settle_failed_action`).
    HostActionFailed,
}

impl ActionSave {
    /// The link the save left, for the load it kept back.
    pub(super) fn saved_link(self) -> Option<Vec<FieldFilter>> {
        match self {
            ActionSave::Saved(link) | ActionSave::Loading(link) => Some(link),
            _ => None,
        }
    }
}

/// How far the action the test invoked on a page came, on that page: where an error of the action was raised decides what its
/// end does (`load_parts_the_save_left`, which takes it).
#[derive(Debug, Clone, Copy, Default, PartialEq)]
pub(crate) enum HostActionStage {
    /// No edit of the page is stored for it, and its code did not fail.
    #[default]
    Before,
    /// The edit of the page is stored; its code has not run.
    EditSaved,
    /// The edit of the page is stored and the code of the action ended without an error.
    CodeRan,
    /// An error came out of its code: OnAction, a page extension trigger or an event subscriber around it, or a save that code
    /// asked for. `edit_saved`: the edit of the page was stored before that code ran.
    CodeFailed { edit_saved: bool },
    /// The save after the action, which its code did not ask for, failed.
    SaveAfterFailed,
}

impl HostActionStage {
    /// The stage after the action's code, from the stage before it. The caller holds that one while the code runs, so an
    /// action the code invokes on the same page does not change it.
    pub(super) fn after_code(self, failed: bool) -> Self {
        let edit_saved = self == Self::EditSaved;
        match (failed, edit_saved) {
            (true, _) => Self::CodeFailed { edit_saved },
            (false, true) => Self::CodeRan,
            (false, false) => self,
        }
    }
}

/// Whether two sets of link filters name the same rows.
pub(super) fn same_link_filters(old: &[&FieldFilter], fresh: &[FieldFilter]) -> bool {
    let same = Session::same_values;
    old.len() == fresh.len()
        && old.iter().zip(fresh).all(|(a, b)| {
            a.field == b.field
                && match (&a.expr, &b.expr) {
                    (FilterExpr::Range(Some(x1), Some(y1)), FilterExpr::Range(Some(x2), Some(y2))) => {
                        same(std::slice::from_ref(x1), std::slice::from_ref(x2))
                            && same(std::slice::from_ref(y1), std::slice::from_ref(y2))
                    }
                    // Both name no row: the Provider still passes none.
                    (FilterExpr::Or(x), FilterExpr::Or(y)) => x.is_empty() && y.is_empty(),
                    (FilterExpr::Eq(x), FilterExpr::Eq(y)) => same(std::slice::from_ref(x), std::slice::from_ref(y)),
                    _ => false,
                }
        })
}

/// Whether `f` lets one value through, as a `field()` or `const()` condition does.
fn names_one_value(f: &FieldFilter) -> bool {
    match &f.expr {
        FilterExpr::Range(Some(a), Some(b)) => Session::same_values(std::slice::from_ref(a), std::slice::from_ref(b)),
        FilterExpr::Eq(_) => true,
        _ => false,
    }
}

/// The line a part holds before a reload.
pub(super) struct HeldLine {
    /// Its fields; Find reads the key fields among them.
    fields: Vec<Value>,
    /// It is the blank line of an empty view.
    blank: bool,
    /// The row it read last (`PageState::last_row_read`).
    last_read: LastRowRead,
}

/// What became of the line a part held.
#[derive(Clone, Copy, PartialEq, Eq)]
enum LineNow {
    /// Stored and in the view.
    Kept,
    /// Stored, no longer in the view.
    LeftView,
    Renamed,
    Deleted,
    /// The host moved: the part holds a line of the row before.
    OfOtherHostRow,
}

impl Session {
    /// The key linked ListPart `child` holds: its row, or the blank line of its empty view. `None` for a part the rule is not
    /// measured for (its own OnFindRecord or OnNextRecord, a line being typed, a row its OnOpenPage left Rec on).
    pub(super) fn part_held_line(&mut self, host: &St, control: usize, child: &St) -> Result<Option<HeldLine>, Signal> {
        let engine = self.engine();
        let linked = page_of(&engine, host).controls[control]
            .part_link
            .as_ref()
            .is_some_and(|l| {
                // A filter() entry, also of one value, has no cell.
                l.provider.is_none()
                    && !l.entries.is_empty()
                    && (l.entries.iter().enumerate())
                        .all(|(n, e)| matches!(e, ir::LinkEntry::Field(..)) || l.consts.contains(&n))
            });
        // Not measured: a temporary source, marks, and the reads of a part in another key with OnAfterGetRecord alone. A
        // filter outside the link group, the test's or the page's own, keeps the line of a part with OnAfterGetRecord, and so
        // does a filter the page's code put into the link group on a field the link does not name (assumed, corpus PR 3123
        // cells). A link or SubPageView condition naming more than one value has no cell.
        let after_get_record = self.declares(child, "onaftergetrecord");
        let link_fields: Vec<usize> = page_of(&engine, host).controls[control]
            .part_link
            .iter()
            .flat_map(|l| l.entries.iter())
            .map(|e| match e {
                ir::LinkEntry::Field(f, _) | ir::LinkEntry::Filter(f, _) | ir::LinkEntry::FieldFilter(f, _) => *f,
            })
            .collect();
        let viewless = self.sub_page_view(child).is_none();
        let measured_view = self.has_source(child) && {
            let rec = self.page_rec(child);
            let r = rec.borrow();
            let c = child.borrow();
            !r.temporary
                && !r.marked_only
                && (r.key == 0 || !self.declares_only_after_get_record(child))
                && r.filters.iter().all(|f| {
                    // One value each: a `field()` or `const()` of the link or of a view (corpus PR 3086), not a `filter()` of a
                    // range or a list.
                    let page_code = viewless && !link_fields.contains(&f.field);
                    names_one_value(f)
                        || after_get_record && (f.group != LINK_GROUP || page_code)
                        || f.group != LINK_GROUP && c.test_filters.iter().any(|t| t.field == f.field)
                })
        };
        let stands = {
            let c = child.borrow();
            (c.cursor == Cursor::Row && !c.draft && !c.dirty) || Self::on_untouched_blank_line(&c)
        };
        if !linked
            || !stands
            || !measured_view
            || !self.top_level_document_host(host)
            || !self.is_list(child)
            || self.declares(child, "onaftergetcurrrecord") && !self.declares(child, "onaftergetrecord")
            || self.declares(child, "onfindrecord")
            || self.declares(child, "onnextrecord")
            || self.moved_rec_part_kept(child)?
            || !self.part_in_order_of_its_views(child)?
        {
            return Ok(None);
        }
        Ok(Some(HeldLine {
            fields: self.page_rec(child).borrow().fields.to_vec(),
            blank: child.borrow().cursor != Cursor::Row,
            last_read: child.borrow().last_row_read.clone(),
        }))
    }

    /// `PageState::last_row_read` after the test made call `m`, one that can move, on `st`. `GoToKey` in a part with
    /// OnAfterGetRecord alone reads no row anew, so the row read last stays (assumed, corpus PR 3123 cells: the host moves
    /// after `GoToKey` find from it). No cell has another moving call of the part.
    pub(super) fn last_row_read_after_call(&self, st: &St, m: PageMethod) -> LastRowRead {
        let goes_in_part = m == PageMethod::GoToKey
            && {
                let s = st.borrow();
                s.host.is_some() && s.cursor == Cursor::Row && !s.draft
            }
            && self.declares_only_after_get_record(st);
        if !goes_in_part {
            return LastRowRead::TestMoved;
        }
        let last = st.borrow().last_row_read.clone();
        match last {
            LastRowRead::Shown => LastRowRead::Row(self.page_rec(st).borrow().fields.to_vec()),
            kept => kept,
        }
    }

    /// `PageState::last_row_read` after the test's `Filter.SetFilter` (`set_filter`), `SetCurrentKey` or `Ascending` read
    /// part `st` again. With OnAfterGetRecord alone and a test filter, the last row read is the last of the view, when one
    /// load holds it (assumed, corpus PR 3123 cells: the host moves after the filter find from it). Else there is no cell.
    pub(super) fn note_last_row_after_test_filter(&mut self, st: &St, set_filter: bool) -> Result<(), Signal> {
        if st.borrow().host.is_none() {
            return Ok(());
        }
        let filtered = {
            let s = st.borrow();
            s.cursor == Cursor::Row && !s.draft && !s.test_filters.is_empty()
        };
        let mut last_read = LastRowRead::TestMoved;
        if set_filter && filtered && self.declares_only_after_get_record(st) && !self.part_needs_a_further_load(st)? {
            let rec = self.page_rec(st);
            if let Some(last) = self.rows_from(&rec, 1, load_size() + 1)?.pop() {
                last_read = LastRowRead::Row(last);
            }
        }
        st.borrow_mut().last_row_read = last_read;
        Ok(())
    }

    /// Whether the save before an action comes to `child`, which it does not read (`save_edit_before_action_keeping_parts`):
    /// the load is kept back.
    pub(super) fn part_kept_out_of_action_save(
        &mut self,
        host: &St,
        control: usize,
        child: &St,
    ) -> Result<bool, Signal> {
        if !matches!(child.borrow().action_save, ActionSave::Saving(_)) {
            return Ok(false);
        }
        let engine = self.engine();
        let Some(link) = page_of(&engine, host).controls[control].part_link.as_ref() else {
            return Ok(false);
        };
        let (fresh, _) = self.link_filters(host, control, child, link)?;
        child.borrow_mut().action_save = ActionSave::Saving(Some(fresh));
        Ok(true)
    }

    /// The end of a host action. One that succeeds or ends with `Error('')` loads its parts once, by the link the save left,
    /// with a Find from the held line; its own reload made that load already, except after `Error('')`. One that fails
    /// loads nothing and runs no trigger of a part: the part keeps its row until the next step (corpus PR 3123 cells
    /// `BB_m_ok`, `BB_m_ee`, `BB_m_er`; round 9 local BC cells `Bare_A_Q_N_d`, `Work_SB_Q_N_d`, `ChangeUpd_M_P_N`). `edited`: the test
    /// had changed the host's row. Where the error was raised decides ([`HostActionStage`]).
    pub(super) fn load_parts_the_save_left(
        &mut self,
        host: &St,
        edited: bool,
        ended: Result<Value, Signal>,
    ) -> Result<Value, Signal> {
        let parts = host.borrow().parts.clone();
        let quiet = matches!(&ended, Err(Signal::Error(e)) if e.message.is_empty());
        let goes_on = quiet || ended.is_ok();
        let stage = std::mem::take(&mut host.borrow_mut().host_action_stage);
        let code_failed = matches!(stage, HostActionStage::CodeFailed { .. });
        let edited = edited && stage == HostActionStage::CodeFailed { edit_saved: true };
        for (_, child) in &parts {
            let mut c = child.borrow_mut();
            // The read before the action stays the last one of the part: the next host move finds from that line
            // (corpus PR 3123 cells `BA_m_er_x_3_2_n`, `TA_m_er_x_3_2_n`).
            if std::mem::take(&mut c.read_before_host_action) && edited && !goes_on {
                c.last_row_read = LastRowRead::Shown;
            }
        }
        if stage == HostActionStage::CodeRan
            && matches!(&ended, Ok(_) | Err(Signal::Error(_)))
            && let Some(closed) = self.action_page_has_to_close(host)?
        {
            for (_, child) in &parts {
                child.borrow_mut().action_save = ActionSave::None;
            }
            self.mark_closed(host);
            return Err(closed);
        }
        // A refusal or the end of the run ends the test, and a page that closed loads nothing.
        let over = !matches!(&ended, Ok(_) | Err(Signal::Error(_))) || !host.borrow().open;
        if over {
            for (_, child) in &parts {
                child.borrow_mut().action_save = ActionSave::None;
            }
            return ended;
        }
        // The hosts and parts of the cells for an action that saved nothing or ended without a reload.
        let bare = self.top_level_document_host(host) && !self.declares_row_or_find_trigger(host);
        let mut failed_save = false;
        let mut kept_back = false;
        for (control, child) in &parts {
            let save = std::mem::take(&mut child.borrow_mut().action_save);
            if !child.borrow().open {
                continue;
            }
            kept_back |= matches!(save, ActionSave::Saved(_));
            match save {
                ActionSave::Saved(link) if goes_on => self.load_part_of_action(host, *control, child, link)?,
                // The page holds a validation error and never loads the part (round 9 local BC cell `Change_M_P_N`).
                ActionSave::Saved(_) if stage == HostActionStage::SaveAfterFailed => {}
                ActionSave::Saved(_) => {
                    child.borrow_mut().action_save = ActionSave::LeftByFailedAction;
                    failed_save = true;
                }
                _ if quiet && code_failed && bare && self.declares(child, "onaftergetrecord") => {
                    if let (link, true) = self.part_link_now(host, *control, child)?
                        && self.part_held_line(host, *control, child)?.is_some()
                        && !self.part_needs_a_further_load(child)?
                    {
                        self.load_part_of_action(host, *control, child, link)?;
                    }
                }
                _ if !goes_on && edited => {
                    failed_save = failed_save || self.part_held_line(host, *control, child)?.is_some();
                }
                _ => {}
            }
        }
        // A save that raised `Error('')` leaves the row dirty; the action still succeeds, the page shows the stored row and
        // does not save again (round 9 local BC cells `Change_M_Q_N_d`, `ChangeUpd_M_Q_N`).
        let save_may_have_raised = matches!(
            stage,
            HostActionStage::SaveAfterFailed | HostActionStage::CodeFailed { edit_saved: true }
        );
        if failed_save {
            host.borrow_mut().action_save = ActionSave::HostActionFailed;
        } else if quiet && save_may_have_raised && kept_back && host.borrow().dirty {
            self.host_back_to_stored_row(host)?;
        }
        ended
    }

    /// The code of the action on `st` ended: `stage` is the one before it ran.
    pub(super) fn note_action_code_ended(&mut self, st: &St, stage: HostActionStage, failed: bool) {
        st.borrow_mut().host_action_stage = stage.after_code(failed);
        self.pages.failed_in_action = None;
    }

    /// "Page has to close" for the error the reads after a host action raised, the host's edit saved and its code run
    /// (round 9 local BC cells): a part's OnAfterGetRecord (`Work_G_P_N`, `Bare_G_Q_N`), and, with a load of a part
    /// waiting, the host's OnAfterGetCurrRecord (`RWork_HC_P_N`, `RWork_HC_Q_N_d`) or its OnAfterGetRecord raising
    /// `Error('')` (`RWork_HG_Q_N`). `None`, the runner's other answer: every other trigger, an error that is not `Error`,
    /// and a page with a caption of its own, whose text is not pinned.
    fn action_page_has_to_close(&mut self, host: &St) -> Result<Option<Signal>, Signal> {
        let Some((object, name, error)) = self.pages.failed_in_action.take() else {
            return Ok(None);
        };
        let host_object = host.borrow().object;
        let named = self.page_caption(host) == self.engine.program.objects[host_object as usize].name;
        if !self.top_level_document_host(host) || error.code != "Dialog" || !named {
            return Ok(None);
        }
        // An OnAfterGetCurrRecord error has torn the page down already.
        let parts = {
            let h = host.borrow();
            let parts = if h.open { &h.parts } else { &h.closed_parts };
            parts.clone()
        };
        let of_part = object != host_object;
        let raised = match name.as_str() {
            "onaftergetrecord" if of_part => parts.iter().any(|(_, c)| c.borrow().object == object),
            "onaftergetcurrrecord" => !of_part,
            "onaftergetrecord" => error.message.is_empty(),
            _ => false,
        };
        let mut waiting = of_part;
        for (control, child) in &parts {
            if raised && !waiting {
                waiting = !self.part_link_now(host, *control, child)?.1;
            }
        }
        if !raised || !waiting {
            return Ok(None);
        }
        assume(Assumption::SubformKeepsShownLine);
        // The part's text names the host's record (`Work_G_P_N`), a host trigger's does not (`RWork_HC_P_N`).
        let caption = if of_part {
            self.test_page_caption_from(host, false)?
        } else {
            self.page_caption(host)
        };
        Ok(Some(self.has_to_close(host, &error, caption)))
    }

    /// The fields of the row on `st` that hold another value than the stored row, on a page with parts.
    pub(super) fn typed_on_host(&mut self, st: &St) -> Result<Vec<(usize, Value)>, Signal> {
        if st.borrow().parts.is_empty() || !st.borrow().dirty || !self.has_source(st) {
            return Ok(Vec::new());
        }
        let rec = self.page_rec(st);
        let Some(stored) = self.gate_read(|s| s.stored_row(&rec))? else {
            return Ok(Vec::new());
        };
        let r = rec.borrow();
        let held = r.fields.iter().zip(&stored).enumerate();
        Ok(held
            .filter(|(_, (a, b))| !Self::same_values(std::slice::from_ref(*a), std::slice::from_ref(*b)))
            .map(|(at, (a, _))| (at, a.clone()))
            .collect())
    }

    /// The link filters `child` takes from the host's row now, and whether it stands under them.
    fn part_link_now(&mut self, host: &St, control: usize, child: &St) -> Result<(Vec<FieldFilter>, bool), Signal> {
        let engine = self.engine();
        let Some(link) = page_of(&engine, host).controls[control].part_link.as_ref() else {
            return Ok((Vec::new(), false));
        };
        let (fresh, fields) = self.link_filters(host, control, child, link)?;
        let rec = self.page_rec(child);
        let r = rec.borrow();
        let old: Vec<&FieldFilter> = (r.filters.iter())
            .filter(|f| f.group == LINK_GROUP && fields.contains(&f.field))
            .collect();
        let same = same_link_filters(&old, &fresh);
        Ok((fresh, same))
    }

    /// The load an action owes `child`, by `link`, then the parts linked to `child` by Provider follow its new row (corpus PR
    /// 3123 cell `PA_m_ok`).
    fn load_part_of_action(
        &mut self,
        host: &St,
        control: usize,
        child: &St,
        link: Vec<FieldFilter>,
    ) -> Result<(), Signal> {
        assume(Assumption::SubformKeepsShownLine);
        child.borrow_mut().action_save = ActionSave::Loading(link);
        let loaded = self.sync_part(host, control, child);
        child.borrow_mut().action_save = ActionSave::None;
        loaded?;
        self.sync_dependents(child)
    }

    /// The next step after a failed action loads `child`, once: the next action before it runs, or a call on a part linked
    /// to `child` by Provider (corpus PR 3123 cells `BB_m_er_x_3_2_a`, `PA_m_er_x_3_2_w`). A host move takes the mark in its
    /// own load.
    fn load_part_left_by_failed_action(&mut self, host: &St, control: usize, child: &St) -> Result<(), Signal> {
        if !matches!(child.borrow().action_save, ActionSave::LeftByFailedAction) || !child.borrow().open {
            return Ok(());
        }
        let (link, _) = self.part_link_now(host, control, child)?;
        self.load_part_of_action(host, control, child, link)
    }

    /// The parts a failed action left, before the next action runs.
    pub(super) fn load_parts_left_by_failed_action(&mut self, host: &St) -> Result<(), Signal> {
        let parts = host.borrow().parts.clone();
        for (control, child) in &parts {
            self.load_part_left_by_failed_action(host, *control, child)?;
        }
        Ok(())
    }

    /// The first test call on the page tree of `st` after an action that failed behind its save. The host shows its stored
    /// row: the one before the save, unless the action committed it (corpus PR 3123 cells `BB_m_er_x_3_2_w`,
    /// `BB_m_er_cx_3_2_w`). The part keeps its row, under the link of that host row. A call on a part linked by Provider
    /// loads its source first.
    pub(super) fn settle_failed_action(&mut self, st: &St) -> Result<(), Signal> {
        let of_part = st
            .borrow()
            .host
            .clone()
            .and_then(|(h, control)| Some((h.upgrade()?, control)));
        let host = of_part.as_ref().map_or_else(|| st.clone(), |(h, _)| h.clone());
        if matches!(host.borrow().action_save, ActionSave::HostActionFailed) {
            host.borrow_mut().action_save = ActionSave::None;
            self.host_back_to_stored_row(&host)?;
        }
        let Some((host, control)) = of_part else {
            return Ok(());
        };
        let engine = self.engine();
        let provider = (page_of(&engine, &host).controls[control].part_link.as_ref()).and_then(|l| l.provider);
        let source = provider.and_then(|p| Some((p, self.link_page(&host, control)?)));
        match source {
            Some((control, source)) => self.load_part_left_by_failed_action(&host, control, &source),
            None => Ok(()),
        }
    }

    fn host_back_to_stored_row(&mut self, host: &St) -> Result<(), Signal> {
        let rec = self.page_rec(host);
        // A row the rollback took away is not measured: the page keeps it, as main does.
        let Some(mut row) = self.stored_row(&rec)? else {
            return Ok(());
        };
        let engine = self.engine();
        let parts = host.borrow().parts.clone();
        // What the test typed stays shown (round 9 local BC cells `Work_O_P_S`, `Work_A_P_N`), but for a field a part links to, which
        // reads the stored value (cell `BB_l_er_x_3_2_w`). The page does not save it again.
        let linked: Vec<usize> = (parts.iter())
            .filter_map(|(control, _)| page_of(&engine, host).controls[*control].part_link.as_ref())
            .filter(|link| link.provider.is_none())
            .flat_map(|link| &link.entries)
            .filter_map(|entry| match entry {
                ir::LinkEntry::Field(_, host_field) | ir::LinkEntry::FieldFilter(_, host_field) => Some(*host_field),
                ir::LinkEntry::Filter(..) => None,
            })
            .collect();
        for (at, value) in std::mem::take(&mut host.borrow_mut().typed_before_action) {
            if !linked.contains(&at) && at < row.len() {
                row[at] = value;
            }
        }
        host.borrow_mut().dirty = false;
        if !Self::same_values(&row, &rec.borrow().fields) {
            assume(Assumption::SubformKeepsShownLine);
            rec.borrow_mut().fields = row.into();
        }
        for (control, child) in &parts {
            if !matches!(child.borrow().action_save, ActionSave::LeftByFailedAction) {
                continue;
            }
            if let (link, false) = self.part_link_now(host, *control, child)?
                && let Some(part_link) = page_of(&engine, host).controls[*control].part_link.as_ref()
            {
                let (_, fields) = self.link_filters(host, *control, child, part_link)?;
                self.replace_link_filters(child, &fields, link);
                child.borrow_mut().window.clear();
            }
        }
        Ok(())
    }

    /// A part with OnAfterGetCurrRecord and a filter of several values, the test's or the page's own, loaded by a host read
    /// that passes a record by (`GoToKey`): BC finds from the held line on each of those records and this load does not, so
    /// the record the host arrives on would give neither BC's line nor main's. Main's answer stays for it.
    pub(super) fn note_read_passed_by(&self, host: &St, child: &St, moved: bool) {
        if !moved
            || self.part_landing_measured(host, true)
            || host.borrow().running_action.is_some()
            || !self.declares(child, "onaftergetcurrrecord")
        {
            return;
        }
        let rec = self.page_rec(child);
        // Each condition of a served link names one value (`part_held_line`), so such a filter is no link filter.
        let filtered = !rec.borrow().filters.iter().all(names_one_value);
        if filtered {
            child.borrow_mut().last_row_read = LastRowRead::PassedBy;
        }
    }

    /// The reload is one the cells hold: the host moved to another record, or it stayed and runs an action.
    pub(super) fn part_landing_measured(&self, host: &St, host_moved: bool) -> bool {
        match host_moved {
            true => self.host_move_running.is_some(),
            false => host.borrow().running_action.is_some(),
        }
    }

    /// The link of host control `control` has `const()` values only.
    fn link_by_consts_only(&self, host: &St, control: usize) -> bool {
        let engine = self.engine();
        (page_of(&engine, host).controls[control].part_link.as_ref())
            .is_some_and(|l| l.entries.iter().all(|e| matches!(e, ir::LinkEntry::Filter(..))))
    }

    /// The host moved and the link of `child` names no field of the host, only `const()` values: the part keeps its line and
    /// reads nothing. Measured on a later line; a part on its first line reads as a part that opens.
    pub(super) fn part_stays_over_host_move(&mut self, host: &St, control: usize, child: &St) -> Result<bool, Signal> {
        if self.host_move_running.is_none()
            || !self.link_by_consts_only(host, control)
            || self.part_on_later_row(child)?.is_none()
        {
            return Ok(false);
        }
        assume(Assumption::SubformKeepsShownLine);
        Ok(true)
    }

    /// After an action the host reads its row twice; between the two reads a linked part reads
    /// - with OnAfterGetRecord and OnAfterGetCurrRecord, when the action deleted its shown line: the line it shows instead, twice,
    ///   then OnAfterGetCurrRecord (`RD1 r10 r10 c10 RD1 CD1`), and it holds that line from then on;
    /// - with OnAfterGetRecord alone, when it asked for its own `CurrPage.Update` on a later line: that line
    ///   (`RD1 r20 RD1 CD1`).
    ///
    /// A host without row triggers has the reads of the part too. The host is open on a stored row and its OnAction ran.
    pub(super) fn read_parts_between_host_reads(&mut self, host: &St) -> Result<(), Signal> {
        let engine = self.engine();
        let measured = {
            let h = host.borrow();
            let ran = h.running_action.is_some_and(|i| {
                let action = &page_of(&engine, host).controls[i];
                action.run_object.is_none() && action.trigger("onaction").is_some()
            });
            ran && h.open && h.cursor == Cursor::Row && !h.draft
        };
        if !measured {
            return Ok(());
        }
        let parts = host.borrow().parts.clone();
        for (control, child) in &parts {
            if child.borrow().cursor != Cursor::Row || self.part_held_line(host, *control, child)?.is_none() {
                continue;
            }
            let rec = self.page_rec(child);
            if self.declares_only_after_get_record(child) {
                if child.borrow().refresh.asked() {
                    let _read = self.read_later_part_row(child, false)?;
                }
            } else if self.declares(child, "onaftergetrecord") && self.stored_row(&rec)?.is_none() {
                let probe = Rc::new(RefCell::new(rec.borrow().clone()));
                if self.line_after_action(host, &probe, false)? != Some(LineNow::Deleted) {
                    continue;
                }
                assume(Assumption::SubformKeepsShownLine);
                let before = self.xrec_before_move(child);
                let landed = probe.borrow().fields.to_vec();
                // A part in another key reads the line once more (`r20 r20 r20 c20`).
                let reads = if rec.borrow().key == 0 { 2 } else { 3 };
                for _ in 0..reads {
                    self.read_refilled_row(child, &rec, &landed)?;
                }
                self.current_record_trigger(child, before)?;
            }
        }
        Ok(())
    }

    /// Moves `probe`, which holds the fields of the line a part held when the running action of `host` started, onto the line
    /// the part shows after it (`blank`: it held the blank line of an empty view):
    /// - the line is stored and in the view: that line, at its new place when the action changed a sort field;
    /// - the line was deleted, or it was the blank line: the previous line, else the next, `Find('=<>')`;
    /// - the line was renamed or left the view: the next line in key order, else the previous one.
    ///
    /// `None`: the view is empty, or the writes of the action do not tell a delete from a rename (not measured).
    fn line_after_action(&mut self, host: &St, probe: &Rec, blank: bool) -> Result<Option<LineNow>, Signal> {
        let held = probe.borrow().fields.to_vec();
        let ascending = probe.borrow().ascending;
        let now = match self.stored_row(probe)? {
            Some(stored) => {
                let key = self.row_key(probe)?;
                probe.borrow_mut().fields = stored.into();
                // `Find('=')` alone also finds a row outside the filters.
                if self.finds(probe, "=<>")? && Self::same_key(&self.row_key(probe)?, &key) {
                    return Ok(Some(LineNow::Kept));
                }
                probe.borrow_mut().fields = held.into();
                LineNow::LeftView
            }
            None if blank => LineNow::Deleted,
            None => match self.line_gone_by(host, probe)? {
                Some(gone) => gone,
                None => return Ok(None),
            },
        };
        let which = match now {
            LineNow::LeftView | LineNow::Renamed if ascending => "=><",
            _ => "=<>",
        };
        Ok(self.finds(probe, which)?.then_some(now))
    }

    /// How the running action of `host` removed the line `probe` holds: deleted or renamed. `None` when its writes hold both or
    /// neither, or a Commit in the action emptied the log.
    fn line_gone_by(&mut self, host: &St, probe: &Rec) -> Result<Option<LineNow>, Signal> {
        let key = self.row_key(probe)?;
        let mark = host.borrow().log_before_action;
        let Some(writes) = mark.and_then(|m| self.tx.writes_since(m)) else {
            return Ok(None);
        };
        let p = probe.borrow();
        let (mut deleted, mut renamed) = (false, false);
        for w in writes.iter().filter(|w| w.table == p.table && w.company == p.company) {
            match w.kind {
                TxWriteKind::Delete => deleted |= Self::same_key(&w.pk, &key),
                TxWriteKind::DeleteAll | TxWriteKind::Truncate => deleted = true,
                TxWriteKind::Rename => renamed |= Self::same_key(&w.pk, &key),
                TxWriteKind::Other => renamed = true,
                TxWriteKind::Insert | TxWriteKind::Modify | TxWriteKind::ModifyAll => {}
            }
        }
        Ok(match (deleted, renamed) {
            (true, false) => Some(LineNow::Deleted),
            (false, true) => Some(LineNow::Renamed),
            _ => None,
        })
    }

    fn finds(&mut self, probe: &Rec, which: &str) -> Result<bool, Signal> {
        self.ret_used = true;
        let found = self.record_op(RecordOp::Find, probe, &mut [Value::Text(which.into())])?;
        Ok(matches!(found, Value::Boolean(true)))
    }

    /// Lands `child`, which held `held` and has its new link filters, and reads the rows around the landed line.
    /// `false`: the part reads as a part that opens (it lands on the first line of a view, or the view is empty).
    pub(super) fn land_part_from_held_line(
        &mut self,
        host: &St,
        control: usize,
        child: &St,
        held: HeldLine,
        host_moved: bool,
    ) -> Result<bool, Signal> {
        // A part without OnAfterGetCurrRecord in which the test moved does not land from the shown line: BC 28 lands from the
        // row it read, not from the one the test moved to (lines 10, 20, 30, on 20: 15 among 15, 25, 35, with
        // OnAfterGetRecord and with no row trigger; a local observation, not a corpus case). Main's answer stays.
        let curr_record = self.declares(child, "onaftergetcurrrecord");
        if host_moved
            && (matches!(held.last_read, LastRowRead::PassedBy)
                || matches!(held.last_read, LastRowRead::TestMoved) && !curr_record)
        {
            return Ok(false);
        }
        let rec = self.page_rec(child);
        let probe = Rc::new(RefCell::new(rec.borrow().clone()));
        // A move of the host finds from the row the part read last, an action keeps the shown line.
        let (from, from_shown) = match held.last_read {
            LastRowRead::Row(row) if host_moved && !curr_record => {
                let shown = Self::same_values(&row, &held.fields);
                (row, shown)
            }
            _ => (held.fields, true),
        };
        probe.borrow_mut().fields = from.into();
        let now = match host_moved {
            true => self.finds(&probe, "=><")?.then_some(LineNow::OfOtherHostRow),
            false => self.line_after_action(host, &probe, held.blank)?,
        };
        let Some(now) = now else {
            return Ok(false);
        };
        // The landed line, then the lines above it from the nearest up.
        let mut rows = self.rows_from(&probe, -1, load_size() + 2)?;
        let at = rows.len() - 1;
        rows.reverse();
        rows.extend(self.rows_from(&probe, 1, load_size() + 1)?.into_iter().skip(1));
        // A reload that needs a further load, of the lines above or of the line and those below it, is not served: main's
        // answer stays. How many loads such a part reads depends on the lines it held before.
        if exceeds_a_load(at) || exceeds_a_load(rows.len() - at) {
            return Ok(false);
        }
        // With OnAfterGetRecord alone the line shown instead of a deleted one is read once more, before the walk
        // (corpus PR 3123 cells: `r10 r10 r30 r10`).
        if now == LineNow::Deleted && self.declares_only_after_get_record(child) {
            assume(Assumption::SubformKeepsShownLine);
            let landed = probe.borrow().fields.to_vec();
            self.read_refilled_row(child, &rec, &landed)?;
        }
        // On the first line a part in the primary key reads as a part that opens. In another key it differs after a move of
        // the host, and on a view of one line also after an action that keeps it.
        let first_line_measured = rec.borrow().key != 0
            && self.declares(child, "onaftergetcurrrecord")
            && (host_moved || now == LineNow::Kept && rows.len() == 1);
        if at == 0 && !first_line_measured {
            return Ok(false);
        }
        let pinned = match host_moved {
            // The pins have a link by field() alone, and a part that shows the row it read last.
            true => {
                from_shown
                    && self.link_by_fields_only(host, control)
                    && self.shown_by_link_alone(child)
                    && Self::moved_back_to_last_line(child, rows.len(), at)
            }
            false => now == LineNow::Kept && rows.len() <= 3 && self.kept_line_reads_pinned(host, child),
        };
        if !pinned {
            assume(Assumption::SubformKeepsShownLine);
        }
        self.read_reloaded_part_rows_around(child, &rows, at, now == LineNow::Kept)?;
        Ok(true)
    }

    /// Whether a reload around the line `child` stands on would need a further load (`land_part_from_held_line`).
    pub(super) fn part_needs_a_further_load(&mut self, child: &St) -> Result<bool, Signal> {
        let rec = self.page_rec(child);
        let above = self.rows_from(&rec, -1, load_size() + 2)?.len() - 1;
        let from_line = self.rows_from(&rec, 1, load_size() + 1)?.len();
        Ok(exceeds_a_load(above) || exceeds_a_load(from_line))
    }

    /// [`Self::shown_by_link_alone`] of a part without a SubPageView.
    pub(super) fn part_without_view(&self, child: &St) -> bool {
        self.sub_page_view(child).is_none() && self.shown_by_link_alone(child)
    }

    /// Whether the rows of part `child` are in the primary key ascending with no filter outside the link group. A SubPageView
    /// condition is in that group too; the link replaces one on its own field (corpus:"LT Y80 SV Tests"/Y80_SV_All_HostPrevious).
    fn shown_by_link_alone(&self, child: &St) -> bool {
        let rec = self.page_rec(child);
        let r = rec.borrow();
        r.key == 0
            && r.ascending
            && r.adhoc.is_none()
            && r.filters.iter().all(|f| f.group == LINK_GROUP && names_one_value(f))
    }

    /// The reads of a line kept over an action that asked for `CurrPage.Update` of the host, with one part that has OnAfterGetRecord
    /// alone and a link by field() (corpus:"LT WF3 Host Update"/WF3_Doc_Line2_Action and the other seven `_Action` tests there).
    fn kept_line_reads_pinned(&self, host: &St, child: &St) -> bool {
        let h = host.borrow();
        let [(control, _)] = h.parts.as_slice() else {
            return false;
        };
        self.part_without_view(child)
            && h.hidden_parts.is_empty()
            && h.hidden_ask.host_asked_update(h.updates_asked)
            && self.link_by_fields_only(host, *control)
            && self.declares_only_after_get_record(child)
    }

    /// The host moved back (Previous or First) and the part landed on the last of at most three lines. The corpus pins the reads
    /// with OnAfterGetRecord alone (corpus:"LT PartReads Open"/LastPrevious_SixParts_ReadsPerPartAfterHostMove) and with
    /// OnAfterGetCurrRecord too (corpus:"LT Y80 SV Tests"/Y80_SV_All_HostPrevious), and the line shown
    /// (corpus:"LT PnG Part Rows"/PartReturnsToFirstRowWhenHostMoves `part-at-d1-again`).
    fn moved_back_to_last_line(child: &St, lines: usize, at: usize) -> bool {
        child.borrow().read_backwards == Some(ReadBackwards::AfterMove) && lines <= 3 && at + 1 == lines
    }
}
