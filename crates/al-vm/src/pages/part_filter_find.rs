//! A ListPart that serves its rows from OnFindRecord and OnNextRecord, after a TestPart filter (al-runner issue 7476): the
//! client reads the rows again from the first row of the view, and the function controls' first repeated read of each window of a part. The function controls of such a
//! read are `fn_controls.rs`.
//!
//! A ListPart with OnFindRecord, OnNextRecord and both row triggers after a TestPart filter (al-
//! runner issue 7476): it reads again from OnFindRecord(`-`) without the step back of
//! OnNextRecord(-1) (`find_list_part`, `open_read_steps_back`), and runs its function controls once
//! on no row (`part_filter_runs_fn_on_new_line`); each window a part reads skips the function
//! controls at its first repeated read (`part_window_read_starts`). Only on the pinned pages
//! (`FIND_PAGES`, `find_list_part`) after the pinned calls of each rule (`find_part_calls`). Entry
//! points: `find_list_part`, `find_part_calls`, `part_window_read_starts`, `open_read_steps_back`.
//!
//! A linked ListPart without OnAfterGetCurrRecord on a ListPlus that runs modal as a lookup lands from `-` too
//! (`linked_part_lands_at_start`; corpus PR 2906, runner issues 12054 and 12055).

use super::open::first_find_body::bare;
use super::pinned_shape::{PartStep, PinnedPart, TestCall, TreeCall};
use super::*;
use crate::capture::root_local;
use crate::effects::{Lets, every_write, expr_may_change_view, passes_by_var, stmts_keep_local};
use al_builtins::assumptions::{Assumption, assume};
use al_builtins::page_op::PageMethod;
use al_builtins::record_op::RecordOp;
use std::collections::HashSet;

/// The triggers the cells of corpus-pr2922:"LT SLT P5850 Tests" and its sibling codeunits (SelectionFilterLookupTriggers.al) measure on the lookup host, each alone, the four together and the
/// three of Base Application page 5850: each adds its own call and none changes the part's reads or the selection.
const LOOKUP_HOST_TRIGGERS: [&str; 4] = ["oninit", "onopenpage", "onaftergetrecord", "onaftergetcurrrecord"];

/// The same for its linked part, with OnFindRecord and OnNextRecord as a pair. OnAfterGetCurrRecord is measured too, but BC then
/// asks OnFindRecord(`=`) once more after the open and after the filter, which the runner does not (runner issue 11574).
const LOOKUP_PART_TRIGGERS: [&str; 5] = [
    "onfindrecord",
    "onnextrecord",
    "oninit",
    "onopenpage",
    "onaftergetrecord",
];

/// The pages of the pin (PartFilterExpressionControl.al, host 62656 and parts 62653, 62655), see `part_pages_are`: a ListPlus
/// host whose only trigger is OnAfterGetRecord (:278), with fields of Rec and several parts (:261..:270); a ListPart with
/// `Editable = false` (:103) that declares OnFindRecord, OnNextRecord, OnAfterGetRecord, OnAfterGetCurrRecord and, one of
/// them, OnOpenPage (:126); controls over fields of Rec, expressions and page variables, none with a trigger (:111..:114); no
/// SubPageLink (:261) or `"Item No." = field("No.")` (:273), no view; no filter but the link's and filter group 0 (the test's
/// filter; the Periods part sets its own there in OnFindRecord, :135); no page extension, table extension or subscriber.
const FIND_PAGES: PinnedPart = PinnedPart {
    host_type: ir::PageType::ListPlus,
    host_triggers: &["onaftergetrecord"],
    part_triggers: &[
        "onopenpage",
        "onfindrecord",
        "onnextrecord",
        "onaftergetrecord",
        "onaftergetcurrrecord",
    ],
    part_properties: &["editable"],
    part_variable_controls: true,
    part_variable_validate: false,
    part_field_validate_update: false,
    part_expression_controls: true,
    unlinked: true,
    card_part: false,
    view_filter: false,
    sibling_parts: true,
    user_filter: true,
    host_temporary: false,
    part_temporary: false,
};

