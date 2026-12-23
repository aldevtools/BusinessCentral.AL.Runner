//! The second save of a row whose first save a trigger skipped: what the row's saves and triggers asked for
//! (`FieldFlow`, `Saved`, `Row`, `FirstSave`) and the measured shapes in which that row is not stored again.
//!
//! Corpus PR 1550 (merged after the pinned corpus), XpAutoUpdateAssign.al:1062-1076 Suite_SameAppSameHash_Skips: a suite
//! the same app imported before with the same hash. The key attribute's OnAfterAssignField asks Skip, OnBeforeInsertRecord
//! asks Skip, and the Language, Line and Evaluator rows below are skipped by their OnAfterInitRecord. Trace
//! `code:A////No/0;bi:A/db///Yes/0;` then the next suite: no `bm:A`, `am:A`; rows `SA/da/app1/h1/No/7;...NA/10000/5;` (the
//! suite and its line as stored before, no Language, Line or Evaluator row of the second import). Assumption
//! `xmlport-stored-again-assign-triggers` until the corpus is bumped past it.
//!
//! A child row skipped by its OnAfterInitRecord runs no further trigger of its own or of any element below it, and
//! nothing of it or below it is stored (corpus PR 1765, XpAutoUpdateAssign.al:2068 SkipChild_TriggersLog `li:A;ni:A;ni:A;`:
//! no Language text attribute trigger, no Line field attribute trigger or OnBefore/OnAfterInsertRecord, nothing of the
//! Evaluator below the Line; the same with a suite Evaluator with a SourceTableView const :2087, a stored Language key
//! :2114, UseTemporary :2144, AutoReplace :2176 and :2204, AutoUpdate :2234 and :2262, and a Break, Quit or BreakUnbound
//! in the text attribute trigger, which never runs, :2292, :2344, :2396). Same assumption, until the corpus is bumped past
//! PR 1765.

use super::import_record::stored_again_assigned;
use super::*;

/// What the triggers of a row's field attributes and field elements asked for with Skip, Break or BreakUnbound, which the
/// import does not act on there.
#[derive(Clone, Copy, PartialEq, Eq, Debug, Default)]
pub(super) enum FieldFlow {
    #[default]
    None,
    /// One Skip, asked by the OnAfterAssignField of a field attribute of the row that binds a primary key field.
    KeyAttrSkip,
    /// Any other request, or more than one.
    Other,
}

impl FieldFlow {
    /// The requests of this trigger and then of `next`.
    pub(super) fn then(self, next: FieldFlow) -> FieldFlow {
        match (self, next) {
            (FieldFlow::None, n) => n,
            (s, FieldFlow::None) => s,
            _ => FieldFlow::Other,
        }
    }

    /// A request of a field element's trigger: not measured on this path.
    pub(super) fn of_element(flow: Option<Flow>) -> FieldFlow {
        match flow {
            None => FieldFlow::None,
            Some(_) => FieldFlow::Other,
        }
    }
}

/// What one save of `xp_save_record` did.
#[derive(Clone, Copy, PartialEq)]
pub(super) enum Saved {
    /// The row was inserted or modified.
    Stored,
    /// The site of OnBeforeInsertRecord answered Skip, so nothing was stored. `pending`: the request that stood before that
    /// trigger ran (`None` when OnBeforeInsertRecord asked itself, `Some(Skip)` when OnAfterInitRecord asked it).
    InsertSkipped { pending: Option<Flow> },
    /// The second save of a row whose first save was skipped, in a measured shape: nothing stored again
    /// (`xp_skipped_not_stored_again`).
    SkippedAgain,
    /// Nothing was stored otherwise (BreakUnbound, Break, Skip of OnBeforeModifyRecord, AutoSave = false).
    NotStored,
}

/// What `xp_import_record` did with one element of a table element.
#[derive(Clone, Copy, PartialEq)]
pub(super) enum Row {
    /// Its OnAfterInitRecord asked Skip below a row skipped in the measured shape, in a measured child shape
    /// (`skips_whole_row`): nothing of it was read or stored (module header).
    InitSkipped,
    /// Its OnAfterInitRecord asked Break and the import stopped before the row (`xp_stop_import`): the one stop the Break scan of
    /// the rest of the document is measured for (`prefixed_import::break_measured`).
    InitBroke,
    /// Anything else.
    Other,
}

