//! Import of a field node into a field with a TableRelation, in the layouts corpus:"XP AAR Tests"/AAR_FieldAttribute_TableRelation_AfterAssign, corpus:"XP AAR Tests"/AAR_FieldElement_TableRelation_AfterAssign, corpus:"XP AAR Tests"/AAR_FieldAttribute_FieldValidateNo_AfterAssign, corpus:"XP AAR Tests"/AAR_FieldAttribute_ValidateTableRelationFalse_AfterAssign, corpus:"XP AAR Tests"/AAR_FieldAttribute_NotTemporary_AfterAssign, corpus:"XP AAR Tests"/AAR_FieldElement_NotTemporary_AfterAssign, corpus:"XP AAR Tests"/AAR_FieldAttribute_FieldValidateNo_NotTemporary_AfterAssign, corpus:"XP AAR Tests"/AAR_FieldAttribute_ValidateTableRelationFalse_NotTemporary_AfterAssign, corpus:"XP AAR Tests"/SeedAll, corpus:"XP AAR Tests"/DbRowsAll, corpus:"XP AAR Tests"/ImportCaseAll, corpus:"XP AAR Tests"/ProbeAll, corpus:"XP AAR Tests"/ProbePlain, corpus:"XP AAR Tests"/ProbeInt, corpus:"XP AAR Tests"/TryImportReporter, corpus:"XP AAR Tests"/ReporterCase, corpus:"XP AAR Tests"/AAR_NoOnValidate_Reporter_InstanceImport, corpus:"XP AAR Tests"/AAR_NoOnValidate_Temporary_AfterAssign, corpus:"XP AAR Tests"/AAR_NoOnValidate_Temporary_Plain, corpus:"XP AAR Tests"/AAR_NoOnValidate_NotTemporary_AfterAssign, corpus:"XP AAR Tests"/AAR_NoOnValidate_NotTemporary_Plain, corpus:"XP AAR Tests"/AAR_FieldAttribute_Temporary_Plain, corpus:"XP AAR Tests"/AAR_FieldAttribute_NotTemporary_Plain, corpus:"XP AAR Tests"/AAR_FieldElement_Temporary_Plain, corpus:"XP AAR Tests"/AAR_FieldElement_NotTemporary_Plain, corpus:"XP AAR Tests"/AAR_FieldAttribute_FieldValidateYes_AfterAssign, corpus:"XP AAR Tests"/AAR_FieldAttribute_FieldValidateYes_NotTemporary_AfterAssign, corpus:"XP AAR Tests"/AAR_FieldAttribute_FieldValidateYes_Plain, corpus:"XP AAR Tests"/AAR_FieldAttribute_FieldValidateYes_NotTemporary_Plain, corpus:"XP AAR Tests"/AAR_FieldElement_FieldValidateNo_AfterAssign, corpus:"XP AAR Tests"/AAR_FieldElement_FieldValidateNo_NotTemporary_AfterAssign, corpus:"XP AAR Tests"/AAR_FieldElement_FieldValidateNo_NotTemporary_Plain, corpus:"XP AAR Tests"/AAR_IntegerRelation_AfterAssign, corpus:"XP AAR Tests"/AAR_IntegerRelation_NotTemporary_AfterAssign, corpus:"XP AAR Tests"/AAR_IntegerRelation_NotTemporary_Plain, corpus:"XP AAR Tests"/AAR_Code10Relation_NotTemporary_AfterAssign
//! measures. With OnAfterAssignField the trigger runs first and the field is validated with the value it left. Without triggers,
//! a temporary table element validates nothing.
//!
//! The same order holds for every other field of a measured type (`xp_import_steps`): the value, OnAfterAssignField, the
//! validation of the value it left. Those shapes run through the assumption `xmlport-assign-trigger-then-validate`. What is
//! left keeps `xp_validate_field`.

use super::*;
use ir::XmlNodeKind as Node;

/// What follows OnAfterAssignField in a measured shape.
#[derive(Clone, Copy, PartialEq, Eq, Debug)]
pub(super) enum AfterAssign {
    /// The field is validated with the value the trigger left: the TableRelation check (where ValidateTableRelation is
    /// not false), then OnValidate.
    Validate,
    /// Nothing is validated.
    NoValidation,
}