/// The rule that asks `Session::find_part_calls`.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub(super) enum FindPartAt {
    /// The read after `Filter.SetFilter` (`filter_changed`).
    FilterLanding,
    /// `First()` that reads nothing (`end_move_no_read.rs`).
    First,
    /// `Last()` that reads nothing.
    Last,
    /// The host's `GoToKey` moved: a part without a link is not read again (`parts.rs`).
    HostGoToKey,
    /// The host's `Next` moved: the open read of the part starts at the view's start (`open_read_steps_back`).
    HostNext,
}

/// Whether the argument or receiver `a` is a place `is` names, or its value.
fn holds(a: &ir::Arg, is: &dyn Fn(&ir::Place) -> bool) -> bool {
    match a {
        ir::Arg::Ref(p) => is(p),
        ir::Arg::Value(e) => matches!(bare(e), ir::Expr::Load(p) if is(p)),
    }
}

impl Session {
    /// A ListPart with OnFindRecord, OnNextRecord, OnAfterGetRecord and OnAfterGetCurrRecord reads its rows again after a
    /// TestPart filter with OnFindRecord(`-`), then OnNextRecord(1) to the end of the view or of the window, then the tail of an
    /// open read without the step back of OnNextRecord(-1) (corpus:"TP PF Part Filter Expression"/Periods_FilterOneDay_First_Read
    /// Periods_FilterOneDay_First_Read `filter log` `[P.find(-)=1 P.agr=2 calc=5 P.next=1 P.find(=)=1 P.agcr=1 ]`, corpus:"TP PF Part Filter Expression"/Periods_FilterThreeDays_FirstNextNextNext
    /// Periods_FilterThreeDays `row 1 log` `P.next=3`, corpus:"TP PF Part Filter Expression"/Periods_FilterThenClearFilter_Read `cleared log` a full window
    /// `P.next=19`, corpus:"TP PF Part Filter Expression"/EntriesFind_FilterOneDay_First_Read, corpus:"TP PF Part Filter Expression"/EntriesFind_FilterTwoDays_FirstNextNext). A top-level list
    /// and a part without one of the four triggers are not pinned and keep `=><` (`page_first_row`).
    /// The same part after its host moved reads `=><` and steps back with OnNextRecord(-1), which answers 0 on the first row
    /// of the view (corpus:"TP PF Part Filter Expression"/EntriesFind_FilterOneDay_HostMovesToNextItem `I3 no move log` `F.find(=><)=1 F.agr=2 F.next=2`): that window
    /// starts at the view's start too.
    ///
    /// Every fact the corpus pins is required (`FIND_PAGES`, the `TP PF Host` page, corpus:page:"TP PF Host"): the
    /// test opened the ListPlus host with OpenView (`OpenHost`, corpus:"TP PF Part Filter Expression"/OpenHost); the part declares the four triggers and reads in its
    /// primary key, ascending. The rules that ask this also require the test's calls of their pin (`find_part_calls`). Any
    /// other host, open mode, part or call keeps `=><` and the step back.
    pub(super) fn find_list_part(&self, st: &St) -> Result<bool, Signal> {
        let plain_order = {
            let rec = self.page_rec(st);
            let r = rec.borrow();
            r.key == 0 && r.ascending
        };
        Ok(Self::part_host_opened(st) == Some((true, PageMode::View, false, false))
            && plain_order
            && [
                "onfindrecord",
                "onnextrecord",
                "onaftergetrecord",
                "onaftergetcurrrecord",
            ]
            .iter()
            .all(|t| self.declares(st, t))
            && self.part_pages_are(st, &FIND_PAGES)?)
    }

