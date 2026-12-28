//! The xRec of the insert of a new line of a ListPart with a SubPageLink on a Card or Document host: one rule for the page's
//! OnInsertRecord and, handed on by `records/page_insert_xrec.rs`, for the insert triggers of the table's extensions.
//!
//! - Page code saves the line inside a control's validation (`CurrPage.SaveRecord()`, `CurrPage.Update(true)`): Rec as it was
//!   before that control was typed (pages/parts/QjPartPropagation.al:925 `S.INSR(20000 r=5 x=0 x.ln=0)`).
//! - Every other insert: the row the line was started below (corpus:"PG SK Split Key Other Order"/PkAsc_NewAfterLast
//!   `INS 50000 x=40000`), or on a part that shows no row the row it held before (/PkAsc_NewOnEmptyPart `INS 20000 x=10000`).
//! - Else the new line itself, as `insert_draft_row` leaves it.
//!
//! A field whose value differs from the one `insert_draft_row` gives alone is assumed, unless a merged corpus cell measures
//! this insert (`insert_xrec_pinned`).
//!
//! The extension triggers' side is measured by corpus PRs 2769 and 2803 (assumption
//! `xrec-ext-triggers-part-caller`). Another host, a part
//! without SubPageLink and a temporary part keep the rule of `insert_draft_row`. Entry point: `Session::insert_draft`.

use super::part_held_row::HeldXRec;
use super::pinned_shape::{PartStep, PinnedPart, TestCall, code_stmts, field_of, log_or_trace_call, table_code};
use super::split_key_view::SPLIT_PAGES;
use super::*;
use al_builtins::page_op::PageMethod;

impl Session {
    /// The insert of the new line, with the xRec of the module's rule. A line that stays new gets its xRec back.
    /// `by_write`: the insert is the one a SetValue of a control outside the key makes, not the save of a move or Close.
    pub(super) fn insert_draft(&mut self, st: &St, by_write: bool) -> Result<(), Signal> {
        let Some(mut xrec) = self.part_insert_xrec(st) else {
            return self.insert_draft_row(st, false, by_write);
        };
        let before = self.page_xrec_fields(st);
        // Alone, `insert_draft_row` gives the row above to a line started above the last row.
        let anchor = st.borrow().after_new.clone();
        let earlier = match anchor {
            Some(a) if self.part_line_started_at_view_end(st, &a)? == Some(false) => a,
            _ => before.clone(),
        };
        let differing = Self::differing_fields(&xrec.row, &earlier);
        if !differing.is_empty() && !self.insert_xrec_pinned(st)? {
            xrec.assumed.add_all(differing);
        }
        xrec.assumed.add_all(self.assumed_xrec_fields(st));
        let x = self.page_xrec_record(st);
        let kept = x.as_ref().and_then(|x| x.borrow().buffer_assumption.clone());
        self.held_into_xrec(st, &xrec);
        let inserted = self.insert_draft_row(st, true, by_write);
        if inserted.is_err() || st.borrow().draft {
            self.set_xrec_fields(st, before);
            if let Some(x) = x {
                x.borrow_mut().buffer_assumption = kept;
            }
        }
        inserted
    }

    fn part_insert_xrec(&mut self, st: &St) -> Option<HeldXRec> {
        if !self.linked_list_part(st) {
            return None;
        }
        let s = st.borrow();
        if let Some(typed_from) = &s.rec_before_control {
            return Some(HeldXRec::read(typed_from.clone()));
        }
        if s.after_new.is_some() {
            return s.after_new.clone().map(HeldXRec::read);
        }
        let held = s.empty_part_xrec.clone().filter(|_| s.window.is_empty())?;
        drop(s);
        // A part that never held a row holds the blank record: the insert sees the new line with its link value.
        let blank = self.initial_fields(self.page_rec(st).borrow().table as usize);
        (!Self::same_values(&held.row, &blank)).then_some(held)
    }

    /// Whether the merged corpus measures the xRec of this insert:
    /// - on a Document host the row a line without AutoSplitKey was started below (pages/parts/QjPartPropagation.al:3236
    ///   `F.INSR(0 a=7 x=3 x.ln=30000)`);
    /// - an AutoSplitKey line of the parts of `auto_split_part_pinned`, saved when it is left, or inserted at the second control
    ///   (`second_control_insert_pinned`).
    fn insert_xrec_pinned(&mut self, st: &St) -> Result<bool, Signal> {
        let (below_row, saved_in_validation) = {
            let s = st.borrow();
            (s.after_new.is_some(), s.rec_before_control.is_some())
        };
        if saved_in_validation {
            return Ok(false);
        }
        if !self.has_auto_split_key(st) {
            return Ok(below_row && self.list_part_on_document_host(st));
        }
        let rec = self.page_rec(st);
        if !self.auto_split_part_pinned(st, &rec)? {
            return Ok(false);
        }
        let typing = Self::part_steps(st).is_some_and(|s| matches!(s[..], [.., PartStep::Own(TestCall::Write(_))]));
        Ok(!typing || self.second_control_insert_pinned(st, &rec)?)
    }

