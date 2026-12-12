//! The writes of the test that corpus PR 2157 measures between the calls on the field host of `part_find_again_at_open.rs`
//! (al-runner issue 10668, open item 2): after each, a read of the host's field gives the value computed at the open, and
//! the next open of the host reads its part twice (`PageState::tree_gap_not_plain`, `Session::plain_writes_since`).
//!
//! Measured by corpus PR 2157 (merged as c339a45, not yet in the pin; the same on BC 27.5, 28.5 and 29.0), OpenFirstRowWhich.al: each
//! write of these cells, each with RunTrigger false, gives `U` with an empty log at the next read of `PartUpdate`, and the
//! next open reads the part twice, whether the write comes before the first call after the OpenView (`_First*_`) or after
//! a read (the others). The cells are `HostFieldUpdatesPart_Reopen_*_FieldRead` unless named in full:
//! - 68771 (`Shape::Other`): Insert (`HostUpdatesPart_FirstOpenTestInsert_Reopen` :1964, `_TestInsert_` :2100,
//!   `_FirstInsert_` :3370), two Inserts (`HostUpdatesPart_FirstOpenTwoInserts_Reopen`
//!   :2328, `_TwoInserts_` :2712), Modify (`HostUpdatesPart_FirstOpenTestModify_Reopen` :2262, `_TestModify_` :2624,
//!   `_FirstModify_` :3410), Delete (`HostUpdatesPart_FirstOpenTestDelete_Reopen` :2295, `_TestDelete_` :2668,
//!   `_FirstDelete_` :3452), DeleteAll (`_OtherDeleteAll_` :3704) and a RecordRef Modify that changes nothing
//!   (`_OtherRecRefModify_` :3747);
//! - 68772 (`Shape::Wide`): Insert, Modify and Delete (`_WideInsert_` :3794, `_WideModify_` :3839, `_WideDelete_` :3884),
//!   ModifyAll of Name and DeleteAll on one row (`_TestModifyAll_` :3070, `_FirstModifyAll_` :3494, `_TestDeleteAll_`
//!   :3113), on no row, two rows, ten rows and on one row of two through a filter (`_WideModifyAllNoRow_` :4552 to
//!   `_WideDeleteAllFiltered_` :4863), and a RecordRef Modify of Name (`_RecRefModify_` :3156);
//! - the hosts' own table 68770, shown by them as a temporary table (`Shape::Wide`): Insert (`_PageTableInsert_` :3246),
//!   Modify (:3928), Delete (:3973), ModifyAll (:4017), DeleteAll (:4060) and a RecordRef Modify (:4103);
//! - 68774 (`Shape::AutoInc`): Insert (`_AutoIncInsert_` :3287), Modify (:4151), Delete (:4196), ModifyAll (:4240),
//!   DeleteAll (:4283) and a RecordRef Modify (:4326);
//! - 68775 (`Shape::Flow`, counting 68771): Insert (`_FlowFieldInsert_` :3328), Modify (:4374), Delete (:4418), DeleteAll
//!   (:4462) and a RecordRef Modify that changes nothing (:4505).
//!
//! The same holds after an Insert(true) into 68773, whose OnInsert sets Name (`_TriggerTableInsert_` :3204); it is
//! not served, as a trigger's code is general. No cell writes with RunTrigger true into a table with no code, and the
//! write log keeps that argument of every Record write, so such a write is not served either.
//!
//! Every other write keeps the field's read refused and the next open on main's path: a table of another shape (another
//! field, type, property, key, trigger, extension or subscriber), a write kind the cells do not make on that shape, a
//! RunTrigger true, a RecordRef Insert or Delete, another company, a write that stopped with an error, or one with no entry
//! in the write log (IsolatedStorage).

use super::tree_gap::CallEnd;
use super::*;
use crate::state::{TxWrite, TxWriteKind};
use al_builtins::value::RtType;

/// The shape of a table the cells write (OpenFirstRowWhich.al of corpus PR 2157): each has the object property
/// `DataClassification = SystemMetadata`, no code, the primary key on its first field (`Clustered = true`) and no other
/// key, and no field property but the ones named here.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
enum Shape {
    /// 68771 "LT OFR Other": `"No."` Code[10].
    Other,
    /// 68772 "LT OFR Other Wide" and the hosts' own table 68770 "LT OFR Row": `"No."` Code[10], `Name` Text[30].
    Wide,
    /// 68774 "LT OFR Other AutoInc": `"Entry No."` Integer with `AutoIncrement = true`, `Name` Text[30].
    AutoInc,
    /// 68775 "LT OFR Other Flow": `"No."` Code[10], `Others` Integer, a FlowField `CalcFormula = count(..)` of a table of
    /// shape `Other`, with no condition.
    Flow,
}

/// What a field of a written table declares.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
enum FieldIs {
    /// A stored field with no property.
    Plain,
    /// A stored field whose one property is `AutoIncrement = true`.
    AutoIncrement,
    /// A FlowField whose properties are `FieldClass` and `CalcFormula`, a count of a table of shape `Other`.
    CountOfOther,
}

const CODE_10: RtType = RtType::Code(Some(10));
const TEXT_30: RtType = RtType::Text(Some(30));

