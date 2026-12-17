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
//! Measured by corpus PR 2191 (open, head 01535e62; the same on BC 27.5, 28.5 and 29.0), the same file and cells:
//! - 68772 (`Shape::Wide`) with RunTrigger true: Insert, Modify, Delete, ModifyAll and DeleteAll (`_WideInsertRunTrigger_`
//!   :5317 to `_WideDeleteAllRunTrigger_` :5494); a RecordRef Insert, Delete and DeleteAll (`_RecRefInsert_` :5584,
//!   `_RecRefDelete_` :5632, `_RecRefDeleteAll_` :5679), each on one stored row with no filter or mark. Those kinds are
//!   served only as one row of a table the pages do not show (`one_table_kind`); their ModifyAll and DeleteAll are refused,
//!   as the runner notes no row count for a bulk write (review round 8); ModifyAll and DeleteAll on three and fifty rows
//!   (`_WideModifyAllThreeRows_` :5770 to `_WideDeleteAllFiftyRows_` :5908);
//! - 68778, 68772's fields under another name and id (`Shape::Wide`): Insert (`_WideTwoInsert_` :6088);
//! - 68776 (`Shape::WideNotBlank`): Insert (`_PropsInsert_` :5537);
//! - round 7 of the review (corpus PR 2191, head 01535e62): ModifyAll of Name and DeleteAll of 68770 and 68774, and
//!   DeleteAll of 68771 and 68775, each on no row, one, two and ten rows, on one row of two through a filter and on one
//!   row of two marked (`_PageTableModifyAllNoRow_` :6141 to `_FlowFieldDeleteAllMarked_` :7877), and ModifyAll and
//!   DeleteAll of 68772 on one marked row of two (`_WideModifyAllMarked_` :7931, `_WideDeleteAllMarked_` :7985).
//!
//! The same holds after an Insert(true) into 68773, whose OnInsert sets Name (`_TriggerTableInsert_` :3204), and into 68777,
//! whose OnInsert inserts a row of the hosts' table (corpus PR 2191 `_TriggerRowInsert_` :5725). Neither is served: a
//! trigger's code is general AL, which can reach the page (a TestPage kept in a SingleInstance codeunit, a Page.Run) in
//! ways no cell measures.
//!
//! Every other write keeps the field's read refused and the next open on main's path: a table of another shape (another
//! field, type, property, key, trigger, extension or subscriber), a write kind the cells do not make on that shape (with
//! RunTrigger true, through a RecordRef), another company, a write that stopped with an error (`BulkEnd::ok`), one that
//! ran code of a `Global Triggers` subscriber (`Session::global_code_quiet`: the setup turned its event on, or the ask
//! wrote a global), or one with no entry in the write log (IsolatedStorage). A ModifyAll of a key field fails on BC, its
//! `asserterror` takes the database back, and the read and the reopen are unchanged (`_WideModifyAllKeyFails_` :8039,
//! `_OtherInsertWideModifyAllKeyFails_` :8090); here a rollback that took back a write ends the write log the gap is read
//! from, and the read stays refused (what the rollback leaves follows the tests before it, which no cell pins).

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
    /// 68772 "LT OFR Other Wide", 68778 "LT OFR Other Wide Two" and the hosts' own table 68770 "LT OFR Row": `"No."`
    /// Code[10], `Name` Text[30].
    Wide,
    /// 68776 "LT OFR Other Props": `"No."` Code[10], `Name` Text[30] with `NotBlank = true`.
    WideNotBlank,
    /// 68774 "LT OFR Other AutoInc": `"Entry No."` Integer with `AutoIncrement = true`, `Name` Text[30].
    AutoInc,
    /// 68775 "LT OFR Other Flow": `"No."` Code[10], `Others` Integer, a FlowField `CalcFormula = count(..)` of a table of
    /// shape `Other`, with no condition.
    Flow,
}

/// Every measured shape, in the order `shape_of` tries them.
const SHAPES: [Shape; 5] = [
    Shape::Other,
    Shape::Wide,
    Shape::WideNotBlank,
    Shape::AutoInc,
    Shape::Flow,
];

/// What a field of a written table declares.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
enum FieldIs {
    /// A stored field with no property.
    Plain,
    /// A stored field whose one property is `AutoIncrement = true`.
    AutoIncrement,
    /// A stored field whose one property is `NotBlank = true`.
    NotBlank,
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
        Shape::WideNotBlank => [no, (2, "Name", TEXT_30, FieldIs::NotBlank)],
        Shape::AutoInc => [(1, "Entry No.", RtType::Integer, FieldIs::AutoIncrement), name],
        Shape::Flow => [no, (2, "Others", RtType::Integer, FieldIs::CountOfOther)],
    }
}

