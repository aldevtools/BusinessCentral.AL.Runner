//! The row window, navigation, `GoToKey`, `Find`, modal answers. Entry points: `populate_window`,
//! `page_move`, `page_go_to_key`.
use super::*;
use al_builtins::page_op::PageMethod;
use al_builtins::record_op::RecordOp;

const FIELD_ARGUMENT_WITH_HANDLER: &str = "Page.Run or Page.RunModal with a field argument and a handler for the page (what the handler sees and what the field takes is not pinned)";

impl Session {
    /// The expressions every row population evaluates, whatever the control's Visible (format-evaluate/autoformat/
    /// TestAutoFormatExpressionTiming.al:5-12): AutoFormatExpression, CaptionClass; after OnOpenPage, before OnAfterGetRecord.
    pub(super) fn populate_expressions(&mut self, st: &St) -> Result<(), Signal> {
        self.resolve_literal_field_classes_at_open(st)?;
        let engine = self.engine();
        let page = page_of(&engine, st);
        for (idx, c) in page.controls.iter().enumerate() {
            for name in ["autoformatexpression", "captionclass"] {
                match c.prop(name) {
                    Some(routine @ (ir::PropVal::Routine(_) | ir::PropVal::Ext(..))) => {
                        let v = self
                            .prop_routine_value(st, idx, routine)?
                            .expect("a routine-valued property");
                        if name == "captionclass" {
                            Self::refuse_rendered_caption_class(&v)?;
                            self.refuse_caption_class_translate()?;
                            // Area 3 raises no event, so '3,' with nothing after it (a matrix column whose caption nobody set)
                            // costs the open nothing; only reading that caption is refused.
                            if let Value::Text(t) | Value::Code(t) = &v {
                                self.raise_control_area3_after_resolve(t)?;
                                if !t.starts_with("3,") {
                                    Self::refuse_caption_class_changed_at_fill(st, idx, t)?;
                                    self.fill_caption_class(st, idx, t)?;
                                }
                            }
                        }
                    }
                    // An area no built-in resolver claims goes to the Caption Class codeunit's
                    // OnResolveCaptionClass event (corpus the file header of corpus:"AFS Resolver Failure Tests").
                    Some(ir::PropVal::Lit(l)) if name == "captionclass" => {
                        self.refuse_caption_class_translate()?;
                        let c = unquote(l);
                        self.raise_control_area3_after_resolve(&c)?;
                        if !c.starts_with("3,") {
                            self.fill_caption_class(st, idx, &c)?;
                        }
                    }
                    _ => {}
                }
            }
        }
        self.fill_field_caption_expressions(st)?;
        self.fill_format_procedures(st)
    }

    /// A page open runs the CaptionClass expression of every field of the source table that has one, also those without a
    /// control, 20 times with an empty record, then once for each control over such a field with the current row; `Caption()`
    /// of the control reads that caption and runs nothing (record/captions/QdCaptionClassAreas.al:422-481
    /// Page_ControlCaptions, a Card opened with OpenView: `open_calls = id0=240 ... rest=20@3;...`, `exprId = Id 3 call 245`
    /// twice; corpus bump 37 asserts only that empty-record calls happened, their number differs between BC runs). An empty
    /// result and `3,` read as the empty text on a control (`exprEmpty`, `expr3`). The other rows of the open and a Next() run
    /// nothing (`caption_expressions_pinned` names the pinned page shapes). Other page types and open modes, and the fills
    /// after the open other than Next(), mark the assumption page-open-caption-class-expressions.
    fn fill_field_caption_expressions(&mut self, st: &St) -> Result<(), Signal> {
        if !self.has_source(st) {
            return Ok(());
        }
        let rec = self.page_rec(st);
        let t = self.table(&rec)?;
        let exprs: Vec<(usize, String)> = (0..t.fields.len())
            .filter_map(|pos| {
                let raw = self.field_property(&t, pos, "CaptionClass")?;
                crate::recmeta::string_literal(&raw)
                    .is_none()
                    .then(|| (pos, raw.trim().to_string()))
            })
            .collect();
        if exprs.is_empty() {
            return Ok(());
        }
        if let Some(why) = exprs
            .iter()
            .find_map(|(pos, _)| self.field_caption_class_refusal(&t, *pos))
        {
            return unsupported(why);
        }
        let pinned = self.caption_expressions_pinned(st);
        // An action of a Document page whose host holds a SetValue, with CurrPage.Update in its trigger: BC runs the host's
        // expressions three times, then the part's once (QdCaptionClassAreas.al:1015-1049 QO_Doc_OpenEdit_HostSteps
        // `update = rest=60@1;60@1;60@1;70@1;71@1;`, `update_exprA = Line 1`). The save before the trigger runs the host's once and
        // not the part's; the trigger's refresh runs the host's twice, then the part's. Without CurrPage.Update the part's
        // captions are not run again: not pinned (`action_save_captions_done`).
        let host_stage = st
            .borrow()
            .host
            .as_ref()
            .and_then(|(h, _)| h.upgrade())
            .map(|h| h.borrow().field_captions_action_save);
        let own_stage = st.borrow().field_captions_action_save;
        // `staged`: this fill is one of those, so it marks nothing; `runs`: how many times the host's run.
        let (staged, runs) = match (pinned && st.borrow().field_captions_opened, own_stage, host_stage) {
            (true, ActionSaveCaptions::Refreshing, _) => (true, 1),
            (true, ActionSaveCaptions::Saved, _) => {
                st.borrow_mut().field_captions_action_save = ActionSaveCaptions::Updated;
                (true, 2)
            }
            (true, _, Some(ActionSaveCaptions::Refreshing)) => {
                st.borrow_mut().field_captions_fill_first = false;
                return Ok(());
            }
            (true, _, Some(ActionSaveCaptions::Updated)) => (true, 1),
            _ => (false, 1),
        };
        let first = std::mem::take(&mut st.borrow_mut().field_captions_fill_first);
        if !st.borrow().field_captions_opened {
            st.borrow_mut().field_captions_opened = true;
            if !pinned {
                al_builtins::assumptions::assume(al_builtins::assumptions::Assumption::PageOpenCaptionClassExpressions);
            }
            let Value::Record(empty) = self.default_value(&RtType::Record(t.object, false)) else {
                return unsupported("an empty record of the page's source table");
            };
            if self.run_caption_open_empty_runs(st, &t, &exprs, &empty)? {
                return Ok(());
            }
        } else {
            // The other rows the open reads and a Next() run no expression, and Caption() keeps the open's value
            // (QdCaptionClassAreas.al:591-630 QF_List_OpenView `rest=20@3;23@3;24@3;`, `next_calls = id0>0=No fields0= rest=`,
            // `next_exprId = Id 3` on row 5; QF_List_OpenEdit, QF_ListPart_OnCard, QF_Card_Next).
            // A refill after a SetValue of the host's link field that finds no row (a new line only) runs nothing
            // (corpus:"LT QD CaptionClass Areas"/QO_Doc_OpenNew, corpus:"LT QD CaptionClass Areas"/QO_Card_OpenEdit QO_Doc_OpenNew `no_setvalue = empty>0=No ... rest=`, `no_exprA = Line 0`). After a
            // CurrPage.Update of the host the part's captions follow (Microsoft's ERM Purchase Order
            // PurchaseOrderChangePricesInclVATRefreshesPage, on a document without lines): that fill runs them.
            let empty_refill = first && {
                let s = st.borrow();
                s.field_captions_link_refill && (s.cursor != Cursor::Row || s.draft)
            };
            let quiet = empty_refill
                || (!first
                    && (!st.borrow().field_captions_settled
                        || st.borrow().moving_next
                        || st.borrow().field_captions_quiet));
            let pinned_move = st.borrow().field_captions_pinned_move;
            if !staged && (!pinned || !(quiet || first || pinned_move)) {
                al_builtins::assumptions::assume(al_builtins::assumptions::Assumption::PageOpenCaptionClassExpressions);
            }
            if quiet {
                return Ok(());
            }
        }
        self.fill_field_captions_with_row(st, &t, &exprs, runs)
    }

    /// The page shapes whose CaptionClass expression runs on GoToKey, GoToRecord, First, Last and Previous are pinned
    /// (corpus:"LT QD CaptionClass Areas"/SiSeedThree, corpus:"LT QD CaptionClass Areas"/SiCaps, corpus:"LT QD CaptionClass Areas"/SI_Card_OpenEdit_GoToRecord, corpus:"LT QD CaptionClass Areas"/SI_Card_OpenView_GoToRecord, corpus:"LT QD CaptionClass Areas"/SI_Card_OpenEdit_GoToKey, corpus:"LT QD CaptionClass Areas"/SI_Card_GoToRecord_SameRow, corpus:"LT QD CaptionClass Areas"/SI_Card_GoToRecord_Twice, corpus:"LT QD CaptionClass Areas"/SI_Card_GoToRecord_ThenNext, corpus:"LT QD CaptionClass Areas"/SI_Card_Last_Previous_First, corpus:"LT QD CaptionClass Areas"/SI_Card_SetValueThenGoToRecord, corpus:"LT QD CaptionClass Areas"/SI_List_OpenView_GoToRecord, corpus:"LT QD CaptionClass Areas"/SI_List_OpenEdit_GoToKey, corpus:"LT QD CaptionClass Areas"/SI_Doc_OpenEdit_GoToRecord, corpus:"LT QD CaptionClass Areas"/SI_Doc_OpenView_GoToKey, corpus:"LT QD CaptionClass Areas"/SI_DocPart_OpenEdit_GoToRecord, the SI_ tests): a Card and a Document page, not a part,
    /// opened with OpenView or OpenEdit, after their open ran the expressions. `card_only`: First, Last and Previous (pinned on a
    /// Card only).
    fn caption_moves_pinned(&self, st: &St, card_only: bool) -> bool {
        use al_ir::PageType;
        let s = st.borrow();
        let page_type = self.engine.object_facts[s.object as usize].page_type.as_ref();
        s.field_captions_opened
            && s.field_captions_settled
            && s.host.is_none()
            && !s.modal
            && matches!(s.mode, PageMode::View | PageMode::Edit)
            && match page_type {
                Some(PageType::Card) => true,
                Some(PageType::Document) => !card_only,
                _ => false,
            }
    }

    /// Runs the CaptionClass expression of each control over such a field once with the row `fields`; `keep`: `Caption()` keeps
    /// what it read before.
    fn run_caption_expressions_with(&mut self, st: &St, fields: Vec<Value>, keep: bool) -> Result<(), Signal> {
        let rec = self.page_rec(st);
        let t = self.table(&rec)?;
        let exprs: Vec<(usize, String)> = (0..t.fields.len())
            .filter_map(|pos| {
                let raw = self.field_property(&t, pos, "CaptionClass")?;
                crate::recmeta::string_literal(&raw)
                    .is_none()
                    .then(|| (pos, raw.trim().to_string()))
            })
            .collect();
        let saved_captions = st.borrow().field_captions.clone();
        let saved_row = st.borrow().field_captions_row.clone();
        let own = std::mem::replace(&mut rec.borrow_mut().fields, fields.into());
        let r = self.fill_field_captions_with_row(st, &t, &exprs, 1);
        rec.borrow_mut().fields = own;
        if keep {
            let mut s = st.borrow_mut();
            s.field_captions = saved_captions;
            s.field_captions_row = saved_row;
        }
        r
    }

    /// GoToKey and GoToRecord (TestPage): [`Session::page_go_to_key`], with the CaptionClass expression runs of a Card or a
    /// Document page (corpus:"LT QD CaptionClass Areas"/SiSeedThree, corpus:"LT QD CaptionClass Areas"/SiCaps, corpus:"LT QD CaptionClass Areas"/SI_Card_OpenEdit_GoToRecord, corpus:"LT QD CaptionClass Areas"/SI_Card_OpenView_GoToRecord, corpus:"LT QD CaptionClass Areas"/SI_Card_OpenEdit_GoToKey, corpus:"LT QD CaptionClass Areas"/SI_Card_GoToRecord_SameRow, corpus:"LT QD CaptionClass Areas"/SI_Card_GoToRecord_Twice, corpus:"LT QD CaptionClass Areas"/SI_Card_GoToRecord_ThenNext, corpus:"LT QD CaptionClass Areas"/SI_Card_Last_Previous_First, corpus:"LT QD CaptionClass Areas"/SI_Card_SetValueThenGoToRecord, corpus:"LT QD CaptionClass Areas"/SI_List_OpenView_GoToRecord, corpus:"LT QD CaptionClass Areas"/SI_List_OpenEdit_GoToKey, corpus:"LT QD CaptionClass Areas"/SI_Doc_OpenEdit_GoToRecord, corpus:"LT QD CaptionClass Areas"/SI_Doc_OpenView_GoToKey, corpus:"LT QD CaptionClass Areas"/SI_DocPart_OpenEdit_GoToRecord): the rows the search passes and lands on run none; it runs each
    /// expression control once more with the row the captions came from (the open's row, also after an earlier GoToRecord:
    /// `SI_Card_GoToRecord_Twice` `goto2_calls = rest=20@1;...`), and `Caption()` keeps its value (`goto_exprId = Id 1`). A
    /// changed row saved by the move runs them once with the saved row first (`SI_Card_SetValueThenGoToRecord` `goto_calls`
    /// twice `@1`). A key no row has is not pinned.
    pub(super) fn page_go_to_key_captions(&mut self, st: &St, key: &mut [Value]) -> Result<Value, Signal> {
        if !self.caption_moves_pinned(st, false) || st.borrow().field_captions_row.is_none() {
            return self.page_go_to_key_walking(st, key);
        }
        let saves = {
            let s = st.borrow();
            s.cursor == Cursor::Row && s.dirty && !s.draft
        } && !Self::same_values(&self.page_rec(st).borrow().fields, &self.page_xrec_fields(st));
        let saved_row = self.page_rec(st).borrow().fields.clone();
        st.borrow_mut().field_captions_quiet = true;
        let r = self.page_go_to_key_walking(st, key);
        st.borrow_mut().field_captions_quiet = false;
        let r = r?;
        if !matches!(r, Value::Boolean(true)) {
            al_builtins::assumptions::assume(al_builtins::assumptions::Assumption::PageOpenCaptionClassExpressions);
            return Ok(r);
        }
        if saves {
            self.run_caption_expressions_with(st, saved_row.into_vec(), false)?;
        }
        let Some(row) = st.borrow().field_captions_row.clone() else {
            return Ok(r);
        };
        self.run_caption_expressions_with(st, row, true)?;
        Ok(r)
    }

    /// A move that saved the changed row runs the CaptionClass expressions once for each control with the saved row, before it
    /// moves on, and `Caption()` then reads those (QdCaptionClassAreas.al:986-1020 QO_Doc_OpenEdit_PartSteps `part_next =
    /// rest=70@1;71@1;`, :1110-1137 QO_Card_OpenEdit `next = rest=20@3;...`, corpus bump 45: a SetValue, then Next()). Another
    /// move after a change is not pinned.
    fn caption_expressions_after_save(&mut self, st: &St, next: bool) -> Result<(), Signal> {
        if !st.borrow().field_captions_opened {
            return Ok(());
        }
        // Pinned for a Card and a ListPart (on a Document page); a Document page's own Next() after a change is not.
        let shape = {
            use al_ir::PageType;
            let facts = &self.engine.object_facts;
            let s = st.borrow();
            match (facts[s.object as usize].page_type.as_ref(), s.host.is_some()) {
                (Some(PageType::Card), false) => true,
                (Some(PageType::Other(t)), true) => t == "listpart",
                _ => false,
            }
        };
        if !next || !shape {
            al_builtins::assumptions::assume(al_builtins::assumptions::Assumption::PageOpenCaptionClassExpressions);
            return Ok(());
        }
        st.borrow_mut().field_captions_fill_first = true;
        let r = self.fill_field_caption_expressions(st);
        st.borrow_mut().field_captions_fill_first = false;
        r
    }

    /// The page shapes whose CaptionClass expression runs are pinned (corpus:"LT QD CaptionClass Areas"): a
    /// Card opened with OpenView (Page_ControlCaptions, QF_Card_Next), a List opened with OpenView, OpenEdit or by Page.Run
    /// (QF_List_OpenView, QF_List_OpenEdit, QF_List_PageRun) and a ListPart on a Card opened with OpenView (QF_ListPart_OnCard).
    fn caption_expressions_pinned(&self, st: &St) -> bool {
        use al_ir::PageType;
        let facts = &self.engine.object_facts;
        let page_type = |s: &St| facts[s.borrow().object as usize].page_type.as_ref();
        let host = st.borrow().host.as_ref().and_then(|(h, _)| h.upgrade());
        let mode = st.borrow().mode;
        match (page_type(st), host) {
            // A Card opened with OpenEdit too (QdCaptionClassAreas.al:1110-1137 QO_Card_OpenEdit, corpus bump 45).
            (Some(PageType::Card), None) => matches!(mode, PageMode::View | PageMode::Edit),
            // A Worksheet as a List (`caption_runs_like`).
            (Some(PageType::Worksheet), None) => self.caption_runs_like(st).is_some(),
            // A Document page and its ListPart opened with OpenEdit or OpenNew (QdCaptionClassAreas.al:958-1110, corpus bump 45).
            // OpenView too (corpus:"LT QD CaptionClass Areas"/SI_Doc_OpenView_GoToKey, corpus:"LT QD CaptionClass Areas"/SI_DocPart_OpenEdit_GoToRecord SI_Doc_OpenView_GoToKey `open`).
            (Some(PageType::Document), None) => matches!(mode, PageMode::View | PageMode::Edit | PageMode::New),
            (Some(PageType::List), None) => matches!(mode, PageMode::View | PageMode::Edit) && !st.borrow().modal,
            (Some(PageType::Other(t)), Some(h)) if t == "listpart" => {
                h.borrow().host.is_none()
                    && match page_type(&h) {
                        Some(PageType::Card) => h.borrow().mode == PageMode::View,
                        Some(PageType::Document) => matches!(h.borrow().mode, PageMode::Edit | PageMode::New),
                        _ => false,
                    }
            }
            _ => false,
        }
    }

    /// The FlowFields the page shows are calculated when a row loads. A temporary source row
    /// reads them from the database tables (corpus pages/TestPageRunTempRecordStoredRow_Tests.al:
    /// TempRecordFlowFieldIsCalculatedFromTheDatabase).
    pub(super) fn calc_row_flowfields(&mut self, st: &St) -> Result<(), Signal> {
        if !self.has_source(st) {
            return Ok(());
        }
        let engine = self.engine();
        let rec = self.page_rec(st);
        let table = rec.borrow().table as usize;
        let Some(def) = engine.program.objects[table].table.as_ref() else {
            return Ok(());
        };
        // A card opened for viewing does not calculate a FlowField whose control says `Visible = false`
        // (corpus:"LT CC Page Leads"/FlowField_VisibleFalse_OnOpenView, FlowField_VisibleFalse_OnOpenView: `hidden=0`). Other page types and
        // open modes are not pinned (docs/probes-needed.md): they keep calculating it, as before, because refusing them loses
        // a baseline case (corpus:"SPVP Tests"/PrecompiledHostPartSubPageViewSortsTheRows, a Base Application part with a hidden FlowField)
        // and the Microsoft pages that hide one.
        let hidden = |c: &ir::Control| matches!(c.prop("visible"), Some(ir::PropVal::Lit(v)) if v.trim().eq_ignore_ascii_case("false"));
        let view_card = st.borrow().mode == PageMode::View
            && self.engine.object_facts[st.borrow().object as usize].page_type == Some(al_ir::PageType::Card);
        let mut positions = Vec::new();
        for c in &page_of(&engine, st).controls {
            let ir::Binding::Field(p) = c.binding else { continue };
            if def.fields[p].calc.is_none() {
                continue;
            }
            if view_card && hidden(c) {
                continue;
            }
            positions.push(p);
        }
        let positions = self.leave_off_denied_flowfields(st, &rec, table, positions)?;
        if positions.is_empty() {
            return Ok(());
        }
        if !rec.borrow().temporary {
            return self.page_calc_fields(&rec, &positions);
        }
        let probe = {
            let mut p = rec.borrow().clone();
            p.temporary = false;
            p.auto_calc.clear();
            Rc::new(RefCell::new(p))
        };
        for p in positions {
            self.check_calc_field(table, p)?;
            let v = self.page_calc_value(&probe, p)?;
            rec.borrow_mut().fields[p] = v;
        }
        Ok(())
    }

