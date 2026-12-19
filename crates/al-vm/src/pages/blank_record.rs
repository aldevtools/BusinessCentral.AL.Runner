//! A page over an empty view: whether it lands on a blank record, how often, what it shows afterwards, and what the test
//! can call on it (al-runner issue 6924, corpus PR 2392 and corpus branch p1219-probe-train, tests/al-language/pages/
//! newrecord-blank-row-shapes; assumptions `blank-record-landing`, `new-record-error-held`, `new-record-abort`).
//! This module owns `PageState::no_row` and every rule about it; `open/landing.rs` (open and filter), `rows.rs` (First) and
//! `dirty_step.rs` (the test's calls) reach it through `land_over_empty_view`, `first_on_no_row` and `call_on_held`.
//!
//! - `NoRow`: `Off` (a row, the new-row line, or no landing ran), `Blank` (one quiet landing ran: the fields read blank), `Held`
//!   (OnNewRecord raised `Dialog`, the open returned ok, the error is the last error).
//! - `facts`, `LANDINGS`: how often BC runs the landing for a page; `main_runs`: what main ran, so a shape no cell measured
//!   keeps main's count (`measured`).
use super::open::{Landing, RepeaterLine};
use super::pinned_shape::TestCall;
use super::*;
use al_builtins::page_op::PageMethod;

/// What a page shows when its view holds no row.
#[derive(Clone, Copy, Debug, Default, PartialEq, Eq)]
pub enum NoRow {
    /// A row or the new-row line is shown, or no landing ran.
    #[default]
    Off,
    /// One quiet landing ran; the fields read blank (a Card: not editable; a list: the repeater's Editable).
    Blank,
    /// OnNewRecord raised `Dialog`: the error is the last error, the page holds no record and takes no insert.
    Held,
}

/// Why the landing runs: the open, a read after a test filter, or First on a blank record.
#[derive(Clone, Copy, PartialEq, Eq)]
pub(in crate::pages) enum Cause {
    Open,
    Filter,
    First,
}

#[derive(Clone, Copy, PartialEq, Eq)]
enum Kind {
    /// Card, Document, or ListPlus without a repeater.
    Card,
    List,
    Worksheet,
    /// ListPlus with a repeater.
    ListPlus,
}

/// The facts of a page the landing rules read.
struct Facts {
    kind: Kind,
    mode: PageMode,
    editable: bool,
    repeater: RepeaterLine,
    insert: bool,
    new_line: bool,
    /// Main's `repeater_says_editable`: the repeater declares Editable with anything but the literal true.
    repeater_declares_editable: bool,
}

/// How often BC runs OnNewRecord at the landing over an empty view, by page: (kind, also when opened for view, repeater, InsertAllowed
/// (None: any), runs, pin). Corpus PR 2392 file:line are in the entries of `blank-record-landing`; cells of the branch p1219-probe-train.
const LANDINGS: &[(Kind, bool, RepeaterLine, Option<bool>, u8)] = &[
    (Kind::Card, false, RepeaterLine::Free, None, 1), // TestBlankRowCardPlain, BRY C0_*_Quiet_*
    (Kind::List, false, RepeaterLine::Free, Some(true), 2), // TestBlankRowListPlain, BRY LFind_PageRun_Quiet_First
    (Kind::List, false, RepeaterLine::Free, Some(false), 1), // TestBlankRowListInsertNotAllowed, BRY LNIT_PageRun_*_Quiet_First
    (Kind::List, false, RepeaterLine::Denied, None, 1), // TestBlankRowListEditableLiteralFalse, BRY LNIF_OpenEdit_*, LDen_*
    (Kind::Worksheet, true, RepeaterLine::Free, Some(true), 2), // TestBlankRowWorksheetPlain, BRY W0_*_Quiet_*
    (Kind::Worksheet, true, RepeaterLine::Free, Some(false), 1), // BRY WNIT_OpenView_*_Quiet_First
    (Kind::Worksheet, true, RepeaterLine::Denied, None, 1), // TestBlankRowWorksheetEditableLiteralFalse, BRY WNIF_*, WDen_*
    (Kind::ListPlus, false, RepeaterLine::Free, Some(true), 2), // TestBlankRowListPlusPlain, BRY XFind_PageRun_Quiet_First
    (Kind::ListPlus, false, RepeaterLine::Free, Some(false), 1), // TestBlankRowListPlusInsertNotAllowed
    (Kind::ListPlus, false, RepeaterLine::Denied, None, 1),     // TestBlankRowListPlusEditableLiteralFalse
];

