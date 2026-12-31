//! `TestField.Lookup()` on a control bound to a page variable with its own `TableRelation` and no OnLookup (al-runner issue
//! 12008; assumption `lookup-variable-control`, corpus PR 2881, pages/lookups/LookupRelationVariable.al, codeunit "VLK
//! Variable Lookup", every value alike on BC 27.5, 28.5 and 29.0). Entry point: `variable_relation_lookup`, by `field_lookup`.
//! Owner of which host, control, relation and lookup list are served. Every other shape is refused.
//!
//! What the cells measured: the related list opens modally in lookup mode, on the row that holds the variable's value,
//! else on the first row (TestField_Lookup_HeldValue_OpensOnItsRow,
//! TestField_Lookup_HeldValueWithoutRow_OpensOnFirstRow). Every close but Cancel picks the row the handler stands on,
//! also `Close()` and a handler that returns (TestField_Lookup_CardVariableOkFirstRow_WritesIt to
//! TestField_Lookup_CardVariableHandlerReturns_WritesTheRow). The pick runs the control's OnAfterLookup with the old
//! value, then writes the variable as a SetValue does, with OnValidate
//! (TestField_Lookup_ControlTriggersOk_AfterLookupThenValidate, TestField_Lookup_HeldValueTriggers_SeeOldThenNew,
//! TestField_Lookup_ValidateRaises_ComesOutAndWritesNothing, TestField_Lookup_ShorterVariableLongValue_Raises), also
//! into a control that is not editable or not enabled (TestField_Lookup_NotEditableControl_WritesTheRow,
//! TestField_Lookup_DisabledControl_WritesTheRow).
//!
//! What the list does as it opens (LookupRelationVariableShapes.al, codeunit "VLS Lookup Shapes"): another key or a
//! FindLast in OnOpenPage decides the row (TestField_Lookup_KeyedListBlank_OpensOnFirstRowByNewKey,
//! TestField_Lookup_LastedListHeld_OpensOnLastRow). A filtering list is served over a held value, a collapsed tree always
//! opens on its first row.
//!
//! BC opens the lookup list on two instances: the first runs only OnInit and OnOpenPage and is dropped, the second runs
//! them again and then shows the rows (TestField_Lookup_EditableList_OpensTwoInstances,
//! TestField_Lookup_ReadOnlyList_OpensTwoInstances, TestField_Lookup_FixedList_OpensTwoInstances).

use super::pinned_shape::{properties_within, props_in};
use super::relation_lookup::{named, named_by, simple_relation, tables_named};
use super::relation_lookup_close::RelationOrigin;
use super::*;
use al_builtins::filter::FilterExpr;

const REFUSED: &str = "TestField.Lookup on a control that is not bound to a table field";
const FILTERS: &str = "a lookup page that filters its rows as it opens";
const TREE: &str = "a tree on this table or lookup page";

fn refused(what: &str) -> Signal {
    Signal::unsupported(format!("{REFUSED}: {what} (not pinned)"))
}

/// Filters, or a record with its key and order, as one value to compare by (`FilterSet`'s text holds the filters alone).
fn view_text(view: &impl std::fmt::Debug) -> String {
    format!("{view:?}")
}