/// The fields of each shape, in order: id, name, type and what it declares.
fn fields_of(shape: Shape) -> [(u32, &'static str, RtType, FieldIs); 2] {
    let no = (1, "No.", CODE_10, FieldIs::Plain);
    let name = (2, "Name", TEXT_30, FieldIs::Plain);
    match shape {
        // One field: the second entry is never compared (`shape_of` takes `len` fields).
        Shape::Other => [no, name],
        Shape::Wide => [no, name],
        Shape::AutoInc => [(1, "Entry No.", RtType::Integer, FieldIs::AutoIncrement), name],
        Shape::Flow => [no, (2, "Others", RtType::Integer, FieldIs::CountOfOther)],
    }
}

/// Whether a write of `kind` through a Record (or a RecordRef with `through_recordref`) into a table of `shape` is one the
/// cells make (the header): every kind on every shape, but a ModifyAll only on a shape with a `Name` field, and through a
/// RecordRef only a Modify.
fn kind_measured(kind: TxWriteKind, through_recordref: bool, shape: Shape) -> bool {
    match kind {
        TxWriteKind::Modify => true,
        TxWriteKind::Insert | TxWriteKind::Delete | TxWriteKind::DeleteAll => !through_recordref,
        TxWriteKind::ModifyAll => !through_recordref && matches!(shape, Shape::Wide | Shape::AutoInc),
        _ => false,
    }
}

impl Session {
    /// Whether every write since `end` is one the cells make (`kind_measured`), with RunTrigger false, of the session's
    /// company, into a table of a measured shape (`shape_of`), noted in the write log in one unbroken run of the store's
    /// change counter, with no write that is not noted; a ModifyAll or DeleteAll ended without an error. Its rows' own
    /// notes follow it in the log and are checked as single-row writes.
    pub(super) fn plain_writes_since(&self, end: CallEnd) -> bool {
        let Some(writes) = self.tx.writes_since(end.log) else {
            return false;
        };
        let mut at = end.counter;
        let plain = writes.iter().all(|w| {
            let ok = w.before == at && self.write_measured(w);
            // A DeleteAll the store did in one step notes no row after it: the counter it ended at follows.
            at = match w.bulk {
                Some(b) if b.entries == 0 => b.counter,
                _ => w.after,
            };
            ok
        });
        // Every write the session counted is in the log (a write with no entry, such as IsolatedStorage, is counted only).
        plain && at == self.store.change_counter() && self.tx.write_counts.all - end.noted == writes.len() as u64
    }

    /// The facts of one write `w` the cells make: its kind on its table's shape, RunTrigger false, the session's company, and
    /// a bulk write that ended.
    fn write_measured(&self, w: &TxWrite) -> bool {
        let bulk = matches!(w.kind, TxWriteKind::ModifyAll | TxWriteKind::DeleteAll);
        w.company.is_none()
            && w.by.is_some_and(|b| !b.run_trigger)
            && (!bulk || w.bulk.is_some())
            && self
                .shape_of(w.table as usize)
                .is_some_and(|shape| kind_measured(w.kind, w.through_recordref, shape))
    }

    /// The measured shape table `object` has, by equality on every fact `Shape` names; `None` for any other table.
    fn shape_of(&self, object: usize) -> Option<Shape> {
        let engine = self.engine();
        let program = &engine.program;
        let o = &program.objects[object];
        let t = o.table.as_ref()?;
        // The platform's own fields (SystemId and the audit fields) every table has.
        let fields: Vec<&ir::Field> = t.fields.iter().filter(|f| f.id < 2_000_000_000).collect();
        let bare = o.routines.is_empty()
            && t.extensions.is_empty()
            && t.unsupported.is_empty()
            && t.per_company
            && !engine.events.any_subscriber_of(object)
            && o.properties.len() == 1
            && o.properties[0].0.eq_ignore_ascii_case("DataClassification")
            && o.properties[0].1.eq_ignore_ascii_case("SystemMetadata")
            && matches!(&t.keys[..], [k] if matches!(k[..], [i] if t.fields.get(i).is_some_and(|f| f.id == 1)))
            && t.key_props.first().is_some_and(|p| {
                p.len() == 1 && p[0].0.eq_ignore_ascii_case("Clustered") && p[0].1.eq_ignore_ascii_case("true")
            });
        if !bare {
            return None;
        }
        [Shape::Other, Shape::Wide, Shape::AutoInc, Shape::Flow]
            .into_iter()
            .find(|&shape| {
                let want = fields_of(shape);
                let len = if shape == Shape::Other { 1 } else { 2 };
                fields.len() == len
                    && fields.iter().zip(&want[..len]).all(|(f, (id, name, ty, is))| {
                        f.id == *id && f.name == *name && f.ty == *ty && self.field_is(f, *is)
                    })
            })
    }

    /// Whether field `f` declares exactly what `is` names.
    fn field_is(&self, f: &ir::Field, is: FieldIs) -> bool {
        let keys: Vec<&str> = f.properties.iter().map(|(k, _)| k.as_str()).collect();
        let only = |want: &[&str]| {
            keys.len() == want.len() && want.iter().all(|w| keys.iter().any(|k| k.eq_ignore_ascii_case(w)))
        };
        let plain = f.init.is_none() && f.on_validate.is_none() && f.on_lookup.is_none() && !f.flow_filter;
        match is {
            FieldIs::Plain => plain && f.stored && !f.auto_increment && only(&[]),
            FieldIs::AutoIncrement => plain && f.stored && f.auto_increment && only(&["AutoIncrement"]),
            FieldIs::CountOfOther => {
                plain
                    && !f.stored
                    && !f.auto_increment
                    && only(&["FieldClass", "CalcFormula"])
                    && f.calc.as_ref().is_some_and(|c| {
                        c.method == ir::CalcMethod::Count
                            && !c.negate
                            && c.field.is_none()
                            && c.conds.is_empty()
                            && self.shape_of(c.table) == Some(Shape::Other)
                    })
            }
        }
    }
}
