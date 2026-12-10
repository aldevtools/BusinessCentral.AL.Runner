//! A ListPart whose host's OnAfterGetRecord moved the part's Rec before the part's first read (al-runner issue 10668,
//! open item 3, from 10657).
//!
//! The host opens, its parts run their OnOpenPage (`open_parts`), the host reads its row and runs its OnAfterGetRecord, and
//! only then does each part read its rows (`sync_part`). When the host's OnAfterGetRecord calls a procedure of the part that
//! moves the part's Rec with `Rec.Get`, BC does not start the part's read where the procedure left Rec: Rec comes back to
//! the row the part's own OnOpenPage left, one OnAfterGetRecord of the part runs on that row, and then the part's open read
//! starts there, and the part shows that row.
//!
//! Measured by corpus PR 2072 (merged as e5f2752, not in the corpus pin), tests/al-language/pages/onopenpage-moves-rec/
//! OpenFirstRowWhich.al at e5f2752, :1027 HostMovesPartToSecond_OpenView_PartFirstRow, the same on BC 27.5, 28.5 and
//! 29.0: `open` `P:R2=Yes;R:R1;F:=>=Yes;R:R1;N:1=1;R:R2;N:1=1;R:R3;N:1=0;R:R1;N:-1=0;`, `current` `R1`. The host is
//! page 68781 (:529), the part page 68773 (:241), the part's procedure `MoveToSecond` (:289). Served under assumption
//! `host-moves-part-rec-before-first-read` until the probe is in the corpus pin. The Which of the part's first
//! OnFindRecord (`=>`) is not this module's: `open/landing.rs` `page_first_row` asks it.
//!
//! Only that shape is served (`host_move_measured`); every other move of the part's Rec before its first read keeps
//! main's path, which reads from where Rec stands. Entry points: `note_part_open_row` (by `parts.rs` `open_parts`),
//! `part_rec_back_to_open_row` (by `parts.rs` `sync_part`).

use super::pinned_body::{self, Names};
use super::*;
use al_builtins::record_op::RecordOp;

/// The body of the part's procedure the host's OnAfterGetRecord calls (OpenFirstRowWhich.al:289-294 `MoveToSecond`): it
/// logs the answer of one `Rec.Get` of a row of the part. Its callee, the log's `Add` (:86-89), is `PART_PROCEDURE_CALLEE`.
const PART_PROCEDURE: &str = "var «V»: Codeunit \"«L»\"; begin «V».Add(('«a»' + Format(Rec.Get('«b»')))); end";
const PART_PROCEDURE_CALLEE: &str = "\"«L»\".Add: begin Entries := (Entries + (Entry + ';')); end";

impl Session {
    /// The part `child` ran its OnOpenPage as its host opened (`open_parts`): it keeps the fields of Rec as that left them,
    /// until its first read (`part_rec_back_to_open_row`) or its close.
    pub(super) fn note_part_open_row(&self, child: &St) {
        if !child.borrow().open || !self.has_source(child) {
            return;
        }
        let fields = self.page_rec(child).borrow().fields.to_vec();
        child.borrow_mut().part_open_row = Some(fields);
    }

    /// The first read of part `child` (control `control` of `host`) after its open, with `open_row` the fields its OnOpenPage
    /// left on Rec: in the measured shape (see the module header) Rec comes back to that row and the part's OnAfterGetRecord
    /// runs on it, before the read. Elsewhere nothing changes.
    pub(super) fn part_rec_back_to_open_row(
        &mut self,
        host: &St,
        control: usize,
        child: &St,
        open_row: Option<Vec<Value>>,
    ) -> Result<(), Signal> {
        let Some(open_row) = open_row else {
            return Ok(());
        };
        if !self.host_move_measured(host, control, child, &open_row)? {
            return Ok(());
        }
        // Not in the corpus pin yet: corpus PR 2072, merged as e5f2752 (`host-moves-part-rec-before-first-read`).
        al_builtins::assumptions::assume(al_builtins::assumptions::Assumption::HostMovesPartRecBeforeFirstRead);
        let rec = self.page_rec(child);
        let mut pk = self.table(&rec)?.primary_key(&open_row);
        self.ret_used = true;
        self.record_op(RecordOp::Get, &rec, &mut pk)?;
        self.populate_current(child)
    }

    /// The facts of OpenFirstRowWhich.al:1027, each by equality: the pages and code of `host_and_part_measured`; the part's
    /// view its primary key, ascending, with no filter and no mark; the row its OnOpenPage left (`open_row`) the first row of
    /// that view and as stored (`Mode::FirstRow`, `Rec.FindFirst()` after inserting R1, R2, R3); and Rec now on another stored
    /// row, as stored, that is not the last row of the view either (the procedure's `Rec.Get('R2')` that found R2 between R1
    /// and R3, `P:R2=Yes`). A move onto the last row is not measured.
    fn host_move_measured(
        &mut self,
        host: &St,
        control: usize,
        child: &St,
        open_row: &[Value],
    ) -> Result<bool, Signal> {
        if !self.host_and_part_measured(host, control, child) {
            return Ok(false);
        }
        let rec = self.page_rec(child);
        let view_measured = {
            let r = rec.borrow();
            r.filters.is_empty() && r.key == 0 && r.ascending && r.marks.is_empty() && !r.marked_only
        };
        if !view_measured {
            return Ok(false);
        }
        let Some(stored_now) = self.stored_row(&rec)? else {
            return Ok(false);
        };
        let open_probe = Rc::new(RefCell::new(rec.borrow().clone()));
        open_probe.borrow_mut().fields = open_row.to_vec().into();
        let Some(stored_open) = self.stored_row(&open_probe)? else {
            return Ok(false);
        };
        let moved = !Self::same_key(&self.row_key(&rec)?, &self.row_key(&open_probe)?);
        Ok(moved
            && Self::same_values(&stored_now, &rec.borrow().fields)
            && Self::same_values(&stored_open, open_row)
            && self.on_first_row_of_view(&open_probe)?
            && !self.on_last_row_of_view(&rec)?)
    }

