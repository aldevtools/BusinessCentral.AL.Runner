//! The view read of a list whose repeater has a control whose Editable or Enabled property is an expression, or whose StyleExpr
//! names a Text variable: the client reads past its window of 20 rows (corpus PR 2147, testpage/RowEditableAfterGetCurrRecord.al,
//! codeunit 69899 "TP RE Agcr Tests"; corpus PR 2180, testpage/EditableExpressionReadOn.al, codeunit 69853 "TP RN Tests";
//! corpus PR 2190, testpage/EditableExpressionReadOnEdges.al, codeunit 53960 "TP RO Edge Tests"; corpus PR 2509,
//! testpage/EditableReadOnOtherTableWrite.al, codeunit 54381 "TP RW Other Table Write"; assumption
//! `list-open-reads-on-editable-expression` until a corpus bump pins them, noted by the steps that use the rows read on, by
//! an open whose extra OnAfterGetRecord runs leave a trace, `read_on_leaves_a_trace`, and by a read on that ends with an error).
//!
//! What BC does, on 27.5, 28.5 and 29.0 alike (`R<code>` is OnAfterGetRecord, `C<code>` OnAfterGetCurrRecord):
//! - a flat list reads the window and the row it opens on, then the last row of the window again and up to 20 rows after it;
//!   with OnAfterGetCurrRecord it then reads the row it opens on twice more and runs that trigger (2147 OpenByTest
//!   `...;RO7;RH1;RO7;RC7;...;RC10;RH1;RH1;CH1;`, 30 rows; Open60Rows `...;RH14;RH1;RH1;CH1;`, the block stops at row 40), without
//!   it the open ends with the rows read on (OpenNoAgcrFlat), and Editable over a field of Rec still answers for the row the
//!   list stands on (2509 OtherTable_Insert_Direct30 `open` `1/No`; a shape whose controls would answer otherwise after the read
//!   keeps main's read, `answers_kept_without_agcr`). A view of exactly one window reads no row past it (2180
//!   Flat20_OpenLastFirst `open` `...;RO7;RH1;RH1;CH1;`) and Last moves over the rows held (`last` `RO7;RO7;CO7;`);
//! - a tree reads the window and the row it opens on (twice, then OnAfterGetCurrRecord, when it declares it), then the last row
//!   of the window again and every row after it (2147 AgcrTreeTemp_WalkLog `...;RO7;RH1;RH1;CH1;RO7;RC7;...;RC10;`,
//!   OpenTree60Rows reads all 60 rows), with TreeInitialState ExpandAll and CollapseAll alike; 20 rows read no more (2180
//!   Tree20_OpenLastFirst);
//! - after a flat read that stopped after a block, a move onto a row held reads it twice and runs OnAfterGetCurrRecord, and
//!   Next onto the last row held reads it again and up to 20 rows after it first, at every block (2190
//!   Flat40_NextOntoTheLastRowHeld to Flat99_NextOntoTheLastRowHeld; 2180 Flat60_NextFrom36To45 `walk`
//!   `Yes|H14|RH14;RO14;...;RC20;RH14;RH14;CH14;`), without OnAfterGetCurrRecord after a read of the row it stands on
//!   (FlatNoAgcr60_NextFrom36To45 `walk`); GoToKey, GoToRecord, FindFirstField and FindNextField are First and then Next until
//!   the row, FindPreviousField Previous (Flat60_GoToKey, Flat60_GoToRecord, Flat60_FindFirstField, Flat60_FindNextPrevious);
//!   a GoToKey past the end reads the rest of the view on its walk, and Last then moves over the rows held
//!   (Flat60_GoToKeyBack); SetValue and the reads of properties run no trigger (Flat60_SetValuePastTheBlock,
//!   Flat60_PropertyReads);
//!   Last: `last_after_one_block_read_on`, from any block (2190 Flat99_NextOntoTheLastRowHeld `last`); after a read that
//!   reached the end of the view, Last on the last row runs no trigger (2190 Flat40_GoToKeyLastRow `last`);
//! - TestPage.Filter.SetFilter reads the new view as the open does, after any filter (2180 Flat60_Filter, Flat30_Filter
//!   `filter`; 2190 Flat60_FilterTwice, Flat60_FilterCleared, Flat60_FilterOr, Flat60_FilterAfterWrite);
//! - the refresh after an action of a Worksheet with OnAfterGetCurrRecord reads on as the open does in the measured shapes
//!   (`read_on_after_the_refresh`; in 2190 `TP RO Row`, Line No. / Code step by 10, so `M10` is row 1 and `M20` is row 2):
//!   from row 1 of 60 rows right after the open (2190 Actions60_InsertBefore, Actions60_InsertAmong, Actions60_InsertAfter,
//!   with and without CurrPage.Update), after a second block or Last (PR 2580, testpage/EditableExpressionReadOnTriggerWrites.al,
//!   codeunit 70026 "TP RT Trigger Writes", Act60_block_ins, Act60_block_flip, Act60_last_insupd), and of 99 rows after a
//!   second block (2580 Act99_block_ins, Act99_block_flip), leaving as many rows or one more, and holds the row the action
//!   inserted; from row 2 of 30 rows leaving 30 rows (2190 Actions30_FlipEdit); and a 30-row tree from row 1 leaving 30 rows
//!   after its OnAfterGetCurrRecord (TreeAction30_FlipEdit). Every other refresh keeps main's rows
//!   (`leave_the_rows_read_on_to_main`), and so does the refresh of a page whose row trigger writes any table;
//! - on a flat list, the page's own OnAfterGetRecord's Insert, Modify, Delete and DeleteAll on another table, direct and
//!   through a codeunit, run for every row read, repeats included, after OpenEdit and after Last (2509 OtherTable_Insert_Direct30, OtherTable_Insert_Callee60,
//!   OtherTable_Modify_Direct60, OtherTable_Modify_Callee60, OtherTable_Delete_Direct60, OtherTable_Delete_Callee60,
//!   OtherTable_DeleteAll_Direct60, OtherTable_DeleteAll_Callee60);
//! - writes of the source table by the page's OnAfterGetRecord leave the number of runs as it is, rows read after the write
//!   show the new value, and rows deleted ahead are skipped: Modify, directly and through Codeunit.Run by instance or id,
//!   Validate, and a delete of later rows by Codeunit.Run or a filtered Truncate, on 30 and 60 rows (2580 DirectMod30_OpenLast
//!   to TruncLater60_OpenLast). Served on a flat list the test opened, in its primary key, ascending, unfiltered, before any
//!   other call (`reads_the_whole_table_as_opened`). A delete of every row runs the trigger once and reads no window to read on
//!   from.
//!
//! What decides the read on is a repeater control whose Editable or Enabled is an expression: of a page variable, of a field of
//! Rec, of both, or Enabled only, on the page's own field or on one a page extension adds (2180 RecExpr30, EnabledOnly30,
//! VarNotRow30; 2190 FlatCompound30, ExtBase30); or whose StyleExpr on the page's own field names a Text variable (StyleExpr30).
//! A control hidden by Visible = false does not read on (2190 Hidden30); any other Visible on it is not measured.
//! The page without one reads the window and the row it opens on only (2147 OpenBarePlain, OpenBareList), and so does an
//! expression on a field outside the repeater, a Visible expression or Editable = false (2180 Outside30, VisibleExpr30,
//! EditableLiteral30). A StyleExpr of another kind keeps main's read, and so does a tree in any shape but the one 2147
//! measured (`opens_reading_on`). Measured on flat lists to make no difference: a Worksheet or a List, a stored or a temporary
//! table, OpenEdit, OpenView or a page TestPage.Trap caught, a range of the primary key, a descending view, another key,
//! OnOpenPage, OnAfterGetCurrRecord, InsertAllowed, a page extension's OnAfterGetRecord and an OnAfterGetRecordEvent subscriber (2190 ExtLog30, Sub30), and
//! Page.Run without a record in a PageHandler (Flat30_PageHandlerRun). Page.Run with a record, a Page variable after
//! SetRecord and an OnOpenPage that moves Rec read differently (2190 Flat30_TrapRecordMiddle) and keep main's read, and so
//! does TestPage.Filter.SetFilter on a page they opened. Every other view, a page with OnFindRecord or OnNextRecord, a part, a
//! modal or lookup page, and an open after other calls keep main's read. So do the shapes no measured page has
//! (`page_facts_as_measured`, `row_triggers`): Editable, DelayedInsert or AutoSplitKey on the page, an Editable
//! repeater, a FlowField in it, a control of a page extension on a tree, and a row trigger, a procedure it calls or a
//! subscriber that moves or changes Rec or may change the source table other than as measured (`effects/table_write.rs`), a
//! tree whose row triggers write a table, OnAfterGetCurrRecord, an extension or a subscriber that writes one, and a List of the
//! shape main grows one block on (`grow_block.rs`).
//! Entry points: `open_reads_on_flat` (by `populate_window_in_view`), `open_reads_on_tree` (by
//! `page_first_row_from`), `last_after_one_block_read_on` and `next_onto_the_last_row_held` (by `move_in_client_rows`),
//! `read_on_after_the_refresh` (by `read_list_again_from_row_in_view`) and `tree_reads_on_after_the_refresh` (by `run_refresh`).