    /// The one read of a row the client takes into its window, for the open and for the walk past the window
    /// (`long_view.rs`): the row's key and stored fields, then OnAfterGetRecord, then the expression columns `controls`
    /// (`row_expr_controls`) and what the row shows.
    pub(super) fn read_row_into_window(
        &mut self,
        st: &St,
        controls: Option<&[usize]>,
    ) -> Result<crate::pages::WindowRow, Signal> {
        let rec = self.page_rec(st);
        let key = self.row_key(&rec)?;
        let stored = rec.borrow().fields.to_vec();
        self.populate_window_row(st)?;
        if let Some(controls) = controls {
            self.note_row_exprs(st, key.clone(), controls)?;
        }
        let shown = rec.borrow().fields.to_vec();
        Ok(crate::pages::WindowRow { key, stored, shown })
    }

    /// Populates the current row: the control expressions, then OnAfterGetRecord.
    pub(super) fn populate_current(&mut self, st: &St) -> Result<(), Signal> {
        st.borrow_mut().dirty = false;
        self.apply_data_caption_globals(st);
        self.calc_row_flowfields(st)?;
        if !st.borrow().refresh.keeps_xrec() {
            self.set_xrec(st);
        }
        self.populate_expressions(st)?;
        self.page_trigger(st, "onaftergetrecord", vec![])?;
        self.note_tree_level(st)
    }

    /// PageType = List (a worksheet or ListPlus page with a repeater is not one; corpus
    /// corpus:"CER Tests"/Worksheet_RunModal_LookupMode).
    pub(super) fn is_list_page(&self, st: &St) -> bool {
        let object = st.borrow().object as usize;
        self.engine.object_facts[object].page_type == Some(al_ir::PageType::List)
    }

    pub(super) fn is_list(&self, st: &St) -> bool {
        let engine = self.engine();
        page_of(&engine, st)
            .controls
            .iter()
            .any(|c| c.kind == ir::ControlKind::Repeater)
    }

    pub(super) fn row_key(&self, rec: &Rec) -> Result<Vec<Value>, Signal> {
        let table = self.table(rec)?;
        Ok(table.primary_key(&rec.borrow().fields))
    }

    /// A repeater populates a window of rows at a time; a row inside the window it already
    /// holds is not populated again (corpus the file header of corpus:"AFT Expression Timing Tests":
    /// a failing row 20 of 120 fails the open, row 30 does not, and a move to row 120
    /// populates a new window). The window is 20 rows: the corpus pins it only between 20 and 24.
    pub(super) const WINDOW: usize = 20;

    pub(super) fn populate_window(&mut self, st: &St) -> Result<(), Signal> {
        // A tree with TreeInitialState = ExpandAll and row triggers reads the rows it does not show too when it opens
        // (`tree_expand_all_with_row_triggers`): the tree's cut is left out while the window is read.
        // Pinned by corpus:"LT TW Tree Expand Tests" (was assumption `tree-expand-runs-no-row-trigger`).
        if st.borrow().landing_first
            && self.tree_expand_all_with_row_triggers(st)
            && self.read_tree_rows_whole(st, |this| {
                this.populate_window_in_view(st)?;
                this.tree_open_reads_on(st)
            })?
        {
            return Ok(());
        }
        self.populate_window_in_view(st)?;
        self.var_tree_cut_after_read(st)
    }

    /// Runs `read` (a read of the client's rows) with the tree's cut left out, then splits the rows read into the ones the cut shows
    /// (`window`) and the ones it hides (`tree_hidden`). False, and `read` not run, when Rec holds no cut.
    pub(super) fn read_tree_rows_whole(
        &mut self,
        st: &St,
        read: impl FnOnce(&mut Self) -> Result<(), Signal>,
    ) -> Result<bool, Signal> {
        let rec = self.page_rec(st);
        let cut: Vec<_> = rec
            .borrow()
            .filters
            .iter()
            .filter(|f| f.group == super::open::TREE_GROUP)
            .cloned()
            .collect();
        if cut.is_empty() {
            return Ok(false);
        }
        rec.borrow_mut().filters.retain(|f| f.group != super::open::TREE_GROUP);
        let r = read(self);
        rec.borrow_mut().filters.extend(cut);
        r?;
        let level = self.tree_level_field(st)?;
        if level.is_none() && self.tree_var_slot(st).is_none() {
            return unsupported("a tree whose IndentationColumn is not an Integer field (not pinned)");
        }
        self.split_tree_window(st, level);
        Ok(true)
    }

    /// Splits the rows the client read into the ones the tree's cut shows (`window`) and the ones it hides (`tree_hidden`).
    pub(super) fn split_tree_window(&mut self, st: &St, level: Option<usize>) {
        // The rows the cut shows (`apply_tree_cut`), else the level-0 ones.
        let mut s = st.borrow_mut();
        let tree_shown = std::mem::take(&mut s.tree_shown);
        let (shown, hidden): (Vec<_>, Vec<_>) = std::mem::take(&mut s.window).into_iter().partition(|w| {
            if tree_shown.is_empty() {
                level.is_some_and(|l| matches!(w.stored.get(l), Some(Value::Integer(0))))
            } else {
                tree_shown.iter().any(|k| Self::same_key(k, &w.key))
            }
        });
        s.tree_shown = tree_shown;
        s.window = shown;
        s.tree_hidden = hidden;
    }

    fn populate_window_in_view(&mut self, st: &St) -> Result<(), Signal> {
        self.part_window_read_starts(st);
        st.borrow_mut().tree_hidden.clear();
        st.borrow_mut().window_from_start = false;
        st.borrow_mut().window_eof = false;
        st.borrow_mut().window_whole = false;
        st.borrow_mut().view_read_to_end = false;
        st.borrow_mut().window_top_unread = false;
        st.borrow_mut().moved_rec_open_partial = None;
        st.borrow_mut().read_up_from_last = ReadUpFromLast::Off;
        st.borrow_mut().opened_on_moved_rec = false;
        let rec = self.page_rec(st);
        // The rows of a page whose table holds a global filter (filter group 1) another record set: only a record that holds
        // the same filters is answered (`group1_sessions.rs` `group1_use`).
        if self.global_group1.has_tables() {
            let table = rec.borrow().table;
            if self.key_entry_page_over_empty(&rec, table) {
                al_builtins::assumptions::assume(al_builtins::assumptions::Assumption::EmptyViewOpenStampsKey);
            } else {
                self.group1_use(&rec, table, crate::group1_sessions::Group1Op::Page, &[])?;
            }
        }
        let start = self.row_key(&rec)?;
        let mut keys = Vec::new();
        let mut walked = 0;
        let mut end_reached = false;
        let opening = std::mem::take(&mut st.borrow_mut().landing_first);
        // The list opens on a row its OnOpenPage left Rec on (`open_on_rec_moved_by_onopenpage`).
        let moved_open = st.borrow().open_reads_above;
        let backwards = st.borrow_mut().read_backwards.take();
        if let Some(why) = backwards
            && self.populate_window_backwards(st, start.clone(), why)?
        {
            return Ok(());
        }
        let row_exprs = self.row_expr_controls(st);
        {
            let mut s = st.borrow_mut();
            s.reset_row_exprs(row_exprs.is_some());
        }
        for i in 0..Self::WINDOW {
            keys.push(self.read_row_into_window(st, row_exprs.as_deref().map(Vec::as_slice))?);
            if i + 1 == Self::WINDOW {
                break;
            }
            if !self.nav_next(st, 1)? {
                end_reached = true;
                break;
            }
            walked += 1;
        }
        // A view that ends inside the window: the client puts its first row back without asking
        // the page, reads it again, then asks OnNextRecord(-1) and OnFindRecord(`=`) and reads it
        // once more (corpus:"PC Reads Probe"/List_ReadsAfterEachAction and
        // FindList_OnFindRecordAndOnNextRecord, `open` of a list of 3 rows: five reads). Only the
        // count is pinned, for a table of 3 rows.
        let find_page = self.declares(st, "onnextrecord") || self.declares(st, "onfindrecord");
        let view_ended_at_open = end_reached && opening;
        // The same tail for a full window (corpus:"LT PnF Find List Moves"/FindList_Ascending_25Rows
        // `...;R20;R1;N(-1);F(=);R1;C`), for an ascending view.
        let end_reached = (end_reached || (find_page && keys.len() == Self::WINDOW)) && opening;
        if end_reached && find_page && self.declares(st, "onaftergetrecord") {
            let one_row = keys.len() < 2 && !self.temp_worksheet_last_row_open(st, keys.len());
            if moved_open && (one_row || !rec.borrow().ascending || !self.declares(st, "onaftergetcurrrecord")) {
                return unsupported(
                    "the open read of a list that serves its rows from OnNextRecord, on a row set before the open, that is the last of the view, in a descending view or without OnAfterGetCurrRecord (not pinned)",
                );
            }
            // A descending view that opens on its last row steps back over the rows above it before OnAfterGetCurrRecord
            // (corpus:"LT PnF Find List Moves"/FindList_Descending_3Rows, corpus:"LT PnF Find List Moves"/FindList_Descending_25Rows: `R1;N(1);N(-1);R2;N(-1);R3;...;F(=);R1;C`). Pinned when
            // the first row read is the last of the view; other descending opens are refused.
            if !rec.borrow().ascending && self.declares(st, "onaftergetcurrrecord") {
                if keys.len() != 1 || !self.declares(st, "onnextrecord") || st.borrow().host.is_some() {
                    return unsupported(
                        "a list that serves a descending view from OnFindRecord and OnNextRecord, with OnAfterGetCurrRecord, opening on a row that is not the last of the view (the step back is not pinned)",
                    );
                }
                return self.read_rows_up_from_the_last(st, keys);
            }
            if let Some(first) = keys.first() {
                rec.borrow_mut().fields = first.stored.clone().into();
            }
            // A view of one row is not read again before OnNextRecord(-1) (corpus:"LT AI List Navigation Order"/Next_OneRow_Nav
            // Next_OneRow_Nav `F:=><=Yes;R:R1001;N:1=0;N:-1=0`, corpus:"LT AI List Navigation Order"/Next_OneRow_NavCurr; testpage/
            // corpus:"LT AN TestPage Tests"/An11_DeleteOnlyRow `F=><>A;RA;N1>0A;N-1>0A;`); two rows are (corpus:"LT AI List Navigation Order"/Next_TwoRows_Nav).
            if keys.len() > 1 {
                self.page_trigger(st, "onaftergetrecord", vec![])?;
            }
            // After an open read that ran to the end of the view inside the window, Next on the last row asks the page
            // nothing (corpus:"LT AI List Navigation Order"/Next_TwoRows_Nav#'next2_log', corpus:"LT AI List Navigation Order"/Next_TwoRows_NavCurr#'next2_log' Next_TwoRows_Nav/_NavCurr `next2_log` empty; corpus:"LT AI List Navigation Order"/OpenOnRow_SetPositionInOnOpenPage_LastRow
            // OpenOnRow_SetPositionInOnOpenPage_LastRow).
            st.borrow_mut().view_read_to_end = view_ended_at_open && keys.len() < Self::WINDOW;
            let stepped_back = self.open_read_steps_back(st, moved_open)?;
            // On a row set before the open (a temporary Worksheet, `open_on_rec_moved_by_onopenpage`) the client reads each row
            // above it, stepping back with OnNextRecord(-1) until that answers 0, then reads the row again; the rows it holds then
            // start at the first row of the view (QrMovedTests.al:2538 QT_TempWsNext_RunModal_B
            // `O:B;R:B;N:1>C;R:C;N:1>D;R:D;N:1>D;R:B;N:-1>A;R:A;N:-1>A;R:B;R:B;C:B;`, :2554 _BB_Between, :2586
            // QT_TempWsFind_RunModal_B `...;N:-1>A;R:B;F:=>B;R:B;C:B;`).
            let mut above = Vec::new();
            if moved_open {
                if !stepped_back {
                    return unsupported(
                        "the open read of a list that serves its rows from OnNextRecord, on a row set before the open that is the first of the view (not pinned)",
                    );
                }
                loop {
                    if above.len() + keys.len() >= Self::WINDOW {
                        return unsupported(
                            "the open read of a list on a row set before the open, with more rows than a window holds (not pinned)",
                        );
                    }
                    let key = self.row_key(&rec)?;
                    let stored = rec.borrow().fields.to_vec();
                    self.populate_current(st)?;
                    above.push(crate::pages::WindowRow {
                        key,
                        stored,
                        shown: rec.borrow().fields.to_vec(),
                    });
                    if !self.nav_next(st, -1)? {
                        break;
                    }
                }
                rec.borrow_mut().fields = keys[0].stored.clone().into();
                self.populate_current(st)?;
                keys[0].shown = rec.borrow().fields.to_vec();
                above.reverse();
            }
            // The closing OnFindRecord(`=`) and its read belong to the OnAfterGetCurrRecord that follows; a
            // list without that trigger ends after OnNextRecord(-1) when that answers 0 (corpus:"LT F3 List Cursor"/Nav_TwelveRows_OpenLastPreviousFirstNext
            // Nav_TwelveRows_OpenLastPreviousFirstNext `open`, a list of 12 rows with OnFindRecord, OnNextRecord and
            // OnAfterGetRecord; corpus:"LT AI List Paging Order"/Paging_Open_Nav, 25 rows: the same end after
            // a full window; corpus:"LT F3 Part Reads"/FilterView_OneHost_OpenAndMoves, a part of 3 rows).
            let with_current = self.declares(st, "onaftergetcurrrecord");
            let reread = with_current;
            if !with_current && stepped_back {
                // A full window and rows before its first one ends the same way, no OnFindRecord('=') and no read of the first
                // row again (corpus:"LT AI List Paging Order"/PageRun_RecordOnTenthOfForty_Nav, corpus:"LT AI List Paging Order"/OpenOnRow_TenthOfForty_Pos:
                // `...;R:R1029;R:R1010;N:-1=-1;R:R1009;...;R:R1001;N:-1=0`).
                let full = keys.len() >= Self::WINDOW;
                return self.read_rows_before_the_first(st, keys, full);
            }
            if reread && self.declares(st, "onfindrecord") {
                self.nav_find(st, "=")?;
            }
            if let Some(row) = keys.first() {
                rec.borrow_mut().fields = row.shown.clone().into();
                self.set_xrec_fields(st, row.stored.clone());
            }
            above.extend(keys);
            st.borrow_mut().window = above;
            if reread {
                self.page_trigger(st, "onaftergetrecord", vec![])?;
            }
            if reread && self.temp_worksheet_next_in_key(st) {
                self.page_trigger(st, "onaftergetrecord", vec![])?;
                let at = (rec.borrow().key, rec.borrow().ascending);
                st.borrow_mut().reads_once_more_in = Some(at);
            }
            return Ok(());
        }
        if opening && walked == 0 && end_reached && !moved_open && self.opens_on_the_last_row_reading_up(st)? {
            return self.read_rows_up_from_the_landed_last_row(st, keys, start);
        }
        // Back on the row the cursor is on. A page that serves its rows from triggers steps back
        // through them: the row is not necessarily in the table.
        if self.declares(st, "onnextrecord") || self.declares(st, "onfindrecord") {
            let no_row_triggers = !self.declares(st, "onaftergetrecord") && !self.declares(st, "onaftergetcurrrecord");
            if no_row_triggers
                && view_ended_at_open
                && walked == 0
                && !rec.borrow().ascending
                && self.filtered_find_list_without_row_triggers(st)
            {
                // A List with OnFindRecord, a descending filtered SourceTableView and no row trigger that opens on the last row of
                // its view steps back over the rows above it, with OnNextRecord(-1) until that answers 0 when the page declares
                // it, else without asking the page; the rows it holds then start at the first row of the view and the cursor
                // stays on the row it opened on (corpus:"LT PnF Find List Moves"/QV_DescKind_FindNext_Moves
                // `open = 1|F(=><)=Yes:1;N(1)=0:1;N(-1)=-1:3;N(-1)=-1:5;N(-1)=0:5;`, `01_first = Yes|5|`; corpus:"LT PnF Find List Moves"/QV_DescKind_FindOnly_Moves
                // QV_DescKind_FindOnly_Moves, the same rows with an empty log). A view of one row: one OnNextRecord(-1) that answers 0
                // (PnF06FindListMoves.al:1185 RK_DescKind_FindNext_1Rows `open = 1|F(=><)=Yes:1;N(1)=0:1;N(-1)=0:1;`, :1072
                // RK_DescKind_Find_1Rows, AL Runner issue 5738). The step back stops after a window of 20 rows above the row it opened
                // on and asks no more (RK_DescKind_FindNext_21Rows, _25Rows `open` ends with `N(-1)=-1:41;`, _20Rows with
                // `N(-1)=-1:39;N(-1)=0:39;`); First reads the rest (`first_above_the_find_list_window`).
                let mut above = Vec::new();
                let mut top_unread = false;
                while self.nav_next(st, -1)? {
                    let key = self.row_key(&rec)?;
                    let stored = rec.borrow().fields.to_vec();
                    self.populate_current(st)?;
                    above.push(crate::pages::WindowRow {
                        key,
                        stored,
                        shown: rec.borrow().fields.to_vec(),
                    });
                    if above.len() == Self::WINDOW {
                        top_unread = true;
                        break;
                    }
                }
                above.reverse();
                if let Some(row) = keys.first() {
                    rec.borrow_mut().fields = row.shown.clone().into();
                    self.set_xrec_fields(st, row.stored.clone());
                }
                above.extend(keys);
                st.borrow_mut().window = above;
                // The open read ran to the end of the view: Next on the last row asks the page nothing (corpus:"LT PnF Find List Moves":
                // QV_DescKind_FindNext_Moves `04_next_end = No|1|`).
                st.borrow_mut().view_read_to_end = true;
                st.borrow_mut().window_whole = !top_unread;
                st.borrow_mut().window_top_unread = top_unread;
                return Ok(());
            }
            // An ascending find list without row triggers whose view ends inside the window, also a view of one row: the same
            // probe, and the moves then ask the page nothing, Next on the last row included (misc/lt-probes-needed-6/
            // PnF06FindListMoves.al:1857, :1873 RK_Asc_FindNext_1Rows `open = 1|F(=><)=Yes:1;N(1)=0:1;N(-1)=0:1;`, _5Rows
            // `walk = 2,3,4,5,end:5`; :1409, :1425 RK_AscKind_FindNext_1Rows, _5Rows; :1745 RK_Asc_Find_1Rows).
            let ascending_find_list_ended = no_row_triggers
                && view_ended_at_open
                && keys.len() < Self::WINDOW
                && rec.borrow().ascending
                && self.filtered_find_list_without_row_triggers(st);
            if no_row_triggers && (walked > 0 || ascending_find_list_ended) {
                // A find page with no row trigger puts its first row back and probes once (corpus:"LT ListRows OpenNone":
                // OpenView_FindNext5Rows_ReadsAtOpen `F0;N2;N3;N4;N5;N5;N1`, _FindNext30Rows `...;N20;N1`).
                // The client puts its first row back and asks OnNextRecord(-1) once, which answers 0 there.
                if let Some(first) = keys.first() {
                    rec.borrow_mut().fields = first.stored.clone().into();
                }
                self.nav_next(st, -1)?;
                if ascending_find_list_ended {
                    st.borrow_mut().view_read_to_end = true;
                }
            } else {
                for _ in 0..walked {
                    if !self.nav_next(st, -1)? {
                        return unsupported("OnNextRecord did not step back over the rows it served");
                    }
                }
            }
        } else {
            self.ret_used = true;
            self.record_op(RecordOp::Get, &rec, &mut start.clone())?;
        }
        // The row buffer the page keeps for the row it stands on is what OnAfterGetRecord left.
        if let Some(row) = keys.first() {
            rec.borrow_mut().fields = row.shown.clone().into();
            self.set_xrec_fields(st, row.stored.clone());
        }
        st.borrow_mut().window = keys;
        // The row the cursor stands on is read once more after the window: a list of 60 rows
        // raises OnAfterGetRecord 21 times when it opens, rows 1 to 20 and then row 1 again
        // (corpus:"Probe TestPage Contracts"/Initialize, corpus:"Probe TestPage Contracts"/CountOf, corpus:"Probe TestPage Contracts"/TestPage_List_OpenReads21Rows).
        // A view of one row needs no repositioning read: the window ends on the row the cursor stands on (misc/
        // corpus:"LT PnG New Record"/HandedRecordWithOnlyPrimaryKeyValue, one row read twice, against HandedRecordNoFilters,
        // two rows read four times).
        // A list without OnAfterGetCurrRecord reads one row more, not two: the window and row 1 again, whether the view ends inside the
        // window or not (corpus:"LT ListRows OpenAG"/OpenView_OnlyRec5Rows_ReadsAtOpen `1-5,1`,
        // OpenView_OnlyRec30Rows_ReadsAtOpen `1-20,1`; with both triggers: `1-5,1,1` then the current-record read).
        let agcr = self.declares(st, "onaftergetcurrrecord");
        let single = !agcr && !self.reads_as_part(st) && end_reached;
        // A view of one row without OnAfterGetCurrRecord is read once, on a page and in a part (pages/list-order/
        // corpus:"LT AI List Navigation Order"/Next_OneRow_Plain#'open' Next_OneRow_Plain `open` = `R:R1001`; corpus:"LT PartView Filter"/OpenView_GreaterThanTenView_ReadsAtOpen,
        // corpus:"LT PartView Filter"/OpenEdit_GreaterThanTenView_ReadsAtOpen#'open-ConstTen' `open-ConstTen` = `AGR(H1/10)` once).
        let one_row_read_once = walked == 0 && !agcr && end_reached;
        if (walked > 0 || self.reads_as_part(st)) && !single && !one_row_read_once {
            self.page_trigger(st, "onaftergetrecord", vec![])?;
        }
        if std::mem::take(&mut st.borrow_mut().open_reads_above) {
            self.read_rows_above_the_moved_rec(st, start.clone(), end_reached)?;
        }
        // A part with OnAfterGetCurrRecord whose view ends inside the window reads its first row twice more, as a list does
        // (corpus:"LT AN TestPage Tests"/An02_Part_ConstLink_FiveRows, corpus:"LT AN TestPage Tests"/An02_Part_FieldLink_FiveRows An02_Part_ConstLink_FiveRows, _FieldLink_FiveRows:
        // `P.R10;...;P.R50;P.R10;P.R10;P.C10`); with one row once (corpus:"LT AN TestPage Tests"/An02_Part_ConstLink_OneRow, corpus:"LT AN TestPage Tests"/An02_Part_FieldLink_OneRow `P.R10;P.R10;P.C10`).
        if st.borrow().host.is_some() && agcr && end_reached && walked > 0 {
            self.page_trigger(st, "onaftergetrecord", vec![])?;
        }
        // A list that declares OnAfterGetCurrRecord reads its first row once more before that trigger, whatever its length, and so
        // does a list whose view ends inside the window; a part does not (corpus:"LT PnG Part Triggers":
        // OpenOrderOfHostAndPart: two rows read as 10000, 20000 and 10000; corpus:"W1 Nav Tests"/GoToKey_List_FiftyRows_RowsReadByAFarJump
        // `open`: rows 1 to 20, row 1, row 1). A list without the trigger reads 21 times: corpus:"Probe TestPage Contracts":
        // TestPage_List_OpenReads21Rows.
        if (end_reached || (opening && self.declares(st, "onaftergetcurrrecord")))
            && !self.reads_as_part(st)
            && !one_row_read_once
            && !st.borrow().lookup_left.next_plain()
        {
            self.page_trigger(st, "onaftergetrecord", vec![])?;
        }
        // In a key other than the primary key each row is read once more than in the primary key (`reads_once_more_in_its_key`);
        // the reads of a refill of the window there are not pinned (the pinned moves and the refresh after an action do not
        // refill it: corpus:"LT SG List Key Moves", corpus bump PR 738).
        if !opening && self.still_reads_once_more(st) {
            return unsupported(
                "a refill of the rows of a list in a key other than the primary key (its reads are not pinned)",
            );
        }
        // A refill from the first row (a TestPage filter change) after such an open reads the same: the window, then the first row
        // three times before OnAfterGetCurrRecord (pages/onopenpage-moves-rec/SuRefillKey.al:299 Name_Filter_Refill `filter`
        // `4:R4;R2;R3;R4;R4;R4;C4;` against :409 Id_Filter_Refill `2:R2;R3;R4;R2;R2;C2;`; corpus:"LT SY Key Moves Tests"/Name_FilterMoves).
        // A view of one row and one of more rows than a window holds read the same: the window from the first row of the view,
        // then that row three more times (corpus master 97c29f86, pages/list-refill-key-order/Y17RefillKey.al:341 Refill_Desc_OneRow
        // `10:R10;R10;R10;C10;`, :364 Refill_Desc_MoreThanWindow `29:R29;R28;...;R7;R29;R29;R29;C29;`, :392 and :415 ascending,
        // :443 and :466 a Worksheet keyed in OnOpenPage, :311 Refill_Desc_ManyThenOne the Customer Ledger Entries path).
        let refill_in_key = opening && !st.borrow().open_read && self.still_reads_once_more(st);
        if refill_in_key {
            self.page_trigger(st, "onaftergetrecord", vec![])?;
        } else if opening && st.borrow().open_read && self.reads_once_more_in_its_key(st) {
            // The rows above a row OnOpenPage left Rec on count (corpus:"LT QR Moved Tests" QS_KeyAsc_List_FindLast, Rec on the last row:
            // `O:A;R:A;R:A;R:B;R:C;R:D;R:A;R:A;R:A;C:A;`).
            let pinned = end_reached && st.borrow().window.len() >= 2;
            if !pinned && moved_open {
                // A list on the row OnOpenPage left Rec on, in such a key, whose view has one row or more than a window: not pinned.
                return unsupported(
                    "the open read of a list on the row its OnOpenPage left Rec on, in a key other than the primary key, with one row or more rows than a window holds (not pinned)",
                );
            }
            // A view of one row and one of more rows than a window holds read the row once more too (corpus:"LT SG List Key Moves"
            // SG_Key_OneRow_Open `open` = `R:A;R:A;R:A;C:A;`, SG_Key_ThirtyRows_Moves `open`: the window, then R30 three times).
            self.page_trigger(st, "onaftergetrecord", vec![])?;
            let rec = self.page_rec(st);
            let at = (rec.borrow().key, rec.borrow().ascending);
            st.borrow_mut().reads_once_more_in = Some(at);
        }
        Ok(())
    }

