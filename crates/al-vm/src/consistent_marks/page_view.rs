//! A guarded `Codeunit.Run` from a page action whose record argument is the Rec of a List or Document page itself, with the
//! page's SourceTableView filter in filter group 2: the Ends and PlainCommit cells of corpus PR 1622
//! (errors/ConsistentGuardedRunPageConst.al, codeunit 99562, :690-:1200; not yet in the pinned corpus), run through the
//! assumption `guarded-run-consistent-page-view`. Owns the page's view mark on `RecordState` (`PageViewMark`): where it is set
//! (the opens of corpus PR 1622 and of corpus PR 1709, `page_view_open`), the group-0 filters the page's open and the
//! TestPage filters leave, the copies that keep it, the record methods that end it, and the code a test page's Invoke gives
//! the error the run end raises. Every other shape gets main's result.
//!
//! Entry points: `Session::mark_page_view` and `page_view_opened` (by the page open), `page_view_group0_kept` and
//! `page_view_group0_follow` (by the TestPage filter), `page_view_into_variant` (by the copy for a Variant parameter),
//! `page_view_copied` (by `Record.Copy`), `page_view_ended` (by `record_op_inner`), `Session::page_view_arg` and
//! `Session::page_view_run_end` (by `Session::guarded_run_end_marks`), `Session::page_rec_facts` (by the posting preview,
//! `preview_args.rs`), `Session::page_view_action_code` (by the test page's action invoke). The page view facts are
//! `page_view_arg`, also read by the `guarded-run-consistent-arg` check of the end path (`ArgFacts::end_measured`).

use super::page_args::PageArgShape;
use super::{ArgFacts, ArgFilter, ArgTable, MarkState, RunArg, RunEnd, RunStart};
use crate::Session;
use crate::pages::PageRunCall;
use crate::pages::{PageState, page_of};
use crate::records::Rec;
use al_builtins::assumptions::{Assumption, assume};
use al_builtins::filter::FieldFilter;
use al_builtins::native::{AlError, ExceptionKind, Signal};
use al_builtins::record_op::RecordOp;
use al_builtins::value::{PageView, PageViewMark, PageViewOpen, RecordState, RtType, Value};
use std::cell::RefCell;
use std::rc::Rc;

/// The code a test page's Invoke gives the error (`TestWrapped:CSide`, the Ends cells :690-:1185).
const ACTION_CODE: &str = "TestWrapped:CSide";

impl Session {
    /// The page object is a List or a Document page (the cells' pages, :88-:360) that no page extension extends.
    fn page_view_page(&self, object: usize) -> bool {
        let list_or_document = matches!(
            self.engine.object_facts[object].page_type,
            Some(al_ir::PageType::List | al_ir::PageType::Document)
        );
        let page = self.engine.program.objects[object].page.as_ref();
        list_or_document && page.is_some_and(|p| p.extensions.is_empty())
    }

    /// The page object is a Document page that no page extension extends (the pages of corpus PR 1709, :412-:632).
    fn page_view_document(&self, object: usize) -> bool {
        self.page_view_page(object) && self.engine.object_facts[object].page_type == Some(al_ir::PageType::Document)
    }

    /// The facts of the page's view mark on `rec` that the posting preview cells read (`preview_args.rs`); `None` when `rec`
    /// holds no mark.
    pub(super) fn page_rec_facts(&self, rec: &Rec) -> Option<PageRecFacts> {
        let r = rec.borrow();
        let mark = r.page_view.0.as_ref()?;
        let kept = same_filters(&mark.group2, &group(&r, 2)) && same_filters(&mark.group0.borrow(), &group(&r, 0));
        Some(PageRecFacts {
            open: mark.open,
            page_rec: set_on(mark, rec),
            through_variant: r.page_view.1,
            document: self.page_view_document(mark.page as usize),
            kept,
            test_filters: mark.test_filters.borrow().clone(),
            action: self.page_action_frame(mark.open_id).is_some(),
        })
    }