/// BC's count for `f`: `Some(0)` for a page that is not editable as a whole (TestBlankRow*PageEditableFalse,
/// BRY CPgEd_*), the `LANDINGS` row, `None` for a shape no row names (also a two-run row without the new-row line).
fn bc_runs(f: &Facts) -> Option<u8> {
    if !f.editable {
        return Some(0);
    }
    let view = f.mode == PageMode::View;
    let runs = LANDINGS
        .iter()
        .find(|(k, v, r, i, _)| *k == f.kind && (!view || *v) && *r == f.repeater && i.is_none_or(|i| i == f.insert))?
        .4;
    (runs < 2 || f.new_line).then_some(runs)
}

/// What main ran for `f`: the branch chain of `page_first_row_from` before this module (`new_line`, `runs_on_blank_record`,
/// `list_without_line_on_empty_view`). First on a blank record ran nothing.
fn main_runs(f: &Facts, cause: Cause) -> u8 {
    let edit = f.mode == PageMode::Edit;
    let card = f.kind == Kind::Card;
    if cause == Cause::First {
        0
    } else if f.new_line && !card {
        2
    } else if edit
        && (card
            || (f.kind == Kind::Worksheet && !f.insert && !f.repeater_declares_editable)
            || (f.kind == Kind::List && f.repeater == RepeaterLine::Denied && !f.new_line))
    {
        1
    } else {
        0
    }
}

impl Session {
    /// The landing of a page over an empty view (`Ok(true)`: it ran or BC runs none, the caller reads the expressions;
    /// `Ok(false)`: main's later branches follow). A shape BC's count of which no cell measures lands main's count.
    pub(super) fn land_over_empty_view(&mut self, st: &St, cause: Cause) -> Result<bool, Signal> {
        let Some(f) = self.facts(st)? else {
            return Ok(false);
        };
        let main = main_runs(&f, cause);
        let measured = self.blank_row_measured(st);
        let served = bc_runs(&f).filter(|bc| *bc == main || measured);
        let runs = served.unwrap_or(main);
        if runs == 0 {
            return Ok(served.is_some());
        }
        let held = self.land_blank_record(st, cause, served.is_some() && measured)?;
        if runs == 1 || held {
            st.borrow_mut()
                .set_no_row(if held { NoRow::Held } else { NoRow::Blank });
        } else {
            self.second_new_line_landing(st)?;
        }
        if served.is_some_and(|bc| bc != main) && self.landing_dispatches_a_body(st) {
            al_builtins::assumptions::assume(al_builtins::assumptions::Assumption::BlankRecordLanding);
        }
        Ok(true)
    }

    /// The facts of a top-level page this module owns; `None`: a part, a lookup, a tree, a page without source, DelayedInsert,
    /// an Unknown repeater, the failed-step line, another page type or mode: main's later branches follow.
    fn facts(&mut self, st: &St) -> Result<Option<Facts>, Signal> {
        let object = st.borrow().object as usize;
        let (mode, top_level, lookup, new_line, failed_step) = {
            let s = st.borrow();
            (s.mode, s.host.is_none(), s.lookup, s.new_line, s.failed_step.is_some())
        };
        let page_type = self.engine.object_facts[object].page_type.clone();
        let list = self.is_list(st);
        let kind = match page_type {
            Some(al_ir::PageType::Card | al_ir::PageType::Document) if !list => Kind::Card,
            Some(al_ir::PageType::ListPlus) if !list => Kind::Card,
            Some(al_ir::PageType::List) if list => Kind::List,
            Some(al_ir::PageType::Worksheet) if list => Kind::Worksheet,
            Some(al_ir::PageType::ListPlus) => Kind::ListPlus,
            _ => return Ok(None),
        };
        let mode_lands = mode == PageMode::Edit || (mode == PageMode::View && kind == Kind::Worksheet);
        if !top_level
            || lookup
            || !mode_lands
            || (new_line && failed_step)
            || !self.has_source(st)
            || self.tree_indentation(st).is_some()
            || (kind != Kind::Card && self.page_property_true(st, "DelayedInsert"))
        {
            return Ok(None);
        }
        let repeater = self.repeater_line(st)?;
        if repeater == RepeaterLine::Unknown {
            return Ok(None);
        }
        let insert = kind == Kind::Card || !flag_denied(&self.engine(), object, "InsertAllowed")?;
        Ok(Some(Facts {
            kind,
            mode,
            editable: self.editable_as_a_whole(st),
            repeater,
            insert,
            new_line,
            repeater_declares_editable: self.repeater_says_editable(st),
        }))
    }