    /// Whether the open read of the list is the one `read_rows_up_from_the_landed_last_row` models: a modal list (Page.RunModal with a
    /// record) without OnFindRecord and OnNextRecord, with OnAfterGetRecord and OnAfterGetCurrRecord, in a key other than the
    /// primary key, descending, that landed on the last row of its view with rows above it.
    fn opens_on_the_last_row_reading_up(&mut self, st: &St) -> Result<bool, Signal> {
        if !st.borrow().modal || !st.borrow().open_read || !self.reads_once_more_in_its_key(st) {
            return Ok(false);
        }
        let rec = self.page_rec(st);
        if rec.borrow().ascending {
            return Ok(false);
        }
        let probe = Rc::new(RefCell::new(rec.borrow().clone()));
        self.ret_used = true;
        Ok(matches!(self.record_op(RecordOp::Next, &probe, &mut [Value::Integer(-1)])?, Value::Integer(n) if n != 0))
    }

    /// The open read of a modal list in a key other than the primary key, descending, with OnAfterGetRecord and
    /// OnAfterGetCurrRecord, that lands on the last row of its view (a blank record handed to Page.RunModal, `=><`): the client
    /// reads that row and then the rows above it, up to 20, then the row three times before OnAfterGetCurrRecord (corpus master
    /// 930653fe, corpus:"LT WD Modal GoToKey Desc"/WD_ModalGoToKey_Descending_Last `opening log`
    /// `R:D01,R:D02,...,R:D21,R:D01,R:D01,R:D01,C:D01` for 30 rows, corpus:"LT WD Modal GoToKey Desc"/WD_ModalGoToKey_Descending_FiveRows `R:D01,...,R:D05,
    /// R:D01,R:D01,R:D01,C:D01`; al-runner issue 6363). The client then holds those rows, the cursor on the last one.
    fn read_rows_up_from_the_landed_last_row(
        &mut self,
        st: &St,
        mut keys: Vec<crate::pages::WindowRow>,
        start: Vec<Value>,
    ) -> Result<(), Signal> {
        let rec = self.page_rec(st);
        let mut above = Vec::new();
        while above.len() < Self::WINDOW && self.nav_next(st, -1)? {
            let key = self.row_key(&rec)?;
            let stored = rec.borrow().fields.to_vec();
            self.populate_current(st)?;
            above.push(crate::pages::WindowRow {
                key,
                stored,
                shown: rec.borrow().fields.to_vec(),
            });
        }
        self.ret_used = true;
        self.record_op(RecordOp::Get, &rec, &mut start.clone())?;
        for _ in 0..3 {
            self.page_trigger(st, "onaftergetrecord", vec![])?;
        }
        let shown = rec.borrow().fields.clone();
        let stored = keys[0].stored.clone();
        keys[0].shown = shown.into_vec();
        self.set_xrec_fields(st, stored);
        above.reverse();
        above.extend(keys);
        let at = (rec.borrow().key, rec.borrow().ascending);
        let mut s = st.borrow_mut();
        s.window = above;
        s.reads_once_more_in = Some(at);
        s.read_up_from_last = ReadUpFromLast::Opened;
        Ok(())
    }

    /// The open read of a descending find list with OnAfterGetCurrRecord whose first row read is the last of the view: the client
    /// asks OnNextRecord(-1) and reads each row above, at most a window of 20 (no OnNextRecord(-1) after the 20th), then reads the
    /// row it opened on, asks OnFindRecord(`=`) and reads it again; OnAfterGetCurrRecord follows (misc/lt-probes-needed-6/
    /// corpus:"LT PnF Find List Moves"/FindList_Descending_3Rows `F(=><);R1;N(1);N(-1);R2;N(-1);R3;N(-1);R1;F(=);R1;C`, corpus:"LT PnF Find List Moves"/FindList_Descending_25Rows
    /// _25Rows `...;R20;N(-1);R21;R1;F(=);R1;C`). The window holds the rows in client order, the cursor on its last row.
    fn read_rows_up_from_the_last(&mut self, st: &St, forward: Vec<crate::pages::WindowRow>) -> Result<(), Signal> {
        let rec = self.page_rec(st);
        let mut above = Vec::new();
        let mut whole = true;
        if self.nav_next(st, -1)? {
            loop {
                let key = self.row_key(&rec)?;
                let stored = rec.borrow().fields.to_vec();
                self.populate_current(st)?;
                above.push(crate::pages::WindowRow {
                    key,
                    stored,
                    shown: rec.borrow().fields.to_vec(),
                });
                if above.len() == Self::WINDOW {
                    whole = false;
                    break;
                }
                if !self.nav_next(st, -1)? {
                    break;
                }
            }
        }
        let first = forward[0].clone();
        rec.borrow_mut().fields = first.stored.clone().into();
        // A view of one row: nothing above it, so the row is not read again before `=` (corpus:"LT PnF Find List Moves"/PW_FindList_Descending_1Rows
        // PW_FindList_Descending_1Rows `F(=><);R1;N(1);N(-1);F(=);R1;C`; two rows read it again, corpus:"LT PnF Find List Moves"/PW_FindList_Descending_2Rows).
        if !above.is_empty() {
            self.populate_current(st)?;
        }
        self.nav_find(st, "=")?;
        above.reverse();
        above.extend(forward);
        {
            let mut s = st.borrow_mut();
            s.window = above;
            s.window_read_up = true;
            s.window_whole = whole;
            s.view_read_to_end = true;
        }
        self.page_trigger(st, "onaftergetrecord", vec![])?;
        let shown = rec.borrow().fields.clone();
        let mut s = st.borrow_mut();
        if let Some(last) = s.window.last_mut() {
            last.shown = shown.into_vec();
        }
        drop(s);
        self.set_xrec_fields(st, first.stored);
        Ok(())
    }

    /// `First` on a descending find list whose window was read up from its last row (see `read_rows_up_from_the_last`) and
    /// holds a full block: the client reads the top row it holds again, then asks OnNextRecord(-1) and reads each row above until
    /// it answers 0, asks OnFindRecord(`=`) for the top row and reads it again (testpage/PnF06FindListMoves.al:318
    /// FindList_Descending_25Rows `desc25_first` = `R21;N(-1);R22;...;R25;N(-1);F(=);R25;C`). When there is no row above, the top
    /// row is read once more before `=` (:404 PW_FindList_Descending_21Rows `desc21_first` = `R21;N(-1);R21;F(=);R21;C`). A second
    /// full block is refused.
    fn first_above_the_window(&mut self, st: &St) -> Result<Option<bool>, Signal> {
        let before = self.xrec_before_move(st);
        let rec = self.page_rec(st);
        let top = st.borrow().window[0].stored.clone();
        rec.borrow_mut().fields = top.into();
        self.populate_current(st)?;
        let mut new_rows = Vec::new();
        while self.nav_next(st, -1)? {
            let key = self.row_key(&rec)?;
            let stored = rec.borrow().fields.to_vec();
            self.populate_current(st)?;
            new_rows.push(crate::pages::WindowRow {
                key,
                stored,
                shown: rec.borrow().fields.to_vec(),
            });
            if new_rows.len() == Self::WINDOW {
                return unsupported(
                    "First on a descending list with a second full block of rows above the window (not pinned)",
                );
            }
        }
        if new_rows.is_empty() {
            self.populate_current(st)?;
        }
        new_rows.reverse();
        {
            let mut s = st.borrow_mut();
            new_rows.append(&mut s.window);
            s.window = new_rows;
            s.window_whole = true;
        }
        self.nav_find(st, "=")?;
        self.populate_current(st)?;
        let shown = rec.borrow().fields.clone();
        if let Some(w) = st.borrow_mut().window.first_mut() {
            w.shown = shown.into_vec();
        }
        self.current_record_trigger(st, before)?;
        Ok(Some(true))
    }

    /// `First` on a descending find list without row triggers whose open read stopped a full window above the row it opened on
    /// (`PageState::window_top_unread`): the client steps on up from the top row it holds, with OnNextRecord(-1) when the page
    /// declares it, until that answers 0, and asks the page nothing else (testpage/PnF06FindListMoves.al:1248
    /// RK_DescKind_FindNext_25Rows `first = Yes|49|N(-1)=-1:43;N(-1)=-1:45;N(-1)=-1:47;N(-1)=-1:49;N(-1)=0:49;`, _21Rows
    /// `first = Yes|41|N(-1)=0:41;`; :1137 RK_DescKind_Find_25Rows `first = Yes|49|`, AL Runner issue 5739). The walk, Last and the
    /// walk back then ask nothing. A second full window above is not pinned.
    fn first_above_the_find_list_window(&mut self, st: &St) -> Result<bool, Signal> {
        let rec = self.page_rec(st);
        let top = st.borrow().window[0].stored.clone();
        rec.borrow_mut().fields = top.into();
        let mut new_rows = Vec::new();
        while self.nav_next(st, -1)? {
            if new_rows.len() == Self::WINDOW {
                return unsupported(
                    "First on a descending find list with a second full window of rows above the open read (not pinned)",
                );
            }
            let key = self.row_key(&rec)?;
            let stored = rec.borrow().fields.to_vec();
            self.populate_current(st)?;
            new_rows.push(crate::pages::WindowRow {
                key,
                stored,
                shown: rec.borrow().fields.to_vec(),
            });
        }
        new_rows.reverse();
        let mut s = st.borrow_mut();
        new_rows.append(&mut s.window);
        s.window = new_rows;
        s.window_whole = true;
        s.window_top_unread = false;
        let shown = s.window[0].shown.clone();
        let stored = s.window[0].stored.clone();
        drop(s);
        rec.borrow_mut().fields = shown.into();
        self.set_xrec_fields(st, stored);
        Ok(true)
    }

    /// The end of the open read of a list with OnFindRecord, OnNextRecord and OnAfterGetRecord (no OnAfterGetCurrRecord) whose
    /// view ended inside the window and whose OnNextRecord(-1) from the first row read answered a step: the client reads each
    /// row it steps back to and asks OnNextRecord(-1) again until it answers 0; the cursor stays on the row read first, and the
    /// rows the client holds now start at the first row of the view (corpus:"LT AI List Navigation Order"/OpenOnRow_SetPositionInOnOpenPage
    /// OpenOnRow_SetPositionInOnOpenPage `...;R:R1006;N:1=0;R:R1004;N:-1=-1;R:R1003;N:-1=-1;R:R1002;N:-1=-1;R:R1001;N:-1=0`,
    /// `current` R1004, `first_log` empty). `forward` holds the rows read from the cursor on. Pinned for a page of its own with 6
    /// rows; a part, and more rows than a window in all, are refused.
    ///
    /// `full`: the first window was full. A page of its own and a part step back the same way over the rows above it
    /// (corpus:"LT AI List Paging Order"/PageRun_RecordOnTenthOfForty_Nav, corpus:"LT AI List Paging Order"/OpenOnRow_TenthOfForty_Pos: 20 rows from R1010, 9 rows
    /// above; corpus:"LT PnF Find List Moves"/SF_DayHost_RunWithFilter_OpensPart). A step back that reaches a window of rows
    /// above stops there and asks no more: pinned for a page of its own (corpus:"LT AI List Paging Order"/PageRun_RecordOnThirtiethOfSixty_Nav,
    /// `open` ends `N:-1=-1;R:R1010`), not for a part (assumption list-open-full-window-rows-before, corpus PR 1823
    /// WD_DayHost_RunModal_PartOpensOnDayThirty_StepsBackTwentyRows). Moves on the rows it then holds: `held_above.rs`.
    fn read_rows_before_the_first(
        &mut self,
        st: &St,
        forward: Vec<crate::pages::WindowRow>,
        full: bool,
    ) -> Result<(), Signal> {
        // A ListPart with a full first window reads as a page of its own (corpus:"LT PnF Find List Moves"/SF_DayHost_RunWithFilter_OpensPart
        // SF_DayHost_RunWithFilter_OpensPart; al-runner issue 5887); so does the read of a part's refill from its host's control,
        // whatever its window (`part_refill_from_host.rs`).
        let refill = matches!(
            st.borrow().host_refill,
            crate::pages::part_refill_from_host::HostRefill::Reading
        );
        if st.borrow().host.is_some() && !full && !refill {
            return unsupported(
                "the open read of a part with OnFindRecord and OnNextRecord that has rows before the first one read (not pinned)",
            );
        }
        let rec = self.page_rec(st);
        let mut before = Vec::new();
        let mut stopped = false;
        loop {
            if !full && !refill && before.len() + forward.len() >= Self::WINDOW {
                return unsupported(
                    "the open read of a list that steps back over more rows than a window holds (not pinned)",
                );
            }
            let key = self.row_key(&rec)?;
            let stored = rec.borrow().fields.to_vec();
            self.populate_current(st)?;
            before.push(crate::pages::WindowRow {
                key,
                stored,
                shown: rec.borrow().fields.to_vec(),
            });
            // The refill's step back stops there after a short first window too (PartRefillFromHostVariable.al
            // RunModal_LengthTwoOnDayHundredOf120_FewRowsAfterFullWindowBefore: 10 rows, then 20 back, `...;R61;`).
            if (full || refill) && before.len() == Self::WINDOW {
                if st.borrow().host.is_some() && !refill {
                    al_builtins::assumptions::assume(
                        al_builtins::assumptions::Assumption::ListOpenFullWindowRowsBefore,
                    );
                }
                stopped = true;
                break;
            }
            if !self.nav_next(st, -1)? {
                break;
            }
        }
        before.reverse();
        let first = forward[0].clone();
        rec.borrow_mut().fields = first.shown.into();
        self.set_xrec_fields(st, first.stored);
        before.extend(forward);
        let mut s = st.borrow_mut();
        let triggers_at_open = s.triggers_run;
        s.window_held_above = full.then_some(HeldAbove {
            rows: before.len(),
            stopped,
            triggers_at_open,
            stepped_up: false,
            at_end: false,
            top_read_last: true,
            previous_on_top_row: None,
            update_asked: false,
        });
        s.window = before;
        Ok(())
    }

