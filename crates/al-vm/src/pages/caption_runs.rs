//! How many times a page open runs the CaptionClass expressions of its source table's fields with an empty record (al-runner
//! issues 5870 and 11286): what the corpus pins (`caption_empty_runs_pinned`), else the measured cell of the page type, way to
//! open it and place of a part (`caption_open_cell`), else 20. A run that can leave a trace is refused without a pin
//! (`effects.rs`; a dialog, an error or a let-through Record write raised in a run, `caption_dialog_refusal` and
//! `caption_write_refusal`, the latter called by the Record method path in `ctx.rs`; one refusal text,
//! `caption_count_refusal`). Entries: `run_caption_open_empty_runs`, `run_caption_empty_unpinned`.

use super::*;

impl Session {
    /// The page type whose CaptionClass runs a Worksheet page shares: it runs them as a List (pages/lt-y61-page-probes/
    /// corpus:"LT Y61 CaptionClass Count"/G615_Worksheet_4DifferentFields, corpus:"LT Y61 CaptionClass Count"/G615_Worksheet_1Field). A ListPlus with its field in a
    /// group runs them as a Card on the open, also once with the row on GoToRecord (corpus:"LT Y61 CaptionClass Count"/G615_ListPlus_1Field); its moves are not
    /// built, so it is `None` like every other page.
    pub(super) fn caption_runs_like(&self, st: &St) -> Option<al_ir::PageType> {
        use al_ir::PageType;
        let s = st.borrow();
        match self.engine.object_facts[s.object as usize].page_type.as_ref()? {
            PageType::Worksheet if !s.modal && matches!(s.mode, PageMode::View | PageMode::Edit) => {
                Some(PageType::List)
            }
            _ => None,
        }
    }

    /// How many times each CaptionClass expression of the source table runs with an empty record when page `st` opens: a page of
    /// its own (no host, not modal) opened with OpenView or OpenEdit. Pinned by writer SX (record/captions/
    /// corpus:"LT SX CaptionClass Count"): one expression field, Card 8 and List 7; two with the same expression text, 9 and 8 each.
    /// And by writer Y61 (corpus:"LT Y61 CaptionClass Count", three cycles alike on every major): on a List each field
    /// runs 9 times for three fields with the same text (:540), 10 for four fields with different or the same texts (:468, :516),
    /// 21 for fifteen fields with different texts (:564); a Worksheet as a List (:492 four fields, :639 one). `None` for any other shape: the counts are pinned per number of fields only.
    fn caption_empty_runs_pinned(&self, st: &St, exprs: &[(usize, String)]) -> Option<usize> {
        use al_ir::PageType;
        let page_type = {
            let s = st.borrow();
            if s.host.is_some() || s.modal || !matches!(s.mode, PageMode::View | PageMode::Edit) {
                return None;
            }
            self.engine.object_facts[s.object as usize].page_type.clone()
        };
        let card = match page_type {
            Some(PageType::Card) => true,
            Some(PageType::List) => false,
            Some(PageType::Worksheet) => self.caption_runs_like(st)? != PageType::List,
            _ => return None,
        };
        let same_text = exprs.iter().all(|(_, e)| e.trim() == exprs[0].1.trim());
        // A Card over a table with three fields, one of them with an expression, runs it 9 times (record/captions/
        // corpus:"HC CaptionClass Plain Tests"/CountCard_AsIntegerExpression_RunsAtOpen `open empty=9 rows=1`, two cycles, BC 27.5,
        // 28.5 and 29.0); SX's table has two fields (corpus:table:"LT SX One").
        let fields = {
            let rec = self.page_rec(st);
            let table = rec.borrow().table as usize;
            self.engine.tables[table]
                .as_ref()
                .map_or(0, |t| t.fields.iter().filter(|f| f.id < 2_000_000_000).count())
        };
        match (card, exprs.len()) {
            (true, 1) if fields == 3 => Some(9),
            (true, 1) => Some(8),
            (true, 2) if same_text => Some(9),
            (false, 1) => Some(7),
            (false, n @ (2 | 3)) if same_text => Some(6 + n),
            (false, n @ (4 | 15)) => Some(6 + n),
            _ => None,
        }
    }