    /// The facts the cells hold beyond the page's own: no part control, and a record handed over with no filter or with filters on
    /// Integer fields only (BRY *_HandedFilter*Blank). A page outside them lands main's count.
    fn blank_row_measured(&self, st: &St) -> bool {
        let engine = self.engine();
        let part_free = st.borrow().parts.is_empty()
            && !page_of(&engine, st)
                .controls
                .iter()
                .any(|c| c.kind == ir::ControlKind::Part);
        let rec = self.page_rec(st);
        let rec = rec.borrow();
        let table = engine.program.objects[rec.table as usize]
            .id
            .and_then(|id| self.table_def(id));
        part_free
            && rec.filters.iter().all(|f| {
                table
                    .as_ref()
                    .and_then(|t| t.fields.get(f.field))
                    .is_some_and(|d| d.ty == RtType::Integer)
            })
    }

    /// One landing of the blank record: OnFindRecord's record re-initialized, OnNewRecord and its followers. `true`: OnNewRecord
    /// raised an error that is held. An error of the page's own OnNewRecord is held or aborts only when `serve` (the shape and its
    /// facts are measured); every other error keeps main's refusal.
    fn land_blank_record(&mut self, st: &St, cause: Cause, serve: bool) -> Result<bool, Signal> {
        self.pages.failed_trigger = None;
        match self.land_on_new_line_staged(st, false) {
            Ok(Landing::Done) => Ok(false),
            Ok(Landing::NewRecordFailed(e)) => self.hold_or_abort(st, cause, serve, e),
            Ok(Landing::NewRecordEventFailed(e) | Landing::StampFailed(e)) => {
                Self::refuse_empty_view_landing_error(Err(Signal::Error(e))).map(|()| false)
            }
            Err(e) => Self::refuse_empty_view_landing_error(Err(e)).map(|()| false),
        }
    }

    /// What an error `e` of the landing's OnNewRecord does, by the facts the cells measure: the page's own trigger raised it (not an
    /// extension's: the frame ends at the page's body), and RunModal reads OnFindRecord twice in BC and once here.
    /// `Dialog` (`Error(text)`, `Error('')`, `Error(ErrorInfo)`): held, the open succeeds, the code is `Dialog:TargetInvocation`
    /// (TestBlankRowWorksheetEditableLiteralFalse ErrorText cells, BRY *_ErrorText_*). `TestField` at the open ends the page: the
    /// test's OpenEdit raises `Page <name> has to close.` with the code `FormAbort:TestField`, RunModal raises the TestField error
    /// with the code `ClientPageAbort:FormAbort`. A TestField after a filter or on First, a page with a Caption and every other
    /// route keep main's refusal (the cells end the test there, nothing is assertable).
    fn hold_or_abort(
        &mut self,
        st: &St,
        cause: Cause,
        serve: bool,
        e: Box<al_builtins::native::AlError>,
    ) -> Result<bool, Signal> {
        let object = st.borrow().object as usize;
        let own = self
            .pages
            .failed_trigger
            .as_ref()
            .is_some_and(|(o, n)| *o as usize == object && n == "onnewrecord");
        let modal_find = st.borrow().modal && self.declares(st, "onfindrecord");
        if !(serve && own) || modal_find {
            return Self::refuse_empty_view_landing_error(Err(Signal::Error(e))).map(|()| false);
        }
        let (modal, page_run, test_page) = {
            let s = st.borrow();
            (
                s.modal,
                s.page_run.is_some(),
                s.opened_by_test && !s.lookup && s.host.is_none(),
            )
        };
        match e.code.as_str() {
            "Dialog" => {
                let mut e = *e;
                e.code = "Dialog:TargetInvocation".into();
                self.hold_error(e)?;
                al_builtins::assumptions::assume(al_builtins::assumptions::Assumption::NewRecordErrorHeld);
                Ok(true)
            }
            "TestField" if cause == Cause::Open && modal && !page_run => {
                let mut abort = *e;
                abort.code = "ClientPageAbort:FormAbort".into();
                Err(self.abort_landing(st, Signal::Error(Box::new(abort))))
            }
            "TestField" if cause == Cause::Open && test_page && !modal && !self.has_caption(object) => {
                match self.page_close_for_permission(object) {
                    Signal::Error(mut abort) => {
                        abort.code = "FormAbort:TestField".into();
                        Err(self.abort_landing(st, Signal::Error(abort)))
                    }
                    other => Err(other),
                }
            }
            _ => Self::refuse_empty_view_landing_error(Err(Signal::Error(e))).map(|()| false),
        }
    }