/// How the first save of a row stored before its linked child rows ended, read by its second save (`Save::Again`).
#[derive(Clone, Copy, PartialEq, Eq)]
pub(super) enum FirstSave {
    /// It stored the row, and no trigger of a field attribute or field element of the row asked for Skip, Break or BreakUnbound.
    Stored,
    /// The key attribute's OnAfterAssignField asked Skip (`FieldFlow::KeyAttrSkip`), OnBeforeInsertRecord then asked Skip
    /// itself (the suite `A` of the pin), and every linked row below was `Row::InitSkipped`.
    Skipped,
    /// Anything else.
    Other,
}

/// Whether the first save of a row was skipped as the pin's suite (module header), before the rows below it are read: `saved`
/// is the first save, `field_flow` the requests of the row's field triggers, `init_skip` whether its OnAfterInitRecord asked
/// Skip. The rows below a row skipped this way, in its measured shape (`Session::xp_skip_measured`), are read with
/// `RowAt::under_skipped`.
pub(super) fn key_attr_skipped(saved: Saved, field_flow: FieldFlow, init_skip: bool) -> bool {
    matches!(
        (saved, field_flow, init_skip),
        (Saved::InsertSkipped { pending: None }, FieldFlow::KeyAttrSkip, false)
    )
}

impl FirstSave {
    /// The first save as `key_attr_skipped` reads it; `below_skipped`: every linked row below it was `Row::InitSkipped`.
    pub(super) fn of(saved: Saved, field_flow: FieldFlow, init_skip: bool, below_skipped: bool) -> FirstSave {
        match (saved, field_flow) {
            (Saved::Stored, FieldFlow::None) => FirstSave::Stored,
            _ if below_skipped && key_attr_skipped(saved, field_flow, init_skip) => FirstSave::Skipped,
            _ => FirstSave::Other,
        }
    }
}

/// The triggers of a skipped child row and of the elements below it whose not running the probe measured (module header):
/// OnAfterInitRecord runs, the others do not.
const MEASURED_CHILD_TRIGGERS: [&str; 6] = [
    "onafterinitrecord",
    "onafterassignfield",
    "onafterassignvariable",
    "onbeforeinsertrecord",
    "onafterinsertrecord",
    "onbeforemodifyrecord",
];

/// Whether child row `node`, whose OnAfterInitRecord asked Skip below a row skipped in the measured shape, is skipped whole
/// in a measured shape (module header): a table element right below that row that names it in LinkTable with LinkFields,
/// AutoSave with or without AutoUpdate, AutoReplace or UseTemporary, without a SourceTableView or with the measured const
/// one (`view_const`), whose triggers and whose descendants' triggers are measured ones (`MEASURED_CHILD_TRIGGERS`), and
/// whose descendants are field attributes, text attributes and table elements. Every other row keeps main's path.
pub(super) fn skips_whole_row(schema: &Schema, node: usize, view_const: bool) -> bool {
    let n = schema.node(node);
    nested_table(schema, node)
        && n.link_node == n.parent
        && !n.link_fields.is_empty()
        && n.auto_save
        && (n.source_view.is_none() || view_const)
        && measured_below(schema, node)
}

/// Whether the flow a text attribute's OnAfterAssignVariable asked for in row `node` (element `elem`) is acted on there in a measured
/// shape (`Session::xp_act_on_attr_flow`; FreshChild_LangTagQuit, _LangTagBreak, _LangTagBreakUnbound, XpAutoUpdateAssign.al:2386, :2334,
/// :2438, xmlport "LT XAU ChildLog"): a table element that names its parent row in LinkTable with LinkFields, the parent being the
/// shape the assumption names (`parent_measured`: right below the root text element, plain AutoSave, a real table, stored before its
/// linked child rows or skipped in its measured shape), AutoSave without AutoUpdate, AutoReplace or UseTemporary, no SourceTableView, whose own nodes and those below it are
/// field attributes, text attributes and table elements with measured triggers, and whose element carries that one attribute, no
/// other attribute and no element. Every other row keeps main's path.
pub(super) fn attr_flow_measured(schema: &Schema, node: usize, elem: &Elem, parent_measured: bool) -> bool {
    let n = schema.node(node);
    nested_table(schema, node)
        && n.link_node == n.parent
        && !n.link_fields.is_empty()
        && plain_autosave(n)
        && n.source_view.is_none()
        && parent_measured
        && measured_below(schema, node)
        && elem.attrs.len() == 1
        && elem.elements().next().is_none()
}

