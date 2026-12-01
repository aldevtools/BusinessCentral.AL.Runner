//! `TestPage.Filter` / `TestPart.Filter` (the `TestFilter` handle): the test's way to change which
//! rows an open page has and in what order. It writes the page's user filter, filter group 0
//! (corpus testpage/filters/TestTestFilter.al, TestTestFilterFilterGroups.al).

use super::part_filter_find::FindPartAt;
use super::pinned_shape::TestCall;
use super::*;
use al_builtins::assumptions::{Assumption, assume};
use al_builtins::describe::Describe;
use al_builtins::filter::FieldFilter;
use al_builtins::page_op::PageMethod;

impl Session {
    pub(super) fn filter_handle(&self, st: &St) -> Value {
        test_control(st.clone(), ControlTarget::Filter)
    }

    /// The `TestFilter.*` methods on the page `st`.
    pub(super) fn test_filter_op(&mut self, method: PageMethod, st: &St, args: &mut [Value]) -> Result<Value, Signal> {
        if !self.has_source(st) {
            return unsupported("TestFilter on a page without a source table");
        }
        let rec = self.page_rec(st);
        let table = self.table(&rec)?;
        match method {
            // The first filter on the field across the filter groups, in the order they were
            // written (corpus testpage/filters/TestTestFilterFilterGroups.al:3 and 4). A tree's cut is no filter of the page
            // (Y28CollapsedTreeTests.al:40 Y28_CollapsedOpenAndWalk `testpage-filter-indent` reads ``, `apply_tree_cut`).
            PageMethod::GetFilter => {
                let pos = field_arg(args, 0)?;
                self.refuse_link_filter_of_unsaved_host(st, pos)?;
                let first = rec
                    .borrow()
                    .filters
                    .iter()
                    .find(|f| f.field == pos && f.group != super::open::TREE_GROUP)
                    .cloned();
                if st.borrow().unpinned_filter_fields.contains(&pos) {
                    return unsupported(
                        "TestFilter.GetFilter of a SourceTableView const(0D) or filter(0D) (the filter text is not pinned)",
                    );
                }
                // With MarkedOnly it reads the page's own filters, the dropped ones gone (pages/or-filter-groups-on-page-rec/
                // Y50OrGroupPageRec.al:491 G521_OnOpenPage_OrMarks_TestPageFilter `getfilter` = `Yes/`).
                if st.borrow().or_group_dropped && !rec.borrow().marked_only {
                    return unsupported(
                        "TestFilter.GetFilter on a page whose OnOpenPage left FilterGroup(-1) filters (not pinned)",
                    );
                }
                use al_builtins::filter::FilterExpr;
                use al_builtins::value::RtType;
                // A SourceTableView `filter(Member)` on an Enum and `const(Member)` on an Option read as the member's number
                // (pages/view-filters/ViewConstBlankCode.al:490, `views::page_source_view`), on a page the test opened, while the
                // test set no filter of its own on the field (pinned only that way; otherwise the earlier rules below).
                let own_filter = || rec.borrow().filters.iter().any(|g| g.field == pos && g.group != 2);
                if let Some(f) = first
                    .as_ref()
                    .filter(|f| f.group == 2 && st.borrow().view_number_fields.contains(&pos) && !own_filter())
                {
                    if let Some(t) = super::filter_link_numbers::link_filter_numbers(&f.expr) {
                        return Ok(Value::Text(t.into()));
                    }
                }
                // A part's SubPageLink filter on an Option or Enum field reads as member numbers (filter_link_numbers).
                if let (RtType::Option(_) | RtType::Enum(_), Some(f)) = (&table.fields[pos].ty, first.as_ref()) {
                    if f.group == super::parts::LINK_GROUP {
                        if let Some(t) = super::filter_link_numbers::link_filter_numbers(&f.expr) {
                            return Ok(Value::Text(t.into()));
                        }
                    } else if rec
                        .borrow()
                        .filters
                        .iter()
                        .any(|g| g.field == pos && g.group == super::parts::LINK_GROUP)
                    {
                        // The part sets its own filter on the field next to the link: BC reads numbers for equal filters
                        // (Y42LinkQuotedMember.al:342 Lq_Option_PartAlsoSetsFilter); other combinations are not pinned.
                        return unsupported(
                            "TestFilter.GetFilter of an Option or Enum field with the part's own filter next to its SubPageLink (not pinned)",
                        );
                    }
                }
                if let (RtType::Enum(id), Some(f)) = (&table.fields[pos].ty, first.as_ref()) {
                    self.enum_ml_filter_check(&table, f)?;
                    if let Some(t) = self.enum_filter_text(*id, &f.expr, f.group)? {
                        return Ok(Value::Text(t.into()));
                    }
                }
                match (&table.fields[pos].ty, first.as_ref().map(|f| &f.expr)) {
                    // A typed single value on an Enum field (SetRange on the record handed to the page, a RunPageLink `field()`, a
                    // SourceTableView `const`) reads as the ordinal; a filter given as text keeps the names (pages/run-modal/
                    // CePageRun.al SetTableView_ConflictingFilterOnTheSameField `Kind=1`, SetTableView_FilterOnAnotherField `Kind=0`,
                    // SetTableView_WiderFilterOnTheSameField `Kind=A|B`; testpage/CdTestPageLeads.al:626
                    // Item61_RunPageLinkEnumKey_ByField_New `2`, :650 _ByConst_New `Second`).
                    (RtType::Enum(_), Some(FilterExpr::Range(Some(a), Some(b)))) => {
                        let (Value::Enum(_, x), Value::Enum(_, y)) = (a, b) else {
                            return unsupported("TestFilter.GetFilter of an Enum range that holds no Enum value");
                        };
                        // A range of two values reads as the two ordinals, from SetRange and from a SetFilter text range alike
                        // (testpage/CdTestPageLeads.al:923 SH_TestPageFilter_GetFilter_EnumRangeAndList
                        // `SetRange First..Second = 0..1`, `Second..Third = 1..2`, `SetFilter text First..Second = 0..1`), and over
                        // more than two ordinals (pages/view-filters/Y76TestFilterEnum.al:122 `0..2`, `0..7`).
                        if x != y {
                            return Ok(Value::Text(format!("{x}..{y}").into()));
                        }
                        return Ok(Value::Text(x.to_string().into()));
                    }
                    // `<>` with a typed Enum value reads as the ordinal too (CdTestPageLeads.al:923, `SetFilter <>%1 Second = <>1`); a
                    // `%1|%2` list keeps the names (`First|Third`, the default text below).
                    (RtType::Enum(_), Some(FilterExpr::Ne(Value::Enum(_, x)))) => {
                        return Ok(Value::Text(format!("<>{x}").into()));
                    }
                    // `<>` and the first member of an Option, typed by the test, reads as `<>0` (`filter_option_ne.rs`).
                    (RtType::Option(_), Some(FilterExpr::Ne(_)))
                        if self.option_ne_reads_number(st, &rec, &table, first.as_ref()) =>
                    {
                        return Ok(Value::Text("<>0".to_string().into()));
                    }
                    // A Boolean that a SourceTableView (group 2) or an action's RunPageView (group 3) filters with `const(true)`
                    // reads `1` (testpage/RzRunPageLinkView.al:62 RZ_Link_WhereView_I1, :112
                    // RZ_LinkAndRunPageViewWhere_DescendingView_I1). `const(false)` there is not pinned.
                    (RtType::Boolean, Some(e @ (FilterExpr::Range(Some(_), Some(_)) | FilterExpr::Eq(_))))
                        if matches!(first.as_ref().map(|f| f.group), Some(2 | 3)) =>
                    {
                        let ends = match e {
                            FilterExpr::Range(Some(a), Some(b)) => (a, b),
                            FilterExpr::Eq(a) => (a, a),
                            _ => unreachable!("matched above"),
                        };
                        return match ends {
                            (Value::Boolean(true), Value::Boolean(true)) => Ok(Value::Text("1".to_string().into())),
                            _ => unsupported(
                                "TestFilter.GetFilter of a Boolean that a page or action view filters to false (not pinned)",
                            ),
                        };
                    }
                    (RtType::Option(_), Some(FilterExpr::Range(Some(_), Some(_)))) => {
                        return unsupported("TestFilter.GetFilter of an Option field filtered by a value (not pinned)");
                    }
                    _ => {}
                }
                match first {
                    Some(f) => Ok(Value::Text(self.filter_text(&f.expr)?.into())),
                    None => Ok(Value::Text(String::new().into())),
                }
            }
            PageMethod::SetFilter => {
                let pos = field_arg(args, 0)?;
                let text = match args.get(1) {
                    Some(Value::Text(t) | Value::Code(t)) => t.clone(),
                    other => return unsupported(format!("TestFilter.SetFilter with {}", other.describe())),
                };
                let ty = table.fields[pos].ty.clone();
                // `Filter.SetFilter(Active, 'true')` and `'false'` on a Boolean field change nothing the handler of a modal list sees: the rows
                // stay as the record handed to RunModal left them (pages/triggers/ModalListNewRowKeyFilters.al:
                // P157_HandlerSetFilter_NoRecFilters, _WithTwoKeyFilters, _MatchesNothing, _NonKeyRecFilter). Whether it is the Boolean
                // words or the modal list that matters is not probed (docs/probes-needed.md).
                if matches!(ty, al_builtins::value::RtType::Boolean)
                    && matches!(text.trim().to_ascii_lowercase().as_str(), "true" | "false")
                {
                    return Ok(Value::Null);
                }
                // An empty text or one of spaces takes the user's filter off the field: GetFilter reads empty and every row shows
                // (testpage/AoTests.al:673-695 TestFilter_SetFilterSpace, _SetFilterEmpty, :930-940
                // SF_TestFilter_SetFilterTwoSpaces).
                if text.trim().is_empty() {
                    rec.borrow_mut().filters.retain(|f| !(f.field == pos && f.group == 0));
                    st.borrow_mut().note_test_filter(pos, None);
                    self.filter_changed(st, true)?;
                    return Ok(Value::Null);
                }
                // A text that starts with `=` sets no filter in the cells `eq_text_sets_no_filter` measured and leaves an earlier
                // filter on the field as it was (testpage/filters/TempListOffPageBooleanFilter.al:343-348, :447; corpus PR 1392
                // WorksheetEnumEqFilter.al:565). Where the page stands right after it is not measured (each measured case moves with
                // First() next); the page reads its view again, as after the empty text.
                if self.eq_text_sets_no_filter(st, &rec, &table, pos, &text)? {
                    self.filter_changed(st, true)?;
                    return Ok(Value::Null);
                }
                self.relation_field_no_page_filter(&rec, pos, self.field_page_open(st))?;
                let expr = self
                    .parse_filter_text(&text, &ty)
                    .map_err(|e| Signal::unsupported(format!("TestFilter.SetFilter: {e}")))?;
                // The user filter is group 0, whatever group OnOpenPage left active; setting a
                // field's filter again replaces the group-0 one.
                let page_view_kept = crate::consistent_marks::page_view_group0_kept(&rec);
                {
                    // In place when there is one: group 0 keeps its place ahead of the groups the
                    // page wrote after it (corpus testpage/filters/TestTestFilterFilterGroups.al:4).
                    let mut r = rec.borrow_mut();
                    st.borrow_mut()
                        .note_test_filter(pos, Some((text.to_string(), expr.clone())));
                    match r.filters.iter().position(|f| f.field == pos && f.group == 0) {
                        Some(i) => r.filters[i].expr = expr,
                        None => r.filters.push(FieldFilter {
                            lang: al_builtins::filter::filter_language(),
                            field: pos,
                            expr,
                            group: 0,
                        }),
                    }
                }
                crate::consistent_marks::page_view_group0_follow(&rec, page_view_kept, Some(pos));
                self.filter_changed(st, true)?;
                Ok(Value::Null)
            }
            PageMethod::CurrentKey => {
                let key = rec.borrow().key;
                let names: Vec<&str> = table.keys[key].iter().map(|&p| table.fields[p].name.as_str()).collect();
                Ok(Value::Text(names.join(",").into()))
            }
            PageMethod::SetCurrentKey => {
                let mut wanted = Vec::new();
                for i in 0..args.len() {
                    wanted.push(field_arg(args, i)?);
                }
                let Some(key) = table
                    .keys
                    .iter()
                    .position(|k| k.len() >= wanted.len() && k[..wanted.len()] == wanted[..])
                else {
                    return unsupported("TestFilter.SetCurrentKey without a matching key (error text not pinned)");
                };
                rec.borrow_mut().key = key;
                self.filter_changed(st, false)?;
                Ok(Value::Null)
            }
            PageMethod::Ascending => match args.first() {
                Some(v) => {
                    rec.borrow_mut().ascending = ops::truthy(v)?;
                    self.filter_changed(st, false)?;
                    Ok(Value::Null)
                }
                None => Ok(Value::Boolean(rec.borrow().ascending)),
            },
            other => unsupported(format!("TestFilter.{other}")),
        }
    }