use super::page_run_close::PageRunCall;
use super::pinned_shape::TestCall;
use super::state::OpenReadOn;
use super::state::row_block::{is_a_load, load_size};
use super::*;
use crate::effects::{Writes, root, touches_rec};
use al_builtins::assumptions::{Assumption, assume};
use al_builtins::page_op::PageMethod;

impl Session {
    /// Whether the page is reading its view as the measured pages do, and its repeater has a control whose property makes the
    /// client read on (module comment). A flat list: its open before any other call, or `TestPage.Filter.SetFilter` after reads
    /// of field values only (corpus PR 2180 Flat60_Filter, Flat30_Filter `filter`), in the views of the module comment, with an
    /// Editable or Enabled expression or a StyleExpr naming a Text variable. A tree only as corpus PR 2147 measured it: opened
    /// by the test, in its primary key, ascending, filtered by its cut only, with an Editable expression over the page's
    /// variables (corpus PR 2180 measured the other facts on flat lists only).
    fn opens_reading_on(&mut self, st: &St) -> Result<bool, Signal> {
        let flat = self.tree_indentation(st).is_none();
        let opening = {
            let s = st.borrow();
            // Measured routes: the test's own open, and Page.Run without a record, caught by TestPage.Trap or read in a PageHandler
            // (corpus PR 2180 FlatTrapped30_OpenLastFirst; PR 2190 Flat30_PageHandlerRun `open`). Page.Run with a record, a Page
            // variable after SetRecord and an OnOpenPage that moved Rec read the rows above the row they open on (PR 2190
            // Flat30_TrapRecordMiddle, Flat30_TrapVariableSetRecord, OnOpenGet30_OpenPreviousFirstLast `open`): they keep main's read.
            let route = s.opened_by_test
                || if s.caught_by_trap {
                    s.trapped_run == Some(PageRunCall::StaticWithoutRecord)
                } else {
                    s.page_run.as_ref().is_some_and(|r| r.is_static_without_record())
                };
            // The filter's read is measured on the routes of the open only (corpus PR 2180 Flat60_Filter `filter`, opened by the
            // test); after the others it keeps main's read.
            let reads_its_view = (s.open_read && s.test_calls.is_empty() && route && (flat || s.opened_by_test))
                || (flat
                    && route
                    && s.filter_read
                    && !s.test_calls_overflow
                    && s.test_calls.iter().all(|c| {
                        matches!(
                            c,
                            TestCall::Read
                                | TestCall::Page(PageMethod::Filter)
                                | TestCall::Other(PageMethod::SetFilter)
                        )
                    }));
            reads_its_view
                && !s.opened_on_moved_rec
                && matches!(s.mode, PageMode::Edit | PageMode::View)
                && !s.modal
                && !s.lookup
                && s.host.is_none()
                && s.parts.is_empty()
                && !s.open_reads_above
        };
        let object = st.borrow().object as usize;
        let list_type = matches!(
            self.engine.object_facts[object].page_type,
            Some(al_ir::PageType::Worksheet | al_ir::PageType::List)
        );
        if !opening
            || !list_type
            || !self.has_source(st)
            || !self.declares(st, "onaftergetrecord")
            || self.declares(st, "onfindrecord")
            || self.declares(st, "onnextrecord")
            || !self.page_facts_as_measured(st)
        {
            return Ok(false);
        }
        match self.row_triggers(st) {
            RowTriggers::Unmeasured => return Ok(false),
            // Writes of another table are measured on flat lists (corpus PR 2509), writes of the source table on a flat list the
            // test opened, in its primary key, ascending and unfiltered (corpus PR 2580 DirectMod30_OpenLast); a tree, a filter
            // and any other view keep main's read.
            RowTriggers::WritesOther if !flat => return Ok(false),
            RowTriggers::WritesSource if !flat || !self.reads_the_whole_table_as_opened(st) => return Ok(false),
            RowTriggers::WritesOther | RowTriggers::WritesSource | RowTriggers::Reads => {}
        }
        // A List of the shape main grows one block on keeps main's rows: only a StyleExpr can make such a page read on, and
        // none was measured there (`grow_block.rs` `page_grows_one_block`).
        if self.page_grows_one_block(st)? {
            return Ok(false);
        }
        // The view of a flat list: in any key, either order, filtered in group 0 on a field of the primary key or not at all
        // (corpus PR 2180 ViewedRange, ViewedDescending, ViewedRankKey `open`, Flat60_Filter `filter`); the cut of a tree is its
        // own.
        let view = {
            let rec = self.page_rec(st);
            let pk = self.table(&rec)?.keys[0].clone();
            let r = rec.borrow();
            r.adhoc.is_none()
                && r.field_descending == 0
                && !r.marked_only
                && (flat || (r.key == 0 && r.ascending))
                && r.filters
                    .iter()
                    .all(|f| f.group == super::open::TREE_GROUP || (flat && f.group == 0 && pk.contains(&f.field)))
        };
        let controls = page_of(&self.engine(), st).controls.len();
        let expression = (0..controls).any(|i| {
            // A control hidden by Visible = false does not read on (PR 2190 Hidden30_OpenLastFirst `open` `R10-200;M10;`); a
            // control with any other Visible property is not measured and keeps main's read.
            if !self.in_repeater(st, i) || page_of(&self.engine(), st).controls[i].prop("visible").is_some() {
                return false;
            }
            if !flat {
                // Only the page's own control is measured on a tree (corpus PR 2147 AgcrTreeTemp_WalkLog, PR 2190
                // TreeCompound30_OpenLastFirst): `prop_global_slots` answers no control a page extension adds, so that one keeps
                // main's read.
                let editable = matches!(page_of(&self.engine(), st).controls[i].prop("editable"), Some(p) if !matches!(p, ir::PropVal::Lit(_)));
                return editable && self.prop_global_slots(st, i, "editable").is_some_and(|slots| !slots.is_empty());
            }
            let engine = self.engine();
            let control = &page_of(&engine, st).controls[i];
            // A StyleExpr is kept as the text of its expression; the one measured names a Text variable of the page (corpus PR
            // 2180 StyleExpr30_OpenLastFirst `open`). A Visible expression or a literal Editable does not read on
            // (VisibleExpr30_OpenLastFirst, EditableLiteral30_OpenLastFirst `open`). A StyleExpr on a control a page extension
            // adds is not measured; an Editable expression there is (PR 2190 ExtBase30_OpenLastFirst `open`).
            let style_var = control.owner.is_none()
                && matches!(control.prop("styleexpr"), Some(ir::PropVal::Lit(t))
                if matches!(
                    super::code_inserted_coded::global_type(&engine.program.objects[object].globals, t),
                    Some(RtType::Text(_))
                ));
            style_var
                || ["editable", "enabled"]
                    .iter()
                    .any(|name| matches!(control.prop(name), Some(p) if !matches!(p, ir::PropVal::Lit(_))))
        });
        let answers_kept = !flat || self.declares(st, "onaftergetcurrrecord") || self.answers_kept_without_agcr(st);
        Ok(view && expression && answers_kept)
    }