/// Whether row `node`, whose linked child rows are read next, is in the shape `xmlport-stored-again-assign-triggers` names for them
/// (`RowAt::parent_measured`): skipped in its measured shape (`skipped`), or stored before them (`stored_first`) with plain
/// AutoSave on a real table (`temporary`: the record's table is temporary) right below the root (`stored_again_assigned`).
pub(super) fn linked_rows_measured(
    schema: &Schema,
    node: usize,
    skipped: bool,
    stored_first: bool,
    temporary: bool,
) -> bool {
    skipped || (stored_first && stored_again_assigned(schema, node, true, temporary))
}

/// Whether `node` and every node below it are field attributes, text attributes or table elements with measured triggers
/// (`skips_whole_row`).
fn measured_below(schema: &Schema, node: usize) -> bool {
    let n = schema.node(node);
    matches!(
        n.kind,
        ir::XmlNodeKind::Table | ir::XmlNodeKind::FieldAttr | ir::XmlNodeKind::TextAttr
    ) && n
        .triggers
        .iter()
        .all(|(t, _)| MEASURED_CHILD_TRIGGERS.contains(&t.as_str()))
        && schema.children(node).iter().all(|&c| measured_below(schema, c))
}

impl Session {
    /// What the OnAfterAssignField of field attribute `attr` of row `row` asked for (`flow`); `pos` is its field.
    pub(super) fn xp_attr_flow(
        &mut self,
        inst: &Inst,
        schema: &Schema,
        row: usize,
        attr: usize,
        pos: usize,
        flow: Option<Flow>,
    ) -> Result<FieldFlow, Signal> {
        match flow {
            None => Ok(FieldFlow::None),
            Some(Flow::Skip) if schema.node(attr).table_node == Some(row) => {
                let rec = self.xp_record(inst, schema.node(row))?;
                let t = self.table(&rec)?;
                Ok(if t.keys[0].contains(&pos) {
                    FieldFlow::KeyAttrSkip
                } else {
                    FieldFlow::Other
                })
            }
            Some(_) => Ok(FieldFlow::Other),
        }
    }

    /// Whether row `node`, whose first save was skipped as the pin's suite (`key_attr_skipped`), stands in its measured shape
    /// (module header). Read before its linked child rows (which are skipped whole only below such a row, `skips_whole_row`)
    /// and at its second save (`xp_skipped_not_stored_again`): a table element right below the root text element with
    /// AutoSave and without AutoUpdate, AutoReplace or UseTemporary, a real table (`stored_again_assigned`), a trigger of a
    /// child that assigns fields (`assign_trigger`), its key stored. Every other shape keeps the path of main.
    pub(super) fn xp_skip_measured(&mut self, inst: &Inst, schema: &Schema, node: usize) -> Result<bool, Signal> {
        let rec = self.xp_record(inst, schema.node(node))?;
        let temporary = rec.borrow().temporary;
        if !(stored_again_assigned(schema, node, true, temporary)
            && schema.children(node).iter().any(|&c| assign_trigger(schema.node(c))))
        {
            return Ok(false);
        }
        Ok(self.xp_stored_row(&rec)?.is_some())
    }

    /// Whether the second save of row `node`, whose first save was skipped as the pin's suite, is the measured shape in which
    /// the row is not stored again: no OnBeforeModifyRecord, no OnAfterModifyRecord, no write (`xp_skip_measured`).
    pub(super) fn xp_skipped_not_stored_again(
        &mut self,
        inst: &Inst,
        schema: &Schema,
        node: usize,
    ) -> Result<bool, Signal> {
        let measured = self.xp_skip_measured(inst, schema, node)?;
        if measured {
            al_builtins::assumptions::assume(al_builtins::assumptions::Assumption::XmlportStoredAgainAssignTriggers);
        }
        Ok(measured)
    }

    /// The stored row of `rec`'s primary key, read without the record's triggers or filters.
    pub(super) fn xp_stored_row(&mut self, rec: &Rec) -> Result<Option<Vec<Value>>, Signal> {
        let t = self.table(rec)?;
        let cx = self.cx.clone();
        let pk = t.primary_key(&rec.borrow().fields);
        self.store_for(rec)?
            .get(&cx, &t, &pk)
            .map_err(|e| Signal::unsupported(format!("{e}")))
    }
}