    /// The cell of the probe of runner PR 11326 (280 cells, one page per type and 25 count pages) the open of page `st` belongs to,
    /// by page type, way to open it and place of a part. `None`: no cell (a Page variable's run, a PageHandler, a RunModal with a
    /// record, a nested part, a ListPart in the FactBoxes area, PromptDialog, HeadlinePart, any other page type).
    pub(super) fn caption_open_cell(&self, st: &St) -> Option<CaptionOpenCell> {
        use al_ir::PageType::{
            Card, ConfirmationDialog, Document, List, ListPlus, NavigatePage, Other, StandardDialog, Worksheet,
        };
        let engine = self.engine();
        let page_type = |st: &St| engine.object_facts[st.borrow().object as usize].page_type.clone();
        let own = page_type(st)?;
        let is = |t: &al_ir::PageType, kind: &str| matches!(t, Other(o) if o == kind);
        let s = st.borrow();
        let Some((host, idx)) = &s.host else {
            let way = OpenWay::of(&s)?;
            let (base, modal) = match own {
                Card | Document | ListPlus => (6, 2),
                StandardDialog | NavigatePage => (5, 2),
                ConfirmationDialog if way == OpenWay::Modal => (5, 2),
                List | Worksheet => (5, 1),
                _ if is(&own, "listpart") => (5, 1),
                _ if is(&own, "cardpart") => (5, 2),
                _ => return None,
            };
            // OpenNew of a StandardDialog and a NavigatePage shows a row: its row run is not built.
            let counted = way != OpenWay::New || !matches!(own, StandardDialog | NavigatePage);
            let (shown, row) = match way {
                OpenWay::EditOrView | OpenWay::New => (0, 1),
                OpenWay::Run => (1, 1),
                OpenWay::RunWithRecord => (0, 2),
                OpenWay::Modal => (modal, 1),
            };
            return Some(CaptionOpenCell {
                base,
                shown,
                row,
                counted,
            });
        };
        let host = host.upgrade()?;
        let (of, way) = (page_type(&host)?, OpenWay::of(&host.borrow())?);
        let factbox = page_of(&engine, &host).controls[*idx].factbox;
        let measured = match of {
            Card | Document if !factbox => is(&own, "cardpart") || is(&own, "listpart"),
            Card | Document | List if factbox => is(&own, "cardpart"),
            ListPlus => !factbox && (is(&own, "cardpart") || is(&own, "listpart")),
            _ => way == OpenWay::EditOrView && is(&of, "rolecenter") && (is(&own, "cardpart") || is(&own, "listpart")),
        };
        // A part of a page opened for a new record runs them more often (31 for two parts): not built.
        measured.then_some(CaptionOpenCell {
            base: if factbox { 5 } else { 6 },
            shown: 0,
            row: 1,
            counted: way != OpenWay::New,
        })
    }

    /// How often the open of page `st` runs the CaptionClass expressions (assumption `page-open-caption-class-empty-record-count`):
    /// `CaptionOpenCell::base` times with an empty record and once more per field control, a variable's too; one that says
    /// `Visible = false` does not count.
    fn caption_open_runs(&self, st: &St) -> Option<CaptionOpenRuns> {
        let cell = self.caption_open_cell(st).filter(|cell| cell.counted)?;
        let new_record = self.caption_new_record_runs(st)?;
        let engine = self.engine();
        let controls = page_of(&engine, st).controls.iter();
        Some(CaptionOpenRuns {
            empty: cell.base
                + controls
                    .filter(|c| c.kind == ir::ControlKind::Field && !hidden(c))
                    .count(),
            shown: cell.shown + new_record,
            row: cell.row,
        })
    }

    /// The runs of the shown expressions that the open of page `st` adds to its cell when it shows no row: one where the open
    /// starts a new record, as an editable page of one record does, else none. `None`: that number is not built and the page keeps
    /// the count of a page without a cell (an editable List or ListPart, a Worksheet, a part other than a CardPart in the
    /// FactBoxes area, Page.Run with a record; al-runner issue 11406).
    fn caption_new_record_runs(&self, st: &St) -> Option<usize> {
        use al_ir::PageType::{
            Card, ConfirmationDialog, Document, List, ListPlus, NavigatePage, Other, StandardDialog,
        };
        let no_row = |st: &St| st.borrow().cursor != Cursor::Row;
        if !no_row(st) {
            return Some(0);
        }
        let page_type = |st: &St| self.engine.object_facts[st.borrow().object as usize].page_type.clone();
        let own = page_type(st)?;
        let is = |kind: &str| matches!(&own, Other(o) if o == kind);
        let host = st.borrow().host.clone();
        let Some((host, idx)) = host else {
            let way = OpenWay::of(&st.borrow())?;
            let starts_none = way == OpenWay::New || st.borrow().test_open_view();
            return match own {
                _ if way == OpenWay::RunWithRecord => None,
                ConfirmationDialog => Some(0),
                // OpenView leaves them editable.
                StandardDialog | NavigatePage => self.editable_as_a_whole(st).then_some(1),
                List => starts_none.then_some(0),
                _ if is("listpart") => starts_none.then_some(0),
                Card | Document | ListPlus if starts_none => Some(0),
                Card | Document | ListPlus if self.page_editable(st) => Some(1),
                // A Card with `Editable = false`, opened with OpenEdit.
                Card if st.borrow().test_open_edit() && self.says_editable_false(st) => Some(0),
                _ if is("cardpart") && starts_none => Some(0),
                _ if is("cardpart") && self.page_editable(st) => Some(1),
                _ => None,
            };
        };
        let host = host.upgrade()?;
        let in_factbox = page_of(&self.engine(), &host).controls[idx].factbox;
        let measured = is("cardpart") && in_factbox && matches!(page_type(&host)?, Card | Document | List);
        if !measured || !no_row(&host) || !self.editable_as_a_whole(st) {
            return None;
        }
        if host.borrow().test_open_view() {
            return Some(0);
        }
        self.page_editable(&host).then_some(1)
    }