    /// After `Filter.SetFilter` a top-level List page whose row triggers are OnAfterGetRecord alone and whose view holds a row
    /// reads its window, and the runner then reads the row it stands on once more, as on a page with OnAfterGetCurrRecord
    /// (pages/triggers/PnF04ListOpenReads.al:165 ListOpen_FilteredView `RRRRC` over two rows). Which step reads which row on the
    /// page with OnAfterGetRecord alone is not measured: main's reads run under assumption
    /// `testpage-filter-after-get-record-only-reads`. On the facts of pages/currpage/ListValidateFilterRefresh.al:934
    /// List_ResetAfterTestFilterUpdateFalse a Last as the test's next call refuses (`refuse_last_after_filter_landing`): BC reads
    /// `B;C;` over the filter and the Last, the runner `B;C;B;`. Those facts: the test's own OpenEdit (:639), page 97584
    /// declaring OnAfterGetRecord as its only trigger and only plain properties (:134-190).
    fn filter_landing_after_get_record_only(&self, st: &St, set_filter: bool) {
        let shape = set_filter
            && st.borrow().host.is_none()
            && st.borrow().cursor == Cursor::Row
            && self.engine.object_facts[st.borrow().object as usize].page_type == Some(al_ir::PageType::List)
            && self.declares_only_after_get_record(st);
        if shape {
            assume(Assumption::TestpageFilterAfterGetRecordOnlyReads);
            let cell = st.borrow().mode == PageMode::Edit
                && st.borrow().opened_by_test
                && self.page_declares_within(st, &["onaftergetrecord"], &[]);
            st.borrow_mut().filter_landed_after_get_record_only = cell;
        }
    }