    /// Whether the property `name` of control `idx` is an expression of fields of Rec and constants only: it answers for the row
    /// the list stands on whichever row OnAfterGetRecord ran with last, so `row_prop_bool` reads it after a read on as main does
    /// (2509 OtherTable_Insert_Direct30 `open` `1/No`, `on last` `30/No`).
    pub(super) fn prop_reads_rec_only(&self, st: &St, idx: usize, name: &str) -> bool {
        let rec_slot = self.engine().program.objects[st.borrow().object as usize].rec_slot;
        self.prop_is_expression_of(
            st,
            idx,
            name,
            &mut |place| matches!(root(place), ir::Place::Global(g) if Some(*g) == rec_slot),
        )
    }

    /// Without OnAfterGetCurrRecord a flat read on leaves OnAfterGetRecord run last for another row than the one the list
    /// stands on. Whether the runtime still answers what main answered there: no repeater control over a page variable
    /// (`control_value_read`), and every Editable and Enabled expression one of page variables only (held per row) or of fields
    /// of Rec only. Any other page keeps main's read.
    fn answers_kept_without_agcr(&self, st: &St) -> bool {
        let engine = self.engine();
        let page = page_of(&engine, st);
        (0..page.controls.len()).filter(|&i| self.in_repeater(st, i)).all(|i| {
            Self::control_var(page, i).is_none()
                && ["editable", "enabled"].iter().all(|name| {
                    !matches!(page.controls[i].prop(name), Some(p) if !matches!(p, ir::PropVal::Lit(_)))
                        || self.prop_global_slots(st, i, name).is_some()
                        || self.prop_reads_rec_only(st, i, name)
                })
        })
    }

    /// The test's own open, before any other call, of the whole source table in its primary key, ascending.
    fn reads_the_whole_table_as_opened(&self, st: &St) -> bool {
        let opened = {
            let s = st.borrow();
            s.open_read && s.opened_by_test && s.test_calls.is_empty()
        };
        let rec = self.page_rec(st);
        let r = rec.borrow();
        opened && r.key == 0 && r.ascending && r.filters.is_empty() && r.adhoc.is_none() && !r.marked_only
    }