    /// The empty-record runs of the open of page `st`; how many times the open's row run is still to do (0 when it ran too,
    /// `caption_state_free_pin`).
    /// How many times: writer SX pinned it for a Card or a List opened with OpenView or OpenEdit over a table with one CaptionClass
    /// expression field (Card 8, List 7) or two with the same expression (Card 18, List 16 in all; corpus
    /// corpus:"LT SX CaptionClass Count"/SX_CardOne_OpenEdit, corpus:"LT SX CaptionClass Count"/SX_CardTwo_OpenEdit, corpus:"LT SX CaptionClass Count"/SX_ListOne_OpenEdit, corpus:"LT SX CaptionClass Count"/SX_ListTwo_OpenEdit
    /// SX_ListTwo_OpenEdit and their OpenView twins, the same in three cycles on every supported major; al-runner issue 5870),
    /// and the other cells of `caption_empty_runs_pinned`.
    pub(super) fn run_caption_open_empty_runs(
        &mut self,
        st: &St,
        t: &al_data::TableDef,
        exprs: &[(usize, String)],
        empty: &Rec,
    ) -> Result<usize, Signal> {
        if self.run_caption_open_state_free(st, t, exprs, empty)? {
            return Ok(0);
        }
        let measured = self.caption_open_runs(st);
        let pinned = self.caption_empty_runs_pinned(st, exprs);
        // Without a cell and without a pin: 20 runs, as the corpus saw on one Card (`run_caption_empty_unpinned`).
        let runs = measured.unwrap_or(CaptionOpenRuns {
            empty: pinned.unwrap_or(20),
            shown: 0,
            row: 1,
        });
        // The count has a reader only through what an expression leaves behind: an expression that leaves nothing runs without the
        // mark (a dialog or an Error with a text refuses below when a run raises it, and a Record write the walk let through when
        // the expression's own routine runs it).
        let pin_holds = pinned == Some(runs.empty) && runs.shown == 0 && runs.row == 1;
        if !pin_holds && self.caption_class_leaves_effect(t, exprs) {
            al_builtins::assumptions::assume(
                al_builtins::assumptions::Assumption::PageOpenCaptionClassEmptyRecordCount,
            );
        }
        if pinned.is_some() {
            self.run_caption_passes(st, exprs, &runs, |this, pos, expr| {
                this.field_caption_class_value(t, pos, Some(empty), expr)
            })?;
        } else {
            // The open's row run and those of later moves refuse a dialog too (`PageState::caption_dialogs_refused`).
            self.run_caption_empty_unpinned(st, t, exprs, empty, &runs)?;
        }
        Ok(runs.row)
    }

    /// The passes of `runs` over the expressions `exprs` with an empty record, then those over the shown ones.
    fn run_caption_passes(
        &mut self,
        st: &St,
        exprs: &[(usize, String)],
        runs: &CaptionOpenRuns,
        run: impl Fn(&mut Self, usize, &str) -> Result<String, Signal>,
    ) -> Result<(), Signal> {
        for _ in 0..runs.empty {
            self.caption_open_pass(st, exprs, &run)?;
        }
        let engine = self.engine();
        let controls = &page_of(&engine, st).controls;
        let on_control = |pos: usize| {
            (controls.iter()).any(|c| matches!(c.binding, ir::Binding::Field(p) if p == pos) && !hidden(c))
        };
        for _ in 0..runs.shown {
            for (pos, expr) in exprs.iter().filter(|(pos, _)| on_control(*pos)) {
                run(self, *pos, expr)?;
            }
        }
        Ok(())
    }