/// The measured fields of table 77701 (corpus:table:"XP AAR Row"), each related to the primary key of a table
/// whose key is one field: Code[20] (corpus:table:"XP AAR Rel") or Integer (corpus:table:"XP AAR IntRel").
#[derive(Clone, Copy, PartialEq, Eq, Debug)]
enum MeasuredField {
    /// "Rel Code" (corpus:table:"XP AAR Row"): Code[20], TableRelation, OnValidate.
    Code20,
    /// "Rel Code NV" (corpus:table:"XP AAR Row"): Code[20], TableRelation with ValidateTableRelation = false, OnValidate.
    Code20Unchecked,
    /// "Rel Code NoTrig" (:88-92): Code[20], TableRelation, no OnValidate (the reporter's field).
    Code20NoOnValidate,
    /// "Rel Int" (:93-101): Integer, TableRelation to an Integer key, OnValidate.
    Integer,
    /// "Rel Code10" (:102-110): Code[10], TableRelation to a Code[20] key, OnValidate.
    Code10,
}

/// What an Xml import does with a field node after its value is assigned (`xp_import_steps`).
#[derive(Clone, Copy, PartialEq, Eq, Debug)]
pub(super) struct ImportSteps {
    /// OnAfterAssignField runs.
    trigger: bool,
    /// The field is validated with the value it holds then.
    validate: bool,
}

impl Session {
    /// The steps after the assignment of field node `node` where the assumption `xmlport-assign-trigger-then-validate`
    /// decides them; `None` where main's order gives the same (a node without a visible validation, or with one and no
    /// trigger on a stored table element) and for every shape the probe does not measure.
    ///
    /// The rule: a blank attribute runs neither step. Else OnAfterAssignField runs, then the field is validated, unless the
    /// table element is temporary or the node is not validated (`node_validated`).
    pub(super) fn xp_import_steps(
        &mut self,
        inst: &Inst,
        schema: &Schema,
        node: usize,
        rec: &Rec,
        pos: usize,
        blank: bool,
    ) -> Result<Option<ImportSteps>, Signal> {
        let n = schema.node(node);
        // What a field gets after OnAfterInitRecord or a text element's trigger asked for Skip or Break is not measured.
        if asked_before(inst) {
            return Ok(None);
        }
        if schema.xp().format != ir::XmlFormat::Xml || !matches!(n.kind, Node::Field | Node::FieldAttr) {
            return Ok(None);
        }
        // Measured for a field node right below its table element, not inside a text element or another field element.
        // With nodes below the field element, and with AutoUpdate, it is not: how an existing row takes what OnValidate sets in
        // a field the document does not carry, which cannot be told before the row's key is read.
        let row = n.table_node.expect("field nodes have a table node");
        if n.parent != Some(row) || !schema.children(node).is_empty() || schema.node(row).auto_update {
            return Ok(None);
        }
        let Some(stored) = stored(schema, node, rec) else {
            return Ok(None);
        };
        let t = self.table(rec)?;
        let engine = self.engine.clone();
        let Some(field) = engine.program.objects[t.object as usize]
            .table
            .as_ref()
            .and_then(|s| s.fields.get(pos))
        else {
            return Ok(None);
        };
        // A table extension's validate trigger, a TableRelation with a `Field = filter(x)` condition and the other field types
        // are not measured. A TableRelation a table extension sets without one is checked like the table's own
        // (corpus:"LT P194 Rel Src Test"/P194_ModifyRelation_Validate).
        if !field.ext_before_validate.is_empty()
            || !field.ext_after_validate.is_empty()
            || !field.relation_runtime.is_empty()
            || !measured_type(&field.ty)
        {
            return Ok(None);
        }
        let visible = field.on_validate.is_some()
            || (field.relation && engine.field_facts[t.object as usize][pos].validate_relation)
            || self.listened(&t, "onbeforevalidateevent", Some(&field.name))?
            || self.listened(&t, "onaftervalidateevent", Some(&field.name))?;
        let trigger = n.trigger("onafterassignfield").is_some();
        let validated = visible && node_validated(schema, node);
        if blank && n.kind == Node::FieldAttr {
            // Without the trigger, a blank attribute into a field with a TableRelation or an Enum or Option field is pinned
            // (`xp_validate_field`).
            let pinned = field.relation || matches!(field.ty, RtType::Enum(_) | RtType::Option(_));
            // Into a field without validation the trigger is measured for Text only
            // (corpus-pr2909:"XP AAV Types Tests"/XmlPort_AfterAssignValidated_ATypes_FPln_Blank).
            let skips_trigger = trigger && (visible || matches!(field.ty, RtType::Text(_)));
            return Ok((skips_trigger || (validated && !pinned)).then_some(ImportSteps {
                trigger: false,
                validate: false,
            }));
        }
        let differs = validated && (trigger || !stored);
        Ok(differs.then_some(ImportSteps {
            trigger,
            validate: stored,
        }))
    }

