//! The second save of a row whose first save a trigger skipped: what the row's saves and triggers asked for
//! (`FieldFlow`, `Saved`, `Row`, `FirstSave`) and the measured shapes in which that row is not stored again.
//!
//! Corpus PR 1550 (merged after the pinned corpus), XpAutoUpdateAssign.al:1062-1076 Suite_SameAppSameHash_Skips: a suite
//! the same app imported before with the same hash. The key attribute's OnAfterAssignField asks Skip, OnBeforeInsertRecord
//! asks Skip, and the Language, Line and Evaluator rows below are skipped by their OnAfterInitRecord. Trace
//! `code:A////No/0;bi:A/db///Yes/0;` then the next suite: no `bm:A`, `am:A`; rows `SA/da/app1/h1/No/7;...NA/10000/5;` (the
//! suite and its line as stored before, no Language, Line or Evaluator row of the second import). Assumption
//! `xmlport-stored-again-assign-triggers` until the corpus is bumped past it.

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
    /// It stands below a skipped row, its OnAfterInitRecord asked Skip, no field trigger asked anything, nothing was stored
    /// for it, and every row below it was skipped the same way: the child rows of the measured skipped suite (Language, Line,
    /// Evaluator).
    InitSkipped,
    /// Anything else.
    Other,
}

/// How the first save of a row stored before its linked child rows ended, read by its second save (`Save::Again`).
#[derive(Clone, Copy, PartialEq, Eq)]
pub(super) enum FirstSave {
    /// It stored the row, and no trigger of a field attribute or field element of the row asked for Skip, Break or BreakUnbound.
    Stored,
    /// It stored nothing in a measured way, and every linked row below was `Row::InitSkipped`.
    Skipped(SkippedBy),
    /// Anything else.
    Other,
}

/// Which trigger skipped the first save (`FirstSave::Skipped`).
#[derive(Clone, Copy, PartialEq, Eq)]
pub(super) enum SkippedBy {
    /// The key attribute's OnAfterAssignField asked Skip (`FieldFlow::KeyAttrSkip`), then OnBeforeInsertRecord asked Skip
    /// itself: the suite `A` of the pin.
    KeyAttrThenBeforeInsert,
    /// The row's OnAfterInitRecord asked Skip and nothing else asked anything: the line `Cu="6"` of the pin, whose
    /// Evaluator row below is skipped too.
    InitRecord,
}

/// Which measured skip ended the first save of a row (module header), before the rows below it are read: `saved` is the
/// first save, `field_flow` the requests of the row's field triggers, `init_skip` whether its OnAfterInitRecord asked Skip,
/// `under_skipped` whether the row above it was skipped this way. The rows below a row skipped this way are read with
/// `under_skipped`.
pub(super) fn skipped_by(
    saved: Saved,
    field_flow: FieldFlow,
    init_skip: bool,
    under_skipped: bool,
) -> Option<SkippedBy> {
    match (saved, field_flow, init_skip, under_skipped) {
        (Saved::InsertSkipped { pending: None }, FieldFlow::KeyAttrSkip, false, _) => {
            Some(SkippedBy::KeyAttrThenBeforeInsert)
        }
        (
            Saved::InsertSkipped {
                pending: Some(Flow::Skip),
            },
            FieldFlow::None,
            true,
            true,
        ) => Some(SkippedBy::InitRecord),
        _ => None,
    }
}

impl FirstSave {
    /// The first save as `skipped_by` reads it; `below_skipped`: every linked row below it was `Row::InitSkipped`.
    pub(super) fn of(
        saved: Saved,
        field_flow: FieldFlow,
        init_skip: bool,
        under_skipped: bool,
        below_skipped: bool,
    ) -> FirstSave {
        match (
            saved,
            field_flow,
            skipped_by(saved, field_flow, init_skip, under_skipped),
            below_skipped,
        ) {
            (Saved::Stored, FieldFlow::None, _, _) => FirstSave::Stored,
            (_, _, Some(by), true) => FirstSave::Skipped(by),
            _ => FirstSave::Other,
        }
    }
}

/// A Skip that OnAfterInitRecord of a row below a skipped row asked for (`hold`): the import holds it past the triggers of
/// the row's attributes and elements (which would otherwise answer it, `xp_site`) and hands it to the row's
/// OnBeforeInsertRecord site, so the row is not stored (the Language, Line and Evaluator rows of the pin: none is stored).
/// Returns whether it holds one.
pub(super) fn hold_init_skip(inst: &Inst, hold: bool) -> bool {
    if hold {
        Session::xp_drop_flow(inst);
    }
    hold
}

/// Hands the held Skip back before the row's save (`hold_init_skip`), when `held`.
pub(super) fn release_init_skip(inst: &Inst, held: bool) {
    if held {
        Session::xp_set_flow(inst, Flow::Skip);
    }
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

    /// Whether row `node`, whose first save was skipped by `by`, stands in a measured shape (module header). Read before its
    /// linked child rows (whose OnAfterInitRecord Skip is held only below such a row, `hold_init_skip`) and at its second
    /// save (`xp_skipped_not_stored_again`). Every other shape keeps the path of main.
    /// - `KeyAttrThenBeforeInsert`: the suite of the pin, a table element right below the root text element with AutoSave and
    ///   without AutoUpdate, AutoReplace or UseTemporary, a real table (`stored_again_assigned`), a trigger of a child that
    ///   assigns fields (`assign_trigger`), its key stored;
    /// - `InitRecord`: the line of the pin, a table element right below another one that names it in LinkTable with
    ///   LinkFields, the same AutoSave, a real table, its key not stored.
    pub(super) fn xp_skip_measured(
        &mut self,
        inst: &Inst,
        schema: &Schema,
        node: usize,
        by: SkippedBy,
    ) -> Result<bool, Signal> {
        let n = schema.node(node);
        let rec = self.xp_record(inst, n)?;
        let temporary = rec.borrow().temporary;
        let shape = match by {
            SkippedBy::KeyAttrThenBeforeInsert => {
                stored_again_assigned(schema, node, true, temporary)
                    && schema.children(node).iter().any(|&c| assign_trigger(schema.node(c)))
            }
            SkippedBy::InitRecord => {
                nested_table(schema, node)
                    && n.link_node == n.parent
                    && !n.link_fields.is_empty()
                    && plain_autosave(n)
                    && !temporary
            }
        };
        if !shape {
            return Ok(false);
        }
        let stored = self.xp_stored_row(&rec)?.is_some();
        Ok(match by {
            SkippedBy::KeyAttrThenBeforeInsert => stored,
            SkippedBy::InitRecord => !stored,
        })
    }

    /// Whether the second save of row `node`, whose first save was skipped by `by`, is a measured shape in which the row is
    /// not stored again: no OnBeforeModifyRecord, no OnAfterModifyRecord, no write (`xp_skip_measured`).
    pub(super) fn xp_skipped_not_stored_again(
        &mut self,
        inst: &Inst,
        schema: &Schema,
        node: usize,
        by: SkippedBy,
    ) -> Result<bool, Signal> {
        let measured = self.xp_skip_measured(inst, schema, node, by)?;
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
