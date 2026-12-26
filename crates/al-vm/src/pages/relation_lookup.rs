//! `TestField.Lookup()` over a TableRelation: which arm of a conditional relation applies, the lookup page it opens and the
//! write-back of the picked row.
//!
//! TableRelation lookups: the conditional relation arm, a control's own relation, the lookup page
//! (`LookupKind::Relation`; refused onto a list with OnFindRecord) and the write-back of the pick.
//! A relation with a where() clause opens its list filtered in the shapes `where_lookup_filter` lists.

use super::pinned_shape::PinnedCode;
use super::relation_lookup_close::RelationOrigin;
use super::*;
use crate::relations::{where_field_expr, where_filter};
use al_builtins::assumptions::{Assumption, assume};
use al_builtins::filter::{FieldFilter, FilterExpr};

impl Session {
    /// The closed state of the lookup page a relation opens, in lookup mode, of the kind `LookupKind::Relation`. What is pinned
    /// for that kind: the lookup list has no new-row line, Next from its last row answers false
    /// (corpus:"LT P133 Relation Lookups"/P133_Lookup_SeveralArms_FirstArmMatches, corpus:"LT P133 Relation Lookups"/P133_Lookup_SeveralArms_SecondArmMatches; `lookup_list`).
    pub(super) fn relation_lookup_page(page_object: usize) -> St {
        let related = Rc::new(RefCell::new(PageState::closed(page_object as u32)));
        related.borrow_mut().open_as_lookup(LookupKind::Relation);
        related
    }

    /// A relation lookup onto a list page with OnFindRecord: the `Which` its open is asked is not pinned. `=>` is pinned for
    /// `LookupMode(true)` on a page variable (corpus:"LT QG GoToKey Next Call"/Nav_LookupHandler_GoToKey_ThenOK) and for the static Page.RunModal
    /// (corpus:"LT SRF Tests"), `=><` for a page that is no lookup
    /// (corpus:"PC Reads Probe" FindList_OnFindRecordAndOnNextRecord); the one corpus file with a relation lookup
    /// next to OnFindRecord (testpage/AnTestPageTests.al:444) logs no trigger. A page that does `Rec.Find(Which)` on a filtered
    /// view finds another row with one than with the other, so the lookup is refused before the page opens.
    fn refuse_relation_lookup_onto_find_list(&self, related: &St) -> Result<(), Signal> {
        if self.is_list(related) && self.declares(related, "onfindrecord") {
            return unsupported(
                "Lookup over a TableRelation onto a list page with OnFindRecord (which rows its open asks for is not pinned)",
            );
        }
        Ok(())
    }

    /// The arm of the relation of `field` (the source field of control `idx`) that applies to the page's row, for
    /// `TestField.Lookup`: `if (Kind = const(1)) A else if (Kind = const(2)) B` opens the lookup page of the table whose
    /// condition holds for the row as the page shows it, also after a SetValue on the condition field
    /// (corpus:"LT P133 Relation Lookups"/P133_Lookup_SeveralArms_FirstArmMatches, corpus:"LT P133 Relation Lookups"/P133_Lookup_SeveralArms_SecondArmMatches, corpus:"LT P133 Relation Lookups"/P133_Lookup_SeveralArms_NoArmMatches first and second arm, corpus:"LT P133 Relation Lookups"/P133_Lookup_SeveralArms_KindChangedOnThePage the condition changed on the page, corpus:"LT P133 Relation Lookups"/P133_Lookup_SeveralArms_CancelKeepsTheValue
    /// cancel; al-runner issue 7454). `None` when no arm applies: no page opens, no handler is needed and the value stays
    /// (corpus:"LT P133 Relation Lookups"/P133_Lookup_SeveralArms_NoArmMatches). Conditions other than `Field = const(x)` on a stored field are not pinned for a lookup and refused.
    pub(super) fn lookup_relation_arm(
        &mut self,
        st: &St,
        idx: usize,
        field: &ir::Field,
    ) -> Result<Option<ir::RelationArm>, Signal> {
        // A condition whose member rests on an assumption is not measured for a lookup (corpus PR 1437, merged: table-objects/
        // extensions/ExtRelationEnumNamespace_Tests.al measures Validate, a rename and the metadata only).
        if field.relation_condition_assumption().is_some() {
            return unsupported(
                "Lookup over a TableRelation whose condition names a member of an enum the file that set it does not name (not pinned)",
            );
        }
        // One arm without a condition, as before (corpus:"TRL Tests"/Lookup_TableRelationOnly_OpensTheRelatedTablesLookupPage).
        if let [arm] = field.relation_arms.as_slice() {
            if arm.conditions.is_empty() {
                return Ok(Some(arm.clone()));
            }
        }
        if field.relation_arms.is_empty() {
            return unsupported(
                "Lookup over a TableRelation with filter() conditions or an unreadable one (not pinned)",
            );
        }
        let engine = self.engine();
        let ir::Binding::Field(pos) = page_of(&engine, st).controls[idx].binding else {
            return unsupported("TestField.Lookup on a control that is not bound to a table field");
        };
        let rec = self.page_rec(st);
        let table = self.table(&rec)?;
        let on_flow_field = field
            .relation_arms
            .iter()
            .flat_map(|arm| &arm.conditions)
            .any(|c| !table.fields[c.field].stored);
        if on_flow_field {
            return unsupported(
                "Lookup over a TableRelation whose condition names a FlowField or a FlowFilter (not pinned)",
            );
        }
        self.relation_arm(&rec, &table, pos)
    }