    /// Runs `steps` on the value already in the field. Skip, Break and BreakUnbound in the trigger do not stop the validation
    /// (what Break does to the rest of the row: `refuse_after_break`), Quit ends the import before it (`xp_site`).
    pub(super) fn xp_run_import_steps(
        &mut self,
        inst: &Inst,
        schema: &Schema,
        node: usize,
        rec: &Rec,
        pos: usize,
        steps: ImportSteps,
    ) -> Result<(usize, Option<Flow>), Signal> {
        assume_order();
        let mut flow = None;
        if steps.trigger {
            flow = self.xp_site(inst, schema, node, "onafterassignfield")?;
            if flow == Some(Flow::Break) {
                inst.borrow_mut().xp_text.push((BROKEN, node.to_string()));
            }
        }
        if steps.validate {
            let value = rec.borrow().fields[pos].clone();
            self.platform_validate(crate::records::ValidateSite::XmlPortField, rec, pos, value)?;
        }
        Ok((pos, flow))
    }

    /// The measured shape of `node` with OnAfterAssignField, or `None` for every other shape. Each fact is required by
    /// equality: the layout al-sema `xmlports/measured_shapes.rs` `after_assign_layout` marks, a field of `MeasuredField`,
    /// the table element's temporary state matching the record's, and the combinations in `measured_after_assign`.
    pub(super) fn xp_after_assign_shape(
        &mut self,
        schema: &Schema,
        node: usize,
        rec: &Rec,
        pos: usize,
    ) -> Result<Option<AfterAssign>, Signal> {
        let n = schema.node(node);
        if !n.after_assign_layout {
            return Ok(None);
        }
        let Some(stored) = stored(schema, node, rec) else {
            return Ok(None);
        };
        let Some(field) = self.xp_measured_field(rec, pos)? else {
            return Ok(None);
        };
        Ok(measured_after_assign(stored, n.kind, n.field_validate, field))
    }

    /// A field node without triggers in a measured layout on a temporary table element, where nothing is validated: the
    /// layout al-sema `plain_import_layout` marks, a temporary table element and record, the table's Integer key field on the
    /// first node (`xp_first_node_is_integer_key`), and a combination in `measured_plain_temporary`.
    pub(super) fn xp_plain_temporary_shape(
        &mut self,
        schema: &Schema,
        node: usize,
        rec: &Rec,
        pos: usize,
    ) -> Result<bool, Signal> {
        let n = schema.node(node);
        if !n.plain_import_layout || stored(schema, node, rec) != Some(false) {
            return Ok(false);
        }
        if !self.xp_first_node_is_integer_key(schema, node, rec)? {
            return Ok(false);
        }
        let Some(field) = self.xp_measured_field(rec, pos)? else {
            return Ok(false);
        };
        Ok(measured_plain_temporary(n.kind, n.field_validate, field))
    }

    /// The first node of the table element of `node` has the field that `Id` is in the four measured ports
    /// (corpus:xmlport:"XP AAR NT Attr Plain", corpus:xmlport:"XP AAR Attr Plain", corpus:xmlport:"XP AAR Elem Plain", corpus:xmlport:"XP AAR Attr FVYes Plain"): the one field of the table's primary key (corpus:table:"XP AAR Row"), an Integer
    /// without TableRelation and without OnValidate (corpus:table:"XP AAR Row"), with no table extension validate trigger and no subscriber to
    /// its validate events.
    fn xp_first_node_is_integer_key(&mut self, schema: &Schema, node: usize, rec: &Rec) -> Result<bool, Signal> {
        let Some(table_node) = schema.node(node).table_node else {
            return Ok(false);
        };
        let first = schema.children(table_node).into_iter().next().map(|c| schema.node(c));
        let Some(pos) = first.filter(|c| c.table_node == Some(table_node)).and_then(|c| c.field) else {
            return Ok(false);
        };
        let t = self.table(rec)?;
        let engine = self.engine.clone();
        let Some(table) = engine.program.objects[t.object as usize].table.as_ref() else {
            return Ok(false);
        };
        let Some(field) = table.fields.get(pos) else {
            return Ok(false);
        };
        let plain_integer_key = matches!(table.keys.first().map(|k| &k[..]), Some([k]) if *k == pos)
            && field.ty == RtType::Integer
            && !field.relation
            && field.relation_arms.is_empty()
            && field.relation_runtime.is_empty()
            && field.on_validate.is_none()
            && field.ext_before_validate.is_empty()
            && field.ext_after_validate.is_empty();
        Ok(plain_integer_key
            && !self.listened(&t, "onbeforevalidateevent", Some(&field.name))?
            && !self.listened(&t, "onaftervalidateevent", Some(&field.name))?)
    }