    /// The page is gone: no close trigger runs.
    fn abort_landing(&mut self, st: &St, abort: Signal) -> Signal {
        self.mark_closed(st);
        al_builtins::assumptions::assume(al_builtins::assumptions::Assumption::NewRecordAbort);
        abort
    }

    /// TestPage.OpenNew: the draft's OnNewRecord. Over an empty view an error with the code Dialog or TestField from the page's own
    /// trigger ends the page: `Page New - <page name> has to close.`, the code `FormAbort:` and the error's own code, no close
    /// trigger (TestBlankRow*PageEditableFalse aside, the `AeNew_err_s0` cells of every page type but a Worksheet, whose OpenNew
    /// main already refuses). A page with a Caption, a temporary source and a view with rows keep main's raw error (the text is
    /// measured without a caption, on a stored source, over no row).
    pub(in crate::pages) fn open_new_draft(&mut self, st: &St, view_empty: bool) -> Result<(), Signal> {
        self.pages.failed_trigger = None;
        match self.start_draft(st, false) {
            Err(Signal::Error(e))
                if view_empty
                    && matches!(e.code.as_str(), "Dialog" | "TestField")
                    && self.own_new_record_failed(st)
                    && !self.page_property_true(st, "SourceTableTemporary")
                    && !self.has_caption(st.borrow().object as usize) =>
            {
                let name = self.engine.program.objects.heads()[st.borrow().object as usize]
                    .name
                    .clone();
                let abort = Signal::Error(Box::new(al_builtins::native::AlError {
                    message: format!("Page New - {name} has to close."),
                    code: format!("FormAbort:{}", e.code),
                    ..Default::default()
                }));
                Err(self.abort_landing(st, abort))
            }
            other => other,
        }
    }

    fn own_new_record_failed(&self, st: &St) -> bool {
        let object = st.borrow().object as usize;
        self.pages
            .failed_trigger
            .as_ref()
            .is_some_and(|(o, n)| *o as usize == object && n == "onnewrecord")
    }

    /// The page object declares a Caption or CaptionML property (the abort texts are measured without one).
    fn has_caption(&self, object: usize) -> bool {
        self.engine.program.objects[object]
            .properties
            .iter()
            .any(|(k, _)| k.eq_ignore_ascii_case("Caption") || k.eq_ignore_ascii_case("CaptionML"))
    }

    /// The second run of a list's landing: xRec is blank again at the second OnNewRecord
    /// (corpus:"LT PnG Refresh"/QL_Jnl_SheetFG2_OpenOnNoRow `P.NEW(T1/B1/0 x=//0 below=Yes);P.AGCR(T1/B1/0 x=T1/B1/0)` twice).
    pub(super) fn second_new_line_landing(&mut self, st: &St) -> Result<(), Signal> {
        let table = self.page_rec(st).borrow().table as usize;
        let blank = self.initial_fields(table);
        self.set_xrec_fields(st, blank.to_vec());
        self.land_on_new_line_over_empty_view(st)?;
        let stamped = !Self::same_values(&self.page_rec(st).borrow().fields, &blank);
        st.borrow_mut().split_starts_low = stamped;
        Ok(())
    }

    /// First on a page showing no row. Before the find (`found` None): a list-like page answers No and reads nothing, and a row
    /// the test inserted since is not found (`Some(false)`). After a find that found no row (`found` Some(false)): a card-like page
    /// lands again, as at the open, and answers No. A row found is first on any page (`None` here, state `Off`).
    pub(in crate::pages) fn first_on_no_row(&mut self, st: &St, found: Option<bool>) -> Result<Option<bool>, Signal> {
        if st.borrow().no_row() == NoRow::Off {
            return Ok(None);
        }
        let Some(f) = self.facts(st)? else {
            return Ok(None);
        };
        match (f.kind == Kind::Card, found) {
            (false, None) => Ok(Some(false)),
            (true, Some(false)) => {
                self.land_over_empty_view(st, Cause::First)?;
                Ok(Some(false))
            }
            _ => Ok(None),
        }
    }