    /// `Lookup()` on a control with its own `TableRelation` (and no OnLookup): the lookup page opens modally and the pick
    /// writes the relation's field. The page is the control's `LookupPageId` (pages/controls/
    /// corpus:"LT P115 Lookups"/P115_Lookup_PageIdAndRelation_OK: the related table has none; a pick writes `Descr`, the
    /// relation's field) or else the related table's `LookupPageId` (corpus:"LT P113 Lookups"/P113_LK_LookupWithPageRelation
    /// P113_LK_LookupWithPageRelation). Not pinned, so refused: a conditional relation, a where()
    /// relation outside the shapes of `where_lookup_filter`, a control relation over a field with its own relation or OnLookup,
    /// two different pages, a table with only a DrillDownPageId or no page.
    pub(super) fn control_relation_lookup(
        &mut self,
        st: &St,
        idx: usize,
        field: &ir::Field,
        text: &str,
        ctl_page: Option<&str>,
    ) -> Result<Value, Signal> {
        if field.relation || field.on_lookup.is_some() {
            return unsupported(
                "Lookup on a control with its own TableRelation over a field with a TableRelation or an OnLookup of its own (which one wins is not pinned)",
            );
        }
        if self.where_control_lookup(st, idx, Some(field), ctl_page)? {
            return Ok(Value::Null);
        }
        let Some((table_name, field_name)) = simple_relation(text) else {
            return unsupported(format!(
                "Lookup on a control whose own TableRelation `{text}` is not a plain Table.Field (a where() or conditional control relation is not pinned)"
            ));
        };
        let engine = self.engine();
        let tables = tables_named(&engine, &table_name);
        let [table] = tables.as_slice() else {
            return unsupported(format!(
                "Lookup on a control whose own TableRelation names table {table_name}, which is not one table of the workspace"
            ));
        };
        let table_obj = &engine.program.objects[*table];
        let pos = match &field_name {
            None => None,
            Some(n) => {
                let Some(p) = table_obj
                    .table
                    .as_ref()
                    .and_then(|t| t.fields.iter().position(|f| f.name.eq_ignore_ascii_case(n)))
                else {
                    return unsupported(format!(
                        "Lookup on a control whose own TableRelation names field {n}, which table {table_name} does not have"
                    ));
                };
                Some(p)
            }
        };
        let table_page = table_property(&engine, *table, "LookupPageId");
        let ctl_page = ctl_page.map(|p| p.trim_matches('"').to_string());
        let find_page = |n: &str| page_named(&engine, n);
        let wanted = match (&ctl_page, &table_page) {
            (Some(c), Some(t)) if find_page(c) != find_page(t) => {
                return unsupported(format!(
                    "Lookup on a control whose LookupPageId {c} differs from the LookupPageId {t} of the related table (which one opens is not pinned)"
                ));
            }
            (Some(c), _) => c.clone(),
            (None, Some(t)) => t.clone(),
            (None, None) => {
                return unsupported(format!(
                    "Lookup on a control with its own TableRelation to table {table_name}, which has no LookupPageId, and no LookupPageId on the control (not pinned)"
                ));
            }
        };
        let Some(page_object) = find_page(&wanted) else {
            if names_uncompiled_page(&engine, &wanted) {
                return unsupported(format!(
                    "the lookup page {wanted} belongs to a dependency app and was not compiled (no code the workspace reaches uses it)"
                ));
            }
            return unsupported(format!("the lookup page {wanted} names no page of the workspace"));
        };
        let source_table = engine.program.objects[page_object]
            .properties
            .iter()
            .find(|(k, _)| k.eq_ignore_ascii_case("SourceTable"))
            .map(|(_, v)| v.trim().trim_matches('"').to_string());
        if !source_table.is_some_and(|t| named(table_obj, &t)) {
            return unsupported(format!(
                "Lookup through page {wanted}, whose source table is not the related table {table_name} (not pinned)"
            ));
        }
        self.lookup_through_page(st, idx, Some(field), page_object, pos, None)
    }

    /// `Lookup()` on a control bound to a page variable: only a control's own where() relation in the shape
    /// `where_lookup_filter` lists opens a page; every other one is refused.
    pub(super) fn variable_relation_lookup(&mut self, st: &St, idx: usize) -> Result<Value, Signal> {
        let (text, ctl_page, own_variable) = {
            let engine = self.engine();
            let c = &page_of(&engine, st).controls[idx];
            let (relation, page) = own_relation_props(c);
            (
                relation,
                page,
                matches!(c.binding, ir::Binding::Var(_)) && c.owner.is_none(),
            )
        };
        if let (Some(_), true) = (text, own_variable)
            && self.where_control_lookup(st, idx, None, ctl_page.as_deref())?
        {
            return Ok(Value::Null);
        }
        unsupported("TestField.Lookup on a control that is not bound to a table field")
    }

