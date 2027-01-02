//! `TestPage.Filter` / `TestPart.Filter` (the `TestFilter` handle): the test's way to change which
//! rows an open page has and in what order. It writes the page's user filter, filter group 0
//! (corpus:"Test TestFilter", corpus:"Test TestFilter Filter Groups").

use super::filter_enum_text::EnumText;
use super::part_filter_find::FindPartAt;
use super::pinned_shape::TestCall;
use super::*;
use al_builtins::assumptions::{Assumption, assume};
use al_builtins::describe::Describe;
use al_builtins::filter::{FieldFilter, FilterExpr};
use al_builtins::page_op::PageMethod;
use al_data::TableDef;

impl Session {
    pub(super) fn filter_handle(&self, st: &St) -> Value {
        test_control(st.clone(), ControlTarget::Filter)
    }

    /// The filter text `TestFilter.GetFilter` reads of `first`, the first filter on field `pos`, on a page no rule of
    /// `filter_reading.rs` serves.
    fn plain_filter_text(
        &self,
        st: &St,
        rec: &Rec,
        table: &TableDef,
        pos: usize,
        first: Option<&FieldFilter>,
    ) -> Result<String, Signal> {
        use al_builtins::value::RtType;
        // A SourceTableView `filter(Member)` on an Enum and `const(Member)` on an Option read as the member's number
        // (corpus:"PG VwBlank Tests"/SourceTableView_Reported_RowsAndFilters, `views::page_source_view`), on a page the test opened, while the
        // test set no filter of its own on the field (pinned only that way; otherwise the earlier rules below).
        let own_filter = || rec.borrow().filters.iter().any(|g| g.field == pos && g.group != 2);
        if let Some(f) =
            first.filter(|f| f.group == 2 && st.borrow().view_number_fields.contains(&pos) && !own_filter())
        {
            if let Some(t) = super::filter_link_numbers::link_filter_numbers(&f.expr) {
                return Ok(t);
            }
        }
        // A part's SubPageLink filter on an Option or Enum field reads as member numbers (filter_link_numbers).
        if let (RtType::Option(_) | RtType::Enum(_), Some(f)) = (&table.fields[pos].ty, first) {
            if f.group == super::parts::LINK_GROUP {
                if let Some(t) = super::filter_link_numbers::link_filter_numbers(&f.expr) {
                    return Ok(t);
                }
            } else if rec
                .borrow()
                .filters
                .iter()
                .any(|g| g.field == pos && g.group == super::parts::LINK_GROUP)
            {
                // The part sets its own filter on the field next to the link: BC reads numbers for equal filters
                // (corpus:"LT Y42 Lq Link Quoted"/Lq_Option_PartAlsoSetsFilter); other combinations are not pinned.
                return unsupported(
                    "TestFilter.GetFilter of an Option or Enum field with the part's own filter next to its SubPageLink (not pinned)",
                );
            }
        }
        if let (RtType::Enum(id), Some(f)) = (&table.fields[pos].ty, first) {
            self.enum_ml_filter_check(table, f)?;
            let typed = self.test_typed_enum_filter(st, rec, table, f);
            if let Some(t) = self.enum_filter_text(*id, &f.expr, f.group, typed)? {
                return Ok(t);
            }
        }
        match (&table.fields[pos].ty, first.map(|f| &f.expr)) {
            // A typed single value on an Enum field (SetRange on the record handed to the page, a RunPageLink `field()`, a
            // SourceTableView `const`) reads as the ordinal; a filter given as text keeps the names (pages/run-modal/
            // corpus:"LT CE Page Run Tests" SetTableView_ConflictingFilterOnTheSameField `Kind=1`, SetTableView_FilterOnAnotherField `Kind=0`,
            // SetTableView_WiderFilterOnTheSameField `Kind=A|B`; corpus:"LT CD TestPage Leads"/Item61_RunPageLinkEnumKey_ByField_New
            // Item61_RunPageLinkEnumKey_ByField_New `2`, corpus:"LT CD TestPage Leads"/Item61_RunPageLinkEnumKey_ByConst_New _ByConst_New `Second`).
            (RtType::Enum(_), Some(FilterExpr::Range(Some(a), Some(b)))) => {
                let (Value::Enum(_, x), Value::Enum(_, y)) = (a, b) else {
                    return unsupported("TestFilter.GetFilter of an Enum range that holds no Enum value");
                };
                // A range of two values reads as the two ordinals, from SetRange and from a SetFilter text range alike
                // (testpage/CdTestPageLeads.al:923 SH_TestPageFilter_GetFilter_EnumRangeAndList
                // `SetRange First..Second = 0..1`, `Second..Third = 1..2`, `SetFilter text First..Second = 0..1`), and over
                // more than two ordinals (corpus:"LT Y76 TF Tests"/Y76_SetRange_ThreeAndMoreMembers `0..2`, `0..7`).
                if x != y {
                    return Ok(format!("{x}..{y}"));
                }
                return Ok(x.to_string());
            }
            // `<>` with a typed Enum value reads as the ordinal too (CdTestPageLeads.al:923, `SetFilter <>%1 Second = <>1`); a
            // `%1|%2` list keeps the names (`First|Third`, the default text below).
            (RtType::Enum(_), Some(FilterExpr::Ne(Value::Enum(_, x)))) => {
                return Ok(format!("<>{x}"));
            }
            // `<>` and the first member of an Option, typed by the test, reads as `<>0` (`filter_option_ne.rs`).
            (RtType::Option(_), Some(FilterExpr::Ne(_))) if self.option_ne_reads_number(st, rec, table, first) => {
                return Ok("<>0".to_string());
            }
            // A Boolean that a SourceTableView (group 2) or an action's RunPageView (group 3) filters with `const(true)`
            // reads `1` (corpus:"LT RZ RunPageLink View"/RZ_Link_WhereView_I1, corpus:"LT RZ RunPageLink View"/RZ_LinkAndRunPageViewWhere_DescendingView_I1
            // RZ_LinkAndRunPageViewWhere_DescendingView_I1). `const(false)` there is not pinned.
            (RtType::Boolean, Some(e @ (FilterExpr::Range(Some(_), Some(_)) | FilterExpr::Eq(_))))
                if matches!(first.map(|f| f.group), Some(2 | 3)) =>
            {
                let ends = match e {
                    FilterExpr::Range(Some(a), Some(b)) => (a, b),
                    FilterExpr::Eq(a) => (a, a),
                    _ => unreachable!("matched above"),
                };
                return match ends {
                    (Value::Boolean(true), Value::Boolean(true)) => Ok("1".to_string()),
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
            Some(f) => self.filter_text(&f.expr),
            None => Ok(String::new()),
        }
    }

    /// The `TestFilter.*` methods on the page `st`.
    pub(super) fn test_filter_op(&mut self, method: PageMethod, st: &St, args: &mut [Value]) -> Result<Value, Signal> {
        if !self.has_source(st) {
            return unsupported("TestFilter on a page without a source table");
        }
        // A filter call is in no cell of the new row's focus (`new_row_focus.rs`).
        Self::note_page_call_before_new(st, method);
        self.before_call_after_new(st, None, method);
        if method == PageMethod::Ascending && !args.is_empty() {
            Self::note_new_row_call_unmeasured(st);
        }
        let rec = self.page_rec(st);
        Self::mark_handed_view_read(&rec);
        let table = self.table(&rec)?;
        match method {
            // The first filter on the field across the filter groups, in the order they were
            // written (corpus testpage/filters/TestTestFilterFilterGroups.al:3 and 4). A tree's cut is no filter of the page
            // (corpus:"LT Y28 Collapsed Tree Tests"/Y28_CollapsedOpenAndWalk#'testpage-filter-indent' Y28_CollapsedOpenAndWalk `testpage-filter-indent` reads ``, `apply_tree_cut`).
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
                // corpus:"LT Y50 OG Tests"/G521_OnOpenPage_OrMarks_TestPageFilter `getfilter` = `Yes/`).
                if st.borrow().or_group_dropped && !rec.borrow().marked_only {
                    return unsupported(
                        "TestFilter.GetFilter on a page whose OnOpenPage left FilterGroup(-1) filters (not pinned)",
                    );
                }
                if let Some(t) = self.enum_empty_caption_read(st, &rec, pos) {
                    return Ok(Value::Text(t.into()));
                }
                // An Option caption with a leading blank, typed as it is, reads back without quotes.
                let typed = st.borrow().test_typed_filter(&rec.borrow(), pos).map(str::to_string);
                if let Some(typed) = typed.filter(|t| {
                    t.starts_with(' ')
                        && matches!(table.fields[pos].ty, al_builtins::value::RtType::Option(_))
                        && self.is_typed_caption(&table, pos, t)
                }) {
                    al_builtins::assumptions::assume(al_builtins::assumptions::Assumption::FilterTextMemberCaption);
                    return Ok(Value::Text(typed.into()));
                }
                // A filter on a Boolean, Option or Enum field of the measured routes reads as its number (`filter_reading.rs`;
                // on a trapped Worksheet `filter_eq_text.rs`). The assumption marks only a text that `plain_filter_text` does
                // not give.
                let read = first.as_ref().and_then(|f| {
                    self.filter_reading_text(st, &table, f)
                        .or_else(|| self.trapped_kept_read(st, &rec, f))
                });
                let plain = self.plain_filter_text(st, &rec, &table, pos, first.as_ref());
                if let Some((text, under)) = read {
                    if !matches!(&plain, Ok(p) if *p == text) {
                        al_builtins::assumptions::assume(under);
                    }
                    return Ok(Value::Text(text.into()));
                }
                plain.map(|text| Value::Text(text.into()))
            }
            PageMethod::SetFilter => {
                let pos = field_arg(args, 0)?;
                let text = match args.get(1) {
                    Some(Value::Text(t) | Value::Code(t)) => t.clone(),
                    other => return unsupported(format!("TestFilter.SetFilter with {}", other.describe())),
                };
                st.borrow_mut().test_set_filter = true;
                let ty = table.fields[pos].ty.clone();
                self.eq_text_hist_next_filter(st, &ty, &text)?;
                // Some typed captions set no filter. Measured on a field without a filter of the user's.
                let unfiltered = !rec.borrow().filters.iter().any(|f| f.field == pos && f.group == 0);
                if unfiltered && self.typed_sets_no_filter(&table, pos, &text) {
                    al_builtins::assumptions::assume(al_builtins::assumptions::Assumption::FilterTextMemberCaption);
                    self.filter_changed(st, true, None)?;
                    return Ok(Value::Null);
                }
                // An Option field with an OptionCaption reads the captions the test client shows; a member's name applies
                // nothing (`filter_reading.rs`).
                let option_text = self.filter_reading_option_text(st, &table, pos, &text);
                if matches!(option_text, Some(super::filter_reading::OptionText::NotApplied)) {
                    return Ok(filter_left_as_is(st));
                }
                // `yes` on a Boolean field without a filter applies nothing (`filter_reading.rs`).
                if matches!(ty, al_builtins::value::RtType::Boolean)
                    && self.filter_reading_bool_text(st, &rec, pos, &text) == Some(true)
                {
                    return Ok(filter_left_as_is(st));
                }
                // `Filter.SetFilter(Active, 'true')` and `'false'` on a Boolean field change nothing the handler of a modal list sees: the rows
                // stay as the record handed to RunModal left them (corpus:"LT MLK Tests":
                // P157_HandlerSetFilter_NoRecFilters, _WithTwoKeyFilters, _MatchesNothing, _NonKeyRecFilter). Whether it is the Boolean
                // words or the modal list that matters is not probed (docs/probes-needed.md).
                if matches!(ty, al_builtins::value::RtType::Boolean)
                    && matches!(text.trim().to_ascii_lowercase().as_str(), "true" | "false")
                {
                    return Ok(filter_left_as_is(st));
                }
                // On an Enum field of a page the test opened, each atom of the text is its own (`filter_enum_text.rs`).
                let (typed, mut shown_as) = (text.to_string(), None);
                let text = match self.enum_text_rule(st, &rec, &table, pos, &text) {
                    EnumText::Unchanged => text,
                    EnumText::Replace { filter, shown } => {
                        shown_as = shown;
                        filter.into()
                    }
                    EnumText::Dropped => {
                        self.filter_changed(st, true, None)?;
                        return Ok(Value::Null);
                    }
                };
                // An empty text or one of spaces takes the user's filter off the field: GetFilter reads empty and every row shows
                // (corpus:"LT AO TestPage Probes"/TestFilter_SetFilterSpace, corpus:"LT AO TestPage Probes"/TestFilter_SetFilterEmpty TestFilter_SetFilterSpace, _SetFilterEmpty, corpus:"LT AO TestPage Probes"/SF_TestFilter_SetFilterTwoSpaces
                // SF_TestFilter_SetFilterTwoSpaces).
                if text.trim().is_empty() {
                    let before = test_group_filters(&rec);
                    rec.borrow_mut().filters.retain(|f| !(f.field == pos && f.group == 0));
                    // A call that takes no filter off changes nothing the probe measured.
                    let removed = test_group_filters(&rec) < before;
                    st.borrow_mut().note_test_filter(pos, None);
                    self.filter_reading_test_set(st, &table, pos, super::filter_reading::TestSetStep::Clear);
                    self.filter_changed(st, true, removed.then_some(before))?;
                    return Ok(Value::Null);
                }
                // A text that starts with `=` sets no filter in the cells `eq_text_sets_no_filter` measured and leaves an earlier
                // filter on the field as it was (corpus:"TP TmpFilter Tests"/TempList_Fill_FieldWithoutControl_BooleanTexts, corpus:"TP TmpFilter Tests"/TempList_FillOne_FirstThenTwoFiltersThenFirst; corpus PR 1392
                // corpus:"WEQ Tests"/TempWorksheet_BareFilterThenEqFilter). Where the page stands right after it is not measured (each measured case moves with
                // First() next); the page reads its view again, as after the empty text.
                if self.eq_text_sets_no_filter(st, &rec, &table, pos, &text)? {
                    self.filter_changed(st, true, None)?;
                    return Ok(Value::Null);
                }
                self.relation_field_no_page_filter(&rec, pos, self.field_page_open(st))?;
                let expr = match option_text {
                    Some(super::filter_reading::OptionText::Filter(expr)) => expr,
                    _ => self
                        .parse_filter_text(&text, &ty)
                        .map_err(|e| Signal::unsupported(format!("TestFilter.SetFilter: {e}")))?,
                };
                // The user filter is group 0, whatever group OnOpenPage left active; setting a
                // field's filter again replaces the group-0 one.
                let page_view_kept = crate::consistent_marks::page_view_group0_kept(&rec);
                let before = test_group_filters(&rec);
                let at = rec.borrow().filters.iter().position(|f| f.field == pos && f.group == 0);
                let step = super::filter_reading::TestSetStep::Set {
                    replaced: at.is_some(),
                    text: &text,
                    expr: &expr,
                };
                self.filter_reading_test_set(st, &table, pos, step);
                {
                    // In place when there is one: group 0 keeps its place ahead of the groups the
                    // page wrote after it (corpus the file header of corpus:"Test TestFilter Filter Groups").
                    let mut r = rec.borrow_mut();
                    st.borrow_mut()
                        .note_test_filter(pos, Some((typed, shown_as, expr.clone())));
                    match at {
                        Some(i) => r.filters[i].expr = expr,
                        None => r.filters.push(FieldFilter {
                            equal_ends: None,
                            lang: al_builtins::filter::filter_language(),
                            field: pos,
                            expr,
                            group: 0,
                        }),
                    }
                }
                crate::consistent_marks::page_view_group0_follow(&rec, page_view_kept, Some(pos));
                self.filter_changed(st, true, Some(before))?;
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
                let Some(key) = self.first_key_starting_with(table.object, &table.keys, &wanted) else {
                    return unsupported("TestFilter.SetCurrentKey without a matching key (error text not pinned)");
                };
                rec.borrow_mut().key = key;
                self.filter_changed(st, false, None)?;
                Ok(Value::Null)
            }
            PageMethod::Ascending => match args.first() {
                // The cells only set it to false after a served filter (NoSrcHostPartFilter.al:272).
                arg if Self::tree_root(st).0.borrow().sourceless_filter_served
                    && !matches!(arg, Some(Value::Boolean(false))) =>
                {
                    super::sourceless_host_filter::refuse_sourceless_host_filter().map(|()| Value::Null)
                }
                Some(v) => {
                    rec.borrow_mut().ascending = ops::truthy(v)?;
                    self.filter_changed(st, false, None)?;
                    Ok(Value::Null)
                }
                None => Ok(Value::Boolean(rec.borrow().ascending)),
            },
            other => unsupported(format!("TestFilter.{other}")),
        }
    }

    /// Whether page `st` is as the Worksheets of corpus PR 2827 ("WLE Tests"), which ask their own OnFindRecord for the first row
    /// (`-`) after every `Filter.SetFilter` of the test, also from a row further down: a Worksheet over a temporary table that
    /// the test opened itself (OpenEdit or OpenView), with its own OnFindRecord and OnNextRecord. A filter on the primary key or
    /// on a Text field lands alike (corpus PR 2713 `Landing_*`).
    pub(super) fn find_worksheet_lands_at_start(&self, st: &St) -> bool {
        let opened = {
            let s = st.borrow();
            s.test_open_view() || s.test_open_edit()
        };
        opened
            && self.engine.object_facts[st.borrow().object as usize].page_type == Some(al_ir::PageType::Worksheet)
            && self.page_rec(st).borrow().temporary
            && self.declares(st, "onfindrecord")
            && self.declares(st, "onnextrecord")
    }

    /// Whether the test's `Filter.SetFilter` makes the client ask OnFindRecord `-` on this List over a temporary table (al-runner
    /// issue 12431; assumption `testfilter-find-temp-list-lands-at-start`), for any number of matching rows, from any row (a page that stands on none keeps `=><`).
    /// Only the measured page shape: Editable = false, no SourceTableView but a `sorting` on the primary key, no tree
    /// repeater, part, page extension or event subscriber, opened with OpenView, with OnFindRecord that only finds Rec and
    /// with OnAfterGetRecord that sets neither Rec (a by-value hand-on: assumption
    /// `testfilter-find-temp-list-view-or-rec-copy`) nor a header value; neither OnNextRecord nor OnAfterGetCurrRecord; only SetFilter and GoToRecord called before
    /// but reads; one plain value on a stored Code field outside the primary key, in primary key order.
    fn find_temp_list_lands_at_start(&mut self, st: &St) -> Result<bool, Signal> {
        let object = st.borrow().object as usize;
        let page = {
            let s = st.borrow();
            s.test_open_view() && s.parts.is_empty() && s.hidden_parts.is_empty()
        } && self.engine.object_facts[object].page_type == Some(al_ir::PageType::List)
            && self.page_property_is(st, "editable", "false")
            && self.source_table_view_only_sorts_by_primary_key(st)
            && Self::calls_before(st, PageMethod::SetFilter).is_some_and(|calls| {
                calls.iter().all(|c| {
                    matches!(
                        c,
                        TestCall::Page(PageMethod::SetFilter | PageMethod::GoToRecord)
                            | TestCall::Other(PageMethod::SetFilter | PageMethod::GoToRecord)
                    )
                })
            })
            && self.unextended_unsubscribed(st)
            && self.declares(st, "onaftergetrecord")
            && !self.declares(st, "onnextrecord")
            && !self.declares(st, "onaftergetcurrrecord")
            && self.find_record_only_finds(st)
            && !self.has_tree_repeater(st)
            && !self.row_trigger_sets(st, true);
        if !page {
            return Ok(false);
        }
        let rec = self.page_rec(st);
        let one_plain_value = {
            let r = rec.borrow();
            let mut filters = r.filters.iter();
            let one = match (filters.next(), filters.next()) {
                (Some(f), None)
                    if f.group == 0 && matches!(&f.expr, FilterExpr::Eq(Value::Code(v)) if !v.is_empty()) =>
                {
                    Some(f.field)
                }
                _ => None,
            };
            let primary = r.temporary && Self::primary_key_view(&r);
            one.filter(|_| primary)
        };
        let Some(field) = one_plain_value else {
            return Ok(false);
        };
        let table = self.table(&rec)?;
        let served = !table.keys[0].contains(&field) && Self::group_0_on_stored_fields(&table, &rec.borrow().filters);
        if served && (self.page_has_source_table_view(object) || self.row_trigger_sets_rec_or_header_value(st)) {
            assume(Assumption::TestfilterFindTempListViewOrRecCopy);
        }
        Ok(served)
    }

    pub(super) fn page_has_source_table_view(&self, object: usize) -> bool {
        let engine = self.engine();
        let properties = &engine.program.objects[object].properties;
        properties
            .iter()
            .any(|(k, _)| k.eq_ignore_ascii_case("sourcetableview"))
    }

    /// No SourceTableView, or one with a `sorting` alone that names the primary key, as the probe's does.
    pub(super) fn source_table_view_only_sorts_by_primary_key(&mut self, st: &St) -> bool {
        let object = st.borrow().object as usize;
        let engine = self.engine();
        let views: Vec<&String> = engine.program.objects[object]
            .properties
            .iter()
            .filter(|(k, _)| k.eq_ignore_ascii_case("sourcetableview"))
            .map(|(_, v)| v)
            .collect();
        if views.is_empty() {
            return true;
        }
        let rec = self.page_rec(st);
        let Ok(table) = self.table(&rec) else {
            return false;
        };
        let key: Vec<String> = table.keys[0]
            .iter()
            .map(|&p| table.fields[p].name.to_ascii_lowercase())
            .collect();
        views.iter().all(|v| {
            let v = v.trim().to_ascii_lowercase();
            v.strip_prefix("sorting")
                .and_then(|v| v.trim_start().strip_prefix('('))
                .and_then(|v| v.strip_suffix(')'))
                .is_some_and(|names| {
                    names
                        .split(',')
                        .map(|n| n.trim().trim_matches('"'))
                        .eq(key.iter().map(String::as_str))
                })
        })
    }

    /// The page reads its rows again after the filter or the key changed, and stands on the first
    /// match (corpus testpage/TestPageFilterPosition_Tests.al:SetFilter_ExcludingTheCurrentRow_*,
    /// SetFilter_EvenWhenCurrentRowStillQualifies_RepositionsToTheFirstMatch). `set_filter`: the change came from
    /// `Filter.SetFilter` (not `SetCurrentKey` or `Ascending`). `before`: the number of filter group 0
    /// filters before a `SetFilter` that set or cleared one; `None` for a change of any other kind.
    fn filter_changed(&mut self, st: &St, set_filter: bool, before: Option<usize>) -> Result<(), Signal> {
        self.client_view_follows_test(st, set_filter);
        st.borrow_mut().update_reread_no_row = false;
        let quiet_from = match set_filter {
            true => self.host_row_before_filter(st)?,
            false => None,
        };
        // A list that reads each row once more in a key other than its primary key refills as it opens, the first row three times
        // before OnAfterGetCurrRecord (`populate_window`; corpus:"LT SU Refill Key Tests"/Name_Filter_Refill
        // `filter` `4:R4;R2;R3;R4;R4;R4;C4;`, corpus:"LT SY Key Moves Tests"/Name_FilterMoves `filter` `4:R4;R2;R1;R4;R4;R4;C4;`).
        self.save_row(st)?;
        let stood_on_row = st.borrow().cursor == Cursor::Row;
        let row_before = match stood_on_row && self.has_source(st) {
            true => {
                let rec = self.page_rec(st);
                let table = self.table(&rec)?;
                let key = table.primary_key(&rec.borrow().fields);
                Some(key)
            }
            false => None,
        };
        {
            let mut s = st.borrow_mut();
            s.cursor = Cursor::None;
            s.draft = false;
            s.dirty = false;
            s.window.clear();
            s.focus = None;
            s.focus_in_row = false;
        }
        // A tree cuts the new view again: rows without a parent in it show as top level (corpus:"LT Y28 Collapsed Tree Tests"/Y28_TestPageFilterOnChildren
        // Y28_TestPageFilterOnChildren, `walk-indent-1` 2,3,5 and `walk-id-2-4` 2,3,4; `apply_tree_cut`).
        let r = self.apply_tree_cut(st);
        self.torn_down_on_error(st, r)?;
        // A card with OnFindRecord asks `-` after a TestPage filter, not `=><` as it opens (corpus:"LT DCE Tests"/DCE_TestPage_OpenEdit_Rows
        // DCE_TestPage_OpenView_Rows `OnFindRecord(-)`, DCE_TestPage_OpenEdit_Rows, DCE_TestPage_OpenView_Empty), and so does the
        // Worksheet of `find_worksheet_lands_at_start`. Every other list keeps `=><` (no cell of the pin sees its `Which`),
        // but for the temporary find list of `find_temp_list_lands_at_start`, the pinned list parts that read the new view from `-` with no step back (`find_list_part` after a filter, and
        // the measured unlinked parts of `unlinked_part.rs` after a filter, a key or an order).
        let find_worksheet = set_filter && self.find_worksheet_lands_at_start(st);
        if find_worksheet {
            assume(Assumption::TestfilterFindWorksheetLandsAtStart);
        }
        let find_temp_list = set_filter && stood_on_row && self.find_temp_list_lands_at_start(st)?;
        if find_temp_list {
            assume(Assumption::TestfilterFindTempListLandsAtStart);
        }
        let card_part = match before {
            Some(before) if stood_on_row => self.card_part_filter_lands_at_start(st, before)?,
            _ => false,
        };
        st.borrow_mut().card_filter_landing = card_part;
        if card_part {
            assume(Assumption::TestfilterCardPartLandsAtStart);
        }
        let r = if !self.is_list(st) && self.declares(st, "onfindrecord") {
            self.page_first_row_from(st, "-", false, crate::pages::open::Forward::No)
        } else if find_worksheet
            || find_temp_list
            || card_part
            || (set_filter && Self::find_part_calls(st, FindPartAt::FilterLanding) && self.find_list_part(st)?)
            || self.unlinked_part_view_lands_at_start(st)?
        {
            st.borrow_mut().landed_from_view_start = true;
            let r = self.page_first_row_from(st, "-", false, crate::pages::open::Forward::No);
            let mut s = st.borrow_mut();
            s.landed_from_view_start = false;
            // First() next is answered in `end_move_no_read.rs`; Last(), Next() and Previous() read the window as on any page
            // (corpus PR 3216 Find_ClearedFilter_LastIsLastRow, _NextMovesFromFirstRow, _PreviousAnswersNoOnFirstRow).
            if card_part {
                s.find_window_at_view_start = false;
            }
            // A landing that found no row holds an empty window from the view's start (`end_move_without_read`).
            if s.cursor != Cursor::Row {
                s.find_window_at_view_start = true;
            }
            r
        } else {
            self.page_first_row(st)
        };
        self.torn_down_on_error(st, r)?;
        if set_filter && self.part_filter_runs_fn_on_new_line(st) {
            self.run_fn_controls_on_new_line(st)?;
        }
        self.note_part_rows_read_by_test_filter(st, set_filter)?;
        // A page the filter left without a row shows a blank one, its key pre-filled from a
        // single-valued filter (corpus:"ALT Page Update Gone Test":
        // Card_OpenEdit_FilterMatchesNothing_NoOpAction_StaysOpen).
        if st.borrow().cursor == Cursor::None {
            // A list that offers the blank line stands on it (a page opened with OpenNew starts a new row), with the filter
            // value on it (corpus:"LT FltNew Lands On New Line": OpenNew_*, OpenEdit_EmptyTable_*,
            // OpenEdit_FilterToEmptyResult_*, OpenEdit_FilterOnNonKeyField_*).
            let new_mode = st.borrow().mode == PageMode::New && self.has_source(st);
            // A list whose landing held the error of OnNewRecord stands on the blank record and lands no second time
            // (corpus PR 2401, BRY cells *_ErrorText_FilterFirst).
            let held = st.borrow().no_row() == super::blank_record::NoRow::Held;
            if new_mode || (st.borrow().new_line && self.is_list(st) && !held) {
                if new_mode {
                    self.start_draft(st, false)?;
                    // The blank line of a list is read twice here too (corpus:"LT FltNew Lands On New Line":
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
            return self.sync_dependents(st);
        }
        // A filter that leaves the page on its row reads no part (`first_last_stays.rs`).
        if let Some(before) = &quiet_from
            && self.filter_stayed(st, before)?
        {
            return Ok(());
        }
        // The measured host's parts without a link keep their rows (`host_moves_quiet_parts.rs`).
        let quiet = match quiet_from {
            Some(before) => self.quiet_parts_after_set_filter(st, &before.key)?,
            None => None,
        };
        // A SetFilter that took the host forward off its row reads the parts as a move does (`goto_record_same_link.rs`).
        let forward = match &row_before {
            Some(before) if set_filter => self.moved_forward(st, before)?,
            _ => false,
        };
        st.borrow_mut().key_moved_forward = forward;
        let r = match quiet {
            Some(super::host_moves_quiet_parts::QuietParts::Linked { backward }) => {
                self.sync_parts_after_move(st, backward)
            }
            Some(super::host_moves_quiet_parts::QuietParts::None) | None => self.sync_parts_of_host_rows(st),
        };
        st.borrow_mut().key_moved_forward = false;
        r
    }
}

/// A `SetFilter` that applies nothing: no filter change ran, so the landing of an earlier one no longer answers the next
/// First() (`end_move_no_read.rs`; no probe cell has this call between).
fn filter_left_as_is(st: &St) -> Value {
    st.borrow_mut().card_filter_landing = false;
    Value::Null
}

fn test_group_filters(rec: &Rec) -> usize {
    rec.borrow().filters.iter().filter(|f| f.group == 0).count()
}

pub(super) fn field_arg(args: &[Value], i: usize) -> Result<usize, Signal> {
    match args.get(i) {
        Some(Value::Integer(p)) => Ok(*p as usize),
        other => unsupported(format!("TestFilter field argument {}", other.describe())),
    }
}
