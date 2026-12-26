//! A tree repeater whose IndentationColumn is a page variable that OnAfterGetRecord sets (the Order Planning shape). The tree opens
//! collapsed: it reads every row of its view once (each row's level is the variable's value after OnAfterGetRecord ran for it), then
//! shows the rows without a parent, and Expand, Next and the other moves work on those levels as on a tree over an Integer field
//! (corpus:"LT Y72 Tree Default State" header: `agr 10 .. agr 60;agr 10;agr 10;agcr 10`, the walk 10, 40, 60, Expand
//! on 10 adds 20 and 30). The levels are those of the rows the open read; a row it did not read is refused. A view longer than
//! the window is read to its end on the shapes `var_tree_reads_on` states.

use super::super::WindowRow;
use super::super::pinned_shape::{PinnedCode, PinnedEnd, Reads, TestCall};
use super::*;
use al_builtins::assumptions::{Assumption, assume};
use al_builtins::page_op::PageMethod;

const LONG_VIEW: &str = "a tree over a page variable whose view is longer than the rows its open reads (not pinned)";

/// What a page lets through once it read a long tree: the calls the cells of its shape make after the open.
const PINNED_END: PinnedEnd = PinnedEnd {
    reads: Reads::Any,
    close: true,
    one_action: false,
    calls: &[TestCall::Page(PageMethod::First), TestCall::Page(PageMethod::Next)],
    ..PinnedEnd::after_ok(
        "a call on a tree over a page variable that read a long view, which no cell of the shape makes (not pinned)",
    )
};
/// The shape whose StyleExpr column makes BC read on (`var_tree_is_styled`): its cells also walk every row.
const STYLED_END: PinnedEnd = PinnedEnd {
    part_reads: true,
    calls: &[
        TestCall::Page(PageMethod::Filter),
        TestCall::Other(PageMethod::SetFilter),
        TestCall::Page(PageMethod::GoToRecord),
        TestCall::Page(PageMethod::Expand),
        TestCall::Page(PageMethod::First),
        TestCall::Page(PageMethod::Next),
    ],
    ..PINNED_END
};

/// The calls a test may have made, from the open on, when a read of a long view goes on to its end.
const READS_ON_CALLS: [TestCall; 5] = [
    TestCall::Page(PageMethod::OpenView),
    TestCall::Page(PageMethod::Filter),
    TestCall::Other(PageMethod::SetFilter),
    TestCall::Page(PageMethod::GoToRecord),
    TestCall::Read,
];

/// Which measured shape reads a long view to its end.
#[derive(Clone, Copy, PartialEq)]
enum LongShape {
    Pinned,
    Linked,
    Styled,
}

const ASSUMED_END: PinnedEnd = PinnedEnd {
    part_reads: true,
    calls: &[
        TestCall::Page(PageMethod::Filter),
        TestCall::Other(PageMethod::SetFilter),
        TestCall::Page(PageMethod::GoToRecord),
        TestCall::Page(PageMethod::Expand),
    ],
    ..PINNED_END
};

/// Whether the rows' levels are the measured ones: every fifth row from the first at level 0, the four after it at level 1.
fn measured_levels(levels: impl Iterator<Item = Option<i32>>) -> bool {
    levels.enumerate().all(|(i, l)| l == Some(i32::from(i % 5 != 0)))
}

impl Session {
    /// The slot of the page variable a tree repeater indents by, when its IndentationColumn names an Integer variable of the page and
    /// the page declares OnAfterGetRecord (which sets it).
    pub(in crate::pages) fn tree_var_slot(&self, st: &St) -> Option<usize> {
        let name = self.tree_indentation(st)?;
        if !self.has_source(st) || !self.declares(st, "onaftergetrecord") {
            return None;
        }
        let engine = self.engine();
        let object = st.borrow().object as usize;
        let globals = &engine.program.objects[object].globals;
        globals
            .iter()
            .position(|g| g.name.eq_ignore_ascii_case(name.trim().trim_matches('"')) && matches!(g.ty, RtType::Integer))
    }

    /// After OnAfterGetRecord of the row Rec holds: notes the row's level when the page is a tree over a page variable.
    pub(in crate::pages) fn note_tree_level(&mut self, st: &St) -> Result<(), Signal> {
        let Some(slot) = self.tree_var_slot(st) else {
            return Ok(());
        };
        let Some(inst) = st.borrow().instance.clone() else {
            return Ok(());
        };
        let Value::Integer(level) = inst.borrow().globals[slot] else {
            return Ok(());
        };
        let key = self.row_key(&self.page_rec(st))?;
        let mut s = st.borrow_mut();
        s.tree_levels.insert(key, level);
        Ok(())
    }

