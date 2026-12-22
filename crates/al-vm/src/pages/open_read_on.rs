//! The view read of a list whose repeater has a control whose Editable or Enabled property is an expression, or whose StyleExpr
//! names a Text variable: the client reads past its window of 20 rows (corpus PR 2147, testpage/RowEditableAfterGetCurrRecord.al,
//! codeunit 69899 "TP RE Agcr Tests"; corpus PR 2180, testpage/EditableExpressionReadOn.al, codeunit 69853 "TP RN Tests";
//! corpus PR 2190, testpage/EditableExpressionReadOnEdges.al, codeunit 53960 "TP RO Edge Tests"; assumption
//! `list-open-reads-on-editable-expression` until a corpus bump pins them, noted by the steps that use the rows read on and by
//! an open whose extra OnAfterGetRecord runs leave a trace, `read_on_leaves_a_trace`).
//!
//! What BC does, on 27.5, 28.5 and 29.0 alike (`R<code>` is OnAfterGetRecord, `C<code>` OnAfterGetCurrRecord):
//! - a flat list reads the window and the row it opens on, then the last row of the window again and up to 20 rows after it;
//!   with OnAfterGetCurrRecord it then reads the row it opens on twice more and runs that trigger (2147 OpenByTest
//!   `...;RO7;RH1;RO7;RC7;...;RC10;RH1;RH1;CH1;`, 30 rows; Open60Rows `...;RH14;RH1;RH1;CH1;`, the block stops at row 40), without
//!   it the open ends with the rows read on (OpenNoAgcrFlat). A view of exactly one window reads no row past it (2180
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
//! - the refresh after an action of a Worksheet with OnAfterGetCurrRecord reads on as the open does in the three measured
//!   shapes (`read_on_after_the_refresh`; in 2190 `TP RO Row`, Line No. / Code step by 10, so `M10` is row 1 and `M20` is row 2):
//!   from row 1 of 60 rows after inserting 1 row (Actions60_InsertBefore, Actions60_InsertAmong, Actions60_InsertAfter, with
//!   and without CurrPage.Update) and holds the row the action inserted; from row 2 of 30 rows leaving 30 rows
//!   (Actions30_FlipEdit); and a 30-row tree from row 1 leaving 30 rows after its OnAfterGetCurrRecord (TreeAction30_FlipEdit).
//!   Every other refresh keeps main's rows (`leave_the_rows_read_on_to_main`).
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
//! OnOpenPage, OnAfterGetCurrRecord,
//! InsertAllowed, a page extension's OnAfterGetRecord and an OnAfterGetRecordEvent subscriber (2190 ExtLog30, Sub30), and
//! Page.Run without a record in a PageHandler (Flat30_PageHandlerRun). Page.Run with a record, a Page variable after
//! SetRecord and an OnOpenPage that moves Rec read differently (2190 Flat30_TrapRecordMiddle) and keep main's read, and so
//! does TestPage.Filter.SetFilter on a page they opened. Every other view, a page with OnFindRecord or OnNextRecord, a part, a
//! modal or lookup page, and an open after other calls keep main's read. So do the shapes no measured page has
//! (`page_facts_as_measured`, `row_triggers_may_touch_rec`): Editable, DelayedInsert or AutoSplitKey on the page, an Editable
//! repeater, a FlowField in it, a control of a page extension on a tree, and a row trigger, a procedure it calls or a
//! subscriber that moves or changes Rec. Entry points: `open_reads_on_flat` (by `populate_window_in_view`), `open_reads_on_tree` (by
//! `page_first_row_from`), `last_after_one_block_read_on` and `next_onto_the_last_row_held` (by `move_in_client_rows`),
//! `read_on_after_the_refresh` (by `read_list_again_from_row_in_view`) and `tree_reads_on_after_the_refresh` (by `run_refresh`).