    /// Whether the test's calls on the host and the part since the host opened, the running one last, are the ones `at` is
    /// pinned for (reads of the part's fields and of its filter stand between them). After `OpenHost`'s `GoToKey` (:338):
    /// - `FilterLanding`: `Filter.SetFilter` as the first call on the part (:361, :681), or after one `SetFilter` and `First`
    ///   (:501, :810 the filter cleared again);
    /// - `First`: after the landing (:363, :683, :718), after the landing, `First` and the landing of a second filter (:812),
    ///   or after the landing, `First` and a host `Next` that moved (:461, :769);
    /// - `Last`: after the landing, `First`, one or more `Next` that moved and one that answered No (:428);
    /// - `HostGoToKey`: the host's `GoToKey` itself, nothing on the part yet (:338);
    /// - `HostNext`: the host's `Next` after the landing and `First` (:766).
    ///
    /// A call on another part of the host, any other call, or a write to the store between two calls is not pinned.
    pub(super) fn find_part_calls(st: &St, at: FindPartAt) -> bool {
        use PageMethod as M;
        use PartStep::{Host, Own, OwnNo};
        use TestCall::{Other, Page};
        const GO: PartStep = Host(Page(M::GoToKey));
        const FILTER: PartStep = Own(Other(M::SetFilter));
        const FIRST: PartStep = Own(Page(M::First));
        let Some(steps) = Self::part_steps(st) else {
            return false;
        };
        match at {
            FindPartAt::FilterLanding => matches!(&steps[..], [GO, FILTER] | [GO, FILTER, FIRST, FILTER]),
            FindPartAt::First => matches!(
                &steps[..],
                [GO, FILTER, FIRST]
                    | [GO, FILTER, FIRST, FILTER, FIRST]
                    | [GO, FILTER, FIRST, Host(Page(M::Next)), FIRST]
            ),
            FindPartAt::Last => match &steps[..] {
                [GO, FILTER, FIRST, moved @ .., OwnNo(Page(M::Next)), Own(Page(M::Last))] => {
                    !moved.is_empty() && moved.iter().all(|c| *c == Own(Page(M::Next)))
                }
                _ => false,
            },
            FindPartAt::HostGoToKey => matches!(&steps[..], [GO]),
            FindPartAt::HostNext => matches!(&steps[..], [GO, FILTER, FIRST, Host(Page(M::Next))]),
        }
    }

    /// Whether the filter the test set on the linked ListPart `st` lands on the first row of the view as in
    /// corpus-pr2906:"LT SFL Tests": each row is read once from the view's start, with no step back (*_Open_FilterOwn_ `log FI`
    /// `IF- Yes 1/I2/1;IR 1/I2/1;IN1=1 1/I2/2;IR 1/I2/2;IN1=0 1/I2/2;`, *_Validate_FilterOther_ the same, *_FilterOwn_Validate_
    /// `log FS` `SF- off;` on a hidden part). The facts of the cells: the host is a ListPlus with triggers of
    /// `LOOKUP_HOST_TRIGGERS`, run modal as a lookup for edit; the part has a SubPageLink of field entries, `Editable = false`
    /// and triggers of `LOOKUP_PART_TRIGGERS`, and shows its rows ascending; neither page has an
    /// extension or a subscriber; the test's calls are those of `calls_of_lookup_cells`. The count of rows does not matter
    /// (corpus-pr2922:"LT R1B CntFNA Tests", corpus-pr2922:"LT R1B CntA Tests"): the part reads one load. Every other landing keeps `=><`; on a part that declares OnFindRecord the host remembers it
    /// (`PageState::part_filter_unmeasured`). A part that cannot tell the two apart keeps `=><` as well (`landing_unseen`).
    pub(super) fn linked_part_lands_at_start(&mut self, st: &St) -> Result<bool, Signal> {
        let (host, control) = Self::tree_root(st);
        let Some(control) = control else {
            return Ok(false);
        };
        let rec = self.page_rec(st);
        let served = self.linked_part_of_lookup(&host, st, control)?
            && rec.borrow().ascending
            && Self::calls_of_lookup_cells(page_of(&self.engine(), &host), &host.borrow().tree_calls)
            && !host.borrow().tree_calls_unknown;
        if served && self.landing_unseen(st, &rec)? {
            return Ok(false);
        }
        if served {
            assume(Assumption::LinkedPartFilterLanding);
        } else if self.declares(st, "onfindrecord") {
            host.borrow_mut().part_filter_unmeasured = true;
        }
        Ok(served)
    }