    /// The rows a tree over a page variable reads past its window when it opens or a test filter reads its view again (the
    /// last row of the window, then every row after it), when the page is one of the three measured shapes, else `None`. All:
    /// PageType List, a stored table without code, in its primary key, ascending, no marks, not a part, `TestPage.OpenView`.
    /// The pinned and the assumed shape also need the levels 0,1,1,1,1 repeated in the first window (with every row at
    /// level 0 BC reads no further on the pinned one, corpus:"PG6 TR Tree Open Rows"/Stored_45RowsLevelZero_OpenViewWalkClose,
    /// which stays refused). The StyleExpr shape has no level test: BC reads on with its first window all at level 0
    /// (corpus PR 2627 LongOpenTreePageFacts.al CellA_1_Open).
    /// - pinned: no TreeInitialState, Editable = false, no part, no filter, the triggers OnOpenPage, OnAfterGetRecord and
    ///   OnClosePage (corpus:"PG6 TR Tree Open Rows"/Stored_25RowsMixed_OpenViewWalkClose `open agr(1-20) agr(1) agr(20-25)`,
    ///   Stored_45RowsMixed_OpenViewWalkClose `agr(20-45)`);
    /// - assumed (`tree-page-variable-long-view`): TreeInitialState = CollapseAll, OnAfterGetRecord alone, a part with a
    ///   SubPageLink, filters of the test on primary key fields (corpus PR 2627, 49 to 200 rows);
    /// - StyleExpr (same assumption): `var_tree_is_styled`.
    ///
    /// The number of rows is no part of either shape: the same one read on at 25, 45, 49, 50, 51, 60, 70 and 200 rows.
    fn var_tree_reads_on(&mut self, st: &St) -> Result<Option<(usize, LongShape)>, Signal> {
        const PINNED: PinnedCode = PinnedCode {
            triggers: &["onopenpage", "onaftergetrecord", "onclosepage"],
            control_triggers: &[],
            properties: &["editable"],
            action_props: None,
            part_props: None,
            table_triggers: &[],
            action_groups: false,
        };
        const ASSUMED: PinnedCode = PinnedCode {
            triggers: &["onaftergetrecord"],
            properties: &[],
            part_props: Some(&["applicationarea", "subpagelink"]),
            ..PINNED
        };
        // A tree over a field of Rec reaches this read too (its cut is on Rec at the open): no cell reads one on.
        if self.tree_var_slot(st).is_none() {
            return Ok(None);
        }
        let rec = self.page_rec(st);
        let object = st.borrow().object as usize;
        let opened = {
            let s = st.borrow();
            s.opened_by_test
                && s.mode == PageMode::View
                && !s.modal
                && !s.lookup
                && s.host.is_none()
                && s.expanded.is_empty()
                && !s.draft
                && !s.dirty
        };
        if !(opened
            && self.is_list_page(st)
            && !rec.borrow().temporary
            && Self::long_tree_calls_only(st, &READS_ON_CALLS))
        {
            return Ok(None);
        }
        let plain_view = {
            let r = rec.borrow();
            r.key == 0 && r.adhoc.is_none() && r.ascending && r.field_descending == 0 && !r.marked_only
        };
        let state = self.tree_initial_state(st);
        let pinned = state.is_none()
            && self.rec_view_is(st, 0)
            && super::flag_denied(&self.engine(), object, "Editable")?
            && self.page_code_is(st, &PINNED)?;
        let assumed = !pinned
            && state.as_deref().is_some_and(|s| s.eq_ignore_ascii_case("collapseall"))
            && plain_view
            && self.has_one_part(st, true)
            && self.filters_on_primary_key(&rec)?
            && self.page_code_is(st, &ASSUMED)?;
        let styled = !pinned
            && state.as_deref().is_some_and(|s| s.eq_ignore_ascii_case("collapseall"))
            && plain_view
            && self.filters_on_primary_key(&rec)?
            && self.var_tree_is_styled(st)?;
        let first_window = {
            let s = st.borrow();
            measured_levels(s.window.iter().map(|w| s.tree_levels.get(&w.key).copied()))
        };
        let shape = if styled {
            LongShape::Styled
        } else if pinned && first_window {
            LongShape::Pinned
        } else if assumed && first_window && !self.has_control_property(st, "styleexpr") {
            LongShape::Linked
        } else {
            return Ok(None);
        };
        if !self.window_is_start_of_unread_view(st)? {
            return Ok(None);
        }
        let held = st.borrow().window.len();
        Ok(Some((self.view_row_count(st)? as usize - held, shape)))
    }