    /// Runs `f` with `dialogs` in force for the dialogs and errors the CaptionClass runs inside it raise
    /// (`Session::dispatch_ui_returning`, `Ctx::error_text_raise`).
    pub(super) fn with_caption_dialogs<T>(
        &mut self,
        dialogs: CaptionDialogs,
        f: impl FnOnce(&mut Self) -> Result<T, Signal>,
    ) -> Result<T, Signal> {
        let outer = std::mem::replace(&mut self.pages.caption_dialogs, dialogs);
        let r = f(self);
        self.pages.caption_dialogs = outer;
        r
    }

    /// The refusal of a dialog `what` (`Message`, `Confirm`, `Error`, ...) raised while `pages.caption_dialogs` is in force; `None`
    /// lets it run. `message_or_error`: a Message, or an Error with a text.
    pub(crate) fn caption_dialog_refusal(&self, what: &str, message_or_error: bool) -> Option<String> {
        match (self.pages.caption_dialogs, message_or_error) {
            (CaptionDialogs::Free, _) | (CaptionDialogs::OpenRowMessageOrError, true) => None,
            _ => Some(format!(
                "{what} raised by a CaptionClass expression on a page where BC's runs with that dialog are not measured \
                 (al-runner issue 7391)"
            )),
        }
    }

    /// The refusal of a Record write `method` that a Record variable runs in the frame of the CaptionClass expression
    /// `pages.caption_write_guard` names (set only around the expression's own call by `field_caption_class_value_write_checked`),
    /// the write `effects::record_write_checked_at_run_time` let through. `None` for every other write: one in another frame
    /// (a subscriber, a procedure the expression calls) or outside such a run keeps main's result.
    pub(crate) fn caption_write_refusal(&self, method: al_builtins::record_op::RecordOp) -> Option<String> {
        use al_builtins::record_op::RecordOp::{Delete, DeleteAll, Insert, Modify, ModifyAll, Rename};
        let guard = self.pages.caption_write_guard.as_ref()?;
        let in_expression_frame = self.frames.last() == Some(&guard.object)
            && self.call_stack.last().map(|f| f.routine) == Some(guard.routine);
        (in_expression_frame && matches!(method, Insert | Modify | Delete | Rename | ModifyAll | DeleteAll))
            .then(|| caption_count_refusal(&guard.field, &guard.table, &format!("calls Record.{}", method.name())))
    }

    /// [`Session::field_caption_class_value`] with `pages.caption_write_guard` naming the expression of field `pos` of `t` for the
    /// call, so a Record write the expression's own routine runs refuses (`caption_write_refusal`). Used by the runs of a page
    /// whose open ran `run_caption_empty_unpinned` only (`PageState::caption_writes_checked`).
    fn field_caption_class_value_write_checked(
        &mut self,
        t: &al_data::TableDef,
        pos: usize,
        rec: &Rec,
        expr: &str,
    ) -> Result<String, Signal> {
        let object = &self.engine.program.objects[t.object as usize];
        let guard = object
            .table
            .as_ref()
            .and_then(|s| s.fields.get(pos))
            .and_then(|f| f.caption_class)
            .map(|(object_of, routine)| self.engine.caption_expression_body(object_of, routine))
            .map(|(object_of, routine)| CaptionWriteGuard {
                object: object_of,
                routine,
                field: t.fields[pos].name.clone(),
                table: object.name.clone(),
            });
        let outer = std::mem::replace(&mut self.pages.caption_write_guard, guard);
        let r = self.field_caption_class_value(t, pos, Some(rec), expr);
        self.pages.caption_write_guard = outer;
        r
    }