    /// Whether nothing shows that `st` lands with `=><` and a step back of OnNextRecord(-1) instead of from `-`: OnFindRecord
    /// uses its Which for the find alone and, unless the view is empty (no other trigger runs then), the two end on the same
    /// row and the OnNextRecord and the OnAfterGetRecord that run once more or earlier leave nothing outside the call.
    fn landing_unseen(&mut self, st: &St, rec: &Rec) -> Result<bool, Signal> {
        let engine = self.engine();
        let object = st.borrow().object as usize;
        if !Self::which_only_finds(&engine, st) {
            return Ok(false);
        }
        let probe = Rc::new(RefCell::new(rec.borrow().clone()));
        self.ret_used = true;
        let found = self.record_op(RecordOp::Find, &probe, &mut [Value::Text("=><".into())])?;
        if !matches!(found, Value::Boolean(true)) {
            return Ok(true);
        }
        let leaves_nothing = |name: &str| {
            let mut own = page_of(&engine, st).triggers.iter().filter(|(n, _)| n == name);
            own.all(|(_, routine)| engine.leaves_nothing(object, *routine, Lets::TemporaryWrites))
        };
        Ok(self.on_first_row_of_view(&probe)? && leaves_nothing("onnextrecord") && leaves_nothing("onaftergetrecord"))
    }

    /// Whether the part declares an OnFindRecord that hands its Which only to `Rec.Find` and to event publishers no one
    /// subscribes to, never writes it, and leaves the view of Rec as it is (`keeps_rec_view`; Base Application page 5850's
    /// parts).
    fn which_only_finds(engine: &Engine, st: &St) -> bool {
        let at = st.borrow().object as usize;
        let object = &engine.program.objects[at];
        let mut own = page_of(engine, st).triggers.iter().filter(|(n, _)| n == "onfindrecord");
        let (Some((_, routine)), Some(rec_slot)) = (own.next(), object.rec_slot) else {
            return false;
        };
        let body = object.routines[*routine].body.stmts();
        let is_which = |p: &ir::Place| root_local(p) == Some(0);
        let which_among = |args: &[ir::Arg]| args.iter().filter(|a| holds(a, &is_which)).count();
        let (mut uses, mut handed) = (0, 0);
        al_ir::types::for_each_expr_post(body, &mut |e| {
            uses += usize::from(matches!(e, ir::Expr::Load(p) if is_which(p)));
            al_ir::types::expr_refs(e, &mut |p| uses += usize::from(is_which(p)));
            match e {
                ir::Expr::Builtin {
                    receiver: Some(r),
                    args,
                    ..
                } if holds(r, &|p: &ir::Place| *p == ir::Place::Global(rec_slot)) => handed += which_among(args),
                ir::Expr::Call {
                    object, routine, args, ..
                } if engine.events.silent_publisher(*object, *routine) => handed += which_among(args),
                _ => {}
            }
        });
        uses == handed
            && stmts_keep_local(body, &is_which)
            && Self::keeps_rec_view(engine, (at, rec_slot), body, &mut HashSet::new())
    }

    /// Whether `body` of the page `at.0`, and each procedure of that page it calls, makes no call that may change the view,
    /// filters or marks of Rec (`at.1`; `call_may_change_view`), an event publisher without a subscriber aside, and assigns
    /// Rec nothing but a copy it took of Rec before (`restores_only`).
    fn keeps_rec_view(engine: &Engine, at: (usize, usize), body: &[ir::Stmt], seen: &mut HashSet<usize>) -> bool {
        let is_rec = |p: &ir::Place| *p == ir::Place::Global(at.1);
        let (mut kept, mut called) = (Self::restores_only(body, &is_rec), Vec::new());
        al_ir::types::for_each_expr_post(body, &mut |e| match e {
            ir::Expr::Call { object, routine, .. } if engine.events.silent_publisher(*object, *routine) => {}
            ir::Expr::Call { object, routine, .. } => {
                kept &= !expr_may_change_view(e, &is_rec);
                if *object == at.0 {
                    called.push(*routine);
                }
            }
            _ => kept &= !expr_may_change_view(e, &is_rec),
        });
        let routines = &engine.program.objects[at.0].routines;
        kept && called
            .into_iter()
            .all(|r| !seen.insert(r) || Self::keeps_rec_view(engine, at, routines[r].body.stmts(), seen))
    }