impl Session {
    pub(super) fn variable_relation_lookup(&mut self, st: &St, idx: usize) -> Result<Value, Signal> {
        let engine = self.engine();
        let ctl = &page_of(&engine, st).controls[idx];
        let lit = |p: &str| match ctl.prop(p) {
            Some(ir::PropVal::Lit(v)) => Some(v.trim().to_string()),
            _ => None,
        };
        let (Some(text), ir::Binding::Var(_)) = (lit("tablerelation"), &ctl.binding) else {
            return unsupported(REFUSED);
        };
        if !self.variable_lookup_host(st) {
            return Err(refused("the host page"));
        }
        if !Self::variable_lookup_control(page_of(&engine, st), idx) {
            return Err(refused("the control"));
        }
        // A Variant holds a Code or Text too: the declared type decides (no cell has a Variant variable).
        let object = st.borrow().object as usize;
        let ir::Binding::Var(slot) = ctl.binding else {
            return unsupported(REFUSED);
        };
        let declared = engine.program.objects[object].globals.get(slot).map(|g| &g.ty);
        let current = self.control_value(st, idx)?;
        // A held value is measured on a Code variable only (TestField_Lookup_HeldValue_OpensOnItsRow).
        let blank = match (declared, &current) {
            (Some(RtType::Code(_)), Value::Code(t)) => t.to_string().is_empty(),
            (Some(RtType::Text(_)), Value::Text(t)) if t.to_string().is_empty() && self.text_pick_host(st) => true,
            _ => return Err(refused("the variable's type or held value")),
        };
        if matches!(current, Value::Text(_)) && self.has_source(st) {
            let host = self.page_rec(st);
            let on_row = st.borrow().cursor == Cursor::Row;
            if !on_row || self.stored_row(&host)?.is_none() {
                return Err(refused("the variable's type or held value"));
            }
        }
        let Some((table, pos)) = Self::variable_lookup_target(&engine, &text) else {
            return Err(refused("the relation"));
        };
        let Some(page_object) = Self::variable_lookup_list(&engine, table, lit("lookuppageid")) else {
            return Err(refused("the lookup page"));
        };
        al_builtins::assumptions::assume(al_builtins::assumptions::Assumption::LookupVariableControl);
        if !blank && !Self::variable_lookup_held(&engine, table, page_object) {
            return Err(refused("a held value on this table or lookup page"));
        }
        // A tree opens on its first row whatever the variable holds (TestField_Lookup_TreeHeldTop_OpensOnFirstRow,
        // TestField_Lookup_TreeHeldChild_OpensOnFirstRow); no cell has a row trigger or an OnOpenPage on one.
        let tree = Self::variable_lookup_tree(&engine, page_object);
        if tree && !Self::variable_lookup_held(&engine, table, page_object) {
            return Err(refused(TREE));
        }
        let first = match self.open_first_lookup_instance(page_object) {
            Ok(first) => first,
            Err(Signal::Error(_)) => return Err(refused("an error out of the lookup page")),
            Err(e) => return Err(e),
        };
        let related = Self::relation_lookup_page(page_object);
        self.page_instance(&related)?;
        let filtered = self.filtered_as_measured(&first, &related, blank, tree)?;
        // The cells with a tree or a filtering list hold a value that names a row.
        if (tree || filtered) && !blank && self.lookup_start_row(&related, &current, Some(pos))?.is_none() {
            return Err(refused(if tree { TREE } else { FILTERS }));
        }
        if tree && !self.tree_starts_at_top(&first)? {
            return Err(refused(TREE));
        }
        let start = if blank || tree {
            None
        } else {
            // A filtered list opens on the held row where its view shows it, else on the first shown row
            // (TestField_Lookup_FilteredListHeldShown_OpensOnHeldRow,
            // TestField_Lookup_FilteredListHeldHidden_OpensOnFirstShownRow).
            let view = if filtered { &first } else { &related };
            self.lookup_start_row(view, &current, Some(pos))?
        };
        let handed = Rc::new(RefCell::new(
            self.page_rec(&related)
                .borrow()
                .transfer(al_builtins::marks::Transfer::PageRun),
        ));
        if let Some(fields) = start {
            handed.borrow_mut().fields = fields.into();
            related.borrow_mut().lookup_held_row = true;
        }
        // The row a filtering list's second OnOpenPage has to leave the page's record on: the handed one.
        if filtered {
            let rec = handed.borrow();
            if let Some((_, row)) = &mut related.borrow_mut().lookup_filters {
                *row = Some(view_text(&(&rec.fields, rec.key, rec.ascending)));
            }
        }
        related.borrow_mut().relation_origin = Some(RelationOrigin::Variable);
        let outcome = match self.run_page_ui(&related, Some(handed), true) {
            Ok(v) => v,
            Err(Signal::Error(_)) => return Err(refused("an error out of the lookup page")),
            Err(e) => return Err(e),
        };
        let Some(written) = self.relation_pick_written(&related, &outcome) else {
            return Err(refused("what the handler did on the lookup page"));
        };
        if !written {
            return Ok(Value::Null);
        }
        let picked = self.page_rec(&related);
        let value = self.assumed_value_field(&picked, pos);
        // A list with no row picks a blank: measured only where the variable is blank and nothing runs on the write
        // (TestField_Lookup_CardNoRows_OffersNoOk). Every cell with triggers picks another value than the held one.
        let triggers = !page_of(&engine, st).controls[idx].triggers.is_empty();
        let text = |v: &Value| match v {
            Value::Code(t) | Value::Text(t) => Some(t.to_string()),
            _ => None,
        };
        let nothing = text(&value).is_some_and(|t| t.is_empty());
        if nothing && (!blank || triggers) {
            return Err(refused("a lookup page with no row to pick"));
        }
        if triggers && text(&value) == text(&current) {
            return Err(refused("a pick of the held value on a control with triggers"));
        }
        st.borrow_mut().refresh.cancel();
        if let Err(e) = self.run_after_lookup(st, idx, &picked) {
            return Err(match e {
                Signal::Error(_) => refused("an error out of OnAfterLookup"),
                e => e,
            });
        }
        // A card without a source table writes the pick as a SetValue does (TestField_Lookup_TextVariable_WritesTheRow); a
        // Text variable on a host with one takes the key as it is (TestField_Lookup_TextOnSourceCard_WritesRow,
        // TestField_Lookup_TextOnWorksheet_WritesRow): what a typed text there stores is not pinned.
        let written = if matches!(current, Value::Text(_)) && self.has_source(st) {
            // Only a key that fits is measured there.
            if matches!((declared, text(&value)), (Some(RtType::Text(Some(max))), Some(t)) if t.chars().count() > *max as usize)
            {
                return Err(refused("a picked value the variable does not take"));
            }
            self.control_write_value(st, idx, &mut [value])
        } else {
            self.control_set_value(st, idx, &mut [value])
        };
        match written {
            // An OnValidate error comes out as at SetValue (TestField_Lookup_ValidateRaises_ComesOutAndWritesNothing). A
            // value the variable does not take (TestField_Lookup_ShorterVariableLongValue_Raises) raises here without
            // that text, so it is refused.
            Err(Signal::Error(e)) if !e.message.starts_with("Validation error for Field: ") => {
                Err(refused("a picked value the variable does not take"))
            }
            r => r.map(|_| Value::Null),
        }
    }