    /// A control's own `Table.Field where(...)` relation: whether it is the measured shape, in which the lookup has run.
    /// `false` leaves the caller's refusal. `field`: the source field of the control, `None` for a page variable.
    fn where_control_lookup(
        &mut self,
        st: &St,
        idx: usize,
        field: Option<&ir::Field>,
        ctl_page: Option<&str>,
    ) -> Result<bool, Signal> {
        if ctl_page.is_some() {
            return Ok(false);
        }
        let engine = self.engine();
        let Some((related, target, conditions)) = control_relation_target(&engine, &page_of(&engine, st).controls[idx])
        else {
            return Ok(false);
        };
        let table = related.object as usize;
        let position = |t: &al_data::TableDef, n: &str| t.fields.iter().position(|d| d.name.eq_ignore_ascii_case(n));
        let source = if self.has_source(st) {
            Some(self.table(&self.page_rec(st))?)
        } else {
            None
        };
        let wheres: Option<Vec<ir::RelationWhere>> = conditions
            .iter()
            .map(|(name, kind, value)| {
                let related = position(&related, name)?;
                match kind.as_str() {
                    "const" | "filter" => Some(ir::RelationWhere::Value {
                        related,
                        text: value.clone(),
                        filter: kind == "filter",
                    }),
                    "field" => Some(ir::RelationWhere::Field {
                        related,
                        own: position(source.as_deref()?, value)?,
                    }),
                    _ => None,
                }
            })
            .collect();
        let page = table_page(&engine, table, "LookupPageId");
        let (Some(wheres), Some(page_object)) = (wheres, page) else {
            return Ok(false);
        };
        let Some(filter) = self.where_lookup_filter(st, idx, table, target, &wheres, page_object)? else {
            return Ok(false);
        };
        self.lookup_through_page(st, idx, field, page_object, Some(target), Some(filter))?;
        Ok(true)
    }

    /// The where() filter of a table field's relation, for its one arm without a condition; `None`: not measured.
    pub(super) fn field_where_filter(
        &mut self,
        st: &St,
        idx: usize,
        field: &ir::Field,
        arm: &ir::RelationArm,
        table: usize,
        page_object: usize,
    ) -> Result<Option<FieldFilter>, Signal> {
        let one_plain_arm = field.relation_arms.len() == 1 && arm.conditions.is_empty() && arm.assumes.is_empty();
        let (true, Some(target), Some(wheres)) = (one_plain_arm, arm.field, &arm.wheres) else {
            return Ok(None);
        };
        self.where_lookup_filter(st, idx, table, target, wheres, page_object)
    }