    /// Whether each write of Rec in `body` is `Rec := v` after `v := Rec`, with `v` written by nothing else there and handed
    /// to no call by `var`: the trigger puts back the row it stood on (Base Application page 5850's parts).
    fn restores_only(body: &[ir::Stmt], is_rec: &dyn Fn(&ir::Place) -> bool) -> bool {
        let loads = |value: Option<&ir::Expr>, is: &dyn Fn(&ir::Place) -> bool| {
            matches!(value.map(bare), Some(ir::Expr::Load(p)) if is(p))
        };
        let mut copies: Vec<ir::Place> = Vec::new();
        every_write(body, &mut |p, value| {
            let saves = loads(value, is_rec);
            if saves && !is_rec(p) {
                copies.push(p.clone());
            }
            !is_rec(p) || saves || loads(value, &|v| copies.contains(v))
        }) && copies.iter().all(|c| {
            let is_copy = |p: &ir::Place| p == c;
            every_write(body, &mut |p, value| !is_copy(p) || loads(value, is_rec)) && !passes_by_var(body, &is_copy)
        })
    }

    /// The parts of the page tree of `st` read the row they stand on that such a landing left for later
    /// (`PageState::filter_row_unread`): after two rows or more the part stands on the first one and OnAfterGetRecord ran for
    /// the last one of the load. BC reads the first one as the page closes, by OK, Cancel, the end of the handler or its error
    /// (corpus-pr2922:"LT R1B Call Tests" Call_Ok, Call_Cancel, Call_End, Call_Err). Answers the parts that had it left.
    pub(super) fn read_rows_filter_left(&mut self, st: &St) -> Result<Vec<St>, Signal> {
        let (host, _) = Self::tree_root(st);
        let unread: Vec<St> = {
            let h = host.borrow();
            let parts = h.parts.iter().chain(h.hidden_parts.iter());
            let unread = parts.filter(|(_, p)| std::mem::take(&mut p.borrow_mut().filter_row_unread));
            unread.map(|(_, p)| p.clone()).collect()
        };
        unread.iter().try_for_each(|part| self.read_deferred_row(part))?;
        Ok(unread)
    }

    /// `read_rows_filter_left` as the page closes with `action`. Cancel of a part with OnFindRecord then asks it for the row it
    /// stands on and reads that row again (corpus-pr2922:"LT R1B Call Tests" Call_Cancel `CA[R1 F=:11 R1]`).
    pub(super) fn read_rows_filter_left_at_close(&mut self, st: &St, action: &str) -> Result<(), Signal> {
        for part in self.read_rows_filter_left(st)? {
            if action == "Cancel" && self.declares(&part, "onfindrecord") && self.nav_find(&part, "=")? {
                self.page_trigger(&part, "onaftergetrecord", vec![])?;
            }
        }
        Ok(())
    }

    /// `read_rows_filter_left` as the test's call `call` on the page of `st` starts. A value read, another filter and the call
    /// that closes the page leave the row unread (corpus-pr2922:"LT R1B Call Tests" Call_Value, Call_ValueTwice,
    /// Call_HostValue, Call_Filter2). Before every other call the row is read, so the count of reads stays the one of a landing
    /// from `=><`: no cell measures it.
    pub(super) fn read_rows_filter_left_before(&mut self, st: &St, call: Option<TestCall>) -> Result<(), Signal> {
        let leaves_unread = match call {
            None | Some(TestCall::Read | TestCall::Page(PageMethod::Filter | PageMethod::OK | PageMethod::Cancel)) => {
                true
            }
            Some(TestCall::Other(PageMethod::SetFilter)) => true,
            Some(TestCall::Other(PageMethod::Invoke)) => {
                let (host, _) = Self::tree_root(st);
                let h = host.borrow();
                matches!(&h.tree_calls[..], [.., button, invoke]
                    if invoke.part.is_none() && matches!(button.call, TestCall::Page(PageMethod::OK | PageMethod::Cancel)))
            }
            Some(TestCall::Other(m)) => Self::field_read(m),
            Some(_) => false,
        };
        if !leaves_unread {
            self.read_rows_filter_left(st)?;
        }
        Ok(())
    }

