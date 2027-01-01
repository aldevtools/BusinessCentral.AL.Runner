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
//! An action on a host with an unsaved edit is served as one on a host without: the save before it reads nothing of a part that
//! keeps its line. When that save changes the link, the part loads by the new link at the save, before the action runs, and the
//! line it held before is kept beside it ([`LinkSaved`]): as the action ends, the part lands from that line as after a move. An
//! action that ends with an error drops the kept line, so the part is as its load at the save left it.
//!
//! A part linked by const() values alone keeps a later line over a host move and reads nothing
//! ([`Session::part_stays_over_host_move`]). A link with a filter() entry is not served.

use super::part_host_update::{LineBeforeAction, UPDATE_IN_ACTION};
use super::part_load::LoadAfter;
use super::parts::LINK_GROUP;
use super::*;
use crate::state::TxWriteKind;
use al_builtins::assumptions::{Assumption, assume};
use al_builtins::filter::{FieldFilter, FilterExpr};
use al_builtins::page_op::PageMethod;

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

/// `Page.Update`, whose receiver written as a part's page is compiled as `AuxSite::UpdatedPart`.
pub(crate) fn updates_a_page(id: al_builtins::builtin_id::BuiltinId) -> bool {
    al_builtins::builtin_id::BuiltinId::of("Page.Update#1") == Some(id)
}

/// The link the save before a host action gave a part, when it is not the one of its rows (`PageState::link_saved_before_action`).
#[derive(Clone)]
pub(crate) struct LinkSaved {
    filters: Vec<FieldFilter>,
    /// The line the part held when the save loaded it by this link. `None`: the save loaded nothing, or the part landed since.
    held: Option<HeldLine>,
    /// No cell holds how BC reads the part, long before the save ([`Session::part_load_unmeasured`]): it reads as on main as
    /// the action ends ([`Session::part_line_to_land_from`]) and at the next move of the host.
    long_part: bool,
}

/// The load of a part that the save before a host action did not make (`PageState::load_skipped_over_save`): its link is
/// unchanged.
#[derive(Clone)]
pub(crate) struct SkippedLoad {
    /// How often page code had reached the part by then (`PageState::code_reaches`).
    code_reaches: usize,
    /// The action or the refresh after it loaded the part since: where that load lands decides what the part shows.
    made: bool,
}