    /// The filter, in filter group 0, under which the lookup list of a TableRelation with a where() clause opens: `None` for
    /// every shape that is not measured, which the caller refuses. Assumption `lookup-list-where-relation` (corpus PR 2625,
    /// pages/lookups/LookupRelationWhere.al, codeunit "LKW Lookup Where Relation"):
    /// - one condition on a relation that names its field, on a table field or on a page control: `field()` with a value
    ///   (TempDialog_FieldByField_FirstRow_OK :318, TempDialog_ControlByField_FirstRow_OK :419) or blank
    ///   (TempDialog_FieldByField_BlankHostField :369), `const()` of one value (TempDialog_FieldByConst_FirstRow_OK :385,
    ///   TempDialog_ControlByConst_SecondRow_OK :469) or `filter(x | '')` (TempDialog_FieldByFilter_FirstRow_OK :402,
    ///   TempDialog_ControlByFilter_SecondRow_OK :486); the fields are Code, the value fits the related one and holds no
    ///   character that a filter text reads as something else;
    /// - the looked-up control is blank (the file header: a held value is not measured); one that is not editable or not
    ///   enabled only on a Card opened for editing with `field()`;
    /// - the page is a StandardDialog over a temporary or a stored table that the test opened with OpenNew, one over page
    ///   variables (`const()` and `filter()` on a control) opened with OpenEdit, or a Card over a stored table opened with
    ///   OpenNew or OpenEdit (the cells at `host_measured`);
    /// - the lookup page is the related table's LookupPageId: a List with `Editable = false` and the parts of
    ///   `where_list_page_measured`, whose code leaves the filters alone (`keeping_where_filters`).
    fn where_lookup_filter(
        &mut self,
        st: &St,
        idx: usize,
        table: usize,
        target: usize,
        wheres: &[ir::RelationWhere],
        page_object: usize,
    ) -> Result<Option<FieldFilter>, Signal> {
        let [condition] = wheres else {
            return Ok(None);
        };
        let engine = self.engine();
        // A table with a DrillDownPageId and no LookupPageId: measured (BC ends the test with a NullReferenceException,
        // LookupRelationWhere.al DrillDownPageOnly_ByField_SecondRow_OK :1141, _ByConst_ :1165), not served here.
        if table_page(&engine, table, "LookupPageId") != Some(page_object) {
            return Ok(None);
        }
        let Some(related) = engine.tables[table].clone() else {
            return Ok(None);
        };
        let control = &page_of(&engine, st).controls[idx];
        let has_source = self.has_source(st);
        let bound_as_measured = match control.binding {
            ir::Binding::Field(_) => has_source,
            ir::Binding::Var(_) => !has_source,
            _ => false,
        };
        let host_type = &engine.object_facts[st.borrow().object as usize].page_type;
        let (opened_by_test, mode) = {
            let s = st.borrow();
            (s.host.is_none() && s.opened_by_test && !s.modal && !s.lookup, s.mode)
        };
        let temporary = has_source && self.page_rec(st).borrow().temporary;
        // The host and how the test opened it, one arm per measured cell group (LookupRelationWhere.al): a
        // StandardDialog over a table with OpenNew (TempDialog_ :318 to :486, StoredDialog_FieldByField_SecondRow_OK :503),
        // one over page variables with OpenEdit (VariableDialog_ :638, :653), a Card over a stored table with OpenNew or
        // OpenEdit (Card_ :520 to :621). A page that declares no PageType is a Card.
        let host_measured = match host_type {
            Some(ir::PageType::StandardDialog) if has_source => mode == PageMode::New,
            Some(ir::PageType::StandardDialog) => mode == PageMode::Edit,
            Some(ir::PageType::Card) | None => has_source && !temporary && mode != PageMode::View,
            _ => false,
        };
        let page = page_of(&engine, st);
        let plain_host = page.extensions.is_empty()
            && page.ext_triggers.is_empty()
            && control.owner.is_none()
            && !engine.events.any_subscriber_of(st.borrow().object as usize);
        if !(bound_as_measured && host_measured && opened_by_test && plain_host) {
            return Ok(None);
        }
        // A page or control that is not editable, or a control not enabled: BC writes the pick all the same, measured on a
        // Card opened for editing with a field() condition (LookupRelationWhere.al ControlNotEditable_SecondRow_OK :771
        // to ControlRelationNotEditable_SecondRow_OK :849). Another host or condition has no cell.
        let writable =
            !self.says_editable_false(st) && self.control_editable(st, idx)? && self.control_enabled(st, idx)?;
        if !writable
            && !(matches!(host_type, Some(ir::PageType::Card) | None)
                && st.borrow().mode == PageMode::Edit
                && matches!(condition, ir::RelationWhere::Field { .. }))
        {
            return Ok(None);
        }
        if !matches!(self.control_value(st, idx)?, Value::Code(v) if v.to_string().is_empty()) {
            return Ok(None);
        }
        let code = |t: &al_data::TableDef, pos: usize| {
            let f = &t.fields[pos];
            f.stored && matches!(f.ty, al_builtins::value::RtType::Code(_))
        };
        let (ir::RelationWhere::Value { related: filtered, .. } | ir::RelationWhere::Field { related: filtered, .. }) =
            condition;
        let filtered = *filtered;
        if filtered == target || !code(&related, filtered) || !code(&related, target) {
            return Ok(None);
        }
        if !self.where_list_page_measured(page_object, &related) {
            return Ok(None);
        }
        // A value longer than the related field holds: measured (LookupRelationWhere.al LongHostField_TwelveCharacters
        // :703, LongHostField_Control_TwelveCharacters :749), not served here.
        let al_builtins::value::RtType::Code(length) = related.fields[filtered].ty else {
            return Ok(None);
        };
        // A value that a filter text reads as something else (`&`, `|`, `*`, `..`, ...) has no cell.
        let fits = |v: &Value| match v {
            Value::Code(c) => {
                let c = c.to_string();
                !al_builtins::filter::needs_quotes(&c)
                    && !c.contains(['*', '?', '@', '\'', '%'])
                    && length.is_none_or(|n| c.chars().count() <= n as usize)
            }
            _ => false,
        };
        let blank = |v: &Value| matches!(v, Value::Code(c) if c.to_string().is_empty());
        let one_value = |e: &FilterExpr| matches!(e, FilterExpr::Eq(v @ Value::Code(_)) if !blank(v));
        let expr = match condition {
            ir::RelationWhere::Value { text, filter, .. } => {
                let Ok(expr) = self.parse_filter_text(text, &related.fields[filtered].ty) else {
                    return Ok(None);
                };
                let measured = if *filter {
                    matches!(&expr, FilterExpr::Or(xs) if matches!(&xs[..],
                        [a @ FilterExpr::Eq(v), FilterExpr::Eq(b)] if one_value(a) && fits(v) && blank(b)))
                } else {
                    one_value(&expr) && matches!(&expr, FilterExpr::Eq(v) if fits(v))
                };
                if !measured {
                    return Ok(None);
                }
                expr
            }
            ir::RelationWhere::Field { own, .. } => {
                let rec = self.page_rec(st);
                let source = self.table(&rec)?;
                let own_control_field = matches!(control.binding, ir::Binding::Field(p) if p == *own);
                if own_control_field || !code(&source, *own) {
                    return Ok(None);
                }
                let value = rec.borrow().fields[*own].clone();
                if !fits(&value) {
                    return Ok(None);
                }
                where_field_expr(value, &related.fields[filtered].ty)?
            }
        };
        assume(Assumption::LookupListWhereRelation);
        Ok(Some(where_filter(filtered, expr)))
    }