    /// The field at `pos`, when it is one of `MeasuredField`: one TableRelation arm to the primary key of a table without
    /// conditions, where() or a named field, that key one field of the type the measured related table has, no table
    /// extension validate trigger and no subscriber to the validate events.
    fn xp_measured_field(&mut self, rec: &Rec, pos: usize) -> Result<Option<MeasuredField>, Signal> {
        let t = self.table(rec)?;
        let engine = self.engine.clone();
        let objects = &engine.program.objects;
        let Some(field) = objects[t.object as usize]
            .table
            .as_ref()
            .and_then(|s| s.fields.get(pos))
        else {
            return Ok(None);
        };
        let [arm] = &field.relation_arms[..] else {
            return Ok(None);
        };
        let plain_arm = arm.conditions.is_empty()
            && arm.field.is_none()
            && arm.wheres.as_ref().is_some_and(|w| w.is_empty())
            && arm.assumes.is_empty();
        let key_ty = arm.table.and_then(|o| objects[o].table.as_ref()).and_then(|related| {
            match related.keys.first().map(|k| &k[..]) {
                Some([k]) => related.fields.get(*k).map(|f| f.ty.clone()),
                _ => None,
            }
        });
        if !(field.relation
            && plain_arm
            && field.relation_runtime.is_empty()
            && field.ext_before_validate.is_empty()
            && field.ext_after_validate.is_empty())
        {
            return Ok(None);
        }
        let checked = engine.field_facts[t.object as usize][pos].validate_relation;
        let on_validate = field.on_validate.is_some();
        let code20 = Some(RtType::Code(Some(20)));
        let shape = match (&field.ty, key_ty, checked, on_validate) {
            (RtType::Code(Some(20)), k, true, true) if k == code20 => MeasuredField::Code20,
            (RtType::Code(Some(20)), k, false, true) if k == code20 => MeasuredField::Code20Unchecked,
            (RtType::Code(Some(20)), k, true, false) if k == code20 => MeasuredField::Code20NoOnValidate,
            (RtType::Code(Some(10)), k, true, true) if k == code20 => MeasuredField::Code10,
            (RtType::Integer, Some(RtType::Integer), true, true) => MeasuredField::Integer,
            _ => return Ok(None),
        };
        if self.listened(&t, "onbeforevalidateevent", Some(&field.name))?
            || self.listened(&t, "onaftervalidateevent", Some(&field.name))?
        {
            return Ok(None);
        }
        Ok(Some(shape))
    }

    /// OnAfterAssignField, then what `shape` says, for the value already in the field. A blank field attribute runs neither
    /// (corpus:"XP AAR Tests"/AAR_FieldAttribute_TableRelation_AfterAssign, corpus:"XP AAR Tests"/AAR_FieldAttribute_NotTemporary_AfterAssign, corpus:"XP AAR Tests"/AAR_IntegerRelation_AfterAssign `blank`), a blank field element runs both (corpus:"XP AAR Tests"/AAR_FieldElement_TableRelation_AfterAssign, corpus:"XP AAR Tests"/AAR_FieldElement_NotTemporary_AfterAssign, corpus:"XP AAR Tests"/AAR_FieldElement_FieldValidateNo_AfterAssign).
    #[allow(clippy::too_many_arguments)]
    pub(super) fn xp_after_assign_then_validate(
        &mut self,
        inst: &Inst,
        schema: &Schema,
        node: usize,
        rec: &Rec,
        pos: usize,
        shape: AfterAssign,
        blank: bool,
    ) -> Result<(usize, Option<Flow>), Signal> {
        if schema.node(node).kind == ir::XmlNodeKind::FieldAttr && blank {
            return Ok((pos, None));
        }
        let flow = self.xp_site(inst, schema, node, "onafterassignfield")?;
        if shape == AfterAssign::Validate {
            if flow.is_some() {
                assume_order();
            }
            let value = rec.borrow().fields[pos].clone();
            self.platform_validate(crate::records::ValidateSite::XmlPortField, rec, pos, value)?;
        }
        Ok((pos, flow))
    }