    /// The cells of record/captions/CaptionClassStateFreeCalls.al with their number of empty-record runs, three cycles alike on
    /// BC 27, 28 and 29. Every fact is the probe's, by equality:
    /// - the source table has six fields, of them the third to sixth with CaptionClass expressions of four different texts
    ///   (table 62412 at :218-232);
    /// - the page declares PageType and SourceTable, the Card also UsageCategory = None (:444-448, :463-466); no trigger, no
    ///   action, no page extension and no event subscriber of the page;
    /// - the test opened it itself on a row (`SeedCountRow` before the open; one row at :896, :924, :996, three at :947-949);
    /// - a Card opened with OpenEdit whose five field controls show the first field and the four expression fields in field order,
    ///   directly in the content area, with ApplicationArea = All only (:454-458): 11 runs each (:907, :934, :980); its open's row run
    ///   lets a Message (:889-915) and an Error with a text (:917-937) through;
    /// - a CardPart opened alone with OpenView whose one cuegroup holds one field control over the first expression field
    ///   (:470-476): 6 runs each (:1013).
    fn caption_state_free_pin(&self, st: &St, exprs: &[(usize, String)]) -> Option<StateFreePin> {
        use al_ir::{ControlKind, PageType};
        let (card_open, part_open, on_row, object) = {
            let s = st.borrow();
            (
                s.test_open_edit(),
                s.test_open_view(),
                s.cursor == Cursor::Row,
                s.object as usize,
            )
        };
        let positions: Vec<usize> = exprs.iter().map(|(pos, _)| *pos).collect();
        let distinct = exprs
            .iter()
            .enumerate()
            .all(|(i, (_, e))| exprs[..i].iter().all(|(_, o)| o.trim() != e.trim()));
        let table = self.page_rec(st).borrow().table as usize;
        let t = self.engine.tables[table].as_ref()?;
        if positions != [2, 3, 4, 5] || !distinct || t.fields.iter().filter(|f| f.id < 2_000_000_000).count() != 6 {
            return None;
        }
        if !on_row || !self.unextended_unsubscribed(st) {
            return None;
        }
        let engine = self.engine();
        let page = page_of(&engine, st);
        if !page.triggers.is_empty() || !page.ext_triggers.is_empty() || !page.action_areas.is_empty() {
            return None;
        }
        let mut props: Vec<(String, String)> = engine.program.objects[object]
            .properties
            .iter()
            .map(|(k, v)| (k.to_ascii_lowercase(), v.trim().to_ascii_lowercase()))
            .filter(|(k, _)| k != "sourcetable")
            .collect();
        props.sort();
        let plain_field = |idx: usize, parent: Option<usize>| {
            let c = &page.controls[idx];
            c.kind == ControlKind::Field
                && c.parent == parent
                && c.owner.is_none()
                && c.triggers.is_empty()
                && c.ext_triggers.is_empty()
                && matches!(c.props.as_slice(), [(n, al_ir::PropVal::Lit(v))]
                    if n == "applicationarea" && v.trim().eq_ignore_ascii_case("All"))
        };
        let field_pos = |idx: usize| {
            let id = self.control_field(st, idx)?.id;
            t.fields.iter().position(|f| f.id == id)
        };
        let page_type = engine.object_facts[object].page_type.as_ref()?;
        let n = page.controls.len();
        match page_type {
            PageType::Card
                if card_open
                    && props
                        == [
                            ("pagetype".into(), "card".into()),
                            ("usagecategory".into(), "none".into()),
                        ]
                    && n == 5
                    && (0..n).all(|i| plain_field(i, None))
                    && (0..n).map(field_pos).collect::<Option<Vec<_>>>()? == [0, 2, 3, 4, 5] =>
            {
                Some(StateFreePin {
                    runs: 11,
                    open_row: CaptionDialogs::OpenRowMessageOrError,
                })
            }
            PageType::Other(kind)
                if kind == "cardpart"
                    && part_open
                    && props == [("pagetype".into(), "cardpart".into())]
                    && n == 2
                    && page.controls[0].kind == ControlKind::CueGroup
                    && page.controls[0].parent.is_none()
                    && page.controls[0].props.is_empty()
                    && page.controls[0].triggers.is_empty()
                    && plain_field(1, Some(0))
                    && field_pos(1)? == 2 =>
            {
                Some(StateFreePin {
                    runs: 6,
                    open_row: CaptionDialogs::Refused,
                })
            }
            _ => None,
        }
    }

    /// The open of a page in a cell of `caption_state_free_pin`: the empty-record runs and the row run, with every dialog and
    /// error refused but those of the open's row run the probe measured. Later row runs of the page refuse them too
    /// (`PageState::caption_dialogs_refused`).
    fn run_caption_open_state_free(
        &mut self,
        st: &St,
        t: &al_data::TableDef,
        exprs: &[(usize, String)],
        empty: &Rec,
    ) -> Result<bool, Signal> {
        let Some(pin) = self.caption_state_free_pin(st, exprs) else {
            return Ok(false);
        };
        st.borrow_mut().caption_dialogs_refused = true;
        self.with_caption_dialogs(CaptionDialogs::Refused, |this| {
            for _ in 0..pin.runs {
                for (pos, expr) in exprs {
                    this.field_caption_class_value(t, *pos, Some(empty), expr)?;
                }
            }
            Ok(())
        })?;
        self.with_caption_dialogs(pin.open_row, |this| {
            this.fill_field_captions_with_row_unguarded(st, t, exprs, 1)
        })?;
        Ok(true)
    }

