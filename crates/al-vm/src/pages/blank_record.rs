//! A page over an empty view: whether it lands on a blank record, how often, and the state it is in afterwards (al-runner issue
//! 6924, corpus branch p1218-blank-row-r5, tests/al-language/pages/newrecord-blank-row/r5, assumption `blank-record-landing`).
//! This module owns `PageState::no_row` and the landing rules R1-R3 of the design (handoffs/redesign-10950-1218.md); the open
//! (`open/landing.rs`) and the test filter (`filter.rs`) reach it through `page_first_row_from` and hold no rule of their own.
//!
//! - R1, who lands: a top-level page over a source, not a tree, not a lookup, opened with Edit (or View on a Worksheet), lands only when
//!   it is editable as a whole (no page `Editable = false`, no `CurrPage.Editable(false)`). Otherwise no trigger runs
//!   (`NoRow::NotLanded`). InsertAllowed, SourceTableTemporary, the repeater's Editable and rows outside the view do not change that.
//! - R2, one landing: OnFindRecord, a re-initialized record, OnNewRecord (page, subscriber, extension) and OnAfterGetCurrRecord, then the
//!   page shows a blank record (`NoRow::Blank`), on every page type.
//! - R3, a new row: a list-like page (List, Worksheet, ListPlus with a repeater) whose repeater is editable and whose InsertAllowed is not
//!   false runs the landing a second time, without a second OnFindRecord, and stands on the new row. A repeater with Editable false
//!   (literal or variable) or InsertAllowed = false stays blank after one run.
//!
//! The error an OnNewRecord raises while landing (`Held`) is served by `open/new_record_error.rs` (phase 2 of the design); the calls on
//! the blank record (First, Next, New, SetValue) keep the answers they had (phase 3).
use super::*;
use super::open::RepeaterLine;

/// What a page shows over a view with no row, and what ran to get there.
#[derive(Clone, Copy, Debug, Default, PartialEq, Eq)]
pub enum NoRow {
    /// A row or the new-row line is shown, or the page never opened over an empty view.
    #[default]
    None,
    /// The view is empty and no landing ran (the page is not editable as a whole, R1).
    NotLanded,
    /// A landing ran and the page shows a blank record: the fields read blank and are not editable.
    Blank,
    /// `Blank`, and OnNewRecord raised: the error is the last error and the page takes no insert.
    Held,
}

impl NoRow {
    /// The page shows a blank record, `Blank` or `Held`.
    pub fn shows_blank(self) -> bool {
        matches!(self, NoRow::Blank | NoRow::Held)
    }
}

/// How often the landing runs over an empty view.
#[derive(Clone, Copy, PartialEq, Eq)]
enum Plan {
    /// R1: no landing.
    Skip,
    /// R2: one run, the page shows a blank record.
    Once,
    /// R3: two runs, the page stands on the new row.
    Twice,
}

impl Session {
    /// The landing of a page over an empty view, when this module owns the page (`Ok(true)`: it ran or was skipped, and the caller
    /// has nothing left to do but read the expressions). `Ok(false)`: a part, a lookup, a tree, a page without source, another page
    /// type or mode, a repeater whose Editable is an expression, the failed-step line of `failed_step_blank.rs`: main's branches follow.
    pub(super) fn land_over_empty_view(&mut self, st: &St) -> Result<bool, Signal> {
        let Some(plan) = self.blank_record_plan(st)? else {
            return Ok(false);
        };
        if plan == Plan::Skip {
            st.borrow_mut().no_row = NoRow::NotLanded;
            return Ok(true);
        }
        let first_landing = st.borrow().open_read;
        let held = self.land_on_new_line_over_empty_view(st, first_landing)?;
        let outcome = if plan == Plan::Once || held {
            let mut s = st.borrow_mut();
            if plan == Plan::Once {
                s.cursor = Cursor::None;
                s.draft = false;
            }
            s.no_row = if held { NoRow::Held } else { NoRow::Blank };
            held
        } else {
            self.second_new_line_landing(st)?;
            false
        };
        self.note_landing(st, plan, outcome);
        Ok(true)
    }