    /// The object facts the measured pages share (corpus PR 2147, 2180 and 2190: their pages in testpage/RowEditableAfterGetCurrRecord.al,
    /// EditableExpressionReadOn.al and EditableExpressionReadOnEdges.al): no Editable, DelayedInsert or AutoSplitKey on the page
    /// or a page extension, no Editable on the repeater, and no FlowField in it. A page with any of them is not measured and keeps
    /// main's read.
    fn page_facts_as_measured(&self, st: &St) -> bool {
        let engine = self.engine();
        let object = st.borrow().object as usize;
        let page = page_of(&engine, st);
        let sets = |o: usize| {
            engine.program.objects[o].properties.iter().any(|(k, _)| {
                ["editable", "delayedinsert", "autosplitkey"]
                    .iter()
                    .any(|name| k.eq_ignore_ascii_case(name))
            })
        };
        if sets(object) || page.extensions.iter().any(|&e| sets(e)) {
            return false;
        }
        let table = self.page_rec(st).borrow().table as usize;
        let Some(def) = engine.program.objects[table].table.as_ref() else {
            return false;
        };
        page.controls.iter().enumerate().all(|(i, c)| {
            if c.kind == ir::ControlKind::Repeater {
                return c.prop("editable").is_none();
            }
            !(self.in_repeater(st, i) && matches!(c.binding, ir::Binding::Field(p) if def.fields[p].calc.is_some()))
        })
    }

    /// What the code that runs for every row read on does to the rows: OnAfterGetRecord and OnAfterGetCurrRecord of the page and
    /// of its page extensions, the procedures of the page and its extensions they call, and the OnAfterGetRecordEvent and
    /// OnAfterGetCurrRecordEvent subscribers. The read on steps from the row such a trigger leaves
    /// (`read_on_from_the_last_row_held`), so a trigger that calls a method of Rec other than `Validate`, writes it, hands it on
    /// by `var`, runs ClearAll or raises an event of its own someone subscribes to is `Unmeasured`, and so is anything reachable
    /// from those triggers that the walk cannot follow (`effects/table_write.rs`). The measured writes (corpus PR 2509 of
    /// another table, PR 2580 of the source table) are the page's own OnAfterGetRecord's: from OnAfterGetCurrRecord, an
    /// extension or a subscriber they are `Unmeasured` too. A write behind a switch that is off now is none (the trace the
    /// pinned trees log to, corpus PR 2147).
    fn row_triggers(&self, st: &St) -> RowTriggers {
        let code = self.row_code(st, &["onaftergetrecord", "onaftergetcurrrecord"]);
        let engine = self.engine();
        let object = st.borrow().object as usize;
        let base_rec = engine.program.objects[object].rec_slot;
        let touched = code.raises
            || code.page_side.iter().any(|&(o, r)| {
                let own_rec = engine.program.objects[o].rec_slot;
                let is_rec = |p: &ir::Place| match p {
                    ir::Place::Global(g) => Some(*g) == own_rec,
                    ir::Place::BaseGlobal(g) => Some(*g) == base_rec,
                    _ => false,
                };
                touches_rec(engine.program.objects[o].routines[r].body.stmts(), &is_rec, true)
            })
            || code.subscribers.iter().any(|&(o, r)| {
                let routine = &engine.program.objects[o].routines[r];
                let params = routine.params;
                touches_rec(
                    routine.body.stmts(),
                    &|p| matches!(p, ir::Place::Local(n) if *n < params),
                    false,
                )
            });
        if touched {
            return RowTriggers::Unmeasured;
        }
        let source = self.page_rec(st).borrow().table;
        let page_agr: Vec<(usize, usize)> = page_of(&engine, st)
            .triggers
            .iter()
            .filter(|(n, _)| n.as_str() == "onaftergetrecord")
            .map(|(_, r)| (object, *r))
            .collect();
        let off = |o: usize, g: usize| matches!(self.single_global(o, g), None | Some(Value::Boolean(false)));
        let writes = |o: usize, r: usize| engine.row_code_writes(o, r, source, &off);
        let mut found = RowTriggers::Reads;
        for &(o, r) in code.page_side.iter().chain(&code.subscribers) {
            match writes(o, r) {
                None => return RowTriggers::Unmeasured,
                Some(w) if w.source => found = RowTriggers::WritesSource,
                Some(w) if w.other && found == RowTriggers::Reads => found = RowTriggers::WritesOther,
                Some(_) => {}
            }
        }
        // A write is served only when the page's own OnAfterGetRecord is what reaches it.
        if found != RowTriggers::Reads {
            let others = self.row_code(st, &["onaftergetcurrrecord"]);
            let ext = page_of(&engine, st)
                .ext_triggers
                .iter()
                .filter(|(n, _, _)| n.as_str() == "onaftergetrecord")
                .map(|(_, e, r)| (*e, *r));
            let writes_elsewhere = others
                .page_side
                .iter()
                .chain(&others.subscribers)
                .chain(&code.subscribers)
                .copied()
                .chain(ext)
                .any(|(o, r)| writes(o, r) != Some(Writes::default()));
            if writes_elsewhere || page_agr.is_empty() {
                return RowTriggers::Unmeasured;
            }
        }
        found
    }

    /// Whether the OnAfterGetRecord runs of a read on leave a trace AL code can read later: the page's and its page extensions'
    /// OnAfterGetRecord, the procedures of the page and its extensions they call, or an OnAfterGetRecordEvent subscriber writes
    /// a variable of the page or an extension, calls a codeunit it holds, or does anything else that outlives the call (a write
    /// to a SingleInstance codeunit, a database write, a dialog: `Engine::lasting_effect`). Only then is the open's read on
    /// itself something a test can see, and it rests on the assumption from the open; otherwise only the steps that use the
    /// rows read on do (`note_read_on_used`).
    fn read_on_leaves_a_trace(&self, st: &St) -> bool {
        let code = self.row_code(st, &["onaftergetrecord"]);
        let engine = self.engine();
        // `lasting_effect` lets a dialog and some record writes through, as the CaptionClass path checks them when they run;
        // here they are traces too.
        let outlives = |o: usize, r: usize| {
            engine.lasting_effect(o, r).is_some()
                || engine.walked_dialog(o, r).is_some()
                || engine.caption_checked_write(o, r).is_some()
        };
        code.raises
            || code.subscribers.iter().any(|&(o, r)| outlives(o, r))
            || code.page_side.iter().any(|&(o, r)| {
                let body = engine.program.objects[o].routines[r].body.stmts();
                let global = |p: &ir::Place| !matches!(root(p), ir::Place::Local(_));
                let mut on_held = false;
                al_ir::types::for_each_expr_post(body, &mut |e| {
                    if let ir::Expr::Call { instance: Some(i), .. } = e {
                        on_held |= matches!(&**i, ir::Expr::Load(p) if !matches!(root(p), ir::Place::Local(_)));
                    }
                });
                outlives(o, r)
                    || on_held
                    || !crate::effects::stmts_keep_local(body, &global)
                    || crate::effects::call_may_write_global(body, &global)
            })
    }