    /// How the page `st` was opened, when the open is one a probe measured with this page's type: the test's own OpenView of
    /// a List or Document page (corpus PR 1622, every cell :588-:638), or of a Document page the test's own OpenEdit (corpus
    /// PR 1709, ConsistentGuardedRunPreviewArgs.al, the InvoiceTpFilter and Post cells) or a `Page.Run(Page, Record)` from AL
    /// code that a `TestPage.Trap()` caught (the other Doc cells). `test_open` is whether the test opened the page itself,
    /// `with_record` whether a record was handed to the open, `sub_view` whether a sub-page view was.
    fn page_view_open(
        &self,
        st: &Rc<RefCell<PageState>>,
        test_open: bool,
        with_record: bool,
        sub_view: bool,
    ) -> Option<PageViewOpen> {
        let s = st.borrow();
        let object = s.object as usize;
        let document = self.page_view_document(object);
        let trapped =
            s.caught_by_trap && s.trapped_run == Some(PageRunCall::StaticWithRecord) && !s.modal && s.host.is_none();
        match (test_open, with_record, sub_view) {
            (true, false, false) if s.test_open_view() && self.page_view_page(object) => {
                Some(PageViewOpen::TestOpenView)
            }
            (true, false, false) if s.test_open_edit() && document => Some(PageViewOpen::TestOpenEdit),
            (false, true, false) if trapped && document => Some(PageViewOpen::RunTrapped),
            _ => None,
        }
    }

    /// The page just applied its SourceTableView to `rec` (`page_open`): marks it with its group-2 filters when the page was
    /// opened in a measured way (`page_view_open`). Every open takes a new open id, so a mark of an earlier open never
    /// matches the page again.
    pub(crate) fn mark_page_view(
        &mut self,
        st: &Rc<RefCell<PageState>>,
        (test_open, with_record, sub_view): (bool, bool, bool),
        rec: &Rec,
    ) {
        self.pages.page_opens += 1;
        let open_id = self.pages.page_opens;
        st.borrow_mut().open_id = open_id;
        let object = st.borrow().object as usize;
        let Some(open) = self.page_view_open(st, test_open, with_record, sub_view) else {
            return;
        };
        let mut r = rec.borrow_mut();
        let (group0, group2) = (group(&r, 0), group(&r, 2));
        r.page_view = PageViewMark(
            Some(Rc::new(PageView {
                page: object as u32,
                open_id,
                group2,
                open,
                group0: RefCell::new(group0),
                test_filters: RefCell::new(Vec::new()),
                origin: Rc::downgrade(rec),
            })),
            false,
        );
    }

    /// The argument of the guarded run `start` (`facts` as it ends) in the cells' page view shape (Page_OrderDirect_Fails
    /// :1125, Page_OrderCardDirect_Fails :1170; the copy cells :675-:1110 are the ones this gate leaves out): the
    /// database Rec of a List or Document page without an extension itself, opened with OpenView, whose view filter is
    /// still the one the page set, run from that page's OnAction through one codeunit method (`run_by_action_method`), with
    /// no guarded run started inside, the argument left as it was, its table named by no mark and every mark set by a
    /// database variable other than it. `guarded_run_end_marks` takes it once, for `page_view_run_end` and
    /// `ArgFacts::end_measured`.
    pub(super) fn page_view_arg(&self, start: &RunStart, facts: &ArgFacts) -> bool {
        let RunArg::Record {
            table,
            temporary: false,
            filter: ArgFilter::Page(PageArgShape::PageView),
        } = facts.arg
        else {
            return false;
        };
        let Some(arg) = start.arg_record else {
            return false;
        };
        let Some(mark) = arg.rec.borrow().page_view.0.clone() else {
            return false;
        };
        if mark.open != PageViewOpen::TestOpenView {
            return false;
        }
        // The argument is the page's Rec itself, which the action method got as its parameter (`OrderDirect` :484). A
        // `Record.Copy` of it (:475, :486) is measured only as a local of that method made in that method, which this gate
        // cannot tell from a global copy made in an earlier call; it keeps main's result.
        let is_page_rec = mark.origin.upgrade().is_some_and(|o| Rc::ptr_eq(&o, &arg.rec));
        let view_kept = same_filters(&mark.group2, &group(&arg.rec.borrow(), 2));
        // The marked table is another one (GPC M), marked by a database variable that is not the argument.
        let marks = facts.table == ArgTable::Unmarked && facts.database_set;
        !start.runs_inside
            && facts.kept
            && marks
            && is_page_rec
            && view_kept
            && self.run_by_action_method(mark.open_id, start.caller_frame, table)
            && self.page_view_page(mark.page as usize)
    }