    /// The test's call `call` on page `st` after `filter_landing_after_get_record_only` marked it: Last refuses (the shape of
    /// ListValidateFilterRefresh.al:934); every test call ends the mark. Run by `test_page_op_held` and `test_control_op_held`.
    pub(super) fn refuse_last_after_filter_landing(st: &St, call: Option<TestCall>) -> Result<(), Signal> {
        let marked = std::mem::take(&mut st.borrow_mut().filter_landed_after_get_record_only);
        if marked && call == Some(TestCall::Page(PageMethod::Last)) {
            return unsupported(
                "TestPage Last right after a Filter.SetFilter on a List page opened with OpenEdit whose row trigger is \
                 OnAfterGetRecord alone: Business Central reads fewer rows than the runner (ListValidateFilterRefresh.al:934)",
            );
        }
        Ok(())
    }

    /// The page reads its rows again after the filter or the key changed, and stands on the first
    /// match (corpus testpage/TestPageFilterPosition_Tests.al:SetFilter_ExcludingTheCurrentRow_*,
    /// SetFilter_EvenWhenCurrentRowStillQualifies_RepositionsToTheFirstMatch). `set_filter`: the change came from
    /// `Filter.SetFilter` (not `SetCurrentKey` or `Ascending`).
    fn filter_changed(&mut self, st: &St, set_filter: bool) -> Result<(), Signal> {
        // A list that reads each row once more in a key other than its primary key refills as it opens, the first row three times
        // before OnAfterGetCurrRecord (`populate_window`; pages/onopenpage-moves-rec/SuRefillKey.al:299 Name_Filter_Refill
        // `filter` `4:R4;R2;R3;R4;R4;R4;C4;`, SyKeyMoves.al:209 Name_FilterMoves `filter` `4:R4;R2;R1;R4;R4;R4;C4;`).
        self.save_row(st)?;
        {
            let mut s = st.borrow_mut();
            s.cursor = Cursor::None;
            s.draft = false;
            s.dirty = false;
            s.window = Vec::new();
            s.focus = None;
            s.focus_in_row = false;
        }
        // A tree cuts the new view again: rows without a parent in it show as top level (Y28CollapsedTreeTests.al:247
        // Y28_TestPageFilterOnChildren, `walk-indent-1` 2,3,5 and `walk-id-2-4` 2,3,4; `apply_tree_cut`).
        let r = self.apply_tree_cut(st);
        self.torn_down_on_error(st, r)?;
        // A card with OnFindRecord asks `-` after a TestPage filter, not `=><` as it opens (pages/properties/DataCaptionExprOrder.al:395
        // DCE_TestPage_OpenView_Rows `OnFindRecord(-)`, DCE_TestPage_OpenEdit_Rows, DCE_TestPage_OpenView_Empty); a list keeps `=><`.
        let r = if !self.is_list(st) && self.declares(st, "onfindrecord") {
            self.page_first_row_from(st, "-", false)
        } else if set_filter && Self::find_part_calls(st, FindPartAt::FilterLanding) && self.find_list_part(st)? {
            st.borrow_mut().landed_from_view_start = true;
            let r = self.page_first_row_from(st, "-", false);
            let mut s = st.borrow_mut();
            s.landed_from_view_start = false;
            // A landing that found no row holds an empty window from the view's start (`end_move_without_read`).
            if s.cursor != Cursor::Row {
                s.find_window_at_view_start = true;
            }
            r
        } else {
            self.page_first_row(st)
        };
        self.torn_down_on_error(st, r)?;
        self.filter_landing_after_get_record_only(st, set_filter);
        if set_filter && self.part_filter_runs_fn_on_new_line(st) {
            self.run_fn_controls_on_new_line(st)?;
        }
        self.note_part_rows_read_by_test_filter(st, set_filter)?;
        // A page the filter left without a row shows a blank one, its key pre-filled from a
        // single-valued filter (corpus pages/currpage/TestPageUpdateGoneRow.al:
        // Card_OpenEdit_FilterMatchesNothing_NoOpAction_StaysOpen).
        if st.borrow().cursor == Cursor::None {
            // A list that offers the blank line stands on it (a page opened with OpenNew starts a new row), with the filter
            // value on it (pages/triggers/FilterChangeNewLine.al: OpenNew_*, OpenEdit_EmptyTable_*,
            // OpenEdit_FilterToEmptyResult_*, OpenEdit_FilterOnNonKeyField_*).
            let new_mode = st.borrow().mode == PageMode::New && self.has_source(st);
            if new_mode || (st.borrow().new_line && self.is_list(st)) {
                if new_mode {
                    self.start_draft(st, false)?;
                    // The blank line of a list is read twice here too (pages/triggers/FilterChangeNewLine.al:
                    // OpenNew_FilterSetFilter_ThenSetValueDescr_StoresRowWithFilterKey: `NewRecord(G1);AGCR(G1,0)` twice).
                    if self.is_list(st) && st.borrow().host.is_none() {
                        self.start_draft(st, false)?;
                    }
                    // No control has the focus yet, as on the new line an OpenEdit list lands on: a SetValue on a non-key field does not
                    // insert the row (the same test: `log_after_setvalue` has no InsertRecord, the row is stored when the page closes).
                    let mut s = st.borrow_mut();
                    s.focus = None;
                    s.focus_in_row = false;
                } else {
                    self.land_on_new_line(st)?;
                }
            } else if self.part_of_top_list(st) {
                // A part of a top-level List host: what Rec holds there has one owner, `empty_part_rec`; no landing runs here,
                // so it is outside the List-host cells and a read of a field the filters name is refused.
                self.empty_part_rec(st)?;
            } else {
                let rec = self.page_rec(st);
                let table = rec.borrow().table as usize;
                let fresh = self.initial_fields(table);
                rec.borrow_mut().fields = fresh;
                self.stamp_from_filters(st, false)?;
            }
        }
        if st.borrow().host.is_some() {
            self.sync_dependents(st)
        } else {
            self.sync_parts(st)
        }
    }
}

fn field_arg(args: &[Value], i: usize) -> Result<usize, Signal> {
    match args.get(i) {
        Some(Value::Integer(p)) => Ok(*p as usize),
        other => unsupported(format!("TestFilter field argument {}", other.describe())),
    }
}