    /// The facts of the pages of `linked_part_lands_at_start`: part `st` is the part control `control` of `host`.
    fn linked_part_of_lookup(&self, host: &St, st: &St, control: usize) -> Result<bool, Signal> {
        let engine = self.engine();
        let triggers_among = |p: &St, names: &[&str]| {
            page_of(&engine, p)
                .triggers
                .iter()
                .all(|(t, _)| names.contains(&t.as_str()))
        };
        Ok(Self::part_host_opened(st) == Some((false, PageMode::Edit, true, true))
            && self.page_type(host) == Some(&ir::PageType::ListPlus)
            && self.page_type(st) == Some(&ir::PageType::Other("listpart".into()))
            && triggers_among(host, &LOOKUP_HOST_TRIGGERS)
            && triggers_among(st, &LOOKUP_PART_TRIGGERS)
            && self.declares(st, "onfindrecord") == self.declares(st, "onnextrecord")
            && (self.declares(st, "onfindrecord") || self.declares(st, "onaftergetrecord"))
            && self.linked_by_fields_only(host, control)
            && flag_denied(&engine, st.borrow().object as usize, "Editable")?
            && self.unextended_unsubscribed(host)
            && self.unextended_unsubscribed(st))
    }

    /// Whether `calls`, the test's calls on the ListPlus `page` and its parts, are calls the cells of
    /// corpus-pr2906:"LT SFL Tests" make before the OK: a value read, a filter set on a part, and a SetValue of a control of
    /// the host that is bound to a page variable. A move, an action or a SetValue of a field has no cell.
    pub(super) fn calls_of_lookup_cells(page: &ir::Page, calls: &[TreeCall]) -> bool {
        calls.iter().all(|c| match c.call {
            TestCall::Read => true,
            TestCall::Page(PageMethod::Filter) | TestCall::Other(PageMethod::SetFilter) => c.part.is_some(),
            TestCall::Write(i) => {
                c.part.is_none() && !c.failed && matches!(page.controls[i].binding, ir::Binding::Var(_))
            }
            TestCall::Other(m) => Self::field_read(m),
            TestCall::Page(_) => false,
        })
    }

    /// A ListPart on a ListPlus host opened for view, neither page with a page extension or an event subscriber (the host and the
    /// parts of corpus:page:"TP PF Host").
    fn part_on_list_plus_view_host(&self, st: &St) -> bool {
        let Some(host) = st.borrow().host.as_ref().and_then(|(h, _)| h.upgrade()) else {
            return false;
        };
        let engine = self.engine();
        let page_type = |p: &St| engine.object_facts[p.borrow().object as usize].page_type.clone();
        page_type(&host) == Some(ir::PageType::ListPlus)
            && host.borrow().mode == PageMode::View
            && page_type(st) == Some(ir::PageType::Other("listpart".into()))
            && self.unextended_unsubscribed(&host)
            && self.unextended_unsubscribed(st)
    }

    /// `find_list_part` with a TestPart filter on the part (filter group 0, `filter.rs`): the open read after a host move then
    /// starts at the view's start (:758 EntriesFind_FilterOneDay_HostMovesToNextItem, the filter `03/16/25` still set). Without a
    /// filter the open read is not pinned to do so and keeps the step back.
    fn find_list_part_filtered(&self, st: &St) -> Result<bool, Signal> {
        Ok(self.page_rec(st).borrow().filters.iter().any(|f| f.group == 0)
            && Self::find_part_calls(st, FindPartAt::HostNext)
            && self.find_list_part(st)?)
    }

    /// A ListPart that a TestPart filter left on no row (pinned for the ListPlus host opened for view of `find_list_part`, where the part shows no blank line; for edit it is not pinned) runs its function
    /// controls once after OnAfterGetCurrRecord there, with OnFindRecord or without (corpus:"TP PF Part Filter Expression"/Entries_FilterAdmitsNoRow_First `filter log`
    /// `[E.agcr=1 calc=1 ]`, corpus:"TP PF Part Filter Expression"/EntriesFind_FilterAdmitsNoRow_First `[F.find(-)=1 F.agcr=1 calc=1 ]`). Nothing reads the
    /// control there, so what it shows is not noted.
    pub(super) fn part_filter_runs_fn_on_new_line(&self, st: &St) -> bool {
        st.borrow().cursor != Cursor::Row && self.part_on_list_plus_view_host(st)
    }