    /// Whether page `page_object` is a lookup list as `where_lookup_filter` has it (LookupRelationWhere.al page
    /// "LKW Child List").
    fn where_list_page_measured(&self, page_object: usize, related: &al_data::TableDef) -> bool {
        let page = Self::relation_lookup_page(page_object);
        let engine = self.engine();
        let property = |name: &str| {
            engine.program.objects[page_object]
                .properties
                .iter()
                .find(|(k, _)| k.eq_ignore_ascii_case(name))
                .map(|(_, v)| v.trim().trim_matches('"'))
        };
        // The parts of a real list page, one list each and all together (LookupRelationWhereLists.al
        // DataCaptionFields_FirstRow_OK, NoOnOpenPage_, HiddenColumns_, HiddenSystemParts_, NavigationRunObject_,
        // PlainAction_, AfterGetTriggers_, AllTogether_FirstRow_OK).
        let code_is = |triggers: &'static [&'static str], control_triggers: &'static [&'static str]| {
            self.page_own_code_is(
                &page,
                &PinnedCode {
                    triggers,
                    control_triggers,
                    properties: &["editable", "datacaptionfields"],
                    control_props: Some(&[
                        "applicationarea",
                        "caption",
                        "tooltip",
                        "visible",
                        "systempart",
                        "runobject",
                        "runpagelink",
                        "showcaption",
                        "image",
                    ]),
                    action_props: Some(&[]),
                    part_props: None,
                    table_triggers: &[],
                    action_groups: true,
                },
            )
        };
        let triggers_measured = [&[][..], &["onaction"]]
            .into_iter()
            .any(|actions| code_is(&[], actions) || code_is(&["onaftergetrecord", "onaftergetcurrrecord"], actions))
            || code_is(&["onopenpage"], &[]);
        // A hidden column and a hidden systempart Links or Notes; a part that shows has no cell.
        let definition = page_of(&engine, &page);
        let hidden_parts_only = definition.dropped_parts == definition.hidden_system_parts
            && definition.controls.iter().all(|c| {
                c.props.iter().all(|(k, v)| {
                    !k.eq_ignore_ascii_case("visible")
                        || matches!(v, ir::PropVal::Lit(text) if text.trim().eq_ignore_ascii_case("false"))
                })
            });
        // `ShowCaption = false` on the repeater and `Image` on an action or action group, nowhere else (corpus PR 2760, "LKF Lookup List Facts" ListWithFurtherFacts_FirstRow_OK).
        let captions_and_images = definition.controls.iter().all(|c| {
            c.props.iter().all(|(k, v)| {
                if k.eq_ignore_ascii_case("showcaption") {
                    c.kind == ir::ControlKind::Repeater
                        && matches!(v, ir::PropVal::Lit(text) if text.trim().eq_ignore_ascii_case("false"))
                } else if k.eq_ignore_ascii_case("image") {
                    matches!(c.kind, ir::ControlKind::Action | ir::ControlKind::ActionGroup)
                } else {
                    true
                }
            })
        });
        engine.object_facts[page_object].page_type == Some(ir::PageType::List)
            && captions_and_images
            && property("editable").is_some_and(|v| v.eq_ignore_ascii_case("false"))
            && property("sourcetable").is_some_and(|t| named(&engine.program.objects[related.object as usize], t))
            && triggers_measured
            && hidden_parts_only
    }

    /// Runs `run`, a routine of the list that a where() relation opened, and refuses it when it leaves other filters
    /// behind: what such a list shows then is not measured. The pinned lists only log in OnOpenPage, OnAction,
    /// OnAfterGetRecord and OnAfterGetCurrRecord.
    pub(super) fn keeping_where_filters<T>(
        &mut self,
        st: &St,
        run: impl FnOnce(&mut Self) -> Result<T, Signal>,
    ) -> Result<T, Signal> {
        if !st.borrow().where_filtered {
            return run(self);
        }
        let rec = self.page_rec(st);
        let before = rec.borrow().filters.clone();
        let result = run(self);
        let same =
            |a: &FieldFilter, b: &FieldFilter| a.field == b.field && a.group == b.group && a.expr.identical(&b.expr);
        let after = &rec.borrow().filters;
        if before.len() != after.len() || !before.iter().zip(after.iter()).all(|(a, b)| same(a, b)) {
            return unsupported(
                "Lookup over a TableRelation with a where() clause onto a page whose code changes the filters (not pinned)",
            );
        }
        result
    }

    /// The lookup page of a relation opens modally on a blank field and a confirmed pick is written back through the
    /// control: `pos` is the related field (`None`: the first primary key field). Pinned for a table field's relation
    /// (testpage/TestPageFieldRelationLookup_Tests.al:104, :122, :142) and a control's own relation (corpus:"LT P115 Lookups"/P115_Lookup_PageIdAndRelation_OK,
    /// corpus:"LT P113 Lookups"/P113_LK_LookupWithPageRelation).
    pub(super) fn lookup_through_page(
        &mut self,
        st: &St,
        idx: usize,
        field: Option<&ir::Field>,
        page_object: usize,
        pos: Option<usize>,
        where_filter: Option<FieldFilter>,
    ) -> Result<Value, Signal> {
        let current = self.control_value(st, idx)?;
        // `None`: a page variable, served only blank (`where_lookup_filter`).
        let holds_value = field.is_some_and(|f| {
            !Self::same_values(
                std::slice::from_ref(&current),
                std::slice::from_ref(&Value::default_for(&f.ty)),
            )
        });
        let related = Self::relation_lookup_page(page_object);
        self.page_instance(&related)?;
        if let Some(filter) = &where_filter {
            self.page_rec(&related).borrow_mut().filters.push(filter.clone());
            related.borrow_mut().where_filtered = true;
        }
        self.refuse_relation_lookup_onto_find_list(&related)?;
        // A field that holds a value: the lookup page opens on the related row that holds it, a value that is no row opens on the
        // first row like a blank field (corpus:"LT Y80 LK Tests" Y80_LK_Card_HoldsMiddle, _HoldsNoRow,
        // _HoldsBlank, _HoldsLowerCase, _AltHoldsMiddle; corpus:"LT P82 Lookups"/Lookup_TableRelation_Ok for the first row). Pinned for a
        // related table of up to four rows; a larger table is refused (how much of it the page reads around the row is not pinned).
        let start = if holds_value {
            self.lookup_start_row(&related, &current, pos)?
        } else {
            None
        };
        let blank = Rc::new(RefCell::new(self.page_rec(&related).borrow().clone()));
        let close_only = field.is_some_and(|f| self.relation_close_only(st, idx, f, &related));
        self.lookup_pre_open(&related, &blank, start)?;
        // A filtered list with no row: measured (the list has no OK action, Cancel keeps the value; LookupRelationWhere.al
        // NoMatchingRow_Blank_OK :880 to NoMatchingRow_ControlByField_OK :1019), not served here.
        if where_filter.is_some() && self.view_row_count(&related)? == 0 {
            return unsupported("Lookup over a TableRelation with a where() clause that matches no row (not pinned)");
        }
        let origin = match field {
            _ if close_only => Some(RelationOrigin::List),
            Some(f) => self.relation_origin(st, idx, f, &related)?,
            None => None,
        };
        related.borrow_mut().relation_origin = origin;
        let before = close_only.then(|| self.relation_footprint(st));
        let ran = self.run_page_ui(&related, Some(blank), true);
        if let Some(before) = before {
            self.relation_close_only_ran(st, idx, &related, before, &ran)?;
        }
        let outcome = match ran {
            Ok(v) => v,
            Err(e) => return self.relation_lookup_error(&related, e),
        };
        let confirmed = self.relation_pick_written(&related, &outcome).unwrap_or_else(|| {
            matches!(&outcome, Value::Option(n, members)
                if members.get(*n as usize).is_some_and(|m| m == "LookupOK"))
        });
        if !confirmed {
            return Ok(Value::Null);
        }
        let picked = self.page_rec(&related);
        let table_def = self.table(&picked)?;
        let pos = pos.unwrap_or(table_def.keys[0][0]);
        let value = self.assumed_value_field(&picked, pos);
        st.borrow_mut().refresh.cancel();
        // The control's OnAfterLookup(Selected: RecordRef) runs with the picked row before the value is written, so Rec still holds
        // the old value (corpus:"LT P112 Pg Tests"/P112_Lookup_BasePageField_OK `base afterLookup sel=B rec=[]`,
        // P112_Lookup_ExtensionField_OK, P112_Lookup_ViewMode).
        {
            let engine = self.engine();
            let ctl = &page_of(&engine, st).controls[idx];
            let own = ctl.trigger("onafterlookup").map(|r| (ctl.owner, r));
            let added: Vec<(Option<usize>, usize)> = ctl
                .ext_triggers
                .iter()
                .filter(|(n, _, _)| n == "onafterlookup")
                .map(|(_, e, r)| (Some(*e), *r))
                .collect();
            let selected = Value::Library(
                "RecordRef".into(),
                Rc::new(RefCell::new(al_builtins::value::LibraryValue::RecordRef(
                    picked.clone(),
                ))),
            );
            for (owner, routine) in own.into_iter().chain(added) {
                let object = owner.unwrap_or(st.borrow().object as usize);
                let inst = self.owner_instance(st, owner);
                self.page_call(st, object, routine, inst, vec![selected.clone()])?;
            }
        }
        self.control_set_value(st, idx, &mut [value])?;
        Ok(Value::Null)
    }
}