    /// A GoToKey that goes past the rows a list has read reads on in blocks: the last two rows of the
    /// block before, then 20 new rows (fewer at the end of the view). The cursor stands on the first
    /// unread row `X` and the window holds every row before it. Returns whether the block was full, the key
    /// of its last row, and leaves the cursor on `X` again with the whole block in the window.
    /// Pinned on a real service tier by corpus:"Probe Page Window"/List_Window_AfterGoToKeyOutsideTheRowsRead
    /// (List_Window_AfterGoToKeyOutsideTheRowsRead), corpus:"Probe Page Window"/List_Window_SmallTable (List_Window_SmallTable) and
    /// corpus:"Probe TestPage Contracts"/TestPage_List_Window_IsRepopulatedAroundAGoToKeyOutsideIt.
    pub(super) fn read_window_block(&mut self, st: &St) -> Result<(bool, Vec<Value>), Signal> {
        let rec = self.page_rec(st);
        let start = self.row_key(&rec)?;
        let prefix = st.borrow().window.len().min(2);
        let trigger_rows = self.declares(st, "onnextrecord") || self.declares(st, "onfindrecord");
        if prefix > 0 && !self.nav_next(st, -(prefix as i32))? {
            return unsupported("a list that cannot step back over the rows it has read");
        }
        let mut walked = 0usize;
        let mut new_rows = 0usize;
        let mut last_key = start.clone();
        for i in 0..prefix + Self::WINDOW {
            let key = self.row_key(&rec)?;
            let stored = rec.borrow().fields.to_vec();
            self.populate_current(st)?;
            let row = crate::pages::WindowRow {
                key: key.clone(),
                stored,
                shown: rec.borrow().fields.to_vec(),
            };
            {
                let mut s = st.borrow_mut();
                match s.window.iter().position(|w| Self::same_key(&w.key, &key)) {
                    Some(at) => s.window[at] = row,
                    None => s.window.push(row),
                }
            }
            if i >= prefix {
                new_rows += 1;
                last_key = key;
            }
            if i + 1 == prefix + Self::WINDOW {
                break;
            }
            if !self.nav_next(st, 1)? {
                break;
            }
            walked += 1;
        }
        // Back on `X`, which is `prefix` rows into the walk.
        if trigger_rows {
            for _ in prefix..walked {
                if !self.nav_next(st, -1)? {
                    return unsupported("OnNextRecord did not step back over the rows it served");
                }
            }
        } else {
            self.ret_used = true;
            self.record_op(RecordOp::Get, &rec, &mut start.clone())?;
        }
        Ok((new_rows == Self::WINDOW, last_key))
    }

    /// The last two rows of the window are read once more: what a read that reached the end of the view
    /// does (corpus:"Probe Page Window"/List_Window_AfterGoToKeyOutsideTheRowsRead, corpus:"Probe TestPage Contracts"/TestPage_List_Window_IsRepopulatedAroundAGoToKeyOutsideIt).
    /// The cursor is on the last row of the view and stays there.
    pub(super) fn reread_last_rows(&mut self, st: &St) -> Result<(), Signal> {
        let rec = self.page_rec(st);
        let n = st.borrow().window.len();
        if n >= 2 {
            if !self.nav_next(st, -1)? {
                return unsupported("a list that cannot step back over its last row");
            }
            self.populate_current(st)?;
            self.nav_next(st, 1)?;
        }
        self.populate_current(st)?;
        let _ = rec;
        st.borrow_mut().window_eof = true;
        Ok(())
    }

    pub(super) fn in_window(&self, st: &St, key: &[Value]) -> bool {
        st.borrow().window.iter().any(|k| Self::same_key(&k.key, key))
    }

    pub(super) fn same_key(a: &[Value], b: &[Value]) -> bool {
        state::same_key(a, b)
    }

    /// The cursor has landed on a stored row: populate it as the page type does, then
    /// OnAfterGetCurrRecord.
    pub(super) fn arrive(&mut self, st: &St) -> Result<(), Signal> {
        let before = self.xrec_before_move(st);
        // A stored row is not the started record the cursor may have left (corpus
        // corpus:"ONPL Tests"/OpenNew_LinesInsertedInCode_LastThenWriteLandsOnTheLastLine).
        st.borrow_mut().draft = false;
        st.borrow_mut().stale = false;
        if self.is_list(st) {
            let key = self.row_key(&self.page_rec(st))?;
            if !self.in_window(st, &key) {
                self.populate_window(st)?;
            } else {
                // A row of the window shows the buffer OnAfterGetRecord left, as long as the stored
                // row is still the one that buffer was made from.
                let rec = self.page_rec(st);
                let row = st
                    .borrow()
                    .window
                    .iter()
                    .find(|w| Self::same_key(&w.key, &key))
                    .filter(|w| Self::same_values(&w.stored, &rec.borrow().fields))
                    .cloned();
                match row {
                    Some(w) => {
                        rec.borrow_mut().fields = w.shown.into();
                        self.set_xrec_fields(st, w.stored);
                    }
                    None => self.set_xrec(st),
                }
            }
        } else {
            self.populate_current(st)?;
        }
        self.current_record_trigger(st, before)
    }

    /// The xRec the page holds before a move: the row the cursor stood on.
    pub(super) fn xrec_before_move(&self, st: &St) -> Option<Vec<Value>> {
        (self.has_source(st) && st.borrow().instance.is_some()).then(|| self.page_xrec_fields(st))
    }

    /// OnAfterGetCurrRecord sees as xRec the row the cursor came from (a move from row 1 to row 2 logs `AGCR(R2, R1)`, the first
    /// row of an opened page has a blank xRec); once it has run xRec is the row itself (corpus:"LT PnG GoTo Scan":
    /// GoToKeyFromTheFirstRow).
    pub(super) fn current_record_trigger(&mut self, st: &St, before: Option<Vec<Value>>) -> Result<(), Signal> {
        if let Some(prev) = before {
            self.set_xrec_fields(st, prev);
        }
        let r = self.page_trigger(st, "onaftergetcurrrecord", vec![]);
        self.set_xrec(st);
        r?;
        self.page_event(st, "onaftergetcurrrecordevent", None, None)?;
        Ok(())
    }

    /// Moves the cursor; the Boolean the move methods return.
    pub(super) fn page_move(&mut self, st: &St, how: PageMethod) -> Result<Value, Signal> {
        // A second Last on the row a Last of a long list ended on: Yes, the same row and column, nothing read (probe cells
        // LastOnLongListStepsAfterLast.al: 21, 30, 39, 40 and 41 rows, with and without function columns).
        if how == PageMethod::Last && st.borrow().on_walked_last {
            al_builtins::assumptions::assume(al_builtins::assumptions::Assumption::LastLongListCode);
            return Ok(Value::Boolean(true));
        }
        let result_used = self.ret_used;
        if !(how == PageMethod::Next || how == PageMethod::Previous && st.borrow().cursor == Cursor::NewLine) {
            st.borrow_mut().refreshed_after_gone_move = false;
        }
        if let Some(answer) = self.move_after_refused_save(st, how)? {
            return Ok(answer);
        }
        if !self.has_source(st) {
            return self.no_source_move(st, how, result_used);
        }
        if let Some(moved) = self.move_off_untouched_new_line(st, how)? {
            return Ok(Value::Boolean(moved));
        }
        if self.open_new_list_untouched(st) {
            return self.move_on_open_new_list(how);
        }
        if st.borrow().read_up_from_last != ReadUpFromLast::Off {
            return unsupported(format!(
                "{how}() on a list that opened on the last row of its descending view in a key other than the primary key (not pinned)"
            ));
        }
        // A list opened for view over an empty view holds no row: First answers No and reads nothing, also after the test stored a
        // row the view admits (corpus:"LT PnG Show Row"/QG_ViewEmptyList_RowStoredByTest_ThenFirst `first` No,
        // `first_no` and `first_log` empty; corpus:"W1 Show Row Tests"/FilteredList_InsertedRowTheViewHides). An action shows the row
        // (`empty_page_after_action`). The other moves are not pinned there.
        let empty_view_list = {
            let s = st.borrow();
            s.open
                && s.cursor == Cursor::None
                && s.mode == PageMode::View
                && s.window.is_empty()
                && s.host.is_none()
                && s.parts.is_empty()
        } && self.is_list(st)
            && !self.declares(st, "onfindrecord")
            && !self.declares(st, "onnextrecord");
        if empty_view_list && how == PageMethod::First {
            return Ok(Value::Boolean(false));
        }
        if let Some(answer) = self.end_move_without_read(st, how)? {
            return Ok(Value::Boolean(answer));
        }
        let answer_used = self.ret_used;
        // A list row whose OnValidate refused an entry: Next() raises nothing, runs no OnModify and stores nothing of the row
        // (testpage/PwCloseRevalidate.al:270 PW_List_RefusedOnValidate_ThenNext_ThenClose). Where the cursor lands
        // and what Next() answers are not pinned, and neither are the other moves.
        let refused_entry = {
            let s = st.borrow();
            !s.trigger_errors.is_empty() && !s.errors.is_empty() && s.dirty
        };
        if refused_entry && self.is_list(st) {
            if how != PageMethod::Next || answer_used {
                return unsupported(format!(
                    "{how}() on a list row whose OnValidate refused an entry (only Next() with its answer unused is pinned)"
                ));
            }
            let mut s = st.borrow_mut();
            s.draft = false;
            s.dirty = false;
            s.unpinned_state = Some(
                "a list after Next() dropped a row whose OnValidate refused an entry (where it stands is not pinned)"
                    .into(),
            );
            return Ok(Value::Boolean(false));
        }
        // Last and First on a part whose whole view the client holds (`part_last_first`).
        if st.borrow().after_new.is_none() {
            if let Some(r) = self.part_last_first(st, how)? {
                return Ok(Value::Boolean(r));
            }
        }
        // Leaving a row saves it.
        let saves_row = {
            let s = st.borrow();
            s.cursor == Cursor::Row && s.dirty && !s.draft
        } && !Self::same_values(&self.page_rec(st).borrow().fields, &self.page_xrec_fields(st));
        let anchor = st.borrow_mut().take_after_new();
        let writes = self.write_mark();
        let (left, origin) = self.traced(st, |s| s.leave_row(st, how));
        let left = match (left, origin.as_deref()) {
            // corpus testpage/CcPageLeads.al:598-608 TriggerError_OnModifyRecord: Next() raises nothing. What it
            // answers is not pinned: refused when the caller uses the answer.
            (Err(Signal::Error(e)), Some("onmodifyrecord")) if how == PageMethod::Next => {
                self.swallowed_trigger_error(st, "OnModifyRecord", "Next()", &e, writes)?;
                // What GetLastErrorText reads after the swallowed error is not pinned.
                self.last_error = al_builtins::native::unpinned_error();
                if answer_used {
                    return unsupported("the answer of Next() after an error in OnModifyRecord (not pinned)");
                }
                return Ok(Value::Boolean(false));
            }
            (Err(Signal::Error(_)), Some("onmodifyrecord")) => {
                return unsupported(format!("an error in OnModifyRecord on {how}() (only Next() is pinned)"));
            }
            (left, _) => left?,
        };
        if saves_row {
            self.caption_expressions_after_save(st, how == PageMethod::Next)?;
        }
        if let Left::Stay = left {
            return Ok(Value::Boolean(false));
        }
        // A new line saved in the middle of a list: Next() goes to the row below the one it was
        // started under, not to the row after its own key (corpus
        // corpus:"Probe Test Page Forms"/OnInsertRecord_BelowxRec_NewAtEnd_AndInMiddle, where a row with the last key, added below row 2,
        // is followed by row 3 and not by the blank line).
        let cursor_now = st.borrow().cursor;
        // The client keeps a saved new line where it was typed, below its anchor. Where First or Previous go when that is not the
        // row's place in the key order is not pinned (corpus:"LT P81 Page Temp Source"/RunModal_TempRecord_NewRow
        // RunModal_TempRecord_NewRow: `N1`, typed below `T1`, is the second row the client shows): refused. Last goes to the last
        // row by key (corpus:"LT PnG Temp Source"/NewRowOfTheTemporarySource `last-no = C`); Next is handled below.
        if let (PageMethod::First | PageMethod::Previous, Some(anchor), Cursor::Row) = (how, &anchor, cursor_now) {
            if self.saved_row_out_of_key_order(st, anchor.clone())? {
                return unsupported(format!(
                    "{how}() after a row saved by New() that is not next in key order to the row it was started below (the client's row order is not implemented)"
                ));
            }
        }
        if let (PageMethod::Next, Some(anchor), Cursor::Row) = (how, anchor, cursor_now) {
            if self.next_below_anchor(st, anchor)? {
                st.borrow_mut().cursor = Cursor::Row;
                self.arrive(st)?;
                return Ok(Value::Boolean(true));
            }
        }
        let before = self.page_rec(st).borrow().fields.clone();
        st.borrow_mut().moving_next = how == PageMethod::Next;
        // On a Card, Previous runs no CaptionClass expression and First and Last run them once with the new row, which Caption()
        // then reads (corpus:"LT QD CaptionClass Areas"/SI_Card_Last_Previous_First `last_calls = rest=20@3;...`,
        // `previous_calls` empty, `first_calls = rest=20@1;...`).
        if self.caption_moves_pinned(st, true) {
            let mut s = st.borrow_mut();
            s.field_captions_quiet = how == PageMethod::Previous;
            s.field_captions_pinned_move = matches!(how, PageMethod::First | PageMethod::Last);
        }
        let (r, origin) = self.traced(st, |s| s.page_move_noting_server_row(st, how, writes));
        {
            let mut s = st.borrow_mut();
            s.field_captions_quiet = false;
            s.field_captions_pinned_move = false;
        }
        st.borrow_mut().moving_next = false;
        if let (Err(Signal::Error(e)), Some(trigger @ ("onnextrecord" | "onfindrecord"))) = (&r, origin.as_deref()) {
            let raised = self.move_trigger_error(st, how, trigger, e, before.into_vec());
            self.mark_closed(st);
            return Err(raised?);
        }
        self.torn_down_on_error(st, r).map(Value::Boolean)
    }

    /// An AL error of OnNextRecord on `Next()` of a card opened for editing: "Page <caption> has to close.", the caption with
    /// the key of the row the page stood on (corpus testpage/CcPageLeads.al:559-569 TriggerError_OnNextRecord
    /// `Page LT CC Err Card - 1 has to close.`), and the page is closed. The same error of another move, of OnFindRecord, on
    /// another page type or mode, or after the trigger moved the record, is not pinned: its text and code cannot be read.
    fn move_trigger_error(
        &mut self,
        st: &St,
        how: PageMethod,
        trigger: &str,
        e: &al_builtins::native::AlError,
        before: Vec<Value>,
    ) -> Result<Signal, Signal> {
        let unpinned = || Signal::Error(Box::new(al_builtins::native::unpinned_error()));
        let pinned_shape = how == PageMethod::Next
            && trigger == "onnextrecord"
            && self.is_card(st)
            && st.borrow().mode == PageMode::Edit
            && !st.borrow().modal
            && st.borrow().host.is_none()
            && !self.is_request_page(st);
        if !pinned_shape || !Self::same_values(&self.page_rec(st).borrow().fields, &before) {
            return Ok(unpinned());
        }
        let caption = self.test_page_caption(st)?;
        Ok(self.has_to_close(st, e, caption))
    }

    /// Whether the row the page stands on was saved by New() below `anchor` and is not the row after `anchor` in key order. The
    /// client keeps such a row where it was started (corpus:"LT P81 Page Temp Source"/RunModal_TempRecord_NewRow
    /// RunModal_TempRecord_NewRow: N1 started below T1 shows as row 2), so key order and the client's order differ. A page that
    /// serves its rows from OnFindRecord or OnNextRecord is not asked.
    fn saved_row_out_of_key_order(&mut self, st: &St, anchor: Vec<Value>) -> Result<bool, Signal> {
        if self.declares(st, "onnextrecord") || self.declares(st, "onfindrecord") {
            return Ok(false);
        }
        let rec = self.page_rec(st);
        if self.stored_row(&rec)?.is_none() {
            return Ok(false);
        }
        let saved = rec.borrow().fields.clone();
        let table = self.table(&rec)?;
        let saved_key = table.primary_key(&saved);
        rec.borrow_mut().fields = anchor.into();
        self.ret_used = true;
        let mut pk = table.primary_key(&rec.borrow().fields);
        let found = matches!(self.record_op(RecordOp::Get, &rec, &mut pk)?, Value::Boolean(true));
        let next_is_saved = found && {
            self.ret_used = true;
            matches!(self.record_op(RecordOp::Next, &rec, &mut [Value::Integer(1)])?, Value::Integer(n) if n != 0)
                && Self::same_key(&table.primary_key(&rec.borrow().fields), &saved_key)
        };
        rec.borrow_mut().fields = saved;
        Ok(found && !next_is_saved)
    }

    /// A list page of its own opened with OpenNew whose cursor still stands on an untouched new row (the pinned moves off a line
    /// `New()` started below a row the page saved are in `leave_new_line.rs`, which runs first).
    pub(super) fn open_new_list_untouched(&self, st: &St) -> bool {
        let untouched = {
            let s = st.borrow();
            s.mode == PageMode::New && s.host.is_none() && s.draft && !s.dirty
        };
        untouched && self.is_list(st)
    }

    /// A move on a list opened with OpenNew, before anything is typed: First and Next answer No, run no trigger and leave the
    /// cursor on the new row (corpus:"LT P84 List Tests"/TestPage_Real_OpenNew `tp_new3_count = 0`,
    /// `tp_new3_last_id = 0`; corpus:"LT OpenNew FindRecord"/List_OpenNew_TableWithRows
    /// `first_row_after_new = No`, `close_trace` empty; corpus:"LT FltNew Lands On New Line"/OpenNew_FilterSetFilter_ThenNext_AndFirst
    /// OpenNew_FilterSetFilter_ThenNext_AndFirst: First, Next and Previous answer No, no trigger runs). Last is not pinned.
    fn move_on_open_new_list(&mut self, how: PageMethod) -> Result<Value, Signal> {
        match how {
            PageMethod::First | PageMethod::Next | PageMethod::Previous => Ok(Value::Boolean(false)),
            _ => unsupported(format!(
                "{how}() on a list opened with OpenNew before a row is saved (not pinned)"
            )),
        }
    }

    /// An error escaping a row population tears the page down. On a card the move reads as
    /// "not open"; on a list it raises the error itself (corpus
    /// corpus:"AFT Expression Timing Tests", RowFormat_List_LastOntoAFailingRowBeyondTheWindow).
    pub(super) fn torn_down_on_error<T>(&mut self, st: &St, r: Result<T, Signal>) -> Result<T, Signal> {
        match r {
            Err(Signal::Error(e)) => {
                self.mark_closed(st);
                if self.is_list(st) {
                    Err(Signal::Error(e))
                } else {
                    Err(error_code(NOT_OPEN, "TestPageNotOpened"))
                }
            }
            other => other,
        }
    }

    /// Moves the page's record to the row after `anchor` in key order, when there is one and it is
    /// not the row just saved; else leaves the record as it was and answers false.
    pub(super) fn next_below_anchor(&mut self, st: &St, anchor: Vec<Value>) -> Result<bool, Signal> {
        if self.declares(st, "onnextrecord") || self.declares(st, "onfindrecord") {
            return Ok(false);
        }
        let rec = self.page_rec(st);
        let saved = rec.borrow().fields.clone();
        rec.borrow_mut().fields = anchor.into();
        self.ret_used = true;
        let mut pk = self.table(&rec)?.primary_key(&rec.borrow().fields);
        let found = matches!(self.record_op(RecordOp::Get, &rec, &mut pk)?, Value::Boolean(true));
        let moved = found && {
            self.ret_used = true;
            matches!(self.record_op(RecordOp::Next, &rec, &mut [Value::Integer(1)])?, Value::Integer(n) if n != 0)
        };
        let table = self.table(&rec)?;
        let same = moved && Self::same_values(&table.primary_key(&rec.borrow().fields), &table.primary_key(&saved));
        if moved && !same {
            return Ok(true);
        }
        rec.borrow_mut().fields = saved;
        Ok(false)
    }