    /// The pages of the cell: the part an unextended ListPart over a temporary source, with no subscriber, that declares
    /// OnOpenPage, OnFindRecord, OnNextRecord and OnAfterGetRecord and no other trigger (page 68773); its host a Card over a
    /// temporary source, of its own, unextended with no subscriber, that the test opened with OpenView and that stands on a
    /// row, with the controls and triggers of `host_code_measured` (page 68781).
    fn host_and_part_measured(&self, host: &St, control: usize, child: &St) -> bool {
        const PART_TRIGGERS: [&str; 4] = ["onopenpage", "onfindrecord", "onnextrecord", "onaftergetrecord"];
        let facts = &self.engine.object_facts;
        let part_object = child.borrow().object as usize;
        let part_measured = matches!(&facts[part_object].page_type, Some(al_ir::PageType::Other(t)) if t == "listpart")
            && self.has_source(child)
            && self.page_rec(child).borrow().temporary
            && self.unextended_unsubscribed(child)
            && {
                let engine = self.engine();
                let triggers = &page_of(&engine, child).triggers;
                triggers.len() == PART_TRIGGERS.len()
                    && PART_TRIGGERS.iter().all(|t| triggers.iter().any(|(n, _)| n == t))
            };
        let host_measured = {
            let h = host.borrow();
            facts[h.object as usize].page_type == Some(al_ir::PageType::Card)
                && h.host.is_none()
                && h.opened_by_test
                && h.mode == PageMode::View
                && h.cursor == Cursor::Row
        } && self.has_source(host)
            && self.page_rec(host).borrow().temporary
            && self.unextended_unsubscribed(host);
        part_measured && host_measured && self.host_code_measured(host.borrow().object as usize, control, part_object)
    }

    /// The host's code and controls (OpenFirstRowWhich.al:529-558): fields bound to a field of Rec with no trigger and no
    /// property given by an expression, and the part in control `control` with no SubPageLink, the only part; an OnOpenPage
    /// that inserts the host's row (:546-551); an OnAfterGetRecord that only calls a procedure of the part
    /// (`CurrPage.Lines.Page.MoveToSecond()`, :553-556, written `CurrPage.Lines.MoveToSecond()`), whose body is `PART_PROCEDURE`.
    fn host_code_measured(&self, object: usize, control: usize, part_object: usize) -> bool {
        let program = &self.engine.program;
        let o = &program.objects[object];
        let Some(page) = o.page.as_ref() else { return false };
        let controls_measured = page.controls.iter().enumerate().all(|(i, c)| {
            let plain = c.triggers.is_empty()
                && c.ext_triggers.is_empty()
                && c.props.iter().all(|(_, v)| matches!(v, al_ir::PropVal::Lit(_)));
            plain
                && match c.kind {
                    al_ir::ControlKind::Group => true,
                    al_ir::ControlKind::Field => matches!(c.binding, al_ir::Binding::Field(_)),
                    al_ir::ControlKind::Part => {
                        i == control
                            && c.part_link
                                .as_ref()
                                .is_none_or(|l| l.entries.is_empty() && l.provider.is_none())
                    }
                    _ => false,
                }
        });
        let trigger = |name: &str| page.triggers.iter().find(|(n, _)| n == name).map(|(_, r)| *r);
        let (Some(open), Some(after_get)) = (trigger("onopenpage"), trigger("onaftergetrecord")) else {
            return false;
        };
        let mut names = Names::default();
        let mut callees = Vec::new();
        let open_measured = page.triggers.len() == 2
            && pinned_body::routine_text(program, object, open, &mut callees)
                .is_some_and(|b| names.line_is(&b, "begin Rec.Init(); Rec.\"«F»\" := '«h»'; Rec.Insert(); end"))
            && callees.is_empty();
        let after_get_measured = pinned_body::routine_text(program, object, after_get, &mut callees)
            .is_some_and(|b| names.line_is(&b, "begin CurrPage.«C».«P»(); end"));
        let [(callee_object, procedure)] = callees[..] else {
            return false;
        };
        let mut inner = Vec::new();
        let procedure_measured = callee_object == part_object
            && pinned_body::routine_text(program, part_object, procedure, &mut inner)
                .is_some_and(|b| names.line_is(&b, PART_PROCEDURE))
            && pinned_body::callees_are(&self.engine, &inner, &[PART_PROCEDURE_CALLEE], &mut names);
        controls_measured && open_measured && after_get_measured && procedure_measured
    }
}