    /// Every case of corpus:"XP AAR Tests" imports one row (corpus:"XP AAR Tests"/ImportCase, corpus:"XP AAR Tests"/ImportCaseAll), so
    /// a later row of a table element with a field node in a measured shape runs through the assumption. Except where the
    /// result is main's for any row: a field attribute with FieldValidate = No whose value in `elem` is not blank (the trigger,
    /// then no validation; corpus:"XP AAR Tests"/AAR_FieldAttribute_FieldValidateNo_AfterAssign, corpus:"XP AAR Tests"/AAR_FieldAttribute_FieldValidateNo_NotTemporary_AfterAssign), and a field element with FieldValidate = No (the trigger, also on a blank element, then no validation;
    /// corpus:"XP AAR Tests"/AAR_FieldElement_FieldValidateNo_AfterAssign, corpus:"XP AAR Tests"/AAR_FieldElement_FieldValidateNo_NotTemporary_AfterAssign).
    pub(super) fn xp_after_assign_second_row(
        &mut self,
        inst: &Inst,
        schema: &Schema,
        table: usize,
        elem: &Elem,
    ) -> Result<(), Signal> {
        let rec = self.xp_record(inst, schema.node(table))?;
        for child in schema.children(table) {
            let c = schema.node(child);
            let Some(pos) = c.field else {
                continue;
            };
            if c.table_node != Some(table) {
                continue;
            }
            if self.xp_plain_temporary_shape(schema, child, &rec, pos)? {
                assume_order();
                return Ok(());
            }
            if self.xp_after_assign_shape(schema, child, &rec, pos)?.is_none() {
                continue;
            }
            let mains_answer = c.field_validate == Some(false)
                && match c.kind {
                    ir::XmlNodeKind::Field => true,
                    _ => elem
                        .attrs
                        .iter()
                        .any(|(name, value)| *name == c.xml_name && !value.trim().is_empty()),
                };
            if !mains_answer {
                assume_order();
                return Ok(());
            }
        }
        Ok(())
    }
}

/// The mark in `Instance::xp_text` of a row in which a trigger other than a measured field node's asked for Skip, Break or
/// BreakUnbound, or in which a field node inside another element got its value (`asked_before`). A later trigger or save takes
/// the request itself, so it is kept apart.
const ASKED: u8 = 20;

/// The mark in `Instance::xp_text` of a row with a Break in a field trigger that `xp_run_import_steps` ran, and the field node.
const BROKEN: u8 = 21;

/// The `BROKEN` mark is a row's own. A row that starts sets the mark of the row around it aside, and dropping this puts it
/// back and forgets the mark of the row that ends, on every way out of the row.
#[must_use]
pub(super) struct RowBreak<'a> {
    inst: &'a Inst,
    around: Vec<(u8, String)>,
}

impl Drop for RowBreak<'_> {
    fn drop(&mut self) {
        let marks = &mut self.inst.borrow_mut().xp_text;
        marks.retain(|(k, _)| *k != BROKEN);
        marks.append(&mut self.around);
    }
}

/// Starts a row, which lasts as long as the result: a row inside no other table element forgets what was asked in the rows
/// before it.
pub(super) fn row_starts<'a>(inst: &'a Inst, schema: &Schema, node: usize) -> RowBreak<'a> {
    let above = |c: usize| schema.node(c).parent;
    let inner = std::iter::successors(above(node), |&p| above(p)).any(|p| schema.node(p).kind == Node::Table);
    let marks = &mut inst.borrow_mut().xp_text;
    if !inner {
        marks.retain(|(k, _)| *k != ASKED);
    }
    let (around, rest) = std::mem::take(marks).into_iter().partition(|(k, _)| *k == BROKEN);
    *marks = rest;
    RowBreak { inst, around }
}

/// After trigger `name` ran: marks the row when a trigger other than a field node's asked for something, before the save of the
/// row uses the request up.
pub(super) fn note_trigger(inst: &Inst, name: &str) {
    if name != "onafterassignfield" && Session::xp_flow(inst).is_some() {
        mark_asked(inst);
    }
}