    /// A move of a list whose whole view the client has read (fewer rows than a window) is served
    /// from the client's rows: the new row is read, a page with OnFindRecord is asked `=` for it,
    /// the row is read again, and OnAfterGetCurrRecord ends the move; `Last` on a page without
    /// OnFindRecord starts with an OnAfterGetCurrRecord (corpus:"PC Reads Probe":
    /// List_ReadsAfterEachAction `next`, `last`, `first`; FindList_OnFindRecordAndOnNextRecord
    /// `next`, `last`, `previous`, `first`, pinned for a table of 3 rows). `None` when the move is not
    /// one of those.
    pub(super) fn move_in_client_rows(&mut self, st: &St, how: PageMethod) -> Result<Option<bool>, Signal> {
        let partial = st.borrow().moved_rec_open_partial;
        if let Some(edges) = partial {
            return self.move_after_long_moved_rec_open(st, how, edges).map(Some);
        }
        let find_page = self.declares(st, "onfindrecord");
        if !(self.declares(st, "onaftergetrecord") || self.filtered_find_list_without_row_triggers(st))
            || !self.is_list(st)
            || st.borrow().cursor != Cursor::Row
            || st.borrow().draft
            || st.borrow().stale
            || !st.borrow().window_from_start
            || st.borrow().window.is_empty()
        {
            return Ok(None);
        }
        let held_above = (st.borrow().window_held_above).filter(|h| h.rows == st.borrow().window.len());
        if let Some(held) = held_above {
            if let Some(moved) = self.move_from_rows_held_above(st, how, held)? {
                return Ok(Some(moved));
            }
        } else if self.window_past_first_block_unpinned(st, how)? {
            return Ok(None);
        }
        if st.borrow().window_read_up && find_page && st.borrow().host.is_none() {
            let rec = self.page_rec(st);
            let key = self.row_key(&rec)?;
            let at_last = st.borrow().window.last().is_some_and(|w| Self::same_key(&w.key, &key));
            // Last on the row the list opened on, the last of the view, reads nothing (misc/lt-probes-needed-6/
            // corpus:"LT PnF Find List Moves"/FindList_Descending_3Rows, corpus:"LT PnF Find List Moves"/FindList_Descending_25Rows `desc3_last`, `desc25_last` empty).
            if how == PageMethod::Last && at_last {
                return Ok(Some(true));
            }
            if how == PageMethod::First && !st.borrow().window_whole {
                return self.first_above_the_window(st);
            }
            // First on the top row of a view the client holds whole reads nothing either (corpus:"LT PnF Find List Moves"/PW_FindList_Descending_2Rows
            // PW_FindList_Descending_2Rows `desc2_first` empty, after Previous landed on the top row).
            let at_first = st.borrow().window.first().is_some_and(|w| Self::same_key(&w.key, &key));
            if how == PageMethod::First && at_first {
                return Ok(Some(true));
            }
            // Previous on a view of one row asks nothing (corpus:"LT PnF Find List Moves"/PW_FindList_Descending_1Rows `desc1_prev`
            // empty); with more rows it is not pinned and refused.
            if how == PageMethod::Previous && at_first && st.borrow().window.len() == 1 {
                return Ok(Some(false));
            }
            if how == PageMethod::Previous && at_first {
                return unsupported(
                    "Previous on the top row of a descending list with OnFindRecord that holds more than one row (not pinned)",
                );
            }
        }
        // A descending find list without row triggers whose open read held its whole view (the step back answered 0) goes to
        // its last row in the client's rows, also with a full window (corpus:"LT PnF Find List Moves"
        // RK_DescKind_Find_20Rows, RK_DescKind_FindNext_20Rows `last = Yes|1|`).
        // The same on an ascending one after Next read on from the last row of the window (RK_Asc_FindNext_20Rows `last = Yes|20|`).
        let whole_find_view = st.borrow().view_read_to_end
            && st.borrow().window_whole
            && self.filtered_find_list_without_row_triggers(st);
        if how == PageMethod::Last && st.borrow().window.len() == Self::WINDOW && !whole_find_view {
            return self.last_past_the_window(st, find_page);
        }
        let rec = self.page_rec(st);
        let key = self.row_key(&rec)?;
        let window = st.borrow().window.clone();
        let Some(at) = window.iter().position(|w| Self::same_key(&w.key, &key)) else {
            return Ok(None);
        };
        // After a refresh that read the view to its end, Next on the last row answers false without asking the page (pages/lt-f3-pages/
        // corpus:"LT F3 List Cursor"/Nav_ActionChangesViewThenUpdate `after_walk` is empty); after an open or a GoToKey that read to the end,
        // see `PageState::view_read_to_end`.
        let read_to_end =
            (st.borrow().window_eof && !self.declares(st, "onaftergetcurrrecord") && window.len() < Self::WINDOW)
                || st.borrow().view_read_to_end;
        if how == PageMethod::Next && at + 1 == window.len() && read_to_end {
            // An editable, insert-allowed page walks on from its last row onto the blank new-row line (handlers/
            // corpus:"Test Page New Row Line Tests"/EditableInsertable_NextPastLastDataRow_LandsOnTheNewRowLine), a part with OnFindRecord too (corpus:"LT QC Find View Tests"/DocPart_OpenEdit_LinesOfH1
            // DocPart_OpenEdit_LinesOfH1 `part_walk = 10000,20000,0`); the page is asked nothing (corpus:"LT AI List Navigation Order"/Next_TwoRows_Nav). Whether a
            // page with OnNextRecord is asked before the line is pinned only for a temporary Worksheet: it is not (`C:;`).
            if st.borrow().new_line {
                if self.declares(st, "onnextrecord") && !self.temp_worksheet_last_row_open(st, 1) {
                    return unsupported(
                        "Next from the last row onto the new-row line of a page with OnNextRecord (whether the page is asked is not pinned)",
                    );
                }
                return Ok(Some(self.walk_onto_new_line(st)?));
            }
            return Ok(Some(false));
        }
        // First on the first row right after the refresh of CurrPage.Update settled the list there reads nothing: on a list with
        // OnFindRecord and OnNextRecord (corpus:"LT AI List Update Order"/Same_Nav_OnOpenRow, corpus:"LT AI List Update Order"/Same_NavCurr_OnOpenRow
        // Same_NavCurr_OnOpenRow `after_first` empty; corpus:"LT F3 List Cursor"/Nav_ActionChangesViewThenUpdate
        // `after_walk` empty), and on a list whose action's filter left its row (corpus:"LT AI List Update Order"/DropCurrent_RowsAfter_Plain
        // DropCurrent_RowsAfter_Plain, corpus:"LT AI List Update Order"/DropCurrent_RowsAfter_PlainCurr). Only a field read may come between (`settled_first_row`).
        // In any other state First on the first row of a list with OnFindRecord and OnNextRecord is not pinned; it keeps reading
        // the row as before, for baseline cases 86441 NextList_OpenAndWalk, NextList_NextLog and FreeList_OpenAndWalk (First after
        // the open).
        if how == PageMethod::First && at == 0 && std::mem::take(&mut st.borrow_mut().settled_first_row) {
            return Ok(Some(true));
        }
        // Previous on the top row of a descending filtered find list without row triggers whose whole view the client holds
        // answers false and asks the page nothing, OnNextRecord declared or not (testpage/PnF06FindListMoves.al:
        // 870-908 QV_DescKind_FindNext_Moves `12_previous_top = No|5|`, :825-868 QV_DescKind_FindOnly_Moves), also when the rows it
        // holds are a full window or more and the step back up to the top answered 0 (RK_DescKind_FindNext_20Rows, _21Rows, _25Rows
        // `back` ends with `end:<top>`, nothing asked). The same on an ascending view whose first row the client holds
        // (PnF06FindListMoves.al:1409-1440 RK_AscKind_FindNext_1Rows, _5Rows, :1857-1888 RK_Asc_FindNext_1Rows, _5Rows `back` ends
        // with `end:1`, nothing asked).
        if how == PageMethod::Previous
            && at == 0
            && (window.len() < Self::WINDOW || st.borrow().window_whole)
            && self.filtered_find_list_without_row_triggers(st)
        {
            return Ok(Some(false));
        }
        // First on a plain list (OnAfterGetRecord and OnAfterGetCurrRecord, rows from the table) whose cursor stands on the first
        // row reads nothing, in the primary key and in another key (corpus:"LT SG List Key Moves"
        // SG_Pk_OneRow_Open, SG_Key_OneRow_Open `first` = `A|`, corpus bump PR 738; three rows: misc/lt-probes-needed-7/
        // corpus:"LT PnG RunObject Options"/LinkAndViewOnAList `plain-list`, the handler's First right after the open).
        if how == PageMethod::First
            && at == 0
            && st.borrow().host.is_none()
            && !find_page
            && !self.declares(st, "onnextrecord")
            && self.declares(st, "onaftergetcurrrecord")
        {
            return Ok(Some(true));
        }
        // Last on such a list in its primary key whose cursor stands on the last row of a view that ends inside the window reads
        // nothing either (corpus:"LT SU Refill Key Tests"/Id_Filter_Refill `last` `Yes/4:`, after a GoToRecord
        // miss left the cursor on row 4). In another key the same holds for a view of one row (corpus master 97c29f86,
        // corpus:"LT Y17 RK Tests"/Refill_Desc_ManyThenOne `last` `Yes/10:` after a refill to one row); with more
        // rows it is not pinned and reads the row as before.
        if how == PageMethod::Last
            && at + 1 == window.len()
            && window.len() < Self::WINDOW
            && st.borrow().host.is_none()
            && !st.borrow().new_line
            && !find_page
            && !self.declares(st, "onnextrecord")
            && self.declares(st, "onaftergetcurrrecord")
            && self.declares(st, "onaftergetrecord")
            && (rec.borrow().key == 0 || window.len() == 1)
        {
            return Ok(Some(true));
        }
        let target = match how {
            PageMethod::First => 0,
            PageMethod::Last => window.len() - 1,
            PageMethod::Next if at + 1 < window.len() => at + 1,
            PageMethod::Previous if at > 0 => at - 1,
            _ => return Ok(None),
        };
        let line_ran = how == PageMethod::Last && !find_page && st.borrow().new_line && st.borrow().host.is_none();
        // Only a list that offers the blank line: a view-mode list goes straight to the last row (misc/lt-probes-needed-6/
        // corpus:"LT PnF Find List Moves"/FindList_PlainDescending `plain3_last` = `R1;R1;C`).
        if line_ran {
            self.land_on_new_line(st)?;
            let mut s = st.borrow_mut();
            s.draft = false;
            s.cursor = Cursor::Row;
        }
        // Next and Previous in a key other than the primary key read the row once more (`reads_once_more_in_its_key`).
        // Next onto the last row of a full window of an ascending find list with OnNextRecord and no row trigger reads on from
        // there with OnNextRecord(1) until it answers 0; the client then holds the whole view and no later move asks the page
        // (corpus:"LT PnF Find List Moves"/RK_Asc_FindNext_20Rows `walk = ...,20[N(1)=0:20;],end:20`, corpus:"LT PnF Find List Moves"/RK_Asc_FindNext_21Rows
        // _21Rows `...,20[N(1)=1:21;N(1)=0:21;],21,end:21`, corpus:"LT PnF Find List Moves"/RK_Asc_FindNext_25Rows _25Rows; corpus:"LT PnF Find List Moves"/RK_AscKind_FindNext_20Rows, corpus:"LT PnF Find List Moves"/RK_AscKind_FindNext_21Rows, corpus:"LT PnF Find List Moves"/RK_AscKind_FindNext_25Rows RK_AscKind_FindNext_20Rows to _25Rows). A
        // second full window is not pinned.
        if how == PageMethod::Next
            && target == Self::WINDOW - 1
            && window.len() == Self::WINDOW
            && !st.borrow().view_read_to_end
            && !st.borrow().window_whole
            && rec.borrow().ascending
            && self.declares(st, "onnextrecord")
            && self.filtered_find_list_without_row_triggers(st)
        {
            let last = window[target].stored.clone();
            rec.borrow_mut().fields = last.into();
            let mut new_rows = 0;
            while self.nav_next(st, 1)? {
                if new_rows == Self::WINDOW {
                    return unsupported(
                        "Next onto the last row of a find list's window with a second full window after it (not pinned)",
                    );
                }
                let key = self.row_key(&rec)?;
                let stored = rec.borrow().fields.to_vec();
                self.populate_current(st)?;
                let shown = rec.borrow().fields.to_vec();
                st.borrow_mut()
                    .window
                    .push(crate::pages::WindowRow { key, stored, shown });
                new_rows += 1;
            }
            let mut s = st.borrow_mut();
            s.window_whole = true;
            s.view_read_to_end = true;
        }
        if let Some(done) = self.moved_onto_deleted(st, how, at, target, line_ran)? {
            return Ok(Some(done));
        }
        let once_more = matches!(how, PageMethod::Next | PageMethod::Previous) && self.still_reads_once_more(st);
        if once_more {
            self.read_client_row_in(st, target, true)?;
        } else {
            self.read_client_row(st, target)?;
        }
        Ok(Some(true))
    }

    /// A move on a plain list whose open read on the row its OnOpenPage left Rec on held more rows than a window
    /// (`PageState::moved_rec_open_partial`: the edges with rows left unread behind them). Next and Previous
    /// inside the rows it holds read the row twice, then OnAfterGetCurrRecord; First and Last onto a held row the same; First
    /// with rows above left unread reads the top row it holds, steps up reading each row to the first of the view, reads that
    /// one again and runs OnAfterGetCurrRecord, and Last below the bottom row likewise (pages/long-list-open/
    /// corpus:"LT Y37 Long List Tests"/LT_C312_List_30Rows_GetRow25 `next log` `R:26;R:26;C:26;`, `first log` `R:5;R:4;R:3;R:2;R:1;R:1;C:1;`, corpus:"LT Y37 Long List Tests"/LT_C312_List_30Rows_FindLast Next on the
    /// last row `No` with an empty log, corpus:"LT Y37 Long List Tests"/LT_C312_List_30Rows_GetRow5 `last log` `R:24;R:25;...;R:30;R:30;C:30;`). Moves past an edge with a second
    /// block of 20 unread rows, and Next or Previous off the rows held, are not pinned.
    fn move_after_long_moved_rec_open(&mut self, st: &St, how: PageMethod, edges: UnreadEdges) -> Result<bool, Signal> {
        let UnreadEdges {
            above: top_unread,
            below: bottom_unread,
        } = edges;
        let rec = self.page_rec(st);
        let key = self.row_key(&rec)?;
        let len = st.borrow().window.len();
        let Some(at) = st.borrow().window.iter().position(|w| Self::same_key(&w.key, &key)) else {
            return unsupported("a move on a list that opened on a moved Rec, off the rows it holds (not pinned)");
        };
        let walk = |s: &mut Self, up: bool| -> Result<bool, Signal> {
            let before = s.xrec_before_move(st);
            let edge = if up { 0 } else { len - 1 };
            let stored = st.borrow().window[edge].stored.clone();
            rec.borrow_mut().fields = stored.into();
            s.populate_current(st)?;
            let mut new_rows = Vec::new();
            while s.nav_next(st, if up { -1 } else { 1 })? {
                if new_rows.len() == Self::WINDOW {
                    return unsupported(
                        "First or Last on a list that opened on a moved Rec, past a second block of 20 rows (not pinned)",
                    );
                }
                let key = s.row_key(&rec)?;
                let stored = rec.borrow().fields.to_vec();
                s.populate_current(st)?;
                new_rows.push(crate::pages::WindowRow {
                    key,
                    stored,
                    shown: rec.borrow().fields.to_vec(),
                });
            }
            s.populate_current(st)?;
            let shown = rec.borrow().fields.clone();
            {
                let mut b = st.borrow_mut();
                if let Some(last) = new_rows.last_mut() {
                    last.shown = shown.into_vec();
                }
                if up {
                    new_rows.reverse();
                    new_rows.append(&mut b.window);
                    b.window = new_rows;
                } else {
                    b.window.append(&mut new_rows);
                }
                if let Some(e) = b.moved_rec_open_partial.as_mut() {
                    if up {
                        e.above = false;
                    } else {
                        e.below = false;
                    }
                }
            }
            s.current_record_trigger(st, before)?;
            Ok(true)
        };
        let target = match how {
            PageMethod::First if top_unread => return walk(self, true),
            PageMethod::Last if bottom_unread => return walk(self, false),
            PageMethod::First => 0,
            PageMethod::Last => len - 1,
            PageMethod::Next if at + 1 < len => at + 1,
            PageMethod::Previous if at > 0 => at - 1,
            PageMethod::Next if !bottom_unread => return Ok(false),
            PageMethod::Previous if !top_unread => return Ok(false),
            _ => {
                return unsupported(format!(
                    "{how}() past the rows a list that opened on a moved Rec holds (not pinned)"
                ));
            }
        };
        self.read_client_row(st, target)?;
        Ok(true)
    }

    /// A plain list (no OnFindRecord or OnNextRecord, with OnAfterGetRecord and OnAfterGetCurrRecord) on a page of its own whose
    /// Rec is in a key other than the primary key, over a database table: the client reads each row once more than in the
    /// primary key, when the list opens and at each Next and Previous between the rows it holds (corpus
    /// pages/onopenpage-moves-rec/QrMovedTests.al:345 QR_List_OpenView_SetCurrentKeyGet `...;R:B;R:B;R:B;C:B;`, `next log`
    /// `R:A;R:A;R:A;C:A;`; the QS_KeyAsc_List_*, QS_KeyDesc_List_* and QS_KeyWhere_List_* tests from :856, for example
    /// QS_KeyAsc_List_NoMove `O:;R:D;R:C;R:B;R:A;R:D;R:D;R:D;C:D;` against QS_PkDesc_List_NoMove `...;R:D;R:D;C:D;`, the key
    /// set by SourceTableView or by OnOpenPage). Pinned for views that end inside the window; the other moves are assumed
    /// (`list-other-key-other-moves`).
    pub(super) fn reads_once_more_in_its_key(&self, st: &St) -> bool {
        if !self.is_list(st)
            || st.borrow().host.is_some()
            || self.declares(st, "onfindrecord")
            || (self.declares(st, "onnextrecord") && !self.temp_worksheet_next_in_key(st))
            || !self.declares(st, "onaftergetrecord")
            || !self.declares(st, "onaftergetcurrrecord")
        {
            return false;
        }
        let rec = self.page_rec(st);
        let r = rec.borrow();
        // A temporary Worksheet opened in a key set before the open reads the same (QrMovedTests.al:2458
        // QT_TempWs_RunModal_ByName_B); other temporary sources are not pinned.
        r.key != 0 && (!r.temporary || st.borrow().temp_reads_once_more)
    }

    /// The list opened reading each row once more (`reads_once_more_in_its_key`) and Rec is still in that key and order. A key
    /// or order changed after the open (TestPage.Filter.SetCurrentKey, corpus:"LT PnG Test Filter") keeps the reads
    /// it had before.
    pub(super) fn still_reads_once_more(&self, st: &St) -> bool {
        let Some(at) = st.borrow().reads_once_more_in else {
            return false;
        };
        let rec = self.page_rec(st);
        let r = rec.borrow();
        at == (r.key, r.ascending) && self.reads_once_more_in_its_key(st)
    }