    /// A tree page on which a column's StyleExpr makes BC read the whole view (corpus PR 2627 LongOpenTreePageFacts.al
    /// CellE2_1_Open, CellE2_2_FilterEnum, CellA_, CellB_): the triggers OnAfterGetRecord and OnAfterGetCurrRecord, one
    /// part without SubPageLink, and a StyleExpr that names a page variable. Free beside them (CellE1_, CellE3_, CellE4_):
    /// Editable, InsertAllowed, ModifyAllowed, DeleteAllowed not true, a SourceTableView that only sorts, AccessByPermission
    /// and more columns. Without the StyleExpr BC stops after the first rows (CellD1_) and without OnAfterGetCurrRecord a
    /// StyleExpr has no cell.
    fn var_tree_is_styled(&mut self, st: &St) -> Result<bool, Signal> {
        const CODE: PinnedCode = PinnedCode {
            triggers: &["onaftergetrecord", "onaftergetcurrrecord"],
            control_triggers: &[],
            properties: &[
                "editable",
                "insertallowed",
                "modifyallowed",
                "deleteallowed",
                "sourcetableview",
            ],
            action_props: None,
            part_props: Some(&["applicationarea"]),
            table_triggers: &[],
            action_groups: false,
        };
        let engine = self.engine();
        let object = st.borrow().object as usize;
        let only_sorts = engine.program.objects[object].properties.iter().all(|(k, v)| {
            let v = v.to_ascii_lowercase();
            !k.eq_ignore_ascii_case("sourcetableview")
                || (v.trim_start().starts_with("sorting") && !v.contains("where"))
        });
        let controls = &page_of(&engine, st).controls;
        let in_repeater = |c: &ir::Control| {
            std::iter::successors(c.parent, |p| controls[*p].parent)
                .any(|p| controls[p].kind == ir::ControlKind::Repeater)
        };
        let text_variable = |name: &str| {
            let name = name.trim().trim_matches('"');
            engine.program.objects[object]
                .globals
                .iter()
                .any(|g| g.name.eq_ignore_ascii_case(name) && matches!(g.ty, RtType::Text(_)))
        };
        // Every StyleExpr of the page as the cells have it: a column of the repeater, a Text variable.
        let mut styled = controls.iter().filter(|c| c.prop("styleexpr").is_some()).peekable();
        let styled_by_variable = styled.peek().is_some()
            && styled.all(|c| {
                in_repeater(c) && matches!(c.prop("styleexpr"), Some(ir::PropVal::Lit(name)) if text_variable(name))
            });
        Ok(only_sorts
            && styled_by_variable
            && !["Editable", "InsertAllowed", "ModifyAllowed", "DeleteAllowed"]
                .iter()
                .any(|p| self.page_property_true(st, p))
            && self.has_one_part(st, false)
            // The source table's own code is not read: opening and filtering the tree run none of it.
            && self.page_own_code_is(st, &CODE))
    }

    fn has_control_property(&self, st: &St, name: &str) -> bool {
        page_of(&self.engine(), st)
            .controls
            .iter()
            .any(|c| c.prop(name).is_some())
    }

    /// Whether every call the test made since the open is one of `calls` on the page, or a value read of a part.
    fn long_tree_calls_only(st: &St, calls: &[TestCall]) -> bool {
        let s = st.borrow();
        !s.tree_call_set.written_between()
            && s.tree_call_set.all(|part, c| match part {
                None => calls.contains(&c),
                Some(_) => c == TestCall::Read,
            })
    }

    fn has_one_part(&self, st: &St, linked: bool) -> bool {
        let engine = self.engine();
        let mut parts = page_of(&engine, st)
            .controls
            .iter()
            .filter(|c| c.kind == ir::ControlKind::Part);
        matches!((parts.next(), parts.next()), (Some(p), None) if p.prop("subpagelink").is_some() == linked)
    }

    /// `Expand(false)` on a page that read a long tree: no cell collapses one.
    pub(in crate::pages) fn var_tree_refuse_collapse(st: &St) -> Result<(), Signal> {
        if Self::read_assumed_long_tree(st) {
            return unsupported("Expand(false) on a tree over a page variable that read a long view (not pinned)");
        }
        Ok(())
    }