/// Whether two sets of link filters name the same rows.
fn same_link_filters(old: &[&FieldFilter], fresh: &[FieldFilter]) -> bool {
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
#[derive(Clone)]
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
    /// measured for (OnAfterGetCurrRecord alone, its own OnFindRecord or OnNextRecord, a line being typed, a row its OnOpenPage
    /// left Rec on).
    pub(super) fn part_held_line(&mut self, host: &St, control: usize, child: &St) -> Result<Option<HeldLine>, Signal> {
        if self.declares(child, "onaftergetcurrrecord") && !self.declares(child, "onaftergetrecord") {
            return Ok(None);
        }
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

    /// The host action ended with `r`, which is its answer unless an error ended it after a `CurrPage.Update`
    /// (`LineBeforeAction::UpdateAsked`): refused. A part that the save before a failed action loaded by a changed link stays as
    /// that load left it, and the next move of the host gives main's answer, the first line.
    pub(super) fn host_action_ended(&self, host: &St, r: Result<Value, Signal>) -> Result<Value, Signal> {
        let failed = matches!(&r, Err(Signal::Error(_)));
        let quietly = matches!(&r, Err(Signal::Error(e)) if e.message.is_empty());
        let mut unserved = false;
        let s = host.borrow();
        // A host row trigger that raises in the refresh closes the page, and its parts with it (r9c cell RWorkUpd_HC_P_N).
        for (_, child) in s.parts.iter().chain(&s.closed_parts) {
            let rereads = quietly && self.declares_only_after_get_record(child);
            let mut c = child.borrow_mut();
            // After `Error('')` such a part keeps its line, but BC walks its rows again, so the host's next move does not find
            // from that line: main's answer, the first line (corpus-pr3123:"LT SL E Tests"/R_SE_q). After an error with a text
            // BC reads nothing and the move finds from the line (corpus-pr3123:"LT SL E Tests"/R_SE_e).
            if rereads && c.line_before_action != LineBeforeAction::Unread {
                c.last_row_read = LastRowRead::PassedBy;
            }
            unserved |= std::mem::take(&mut c.line_before_action) == LineBeforeAction::UpdateAsked && failed;
            let saved = c.link_saved_before_action.take();
            let loaded_by_save = saved.as_ref().is_some_and(|l| l.held.is_some());
            // BC kept the old line (corpus PR 3185), so the line shown is not the one its next move finds from. A part
            // that needs a further load keeps main's next move also after an action without an error.
            if failed && loaded_by_save || saved.is_some_and(|l| l.long_part) {
                c.last_row_read = LastRowRead::PassedBy;
            }
            // A part that nothing loaded since shows that the save did not.
            if c.load_skipped_over_save.take().is_some_and(|skipped| !skipped.made) {
                assume(Assumption::SubformKeepsShownLine);
            }
        }
        if unserved {
            return unsupported(UPDATE_IN_ACTION);
        }
        r
    }

    /// The line `child` lands from in this reload, and whether that is the line it held before the save of the running action
    /// loaded it by a changed link. Only the first reload after the save takes that line.
    pub(super) fn part_line_to_land_from(
        &mut self,
        host: &St,
        control: usize,
        child: &St,
    ) -> Result<(Option<HeldLine>, bool), Signal> {
        let now = self.part_held_line(host, control, child)?;
        if now.is_none() || Self::stays_as_on_main(child) {
            return Ok((None, false));
        }
        let before_save = (child.borrow_mut().link_saved_before_action.as_mut()).and_then(|l| l.held.take());
        Ok(match before_save {
            Some(held) => (Some(held), true),
            None => (now, false),
        })
    }

    /// The save before the running action left `child` to main's reads ([`LinkSaved::long_part`]).
    fn stays_as_on_main(child: &St) -> bool {
        (child.borrow().link_saved_before_action.as_ref()).is_some_and(|saved| saved.long_part)
    }

    /// The parts of `host` linked by Provider to one of the parts `loaded`, or to a part behind it, load after it.
    fn sync_parts_behind(&mut self, host: &St, mut loaded: Vec<usize>) -> Result<(), Signal> {
        let parts = host.borrow().parts.clone();
        // A part can be declared before its Provider: again until no part is left.
        let mut before = 0;
        while before < loaded.len() {
            before = loaded.len();
            for (control, child) in &parts {
                let behind = self.link_provider(host, *control).is_some_and(|p| loaded.contains(&p));
                if behind && !loaded.contains(control) {
                    self.sync_part(host, *control, child)?;
                    loaded.push(*control);
                }
            }
        }
        Ok(())
    }

    /// Whether the rows of part record `rec` were read with the link filters `fresh` on `fields`.
    pub(super) fn rows_have_link(rec: &Rec, fresh: &[FieldFilter], fields: &[usize]) -> bool {
        let r = rec.borrow();
        let old: Vec<&FieldFilter> = (r.filters.iter())
            .filter(|f| f.group == LINK_GROUP && fields.contains(&f.field))
            .collect();
        same_link_filters(&old, fresh)
    }

    /// The link filters part `child` takes from the host's row now, when they are not those of its rows.
    pub(super) fn link_changed(
        &mut self,
        host: &St,
        control: usize,
        child: &St,
    ) -> Result<Option<Vec<FieldFilter>>, Signal> {
        let engine = self.engine();
        let Some(link) = page_of(&engine, host).controls[control].part_link.as_ref() else {
            return Ok(None);
        };
        let (fresh, fields) = self.link_filters(host, control, child, link)?;
        let same = Self::rows_have_link(&self.page_rec(child), &fresh, &fields);
        Ok((!same).then_some(fresh))
    }

    /// The host saved its edit before an action: a part whose link the edit changed lands by the new link after the action, as
    /// after a host move (assumed: line 3 of 1, 3, 5 gives line 4 of 2, 4, 6). Here the parts the save did not load.
    pub(super) fn note_links_saved_before_action(&mut self, host: &St) -> Result<(), Signal> {
        let parts = host.borrow().parts.clone();
        for (control, child) in &parts {
            if child.borrow().link_saved_before_action.is_none()
                && self.part_held_line(host, *control, child)?.is_some()
            {
                let changed = self.link_changed(host, *control, child)?;
                child.borrow_mut().link_saved_before_action = changed.map(|filters| LinkSaved {
                    filters,
                    held: None,
                    long_part: false,
                });
            }
        }
        Ok(())
    }

    /// The rows of `child` have the link the save before the running action of its host gave it.
    fn has_link_saved_before_action(&self, child: &St) -> bool {
        let c = child.borrow();
        let Some(saved) = c.link_saved_before_action.as_ref().filter(|s| !s.long_part) else {
            return false;
        };
        let fields: Vec<usize> = saved.filters.iter().map(|f| f.field).collect();
        Self::rows_have_link(&self.page_rec(child), &saved.filters, &fields)
    }

    /// The save of an edit before a host action reads nothing of a part that keeps its line `held`: BC serves the action as one
    /// on a host without an edit (assumed). A part that needs a further load keeps main's reads, and so does one whose link the
    /// save changed: the action can write its rows and then fail, and only the load at the save shows them as they were. The
    /// line it held is kept for the end of the action.
    pub(super) fn part_stays_over_action_save(
        &mut self,
        host: &St,
        control: usize,
        child: &St,
        held: &HeldLine,
    ) -> Result<bool, Signal> {
        if !host.borrow().saving_before_action {
            return Ok(false);
        }
        let long_part = self.part_load_unmeasured(host, control, child)?;
        if let Some(filters) = self.link_changed(host, control, child)? {
            // How BC reads this long part is not measured: no held line, main's reads until the next action.
            if long_part {
                let saved = LinkSaved {
                    filters,
                    held: None,
                    long_part,
                };
                child.borrow_mut().link_saved_before_action = Some(saved);
                return Ok(false);
            }
            let mut held = held.clone();
            // BC reads the later line of such a part before the action, so that line is the row read last
            // (`read_later_part_rows_before_action`; here the part is on its new rows by then).
            if self.declares_only_after_get_record(child) && self.part_on_later_row(child)?.is_some() {
                held.last_read = LastRowRead::Shown;
            }
            let held = Some(held);
            child.borrow_mut().link_saved_before_action = Some(LinkSaved {
                filters,
                held,
                long_part,
            });
            return Ok(false);
        }
        if long_part {
            return Ok(false);
        }
        // The skipped reads of a part with a row trigger show in what the trigger does; those of another part only in the row
        // the part holds, as the action ends (`host_action_ended`).
        if self.has_row_trigger(child) {
            assume(Assumption::SubformKeepsShownLine);
        } else if self.load_changes_nothing(child)? {
            return Ok(true);
        }
        let mut c = child.borrow_mut();
        let code_reaches = c.code_reaches;
        c.load_skipped_over_save = Some(SkippedLoad {
            code_reaches,
            made: false,
        });
        Ok(true)
    }

    /// Whether a load of `child`, a part without a row trigger whose link did not change, would leave it as it is: it shows the
    /// first line of its view as that line is stored.
    fn load_changes_nothing(&mut self, child: &St) -> Result<bool, Signal> {
        if child.borrow().cursor != Cursor::Row {
            return Ok(false);
        }
        let rec = self.page_rec(child);
        let shown = rec.borrow().fields.to_vec();
        let stored = self
            .stored_row(&rec)?
            .is_some_and(|row| Self::same_values(&row, &shown));
        Ok(stored && self.rows_from(&rec, -1, 2)?.len() == 1)
    }

    /// [`Session::page_control`] of a part whose page is taken for its `Update` alone ([`updates_a_page`]): the call reads
    /// nothing of the part back, so code has not seen it without a load the save skipped. A procedure of the part that calls
    /// `CurrPage.Update` is an ordinary reach.
    pub(crate) fn updated_part_page(&mut self, page: Value, control: usize) -> Result<Value, Signal> {
        let part = self.page_control(page, control, true)?;
        if let Value::TestPage(p) = &part
            && let Some(skipped) = into_st(p.clone()).borrow_mut().load_skipped_over_save.as_mut()
        {
            skipped.code_reaches += 1;
        }
        Ok(part)
    }

    /// `child` loads now: a load the save before the running action skipped shows no longer, unless page code reached the part
    /// before this one.
    pub(super) fn note_part_loads(child: &St) {
        let mut c = child.borrow_mut();
        let code_reaches = c.code_reaches;
        if let Some(skipped) = c.load_skipped_over_save.as_mut().filter(|s| !s.made) {
            skipped.made = true;
            if skipped.code_reaches != code_reaches {
                assume(Assumption::SubformKeepsShownLine);
            }
        }
    }

    /// The parts of a host with OnFindRecord or OnNextRecord load again after an action, whose own refresh does not read them
    /// (assumed): `r3 A E r3 r5 r3 r1`, on the first line `A E r1 r3 r5 r1`. Main's answer, no load, stays for a part the rule
    /// does not serve and for a link the action itself changed.
    pub(super) fn load_parts_after_action(&mut self, host: &St) -> Result<(), Signal> {
        let parts = {
            let h = host.borrow();
            if !h.open || h.cursor != Cursor::Row || h.draft {
                return Ok(());
            }
            h.parts.clone()
        };
        let mut loaded = Vec::new();
        for (control, child) in &parts {
            let Some(held) = self.part_held_line(host, *control, child)? else {
                continue;
            };
            if Self::stays_as_on_main(child) || self.part_load_unmeasured(host, *control, child)? {
                continue;
            }
            let served = match self.link_changed(host, *control, child)? {
                Some(fresh) => (child.borrow().link_saved_before_action.as_ref())
                    .is_some_and(|saved| same_link_filters(&saved.filters.iter().collect::<Vec<_>>(), &fresh)),
                None => {
                    let probe = Rc::new(RefCell::new(self.page_rec(child).borrow().working_copy()));
                    self.line_after_action(host, &probe, held.blank)?.is_some()
                }
            };
            if served {
                // The line stays the shown one, so without a row trigger of the part nothing shows that it loaded.
                if self.has_row_trigger(child) {
                    assume(Assumption::SubformKeepsShownLine);
                }
                // An Update in the next action of such a host stays refused on a line the test moved to
                // (`refuse_update_in_action`, corpus-pr3123:"LT SL E Tests"/W_SE_t).
                let landed_by_host = child.borrow().landed_by_host;
                self.sync_part(host, *control, child)?;
                child.borrow_mut().landed_by_host = landed_by_host;
                loaded.push(*control);
            }
        }
        self.sync_parts_behind(host, loaded)
    }

    /// A part with OnAfterGetCurrRecord and a filter of several values, the test's or the page's own, loaded by a host read
    /// that passes a record by (`GoToKey`): BC finds from the held line on each of those records and this load does not, so
    /// the record the host arrives on would give neither BC's line nor main's. Main's answer stays for it.
    pub(super) fn note_read_passed_by(&self, host: &St, control: usize, child: &St, moved: bool) {
        if !moved
            || self.part_landing_measured(host, control, child, true)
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

    /// The reload is one the cells hold: the host moved to another record, it runs an action whose save before it changed the
    /// link of `child`, or it stayed and runs an action. That save itself loads the part as main does. An action that itself
    /// changed the link lands the part too: cells X_* of corpus PR 3222, for the parts of their kind.
    pub(super) fn part_landing_measured(&self, host: &St, control: usize, child: &St, link_changed: bool) -> bool {
        let action = host.borrow().running_action.is_some();
        match link_changed {
            _ if host.borrow().saving_before_action => false,
            true => {
                self.host_move_running.is_some()
                    || self.has_link_saved_before_action(child)
                    || action && !Self::stays_as_on_main(child) && self.long_load_measured(host, control, child)
            }
            false => action,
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
            // After a save that changed the link the part does not show the line BC reads here.
            let loaded_by_save = (child.borrow().link_saved_before_action.as_ref()).is_some_and(|l| l.held.is_some());
            if loaded_by_save
                || Self::stays_as_on_main(child)
                || child.borrow().cursor != Cursor::Row
                || self.part_held_line(host, *control, child)?.is_none()
            {
                continue;
            }
            let rec = self.page_rec(child);
            if self.declares_only_after_get_record(child) {
                if child.borrow().refresh.asked() {
                    let _read = self.read_later_part_row(child, false)?;
                }
            } else if self.declares(child, "onaftergetrecord") && self.stored_row(&rec)?.is_none() {
                let probe = Rc::new(RefCell::new(rec.borrow().working_copy()));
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
        // OnAfterGetRecord and with no row trigger; a local observation, not a corpus case). Main's answer stays. That is a move
        // of the host: a link the save before an action changed finds from the shown line (from 200: 250 among 150, 250, 350).
        let curr_record = self.declares(child, "onaftergetcurrrecord");
        let test_moved = matches!(held.last_read, LastRowRead::TestMoved) && self.host_move_running.is_some();
        if host_moved && (matches!(held.last_read, LastRowRead::PassedBy) || test_moved && !curr_record) {
            return Ok(false);
        }
        let rec = self.page_rec(child);
        let probe = Rc::new(RefCell::new(rec.borrow().working_copy()));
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
            true => self.land_part(&probe)?.then_some(LineNow::OfOtherHostRow),
            false => self.line_after_action(host, &probe, held.blank)?,
        };
        let Some(now) = now else {
            return Ok(false);
        };
        // A link the save before an action changed lands as after a move, and reads as after the action it is.
        let after = match self.host_move_running {
            Some(_) => LoadAfter::HostMove,
            None => LoadAfter::Action,
        };
        let Some(load) = self.load_part(host, control, child, &probe, after)? else {
            if child.borrow().line_before_action == LineBeforeAction::UpdateAsked {
                return unsupported(UPDATE_IN_ACTION);
            }
            return Ok(false);
        };
        let (rows, at) = (&load.rows, load.at);
        // The cells of a longer view hold a kept line and a changed link, not a line the action took away.
        if load.long && !matches!(now, LineNow::Kept | LineNow::OfOtherHostRow) {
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
                self.host_move_running.is_some()
                    && from_shown
                    && self.link_by_fields_only(host, control)
                    && self.shown_by_link_alone(child)
                    && Self::moved_back_to_last_line(child, rows.len(), at)
            }
            false => now == LineNow::Kept && rows.len() <= 3 && self.kept_line_reads_pinned(host, child),
        };
        if !pinned {
            assume(Assumption::SubformKeepsShownLine);
        }
        self.read_reloaded_part_rows_around(child, &load, now == LineNow::Kept)?;
        Ok(true)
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