/// The table objects of the program by lower-case ASCII name and by id, built once per engine: a page open asks
/// [`tables_named`] for every control and relation, so a scan of every object per ask grew with the program.
#[derive(Default)]
struct TableIndex {
    by_name: std::collections::HashMap<String, Vec<usize>>,
    by_id: std::collections::HashMap<u32, Vec<usize>>,
}

impl TableIndex {
    fn of(engine: &Engine) -> TableIndex {
        let mut index = TableIndex::default();
        for i in 0..engine.program.objects.len() {
            let o = &engine.program.objects[i];
            if !(o.is_kind(al_ir::ObjKind::Table) && o.table.is_some()) {
                continue;
            }
            index.by_name.entry(o.name.to_ascii_lowercase()).or_default().push(i);
            if let Some(id) = o.id {
                index.by_id.entry(id).or_default().push(i);
            }
        }
        index
    }
}

/// The literal `TableRelation` and `LookupPageId` of a control.
pub(super) fn own_relation_props(c: &ir::Control) -> (Option<String>, Option<String>) {
    let lit = |p: &str| match c.prop(p) {
        Some(ir::PropVal::Lit(v)) => Some(v.trim().to_string()),
        _ => None,
    };
    (lit("tablerelation"), lit("lookuppageid"))
}