    /// Whether every filter on Rec is on a field of its primary key.
    fn filters_on_primary_key(&self, rec: &Rec) -> Result<bool, Signal> {
        let table = self.table(rec)?;
        Ok(rec.borrow().filters.iter().all(|f| table.keys[0].contains(&f.field)))
    }

    /// Reads a long view of a tree over a page variable to its end where the shape is measured (`tree_open_reads_on`), and
    /// from then on lets through only the calls the shape's cells make.
    pub(in crate::pages) fn read_long_var_tree(&mut self, st: &St) -> Result<(), Signal> {
        let Some((rows, shape)) = self.var_tree_reads_on(st)? else {
            return Ok(());
        };
        // A StyleExpr page reads on only after OnAfterGetCurrRecord (`var_tree_read_after_current`).
        if shape == LongShape::Styled {
            st.borrow_mut().tree_read_pending = true;
            return Ok(());
        }
        if shape != LongShape::Pinned {
            assume(Assumption::TreePageVariableLongView);
        }
        self.read_long_tree_to_end(st, rows)?;
        let rec = self.page_rec(st);
        let levels = self.tree_rows_of(st, &rec, None)?;
        if shape != LongShape::Styled && !measured_levels(levels.iter().map(|(_, l)| Some(*l))) {
            return unsupported(LONG_VIEW);
        }
        st.borrow_mut().pinned_end = Some(match shape {
            LongShape::Pinned => PINNED_END,
            LongShape::Linked => ASSUMED_END,
            LongShape::Styled => STYLED_END,
        });
        Ok(())
    }

    /// Whether `st` read a long tree of the assumed shape.
    fn read_assumed_long_tree(st: &St) -> bool {
        matches!(st.borrow().pinned_end, Some(e) if e == ASSUMED_END || e == STYLED_END)
    }

    /// A test filter on a page that read a long tree, after a call or a write that no cell's filter follows (a walk, an
    /// Expand, a write to a table): where the new view is longer than a window, how far BC reads it is not measured. The
    /// probe is corpus PR 2888 (pages/long-list-open/LongOpenTreeReviewCells.al), open.
    pub(in crate::pages) fn var_tree_refuse_unmeasured_filter(&mut self, st: &St) -> Result<(), Signal> {
        if !Self::read_assumed_long_tree(st)
            || st.borrow().expanded.is_empty() && Self::long_tree_calls_only(st, &READS_ON_CALLS)
        {
            return Ok(());
        }
        let all = Rc::new(RefCell::new(self.page_rec(st).borrow().clone()));
        all.borrow_mut().filters.retain(|f| f.group != TREE_GROUP);
        if self.view_rows(&all, load_size() + 1)?.len() > load_size() {
            return unsupported(LONG_VIEW);
        }
        Ok(())
    }

    /// The key of the row a page that read a long tree stands on, taken before a test filter reads its view again; `None` on
    /// every other page.
    pub(in crate::pages) fn var_tree_stood_on(&self, st: &St) -> Result<Option<Vec<Value>>, Signal> {
        if !Self::read_assumed_long_tree(st) {
            return Ok(None);
        }
        let stored = self.page_xrec_fields(st);
        Ok(Some(self.table(&self.page_rec(st))?.primary_key(&stored)))
    }

    /// A test filter left fewer rows than a window of a long tree: the rows are read once, the first not again, where the new
    /// view does not hold the row the page stood on (corpus PR 2627 TwoGroups_FilterShorterThenLonger_Reads
    /// `H[10: 1001..1010]`). A view that keeps it is not measured.
    /// Answers whether the first row is not read again: so on the linked-part shape; the StyleExpr page reads it as any
    /// filtered list does (CellA_3_FilterCode `r73..74,r73,r73,c73,p73`).
    pub(in crate::pages) fn var_tree_short_view(
        st: &St,
        stood_on: &[Value],
        new: &[WindowRow],
    ) -> Result<bool, Signal> {
        if new.iter().any(|w| Self::same_key(stood_on, &w.key)) {
            return unsupported(
                "a tree over a page variable: a filter after a long view that leaves fewer rows than a window and keeps the row the page stood on (not pinned)",
            );
        }
        assume(Assumption::TreePageVariableLongView);
        Ok(st.borrow().pinned_end != Some(STYLED_END))
    }