    /// The AutoSplitKey line SetValue inserts at its second control as corpus:"PG ST Insert Timing" does
    /// (tests/al-language/pages/parts/PartSplitKeyInsertTiming.al:530 Timing_Card_Two_DescrSeq `INS 35000 x=20000` :552; :899
    /// Timing_CardPK_Two): on a part without DelayedInsert and SourceTableView read ascending, the test's `GoToKey`, `Last`,
    /// `New` and two typed fields outside the key, below the last row of a view the client holds whole, with no write to the
    /// store since `New()`, the line not numbered yet, and the code of the part and of its table of the measured kinds
    /// (`part_trigger_bodies_measured`, `part_table_code_measured`). Any other code takes the same xRec, assumed.
    fn second_control_insert_pinned(&self, st: &St, rec: &Rec) -> Result<bool, Signal> {
        use PageMethod as M;
        use PartStep::{Host, Own};
        use TestCall::{Page, Write};
        const PAGES: PinnedPart = PinnedPart {
            part_properties: &["autosplitkey"],
            ..SPLIT_PAGES
        };
        let Some(steps) = Self::part_steps(st) else {
            return Ok(false);
        };
        let [
            Host(Page(M::GoToKey)),
            Own(Page(M::Last)),
            Own(Page(M::New)),
            Own(Write(a)),
            Own(Write(b)),
        ] = steps[..]
        else {
            return Ok(false);
        };
        let table = self.table(rec)?;
        let engine = self.engine();
        let controls = &page_of(&engine, st).controls;
        let outside_key = |i: usize| matches!(controls.get(i).map(|c| &c.binding), Some(ir::Binding::Field(f)) if !table.keys[0].contains(f));
        let (anchor, untouched_store) = {
            let s = st.borrow();
            (s.after_new.clone(), s.new_line_writes == Some(self.write_mark()))
        };
        let Some(anchor) = anchor else {
            return Ok(false);
        };
        let numbered = {
            let r = rec.borrow();
            let number = table.keys[0].last().and_then(|&f| r.fields.get(f));
            !matches!(number, Some(Value::Integer(0)))
        };
        let (root, _) = Self::tree_root(st);
        let opened = root.borrow().test_open_edit() && root.borrow().tree_calls.iter().all(|c| !c.failed);
        Ok(opened
            && rec.borrow().ascending
            && outside_key(a)
            && outside_key(b)
            && untouched_store
            && !numbered
            && self.part_line_started_at_view_end(st, &anchor)? == Some(true)
            && self.part_pages_are(st, &PAGES)?
            && self.part_trigger_bodies_measured(st)
            && self.part_table_code_measured(rec))
    }

    /// Every trigger the part declares has the probe's body (`measured_part_trigger_body`).
    fn part_trigger_bodies_measured(&self, st: &St) -> bool {
        let table = self.page_rec(st).borrow().table as usize;
        let engine = self.engine();
        let object = st.borrow().object as usize;
        page_of(&engine, st)
            .triggers
            .iter()
            .all(|(name, r)| measured_part_trigger_body(&engine, &[table], object, name, *r))
    }

    /// The code the part's table can run is none, or of the kinds tables 62721 and 62722 of the probe have (:33, :60): a table
    /// OnInsert and field OnValidate triggers on fields outside the primary key, each a log call
    /// (`Log.Add('T-I ' + Format("Line No."))`), then at most one write to a field of Rec outside the primary key of a constant
    /// or of that field plus a constant (`Qty := 7`, `Qty := Qty + 1`, `Descr := Descr + '+ins'`). No other trigger or
    /// procedure, no table extension, no subscriber.
    fn part_table_code_measured(&self, rec: &Rec) -> bool {
        let engine = self.engine();
        let t = rec.borrow().table as usize;
        let program = &engine.program;
        let o = &program.objects[t];
        let (Some(table), Some(rec_slot)) = (o.table.as_ref(), o.rec_slot) else {
            return false;
        };
        let key = &table.keys[0];
        table_code(&engine, t).is_some()
            && o.routines.iter().enumerate().all(|(r, routine)| {
                let kind = routine.is_trigger
                    && match routine.field {
                        None => routine.name.eq_ignore_ascii_case("OnInsert"),
                        Some(f) => routine.name.eq_ignore_ascii_case("OnValidate") && !key.contains(&f),
                    };
                kind && measured_table_trigger_body(&engine, t, r, rec_slot, key)
            })
    }

