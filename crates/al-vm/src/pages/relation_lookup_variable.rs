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
//! TestField_Lookup_LastedListHeld_OpensOnLastRow). A filtering list and a tree are refused.
//!
//! BC opens the lookup list on two instances: the first runs only OnInit and OnOpenPage and is dropped, the second runs
//! them again and then shows the rows (TestField_Lookup_EditableList_OpensTwoInstances,
//! TestField_Lookup_ReadOnlyList_OpensTwoInstances, TestField_Lookup_FixedList_OpensTwoInstances).

use super::pinned_shape::{properties_within, props_in};
use super::relation_lookup::{named, named_by, simple_relation, tables_named};
use super::relation_lookup_close::RelationOrigin;
use super::*;

const REFUSED: &str = "TestField.Lookup on a control that is not bound to a table field";

fn refused(what: &str) -> Signal {
    Signal::unsupported(format!("{REFUSED}: {what} (not pinned)"))
}

/// Which row a filtered list opens on is not served: a held value the filter hides opens on the first shown row in BC
/// (TestField_Lookup_FilteredListHeldHidden_OpensOnFirstShownRow), and the open here takes the next one.
fn filtering_list() -> Signal {
    refused("a lookup page that filters its rows as it opens")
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
            // A Text pick is written through SetValue's own step, which takes a Card without a source table only
            // (TestField_Lookup_TextVariable_WritesTheRow).
            (Some(RtType::Text(_)), Value::Text(t)) if t.to_string().is_empty() && self.text_pick_host(st) => true,
            _ => return Err(refused("the variable's type or held value")),
        };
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
        let filtered = match self.open_first_lookup_instance(page_object) {
            Ok(filtered) => filtered,
            Err(Signal::Error(_)) => return Err(refused("an error out of the lookup page")),
            Err(e) => return Err(e),
        };
        if filtered {
            return Err(filtering_list());
        }
        let related = Self::relation_lookup_page(page_object);
        self.page_instance(&related)?;
        let start = if blank {
            None
        } else {
            self.lookup_start_row(&related, &current, Some(pos))?
        };
        let handed = Rc::new(RefCell::new(self.page_rec(&related).borrow().clone()));
        if let Some(fields) = start {
            handed.borrow_mut().fields = fields.into();
            related.borrow_mut().lookup_held_row = true;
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
        match self.control_set_value(st, idx, &mut [value]) {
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
    /// Whether the instance left a filter on its rows.
    fn open_first_lookup_instance(&mut self, page_object: usize) -> Result<bool, Signal> {
        let first = Self::relation_lookup_page(page_object);
        first.borrow_mut().relation_origin = Some(RelationOrigin::Variable);
        self.page_instance(&first)?;
        self.page_oninit(&first)?;
        if self.declares(&first, "onopenpage") {
            self.page_trigger(&first, "onopenpage", vec![])?;
        }
        Ok(self.filters_rows(&first))
    }

    /// The second instance can filter where the first did not (an OnOpenPage that reads the held row, a row trigger) and
    /// clear it again later (another row, OnClosePage), so it is asked after each of its page triggers, and once after its
    /// OnOpenPage step for a filter OnInit left.
    pub(super) fn refuse_filtered_variable_lookup(&mut self, st: &St) -> Result<(), Signal> {
        if st.borrow().relation_origin == Some(RelationOrigin::Variable) && self.filters_rows(st) {
            return Err(filtering_list());
        }
        Ok(())
    }

    /// Whether the lookup page's record holds a filter or shows marked rows only.
    fn filters_rows(&mut self, st: &St) -> bool {
        let rec = self.page_rec(st);
        let rec = rec.borrow();
        !rec.filters.is_empty() || rec.marked_only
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

    /// A Card without a source table: the one host on which a Text pick is measured and written.
    fn text_pick_host(&self, st: &St) -> bool {
        let engine = self.engine();
        let object = st.borrow().object as usize;
        engine.object_facts[object].page_type == Some(ir::PageType::Card)
            && !engine.program.objects[object]
                .properties
                .iter()
                .any(|(k, _)| k.eq_ignore_ascii_case("SourceTable"))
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
                    // ShowAsTree opens on other rows (TestField_Lookup_TreeHeldChild_OpensOnFirstRow): only the
                    // properties a served list of the cells has.
                    c.triggers.is_empty()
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
                            ],
                        )
                }
                _ => false,
            });
        served.then_some(page_object)
    }
}