    /// The empty-record runs of a page open whose number is not pinned (the corpus saw 240, 480 and 492 calls for one 12-field
    /// Card open, corpus:"LT QD CaptionClass Areas"/QfSummarize). The number matters only when an expression leaves something
    /// behind that AL code can read later: such an open is refused (`effects.rs`). Every open that runs them is a flagged pass at
    /// best (owner decision 2026-10-21). A dialog or an Error with a text that a run raises refuses, here and in the page's later
    /// row runs (`PageState::caption_dialogs_refused`): the run-time half of `effects.rs`, whose walk lets an expression reach
    /// them as long as no run takes that branch (corpus:table:"CCF Row"/NotTakenCc with an empty
    /// record, al-runner issue 7391). So does a Record write that the walk let through, when the expression's own routine runs it
    /// (`PageState::caption_writes_checked`, `Session::caption_write_refusal`).
    fn run_caption_empty_unpinned(
        &mut self,
        st: &St,
        t: &al_data::TableDef,
        exprs: &[(usize, String)],
        empty: &Rec,
        runs: &CaptionOpenRuns,
    ) -> Result<(), Signal> {
        if let Some(why) = self.caption_class_lasting_effect(t, exprs) {
            return unsupported(why);
        }
        if !self.page_runs_no_code_on_rec(st, t) {
            if let Some(why) = self.caption_class_checked_write(t, exprs) {
                return unsupported(why);
            }
        }
        {
            let mut s = st.borrow_mut();
            s.caption_dialogs_refused = true;
            s.caption_writes_checked = true;
        }
        self.with_caption_dialogs(CaptionDialogs::Refused, |this| {
            this.run_caption_passes(st, exprs, runs, |this, pos, expr| {
                this.field_caption_class_value_write_checked(t, pos, empty, expr)
            })
        })
    }

    /// One pass of a page open over the CaptionClass fields of the source table: `run` runs an expression with the empty record.
    /// With literals waiting (`PageState::open_pass_literals`) the pass goes in field order, a literal is translated and so is
    /// the text an expression gave; a text the session keeps raises nothing (assumption `caption-class-field-language`, whose mark
    /// a reader of a caption sets: `note_translation_read`).
    fn caption_open_pass(
        &mut self,
        st: &St,
        exprs: &[(usize, String)],
        run: impl Fn(&mut Self, usize, &str) -> Result<String, Signal>,
    ) -> Result<(), Signal> {
        let waiting = st.borrow().open_pass_literals.clone();
        let mut literals = waiting.iter().flat_map(|l| l.iter()).peekable();
        for (pos, expr) in exprs {
            while let Some((at, class)) = literals.next_if(|(at, _)| at < pos) {
                self.translate_at_open(st, Some(*at), class)?;
            }
            let class = run(self, *pos, expr)?;
            if waiting.is_some() {
                self.translate_at_open(st, None, &class)?;
            }
        }
        literals.try_for_each(|(at, class)| self.translate_at_open(st, Some(*at), class))
    }

    /// Why a Record write the walk let through (`Engine::caption_checked_write`) keeps main's static refusal on a page that runs
    /// code which may assign fields of Rec: its guard reads fields of Rec, and the walk does not follow what that code assigns.
    fn caption_class_checked_write(&self, t: &al_data::TableDef, exprs: &[(usize, String)]) -> Option<String> {
        let table = self.engine.program.objects[t.object as usize].table.as_ref()?;
        exprs.iter().find_map(|(pos, _)| {
            let (object, routine) = table.fields.get(*pos)?.caption_class?;
            let write = self.engine.caption_checked_write(object, routine)?;
            Some(caption_count_refusal(
                &t.fields[*pos].name,
                &self.engine.program.objects[t.object as usize].name,
                &write,
            ))
        })
    }

    /// Whether the page of `st` runs no code that may assign a field of its Rec: neither it nor an extension declares a page
    /// trigger, no control has a trigger (an OnValidate, an OnAction, ...), and no field a control shows has an OnValidate in `t` or a table extension.
    fn page_runs_no_code_on_rec(&self, st: &St, t: &al_data::TableDef) -> bool {
        let object = st.borrow().object as usize;
        let objects = &self.engine.program.objects;
        let (Some(page), Some(table)) = (objects[object].page.as_ref(), objects[t.object as usize].table.as_ref())
        else {
            return false;
        };
        page.triggers.is_empty()
            && page.ext_triggers.is_empty()
            && page.controls.iter().all(|c| {
                let no_trigger = c.triggers.is_empty() && c.ext_triggers.is_empty();
                let shown_field_has_no_validate = match c.binding {
                    al_ir::Binding::Field(pos) => table.fields.get(pos).is_some_and(|f| {
                        f.on_validate.is_none() && f.ext_before_validate.is_empty() && f.ext_after_validate.is_empty()
                    }),
                    _ => true,
                };
                no_trigger && shown_field_has_no_validate
            })
    }