    /// The second run of a list's landing: xRec is blank again at the second OnNewRecord (corpus:"LT PnG Refresh"/
    /// QL_Jnl_SheetFG2_OpenOnNoRow `P.NEW(T1/B1/0 x=//0 below=Yes);P.AGCR(T1/B1/0 x=T1/B1/0)` twice).
    pub(super) fn second_new_line_landing(&mut self, st: &St) -> Result<(), Signal> {
        let table = self.page_rec(st).borrow().table as usize;
        let blank = self.initial_fields(table);
        self.set_xrec_fields(st, blank.to_vec());
        self.land_on_new_line_over_empty_view(st, false)?;
        let stamped = !Self::same_values(&self.page_rec(st).borrow().fields, &blank);
        st.borrow_mut().split_starts_low = stamped;
        Ok(())
    }

    /// R1-R3 for `st`, from the facts the rules read: top level, source, no tree, no lookup, the mode, the page type, the page's own
    /// editability, the repeater's Editable and InsertAllowed.
    fn blank_record_plan(&mut self, st: &St) -> Result<Option<Plan>, Signal> {
        let object = st.borrow().object as usize;
        let page_type = self.engine.object_facts[object].page_type.clone();
        let (mode, top_level, lookup, new_line, failed_step) = {
            let s = st.borrow();
            (s.mode, s.host.is_none(), s.lookup, s.new_line, s.failed_step.is_some())
        };
        let worksheet = page_type == Some(al_ir::PageType::Worksheet);
        let mode_lands = mode == PageMode::Edit || (mode == PageMode::View && worksheet);
        if !top_level || lookup || !mode_lands || !self.has_source(st) || self.tree_indentation(st).is_some() {
            return Ok(None);
        }
        let has_repeater = self.is_list(st);
        let card_like = matches!(
            page_type,
            Some(al_ir::PageType::Card | al_ir::PageType::Document | al_ir::PageType::ListPlus)
        ) && !has_repeater;
        let list_like = has_repeater
            && matches!(
                page_type,
                Some(al_ir::PageType::List | al_ir::PageType::Worksheet | al_ir::PageType::ListPlus)
            );
        if !(card_like || list_like) || (new_line && failed_step) {
            return Ok(None);
        }
        if !self.editable_as_a_whole(st) {
            return Ok(Some(Plan::Skip));
        }
        if card_like {
            return Ok(Some(Plan::Once));
        }
        let insert_allowed = !flag_denied(&self.engine(), object, "InsertAllowed")?;
        Ok(match self.repeater_line(st)? {
            RepeaterLine::Unknown => None,
            RepeaterLine::Denied => Some(Plan::Once),
            RepeaterLine::Free if !insert_allowed => Some(Plan::Once),
            // A list that offers no new-row line for another reason (a handed record filtered to a value the blank row does not
            // hold) keeps main's answer.
            RepeaterLine::Free if new_line || mode == PageMode::View => Some(Plan::Twice),
            RepeaterLine::Free => None,
        })
    }

    /// Rule F: a landing is flagged when it dispatches a body the corpus pins in no shape of its own. The shapes main ran before
    /// this module (a Card-like page once, a List or Worksheet with an editable repeater twice, a List with a repeater that says
    /// Editable false once, a Worksheet without InsertAllowed once) pass without an id; a landing that dispatches no body sets the
    /// state silently.
    fn note_landing(&self, st: &St, plan: Plan, held: bool) {
        let object = st.borrow().object as usize;
        let page_type = self.engine.object_facts[object].page_type.clone();
        let pinned_shape = match plan {
            Plan::Skip => true,
            Plan::Once => match page_type {
                Some(al_ir::PageType::Card | al_ir::PageType::Document | al_ir::PageType::List) => true,
                Some(al_ir::PageType::ListPlus) => !self.is_list(st),
                Some(al_ir::PageType::Worksheet) => {
                    flag_denied(&self.engine(), object, "InsertAllowed").unwrap_or(false)
                }
                _ => false,
            },
            Plan::Twice => st.borrow().mode == PageMode::Edit,
        };
        if (!pinned_shape || held) && self.landing_dispatches_a_body(st) {
            al_builtins::assumptions::assume(al_builtins::assumptions::Assumption::BlankRecordLanding);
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
