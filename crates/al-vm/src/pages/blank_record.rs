//! A page over an empty view: whether it lands on a blank record, how often, what it shows afterwards, and what the test
//! can call on it (al-runner issue 6924, corpus PR 2392 and corpus PR 2401, tests/al-language/pages/
//! newrecord-blank-row-shapes; assumptions `blank-record-landing`, `new-record-error-held`, `new-record-abort`).
//! This module owns `PageState::no_row` and every rule about it; `open/landing.rs` (open and filter), `rows.rs` (First) and
//! `dirty_step.rs` (the test's calls) reach it through `land_over_empty_view`, `first_on_no_row` and `call_on_held`.
//!
//! - `NoRow`: `Off` (a row, the new-row line, or no landing ran), `Blank` (one quiet landing ran: the fields read blank), `Held`
//!   (OnNewRecord raised `Dialog`, the open returned ok, the error is the last error).
//! - `facts`, `LANDINGS`: how often BC runs the landing for a page; `main_runs`: what main ran, so a shape no cell measured
//!   keeps main's count (`measured`).
use super::open::{Landing, RepeaterLine, StampXRec};
use super::*;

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
    /// StandardDialog or NavigatePage without a repeater, however it is opened (`dialog_open.rs`).
    Dialog,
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
/// (None: any), runs, pin). Corpus PR 2392 file:line are in the entries of `blank-record-landing`; cells of the PR 2401.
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
    // corpus PR 2550 (open), testpage/open-modes/: the Empty_* cells of every open route (assumption open-new-dialog-first-row).
    (Kind::Dialog, true, RepeaterLine::Free, None, 1),
];