    /// GoToKey / GoToRecord on a list that declares OnAfterGetCurrRecord and whose whole view the client holds (fewer rows than a
    /// window). The client does not search its rows: from a row other than the first it goes to the first row, then steps to the
    /// next rows one at a time until the key is there, each step a move (`r;r;c`, the row read twice and the current-record
    /// trigger); a key it does not find ends with a move back to the row it started from. Pinned by corpus:"W1 Nav Tests":
    /// GoToKey_List_FiveRows_WhichRowsAreRead, GoToRecord_List_WhichRowsAreRead, GoToKey_List_FilteredOutKey and
    /// corpus:"LT PnG GoTo Scan" (GoToKeyFromTheFirstRow, GoToKeyFromALaterRow, GoToKeyMiss, GoToRecordFromTheFirstRow).
    /// `None` when the page is not of that kind. A key equal to the row the cursor stands on is found by the same scan
    /// (corpus:"LT PnG GoTo Scan"/GoToKeyFromALaterRow `hit-same`); a result that is not used and a key not found raise.
    /// GoToKey on a list that serves its rows from OnFindRecord and OnNextRecord and has no row trigger: a row the client holds is
    /// reached without asking the page; beyond the rows held, the next rows are read in one block with OnNextRecord (up to 20, the
    /// failing last call included). Pinned by corpus:"LT ListRows OpenNone"/OpenView_FindNext5Rows_ReadsAtOpen
    /// (`to-last-total = 0`) and OpenView_FindNext30Rows_ReadsAtOpen (`N21;...;N30;N30`). A key that is not there, and a block of 20 new
    /// rows, are not pinned. `None` when the page is not of that kind.
    ///
    /// A list with OnFindRecord only, a filtered SourceTableView and no row trigger reaches a row it holds the same way, and a key it
    /// does not hold, with the whole view held, answers false and stays without asking the page (corpus branch
    /// al-runtime-rs-staging-qc eca98051, corpus:"LT QC Find View Tests"/ViewList_GoToKey `gotokey_2 = No:1`, empty logs).
    fn go_to_key_find_without_row_triggers(&mut self, st: &St, want: &[Value]) -> Result<Option<bool>, Signal> {
        let find_only_view = !self.declares(st, "onnextrecord") && self.filtered_find_list_without_row_triggers(st);
        if !(self.declares(st, "onfindrecord") && self.declares(st, "onnextrecord") || find_only_view)
            || self.declares(st, "onaftergetrecord")
            || self.declares(st, "onaftergetcurrrecord")
            || !self.is_list(st)
            || st.borrow().host.is_some()
            || st.borrow().cursor != Cursor::Row
            || st.borrow().draft
            || st.borrow().stale
            || !st.borrow().window_from_start
            || st.borrow().window.is_empty()
            || st.borrow().window.len() > Self::WINDOW
        {
            return Ok(None);
        }
        let rec = self.page_rec(st);
        let held = st.borrow().window.iter().position(|w| Self::same_key(&w.key, want));
        if let Some(i) = held {
            let shown = st.borrow().window[i].shown.clone();
            rec.borrow_mut().fields = shown.into();
            self.set_xrec(st);
            return Ok(Some(true));
        }
        if st.borrow().window.len() < Self::WINDOW || st.borrow().window_eof {
            // With OnNextRecord too, on a descending filtered view of a List page, a key it does not hold answers false and asks
            // the page nothing (corpus:"LT PnF Find List Moves"/QV_DescKind_FindNext_Moves
            // `10_gotorecord2_out = No|1|`). An ascending one is not pinned.
            let descending_find_next = self.filtered_find_list_without_row_triggers(st) && !rec.borrow().ascending;
            if find_only_view || descending_find_next {
                return Ok(Some(false));
            }
            return Ok(None);
        }
        if find_only_view {
            return unsupported(
                "GoToKey past the rows held by a list with OnFindRecord and a filtered SourceTableView (not pinned)",
            );
        }
        let last = st.borrow().window[Self::WINDOW - 1].stored.clone();
        rec.borrow_mut().fields = last.into();
        let mut new_rows = 0;
        while self.nav_next(st, 1)? {
            let key = self.row_key(&rec)?;
            let stored = rec.borrow().fields.clone();
            st.borrow_mut().window.push(crate::pages::WindowRow {
                key,
                stored: stored.to_vec(),
                shown: stored.into_vec(),
            });
            new_rows += 1;
            if new_rows == Self::WINDOW {
                return unsupported("GoToKey past a second block of 20 rows (the reads are not pinned)");
            }
        }
        st.borrow_mut().window_eof = true;
        st.borrow_mut().window_whole = true;
        match st.borrow().window.iter().position(|w| Self::same_key(&w.key, want)) {
            Some(i) => {
                let shown = st.borrow().window[i].shown.clone();
                rec.borrow_mut().fields = shown.into();
                drop(rec);
                self.set_xrec(st);
                Ok(Some(true))
            }
            None => unsupported("GoToKey for a key the list does not hold (the reads are not pinned)"),
        }
    }

    /// A move onto row `idx` of the rows the client holds: when it is the last one held and the view goes on, the client first
    /// reads the next block of rows (the row itself, then 20 new ones); then the move itself (`r;r;c`). Pinned for views of up
    /// to 50 rows by corpus:"W1 Nav Tests"/GoToKey_List_FiftyRows_RowsReadByAFarJump (rows 20, then 21 to 40, then 20 again; row 40,
    /// then 41 to 50, then 40 again). A second block of 20 rows is not pinned: corpus:"LT PnG GoTo Scan":
    /// GoToKeyOverTheWindowBoundary counts other reads for 60 rows, so that shape is refused.
    pub(super) fn arrive_held(&mut self, st: &St, idx: usize) -> Result<(), Signal> {
        let held = st.borrow().window.len();
        if idx + 1 == held && held >= Self::WINDOW && !st.borrow().window_eof {
            // The row the move lands on is the last the client holds and the view may go on: the client reads it, then up to 20 rows
            // after it, one call each (a block of fewer than 20 ends the view, a full block leaves it open); the move itself follows.
            // Pinned by testpage/ListRowsWindow.al:GoToKeyLastThenRow2_Both41Rows, _Both60Rows (the probe read
            // `G60` at the end of a full block) and _Both61Rows, and by corpus:"W1 Nav Tests"/GoToKey_List_FiftyRows_RowsReadByAFarJump.
            let rec = self.page_rec(st);
            let last = st.borrow().window[idx].stored.clone();
            rec.borrow_mut().fields = last.into();
            self.populate_current(st)?;
            let mut new_rows = 0;
            while new_rows < Self::WINDOW && self.nav_next(st, 1)? {
                let key = self.row_key(&rec)?;
                let stored = rec.borrow().fields.to_vec();
                self.populate_current(st)?;
                let shown = rec.borrow().fields.to_vec();
                st.borrow_mut()
                    .window
                    .push(crate::pages::WindowRow { key, stored, shown });
                new_rows += 1;
            }
            if new_rows < Self::WINDOW {
                let mut s = st.borrow_mut();
                s.window_eof = true;
                s.window_whole = true;
            }
        }
        // In a key other than the primary key each step of the scan reads its row once more, as Next does: pinned for a view the
        // client holds whole (corpus:"LT RM Init Key Tests"/RM_List_OpenEdit `goto log` =
        // `R:4;R:4;R:4;C:4;R:2;R:2;R:2;C:2;...`, corpus:"LT RM Init Key Tests"/RM_List_OpenView, corpus:"LT RM Init Key Tests"/RM_List_PageRun, corpus:"LT RM Init Key Tests"/RM_List_RunModal, corpus:"LT RM Init Key Tests"/RM_List_OpenEdit_InitKeyRowExists). A longer view keeps the assumption.
        if held < Self::WINDOW && self.still_reads_once_more(st) {
            return self.read_client_row_in(st, idx, true);
        }
        self.read_client_row(st, idx)
    }

    /// A move of the page. After a walk of `Last` over function columns, Previous, Next and First run them (cells
    /// LastOnLongListFnColumnCounts.al); no other move does (`LastWalk::on_move`).
    pub(super) fn page_move_inner(&mut self, st: &St, how: PageMethod) -> Result<bool, Signal> {
        let runs_columns = matches!(how, PageMethod::Next | PageMethod::Previous | PageMethod::First);
        self.with_walk_columns(st, runs_columns, |s| s.page_move_steps(st, how))
    }

    /// GoToKey and GoToRecord of a TestPage: after the walk of a `Last` on the page of the cells, the scan runs the walk's function
    /// columns on every row it reads (LastOnLongListStepsAfterLast.al: `R<j>;R<j>;F<j>;C<j>;F<j>`, also at 21 to 39 rows).
    fn page_go_to_key_walking(&mut self, st: &St, key: &mut [Value]) -> Result<Value, Signal> {
        let runs = st.borrow().last_walk.as_ref().is_some_and(|w| w.steps_measured);
        self.with_walk_columns(st, runs, |s| s.page_go_to_key(st, key))
    }

    /// Runs `f` with the function columns of the page's `Last` walk running on every row it reads (`runs`), or none.
    fn with_walk_columns<T>(&mut self, st: &St, runs: bool, f: impl FnOnce(&mut Self) -> T) -> T {
        if let Some(w) = st.borrow_mut().last_walk.as_mut() {
            w.on_move = runs;
        }
        let r = f(self);
        if let Some(w) = st.borrow_mut().last_walk.as_mut() {
            w.on_move = false;
        }
        r
    }

    fn page_move_steps(&mut self, st: &St, how: PageMethod) -> Result<bool, Signal> {
        self.refuse_descending_filtered_find_move(st)?;
        if st.borrow().window_top_unread {
            if how == PageMethod::First {
                return self.first_above_the_find_list_window(st);
            }
            return unsupported(format!(
                "{how}() on a descending find list whose open read stopped a full window above its last row (not pinned)"
            ));
        }
        // Last on an ascending find list with OnFindRecord only and no row trigger, standing on the row where Next answered false
        // after it walked past the first window, asks the page nothing (corpus:"LT PnF Find List Moves"/RK_Asc_Find_21Rows, corpus:"LT PnF Find List Moves"/RK_Asc_Find_25Rows
        // RK_Asc_Find_21Rows, _25Rows and corpus:"LT PnF Find List Moves"/RK_AscKind_Find_21Rows, corpus:"LT PnF Find List Moves"/RK_AscKind_Find_25Rows RK_AscKind_Find_21Rows, _25Rows `last = Yes|<last>|`).
        let find_only_list = !self.declares(st, "onnextrecord") && self.filtered_find_list_without_row_triggers(st);
        if how == PageMethod::Last
            && st.borrow().cursor == Cursor::Row
            && st.borrow().view_read_to_end
            && self.page_rec(st).borrow().ascending
            && find_only_list
        {
            let key = self.row_key(&self.page_rec(st))?;
            if st.borrow().window.last().is_some_and(|w| Self::same_key(&w.key, &key)) {
                return Ok(true);
            }
        }
        if let Some(r) = self.move_in_client_rows(st, how)? {
            return Ok(r);
        }
        if how == PageMethod::First && self.first_on_first_row(st)? {
            return Ok(true);
        }
        let cursor = st.borrow().cursor;
        let landed = match how {
            PageMethod::First => self.nav_find(st, "-")?,
            PageMethod::Last => {
                let found = self.nav_find(st, "+")?;
                // The blank line is the last line the client shows: it is reached first, then the client settles on the
                // last row (corpus:"LT PnC TestPage Insert"/New_AtTheEnd and New_AfterMovingAwayFromNewRow, OnNewRecord
                // twice with the New(); New_InTheMiddle after First() has one).
                if found
                    && cursor == Cursor::Row
                    && st.borrow().new_line
                    && st.borrow().host.is_none()
                    && self.is_list(st)
                    && !self.declares(st, "onfindrecord")
                    && !self.declares(st, "onnextrecord")
                {
                    self.land_on_new_line(st)?;
                    self.nav_find(st, "+")?;
                    let mut s = st.borrow_mut();
                    s.draft = false;
                    s.cursor = Cursor::Row;
                }
                found
            }
            PageMethod::Next => match cursor {
                Cursor::Row => {
                    if self.nav_next(st, 1)? {
                        true
                    } else if find_only_list && !st.borrow().new_line {
                        // The read ran to the end of the view (see the Last above).
                        st.borrow_mut().view_read_to_end = true;
                        false
                    } else if st.borrow().new_line {
                        // corpus:"Test Page New Row Line Tests": Next() past the last data
                        // row lands on the blank line and answers true.
                        return self.walk_onto_new_line(st);
                    } else {
                        false
                    }
                }
                _ => false,
            },
            PageMethod::Previous => match cursor {
                Cursor::NewLine => {
                    let found = self.nav_find(st, "+")?;
                    if let Some(moved) = self.previous_off_new_line_onto_held_row(st, found)? {
                        return Ok(moved);
                    }
                    found
                }
                Cursor::Row => {
                    let moved = self.nav_next(st, -1)?;
                    // On a Worksheet over a database table in a key other than the primary key, a First right after a Previous that
                    // found no row before the first one reads nothing (corpus:"LT RZ Ws Secondary Key Open"
                    // RZ_RunModal_RecBeforeView `after close log`: `previous again` then `First` add no read).
                    if !moved
                        && matches!(
                            self.engine.object_facts[st.borrow().object as usize].page_type,
                            Some(al_ir::PageType::Worksheet)
                        )
                        && self.reads_once_more_in_its_key(st)
                    {
                        st.borrow_mut().settled_first_row = true;
                    }
                    moved
                }
                Cursor::None => false,
            },
            _ => unreachable!(),
        };
        if landed {
            st.borrow_mut().cursor = Cursor::Row;
            self.arrive(st)?;
        }
        Ok(landed)
    }

    /// GoToKey / GoToRecord: a forward scan from the first row of the view, populating every row it
    /// passes, so a row whose population fails stops the search there (corpus
    /// corpus:"AFT Expression Timing Tests", RowFormat_GoToKeyPastTheFailingRow_ReadsAsTheTestPageNotOpen).
    /// A key no row has leaves the page on the row it stood on
    /// (corpus the file header of corpus:"Test GTR NonKeyRefresh Tests").
    pub(super) fn page_go_to_key(&mut self, st: &St, key: &mut [Value]) -> Result<Value, Signal> {
        if !self.has_source(st) {
            return unsupported("GoToKey on a page without a source table");
        }
        // A walk past main's block (main refuses that `Last`) on a page the cells of the steps do not measure (a page extension's
        // column, an editable page): the calls of the step are not pinned.
        if st
            .borrow()
            .last_walk
            .as_ref()
            .is_some_and(|w| w.past_main_block && !w.steps_measured)
        {
            return unsupported(
                "GoToKey or GoToRecord after Last walked a list with a function column of an editable page or of a page extension (not pinned)",
            );
        }
        let result_used = self.ret_used;
        // A TestPart raises when the key has the wrong number of fields, and when the key is
        // missing and the result is not used (corpus:"Test TestPart":
        // TestPart_GoToKey_ErrorsWhenTheKeyFieldCountIsWrong, _ErrorsForAMissingKeyWhenTheReturnIsDiscarded).
        // Texts and codes: corpus:"Probe TestPage Contracts"/TestPart_GoToKey_Arity_AndMissingKey (TestPart_GoToKey_Arity_AndMissingKey).
        // A page too raises for more values than the key has fields (corpus:"LT P82 TestPage"/Navigation_GoToKey
        // `too-many-key-values`); fewer is pinned for a part only.
        {
            let rec = self.page_rec(st);
            let wanted = self.table(&rec)?.keys[0].len();
            if key.len() != wanted && (st.borrow().host.is_some() || key.len() > wanted) {
                return Err(error_code(
                    "The number of arguments does not match the number of primary key fields.",
                    "TestInvalidNumberOfKeyFieldValues",
                ));
            }
        }
        let off_new_line = self.off_new_line_pinned(st, PageMethod::GoToKey)?;
        self.save_row(st)?;
        // The cursor leaves the new row: the row it was started below no longer decides where Next goes.
        st.borrow_mut().take_after_new();
        let rec = self.page_rec(st);
        let table = self.table(&rec)?;
        // A lowercase text is no key of a Code field: the client compares as typed (corpus:"LT P82 TestPage":
        // Navigation_GoToKey `lowercase` = No for 'n2' against N2). A row that is not found, as for any other missing key.
        let lowercase_code = table.keys[0].iter().enumerate().any(|(n, &f)| {
            matches!(&table.fields[f].ty, RtType::Code(_))
                && matches!(key.get(n), Some(Value::Text(t)) if *t != t.to_uppercase())
        });
        if lowercase_code {
            return self.go_to_key_miss(st, result_used);
        }
        let want: Result<Vec<Value>, Signal> = table.keys[0]
            .iter()
            .enumerate()
            .map(|(n, &f)| match key.get(n) {
                Some(v) => ops::convert(v.clone(), &table.fields[f].ty),
                None => Ok(self.default_value(&table.fields[f].ty)),
            })
            .collect();
        // A value that is no value of the key's type is no key of any row (corpus:"LT P82 TestPage"/Navigation_GoToKey
        // `wrong-type`: GoToKey(1) over a Code key raises the row error).
        let want = match want {
            Ok(w) => w,
            Err(Signal::Error(_)) => return self.go_to_key_miss(st, result_used),
            Err(e) => return Err(e),
        };
        if let Some(found) = self.go_to_key_off_untouched_new_line(st, off_new_line, &want)? {
            return Ok(Value::Boolean(found));
        }
        if let Some(found) = self.part_go_to_key_held(st, &want)? {
            return Ok(Value::Boolean(found));
        }
        st.borrow_mut().go_to_want = Some(want.clone());
        if st.borrow().marked_refill_in_key.is_some() {
            return self.go_to_record_after_marked_refill(st, &want);
        }
        // GoToKey onto the first row while standing on it reads nothing and runs no trigger (testpage/
        // corpus:"LT ListRows GoToFirst"/GoToKeyFirstWhileOnIt_Both5Rows_ReadsLogged, corpus:"LT ListRows GoToFirst"/GoToKeyFirstWhileOnIt_OnlyCurr30Rows_ReadsLogged: `first-on-first-total = 0`,
        // also the second time).
        if self.declares(st, "onaftergetcurrrecord")
            && !self.declares(st, "onfindrecord")
            && !self.declares(st, "onnextrecord")
            && self.is_list(st)
            && st.borrow().host.is_none()
            && st.borrow().cursor == Cursor::Row
            && !st.borrow().draft
            && !st.borrow().stale
            && st.borrow().window_from_start
        {
            let cur = self.row_key(&rec)?;
            let first_is_cur = st.borrow().window.first().is_some_and(|w| Self::same_key(&w.key, &cur));
            if first_is_cur && Self::same_key(&cur, &want) {
                return Ok(Value::Boolean(true));
            }
        }
        if st.borrow().read_up_from_last != ReadUpFromLast::Off {
            return self.go_to_key_from_the_last_row_read_up(st, &want);
        }
        self.refuse_descending_filtered_find_move(st)?;
        if st
            .borrow()
            .window_held_above
            .is_some_and(|h| h.rows == st.borrow().window.len())
        {
            return unsupported(
                "GoToKey on a list whose open read stepped back from a full first window over the rows above it (not pinned)",
            );
        }
        if st.borrow().window_top_unread {
            return unsupported(
                "GoToKey on a descending find list whose open read stopped a full window above its last row (not pinned)",
            );
        }
        if let Some(found) = self.go_to_key_find_without_row_triggers(st, &want)? {
            if !found && !result_used {
                return Err(error_code("The row does not exist on the TestPage.", "TestRowNotFound"));
            }
            return Ok(Value::Boolean(found));
        }
        if let Some(found) = self.go_to_key_current_only(st, &want, result_used)? {
            return Ok(Value::Boolean(found));
        }
        if let Some(found) = self.go_to_key_in_client_rows(st, &want)? {
            if !found && !result_used {
                return Err(error_code("The row does not exist on the TestPage.", "TestRowNotFound"));
            }
            return Ok(Value::Boolean(found));
        }
        // A list that serves its rows from OnFindRecord and holds its whole view goes to a row it
        // holds as a move does (corpus:"PC Reads Probe"/FindList_OnFindRecordAndOnNextRecord
        // `gotokey_2`, a table of 3 rows).
        if self.declares(st, "onfindrecord")
            && self.declares(st, "onaftergetrecord")
            && self.is_list(st)
            && st.borrow().cursor == Cursor::Row
            && !st.borrow().draft
            && !st.borrow().stale
        {
            let held = {
                let s = st.borrow();
                (s.window_from_start && s.window.len() < Self::WINDOW)
                    .then(|| s.window.iter().position(|w| Self::same_key(&w.key, &want)))
                    .flatten()
            };
            if let Some(at) = held {
                // With OnAfterGetCurrRecord the client steps from the first row to the key one move at a time (pages/lt-ai-list-
                // corpus:"LT AI List Navigation Order"/GoToRecord_BeforeAnyNavigation_NavCurr `R:R1002;F:==Yes;R:R1002;C:R1002;R:R1003;
                // ...;C:R1004`). Pinned from the first row onto a later one; from another row not. Onto the first row while
                // standing on it the row is read as by a move (not pinned, kept as before: corpus:"ALT Page Update Gone Test"/List_DeletedByAction_PassThroughFind_OnlyRow
                // List_DeletedByAction_PassThroughFind_OnlyRow does not observe those reads).
                if self.declares(st, "onaftergetcurrrecord") && at > 0 {
                    let cur = self.row_key(&rec)?;
                    let on_first = st.borrow().window.first().is_some_and(|w| Self::same_key(&w.key, &cur));
                    if !on_first {
                        return unsupported(
                            "GoToKey on a find list with OnAfterGetCurrRecord from a row other than the first (the reads are not pinned)",
                        );
                    }
                    for i in 1..=at {
                        self.read_client_row(st, i)?;
                    }
                    return Ok(Value::Boolean(true));
                }
                self.read_client_row(st, at)?;
                return Ok(Value::Boolean(true));
            }
            if let Some(found) = self.go_to_key_past_a_full_find_window(st, &want)? {
                return Ok(Value::Boolean(found));
            }
            if let Some(found) = self.go_to_key_find_list_curr(st, &want, result_used)? {
                return Ok(Value::Boolean(found));
            }
            // Other shapes with a full window of rows: what the client asks the page for is not pinned.
            if st.borrow().window.len() >= Self::WINDOW {
                return unsupported(
                    "GoToKey on a list that serves its rows from OnFindRecord, with a full window of rows (the rows the client asks for are not implemented)",
                );
            }
        }
        let (before_fields, before_cursor, before_draft) = self.go_to_key_walk_start(st)?;
        let mut at = self.nav_find(st, "-")?;
        let mut found = false;
        // The last block this scan read: whether it was full and the key of its last row.
        let mut block: Option<(bool, Vec<Value>)> = None;
        // The parts read their rows for each host row the walk passes (`walk_parts.rs`).
        let walk = self.walk_reads_parts(st);
        let mut parts_show = (walk.is_some() && before_cursor == Cursor::Row && !before_draft)
            .then(|| table.primary_key(&before_fields));
        st.borrow_mut().walk_synced_parts = false;
        while at {
            st.borrow_mut().cursor = Cursor::Row;
            if self.is_list(st) && st.borrow().window_from_start && !st.borrow().window.is_empty() {
                let key = self.row_key(&rec)?;
                if !self.in_window(st, &key) {
                    let r = self.read_window_block(st);
                    block = Some(self.torn_down_on_error(st, r)?);
                }
            }
            let r = self.arrive(st);
            self.torn_down_on_error(st, r)?;
            let here = self.row_key(&rec)?;
            if here.len() == want.len()
                && here
                    .iter()
                    .zip(&want)
                    .all(|(a, b)| ops::compare(a, b).map(|o| o.is_eq()).unwrap_or(false))
            {
                found = true;
                break;
            }
            if let Some(shown) = &parts_show {
                if !Self::same_key(shown, &here) {
                    self.sync_parts_passed(st, walk)?;
                    parts_show = Some(here.clone());
                }
            }
            at = self.nav_next(st, 1)?;
        }
        if found {
            // A full block whose last row is the target: the read goes on. At the end of the view it reads
            // the last two rows once more (corpus:"Probe TestPage Contracts"/TestPage_List_Window_IsRepopulatedAroundAGoToKeyOutsideIt, row 60). Where more
            // rows follow, nothing pins what is read.
            if let Some((true, last)) = &block {
                if Self::same_key(&self.row_key(&rec)?, last) {
                    if self.nav_next(st, 1)? {
                        // Where more rows follow, the read goes on with the next block as a GoToKey past the rows read does: the
                        // last two rows again, then up to 20 new rows (al-runner issue 6117; corpus writer TW, branch al-runtime-rs-staging-tw, corpus:"LT TW Block Edge Tests"/GoToKeyLastRowOfFullBlockMoreRowsAfter, corpus:"LT TW Block Edge Tests"/GoToKeyLastRowOfFullBlockFullBlockAfter; the reporter's run on real BC: 45 rows,
                        // GoToKey(40) reads `R19..R40;R39;R40;R41..R45`, then Next reads nothing; 80 rows `...;R39;R40;R41..R60`,
                        // and GoToKey(62) then `R59..R80`). Measured on a list with OnAfterGetRecord alone; other row triggers
                        // are not pinned.
                        if ["onaftergetcurrrecord", "onfindrecord", "onnextrecord"]
                            .iter()
                            .any(|t| self.declares(st, t))
                        {
                            self.nav_next(st, -1)?;
                            return unsupported(
                                "GoToKey onto the last row of a full block of rows read, with more rows after it, on a page with OnAfterGetCurrRecord, OnFindRecord or OnNextRecord (not pinned)",
                            );
                        }
                        // Pinned by corpus:"LT TW Block Edge Tests" (was assumption `gotokey-last-row-of-block-reads-next-block`).
                        let r = self.read_window_block(st);
                        self.torn_down_on_error(st, r)?;
                        // Back on the row the GoToKey found, as the page shows it.
                        self.nav_next(st, -1)?;
                        let key = self.row_key(&rec)?;
                        let row = st
                            .borrow()
                            .window
                            .iter()
                            .find(|w| Self::same_key(&w.key, &key))
                            .cloned();
                        if let Some(w) = row {
                            rec.borrow_mut().fields = w.shown.into();
                            self.set_xrec_fields(st, w.stored);
                        }
                    } else {
                        let r = self.reread_last_rows(st);
                        self.torn_down_on_error(st, r)?;
                    }
                }
            }
        }
        if !found {
            self.refuse_statement_miss_off_list(st, result_used)?;
            // A miss reads on to the end of the view and then the last two rows once more
            // (corpus:"Probe Page Window"/List_Window_AfterGoToKeyOutsideTheRowsRead, key 100).
            if block.is_some() && !st.borrow().window_eof {
                let r = self.reread_last_rows(st);
                self.torn_down_on_error(st, r)?;
            }
            // A card goes back to the row it started from by reading the rows from the first one again (corpus:"W1 Nav Tests":
            // GoToKey_Card_WhichRowsAreRead `goto_99_miss`).
            if !self.is_list(st) && st.borrow().host.is_none() && before_cursor == Cursor::Row && !before_draft {
                let origin = table.primary_key(&before_fields);
                let mut at = self.nav_find(st, "-")?;
                while at {
                    st.borrow_mut().cursor = Cursor::Row;
                    let r = self.arrive(st);
                    self.torn_down_on_error(st, r)?;
                    if Self::same_key(&self.row_key(&rec)?, &origin) {
                        break;
                    }
                    at = self.nav_next(st, 1)?;
                }
            }
            rec.borrow_mut().fields = before_fields.into();
            let mut s = st.borrow_mut();
            s.cursor = before_cursor;
            s.draft = before_draft;
            drop(s);
            return self.go_to_key_miss(st, result_used);
        }
        Ok(Value::Boolean(found))
    }