    /// The code that runs with the row triggers `triggers` (lower case) of the page: those triggers of the page and of its page
    /// extensions with the procedures of the page and its extensions they call (`page_side`), the subscribers of the events of
    /// those triggers (`subscribers`), and whether that code raises an event of its own that someone subscribes to (`raises`).
    fn row_code(&self, st: &St, triggers: &[&str]) -> RowCode {
        let engine = self.engine();
        let object = st.borrow().object as usize;
        let page = page_of(&engine, st);
        let subscribers = triggers
            .iter()
            .flat_map(|t| {
                engine
                    .events
                    .subscribers
                    .get(&(object, format!("{t}event")))
                    .into_iter()
                    .flatten()
            })
            .map(|s| (s.object, s.routine))
            .filter(|&(o, r)| engine.program.objects[o].routines.get(r).is_some())
            .collect();
        let mut todo: Vec<(usize, usize)> = page
            .triggers
            .iter()
            .filter(|(n, _)| triggers.contains(&n.as_str()))
            .map(|(_, r)| (object, *r))
            .chain(
                page.ext_triggers
                    .iter()
                    .filter(|(n, _, _)| triggers.contains(&n.as_str()))
                    .map(|(_, e, r)| (*e, *r)),
            )
            .collect();
        let mut page_side = Vec::new();
        let mut raises = false;
        while let Some((o, r)) = todo.pop() {
            if page_side.contains(&(o, r)) {
                continue;
            }
            let Some(routine) = engine.program.objects[o].routines.get(r) else {
                continue;
            };
            page_side.push((o, r));
            al_ir::types::for_each_expr_post(routine.body.stmts(), &mut |e| {
                let ir::Expr::Call {
                    object: callee,
                    routine: cr,
                    ..
                } = e
                else {
                    return;
                };
                if let Some(p) = engine.events.publishers.get(&(*callee, *cr)) {
                    raises |= engine
                        .events
                        .subscribers
                        .get(&(p.object, p.event.clone()))
                        .is_some_and(|s| !s.is_empty());
                } else if *callee == object || page.extensions.contains(callee) {
                    todo.push((*callee, *cr));
                }
            });
        }
        RowCode {
            page_side,
            subscribers,
            raises,
        }
    }

    /// The read on of a flat list's open, after the window and the read of the row it opens on (module comment): the last row of
    /// the window again and up to 20 rows after it, then, with OnAfterGetCurrRecord, the row it opens on once more (the read
    /// that follows and OnAfterGetCurrRecord are the open's own).
    pub(super) fn open_reads_on_flat(&mut self, st: &St) -> Result<(), Signal> {
        if !st.borrow().window.holds_one_load() || self.tree_indentation(st).is_some() || !self.opens_reading_on(st)? {
            return Ok(());
        }
        // A view of exactly one window reads as on main; only the steps that rely on the end it knows rest on the assumption
        // (`note_read_on_used`).
        if self.view_ends_with_the_window(st)? {
            return Ok(());
        }
        self.note_the_reads_of_the_open(st);
        noted_if_it_ends_with_an_error(self.flat_reads_on(st))
    }

    /// The reads of `open_reads_on_flat`.
    fn flat_reads_on(&mut self, st: &St) -> Result<(), Signal> {
        let rec = self.page_rec(st);
        let opened_on = rec.borrow().fields.clone();
        let xrec = self.page_xrec_fields(st);
        let (_, ended) = self.read_on_from_the_last_row_held(st, Some(load_size()))?;
        rec.borrow_mut().fields = opened_on;
        self.set_xrec_fields(st, xrec);
        st.borrow_mut().open_read_on = if ended {
            OpenReadOn::ToTheEnd
        } else {
            OpenReadOn::OneBlock
        };
        if self.declares(st, "onaftergetcurrrecord") {
            self.page_trigger(st, "onaftergetrecord", vec![])?;
        }
        Ok(())
    }

    /// The read on of a tree's open, after its OnAfterGetCurrRecord (module comment): the last row of the window again and every
    /// row after it, the rows its cut hides too. The client's rows then split into the ones the tree shows and the ones it hides.
    pub(in crate::pages) fn open_reads_on_tree(&mut self, st: &St) -> Result<(), Signal> {
        let held = st.borrow().window.len() + st.borrow().tree_hidden.len();
        if !is_a_load(held)
            || st.borrow().window.eof
            || self.tree_indentation(st).is_none()
            || !self.tree_expand_all_with_row_triggers(st)
            || !self.opens_reading_on(st)?
        {
            return Ok(());
        }
        noted_if_it_ends_with_an_error(self.tree_reads_on(st))
    }

    /// The refresh of a tree after an action, whose reads stopped after its first window (`read_on_after_the_refresh`): after its
    /// OnAfterGetCurrRecord the client reads on to the end of the view, as the open does (corpus PR 2190 TreeAction30_FlipEdit
    /// `action` `R10;R10;R10-200;M10;R200-300;`). Called at the end of every refresh.
    pub(super) fn tree_reads_on_after_the_refresh(&mut self, st: &St) -> Result<(), Signal> {
        if st.borrow().open_read_on != OpenReadOn::TreeAfterTheRefresh {
            return Ok(());
        }
        st.borrow_mut().open_read_on = OpenReadOn::No;
        self.tree_reads_on(st)
    }