/// Property `prop` of table object `table`, without quotes.
pub(super) fn table_property(engine: &Engine, table: usize, prop: &str) -> Option<String> {
    engine.program.objects[table]
        .properties
        .iter()
        .find(|(k, _)| k.eq_ignore_ascii_case(prop))
        .map(|(_, v)| v.trim().trim_matches('"').to_string())
}

/// The page a property names as `n`, by its name or its id.
fn page_named(engine: &Engine, n: &str) -> Option<usize> {
    engine.program.objects.heads().iter().position(|o| {
        o.is_kind(al_ir::ObjKind::Page) && (o.name.eq_ignore_ascii_case(n) || o.id.is_some_and(|i| i.to_string() == n))
    })
}

/// The page `LookupPageId` or `DrillDownPageId` of table object `table` names, when it is a compiled page.
pub(super) fn table_page(engine: &Engine, table: usize, prop: &str) -> Option<usize> {
    page_named(engine, &table_property(engine, table, prop)?)
}

/// The tables of the workspace a control's own TableRelation names as `name` (its name or its id), in program order.
pub(super) fn tables_named(engine: &Engine, name: &str) -> Vec<usize> {
    let index = engine.derived(|| TableIndex::of(engine));
    let mut found = index
        .by_name
        .get(&name.to_ascii_lowercase())
        .cloned()
        .unwrap_or_default();
    // The id is read only from a name of digits written as the id is (no sign, no leading zero), as `named` does.
    if name.starts_with(|c: char| c.is_ascii_digit()) {
        let by_id = name.parse::<u32>().ok().filter(|id| id.to_string() == name);
        if let Some(ids) = by_id.and_then(|id| index.by_id.get(&id)) {
            found.extend(ids.iter().filter(|i| !found.contains(i)).copied().collect::<Vec<_>>());
            found.sort_unstable();
        }
    }
    found
}

/// Whether object `o` is the one a relation or a page property names as `n` (its name or its id).
fn named(o: &al_ir::Object, n: &str) -> bool {
    // The id is written out only for a name of digits: this runs for every object of the workspace.
    o.name.eq_ignore_ascii_case(n)
        || n.starts_with(|c: char| c.is_ascii_digit()) && o.id.is_some_and(|i| i.to_string() == n)
}

/// A `TableRelation` of the plain shape `Table` or `Table.Field` (each name bare or in double quotes): the table and
/// field names. Any other shape (`where`, `if`, `filter`) gives `None`.
pub(super) fn simple_relation(text: &str) -> Option<(String, Option<String>)> {
    let mut names = Vec::new();
    let mut rest = text.trim();
    loop {
        let (name, after) = if let Some(r) = rest.strip_prefix('"') {
            let end = r.find('"')?;
            (r[..end].to_string(), &r[end + 1..])
        } else {
            let end = rest
                .find(|c: char| !(c.is_ascii_alphanumeric() || c == '_'))
                .unwrap_or(rest.len());
            if end == 0 {
                return None;
            }
            (rest[..end].to_string(), &rest[end..])
        };
        names.push(name);
        let after = after.trim_start();
        if after.is_empty() {
            break;
        }
        rest = after.strip_prefix('.')?.trim_start();
    }
    match names.as_slice() {
        [t] => Some((t.clone(), None)),
        [t, f] => Some((t.clone(), Some(f.clone()))),
        _ => None,
    }
}

/// One condition of a `TableRelation`'s `where` part: the field, the kind of its value in lower case (`const`, `field`,
/// `filter`) and the text inside the kind's parentheses, names without their double quotes.
pub(super) type RelationCondition = (String, String, String);

/// A `TableRelation` read into its plain part (table, field) and its `where` conditions.
pub(super) type RelationShape = ((String, Option<String>), Vec<RelationCondition>);