    /// The first of the two instances BC opens the list on: OnInit and OnOpenPage, then it is dropped with no close trigger
    /// (TestField_Lookup_EditableList_OpensTwoInstances: `init 1;open 1;init 1;open 1;...;closed 1`).
    fn open_first_lookup_instance(&mut self, page_object: usize) -> Result<St, Signal> {
        let first = Self::relation_lookup_page(page_object);
        first.borrow_mut().relation_origin = Some(RelationOrigin::Variable);
        self.page_instance(&first)?;
        self.page_oninit(&first)?;
        if self.declares(&first, "onopenpage") {
            self.page_trigger(&first, "onopenpage", vec![])?;
        }
        Ok(first)
    }

    /// Whether the tree's first row, in the order its first instance reads, is a top row.
    fn tree_starts_at_top(&mut self, first: &St) -> Result<bool, Signal> {
        let Some(field) = self.tree_indentation(first) else {
            return Ok(false);
        };
        let name = field
            .rsplit('.')
            .next()
            .unwrap_or_default()
            .trim_matches('"')
            .to_string();
        let rec = self.page_rec(first);
        let table = self.table(&rec)?;
        let Some(pos) = table.fields.iter().position(|f| f.name.eq_ignore_ascii_case(&name)) else {
            return Ok(false);
        };
        let rows = self.view_rows(&rec, 1)?;
        Ok(rows.first().is_some_and(|row| matches!(row[pos], Value::Integer(0))))
    }

    /// Whether the list filters its rows, from the first instance, and only in the measured way: an OnOpenPage (no OnInit)
    /// that leaves `SetRange`s of one value on normal Boolean fields, shows a row and moves neither key, order nor record, on a list that is no tree, over a held value
    /// (TestField_Lookup_FilteredListHeldAfterLast_OpensOnFirstShownRow). `related` is the second instance before its open:
    /// it is told the filters each of its triggers has to leave.
    fn filtered_as_measured(&mut self, first: &St, related: &St, blank: bool, tree: bool) -> Result<bool, Signal> {
        let opened = self.page_rec(first);
        let fresh = self.page_rec(related);
        let table = self.table(&opened)?;
        let (opened, fresh) = (opened.borrow(), fresh.borrow());
        let filtered = !opened.filters.is_empty();
        let unmoved = opened.key == fresh.key
            && opened.ascending == fresh.ascending
            && Self::same_values(&opened.fields, &fresh.fields);
        let measured_kind = opened.filters.iter().all(|f| {
            f.group == 0
                && table.fields.get(f.field).is_some_and(|d| d.stored)
                && matches!(
                    &f.expr,
                    FilterExpr::Range(Some(Value::Boolean(a)), Some(Value::Boolean(b))) if a == b
                )
        });
        if opened.marked_only
            || filtered && (blank || tree || !unmoved || !measured_kind || self.declares(first, "oninit"))
        {
            return Err(refused(FILTERS));
        }
        drop((opened, fresh));
        if filtered && self.view_rows(&self.page_rec(first), 1)?.is_empty() {
            return Err(refused(FILTERS));
        }
        // A tree has no trigger that could filter it; the filter it then holds is the platform's own cut.
        if !tree {
            let filters = view_text(&self.page_rec(first).borrow().filters);
            related.borrow_mut().lookup_filters = Some((filters, None));
        }
        Ok(filtered)
    }