    /// The end of a guarded run in the cells' shape: `Some` with the result when the shape is measured, `None` to keep
    /// main's result. `page_view` is `page_view_arg`; `top_level` is whether no other guarded run runs; `no_commit` whether
    /// nothing committed since the start.
    pub(super) fn page_view_run_end(
        &mut self,
        start: &RunStart,
        page_view: bool,
        end: RunEnd,
        after: &[(u32, MarkState)],
        top_level: bool,
        no_commit: bool,
    ) -> Option<Option<Signal>> {
        let run_shape = top_level && no_commit && start.marks.is_empty() && matches!(after, [(_, MarkState::Marked)]);
        if !(run_shape && page_view) {
            return None;
        }
        match end {
            // Ends :690: the run does not return; the error names GPC M.
            RunEnd::Succeeded => {
                assume(Assumption::GuardedRunConsistentPageView);
                let mut e = self.inconsistent_error(after[0].0 as usize);
                if let Signal::Error(err) = &mut e {
                    err.exception = ExceptionKind::ConsistentPageViewEnd;
                }
                Some(Some(e))
            }
            // PlainCommit :705: the run returns false with the Commit's error (code DB:TableInConsistent).
            RunEnd::Failed("DB:TableInConsistent") => {
                assume(Assumption::GuardedRunConsistentPageView);
                Some(None)
            }
            _ => None,
        }
    }

    /// The cells' call path (:117-:121, :464-:486): the OnAction trigger of the page open `open_id` calls a codeunit method
    /// with no attribute and one parameter, a `var` Record of the run argument's table `table` (`RunCopy(var PageRec:
    /// Record "GPC Z")` :466), and that method calls `Codeunit.Run` (its frame is `caller_frame - 1`).
    fn run_by_action_method(&self, open_id: u64, caller_frame: usize, table: u32) -> bool {
        let Some(action) = self.page_action_frame(open_id) else {
            return false;
        };
        let method = action + 1;
        let (Some(&object), Some(call)) = (self.frames.get(method), self.call_stack.get(method)) else {
            return false;
        };
        let object = &self.engine.program.objects[object];
        let routine = &object.routines[call.routine];
        caller_frame == method + 1
            && self.call_stack.len() == self.frames.len()
            && object.kind == al_ir::ObjKind::Codeunit
            && !call.event
            && !routine.is_trigger
            && routine.attributes.is_empty()
            && routine.by_var == [true]
            && routine
                .locals
                .first()
                .is_some_and(|p| p.ty == RtType::Record(table, false))
    }

    /// The code a test page's Invoke gives `e` from action `idx`: `TestWrapped:CSide` for the error a page view run end
    /// raised from an action of the page itself (Ends :690-:1185), `TestWrapped:Permission` for the read denial the read gate
    /// marks (`permission_triggers::wraps_granted_read`), `fallback`'s code (main's) for every other error.
    pub(crate) fn page_view_action_code(
        &self,
        st: &Rc<RefCell<PageState>>,
        idx: usize,
        e: &AlError,
        fallback: fn(&str, &str) -> String,
    ) -> String {
        let object = st.borrow().object as usize;
        let own_action = page_of(&self.engine, st).controls[idx].owner.is_none();
        let raised = e.exception == ExceptionKind::ConsistentPageViewEnd && e.code == "DB:TableInConsistent";
        if raised && own_action && self.page_view_page(object) {
            return ACTION_CODE.into();
        }
        let on_action = page_of(&self.engine, st).controls[idx].trigger("onaction").is_some();
        if crate::permission_triggers::wraps_granted_read(e, on_action) {
            return "TestWrapped:Permission".into();
        }
        fallback(&e.code, &e.message)
    }
}

/// The facts of a page's view mark on a record (`Session::page_rec_facts`).
#[derive(Clone, PartialEq, Eq, Debug)]
pub(super) struct PageRecFacts {
    /// How the page was opened.
    pub(super) open: PageViewOpen,
    /// The record is the page's Rec itself, not a `Record.Copy` of it.
    pub(super) page_rec: bool,
    /// The record holds the mark through a Variant parameter's copy of the page's Rec (`PageViewMark`'s `bool`).
    pub(super) through_variant: bool,
    /// The page is a Document page without a page extension (`page_view_document`).
    pub(super) document: bool,
    /// The record's group-2 filters are the page's view and its group-0 filters the ones the page's open and the TestPage
    /// filters left (`PageView::group0`).
    pub(super) kept: bool,
    /// The fields of the TestPage filters among the group-0 filters (`PageView::test_filters`).
    pub(super) test_filters: Vec<usize>,
    /// An action of that page's open is the last page trigger running (`page_action_frame`).
    pub(super) action: bool,
}

/// Whether the record method ends the page's view mark: Reset, SetView, Clear, CopyFilters, and a SetRange or SetFilter in
/// filter group 2 (`filter_group` is the record's current filter group).
pub(crate) fn page_view_ended(method: RecordOp, filter_group: i32) -> bool {
    match method {
        RecordOp::Reset | RecordOp::SetView | RecordOp::Clear | RecordOp::CopyFilters => true,
        RecordOp::SetRange | RecordOp::SetFilter => filter_group == 2,
        _ => false,
    }
}