use super::page_run_close::PageRunCall;
use super::pinned_shape::TestCall;
use super::state::OpenReadOn;
use super::*;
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
            || self.row_triggers_may_touch_rec(st)
        {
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
        Ok(view && expression)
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

    /// Whether the code that runs for every row read on may move or change Rec or mutate the database: OnAfterGetRecord and
    /// OnAfterGetCurrRecord of the page and of its page extensions, the procedures of the page and its extensions they call, and
    /// the OnAfterGetRecordEvent and OnAfterGetCurrRecordEvent subscribers. The read on steps from the row such a trigger
    /// leaves (`read_on_from_the_last_row_held`); the measured triggers only read fields of Rec (corpus PR 2190 ExtLog30, Sub30
    /// `open`), so a trigger that calls a method of Rec, writes it, hands it on by `var`, runs ClearAll or raises an event of
    /// its own someone subscribes to keeps main's read, and so does any Commit, ClearAll, interface call, .NET call, unknown callee
    /// or database write that may change the source table (not `writes_another_table`) reachable from those row triggers.
    fn row_triggers_may_touch_rec(&self, st: &St) -> bool {
        let code = self.row_code(st, &["onaftergetrecord", "onaftergetcurrrecord"]);
        let engine = self.engine();
        let base_rec = engine.program.objects[st.borrow().object as usize].rec_slot;
        code.raises
            || code.page_side.iter().any(|&(o, r)| {
                let own_rec = engine.program.objects[o].rec_slot;
                let is_rec = |p: &ir::Place| match p {
                    ir::Place::Global(g) => Some(*g) == own_rec,
                    ir::Place::BaseGlobal(g) => Some(*g) == base_rec,
                    _ => false,
                };
                touches_rec(engine.program.objects[o].routines[r].body.stmts(), &is_rec)
            })
            || code.subscribers.iter().any(|&(o, r)| {
                let routine = &engine.program.objects[o].routines[r];
                let params = routine.params;
                touches_rec(
                    routine.body.stmts(),
                    &|p| matches!(p, ir::Place::Local(n) if *n < params),
                )
            })
            || Self::reachable_mutates(&engine, &code, self.page_rec(st).borrow().table)
    }

    /// Whether any routine reachable from `code` across all objects may change the rows of `source` (a database write that is
    /// not `writes_another_table`), or executes Commit, ClearAll, an interface call, a .NET call, a subscribed event or a
    /// missing routine body.
    fn reachable_mutates(engine: &crate::Engine, code: &RowCode, source: u32) -> bool {
        let mut seen = std::collections::HashSet::new();
        let mut todo: Vec<(usize, usize)> = code.page_side.iter().chain(&code.subscribers).copied().collect();
        let mut mutates = false;
        while let Some((o, r)) = todo.pop() {
            if !seen.insert((o, r)) {
                continue;
            }
            let Some(routine) = engine.program.objects.get(o).and_then(|obj| obj.routines.get(r)) else {
                return true;
            };
            al_ir::types::for_each_expr_post(routine.body.stmts(), &mut |e| match e {
                ir::Expr::InterfaceCall { .. } | ir::Expr::DotNet { .. } => mutates = true,
                ir::Expr::Builtin { id, receiver, args, .. } if is_db_write_or_commit_or_clearall(*id) => {
                    mutates |= !writes_another_table(engine, (o, routine), receiver.as_deref(), args, source)
                }
                ir::Expr::Call {
                    object: callee,
                    routine: cr,
                    ..
                } => {
                    if let Some(p) = engine.events.publishers.get(&(*callee, *cr)) {
                        mutates |= engine
                            .events
                            .subscribers
                            .get(&(p.object, p.event.clone()))
                            .is_some_and(|s| !s.is_empty());
                    } else {
                        todo.push((*callee, *cr));
                    }
                }
                _ => {}
            });
            if mutates {
                return true;
            }
        }
        false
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
        if st.borrow().window.len() != Self::WINDOW
            || self.tree_indentation(st).is_some()
            || !self.opens_reading_on(st)?
        {
            return Ok(());
        }
        // A view of exactly one window reads as on main; only the steps that rely on the end it knows rest on the assumption
        // (`note_read_on_used`).
        if self.view_ends_with_the_window(st)? {
            return Ok(());
        }
        self.note_the_reads_of_the_open(st);
        let rec = self.page_rec(st);
        let opened_on = rec.borrow().fields.clone();
        let xrec = self.page_xrec_fields(st);
        let (_, ended) = self.read_on_from_the_last_row_held(st, Some(Self::WINDOW))?;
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
        if held != Self::WINDOW
            || st.borrow().window_eof
            || self.tree_indentation(st).is_none()
            || !self.tree_expand_all_with_row_triggers(st)
            || !self.opens_reading_on(st)?
        {
            return Ok(());
        }
        self.tree_reads_on(st)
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
        if view.len() == Self::WINDOW {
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
        for key in view.iter().take(Self::WINDOW) {
            if let Some(i) = read.iter().position(|w| Self::same_key(&w.key, key)) {
                window.push(read.remove(i));
            }
        }
        if window.len() != Self::WINDOW {
            return unsupported(
                "the open of a tree whose repeater has a control with an Editable expression, with rows its open did not read in order (not pinned)",
            );
        }
        st.borrow_mut().window = window.into();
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
        let measured = plain && forward.len() == Self::WINDOW && if tree { back.is_empty() } else { back.len() <= 1 };
        if !measured {
            self.leave_the_rows_read_on_to_main(st)?;
            return Ok(false);
        }
        assume(Assumption::ListOpenReadsOnEditableExpression);
        if tree {
            // The tree's cut splits these rows (`read_tree_rows_whole`); it reads on after its OnAfterGetCurrRecord.
            let mut s = st.borrow_mut();
            s.window = forward.to_vec().into();
            s.window_from_start = true;
            s.window_eof = false;
            s.window_whole = false;
            s.open_read_on = OpenReadOn::TreeAfterTheRefresh;
            return Ok(true);
        }
        {
            let mut s = st.borrow_mut();
            s.window = back.iter().rev().chain(forward).cloned().collect::<Vec<_>>().into();
            s.window_from_start = true;
            s.window_eof = false;
            s.window_whole = false;
            s.open_read_on = OpenReadOn::OneBlock;
        }
        let rec = self.page_rec(st);
        let on = rec.borrow().fields.clone();
        let xrec = self.page_xrec_fields(st);
        self.read_on_from_the_last_row_held(st, Some(Self::WINDOW))?;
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
    /// with OnAfterGetCurrRecord, without OnFindRecord and OnNextRecord, not a part, whose view the action left as it was, on
    /// row 1 (Code '10', `M10`) of 60 rows after inserting 1 row (corpus PR 2190 Actions60_InsertBefore, Actions60_InsertAmong,
    /// Actions60_InsertAfter), on row 2 (Code '20', `M20`) of 30 rows leaving 30 rows (Actions30_FlipEdit), and a 30-row tree with
    /// TreeInitialState ExpandAll on row 1 (Code '10', `M10`) leaving 30 rows (TreeAction30_FlipEdit).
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
            s.window_from_start
                && if tree {
                    s.open_read_on == OpenReadOn::ToTheEnd
                        && s.window.len() + s.tree_hidden.len() == 30
                        && pos == Some(0)
                        // The rows held, the ones the cut hides too, are the count before the action: `before` counts the cut view.
                        && rows_after == 30
                } else {
                    match pos {
                        Some(0) => s.open_read_on == OpenReadOn::OneBlock && before == Some(60) && rows_after == 61,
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
        let measured = on_a_measured_row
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
        if flat
            && s.window_from_start
            && s.open_read_on == OpenReadOn::ToTheEnd
            && s.window_whole
            && s.window.len() < 2 * Self::WINDOW
            && at.is_some_and(|i| i >= Self::WINDOW)
        {
            s.forget_window_reads();
            return Ok(());
        }
        if !s.window_from_start || !at.is_some_and(|i| i < Self::WINDOW) {
            return unsupported(
                "the refresh of a list whose open read on past its window, standing past its first window, in a shape not measured",
            );
        }
        let mut w = s.window.take();
        w.truncate(Self::WINDOW);
        s.window = w.into();
        s.window_eof = false;
        s.window_whole = false;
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
        s.open_read_on == OpenReadOn::ToTheEnd && s.window_eof && s.window.len() > Self::WINDOW
    }

    /// The client holds the whole view from the row it opened on: no later move reads past the rows held.
    fn knows_the_end_of_the_view(st: &St) {
        let mut s = st.borrow_mut();
        s.window_eof = true;
        s.window_whole = true;
        s.open_read_on = OpenReadOn::ToTheEnd;
    }

    /// Whether `Last` reads past the rows the client holds (`last_past_the_window`): on a full window, but not on the rows of a
    /// list whose open read its whole view.
    pub(super) fn last_reads_past_the_rows_held(&self, st: &St, whole_find_view: bool) -> bool {
        let s = st.borrow();
        s.open_read_on != OpenReadOn::ToTheEnd && s.window.len() == Self::WINDOW && !whole_find_view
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
        self.read_on_from_the_last_row_held(st, Some(Self::WINDOW))?;
        rec.borrow_mut().fields = on;
        self.set_xrec_fields(st, xrec);
        Ok(())
    }
}

/// Whether `body` may move or change the record `is_rec` names: it calls a method of it, assigns it or a field of it, loops over
/// it, hands it or a field of it on by `var`, or runs ClearAll.
fn touches_rec(body: &[ir::Stmt], is_rec: &dyn Fn(&ir::Place) -> bool) -> bool {
    let rooted = |p: &ir::Place| is_rec(root(p));
    if !crate::effects::stmts_keep_local(body, &rooted) || crate::effects::call_may_write_global(body, &rooted) {
        return true;
    }
    let mut on_rec = false;
    al_ir::types::for_each_expr_post(body, &mut |e| {
        if let ir::Expr::Builtin { receiver: Some(r), .. } = e {
            on_rec |= matches!(&**r, ir::Arg::Ref(p) | ir::Arg::Value(ir::Expr::Load(p)) if is_rec(p));
        }
    });
    on_rec
}

/// The variable place `p` is part of: the record of a field, the array of an element.
fn root(p: &ir::Place) -> &ir::Place {
    match p {
        ir::Place::Field(inner, _) | ir::Place::Index(inner, _) | ir::Place::RecGlobal(inner, _, _) => root(inner),
        _ => p,
    }
}

/// Whether a write called on `receiver` changes rows of a table other than `source` only: a record variable of the routine or
/// its object of another table, without arguments (no RunTrigger) and no subscriber on that table's events. The rows the read on
/// reads are then as the measured cells read them (corpus PR 2147 AgcrFlatStored_WalkLog_TriggersOfLandedRow, whose triggers log
/// through codeunit "SH Trace", which can insert into its own table).
fn writes_another_table(
    engine: &crate::Engine,
    (object, routine): (usize, &ir::Routine),
    receiver: Option<&ir::Arg>,
    args: &[ir::Arg],
    source: u32,
) -> bool {
    let place = match receiver {
        Some(ir::Arg::Ref(p) | ir::Arg::Value(ir::Expr::Load(p))) => p,
        _ => return false,
    };
    let slot = match place {
        ir::Place::Local(n) => routine.locals.get(*n),
        ir::Place::Global(g) => engine.program.objects[object].globals.get(*g),
        _ => None,
    };
    let Some(al_builtins::value::RtType::Record(table, _)) = slot.map(|s| &s.ty) else {
        return false;
    };
    args.is_empty() && *table != source && !engine.events.subscribers.keys().any(|(o, _)| *o == *table as usize)
}

/// Whether `id` is a database write, Commit or ClearAll.
fn is_db_write_or_commit_or_clearall(id: al_builtins::builtin_id::BuiltinId) -> bool {
    matches!(
        id.name(),
        "Database.Commit#1"
            | "System.ClearAll#1"
            | "Record.Insert#1"
            | "Record.Insert#2"
            | "Record.Insert#3"
            | "Record.Modify#1"
            | "Record.Delete#1"
            | "Record.Rename#1"
            | "Record.ModifyAll#1"
            | "Record.DeleteAll#1"
            | "RecordRef.Insert#1"
            | "RecordRef.Insert#2"
            | "RecordRef.Insert#3"
            | "RecordRef.Modify#1"
            | "RecordRef.Delete#1"
            | "RecordRef.Rename#1"
            | "RecordRef.DeleteAll#1"
    )
}

/// The code `Session::row_code` collects: (object, routine) of each routine.
struct RowCode {
    page_side: Vec<(usize, usize)>,
    subscribers: Vec<(usize, usize)>,
    raises: bool,
}