    /// Refuses a lookup list whose filters differ from those the first instance's OnOpenPage left, or that shows marked rows
    /// only. Asked after every page trigger of the second instance (`page_trigger`), OnInit excepted: it can filter where
    /// the first did not (an OnOpenPage that reads the held row, a row trigger) and change it again later (another row,
    /// OnClosePage). OnQueryClosePage does not run through `page_trigger`: the OnClosePage step after it, declared or not,
    /// asks (`LV Tests::FilterFromQueryClose`).
    pub(super) fn refuse_filtered_variable_lookup(&mut self, st: &St, trigger: &str) -> Result<(), Signal> {
        let (expected, handed) = match &st.borrow().lookup_filters {
            Some(e) if trigger != "oninit" => e.clone(),
            _ => return Ok(()),
        };
        let rec = self.page_rec(st);
        let rec = rec.borrow();
        let moved = trigger == "onopenpage"
            && handed.is_some_and(|row| row != view_text(&(&rec.fields, rec.key, rec.ascending)));
        if moved || rec.marked_only || view_text(&rec.filters) != expected {
            return Err(refused(FILTERS));
        }
        Ok(())
    }

    /// Whether the list is a tree that opens collapsed (TestField_Lookup_TreeBlankWalk_ReachesTopRowsOnly).
    fn variable_lookup_tree(engine: &Engine, page_object: usize) -> bool {
        engine.program.objects[page_object]
            .page
            .as_ref()
            .is_some_and(|p| p.controls.iter().any(|c| c.prop("showastree").is_some()))
    }

    /// A top-level Card, StandardDialog or Worksheet, not modal, not itself a lookup, opened with OpenEdit, run by code, or
    /// (a Card) opened with OpenView, with no page extension, subscriber or unsaved row. A Card with or without a source
    /// table, a StandardDialog without one, a Worksheet with one, and no page property or trigger that no cell has
    /// (TestField_Lookup_CardVariableOkSecondRow_WritesIt, TestField_Lookup_StandardDialog_WritesTheRow,
    /// TestField_Lookup_CardWithSourceTableView_WritesTheRow, TestField_Lookup_Worksheet_WritesTheRow,
    /// TestField_Lookup_PageRunByCode_WritesTheRow, TestField_Lookup_PageHandlerRun_WritesTheRow).
    fn variable_lookup_host(&self, st: &St) -> bool {
        let engine = self.engine();
        let object = st.borrow().object as usize;
        let page = page_of(&engine, st);
        let (plain_state, view) = {
            let s = st.borrow();
            let plain = s.host.is_none() && !s.modal && !s.lookup && !s.dirty && !s.draft && s.mode != PageMode::New;
            (plain, s.mode == PageMode::View)
        };
        let has_source = engine.program.objects[object]
            .properties
            .iter()
            .any(|(k, _)| k.eq_ignore_ascii_case("SourceTable"));
        let shape = match engine.object_facts[object].page_type {
            Some(ir::PageType::Card) => true,
            Some(ir::PageType::StandardDialog) => !has_source && !view,
            Some(ir::PageType::Worksheet) => has_source && !view,
            _ => false,
        };
        plain_state
            && shape
            && properties_within(&engine, object, &[])
            && page
                .triggers
                .iter()
                .all(|(n, _)| matches!(n.as_str(), "onopenpage" | "onaftergetrecord" | "onaftergetcurrrecord"))
            && !self.is_request_page(st)
            && page.extensions.is_empty()
            && page.ext_triggers.is_empty()
            && !engine.events.any_subscriber_of(object)
    }