    /// A part starts to read a window. Each window a part reads runs no function control at its first repeated
    /// OnAfterGetRecord, not only the open's (`fn_controls.rs`; corpus:"TP PF Part Filter Expression"/EntriesFind_FilterTwoDays_FirstNextNext
    /// EntriesFind_FilterTwoDays_FirstNextNext `F.agr=4 calc=4` after a TestPart filter, corpus:"TP PF Part Filter Expression"/Entries_FilterTwoDays_FirstNextNext Entries_FilterTwoDays `E.agr=4
    /// calc=4`, corpus:"TP PF Part Filter Expression"/Periods_FilterOneDay_HostMovesToNextItem `I3 no move log` `E.agr=4 calc=8 ... F.agr=4` after the host moved).
    pub(super) fn part_window_read_starts(&self, st: &St) {
        let mut s = st.borrow_mut();
        if s.host.is_some() {
            s.fn_open_skipped = false;
        }
        s.find_window_at_view_start = s.landed_from_view_start;
    }

    /// Whether the open read of a list that serves its rows from OnFindRecord and OnNextRecord, having read `rows` rows to the
    /// end of the view, reads its first row again before the step back. A view of one row is not read again before
    /// OnNextRecord(-1) (corpus:"LT AI List Navigation Order"/Next_OneRow_Nav `F:=><=Yes;R:R1001;N:1=0;N:-1=0`,
    /// corpus:"LT AI List Navigation Order"/Next_OneRow_NavCurr; testpage/corpus:"LT AN TestPage Tests"/An11_DeleteOnlyRow
    /// `F=><>A;RA;N1>0A;N-1>0A;`); two rows are (corpus:"LT AI List Navigation Order"/Next_TwoRows_Nav). So is the first row
    /// of a window found with OnFindRecord(`-`) after a TestPart filter in a part with OnAfterGetCurrRecord
    /// (corpus:"TP PF Part Filter Expression"/Periods_FilterThreeDays_FirstNextNextNext `P.agr=5` for three rows). The
    /// measured unlinked part without that trigger is not (`unlinked_part.rs`, corpus PR 2107 NoRowHostNeighbors.al:569,
    /// :666 `F:-=Yes;R:R2;N:1=1;R:R3;N:1=0;`): only those two paths land from the view's start.
    pub(super) fn open_read_reads_first_again(&self, st: &St, rows: usize) -> bool {
        rows > 1 && !self.landing_reads_rows_once(st)
    }

    /// Whether the landing that runs now reads each row of the view once and not the first one again: it started at the
    /// view's start, in a part without OnAfterGetCurrRecord (`open_read_reads_first_again`; a part without OnFindRecord too,
    /// corpus-pr2906:"LT SFL Tests" Page_SetSelectionFilter_PlainNoCurr_Open_FilterOwn_ShptRow_InvRow `log FI`
    /// `IR 1/I2/1;IR 1/I2/2;`).
    pub(super) fn landing_reads_rows_once(&self, st: &St) -> bool {
        st.borrow().landed_from_view_start && !self.declares(st, "onaftergetcurrrecord")
    }

    /// The step back of the open read of a list that serves its rows from OnNextRecord: OnNextRecord(-1) after the first row
    /// is put back; whether it moved. A window found with OnFindRecord(`-`) after a TestPart filter starts at the first row of
    /// the view and asks nothing (`find_list_part`; :356 `P.next=1` for a view of one row).
    pub(super) fn open_read_steps_back(&mut self, st: &St, moved_open: bool) -> Result<bool, Signal> {
        let from_start = st.borrow().landed_from_view_start;
        let stepped_back = !from_start && self.declares(st, "onnextrecord") && self.nav_next(st, -1)?;
        if !stepped_back && !moved_open && self.find_list_part_filtered(st)? {
            st.borrow_mut().find_window_at_view_start = true;
        }
        Ok(stepped_back)
    }
}