/// The mark a `Record.Copy` from a record holding `from` leaves on `target`, which holds `own`: `from`'s mark comes over,
/// with whether `from` holds it through a Variant parameter's copy, except onto the page's Rec that mark was set on, which
/// keeps its own. A copy made before a Reset, SetView, Clear or
/// assignment ended the Rec's view does not put the view back (`Saved.Copy(Rec); Rec.Reset(); Rec.Copy(Saved)`): no probe
/// measured that, so it keeps main's result.
pub(crate) fn page_view_copied(from: &PageViewMark, target: &Rec, own: &PageViewMark) -> PageViewMark {
    match &from.0 {
        Some(m) if set_on(m, target) => PageViewMark(own.0.clone(), own.1),
        m => PageViewMark(m.clone(), from.1),
    }
}

/// The by-value copy `copy` of the record `from` for a Variant parameter of a procedure or an event publisher keeps the page's
/// view mark `from` holds: the posting preview hands the page's Rec on that way, through Variant parameters, to a subscriber
/// that takes a `Record.Copy` of it (corpus PR 1709, ConsistentGuardedRunPreviewArgs.al `GRV YesNo.Preview` to
/// `GRV YesNo.OnRunPreview`, the Doc cells :2191-:2326). The copy holds it through a Variant parameter (`PageViewMark`'s
/// `bool`) when `from` is the page's Rec itself or holds it that way: the cells hand the page's Rec by `var` to
/// `GRV YesNo.Preview`, which passes it to the Variant parameter of `GRV Preview.Preview`. The copy is not the page's Rec,
/// so the page view entry, which needs the Rec itself (`page_view_arg`), does not take it.
pub(crate) fn page_view_into_variant(from: &Rec, copy: &Value) {
    let Value::Record(c) = copy else {
        return;
    };
    let f = from.borrow();
    let page_rec = f.page_view.0.as_ref().is_some_and(|m| set_on(m, from));
    c.borrow_mut().page_view = PageViewMark(f.page_view.0.clone(), page_rec || f.page_view.1);
}

/// The page `st` ran its OnOpenPage: the group-0 filters of its Rec `rec` (`None`: a page without a source table), as
/// the open left them, are the page's (`PageView::group0`).
pub(crate) fn page_view_opened(st: &Rc<RefCell<PageState>>, rec: Option<&Rec>) {
    let Some(rec) = rec else {
        return;
    };
    let open_id = st.borrow().open_id;
    let this_open = rec.borrow().page_view.0.as_ref().is_some_and(|m| m.open_id == open_id);
    page_view_group0_follow(rec, this_open, None);
}

/// Whether the group-0 filters of `rec`, which holds a page's view mark, are the page's (`PageView::group0`). Taken before
/// a TestPage filter changes them, for `page_view_group0_follow`.
pub(crate) fn page_view_group0_kept(rec: &Rec) -> bool {
    let r = rec.borrow();
    r.page_view
        .0
        .as_ref()
        .is_some_and(|m| same_filters(&m.group0.borrow(), &group(&r, 0)))
}

/// The page's open or a TestPage filter on the field `test_field` (`kept`, `page_view_group0_kept` before it) changed the
/// group-0 filters of the page's Rec `rec`: they are the page's again. Without `kept` the mark keeps its earlier filters,
/// which no longer match.
pub(crate) fn page_view_group0_follow(rec: &Rec, kept: bool, test_field: Option<usize>) {
    let r = rec.borrow();
    if let (Some(m), true) = (r.page_view.0.as_ref(), kept) {
        *m.group0.borrow_mut() = group(&r, 0);
        m.test_filters.borrow_mut().extend(test_field);
    }
}

/// The record's filters in filter group `g`.
/// The page view mark `m` was set on the page's Rec `rec` itself (`PageView::origin`).
fn set_on(m: &PageView, rec: &Rec) -> bool {
    std::ptr::eq(m.origin.as_ptr(), Rc::as_ptr(rec))
}

fn group(r: &RecordState, g: i32) -> Vec<FieldFilter> {
    r.filters.iter().filter(|f| f.group == g).cloned().collect()
}

/// The same filters in the same order.
fn same_filters(a: &[FieldFilter], b: &[FieldFilter]) -> bool {
    a.len() == b.len() && a.iter().zip(b).all(|(a, b)| same_filter(a, b))
}

/// The same filter: field, group and expression, values by identity.
fn same_filter(a: &FieldFilter, b: &FieldFilter) -> bool {
    a.field == b.field && a.group == b.group && a.expr.identical(&b.expr)
}