    /// The hosts a Text pick is measured on: a Card without a source table, a Card with one opened to edit, a Worksheet
    /// (TestField_Lookup_TextVariable_WritesTheRow, TestField_Lookup_TextOnSourceCard_WritesRow,
    /// TestField_Lookup_TextOnWorksheet_WritesRow).
    fn text_pick_host(&self, st: &St) -> bool {
        let engine = self.engine();
        let object = st.borrow().object as usize;
        let has_source = engine.program.objects[object]
            .properties
            .iter()
            .any(|(k, _)| k.eq_ignore_ascii_case("SourceTable"));
        match engine.object_facts[object].page_type {
            Some(ir::PageType::Card) => !has_source || st.borrow().mode != PageMode::View,
            Some(ir::PageType::Worksheet) => true,
            _ => false,
        }
    }

    /// A field control the page declares itself, at the top or in groups that only have a caption
    /// (TestField_Lookup_ControlInAGroup_WritesTheRow), that sets nothing but the measured properties, has Editable and
    /// Enabled only as `false`, and has no trigger but OnValidate and OnAfterLookup.
    fn variable_lookup_control(page: &ir::Page, idx: usize) -> bool {
        let ctl = &page.controls[idx];
        let mut parent = ctl.parent;
        while let Some(p) = parent {
            let group = &page.controls[p];
            if group.kind != ir::ControlKind::Group
                || !group.triggers.is_empty()
                || !props_in(&group.props, &["caption"])
            {
                return false;
            }
            parent = group.parent;
        }
        ctl.kind == ir::ControlKind::Field
            && ctl.owner.is_none()
            && ctl.ext_triggers.is_empty()
            && ctl
                .triggers
                .iter()
                .all(|(n, _)| n == "onvalidate" || n == "onafterlookup")
            && props_in(
                &ctl.props,
                &[
                    "tablerelation",
                    "lookuppageid",
                    "applicationarea",
                    "caption",
                    "tooltip",
                    "editable",
                    "enabled",
                ],
            )
            && ["editable", "enabled"].iter().all(|p| match ctl.prop(p) {
                None => true,
                Some(ir::PropVal::Lit(v)) => v.trim().eq_ignore_ascii_case("false"),
                Some(_) => false,
            })
    }

    /// A held value is measured on a table with a one-field key and a list whose rows run no trigger
    /// (TestField_Lookup_HeldValue_OpensOnItsRow).
    fn variable_lookup_held(engine: &Engine, table: usize, page_object: usize) -> bool {
        let one_key = engine.tables[table].as_ref().is_some_and(|d| d.keys[0].len() == 1);
        let quiet_rows = engine.program.objects[page_object].page.as_ref().is_some_and(|p| {
            p.triggers
                .iter()
                .all(|(n, _)| n != "onaftergetrecord" && n != "onaftergetcurrrecord")
        });
        one_key && quiet_rows
    }

    /// The table and field of a relation `Table` or `Table.Field`: a Normal table of the workspace with no extension or
    /// subscriber, and a primary key field of it (TestField_Lookup_CardVariableOkSecondRow_WritesIt,
    /// TestField_Lookup_RelationNamesTableOnly_WritesTheKey, TestField_Lookup_SecondKeyField_WritesThatField). A table
    /// named alone has a one-field key. A field outside the key raises in BC
    /// (TestField_Lookup_RelationOnNonKeyField_Raises) and stays refused.
    fn variable_lookup_target(engine: &Engine, text: &str) -> Option<(usize, usize)> {
        let (table_name, field_name) = simple_relation(text)?;
        let [table] = tables_named(engine, &table_name)[..] else {
            return None;
        };
        let def = engine.tables[table].as_ref()?;
        let decl = engine.program.objects[table].table.as_ref()?;
        let normal = matches!(
            engine.object_facts[table].table_type,
            None | Some(ir::TableType::Normal)
        );
        if !normal || !decl.extensions.is_empty() || engine.events.any_subscriber_of(table) {
            return None;
        }
        let pos = match field_name {
            Some(name) => def.keys[0]
                .iter()
                .copied()
                .find(|&i| def.fields[i].name.eq_ignore_ascii_case(&name))?,
            None => match def.keys[0][..] {
                [only] => only,
                _ => return None,
            },
        };
        matches!(def.fields[pos].ty, RtType::Code(_)).then_some((table, pos))
    }