/// Before field node `node` gets its value: marks the row when a request is still open, or when the node stands inside a text
/// element or another field element, whose requests are not measured.
pub(super) fn note_request(inst: &Inst, schema: &Schema, node: usize) {
    let n = schema.node(node);
    if Session::xp_flow(inst).is_some() || n.parent != n.table_node {
        mark_asked(inst);
    }
}

fn mark_asked(inst: &Inst) {
    if !asked_before(inst) {
        inst.borrow_mut().xp_text.push((ASKED, String::new()));
    }
}

fn asked_before(inst: &Inst) -> bool {
    inst.borrow().xp_text.iter().any(|(k, _)| *k == ASKED)
}

/// Field node `node` of the row of `row`, if its own OnAfterAssignField asked for the Break in `flow` in a measured place: right
/// below a table element without AutoUpdate, no nodes below it, and nothing asked earlier in the row.
pub(super) fn own_break(inst: &Inst, schema: &Schema, row: usize, node: usize, flow: Option<Flow>) -> Option<usize> {
    let measured = schema.node(row).kind == Node::Table
        && !schema.node(row).auto_update
        && schema.node(node).parent == Some(row)
        && schema.children(node).is_empty()
        && !asked_before(inst);
    (measured && flow == Some(Flow::Break)).then_some(node)
}

/// The next node of a row after `broken`, a field node of it whose OnAfterAssignField asked for Break. Business Central leaves
/// out the rest of the row's fields and the table elements below it (a Break in an attribute: the rest of the attributes) and
/// saves the row (corpus-pr2909:"XP AAV Row Tests"/XmlPort_AfterAssignValidated_ENo_TwoRows_TextBreak); the import does not do that
/// yet, so it refuses there (al-runner issue 10969). A Break in the last node changes nothing.
/// A text element or text attribute as `next` is not measured: it refuses anywhere in the row after such a Break in a field that
/// `xp_run_import_steps` served (`BROKEN`), and keeps main's answer after a field without a visible validation, where main runs it.
pub(super) fn refuse_after_break(
    inst: &Inst,
    schema: &Schema,
    broken: Option<usize>,
    next: usize,
) -> Result<(), Signal> {
    let node = match schema.node(next).kind {
        Node::Field | Node::FieldAttr | Node::Table => broken,
        _ => inst
            .borrow()
            .xp_text
            .iter()
            .find(|(k, _)| *k == BROKEN)
            .and_then(|(_, n)| n.parse().ok()),
    };
    let Some(node) = node else {
        return Ok(());
    };
    unsupported(format!(
        "XmlPort import of a row whose OnAfterAssignField of {} asked for Break before its last node (the rest of the row is left out)",
        schema.node(node).name
    ))
}

/// Marks a result that rests on the assumed order of OnAfterAssignField and the validation.
fn assume_order() {
    al_builtins::assumptions::assume(al_builtins::assumptions::Assumption::XmlportAssignTriggerThenValidate);
}

/// The value of a Time element without text where FormatEvaluate = Xml, `raw` its text as written: 00:00:00 for the empty
/// element, not 0T (corpus-pr2909:"XP AAV Types Tests"/XmlPort_AfterAssignValidated_ETypesPlain_FTim_Blank), and the error of the
/// schema check for one space (corpus-pr2909:"XP AAV Types Tests"/XmlPort_AfterAssignValidated_ETypesPlain_FTim_BlankSpace). `None`
/// for any other text, and for what is not measured: other white space, PreserveWhiteSpace, a text format, an element that
/// is not right below its table element or has nodes below it.
pub(super) fn blank_time_element(
    schema: &Schema,
    node: usize,
    raw: &str,
    ty: &RtType,
) -> Option<Result<Value, Signal>> {
    let n = schema.node(node);
    let measured = schema.xp().format == ir::XmlFormat::Xml
        && n.kind == Node::Field
        && n.parent == n.table_node
        && schema.children(node).is_empty()
        && !schema.xp().preserve_whitespace;
    if !measured || *ty != RtType::Time {
        return None;
    }
    let value = match raw {
        "" => Ok(al_builtins::iso::parse_time("00:00:00").map(Value::Time)?),
        " " => Err(schema_error(format!(
            "The '{}' element is invalid - The value ' ' is invalid according to its datatype \
             'http://www.w3.org/2001/XMLSchema:time' - The string ' ' is not a valid Time value.",
            n.xml_name
        ))),
        _ => return None,
    };
    al_builtins::assumptions::assume(al_builtins::assumptions::Assumption::XmlportBlankTimeElement);
    Some(value)
}