    /// Whether the CaptionClass expression of a field of `t` in `exprs` can leave something behind (`Engine::lasting_effect`).
    fn caption_class_leaves_effect(&self, t: &al_data::TableDef, exprs: &[(usize, String)]) -> bool {
        let Some(table) = self.engine.program.objects[t.object as usize].table.as_ref() else {
            return true;
        };
        exprs.iter().any(|(pos, _)| {
            table
                .fields
                .get(*pos)
                .and_then(|f| f.caption_class)
                .is_none_or(|(object, routine)| self.engine.lasting_effect(object, routine).is_some())
        })
    }

    /// Why the empty-record runs of a page open are refused: the CaptionClass expression of a field of `t` can leave
    /// something behind (`Engine::lasting_effect`), so how many times BC runs it, which is not pinned, can be read later.
    /// Writes only to variables of SingleInstance codeunits are kept (`effects::Effect::Kept`): refusing them costs
    /// baseline cases.
    fn caption_class_lasting_effect(&self, t: &al_data::TableDef, exprs: &[(usize, String)]) -> Option<String> {
        let table = self.engine.program.objects[t.object as usize].table.as_ref()?;
        exprs.iter().find_map(|(pos, _)| {
            let (object, routine) = table.fields.get(*pos)?.caption_class?;
            let crate::effects::Effect::Refused(effect) = self.engine.lasting_effect(object, routine)? else {
                return None;
            };
            Some(caption_count_refusal(
                &t.fields[*pos].name,
                &self.engine.program.objects[t.object as usize].name,
                &effect,
            ))
        })
    }

    /// Runs the CaptionClass expression of each control over such a field with the current row, `runs` times, and keeps the
    /// last caption for `Caption()`. On a page whose open ran the empty-record runs without a pinned number, a dialog these runs
    /// raise refuses (`PageState::caption_dialogs_refused`): how many row runs BC makes on such a page is not measured either.
    pub(super) fn fill_field_captions_with_row(
        &mut self,
        st: &St,
        t: &al_data::TableDef,
        exprs: &[(usize, String)],
        runs: usize,
    ) -> Result<(), Signal> {
        if st.borrow().caption_dialogs_refused {
            return self.with_caption_dialogs(CaptionDialogs::Refused, |this| {
                this.fill_field_captions_with_row_unguarded(st, t, exprs, runs)
            });
        }
        self.fill_field_captions_with_row_unguarded(st, t, exprs, runs)
    }

    /// [`Session::fill_field_captions_with_row`] without the dialog guard: runs the CaptionClass expression of each control over such a field with the current row, `runs` times, and keeps the
    /// last caption for `Caption()`.
    fn fill_field_captions_with_row_unguarded(
        &mut self,
        st: &St,
        t: &al_data::TableDef,
        exprs: &[(usize, String)],
        runs: usize,
    ) -> Result<(), Signal> {
        let rec = self.page_rec(st);
        let write_checked = st.borrow().caption_writes_checked;
        let engine = self.engine();
        let page = page_of(&engine, st);
        for _ in 0..runs {
            for (idx, c) in page.controls.iter().enumerate() {
                if c.prop("captionclass").is_some() {
                    continue;
                }
                let Some(field) = self.control_field(st, idx) else {
                    continue;
                };
                let Some((pos, expr)) = exprs.iter().find(|(pos, _)| t.fields[*pos].id == field.id) else {
                    continue;
                };
                let class = if write_checked {
                    self.field_caption_class_value_write_checked(t, *pos, &rec, expr)?
                } else {
                    self.field_caption_class_value(t, *pos, Some(&rec), expr)?
                };
                let name = &t.fields[*pos].name;
                let (caption, own_area) =
                    self.in_open_language(st, |s| s.control_expression_caption(st, name, &class))?;
                let mut s = st.borrow_mut();
                s.field_captions.retain(|(i, ..)| *i != idx);
                s.field_captions.push((idx, caption, own_area));
            }
        }
        st.borrow_mut().field_captions_row = Some(rec.borrow().fields.to_vec());
        Ok(())
    }
}

