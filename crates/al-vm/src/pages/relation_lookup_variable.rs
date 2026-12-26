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
//! BC opens the lookup list on two instances: the first runs only OnInit and OnOpenPage and is dropped, the second runs
//! them again and then shows the rows (TestField_Lookup_EditableList_OpensTwoInstances,
//! TestField_Lookup_ReadOnlyList_OpensTwoInstances, TestField_Lookup_FixedList_OpensTwoInstances).

use super::pinned_shape::{properties_within, props_in};
use super::relation_lookup::{simple_relation, tables_named};
use super::relation_lookup_close::RelationOrigin;
use super::*;

const REFUSED: &str = "TestField.Lookup on a control that is not bound to a table field";

fn refused(what: &str) -> Signal {
    Signal::unsupported(format!("{REFUSED}: {what} (not pinned)"))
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
        let current = self.control_value(st, idx)?;
        let blank = match &current {
            Value::Code(t) | Value::Text(t) => t.to_string().is_empty(),
            _ => return Err(refused("a variable that is not Code or Text")),
        };
        let Some((table, pos)) = Self::variable_lookup_target(&engine, &text) else {
            return Err(refused("the relation"));
        };
        let Some(page_object) = Self::variable_lookup_list(&engine, table, lit("lookuppageid")) else {
            return Err(refused("the lookup page"));
        };
        al_builtins::assumptions::assume(al_builtins::assumptions::Assumption::LookupVariableControl);
        self.open_first_lookup_instance(page_object)?;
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
    fn open_first_lookup_instance(&mut self, page_object: usize) -> Result<(), Signal> {
        let first = Self::relation_lookup_page(page_object);
        first.borrow_mut().relation_origin = Some(RelationOrigin::Variable);
        self.page_instance(&first)?;
        self.page_oninit(&first)?;
        if self.declares(&first, "onopenpage") {
            self.page_trigger(&first, "onopenpage", vec![])?;
        }
        Ok(())
    }

    /// A top-level Card, StandardDialog or Worksheet, not modal, not itself a lookup, opened with OpenEdit or OpenView
    /// or run by code, with no page extension, subscriber or unsaved row
    /// (TestField_Lookup_CardVariableOkSecondRow_WritesIt, TestField_Lookup_StandardDialog_WritesTheRow,
    /// TestField_Lookup_CardWithSourceTableView_WritesTheRow, TestField_Lookup_Worksheet_WritesTheRow,
    /// TestField_Lookup_PageRunByCode_WritesTheRow).
    fn variable_lookup_host(&self, st: &St) -> bool {
        let engine = self.engine();
        let object = st.borrow().object as usize;
        let page = page_of(&engine, st);
        let plain_state = {
            let s = st.borrow();
            s.host.is_none() && !s.modal && !s.lookup && !s.dirty && !s.draft && s.mode != PageMode::New
        };
        // A page that declares no PageType is a Card.
        let page_type = matches!(
            engine.object_facts[object].page_type,
            None | Some(ir::PageType::Card | ir::PageType::StandardDialog | ir::PageType::Worksheet)
        );
        plain_state
            && page_type
            && !self.is_request_page(st)
            && page.extensions.is_empty()
            && page.ext_triggers.is_empty()
            && !engine.events.any_subscriber_of(object)
    }

    /// A field control the page declares itself, outside a repeater, that sets nothing but the measured properties and has no
    /// trigger but OnValidate and OnAfterLookup.
    fn variable_lookup_control(page: &ir::Page, idx: usize) -> bool {
        let ctl = &page.controls[idx];
        let mut parent = ctl.parent;
        while let Some(p) = parent {
            if page.controls[p].kind == ir::ControlKind::Repeater {
                return false;
            }
            parent = page.controls[p].parent;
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
        Some((table, pos))
    }

    /// The list that opens: the control's `LookupPageId`, else the table's
    /// (TestField_Lookup_ControlLookupPageId_OpensThatList, TestField_Lookup_CardVariableOkSecondRow_WritesIt). A List
    /// over the related table with no extension or subscriber, no page property or trigger that no cell has, and no
    /// control with a trigger.
    fn variable_lookup_list(engine: &Engine, table: usize, on_control: Option<String>) -> Option<usize> {
        let object = &engine.program.objects[table];
        let name = on_control.or_else(|| {
            object
                .properties
                .iter()
                .find(|(k, _)| k.eq_ignore_ascii_case("LookupPageId"))
                .map(|(_, v)| v.clone())
        })?;
        let name = name.trim().trim_matches('"');
        let page_object = engine.program.objects.heads().iter().position(|o| {
            o.is_kind(al_ir::ObjKind::Page)
                && (o.name.eq_ignore_ascii_case(name) || o.id.is_some_and(|i| i.to_string() == name))
        })?;
        let page = engine.program.objects[page_object].page.as_ref()?;
        let source = engine.program.objects[page_object]
            .properties
            .iter()
            .find(|(k, _)| k.eq_ignore_ascii_case("SourceTable"))
            .map(|(_, v)| v.trim().trim_matches('"'))?;
        let over_table =
            object.name.eq_ignore_ascii_case(source) || object.id.is_some_and(|i| i.to_string() == source);
        let served = over_table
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
            // With InsertAllowed, ModifyAllowed or DeleteAllowed the first instance's OnOpenPage reads Editable() No in BC
            // (TestField_Lookup_FixedList_OpensTwoInstances) and Yes here.
            && (page.triggers.iter().all(|(n, _)| n != "onopenpage")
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
            && page
                .controls
                .iter()
                .all(|c| c.kind == ir::ControlKind::Action || c.triggers.is_empty());
        served.then_some(page_object)
    }
}