/// Whether a write of `kind` through a Record (or a RecordRef with `through_recordref`), with RunTrigger `run_trigger`,
/// into a table of `shape` is one the cells make (the header). On `Shape::Wide`: every kind through a Record, with
/// RunTrigger false or true, and every kind but ModifyAll through a RecordRef (RunTrigger false); `one_table_kind` narrows
/// the RunTrigger true and RecordRef ones further. On `Shape::WideNotBlank`:
/// an Insert through a Record. On the others, RunTrigger false: every kind through a Record (a ModifyAll only on
/// `Shape::AutoInc`, which has a `Name` field), and a Modify through a RecordRef.
fn kind_measured(kind: TxWriteKind, through_recordref: bool, run_trigger: bool, shape: Shape) -> bool {
    let one = matches!(
        kind,
        TxWriteKind::Insert | TxWriteKind::Modify | TxWriteKind::Delete | TxWriteKind::DeleteAll
    );
    match shape {
        Shape::Wide if through_recordref => one && !run_trigger,
        Shape::Wide => one || kind == TxWriteKind::ModifyAll,
        Shape::WideNotBlank => kind == TxWriteKind::Insert && !through_recordref && !run_trigger,
        _ if run_trigger => false,
        _ if through_recordref => kind == TxWriteKind::Modify,
        Shape::AutoInc => one || kind == TxWriteKind::ModifyAll,
        Shape::Other | Shape::Flow => one,
    }
}

/// Whether a write of `kind` through a Record (or a RecordRef with `through_recordref`), with RunTrigger `run_trigger`, is one
/// the cells make on the two-field table 68772 alone, in one state each (corpus PR 2191: every Record kind with RunTrigger
/// true, `_Wide{Insert,Modify,Delete,ModifyAll,DeleteAll}RunTrigger_` :5317 to :5494, and a RecordRef Insert, Delete and
/// DeleteAll, `_RecRefInsert_` :5584, `_RecRefDelete_` :5632, `_RecRefDeleteAll_` :5679, each with one stored row and no
/// filter or mark). 68772 is not the table the pages show, and the runner notes no row count for a bulk write, so such a
/// write is served on one row of another table only: a ModifyAll or DeleteAll of these kinds is refused (review round 8).
fn one_table_kind(kind: TxWriteKind, through_recordref: bool, run_trigger: bool) -> bool {
    run_trigger || through_recordref && kind != TxWriteKind::Modify
}

impl Session {
    /// Whether every write since `end` is one the cells make (`kind_measured`), of the session's
    /// company, into a table of a measured shape (`shape_of`), noted in the write log in one unbroken run of the store's
    /// change counter, with no write that is not noted; a ModifyAll or DeleteAll ended without an error. Its rows' own
    /// notes follow it in the log and are checked as single-row writes.
    pub(super) fn plain_writes_since(&self, end: CallEnd, page_table: Option<u32>) -> bool {
        let Some(writes) = self.tx.writes_since(end.log) else {
            return false;
        };
        let mut at = end.counter;
        let plain = writes.iter().all(|w| {
            let ok = w.before == at && self.write_measured(w, page_table);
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

    /// The facts of one write `w` the cells make: its kind, way and RunTrigger on its table's shape, the session's company,
    /// a bulk write that ended without an error, and no code of a `Global Triggers` subscriber the write ran
    /// (`Session::global_code_quiet`; the cells' app has subscribers whose setup leaves their tables off). A write the cells
    /// make on one table only (`one_table_kind`) is one row of a table other than `page_table`, the table the host and its
    /// part show.
    fn write_measured(&self, w: &TxWrite, page_table: Option<u32>) -> bool {
        use crate::globaltriggers::GlobalOp;
        let (bulk, op) = match w.kind {
            TxWriteKind::Insert => (false, GlobalOp::Insert),
            TxWriteKind::Modify => (false, GlobalOp::Modify),
            TxWriteKind::Delete => (false, GlobalOp::Delete),
            TxWriteKind::ModifyAll => (true, GlobalOp::Modify),
            TxWriteKind::DeleteAll => (true, GlobalOp::Delete),
            _ => return false,
        };
        w.company.is_none()
            && (!bulk || w.bulk.is_some_and(|b| b.ok))
            && self.global_code_quiet(w.table as usize, op)
            && w.by.is_some_and(|b| {
                let one_table = one_table_kind(w.kind, w.through_recordref, b.run_trigger);
                (!one_table || !bulk && Some(w.table) != page_table)
                    && self
                        .shape_of(w.table as usize)
                        .is_some_and(|shape| kind_measured(w.kind, w.through_recordref, b.run_trigger, shape))
            })
    }

    /// The measured shape table `object` has, by equality on every fact `Shape` names; `None` for any other table.
    fn shape_of(&self, object: usize) -> Option<Shape> {
        self.shape_among(object, &SHAPES)
    }

    /// The first of `shapes` table `object` has, by equality on every fact `Shape` names; `None` for any other table.
    fn shape_among(&self, object: usize, shapes: &[Shape]) -> Option<Shape> {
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
        shapes.iter().copied().find(|&shape| {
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
            FieldIs::NotBlank => {
                plain
                    && f.stored
                    && !f.auto_increment
                    && only(&["NotBlank"])
                    && f.properties.iter().all(|(_, v)| v.eq_ignore_ascii_case("true"))
            }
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
                            // Only the key-only layout is tried: its one field is plain, so the check ends even when
                            // the FlowField counts its own table.
                            && self.shape_among(c.table, &[Shape::Other]).is_some()
                    })
            }
        }
    }
}