    /// The read on of a tree that holds its first window: the last row of the window again and every row after it, the rows its
    /// cut hides too (module comment).
    fn tree_reads_on(&mut self, st: &St) -> Result<(), Signal> {
        let Some(level) = self.tree_level_field(st)? else {
            return Ok(());
        };
        let rec = self.page_rec(st);
        // The rows the open read, in the order of the view (the tree's cut left out).
        let view: Vec<Vec<Value>> = self.tree_rows(&rec, level)?.into_iter().map(|(k, _)| k).collect();
        if is_a_load(view.len()) {
            Self::knows_the_end_of_the_view(st);
            return Ok(());
        }
        self.note_the_reads_of_the_open(st);
        let mut read = {
            let mut s = st.borrow_mut();
            let mut read = s.window.take();
            read.append(&mut s.tree_hidden);
            read
        };
        let mut window = Vec::with_capacity(view.len());
        for key in view.iter().take(load_size()) {
            if let Some(i) = read.iter().position(|w| Self::same_key(&w.key, key)) {
                window.push(read.remove(i));
            }
        }
        if !is_a_load(window.len()) {
            return unsupported(
                "the open of a tree whose repeater has a control with an Editable expression, with rows its open did not read in order (not pinned)",
            );
        }
        st.borrow_mut().window.set_rows(window);
        let opened_on = rec.borrow().fields.clone();
        let xrec = self.page_xrec_fields(st);
        let landed = self.row_key(&rec)?;
        if !self.read_tree_rows_whole(st, |this| this.read_on_from_the_last_row_held(st, None).map(|_| ()))? {
            return unsupported("the open of a tree that holds no cut of its rows (not pinned)");
        }
        rec.borrow_mut().fields = opened_on;
        self.set_xrec_fields(st, xrec);
        // The landed row reads its Editable expression as OnAfterGetCurrRecord left it, though the rows read after it ran
        // OnAfterGetRecord (corpus PR 2147 AgcrInverseTreeTemp_Moves_EditableOfLandedRow `open`, after Expand
        // AgcrTreeTemp_Expand_EditableOfLandedRow `collapse`), until OnAfterGetRecord runs again (`page_trigger`). Only this open
        // notes it: on any other page the row OnAfterGetRecord did not run with last stays refused.
        if self.declares(st, "onaftergetcurrrecord") {
            st.borrow_mut().agcr_prop_row = Some(landed);
        }
        st.borrow_mut().open_read_on = OpenReadOn::ToTheEnd;
        Ok(())
    }

    /// A view of exactly one window: the open reads no row past it and knows the end of the view, so Last is a move over the
    /// rows held (corpus PR 2180 Flat20_OpenLastFirst, FlatNoAgcr20_OpenLastFirst `open`, `last`).
    fn view_ends_with_the_window(&mut self, st: &St) -> Result<bool, Signal> {
        if self.view_goes_on_past_the_rows_held(st)? {
            return Ok(false);
        }
        Self::knows_the_end_of_the_view(st);
        Ok(true)
    }

    /// Whether the view has a row after the last row the client holds (read with a copy of Rec: no trigger runs).
    fn view_goes_on_past_the_rows_held(&mut self, st: &St) -> Result<bool, Signal> {
        let probe = Rc::new(RefCell::new(self.page_rec(st).borrow().clone()));
        let Some(last) = st.borrow().window.last().map(|w| w.stored.clone()) else {
            return Ok(false);
        };
        probe.borrow_mut().fields = last.into();
        Ok(self.neighbor_row(&probe, 1)?.is_some())
    }

    /// The end of the reads of the refresh after an action (`read_list_again_from_row_in_view`, before the refresh's own read) on a
    /// list whose open read on: a flat Worksheet with both row triggers whose action left its view as it was reads on again from
    /// the last of the rows it read forward, as its open does, then the row it stands on once more (corpus PR 2190, where Line No.
    /// and Code step by 10 so `M10` is row 1 and `M20` is row 2: Actions60_InsertAmong from row 1 of 60 rows inserting 1 row
    /// `action` `R10;R10;R10-150;R155;R160-190;R10;R190-390;M10;`, Actions60_InsertBefore `...;R10;R5;R10;R200-400;M10;`,
    /// Actions30_FlipEdit from row 2 of 30 rows leaving 30 rows `...;R20;R10-20;R210-300;M20;`, with and without CurrPage.Update);
    /// it then holds the rows it read, the ones before the row first, so a row the action inserted among them is found (GoToKey
    /// `M5;`, `M20-150;M155;`). A 30-row tree that stands on its first row (Code '10', `M10`) and leaves 30 rows holds the rows it
    /// read and reads on after its OnAfterGetCurrRecord (`tree_reads_on_after_the_refresh`). `plain`: the action read the list
    /// again from its row with no other change (no new view, no marks). The facts known before the read are checked before it
    /// (`leave_an_unmeasured_refresh_to_main`); a read that then is not the measured one leaves the client holding the first window,
    /// as on main.
    pub(super) fn read_on_after_the_refresh(
        &mut self,
        st: &St,
        plain: bool,
        back: &[WindowRow],
        forward: &[WindowRow],
    ) -> Result<bool, Signal> {
        if st.borrow().open_read_on == OpenReadOn::No {
            return Ok(false);
        }
        // The facts known before the read are checked there (`leave_an_unmeasured_refresh_to_main`).
        let tree = self.tree_indentation(st).is_some();
        let measured = plain && is_a_load(forward.len()) && if tree { back.is_empty() } else { back.len() <= 1 };
        if !measured {
            self.leave_the_rows_read_on_to_main(st)?;
            return Ok(false);
        }
        assume(Assumption::ListOpenReadsOnEditableExpression);
        if tree {
            // The tree's cut splits these rows (`read_tree_rows_whole`); it reads on after its OnAfterGetCurrRecord.
            let mut s = st.borrow_mut();
            s.window.set_rows(forward.to_vec());
            s.window.from_start = true;
            s.window.eof = false;
            s.window.whole = false;
            s.open_read_on = OpenReadOn::TreeAfterTheRefresh;
            return Ok(true);
        }
        {
            let mut s = st.borrow_mut();
            s.window.set_rows(back.iter().rev().chain(forward).cloned().collect());
            s.window.from_start = true;
            s.window.eof = false;
            s.window.whole = false;
            s.open_read_on = OpenReadOn::OneBlock;
        }
        let rec = self.page_rec(st);
        let on = rec.borrow().fields.clone();
        let xrec = self.page_xrec_fields(st);
        self.read_on_from_the_last_row_held(st, Some(load_size()))?;
        rec.borrow_mut().fields = on;
        self.set_xrec_fields(st, xrec);
        self.populate_current(st)?;
        Ok(true)
    }

