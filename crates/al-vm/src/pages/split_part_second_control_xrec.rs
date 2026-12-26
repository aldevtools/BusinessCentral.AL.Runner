//! The xRec a new line of an AutoSplitKey ListPart hands to OnInsertRecord when SetValue moves the focus to a second control
//! and the line is inserted there: the row the line was started below, also when that row is the last row of the view
//! (tests/al-language/pages/parts/PartSplitKeyInsertTiming.al:530 Timing_Card_Two_DescrSeq, `INS 35000 x=20000` :552; :560
//! Timing_Card_Two_SeqDescr, :590 Timing_Card_Two_QtyDescr, :620 Timing_Card_Three; :899 Timing_CardPK_Two, `INS 50000
//! x=40000`, :929 Timing_CardPK_Three; :1175 TableTrig_Card_DescrSeq, :1205 TableTrig_Card_SeqDescr, :1262
//! TableTrig_Card_Three with table code). Only the measured shape takes it; every other shape keeps the earlier path (the
//! blank xRec after the last row, `insert_draft`).
//!
//! The xRec a new AutoSplitKey ListPart line hands to OnInsertRecord when SetValue on a second
//! control inserts it below the last row of the view (al-runner issue 8050,
//! corpus:"PG ST Insert Timing"): the measured shape only, every other shape keeps
//! `insert_draft`'s xRec; xRec is put back when the insert does not happen. Entry points:
//! `insert_at_second_control` (by `activate`), `split_view_last_row` (by `part_new_xrec`: the last row OnNewRecord sees on a part
//! read in another order), `auto_split_part_pinned` (the pinned scenario both rest on),
//! `split_order_known` (the pages in another order whose numbers are pinned or measured, for `split_lines.rs`).

use super::pinned_shape::{PartStep, PinnedPart, TestCall, code_stmts, field_of, log_or_trace_call, table_code};
use super::*;
use al_builtins::page_op::PageMethod;
use al_builtins::record_op::RecordOp;

impl Session {
    /// The insert of a new line when the focus moves to a second control of it (`activate`). In the measured shape the
    /// line's OnInsertRecord sees the row it was started below as xRec. When the line stays new (OnInsertRecord answered
    /// false) or the insert raised, xRec is put back to what it held before, so a later insert of the same line starts from
    /// main's xRec. No measured shape gets there: the gate requires an OnInsertRecord that answers Yes and table code that
    /// raises nothing.
    pub(super) fn insert_at_second_control(&mut self, st: &St, setting_value: bool) -> Result<(), Signal> {
        let anchor = if setting_value {
            self.split_part_second_control_anchor(st)?
        } else {
            None
        };
        let before = anchor.map(|anchor| {
            let before = self.page_xrec_fields(st);
            self.set_xrec_fields(st, anchor);
            before
        });
        let inserted = self.insert_draft(st);
        if let Some(before) = before
            && (inserted.is_err() || st.borrow().draft)
        {
            self.set_xrec_fields(st, before);
        }
        inserted
    }

    /// The row the line was started below, when the line is the measured shape; `None` for every other shape. Every fact
    /// the probe measured is required:
    /// - the pages (`PAGES`, `part_pages_are`) and the link of `auto_split_part_pinned`: a Card host with no trigger, a
    ///   ListPart whose only properties beyond the plain ones are AutoSplitKey (no DelayedInsert, no SourceTableView) and that
    ///   declares OnInsertRecord, the one reader of this xRec; the host opened by the test's OpenEdit, the part a direct part
    ///   of it;
    /// - the part read ascending, in the primary key (:921, page 62728) or in a secondary key its SubPageView sets (:552,
    ///   page 62727);
    /// - the part's triggers log and OnInsertRecord answers Yes (`part_trigger_bodies_measured`);
    /// - the test's calls (`second_control_steps`);
    /// - the line started below the last row of a view the client holds whole (`part_line_started_at_view_end`; four rows);
    /// - nothing wrote to the store since `New()` started the line, and the line's number is still blank;
    /// - the part's table runs no code, or code of the measured kinds (`part_table_code_measured`).
    fn split_part_second_control_anchor(&mut self, st: &St) -> Result<Option<Vec<Value>>, Signal> {
        let Some(anchor) = st.borrow().after_new.clone() else {
            return Ok(None);
        };
        // The probe's pages: page 62724 (AutoSplitKey, no DelayedInsert, no SourceTableView, OnNewRecord and OnInsertRecord
        // that log) or 62726 (the same over table 62722) on host pages 62727, 62728 and 62732.
        const PAGES: PinnedPart = PinnedPart {
            host_type: ir::PageType::Card,
            host_triggers: &[],
            part_triggers: &["onnewrecord", "oninsertrecord"],
            part_properties: &["autosplitkey"],
            part_variable_controls: false,
            part_variable_validate: false,
            part_field_validate_update: false,
            part_expression_controls: false,
            unlinked: false,
            card_part: false,
            view_filter: false,
            sibling_parts: false,
            user_filter: false,
            host_temporary: false,
            part_temporary: false,
        };
        let rec = self.page_rec(st);
        let (root, part) = Self::tree_root(st);
        let shape = part.is_some()
            && root.borrow().test_open_edit()
            && rec.borrow().ascending
            && self.has_auto_split_key(st)
            && self.is_list(st)
            && self.declares(st, "oninsertrecord")
            && self.part_pages_are(st, &PAGES)?
            && self.part_trigger_bodies_measured(st)
            && self.auto_split_part_pinned(st, &rec)?
            && self.second_control_steps(st, &rec)?
            && self.part_line_started_at_view_end(st, &anchor)? == Some(true)
            && st.borrow().new_line_writes == Some(self.write_mark())
            && self.new_line_number_blank(&rec)?
            && self.part_table_code_measured(&rec);
        Ok(shape.then_some(anchor))
    }