/// BC's count for `f`: `Some(0)` for a page that is not editable as a whole (TestBlankRow*PageEditableFalse, BRY CPgEd_*
/// of every route, CPgEd_PageRunModal_EmptyView_Quiet_First included), the `LANDINGS` row, `None` for a shape no row names (also a
/// two-run row without the new-row line).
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
        let Some(f) = self
            .facts(st)?
            .filter(|f| f.kind != Kind::Dialog || cause == Cause::Open)
        else {
            return self.landing_as_main_ran(st);
        };
        let main = main_runs(&f, cause);
        let measured = match f.kind {
            Kind::Dialog => true,
            _ => self.blank_row_measured(st),
        };
        let bc = bc_runs(&f);
        // A list-like page without the new-row line lands once on BC, its filters read by `blank_record_filters.rs` (the open
        // for edit only: BC leaves the record blank after a test filter).
        let list_edit = f.mode == PageMode::Edit && matches!(f.kind, Kind::List | Kind::ListPlus | Kind::Worksheet);
        let filtered = cause == Cause::Open && list_edit && bc == Some(1) && self.lands_by_filters(st, measured);
        let served = bc.filter(|bc| *bc == main || measured || filtered);
        let runs = served.unwrap_or(main);
        let dialog = f.kind == Kind::Dialog;
        // A dialog lands before the flag is set: a landing that was undone is main's answer and carries none.
        let dialog_held = match dialog && runs != 0 {
            true => match self.land_blank_dialog_record(st)? {
                None => return self.landing_as_main_ran(st),
                held => held,
            },
            false => None,
        };
        // BC's count differs from main's and a body would run: a flagged pass, also when BC runs none (a page not editable).
        let differs = served.is_some_and(|bc| bc != main);
        // A dialog's parts read the blank host, and its fields read No (marked where read: `blank_field_editable`).
        if differs && (self.landing_dispatches_a_body(st) || dialog && self.has_part(st)) {
            al_builtins::assumptions::assume(match dialog {
                true => al_builtins::assumptions::Assumption::OpenNewDialogFirstRow,
                false => al_builtins::assumptions::Assumption::BlankRecordLanding,
            });
        }
        if runs == 0 {
            return Ok(served.is_some());
        }
        // `filtered` is a list page only, so it never meets a held dialog landing.
        let held = match dialog_held {
            Some(held) => held,
            None if filtered => self.land_filtered_record(st, measured, main == 1 || measured)?,
            None => self.land_blank_record(st, cause, served.is_some() && measured)?,
        };
        if runs == 1 || held {
            let mut s = st.borrow_mut();
            s.set_no_row(if held { NoRow::Held } else { NoRow::Blank });
            s.set_blank_go_to_key_no(!held && list_edit && bc == Some(1) && (measured || filtered));
        } else {
            self.second_new_line_landing(st)?;
        }
        Ok(true)
    }

    /// A page `facts` does not own (a lookup, DelayedInsert on a list, an Unknown repeater, a tree): main's two landing branches
    /// as they were, `runs_on_blank_record` and `list_without_line_on_empty_view`, so no shape main ran loses its run.
    /// Delete with `main_runs` when the corpus bump pins the cells.
    fn landing_as_main_ran(&mut self, st: &St) -> Result<bool, Signal> {
        let object = st.borrow().object as usize;
        let (edit, top_level, new_line) = {
            let s = st.borrow();
            (s.mode == PageMode::Edit, s.host.is_none(), s.new_line)
        };
        let page_type = self.engine.object_facts[object].page_type.clone();
        let list = self.is_list(st);
        let card = matches!(
            page_type,
            Some(al_ir::PageType::Card | al_ir::PageType::Document | al_ir::PageType::ListPlus)
        ) && !list;
        let worksheet_without_insert = page_type == Some(al_ir::PageType::Worksheet)
            && self.tree_indentation(st).is_none()
            && !self.repeater_says_editable(st)
            && flag_denied(&self.engine(), object, "InsertAllowed").unwrap_or(false);
        let mut runs = edit && top_level && self.has_source(st) && (card || worksheet_without_insert);
        if !runs && edit && top_level && !new_line && page_type == Some(al_ir::PageType::List) {
            runs = self.tree_indentation(st).is_none()
                && self.has_source(st)
                && self.repeater_line(st)? == RepeaterLine::Denied;
        }
        if !runs {
            return Ok(false);
        }
        self.land_on_new_line_over_empty_view(st)?;
        st.borrow_mut().set_no_row(NoRow::Blank);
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
            Some(al_ir::PageType::StandardDialog | al_ir::PageType::NavigatePage)
                if !list && self.dialog_lands(st, mode) =>
            {
                Kind::Dialog
            }
            _ => return Ok(None),
        };
        let mode_lands =
            mode == PageMode::Edit || kind == Kind::Dialog || (mode == PageMode::View && kind == Kind::Worksheet);
        if !top_level
            || lookup
            || !mode_lands
            || (new_line && failed_step)
            || !self.has_source(st)
            || self.tree_indentation(st).is_some()
            || (![Kind::Card, Kind::Dialog].contains(&kind) && self.page_property_true(st, "DelayedInsert"))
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

    /// The one gate of `blank-record-landing`, `new-record-error-held` and `new-record-abort`: every fact the cells hold beyond the
    /// page type and mode. The landing's count, a held or aborting error and `OpenNew`'s abort all ask it; a page outside it gets
    /// main's answer. The facts: no part control, a record handed over with no filter or with filters on Integer fields only
    /// (BRY *_HandedFilter*Blank), and not a page that declares OnFindRecord under RunModal (BC reads OnFindRecord twice there,
    /// BRY CFind/LFind/WFind/XFind_PageRunModal_EmptyView_Quiet_First; the runner's landing reads it once).
    pub(super) fn blank_row_measured(&self, st: &St) -> bool {
        self.blank_row_shape(st, |f| f.ty == RtType::Integer)
    }

    /// The page facts of the blank-record gates, with `ty` deciding which filtered fields they hold.
    pub(super) fn blank_row_shape(&self, st: &St, ty: impl Fn(&ir::Field) -> bool) -> bool {
        let engine = self.engine();
        let part_free = st.borrow().parts.is_empty()
            && !page_of(&engine, st)
                .controls
                .iter()
                .any(|c| c.kind == ir::ControlKind::Part);
        let modal_find = st.borrow().modal && self.declares_or_ext_declares(st, "onfindrecord");
        let rec = self.page_rec(st);
        let rec = rec.borrow();
        let table = engine.program.objects[rec.table as usize].table.as_ref();
        part_free
            && !modal_find
            && rec
                .filters
                .iter()
                .all(|f| table.and_then(|t| t.fields.get(f.field)).is_some_and(&ty))
    }

    /// One landing of the blank record: OnFindRecord's record re-initialized, OnNewRecord and its followers. `true`: OnNewRecord
    /// raised an error that is held. An error of the page's own OnNewRecord is held or aborts only when `serve` (the shape and its
    /// facts are measured); every other error keeps main's refusal.
    fn land_blank_record(&mut self, st: &St, cause: Cause, serve: bool) -> Result<bool, Signal> {
        self.pages.failed_trigger = None;
        match self.land_on_new_line_staged(st, StampXRec::OfPage) {
            Ok(Landing::Done) => Ok(false),
            Ok(Landing::NewRecordFailed(e)) => self.hold_or_abort(st, cause, serve, e),
            Ok(Landing::NewRecordEventFailed(e) | Landing::StampFailed(e)) => {
                Self::refuse_empty_view_landing_error(Err(Signal::Error(e))).map(|()| false)
            }
            Err(e) => Self::refuse_empty_view_landing_error(Err(e)).map(|()| false),
        }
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

    /// A call of the test on the page ended without an error: SetValue on a field (with or without an OnValidate), or Invoke on
    /// an action with an OnAction, on the page or on a part of it. While the top-level page shows its blank record, it remembers whether its
    /// view now holds rows (counted in the table under Rec's filters); `first_on_no_row` reads that. The last run decides: one
    /// that leaves the view empty keeps the blank record for a row the test inserts afterwards (runner issue 11168,
    /// assumption `blank-record-first-after-page-code`).
    pub(in crate::pages) fn page_code_ran(&mut self, st: &St) -> Result<(), Signal> {
        let top = Self::root_page(st);
        let filled = top.borrow().no_row() == NoRow::Blank && self.view_row_count(&top)? > 0;
        top.borrow_mut().set_blank_view_filled(filled);
        Ok(())
    }

    /// First on a page showing no row. Before the find (`found` None): a list-like page answers No and reads nothing, and a row
    /// the test inserted since is not found (`Some(false)`); rows the view held when the test's last field or action call ended are found by
    /// the page's normal find (`None`, `page_code_ran`). After a find that found no row (`found` Some(false)): a card-like page
    /// lands again, as at the open, and answers No. A row found is first on any page (`None` here, state `Off`).
    pub(in crate::pages) fn first_on_no_row(&mut self, st: &St, found: Option<bool>) -> Result<Option<bool>, Signal> {
        if st.borrow().no_row() == NoRow::Off {
            return Ok(None);
        }
        let Some(f) = self.facts(st)? else {
            return Ok(None);
        };
        // A dialog's First on its blank record is not measured: main's path.
        if f.kind == Kind::Dialog {
            return Ok(None);
        }
        match (f.kind == Kind::Card, found) {
            (false, None) if st.borrow().blank_view_filled() => {
                al_builtins::assumptions::assume(al_builtins::assumptions::Assumption::BlankRecordFirstAfterPageCode);
                Ok(None)
            }
            (false, None) => {
                // A list only `blank_record_filters.rs` landed: main found a row stored since the open (corpus PR 3217
                // NoTriggerPageFirstAfterLaterRow).
                if main_runs(&f, Cause::Open) == 0 && !self.blank_row_measured(st) && self.view_row_count(st)? > 0 {
                    al_builtins::assumptions::assume(al_builtins::assumptions::Assumption::BlankRecordKeyFilter);
                }
                Ok(Some(false))
            }
            (true, Some(false)) => {
                self.land_over_empty_view(st, Cause::First)?;
                Ok(Some(false))
            }
            _ => Ok(None),
        }
    }

    /// The landing runs code a test can see: a trigger of the page or of an extension, or a subscriber of its events.
    pub(super) fn landing_dispatches_a_body(&self, st: &St) -> bool {
        let object = st.borrow().object as usize;
        let engine = self.engine();
        let page = page_of(&engine, st);
        ["onnewrecord", "onaftergetcurrrecord", "onfindrecord"]
            .iter()
            .any(|t| page.triggers.iter().any(|(n, _)| n == t) || page.ext_triggers.iter().any(|(n, ..)| n == t))
            || engine.events.is_subscribed(object, "onnewrecordevent")
            || engine.events.is_subscribed(object, "onaftergetcurrrecordevent")
    }

    fn has_part(&self, st: &St) -> bool {
        let engine = self.engine();
        page_of(&engine, st).controls.iter().any(|c| c.part_page.is_some())
    }
}