    /// The editable of a control bound to a Rec field while the page shows no row: a blank record is not editable on a Card and when
    /// held; a quiet list's keeps the repeater's Editable (`None`: the caller decides).
    pub(in crate::pages) fn blank_field_editable(&self, st: &St, idx: usize) -> Option<bool> {
        let no_row = st.borrow().no_row();
        let on_field = matches!(page_of(&self.engine(), st).controls[idx].binding, ir::Binding::Field(_));
        (no_row != NoRow::Off && on_field && !(no_row == NoRow::Blank && self.is_list(st))).then_some(false)
    }

    /// A call of the test on a page whose OnNewRecord error was held (`NoRow::Held`); `call` is the test's call
    /// (`note_test_call`). The calls of a row start a new life: a row under the cursor ends `Held`. Next and Close take main's
    /// path, First is `first_on_no_row`; New raises what a page that denies inserts raises; SetValue on a Rec field and on a page
    /// variable inside the repeater raise `The row does not exist on the TestPage.`, on a page variable outside it writes it;
    /// GoToKey on a list raises it too; reads answer from the blank record (`blank_field_editable`); anything else is refused
    /// (a Card's GoToKey, an action).
    pub(in crate::pages) fn call_on_held(&mut self, st: &St, call: Option<TestCall>) -> Result<(), Signal> {
        if st.borrow().cursor != Cursor::None {
            st.borrow_mut().drop_held();
        }
        if st.borrow().no_row() != NoRow::Held {
            return Ok(());
        }
        let list = self.is_list(st);
        match call {
            None
            | Some(TestCall::Page(PageMethod::First | PageMethod::Next | PageMethod::Close | PageMethod::SetFilter)) => {
                Ok(())
            }
            Some(TestCall::Read | TestCall::Other(PageMethod::Editable)) => Ok(()),
            Some(TestCall::Page(PageMethod::New)) => Err(self.new_denied_error(st)?),
            Some(TestCall::Page(PageMethod::GoToKey)) if list => Err(crate::pages::row_not_found()),
            Some(TestCall::Write(i)) => self.set_value_on_held(st, i, list),
            Some(_) => unsupported(
                "a call on a page after the error of its OnNewRecord was held at the open (First, Next, Close, New, SetValue, the read of a control, a test filter and GoToKey of a list are measured; what the blank record holds after an action or a Card's GoToKey is not)",
            ),
        }
    }

    /// SetValue on control `i` of a held page: a Rec field and a page variable inside a list's repeater raise `The row does not exist
    /// on the TestPage.`, a page variable elsewhere writes. With a row in a list's view BC lands on it first (`AGR;AGR;AGCR;AGR;AGCR`,
    /// the call still raises inside the repeater); that read is not built.
    fn set_value_on_held(&mut self, st: &St, i: usize, list: bool) -> Result<(), Signal> {
        let rec_field = self.control_field(st, i).is_some();
        if !rec_field && list && self.first_view_row_key(st)?.is_some() {
            return unsupported(
                "a page variable SetValue on a list whose OnNewRecord error was held, with a row in its view (BC reads the row; not built)",
            );
        }
        if rec_field || (list && self.in_repeater(st, i)) {
            Err(crate::pages::row_not_found())
        } else {
            Ok(())
        }
    }

    /// The landing runs code a test can see: a trigger of the page or of an extension, or a subscriber of its events.
    fn landing_dispatches_a_body(&self, st: &St) -> bool {
        let object = st.borrow().object as usize;
        let engine = self.engine();
        let page = page_of(&engine, st);
        ["onnewrecord", "onaftergetcurrrecord", "onfindrecord"]
            .iter()
            .any(|t| page.triggers.iter().any(|(n, _)| n == t) || page.ext_triggers.iter().any(|(n, ..)| n == t))
            || engine.events.is_subscribed(object, "onnewrecordevent")
            || engine.events.is_subscribed(object, "onaftergetcurrrecordevent")
    }
}