    /// The view's row count as an action starts, for a list whose open read on (`leave_an_unmeasured_refresh_to_main`).
    pub(super) fn rows_before_action(&mut self, st: &St) -> Result<Option<i32>, Signal> {
        if st.borrow().open_read_on == OpenReadOn::No || !self.has_source(st) {
            return Ok(None);
        }
        self.view_row_count(st).map(Some)
    }

    /// Before the refresh after an action reads the rows again: a list whose open read on gets main's rows first when the refresh
    /// is not one the cells measure (`read_on_after_the_refresh`), so main's code reads them as main does. Measured: a Worksheet
    /// with OnAfterGetCurrRecord, without OnFindRecord and OnNextRecord, not a part, whose row triggers write no row and whose
    /// view the action left as it was:
    /// - on row 1 of 60 rows (right after the open, after a second block or after Last) or of 99 rows (after a second block),
    ///   leaving as many rows or one more (corpus PR 2190 Actions60_InsertBefore; PR 2580 Act60_block_flip, Act99_block_ins);
    /// - on row 2 of 30 rows leaving 30 rows (PR 2190 Actions30_FlipEdit);
    /// - a 30-row tree with TreeInitialState ExpandAll on row 1 leaving 30 rows (PR 2190 TreeAction30_FlipEdit).
    pub(super) fn leave_an_unmeasured_refresh_to_main(&mut self, st: &St) -> Result<(), Signal> {
        if st.borrow().open_read_on == OpenReadOn::No {
            return Ok(());
        }
        let rec = self.page_rec(st);
        let key = self.row_key(&rec)?;
        let tree = self.tree_indentation(st).is_some();
        let rows_after = self.view_row_count(st)?;
        // Row 1 (60 -> 61 on flat, 30 -> 30 on tree) and row 2 (30 -> 30 on flat): any other cursor row, view length or row-count
        // change keeps main's rows.
        let on_a_measured_row = {
            let s = st.borrow();
            let pos = s.window.iter().position(|w| Self::same_key(&w.key, &key));
            let before = s.open_read_on_action_rows;
            s.window.from_start
                && if tree {
                    s.open_read_on == OpenReadOn::ToTheEnd
                        && s.window.len() + s.tree_hidden.len() == 30
                        && pos == Some(0)
                        // The rows held, the ones the cut hides too, are the count before the action: `before` counts the cut view.
                        && rows_after == 30
                } else {
                    match pos {
                        // Row 1, however the client got its rows: right after the open, after a second block read, after Last
                        // (corpus PR 2580 Act60_block_ins, Act60_last_flip, Act99_block_ins; PR 2190 Actions60_InsertBefore).
                        // The action inserted one row or none.
                        Some(0) => before.is_some_and(|before| {
                            let held = match before {
                                60 => matches!(s.open_read_on, OpenReadOn::OneBlock | OpenReadOn::ToTheEnd),
                                99 => s.open_read_on == OpenReadOn::OneBlock,
                                _ => false,
                            };
                            held && (rows_after == before || rows_after == before + 1)
                        }),
                        Some(1) => {
                            s.open_read_on == OpenReadOn::ToTheEnd
                                && s.window.len() == 30
                                && before == Some(30)
                                && rows_after == 30
                        }
                        _ => false,
                    }
                }
        };
        // A row trigger that writes a table together with an action is not measured (corpus PR 2509, PR 2580).
        let measured = on_a_measured_row
            && self.row_triggers(st) == RowTriggers::Reads
            && st.borrow().host.is_none()
            && (!tree || self.tree_expand_all_with_row_triggers(st))
            && self.is_worksheet(st)
            && self.declares(st, "onaftergetcurrrecord")
            && !self.declares(st, "onfindrecord")
            && !self.declares(st, "onnextrecord")
            && !self.view_changed_by_action_in(st, true)
            && !self.still_reads_once_more(st);
        if measured {
            return Ok(());
        }
        self.leave_the_rows_read_on_to_main(st)
    }

    /// A refresh of a list whose open read on, in a shape no cell measures: the client holds the rows main holds there. With the
    /// cursor in the first window that is the first window, as main's open read no row past it. Past it, on a flat view shorter
    /// than two windows, main got there by moves off the rows it held (`move_in_client_rows` answers `None` past its window), so
    /// it no longer knows how its rows were read (`forget_window_reads`); a longer view main refuses on the way, and so does this.
    fn leave_the_rows_read_on_to_main(&mut self, st: &St) -> Result<(), Signal> {
        let rec = self.page_rec(st);
        let key = self.row_key(&rec)?;
        let flat = self.tree_indentation(st).is_none();
        let mut s = st.borrow_mut();
        let at = s.window.iter().position(|w| Self::same_key(&w.key, &key));
        // Rows past the open's block are held only after moves that took main past its first window: main then no longer knows
        // how its rows were read, wherever the cursor went back to.
        if flat && s.window.from_start && s.window.len() > 2 * load_size() && at.is_some_and(|i| i < load_size()) {
            s.forget_window_reads();
            return Ok(());
        }
        if flat
            && s.window.from_start
            && s.open_read_on == OpenReadOn::ToTheEnd
            && s.window.whole
            && s.window.len() < 2 * load_size()
            && at.is_some_and(|i| i >= load_size())
        {
            s.forget_window_reads();
            return Ok(());
        }
        if !s.window.from_start || !at.is_some_and(|i| i < load_size()) {
            return unsupported(
                "the refresh of a list whose open read on past its window, standing past its first window, in a shape not measured",
            );
        }
        let mut w = s.window.take();
        w.truncate(load_size());
        s.window.set_rows(w);
        s.window.eof = false;
        s.window.whole = false;
        s.open_read_on = OpenReadOn::No;
        Ok(())
    }