    /// The list that opens: the control's `LookupPageId`, else the table's
    /// (TestField_Lookup_ControlLookupPageId_OpensThatList, TestField_Lookup_CardVariableOkSecondRow_WritesIt). A List
    /// over the related table with no extension or subscriber, no page property or trigger that no cell has, and no
    /// control with a trigger.
    fn variable_lookup_list(engine: &Engine, table: usize, on_control: Option<String>) -> Option<usize> {
        let object = &engine.program.objects[table];
        // A control's LookupPageId is measured only where the table names a page too.
        let of_table = object
            .properties
            .iter()
            .find(|(k, _)| k.eq_ignore_ascii_case("LookupPageId"))
            .map(|(_, v)| v.clone())?;
        let name = on_control.unwrap_or(of_table);
        let name = name.trim().trim_matches('"');
        // Heads only: a pass over the objects themselves would make every lazy one it passes.
        let page_object = engine
            .program
            .objects
            .heads()
            .iter()
            .position(|o| o.is_kind(al_ir::ObjKind::Page) && named_by(&o.name, o.id, name))?;
        let page = engine.program.objects[page_object].page.as_ref()?;
        let source = engine.program.objects[page_object]
            .properties
            .iter()
            .find(|(k, _)| k.eq_ignore_ascii_case("SourceTable"))
            .map(|(_, v)| v.trim().trim_matches('"'))?;
        let served = named(object, source)
            && engine.object_facts[page_object].page_type == Some(ir::PageType::List)
            && properties_within(
                engine,
                page_object,
                &[
                    "editable",
                    "insertallowed",
                    "modifyallowed",
                    "deleteallowed",
                    "cardpageid",
                    "datacaptionfields",
                ],
            )
            // With InsertAllowed, ModifyAllowed or DeleteAllowed the first instance's OnOpenPage (and maybe OnInit) reads
            // Editable() No in BC
            // (TestField_Lookup_FixedList_OpensTwoInstances) and Yes here.
            && (page.triggers.iter().all(|(n, _)| n != "onopenpage" && n != "oninit")
                || !engine.program.objects[page_object].properties.iter().any(|(k, _)| {
                    ["insertallowed", "modifyallowed", "deleteallowed"]
                        .iter()
                        .any(|p| k.eq_ignore_ascii_case(p))
                }))
            && page.unsupported.is_empty()
            && page.extensions.is_empty()
            && page.ext_triggers.is_empty()
            && !engine.events.any_subscriber_of(page_object)
            && page.triggers.iter().all(|(n, _)| {
                matches!(
                    n.as_str(),
                    "oninit"
                        | "onopenpage"
                        | "onaftergetrecord"
                        | "onaftergetcurrrecord"
                        | "onqueryclosepage"
                        | "onclosepage"
                )
            })
            // An action runs only when the handler invokes it, which the handler's calls exclude
            // (TestField_Lookup_ListWithActionsAndTriggers_WritesTheRow).
            && page.controls.iter().all(|c| match c.kind {
                ir::ControlKind::Action => true,
                // System parts are no controls; a part with a page of its own would run that page's code.
                ir::ControlKind::Field
                | ir::ControlKind::Group
                | ir::ControlKind::Repeater
                | ir::ControlKind::ActionGroup => {
                    // Only the properties a served list of the cells has; a tree only as the cells have it, collapsed.
                    let collapsed = |p: &str, v: &str| match c.prop(p) {
                        Some(ir::PropVal::Lit(l)) => l.trim().eq_ignore_ascii_case(v),
                        _ => false,
                    };
                    (c.prop("showastree").is_none()
                        || collapsed("showastree", "true") && collapsed("treeinitialstate", "CollapseAll"))
                        && c.triggers.is_empty()
                        && props_in(
                            &c.props,
                            &[
                                "applicationarea",
                                "caption",
                                "tooltip",
                                "visible",
                                "indentationcolumn",
                                "indentationcontrols",
                                "styleexpr",
                                "showastree",
                                "treeinitialstate",
                            ],
                        )
                }
                _ => false,
            });
        let tree = Self::variable_lookup_tree(engine, page_object);
        (served && (!tree || page.triggers.is_empty())).then_some(page_object)
    }
}