/// Whether the properties of field node `node` have an Xml import validate it: FieldValidate, or without it
/// DefaultFieldsValidation.
pub(super) fn node_validated(schema: &Schema, node: usize) -> bool {
    schema
        .node(node)
        .field_validate
        .unwrap_or(!schema.xp().no_default_fields_validation)
}

/// The field types the probe imports into.
fn measured_type(ty: &RtType) -> bool {
    matches!(
        ty,
        RtType::Text(_)
            | RtType::Code(_)
            | RtType::Integer
            | RtType::BigInteger
            | RtType::Decimal
            | RtType::Boolean
            | RtType::Date
            | RtType::Time
            | RtType::DateTime
            | RtType::Duration
            | RtType::DateFormula
            | RtType::Guid
            | RtType::Option(_)
            | RtType::Enum(_)
    )
}

/// Whether the table element of field node `node` stores its rows: `Some(true)` for a table element without UseTemporary
/// and a record that is not temporary, `Some(false)` for UseTemporary and a temporary record, `None` otherwise.
fn stored(schema: &Schema, node: usize, rec: &Rec) -> Option<bool> {
    let table_node = schema.node(schema.node(node).table_node?);
    match (table_node.use_temporary, rec.borrow().temporary) {
        (true, true) => Some(false),
        (false, false) => Some(true),
        _ => None,
    }
}

/// The measured combinations with OnAfterAssignField: (stored, node kind, FieldValidate, field).
fn measured_after_assign(
    stored: bool,
    kind: ir::XmlNodeKind,
    field_validate: Option<bool>,
    field: MeasuredField,
) -> Option<AfterAssign> {
    use AfterAssign::{NoValidation as None_, Validate};
    use MeasuredField::*;
    use ir::XmlNodeKind::{Field as Elem, FieldAttr as Attr};
    Some(match (stored, kind, field_validate, field) {
        // A temporary table element (UseTemporary): nothing is validated (:1437 attribute, :1450 element, :1463 FieldValidate =
        // No, :1476 ValidateTableRelation = false, :1642 and :1654 no OnValidate, :1740 FieldValidate = Yes, :1786 element
        // with FieldValidate = No, :1822 Integer).
        (false, Attr, None, Code20 | Code20Unchecked | Code20NoOnValidate | Integer)
        | (false, Attr, Some(_), Code20)
        | (false, Elem, None | Some(false), Code20) => None_,
        // A stored table element: the TableRelation check and OnValidate after the trigger (:1489 attribute, :1501 element,
        // :1677 no OnValidate, :1753 FieldValidate = Yes, :1836 Integer, :1861 Code[10]); OnValidate without the check
        // (:1527 ValidateTableRelation = false); nothing with FieldValidate = No (:1514 attribute, :1799 element).
        (true, Attr, None, Code20 | Code20Unchecked | Code20NoOnValidate | Integer | Code10)
        | (true, Attr, Some(true), Code20)
        | (true, Elem, None, Code20) => Validate,
        (true, Attr | Elem, Some(false), Code20) => None_,
        _ => return None,
    })
}

/// The measured combinations without triggers on a temporary table element, where nothing is validated: (node kind,
/// FieldValidate, field). corpus:"XP AAR Tests"/AAR_FieldAttribute_Temporary_Plain attribute, corpus:"XP AAR Tests"/AAR_FieldElement_Temporary_Plain element, corpus:"XP AAR Tests"/AAR_FieldAttribute_FieldValidateYes_Plain attribute with FieldValidate =
/// Yes, corpus:"XP AAR Tests"/AAR_NoOnValidate_Temporary_Plain attribute into the field without OnValidate.
fn measured_plain_temporary(kind: ir::XmlNodeKind, field_validate: Option<bool>, field: MeasuredField) -> bool {
    use MeasuredField::*;
    use ir::XmlNodeKind::{Field as Elem, FieldAttr as Attr};
    matches!(
        (kind, field_validate, field),
        (Attr, None | Some(true), Code20) | (Elem, None, Code20) | (Attr, None, Code20NoOnValidate)
    )
}