    /// The part shape corpus PR 2769 measures: [`Self::linked_list_part`] on a Card host.
    pub(super) fn linked_list_part_on_card(&self, st: &St) -> bool {
        self.list_part_on_host(st, &al_ir::PageType::Card) && self.linked_list_part(st)
    }

    /// A ListPart with a SubPageLink, over a stored table, on a Card host (corpus PR 2769) or on a Document host, which gives
    /// the same insert log (corpus PR 2803).
    pub(super) fn linked_list_part(&self, st: &St) -> bool {
        let Some((host, control)) = st.borrow().host.as_ref().and_then(|(h, c)| Some((h.upgrade()?, *c))) else {
            return false;
        };
        let engine = self.engine();
        let linked = (page_of(&engine, &host).controls[control].part_link.as_ref())
            .is_some_and(|l| l.provider.is_none() && !l.entries.is_empty());
        let on_host = self.list_part_on_host(st, &al_ir::PageType::Card) || self.list_part_on_document_host(st);
        linked && on_host && !self.page_rec(st).borrow().temporary
    }
}

/// The body of the part's trigger `name` (routine `r` of page `page`) is the probe's (page 62724, :153, :160): OnNewRecord a
/// log call, OnInsertRecord a log call then `exit(true)`; the log text formats fields of Rec and xRec and the trigger's
/// parameter.
fn measured_part_trigger_body(engine: &crate::Engine, tables: &[usize], page: usize, name: &str, r: usize) -> bool {
    let program = &engine.program;
    let o = &program.objects[page];
    let (Some(routine), Some(rec), Some(xrec)) = (o.routines.get(r), o.rec_slot, o.xrec_slot) else {
        return false;
    };
    let formatted = |e: &ir::Expr| {
        field_of(e, rec).is_some()
            || field_of(e, xrec).is_some()
            || matches!(e, ir::Expr::Load(ir::Place::Local(l)) if *l < routine.params)
    };
    let log = |s: &ir::Stmt| log_or_trace_call(engine, tables, routine, s, &formatted, &|_| false);
    let exits_true = |e: &ir::Expr| matches!(e.unconverted(), ir::Expr::Const(ir::Const::Boolean(true)));
    let mut stmts = code_stmts(program, page, r);
    // The lowering ends a trigger with a return value by an `exit` of its default, unreachable after an `exit`.
    if let [.., ir::Stmt::Exit(Some(_)), ir::Stmt::Exit(Some(_))] = stmts.as_slice() {
        stmts.pop();
    }
    match (name, stmts.as_slice()) {
        ("onnewrecord", [s]) => log(s),
        ("oninsertrecord", [s, ir::Stmt::Exit(Some(e))]) => log(s) && exits_true(e),
        _ => false,
    }
}

/// The body of trigger `r` of table `t` (Rec in global `rec`, primary key `key`) is a log call of fields of Rec, then at most
/// one write of a constant or of the field itself plus a constant to a field of Rec outside the primary key (see
/// `part_table_code_measured`).
fn measured_table_trigger_body(engine: &crate::Engine, t: usize, r: usize, rec: usize, key: &[usize]) -> bool {
    let program = &engine.program;
    let Some(routine) = program.objects[t].routines.get(r) else {
        return false;
    };
    let formatted = |e: &ir::Expr| field_of(e, rec).is_some();
    let write = |s: &ir::Stmt| {
        let ir::Stmt::Assign(ir::Place::Field(base, f), v) = s else {
            return false;
        };
        let value = match v.unconverted() {
            ir::Expr::Const(_) => true,
            ir::Expr::Binary(ir::BinOp::Add, a, b) => {
                field_of(a.unconverted(), rec) == Some(*f) && matches!(b.unconverted(), ir::Expr::Const(_))
            }
            _ => false,
        };
        matches!(**base, ir::Place::Global(g) if g == rec) && !key.contains(f) && value
    };
    match code_stmts(program, t, r).as_slice() {
        [log] => log_or_trace_call(engine, &[t], routine, log, &formatted, &|_| false),
        [log, w] => log_or_trace_call(engine, &[t], routine, log, &formatted, &|_| false) && write(w),
        _ => false,
    }
}