    /// `FindFirstField` / `FindNextField` / `FindPreviousField`: walks the rows of the view from the
    /// first row, the row after the current one, or the row before it, and stops on the first row
    /// whose control shows `value`. The Variant is type-sensitive: a Text never matches an Integer
    /// field (corpus:"Test Page Advanced"/Page_FindPreviousField_StringValue_DoesNotMatchIntegerField Page_FindPreviousField_StringValue_*). A miss
    /// leaves the cursor where it was (docs/probes-needed.md).
    pub(super) fn page_find_field(&mut self, st: &St, how: PageMethod, args: &mut [Value]) -> Result<Value, Signal> {
        if !self.has_source(st) {
            return unsupported(format!("{how} on a page without a source table"));
        }
        let Some(Value::TestControl(c)) = args.first() else {
            return unsupported(format!("{how} without a control"));
        };
        let ControlTarget::Control(idx) = control_of(c).target else {
            return unsupported(format!("{how} on a built-in control"));
        };
        let wanted = args.get(1).cloned().unwrap_or(Value::Null);
        let result_used = self.ret_used;
        let origin = self.row_key(&self.page_rec(st))?;
        let (first_step, step) = match how {
            PageMethod::FindFirstField => (PageMethod::First, PageMethod::Next),
            PageMethod::FindNextField => (PageMethod::Next, PageMethod::Next),
            _ => (PageMethod::Previous, PageMethod::Previous),
        };
        let mut at = self.page_move(st, first_step)?;
        // A search that had no row to look at (FindPreviousField on the first row) raises nothing (misc/lt-probes-needed-3/
        // corpus:"LT PnC TestPage Validation"/FindField_MissWithUnusedResult `previous`).
        let searched = matches!(at, Value::Boolean(true));
        while matches!(at, Value::Boolean(true)) {
            let here = self.control_value(st, idx)?;
            if Self::variant_matches(&here, &wanted) {
                return Ok(Value::Boolean(true));
            }
            at = self.page_move(st, step)?;
        }
        let mut key = origin;
        // The way back to the row the search started on of a list whose `Last` walked past main's block: no cell measures the
        // calls of that step (the GoToKey cells of LastOnLongListStepsAfterLast.al are the test's own steps).
        if st.borrow().last_walk.as_ref().is_some_and(|w| w.past_main_block) {
            return unsupported(
                "FindFirstField, FindNextField or FindPreviousField after Last walked a list with a function column (the calls of the way back are not pinned)",
            );
        }
        self.page_go_to_key(st, &mut key)?;
        // A Find...Field whose result is not used raises when no row carries the value
        // (corpus:"Test Page Platform Src Tests"/MissingValueRaisesRowDoesNotExist, the whole message; pages/controls/W2FindFieldAssign.al:
        // FindNextField_MissWithResultUnused and FindPreviousField_MissWithResultUnused, BC 27.5 and 29.0).
        if !result_used && searched {
            return Err(error_code("The row does not exist on the TestPage.", "TestRowNotFound"));
        }
        Ok(Value::Boolean(false))
    }

    pub(super) fn variant_matches(here: &Value, wanted: &Value) -> bool {
        let class = |v: &Value| match v {
            Value::Text(_) | Value::Code(_) => 1,
            Value::Integer(_) => 2,
            Value::BigInteger(_) => 3,
            Value::Decimal(_) => 4,
            Value::Boolean(_) => 5,
            Value::Date(..) => 6,
            _ => 0,
        };
        class(here) == class(wanted)
            && class(here) != 0
            && ops::compare(here, wanted).map(|o| o.is_eq()).unwrap_or(false)
    }

    /// A `Trap()` set on a TestPage that belongs to a routine ends with the routine; one set through
    /// a `var` parameter belongs to the caller (corpus the file header of corpus:"Test Page Trap Scope Tests").
    pub(crate) fn end_trap_scope(&mut self, frame: &crate::Frame, params: usize, by_var: &[bool]) {
        // Every call ends here; without a trap there is nothing to look at.
        if self.pages.traps.is_empty() {
            return;
        }
        for trap in self.pages.traps.clone() {
            // The trap ends with the last variable holding the page. A by-var parameter hands its page
            // back to the caller, and a page another variable still holds keeps the trap alive (corpus
            // corpus:"Test Page Trap Shared Scope"/TrapSharedByTwoLocalsSurvivesWhenOneIsAssignedOut,
            // corpus:"Test Page Trap Scope Tests" TrapAssignedOutOfALocalVariableSurvives).
            let mut local_holders = 0;
            let mut handed_back = false;
            for (i, v) in frame.locals.iter().enumerate() {
                if let Value::TestPage(st) = v {
                    if Rc::ptr_eq(st_of(st), &trap) {
                        local_holders += 1;
                        if i < params && by_var.get(i).copied().unwrap_or(false) {
                            handed_back = true;
                        }
                    }
                }
            }
            if local_holders == 0 || handed_back {
                continue;
            }
            let outside = Rc::strong_count(&trap).saturating_sub(1 + local_holders + 1);
            if outside == 0 {
                trap.borrow_mut().trapping = false;
                self.pages.traps.retain(|t| !Rc::ptr_eq(t, &trap));
            }
        }
    }

    /// A routine ends while one of its locals holds the last reference to an open TestPage whose end of scope is not pinned
    /// (see `PageClients::scope_unpinned`): the reason to refuse the call.
    pub(crate) fn end_unpinned_page_scope(
        &mut self,
        frame: &crate::Frame,
        params: usize,
        by_var: &[bool],
    ) -> Option<String> {
        if self.pages.scope_unpinned.is_empty() {
            return None;
        }
        self.pages.scope_unpinned.retain(|p| p.borrow().open);
        for page in self.pages.scope_unpinned.clone() {
            let mut local_holders = 0;
            let mut handed_back = false;
            for (i, v) in frame.locals.iter().enumerate() {
                if let Value::TestPage(st) = v {
                    if Rc::ptr_eq(st_of(st), &page) {
                        local_holders += 1;
                        if i < params && by_var.get(i).copied().unwrap_or(false) {
                            handed_back = true;
                        }
                    }
                }
            }
            if local_holders == 0 || handed_back {
                continue;
            }
            // The list and the clone above hold one reference each, and the page's own instances hold it as CurrPage.
            let own = {
                let s = page.borrow();
                let held = |i: &Rc<RefCell<al_builtins::value::Instance>>| {
                    i.borrow()
                        .globals
                        .iter()
                        .filter(|v| matches!(v, Value::TestPage(p) if Rc::ptr_eq(st_of(p), &page)))
                        .count()
                };
                s.instance.iter().map(held).sum::<usize>() + s.ext_instances.iter().map(|(_, i)| held(i)).sum::<usize>()
            };
            if Rc::strong_count(&page).saturating_sub(2 + local_holders + own) == 0 {
                self.pages.scope_unpinned.retain(|p| !Rc::ptr_eq(p, &page));
                let why = page.borrow().unpinned_state.clone().unwrap_or_else(|| {
                    if page.borrow().marked_refill_in_key.is_some() {
                        "a list in a key other than the primary key after an OnDrillDown turned MarkedOnly on and called \
                         CurrPage.Update(false) (not pinned)"
                            .into()
                    } else {
                        Self::held_above_close_scope_end(&page).unwrap_or_default().into()
                    }
                });
                return Some(format!("an open TestPage goes out of scope: {why}"));
            }
        }
        None
    }

    /// The `Trap()` waiting for page `object`, taken out of the list.
    pub(crate) fn take_trap(&mut self, object: u32) -> Option<Rc<RefCell<crate::pages::PageState>>> {
        let at = self.pages.traps.iter().position(|t| t.borrow().object == object)?;
        Some(self.pages.traps.remove(at))
    }

    // ---- pages opened by AL code ----------------------------------------------------------

    /// `Page.Run` / `Page.RunModal` (static and on a `Page` variable): opens the page for the
    /// calling AL, hands it to the bound handler (or to the `TestPage.Trap()` variable for a plain
    /// run), and for a modal run reports how it closed.
    pub(crate) fn run_page_ui(&mut self, st: &St, record: Option<Rec>, modal: bool) -> Result<Value, Signal> {
        self.run_page_ui_with(st, record, modal, false)
    }

    /// Whether the view of the page's source has a row (a probe on a copy of Rec, which keeps its filters).
    pub(super) fn page_view_has_rows(&mut self, st: &St) -> bool {
        let rec = self.page_rec(st);
        let probe = Rc::new(RefCell::new(rec.borrow().clone()));
        self.ret_used = true;
        !matches!(
            self.record_op(RecordOp::FindFirst, &probe, &mut []),
            Ok(Value::Boolean(false))
        )
    }