    /// The test's calls since the host opened, as the probe makes them (:552..:557): the host's `GoToKey`, the part's `Last`
    /// answering Yes, `New`, a value typed into one control and, running now, into another; both controls over fields of Rec
    /// outside the primary key; no call raised. Value reads in between are left out (`part_steps`).
    fn second_control_steps(&self, st: &St, rec: &Rec) -> Result<bool, Signal> {
        use PageMethod as M;
        use PartStep::{Host, Own};
        use TestCall::{Page, Write};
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
        let page = page_of(&engine, st);
        let non_key = |i: usize| matches!(page.controls.get(i).map(|c| &c.binding), Some(ir::Binding::Field(pos)) if !table.keys[0].contains(pos));
        let (root, _) = Self::tree_root(st);
        let none_failed = root.borrow().tree_calls.iter().all(|c| !c.failed);
        // `activate` inserts only when the focus moves, so the two controls are two different ones.
        Ok(non_key(a) && non_key(b) && none_failed)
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

    /// The last primary key field of the line (its Integer number) still holds 0: nothing numbered the line yet.
    fn new_line_number_blank(&self, rec: &Rec) -> Result<bool, Signal> {
        let table = self.table(rec)?;
        let Some(&pos) = table.keys[0].last() else {
            return Ok(false);
        };
        Ok(matches!(rec.borrow().fields.get(pos), Some(Value::Integer(0))))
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

    /// The pinned scenario (corpus:"PG SK Split Key Other Order", pages 62613..62621 and codeunit 62622), every fact required; any
    /// other part read in another order is refused as before:
    /// - the pages (`part_pages_are`): a Card host with no trigger whose controls are fields of Rec and this part; a ListPart
    ///   that declares AutoSplitKey, with or without DelayedInsert, a SourceTableView that only sorts, and no trigger but
    ///   OnNewRecord and OnInsertRecord (corpus:page:"PG SK Lines"/OnNewRecord, corpus:page:"PG SK Lines"/OnInsertRecord; they only log, so a part with fewer runs less code); controls over fields
    ///   of Rec without a trigger; no page extension, table extension or subscriber;
    /// - the link and the view: `SubPageLink = "Head Code" = field(Code)` (corpus:page:"PG SK Host PkAsc") on every primary key field but the last,
    ///   which is an Integer (:50); a SubPageView that only sorts (:233, :256, :278); no filter in any filter group but the
    ///   link's (no `where`, no filter the part's code or the test set), a stored table, no marks;
    /// - how the host opened: the test's OpenEdit, or the static `Page.RunModal` whose handler gets the page (:560);
    /// - the test's calls since then (`split_calls_pinned`).
    pub(in crate::pages) fn auto_split_part_pinned(&mut self, st: &St, _rec: &Rec) -> Result<bool, Signal> {
        const PAGES: PinnedPart = PinnedPart {
            host_type: ir::PageType::Card,
            host_triggers: &[],
            part_triggers: &["onnewrecord", "oninsertrecord"],
            part_properties: &["autosplitkey", "delayedinsert", "sourcetableview"],
            part_variable_controls: false,
            part_variable_validate: false,
            part_field_validate_update: false,
            part_expression_controls: false,
            unlinked: false,
            card_part: false,
            view_filter: false,
            sibling_parts: false,
            user_filter: false,
            host_temporary: false,
            part_temporary: false,
        };
        let by_test = match Self::part_host_opened(st) {
            Some((true, PageMode::Edit, false, false)) => true,
            Some((false, PageMode::Edit, true, true)) => false,
            _ => return Ok(false),
        };
        Ok(self.has_auto_split_key(st)
            && self.part_pages_are(st, &PAGES)?
            && self.part_key_is_link_then_integer(st)?
            && Self::split_calls_pinned(st, by_test))
    }

    /// The pages read in another order whose numbers BC gave: `true` for the pinned scenario, `false` for the cells of corpus
    /// branch probe-autosplitkey-numbering, "ASN Numbering Other Order": a List page or the part of a Card, the page the test
    /// opened with OpenEdit, an Integer as the last key field, no filter but the link's, the host on one row. `None`, any other one: not measured
    /// (issue 11998), so the insert refuses.
    pub(in crate::pages) fn split_order_known(&mut self, st: &St, rec: &Rec) -> Result<Option<bool>, Signal> {
        // The pinned `Next` moves to a row. One past the last row puts a second blank line below that row: measured
        // ("ASN Numbering Other Order", First Next New), not pinned. An empty part shows its blank line above the new one.
        if self.auto_split_part_pinned(st, rec)? {
            let s = st.borrow();
            if s.split.neighbors().0.is_none() || s.split.place().0 == 1 {
                return Ok(Some(true));
            }
        }
        let (host, part) = Self::tree_root(st);
        let host_type = self.engine.object_facts[host.borrow().object as usize]
            .page_type
            .clone();
        let measured_type = match part {
            Some(_) => al_ir::PageType::Card,
            None => al_ir::PageType::List,
        };
        let measured = host_type == Some(measured_type)
            && Self::part_host_opened(st) == Some((true, PageMode::Edit, false, false))
            && matches!(self.split_key_type(rec)?, RtType::Integer)
            && (part.is_none() || Self::host_stays_under_part(st));
        let table = self.table(rec)?;
        let leading = &table.keys[0][..table.keys[0].len() - 1];
        let linked_only = rec
            .borrow()
            .filters
            .iter()
            .all(|f| f.group == super::parts::LINK_GROUP && leading.contains(&f.field));
        Ok((measured && linked_only).then_some(false))
    }

    /// The test used only the part since it went to the host's row, and then closed the host.
    fn host_stays_under_part(part: &St) -> bool {
        use PartStep::{Host, Own, OwnNo};
        use TestCall::Page;
        Self::part_steps(part).is_some_and(|steps| {
            steps
                .iter()
                .skip_while(|s| matches!(s, Host(Page(PageMethod::GoToKey))))
                .all(|s| matches!(s, Own(_) | OwnNo(_) | Host(Page(PageMethod::Close))))
        })
    }

    /// The calls of the pinned tests on the host and the part, the running one last (reads of the part's fields stand between
    /// them): `GoToKey` on a host the test opened (:386, none in the modal handler :568); then no move (:479), `Last` (:387),
    /// `First` (:420) or `First` and a `Next` that moved (:454); then `New` and one or two values typed into the row (:394,
    /// :553), at most twice (:538 PkAsc_TwoNewRowsInARow); then the host's `Close` or its OK action (:571). Any other call, a
    /// call on the host between them, or a write to the store between two calls is not pinned.
    fn split_calls_pinned(st: &St, by_test: bool) -> bool {
        use PageMethod as M;
        use PartStep::{Host, Own};
        use TestCall::{Other, Page, Write};
        let Some(steps) = Self::part_steps(st) else {
            return false;
        };
        let mut s = &steps[..];
        s = match (by_test, s) {
            (true, [Host(Page(M::GoToKey)), rest @ ..]) => rest,
            (false, _) => s,
            _ => return false,
        };
        s = match s {
            [Own(Page(M::First)), Own(Page(M::Next)), rest @ ..] => rest,
            [Own(Page(M::First | M::Last)), rest @ ..] => rest,
            _ => s,
        };
        for _ in 0..2 {
            let [Own(Page(M::New)), rest @ ..] = s else {
                break;
            };
            let typed = rest.iter().take_while(|c| matches!(c, Own(Write(_)))).count();
            if typed == 0 {
                // The running `New`, or the one that raised "The line cannot be split.".
                return rest.is_empty();
            }
            if typed > 2 {
                return false;
            }
            s = &rest[typed..];
        }
        match s {
            [] => true,
            [Host(Page(M::Close))] => by_test,
            [Host(Page(M::OK))] | [Host(Page(M::OK)), Host(Other(M::Invoke))] | [Host(Other(M::Invoke))] => !by_test,
            _ => false,
        }
    }

    /// The last row of the view of an AutoSplitKey part read in another order, read again: a line the part inserted goes to its
    /// place in the view, the last one too (corpus:"PG SK Split Key Other Order"/SeqDesc_TwoNewRowsInARow `INS 35000 ... | NEW 0
    /// x=35000`: Seq No. 0 sorts last in descending order). `None` for any other part (`part_new_xrec` keeps the window's last
    /// row).
    pub(in crate::pages) fn split_view_last_row(&mut self, st: &St) -> Result<Option<Vec<Value>>, Signal> {
        let rec = self.page_rec(st);
        if !Self::reads_in_view_order(&rec) || !self.has_auto_split_key(st) || !self.auto_split_part_pinned(st, &rec)? {
            return Ok(None);
        }
        let probe = Rc::new(RefCell::new(rec.borrow().clone()));
        self.ret_used = true;
        if matches!(
            self.record_op(RecordOp::FindLast, &probe, &mut [])?,
            Value::Boolean(true)
        ) {
            Ok(Some(probe.borrow().fields.to_vec()))
        } else {
            Ok(None)
        }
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