/// What the probe of runner PR 11326 measured at the open of a page (`Session::caption_open_cell`).
pub(super) struct CaptionOpenCell {
    /// Empty-record runs of every expression on a page without a field control.
    base: usize,
    /// `CaptionOpenRuns::shown`.
    shown: usize,
    /// `CaptionOpenRuns::row`.
    row: usize,
    /// The counts are built; else only the translations at the open.
    counted: bool,
}

/// How often a page open runs the CaptionClass expressions of its source table's fields (`Session::caption_open_runs`).
struct CaptionOpenRuns {
    /// Runs of every expression with an empty record.
    empty: usize,
    /// More such runs of each expression whose field a control shows.
    shown: usize,
    /// Runs of the shown expressions with the open's row.
    row: usize,
}

/// The ways to open a page the probe of runner PR 11326 has cells for.
#[derive(Clone, Copy, PartialEq, Eq)]
enum OpenWay {
    /// The test's own OpenEdit or OpenView.
    EditOrView,
    /// The test's own OpenNew.
    New,
    /// `Page.Run(Id)` caught by `TestPage.Trap`.
    Run,
    /// `Page.Run(Id, Rec)` caught by `TestPage.Trap`.
    RunWithRecord,
    /// `Page.RunModal(Id)`, called as a statement, answered by a ModalPageHandler.
    Modal,
}

impl OpenWay {
    fn of(s: &PageState) -> Option<Self> {
        use super::page_run_close::PageRunCall::{StaticWithRecord, StaticWithoutRecord};
        if s.test_open_edit() || s.test_open_view() {
            Some(Self::EditOrView)
        } else if s.test_open_new() {
            Some(Self::New)
        } else if s.static_modal_without_record() && !s.lookup {
            Some(Self::Modal)
        } else if s.caught_by_trap && !s.modal && s.host.is_none() {
            match s.trapped_run? {
                StaticWithoutRecord => Some(Self::Run),
                StaticWithRecord => Some(Self::RunWithRecord),
                _ => None,
            }
        } else {
            None
        }
    }
}

/// Whether control `c` says the literal `Visible = false`.
fn hidden(c: &ir::Control) -> bool {
    super::part_field_gate::literal_false(c.prop("visible"))
}

/// Which dialogs and errors the CaptionClass runs in progress may raise (`Session::caption_dialog_refusal`).
#[derive(Clone, Copy, Debug, Default, PartialEq, Eq)]
pub(crate) enum CaptionDialogs {
    /// No guarded run is in progress: a dialog runs as anywhere else (the pinned counts of writers SX and Y61, as on main).
    #[default]
    Free,
    /// Every dialog (Message, Confirm, any other) and every Error with a text refuses: the runs of a page whose empty-record count
    /// is not pinned (the walk of `effects.rs` let the expression reach them only on that condition), and every run of a
    /// `caption_state_free_pin` page but the open's row run of its Card. Record writes are not decided by this mode
    /// (`Session::caption_write_refusal`).
    Refused,
    /// The open's row run of the Card of `caption_state_free_pin`: a Message and an Error with a text run, as the probe measured
    /// (corpus:"CCF State Free Tests"/StateFree_BranchTaken_Card_RowTakesMessageBranch, corpus:"CCF State Free Tests"/StateFree_BranchTaken_Card_RowTakesErrorBranch); any other dialog refuses.
    OpenRowMessageOrError,
}

/// The CaptionClass expression whose own call runs now on a page whose open ran `Session::run_caption_empty_unpinned`
/// (`Session::caption_write_refusal`).
pub(crate) struct CaptionWriteGuard {
    /// The routine that runs the expression's code (`Engine::caption_expression_body`).
    object: usize,
    routine: usize,
    /// The field and the table, for the refusal text.
    field: String,
    table: String,
}

/// Why the CaptionClass expression of field `field` of table `table` refuses the runs of a page open: it `effect` (`calls
/// Record.Insert`, ...), and how many times BC runs it with an empty record is not pinned. One text for the refusal from the code
/// (`Session::caption_class_lasting_effect`) and the one raised when a let-through write runs (`Session::caption_write_refusal`).
fn caption_count_refusal(field: &str, table: &str, effect: &str) -> String {
    format!(
        "the CaptionClass expression of field {field} of table {table} {effect}, and how many times BC runs it with an empty \
         record during a page open is not pinned (al-runner issue 5870)"
    )
}

/// A cell of `Session::caption_state_free_pin`.
struct StateFreePin {
    /// Empty-record runs of each expression.
    runs: usize,
    /// What the open's row run may raise.
    open_row: CaptionDialogs,
}