    /// [`run_page_ui`](Self::run_page_ui); `field`: the call had a field argument (`Page.RunModal(Id, Rec, Rec.Field)`).
    /// With no handler for the page the field changes nothing: the unhandled-UI error is the same as without it
    /// (corpus:"LT P70 RunModal Field"), and with a TestPage handler neither (corpus:"LT P106 Run Static").
    /// With a Page-typed handler a LookupOK answer is refused ([`Self::field_argument_answer`]).
    pub(crate) fn run_page_ui_with(
        &mut self,
        st: &St,
        record: Option<Rec>,
        modal: bool,
        field: bool,
    ) -> Result<Value, Signal> {
        // A new run forgets what an earlier Page-typed handler set (`handler_set_record`).
        st.borrow_mut().handler_set_record = false;
        let handed = record.clone();
        let object = st.borrow().object;
        self.clientless_page_ui_guard()?;
        if let Some(refused) = self.install_page_run(object as usize, modal) {
            // Pinned for `Page.Run(Id)` and `Page.RunModal(Id)` alone (corpus:"LT RL Install Ui Subs"/TryPageRun, corpus:"LT CM Install"/TryPageRunModal).
            if (record.is_some() || field) && matches!(refused, Signal::Error(_)) {
                return unsupported(
                    "Page.Run or RunModal with a record in install code: the error is pinned only without one",
                );
            }
            return Err(refused);
        }
        let mut st = st.clone();
        let mut trapped = false;
        if !modal {
            if let Some(trap) = self.take_trap(object) {
                trap.borrow_mut().trapping = false;
                super::page_run_close::PageRun::catch_by_trap(&trap, &st);
                // A variable that still holds an open page closes it first, as Close() does: OnQueryClosePage(OK), then OnClosePage
                // with the old record (ui-handlers/F3TrappedAndModal.al:Trap_02_SameVariableTrappedAgain line 36).
                if trap.borrow().open {
                    let a = self.close_action(&trap, "Close");
                    self.close_with(&trap, &a, false, false)?;
                }
                // The trapped variable receives the page and keeps it open for the test. A `Page`
                // variable that was set up first hands its instance over
                // (corpus:"POI Tests"/POI_SetterBeforeTrappedRun_RunsAfterOnInitAndSurvives POI_SetterBeforeTrappedRun_...).
                self.adopt_instance(&st, &trap);
                st = trap;
                trapped = true;
            } else if !self.pages.traps.is_empty() {
                return unsupported("a Trap() for another page than the one Page.Run opens");
            }
        }
        if st.borrow().open {
            if !trapped {
                return unsupported("running a page that is already open");
            }
            self.mark_closed(&st);
        }
        if modal {
            if let Some(handler) = self.take_typed_modal_handler(object) {
                let answer = self.answer_typed_modal(&st, record, handler)?;
                return self.field_argument_answer(field, answer);
            }
        } else if !trapped && self.has_typed_page_handler(object) {
            // A Page-typed PageHandler of a Page.Run without a record: the handler runs on the page object, no page trigger runs
            // before it (no OnOpenPage) and GetRecord hands a blank record (corpus:"LT Y14 PG Tests"/PageTypedPageHandler_PageRun
            // PageTypedPageHandler_PageRun, corpus master).
            // With a record no page trigger runs either, before or after the handler; the page's Rec holds the record's values
            // (GetRecord and the page's procedures see it, also a row that is not stored) without its filters, and a field
            // argument changes nothing (corpus:"LT Y17 PH Tests"/PageTypedHandler_RunWithRecord_GetRecord _GetRecord, corpus:"LT Y17 PH Tests"/PageTypedHandler_RunWithRecord_EmptyHandler
            // _EmptyHandler, corpus:"LT Y17 PH Tests"/PageTypedHandler_RunWithRecord_PageProcedure _PageProcedure, corpus:"LT Y17 PH Tests"/PageTypedHandler_RunWithRecord_Close _Close, corpus:"LT Y17 PH Tests"/PageTypedHandler_RunWithFilteredRecord_List _FilteredRecord_List `filter=`, corpus:"LT Y17 PH Tests"/PageTypedHandler_RunWithUnstoredRecord _UnstoredRecord, corpus:"LT Y17 PH Tests"/PageTypedHandler_RunWithRecordAndField
            // _RecordAndField).
            // A Page variable set up with SetRecord or SetTableView hands the handler its own instance (its globals, its Rec);
            // after the run, set up or not, the variable starts again from a new instance with nothing set (corpus:"LT Y17 PH Tests"/PageTypedHandler_SetUpVariable_Run _SetUpVariable_Run `tag after
            // run` = '', corpus:"LT Y17 PH Tests"/PageTypedHandler_SetUpVariable_SetTableView_Run _SetTableView_Run `reccode()`, corpus:"LT Y17 PH Tests"/PageTypedHandler_SetUpVariable_RunTwice _RunTwice `handler2 tag=;reccode()`).
            // A variable its own procedures set up (Rec.Copy(Temp, true), Rec.Get, a global) hands the handler that instance as it
            // is, and a temporary record handed to a page over a temporary source shares its rows, filters and position with the
            // page's Rec (`typed_handler_temp_record`).
            // A static Page.Run(Id, Rec) made the instance already, to check the record's table (`page_op`).
            let set_up = st.borrow().set_record.is_some();
            let handler = self.take_typed_handler(UiKind::Page, object).expect("checked above");
            if !set_up {
                if let Some(r) = &record {
                    self.construct_page(&st)?;
                    if self.has_source(&st) {
                        let rec = self.page_rec(&st);
                        self.typed_handler_record(&rec, r)?;
                    }
                }
            }
            let r = self.answer_typed_page(&st, handler);
            {
                let mut s = st.borrow_mut();
                s.instance = None;
                s.ext_instances.clear();
                s.inited = false;
                s.set_record = None;
                s.set_view = false;
            }
            r?;
            return Ok(Value::Null);
        }
        // A second non-modal Run of a Page variable runs its OnInit again (pages/lifecycle/
        // corpus:"LT PgVar Tests"/PageVar_RunTwiceOnOneVariable `IOIO`); a second RunModal does not
        // (corpus:"W2 Init Tests"/PageVariable_RunModalTwice). A run of the other kind than the one before, and a
        // second non-modal run of a page with variables of its own (whether they keep their values is not pinned), are refused.
        let last = st.borrow_mut().last_run_modal.replace(modal);
        if let (false, Some(last)) = (trapped, last) {
            if last != modal {
                return unsupported(
                    "a Page variable run modal after a non-modal run, or the other way round (whether OnInit runs again is not pinned)",
                );
            }
            if !modal {
                let own_globals = self.engine.program.objects[object as usize].globals.iter().any(|g| {
                    !["Rec", "xRec", "CurrPage"]
                        .iter()
                        .any(|n| g.name.eq_ignore_ascii_case(n))
                });
                if own_globals {
                    return unsupported(
                        "a second non-modal Run of a Page variable whose page has variables of its own (whether they keep their values is not pinned)",
                    );
                }
                st.borrow_mut().inited = false;
            }
        }
        let kind = if modal { UiKind::ModalPage } else { UiKind::Page };
        self.begin_handled_run(&st, modal, trapped);
        let handler = self.open_page(
            &st,
            PageMode::Edit,
            record.clone(),
            if trapped { None } else { Some(kind) },
        )?;
        let Some(handler) = handler else {
            return Ok(Value::Null);
        };
        let answer = match self.answer_page(&st, handler, modal) {
            // OK on the lookup list of a static Page.RunModal(Id, Rec) that shows no row fails, and the record the call was given
            // comes back without its filters, its values kept (corpus PR 896, corpus:"LT Y9 Lookup No Row"
            // Y9_Lookup_RunModalIdRec_FilteredToNoRow_Ok `filters=`, _EmptyTable_PrefilledRec_Ok `id=5|grp=Q|qty=9`).
            Err(Signal::Error(e))
                if e.code == "TestActionNotFound"
                    && e.message.starts_with("The built-in action = OK ")
                    && st.borrow().lookup_kind == LookupKind::StaticRunModal =>
            {
                // Page.RunModal(0, Rec) over the table's LookupPageId with a FilterGroup 2 filter and a view on the key leaves the
                // record's filters as they were (corpus:"LT Y14 LK Tests"/Lookup_ViewMatchesNoRow_TableWithRows `rows rows` 0, corpus master). Which of
                // the two makes the difference is not pinned: one without the other is refused.
                if let Some(r) = &handed {
                    let other_group = r.borrow().filters.iter().any(|f| f.group != 0);
                    let from_table = st.borrow().lookup_page_from_table;
                    match (from_table, other_group) {
                        (false, false) => r.borrow_mut().filters.clear(),
                        (true, true) => {}
                        _ => {
                            return unsupported(
                                "the filters of the record after OK fails on a lookup with no row, for Page.RunModal(0, Rec) without a filter in another filter group or a page id with one (not pinned)",
                            );
                        }
                    }
                }
                return Err(Signal::Error(e));
            }
            other => other?,
        };
        // With a TestPage handler the field argument changes nothing: what the handler sees, the action and the record after
        // the call are those of the call without it, for a field number, a field value, a FieldRef and an Integer of another
        // table, on a list and a card, with OK, Cancel, a Close action, a pick and a FilterGroup 2 filter
        // (corpus:"LT P106 Run Static"/P106_RunModal_NumRecFieldNo_List, corpus:"LT P106 Run Static"/P106_RunModal_NumRecFieldNo_Pick, corpus:"LT P106 Run Static"/P106_RunModal_NumRecFieldNo_Filtered, corpus:"LT P106 Run Static"/P106_RunModal_NumRecFieldNo_Card, corpus:"LT P106 Run Static"/P106_RunModal_NumRecFieldNo_CardEdit, corpus:"LT P106 Run Static"/P106_RunModal_NumRecFieldAny, corpus:"LT P106 Run Static"/P106_RunModal_NumRecFieldRef, corpus:"LT P106 Run Static"/P106_RunModal_NumRecFieldRef_Pick, corpus:"LT P106 Run Static"/P106_RunModal_NumRecFieldRef_Card, corpus:"LT P106 Run Static"/P106_RunModal_Group_Variants, corpus:"LT P106 Run Static"/P106_Run_NumRecFieldNo_List, corpus:"LT P106 Run Static"/P106_Run_NumRecFieldNo_Card, corpus:"LT P106 Run Static"/P106_Run_NumRecFieldNo_CardEdit, corpus:"LT P106 Run Static"/P106_Run_NumRecFieldAny, corpus:"LT P106 Run Static"/P106_Run_LiteralNumbers, corpus:"LT P106 Run Static"/P106_RunModal_LiteralNumbers, corpus:"LT P106 Run Static"/P106_BP_RunModal_IntegerFieldOfAnotherTable, corpus:"LT P106 Run Static"/P106_BP_RunModal_IntegerVariableFromAnotherTable, corpus:"LT P106 Run Static"/TryRunModal P106_RunModal_NumRecField*, P106_Run_NumRecField*,
        // P106_BP_*; corpus:"LT P106 Run Static"/RP_RunModal_FieldArg_FilterGroup2_GoToRecord, corpus:"LT P106 Run Static"/RP_RunModal_FieldArg_FilterGroup2_GoToRecordOutsideFilter, corpus:"LT P106 Run Static"/RP_RunModal_FieldArg_ReadOnlyList_NoFilter, corpus:"LT P106 Run Static"/RP_Run_FieldArg_FilterGroup2_GoToRecord RP_RunModal_FieldArg_*, RP_Run_FieldArg_FilterGroup2_GoToRecord; al-runner issue 5753).
        self.hand_back_selection(&st, &handed, &answer);
        // After a LookupOK the page variable holds the row the page closed on, and the next run of the variable opens on it;
        // after OK it does not (corpus:"LT P106 Run Instance"/P106_Inst_RunModal_LookupMode,
        // P106_Inst_RunModal_List).
        if modal && matches!(&answer, Value::Option(o, m) if m.get(*o as usize).is_some_and(|n| n == "LookupOK")) {
            let instance = st.borrow().instance.clone();
            let slot = self.engine.program.objects[object as usize].rec_slot;
            if let (Some(inst), Some(slot)) = (instance, slot) {
                let global = inst.borrow().globals[slot].clone();
                if let Value::Record(src) = global {
                    let mut copy = src.borrow().clone();
                    copy.filters.clear();
                    st.borrow_mut().set_record = Some(Rc::new(RefCell::new(copy)));
                }
            }
        }
        Ok(answer)
    }

    /// What `Page.RunModal(Id, Rec, Field)` does with the field when a Page-typed handler answered. Only an answer other than
    /// LookupOK is accepted, and then the field keeps its value (corpus:"LT F3 RunModal Field"/Card_PageTypedHandler, corpus:"LT F3 RunModal Field"/Dialog_OK Card_PageTypedHandler,
    /// corpus:"LT F3 RunModal Field"/Dialog_PageTypedHandler, corpus:"LT F3 RunModal Field"/List_PageTypedHandler: the handler leaves Response, the action is None and the field and
    /// the row keep their values; the TestPage handlers are pinned by corpus:"LT P106 Run Static"). Microsoft's Segment Line.RunCreateInteraction
    /// runs `PAGE.RunModal(PAGE::"Create Interaction", Rec, "Interaction Template Code")` and Tests-Marketing answer it with a
    /// Page-typed handler that leaves Response alone (33 tests). A LookupOK answer stays refused.
    fn field_argument_answer(&self, field: bool, answer: Value) -> Result<Value, Signal> {
        if !field {
            return Ok(answer);
        }
        let lookup_ok = matches!(&answer, Value::Option(o, m) if m.get(*o as usize).is_some_and(|n| n == "LookupOK"));
        if lookup_ok {
            return unsupported(FIELD_ARGUMENT_WITH_HANDLER);
        }
        Ok(answer)
    }

    /// A `[ModalPageHandler]` typed as the Page itself (corpus:"PS Modal Typed Probe"): the handler gets the page
    /// object the code ran, never opened. `GetRecord` gives the record `RunModal` was given (an empty one when none),
    /// `LookupMode` is Yes, `SetRecord` and `GetRecord` work on it, `Response` arrives as None, and the value the
    /// handler leaves in it is what `Page.RunModal` answers. Whether the page's own triggers run is not pinned, so a
    /// page that declares one is refused.
    /// A Page-typed `[PageHandler]` for a Page.Run without a record ([`Self::run_page_ui_with`]): OnInit runs when the page object
    /// is made, no other trigger before the handler (corpus:"LT Y14 PG Tests"/PageTypedPageHandler_PageRun, corpus master: no `open` in the log).
    fn answer_typed_page(&mut self, st: &St, handler: Handler) -> Result<(), Signal> {
        self.construct_page(st)?;
        {
            let mut s = st.borrow_mut();
            s.typed_handler = true;
            s.typed_run_handler = true;
            s.handler_set_record = false;
            s.cursor = Cursor::Row;
        }
        let (hobject, hroutine, hinst) = handler;
        self.ui_state.page_handler_depth += 1;
        let handled = self.call(hobject, hroutine, hinst, vec![page_value(st)]);
        self.ui_state.page_handler_depth -= 1;
        {
            let mut s = st.borrow_mut();
            s.typed_handler = false;
            s.typed_run_handler = false;
            s.cursor = Cursor::None;
        }
        handled.map(|_| ())
    }

    pub(super) fn answer_typed_modal(
        &mut self,
        st: &St,
        record: Option<Rec>,
        handler: Handler,
    ) -> Result<Value, Signal> {
        // OnInit runs when the page object is made, before the handler starts; no other trigger of the page runs for the call
        // (corpus:"LT P136 TP Tests"/P136_ModalHandler_TypedPage_OnInitList_LookupOK, corpus:"LT P136 TP Tests"/P136_ModalHandler_TypedPage_OnInitCard, and the
        // list and card pages there that declare OnOpenPage, OnAfterGetRecord, OnQueryClosePage and OnClosePage).
        self.construct_page(st)?;
        if self.has_source(st) {
            if let Some(r) = &record {
                let rec = self.page_rec(st);
                // The record of a SetTableView alone is a view: it carries no position, so it does not replace the Rec the
                // page's own code set (Contact Profile Answers.SetRunFromForm does `Rec := ProfileQuestionnaireLine` after the test's
                // SetTableView; its handler then reads Rec."Line No."). Pinned for a row inside and outside the view:
                // corpus:"LT THR Tests"/SettableView_ThenAssignRecInsideView, corpus:"LT THR Tests"/SettableView_ThenAssignRecOutsideView.
                let table = r.borrow().table as usize;
                let blank = self.initial_fields(table);
                let view_only = st.borrow().set_view && Value::all_identical(&r.borrow().fields, &blank);
                if !view_only {
                    self.typed_handler_record(&rec, r)?;
                }
            }
        }
        {
            // The handler reads the lookup mode the run gave the page: Yes for the static Page.RunModal, which sets it, and the
            // variable's own for a Page variable, No unless LookupMode(true) was called (errors/lt-ms-refusals-128/
            // P128ModalOnInit.al:175 `lookup=Yes`, :210 P128_TypedModalHandler_PageWithOnInit_PageVariable `lookup=No`).
            let mut s = st.borrow_mut();
            s.typed_handler = true;
            s.handler_set_record = false;
            s.cursor = Cursor::Row;
        }
        let (hobject, hroutine, hinst) = handler;
        let none = al_builtins::value::ACTION_MEMBERS
            .iter()
            .position(|m| *m == "None")
            .unwrap_or(0) as i32;
        let members: std::sync::Arc<[String]> = al_builtins::value::ACTION_MEMBERS
            .iter()
            .map(|m| m.to_string())
            .collect();
        self.ui_state.page_handler_depth += 1;
        let handled = self.call(
            hobject,
            hroutine,
            hinst,
            vec![page_value(st), Value::Option(none, members)],
        );
        self.ui_state.page_handler_depth -= 1;
        {
            let mut s = st.borrow_mut();
            s.typed_handler = false;
            s.cursor = Cursor::None;
        }
        let (_, finals) = handled?;
        match finals.get(1) {
            Some(v @ Value::Option(..)) => {
                // LookupOK hands the page's record back to the record RunModal was given, as the TestPage handlers do (hand_back_selection).
                // Pinned for a Page-typed handler that calls SetRecord (Saved Segment Criteria List: ReuseCriteria reads the record it passed):
                // corpus:"LT THR Tests"/RunModalWithRecord_HandlerSetRecord_LookupOK, with Cancel and with no
                // SetRecord as the contrast (:RunModalWithRecord_HandlerSetRecord_Cancel, :RunModalWithRecord_NoSetRecord_LookupOK).
                let lookup_ok = matches!(v, Value::Option(n, m) if m.get(*n as usize).is_some_and(|a| a == "LookupOK"));
                if let (true, Some(r), true) = (lookup_ok, &record, self.has_source(st)) {
                    let page_rec = self.page_rec(st);
                    if page_rec.borrow().table == r.borrow().table
                        && page_rec.borrow().fields.len() == r.borrow().fields.len()
                    {
                        let fields = page_rec.borrow().fields.clone();
                        if !Value::all_identical(&fields, &r.borrow().fields) {
                            r.borrow_mut().fields = fields;
                        }
                    }
                }
                Ok(v.clone())
            }
            other => unsupported(format!(
                "a Page-typed ModalPageHandler left {} in Response",
                other.describe()
            )),
        }
    }

    /// Hands the open page `st` to its handler, closes it if the handler left it open, and for a
    /// modal page reports how it closed.
    pub(super) fn answer_page(&mut self, st: &St, handler: Handler, modal: bool) -> Result<Value, Signal> {
        let (hobject, hroutine, hinst) = handler;
        let st = st.clone();
        st.borrow_mut().close.handler_started();
        let caught_before = self.caught_errors();
        self.ui_state.page_handler_depth += 1;
        let handled = self.call(hobject, hroutine, hinst, vec![page_value(&st)]);
        self.ui_state.page_handler_depth -= 1;
        if let Err(e) = handled {
            if matches!(e, Signal::Error(_)) && st.borrow().open {
                self.close_page_after_handler_error(&st, &e, modal, caught_before)?;
            }
            self.mark_closed(&st);
            return Err(e);
        }
        if modal && st.borrow_mut().close.take_test_vetoed_in_handler() {
            // A TestPage.Close() the page's OnQueryClosePage refused in the handler: RunModal raises, no OnClosePage runs
            // (pages/triggers/PageModalQueryCloseVeto.al:167 Modal_HandlerClose_VetoAlways, :236
            // Modal_HandlerOkThenClose_VetoAlways). Only a veto by the page's own trigger is pinned.
            self.refuse_unpinned_modal_veto(&st)?;
            st.borrow_mut().modal = false;
            let id = crate::object_ids::declared_id(self.engine.program.objects[st.borrow().object as usize].id)?;
            return Err(error_code(
                format!("The RunModal procedure could not close the page {id} as it has already been closed."),
                "TestCodeUnit",
            ));
        }
        // A plain `TestPage.Close()` in the handler of a modal page: RunModal raises; the static RunModal of a Dialog page, with
        // and without a record (corpus:"LT CB Handler Tests"/ModalHandler_CallsClose_RunModalOutcome), and a Page
        // variable's RunModal of a Card given SetRecord, whose Rec is the blank record without filters afterwards
        // (corpus:"LT BL Unopened CurrPage"/Update_Then_RunModal_Card_HandlerCloses `rec-after-close`), and a lookup List
        // after an open over an empty view (`empty_open_test_close_measured`).
        let closed_in_handler = st.borrow_mut().close.take_test_closed_in_handler();
        if modal && closed_in_handler && !self.relation_closed_in_handler(&st) {
            let page_type = self.engine.object_facts[st.borrow().object as usize]
                .page_type_lower()
                .to_string();
            let pinned = matches!(
                (page_type.as_str(), st.borrow().modal_run),
                ("standarddialog", ModalRun::Static) | ("card", ModalRun::Variable)
            ) || self.empty_open_test_close_measured(&st)?;
            if !pinned {
                return unsupported(
                    "a TestPage.Close() in a ModalPageHandler of a page type or run other than a static RunModal of a StandardDialog or a Page variable's RunModal of a Card (not pinned)",
                );
            }
            st.borrow_mut().modal = false;
            if let Some(inst) = st.borrow().instance.clone() {
                let object = st.borrow().object as usize;
                if let Some(slot) = self.engine.program.objects[object].rec_slot {
                    if let Value::Record(r) = inst.borrow().globals[slot].clone() {
                        let initial = self.initial_fields(r.borrow().table as usize);
                        let mut r = r.borrow_mut();
                        r.fields = initial;
                        r.filters.clear();
                    }
                }
            }
            let id = crate::object_ids::declared_id(self.engine.program.objects[st.borrow().object as usize].id)?;
            return Err(error_code(
                format!("The RunModal procedure could not close the page {id} as it has already been closed."),
                "TestCodeUnit",
            ));
        }
        if st.borrow().open {
            let a = self.unattended_action(&st);
            // A save at close that raises: pages/modal_close_save_error.rs.
            self.close_modal_left_open(&st, a)?;
            if st.borrow().open {
                // The platform closes the page the handler left open, and OnQueryClosePage
                // raises again: a second message, a second refusal. The caller gets control back
                // with the page gone and no action completed; the page's writes stay (corpus
                // corpus:"QCM Query Close Msg Tests":
                // ErrorInQueryClosePage_MessageConsumed_CallerRegainsControl, ..._SettlesThePagesUncommittedWrite).
                // A refusal by a plain `false` of a modal page's own OnQueryClosePage: RunModal answers None without an error,
                // the last error is the veto's, and OnClosePage does not run (pages/triggers/
                // PageModalQueryCloseVeto.al:275 Modal_HandlerDoesNothing_VetoAlways; after a vetoed OK or Cancel in the
                // handler the platform asks once more with its own action, :129, :148, :255; the next run is a clean one, :309).
                let vetoed = st.borrow().close.vetoed();
                if !(modal && (st.borrow().close.error() || vetoed)) {
                    return unsupported("a page whose OnQueryClosePage refused the platform's close");
                }
                if vetoed {
                    self.refuse_unpinned_modal_veto(&st)?;
                    self.last_error = crate::pages::state::veto_error();
                }
                self.mark_closed(&st);
                st.borrow_mut().result = Some("None".into());
            }
        }
        // A handler that left its page torn down closed it without OK (corpus
        // testpage/lifecycle/TestPageTeardown.al:1930; the non-lookup reading is docs-only).
        if modal && !st.borrow().open && st.borrow().result.is_none() {
            let a = self.close_action(&st, "Cancel");
            st.borrow_mut().result = Some(a);
        }
        let result = st.borrow().result.clone();
        st.borrow_mut().modal = false;
        if !modal {
            return Ok(Value::Null);
        }
        let name = result.unwrap_or_else(|| "None".into());
        let members: std::sync::Arc<[String]> = al_builtins::value::ACTION_MEMBERS
            .iter()
            .map(|m| m.to_string())
            .collect();
        let ordinal = al_builtins::value::ACTION_MEMBERS
            .iter()
            .position(|m| *m == name)
            .unwrap_or(0) as i32;
        Ok(Value::Option(ordinal, members))
    }

    // ---- writing ------------------------------------------------------------------------
}

pub(super) fn s_window_key(_: &Session, st: &St, i: usize) -> Option<Vec<Value>> {
    st.borrow().window.get(i).map(|w| w.key.clone())
}