    /// A GoToKey or GoToRecord that found no row, on a long tree of the StyleExpr shape: no cell has one (the probe is
    /// corpus PR 2888, pages/long-list-open/LongOpenTreeReviewCells.al Facts_GoToHiddenRow, open). `answer` is what the
    /// search came to.
    pub(in crate::pages) fn var_tree_refuse_styled_miss(
        &self,
        st: &St,
        answer: Result<Value, Signal>,
    ) -> Result<Value, Signal> {
        let missed = match &answer {
            Ok(v) => matches!(v, Value::Boolean(false)),
            Err(Signal::Error(e)) => e.code == "TestRowNotFound",
            Err(_) => false,
        };
        if missed && st.borrow().pinned_end == Some(STYLED_END) {
            return unsupported(
                "a GoToRecord that finds no row on a tree over a page variable with a StyleExpr column (not pinned)",
            );
        }
        answer
    }

    /// A GoToRecord that finds no row on a long tree leaves the page on its row and the parts on the last row the walk passed,
    /// which is the last row shown (corpus PR 2627 Rows51_Rows `hidden=No/46/N51`, Rows53_Rows, Rows61_Rows).
    pub(in crate::pages) fn var_tree_parts_after_miss(&mut self, st: &St) -> Result<(), Signal> {
        if !Self::read_assumed_long_tree(st) {
            return Ok(());
        }
        assume(Assumption::TreePageVariableLongView);
        self.sync_parts(st)
    }

    /// The close of a page that read a long tree of the pinned shape reads the row it stands on once, before OnClosePage
    /// (corpus:"PG6 TR Tree Open Rows"/Stored_45RowsMixed_OpenViewClose `closed` `[agr(1) close]`,
    /// Stored_45RowsMixed_OpenViewWalkClose `[agr(41) close]`).
    fn var_tree_read_at_close(&mut self, st: &St) -> Result<(), Signal> {
        if st.borrow().pinned_end != Some(PINNED_END) {
            return Ok(());
        }
        self.populate_current(st)
    }

    /// The reads of the client's rows a close makes before any code it runs: the rows held above the cursor
    /// (`held_above.rs`), and the row of a long tree.
    pub(in crate::pages) fn reads_before_close_code(
        &mut self,
        st: &St,
        action: &str,
        by_test: bool,
    ) -> Result<(), Signal> {
        self.rows_held_above_read_at_close(st, action, by_test)?;
        self.var_tree_read_at_close(st)
    }

    /// The level of each row of Rec's view, the tree's own cut left out, in the page's order: from the Integer field at `level`, or
    /// from the levels the open read (`tree_levels`) for a tree over a page variable.
    pub(super) fn tree_rows_of(
        &mut self,
        st: &St,
        rec: &Rec,
        level: Option<usize>,
    ) -> Result<Vec<(Vec<Value>, i32)>, Signal> {
        if let Some(level) = level {
            return self.tree_rows(rec, level);
        }
        let all = Rc::new(RefCell::new(rec.borrow().clone()));
        all.borrow_mut().filters.retain(|f| f.group != TREE_GROUP);
        let mut rows = Vec::new();
        let table = self.table(&all)?;
        for fields in self.view_rows(&all, usize::MAX)? {
            let key = table.primary_key(&fields);
            let known = st.borrow().tree_levels.get(&key).copied();
            let Some(lvl) = known else {
                return unsupported(
                    "a tree over a page variable with a row its open did not read (which level the row has is not pinned)",
                );
            };
            rows.push((key, lvl));
        }
        Ok(rows)
    }

    /// The cut of a tree to the rows it shows (`shown`, of the view's `rows`): a filter on the first primary key field whose
    /// values tell them from the hidden ones. Where no single field does, the filter on the first field only narrows the
    /// read and the record holds the shown keys themselves (`records/tree_rows.rs`).
    pub(super) fn tree_key_cut(
        &self,
        rec: &Rec,
        rows: &[(Vec<Value>, i32)],
        shown: &[Vec<Value>],
    ) -> Result<al_builtins::filter::FieldFilter, Signal> {
        let table = self.table(rec)?;
        let pk = &table.keys[0];
        let is_shown = |k: &Vec<Value>| shown.iter().any(|s| Self::same_key(s, k));
        let tells = |i: usize| {
            rows.iter().all(|(k, _)| {
                let hit = shown
                    .iter()
                    .any(|s| Self::same_values(std::slice::from_ref(&s[i]), std::slice::from_ref(&k[i])));
                hit == is_shown(k)
            })
        };
        let field = (0..pk.len()).find(|i| tells(*i));
        if field.is_none() {
            assume(Assumption::TreePageRowsCutByKeys);
        }
        rec.borrow_mut().tree_rows = field.is_none().then(|| std::rc::Rc::new(shown.to_vec()));
        let i = field.unwrap_or(0);
        Ok(al_builtins::filter::FieldFilter {
            equal_ends: None,
            lang: al_builtins::filter::filter_language(),
            field: pk[i],
            expr: al_builtins::filter::FilterExpr::Or(
                shown
                    .iter()
                    .map(|k| al_builtins::filter::FilterExpr::Eq(k[i].clone()))
                    .collect(),
            ),
            group: TREE_GROUP,
        })
    }