    /// The OnAfterGetRecord runs of a read on past the window rest on the assumption from that read when they leave a trace
    /// (`read_on_leaves_a_trace`); the steps that use the rows read on note it anyway (`note_read_on_used`).
    fn note_the_reads_of_the_open(&self, st: &St) {
        if self.read_on_leaves_a_trace(st) {
            assume(Assumption::ListOpenReadsOnEditableExpression);
        }
    }

    /// A step that relies on what a read on left the client holding: it rests on the assumption until a corpus bump pins the
    /// cells (also a step of a later test on a TestPage kept from an earlier one).
    pub(super) fn note_read_on_used(st: &St) {
        if st.borrow().open_read_on != OpenReadOn::No {
            assume(Assumption::ListOpenReadsOnEditableExpression);
        }
    }

    /// Whether a read on read to the end of the view, past the first window: Last on the last row then runs no trigger (corpus
    /// PR 2190 Flat40_NextOntoTheLastRowHeld, Flat40_GoToKeyLastRow to Flat99_GoToKeyLastRow `last` `Yes|<last>|`).
    pub(super) fn read_on_reached_the_end(st: &St) -> bool {
        let s = st.borrow();
        s.open_read_on == OpenReadOn::ToTheEnd && s.window.eof && s.window.holds_over_a_load()
    }

    /// The client holds the whole view from the row it opened on: no later move reads past the rows held.
    fn knows_the_end_of_the_view(st: &St) {
        let mut s = st.borrow_mut();
        s.window.eof = true;
        s.window.whole = true;
        s.open_read_on = OpenReadOn::ToTheEnd;
    }

    /// Whether `Last` reads past the rows the client holds (`last_past_the_window`): on a full window, but not on the rows of a
    /// list whose open read its whole view.
    pub(super) fn last_reads_past_the_rows_held(&self, st: &St, whole_find_view: bool) -> bool {
        let s = st.borrow();
        s.open_read_on != OpenReadOn::ToTheEnd && s.window.holds_one_load() && !whole_find_view
    }

    /// `Last` after a read that stopped after a block past the window: the last row held again and every row after it (Open60Rows,
    /// Open102Rows `last log`; corpus PR 2180 Flat60_FirstLastAround `last`), from any block (corpus PR 2190
    /// Flat99_NextOntoTheLastRowHeld `last`); without OnAfterGetCurrRecord the row the cursor
    /// stands on is read first, and the move ends with the read (FlatNoAgcr60_LastFirst `last` `RH1;RH14;...;RC20;`). The last
    /// row is then read once more and OnAfterGetCurrRecord runs (`RC20;CC20;`); `None` when Last then moves over the rows held
    /// as on any list: when the read found no new row (Flat40_OpenLastFirst `last` `RH14;RH14;RH14;CH14;`), or with the
    /// new-row line, which Last passes on the way (FlatInsert60_LastFirst `last` `...;RC20;C;RC20;RC20;CC20;`).
    pub(super) fn last_after_one_block_read_on(&mut self, st: &St) -> Result<Option<bool>, Signal> {
        assume(Assumption::ListOpenReadsOnEditableExpression);
        let agcr = self.declares(st, "onaftergetcurrrecord");
        if !agcr {
            self.populate_current(st)?;
        }
        let rec = self.page_rec(st);
        let on = rec.borrow().fields.clone();
        let xrec = self.page_xrec_fields(st);
        let before = self.xrec_before_move(st);
        let (new_rows, _) = self.read_on_from_the_last_row_held(st, None)?;
        if new_rows == 0 || st.borrow().new_line {
            rec.borrow_mut().fields = on;
            self.set_xrec_fields(st, xrec);
            return Ok(None);
        }
        if !agcr {
            return Ok(Some(true));
        }
        self.populate_current(st)?;
        if self.still_reads_once_more(st) {
            self.populate_current(st)?;
        }
        self.current_record_trigger(st, before)?;
        Ok(Some(true))
    }

    /// `Next` onto the last row the client holds after a read that stopped after a block past the window: the client reads that
    /// row again and up to 20 rows after it, at every block (corpus PR 2190 Flat40_NextOntoTheLastRowHeld to
    /// Flat99_NextOntoTheLastRowHeld), then moves onto the row as onto any row it holds (corpus PR 2180
    /// Flat60_NextFrom36To45 `walk` `Yes|H14|RH14;RO14;...;RC20;RH14;RH14;CH14;`); without OnAfterGetCurrRecord the row the
    /// cursor stands on is read first, as Last does (FlatNoAgcr60_NextFrom36To45 `walk` `Yes|H14|RC13;RH14;RO14;...;RC20;`).
    /// Nothing in any other state.
    pub(super) fn next_onto_the_last_row_held(&mut self, st: &St) -> Result<(), Signal> {
        if st.borrow().open_read_on != OpenReadOn::OneBlock {
            return Ok(());
        }
        assume(Assumption::ListOpenReadsOnEditableExpression);
        if !self.declares(st, "onaftergetcurrrecord") {
            self.populate_current(st)?;
        }
        let rec = self.page_rec(st);
        let on = rec.borrow().fields.clone();
        let xrec = self.page_xrec_fields(st);
        self.read_on_from_the_last_row_held(st, Some(load_size()))?;
        rec.borrow_mut().fields = on;
        self.set_xrec_fields(st, xrec);
        Ok(())
    }
}

/// An error that ends a read on reaches the test only through the rows read on, a trace or none: it rests on the assumption.
fn noted_if_it_ends_with_an_error(read: Result<(), Signal>) -> Result<(), Signal> {
    read.inspect_err(|_| assume(Assumption::ListOpenReadsOnEditableExpression))
}

/// What the row triggers do to the rows of the source table (`Session::row_triggers`).
#[derive(Clone, Copy, PartialEq, Eq)]
enum RowTriggers {
    Reads,
    WritesOther,
    WritesSource,
    Unmeasured,
}

/// The code `Session::row_code` collects: (object, routine) of each routine.
struct RowCode {
    page_side: Vec<(usize, usize)>,
    subscribers: Vec<(usize, usize)>,
    raises: bool,
}