/// A `TableRelation` of the shape `Table`, `Table.Field` or either followed by `where(Field = kind(value), ...)`: the plain part
/// as [`simple_relation`] reads it, and each condition. Any other shape (`if`, a `where` part that does not end the text) gives
/// `None`.
pub(super) fn relation_with_conditions(text: &str) -> Option<RelationShape> {
    let Some(at) = top_level_where(text) else {
        return Some((simple_relation(text)?, Vec::new()));
    };
    let head = simple_relation(&text[..at])?;
    let inner = text[at + "where".len()..].trim().strip_prefix('(')?.strip_suffix(')')?;
    let mut conditions = Vec::new();
    for item in split_outside(inner, ',') {
        let (field, condition) = item.split_once('=')?;
        let condition = condition.trim();
        let open = condition.find('(')?;
        let value = condition[open..].strip_prefix('(')?.strip_suffix(')')?;
        let unquote = |s: &str| s.trim().trim_matches('"').to_string();
        conditions.push((
            unquote(field),
            condition[..open].trim().to_ascii_lowercase(),
            unquote(value),
        ));
    }
    Some((head, conditions))
}

/// A control's own literal TableRelation of the shape `Table.Field`, with or without a `where` part, as the gates of the
/// page-with-code shape read it: the one table of the workspace it names, the position of the field in that table, and the
/// conditions. `None` for another shape, a name that is not exactly one table, or a field that table does not have.
pub(super) fn control_relation_target(
    engine: &Engine,
    control: &ir::Control,
) -> Option<(Arc<al_data::TableDef>, usize, Vec<RelationCondition>)> {
    let Some(ir::PropVal::Lit(text)) = control.prop("tablerelation") else {
        return None;
    };
    let ((name, Some(target)), conditions) = relation_with_conditions(text)? else {
        return None;
    };
    let related = match tables_named(engine, &name).as_slice() {
        [t] => engine.tables[*t].clone()?,
        _ => return None,
    };
    let field = related
        .fields
        .iter()
        .position(|d| d.name.eq_ignore_ascii_case(&target))?;
    Some((related, field, conditions))
}

/// The byte position of the word `where` outside double quotes and parentheses, after a space and before a `(`.
fn top_level_where(text: &str) -> Option<usize> {
    let (mut quoted, mut depth) = (false, 0i32);
    for (i, c) in text.char_indices() {
        match c {
            '"' => quoted = !quoted,
            '(' if !quoted => depth += 1,
            ')' if !quoted => depth -= 1,
            _ if quoted || depth != 0 => {}
            _ if text.get(i..i + 5).is_some_and(|w| w.eq_ignore_ascii_case("where")) => {
                let before = text[..i].chars().next_back().is_some_and(char::is_whitespace);
                if before && text[i + 5..].trim_start().starts_with('(') {
                    return Some(i);
                }
            }
            _ => {}
        }
    }
    None
}

/// `text` split at each `sep` outside double quotes, single quotes and parentheses.
fn split_outside(text: &str, sep: char) -> Vec<&str> {
    let (mut out, mut start, mut depth, mut quote) = (Vec::new(), 0, 0i32, None);
    for (i, c) in text.char_indices() {
        match (quote, c) {
            (Some(q), c) if c == q => quote = None,
            (Some(_), _) => {}
            (None, '"' | '\'') => quote = Some(c),
            (None, '(') => depth += 1,
            (None, ')') => depth -= 1,
            (None, c) if c == sep && depth == 0 => {
                out.push(&text[start..i]);
                start = i + c.len_utf8();
            }
            _ => {}
        }
    }
    out.push(&text[start..]);
    out
}

#[cfg(test)]
mod tests {
    use super::*;

    const SRC: &str = r#"
table 50100 Cust { fields { field(1; Id; Integer) { } } }
table 50101 "50100" { fields { field(1; Id; Integer) { } } }
table 50102 "Ünï" { fields { field(1; Id; Integer) { } } }
page 50104 "Cust" { SourceTable = Cust; }
codeunit 50105 "50100" { }
"#;

    /// What `tables_named` answered before the index: a scan of every object, each tested with `named`.
    fn scan(engine: &Engine, name: &str) -> Vec<usize> {
        (0..engine.program.objects.len())
            .filter(|&i| {
                let o = &engine.program.objects[i];
                o.is_kind(al_ir::ObjKind::Table) && o.table.is_some() && named(o, name)
            })
            .collect()
    }

    #[test]
    fn the_index_answers_what_the_scan_answered() {
        let l = al_testkit::compile(SRC);
        let engine = Engine::new(l.program.clone(), al_testkit::blocked(&l));
        for name in [
            "Cust",
            "CUST",
            "cust",
            "50100",
            "50101",
            "050100",
            "+50100",
            "5010",
            "99999999999",
            "Ünï",
            "ünï",
            "ÜNÏ",
            "Missing",
            "",
        ] {
            assert_eq!(tables_named(&engine, name), scan(&engine, name), "{name:?}");
        }
        assert!(tables_named(&engine, "Cust").len() == 1 && tables_named(&engine, "50100").len() == 2);
    }
}