    /// After the open of a tree over a page variable read its view: the levels are known now, so the tree cuts its rows to those
    /// without a parent and the client's rows split into the ones it shows and the ones it holds hidden (`split_tree_window`).
    /// Only a view the client read whole is pinned.
    pub(in crate::pages) fn var_tree_cut_after_read(&mut self, st: &St) -> Result<(), Signal> {
        if self.tree_var_slot(st).is_none() {
            return Ok(());
        }
        let rec = self.page_rec(st);
        if rec.borrow().filters.iter().any(|f| f.group == TREE_GROUP) {
            return Ok(());
        }
        let long = |st: &St| !st.borrow().window.eof && st.borrow().window.holds_a_load();
        if long(st) {
            self.tree_open_reads_on(st)?;
            if st.borrow().tree_read_pending {
                return Ok(());
            }
        }
        if long(st) {
            return unsupported(LONG_VIEW);
        }
        let rows = self.tree_rows_of(st, &rec, None)?;
        if rows.is_empty() {
            return Ok(());
        }
        let expanded = st.borrow().expanded.clone();
        let shown = Self::tree_visible(&rows, &expanded);
        if !rows.is_empty() {
            let cut = self.tree_key_cut(&rec, &rows, &shown)?;
            rec.borrow_mut().filters.push(cut);
        }
        st.borrow_mut().tree_shown = shown;
        self.split_tree_window(st, None);
        Ok(())
    }

    /// The read past the window that `var_tree_cut_after_read` left for after OnAfterGetCurrRecord and what it runs
    /// (corpus PR 2627 CellA_1_Open `r1..20,r1,r1,c1,p1,r20..103`), with the tree's cut after it.
    pub(in crate::pages) fn var_tree_read_after_current(&mut self, st: &St) -> Result<(), Signal> {
        if !std::mem::take(&mut st.borrow_mut().tree_read_pending) {
            return Ok(());
        }
        // A filter left a cut on Rec, which the read leaves out as at the open.
        let read = |this: &mut Self| {
            let Some((rows, _)) = this.var_tree_reads_on(st)? else {
                return unsupported(LONG_VIEW);
            };
            assume(Assumption::TreePageVariableLongView);
            this.read_long_tree_to_end(st, rows)?;
            st.borrow_mut().pinned_end = Some(STYLED_END);
            Ok(())
        };
        // The page stands on its row still: xRec stays that row, not the last one the read gave.
        let xrec = self.page_xrec_fields(st);
        if !self.read_tree_rows_whole(st, read)? {
            read(self)?;
        }
        self.set_xrec_fields(st, xrec);
        self.var_tree_cut_after_read(st)
    }

    /// First on the first row a tree shows, on a tree page whose only row trigger is OnAfterGetCurrRecord, reads nothing
    /// (corpus:"LT Y72 Tree Default State" TreeDefault_RowTriggerVariants_OnAfterGetCurrRecordOnly `first log` empty;
    /// with OnAfterGetRecord the client's rows answer it, `move_in_client_rows`).
    pub(in crate::pages) fn first_on_first_row(&mut self, st: &St) -> Result<bool, Signal> {
        if self.tree_indentation(st).is_none() {
            return self.plain_list_first_on_first_row(st);
        }
        if self.declares(st, "onaftergetrecord")
            || !self.declares(st, "onaftergetcurrrecord")
            || ["onfindrecord", "onnextrecord"].iter().any(|t| self.declares(st, t))
            || st.borrow().cursor != Cursor::Row
            || st.borrow().draft
            || st.borrow().host.is_some()
        {
            return Ok(false);
        }
        let rec = self.page_rec(st);
        if !rec.borrow().filters.iter().any(|f| f.group == TREE_GROUP) {
            return Ok(false);
        }
        let key = self.row_key(&rec)?;
        let first = st.borrow().tree_shown.first().cloned();
        Ok(first.is_some_and(|f| Self::same_key(&f, &key)))
    }
}
