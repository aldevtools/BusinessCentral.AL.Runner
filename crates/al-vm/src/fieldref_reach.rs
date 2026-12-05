//! Which way AL code reached the record a `FieldRef.Value` write goes into, for the cells that measured that write in named
//! record states (al-builtins `fieldref_variant_cells::integer_into_date_field`, issue 9264).
//!
//! One slot per session, with one set point, one recorder and one reader; nothing else touches it:
//! - set when `Session::recordref_op` answers Ok for a measured `RecordRef.Open` or `RecordRef.GetTable`
//!   ([`Session::recordref_reach`], [`Session::set_fieldref_reach`]): the buffer (a weak handle, as
//!   `records/xrec_operation.rs` keeps its `RenameSlot`), the way ([`Reach`]), the buffer's fields after a GetTable (after
//!   an Open they are the table's initial fields), the call count, the rollback count and the stack depth;
//! - every builtin AL code runs after that joins the slot's trail ([`Session::fieldref_reach_step`], from
//!   `Session::runner_log_op`, which every `Op::Builtin`, `Op::Special` and DotNet call and every subscriber passes); a step
//!   that is no builtin, or one more than the longest measured way, drops the slot;
//! - the write is served only when the trail, the counts, the depth, the call it runs in, the FieldRef it writes through
//!   (the TryFunction's `var` parameter, [`Session::reach_operand_measured`]) and the buffer's fields each equal one of
//!   the measured ways ([`WAYS`], [`Session::measured_reach`]). A builtin, a call, a rollback or a kind of step
//!   added later changes one of them, so it refuses without an end call of its own.
//!
//! Not counted, since none reaches the RecordRef's buffer without a builtin: an assignment of a variable (also one that
//! copies the RecordRef or FieldRef handle, `RR := RR2`, `FR := Other`, a FieldRef through a Variant), an assignment of a
//! Record's field (`Row.N := 5` after `RR.GetTable(Row)` writes the Record, not the RecordRef's copy), control flow.

use crate::Session;
use crate::records::Rec;
use al_builtins::builtin_id::{BuiltinId, ids};
use al_builtins::fieldref_variant_cells::MeasuredReach;
use al_builtins::record_op::RecordOp;
use al_builtins::value::{LibraryValue, RecordState, RtType, Value};
use al_data::TableDef;
use std::cell::RefCell;
use std::rc::{Rc, Weak};

type Lib = Rc<RefCell<LibraryValue>>;

/// The field numbers from here on are the platform's system fields.
const SYSTEM_FIELD_BASE: u32 = 2_000_000_000;

/// The most steps a measured way logs after the Open or GetTable, the write itself included.
const TRAIL: usize = 5;

/// The record states corpus PRs 1979 and 1629 measured (recordref-fieldref/fieldref-value-convert/
/// FvcIntegerIntoDateRecordStates.al:59-121 `Cell`; FvcTemporalIntoNumberPlaces.al:707-723 `CellsInt`, :800-815 `CellsVar`).
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub(crate) enum Reach {
    /// `RR.Open(Table)` on a RecordRef that is not open (:70-71 `control`, :104-115 `otherfield` and `samefield`; 1629
    /// closes and opens again before each call, :714-721).
    Opened,
    /// `RR.GetTable(Row)`, Row a never-used Record (:72-73 `gettable_new`).
    GetTableNeverUsed,
    /// After `Row.Init()` (:79-83 `gettable_init`).
    GetTableInit,
    /// After an Integer field outside the primary key was assigned (:84-88 `gettable_set`).
    GetTableIntegerAssigned,
    /// After `Row.DeleteAll()`, the key assigned and `Row.Insert()` (:89-95 `inserted`).
    GetTableInserted,
    /// A Record that read the row by `Get` (:96-103 `fetched`).
    GetTableFetched,
}

/// The call a measured write runs in.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
enum WriteCall {
    /// A TryFunction of the same object whose result its caller uses, the one call since the state was built, made from the
    /// routine that built it, writing through the FieldRef parameter it got by `var` (FvcIntegerIntoDateRecordStates.al:39-47
    /// and :119 `Ok := TryInt(FR, Call, 1)`;
    /// FvcTemporalIntoNumberPlaces.al:694-702 and :718, :787-795 and :811).
    UsedTry,
}

/// A measured way from the Open or GetTable to the write: the builtins between, in order, the call the write runs in,
/// whether one field was written first, and whether the cells took it after [`Reach::Opened`] only.
struct Way {
    steps: &'static [BuiltinId],
    call: WriteCall,
    /// One field written through another FieldRef first.
    first_write: bool,
    opened_only: bool,
}

/// The measured ways, each by equality: `FR := RR.Field(5); ClearLastError(); Ok := TryInt(FR, ...)` after every state
/// (FvcIntegerIntoDateRecordStates.al:116-119; FvcTemporalIntoNumberPlaces.al:716-718, :809-811), and `otherfield` and
/// `samefield`, which write one field through another FieldRef first after an Open (:104-115). `RecordRef.Field(Integer)`
/// is overload 2.
const WAYS: &[Way] = &[
    Way {
        steps: &[ids::RECORDREF_FIELD_2, ids::SYSTEM_CLEARLASTERROR_1],
        call: WriteCall::UsedTry,
        first_write: false,
        opened_only: false,
    },
    Way {
        steps: &[
            ids::RECORDREF_FIELD_2,
            ids::FIELDREF_VALUE_1,
            ids::RECORDREF_FIELD_2,
            ids::SYSTEM_CLEARLASTERROR_1,
        ],
        call: WriteCall::UsedTry,
        first_write: true,
        opened_only: true,
    },
];

/// The session's slot (see the module doc).
pub(crate) struct ReachSlot {
    rec: Weak<RefCell<RecordState>>,
    reach: Reach,
    /// The buffer's fields when a GetTable set the slot; `None` after an Open, which leaves the table's initial fields.
    fields: Option<Vec<Value>>,
    trail: [BuiltinId; TRAIL],
    len: usize,
    calls_made: u64,
    rollbacks: u64,
    depth: usize,
    /// The object of the routine that set it.
    object: usize,
}

/// The RecordRef's buffer.
fn ref_rec(lib: &Lib) -> Option<Rec> {
    match &*lib.borrow() {
        LibraryValue::RecordRef(r) => Some(r.clone()),
        _ => None,
    }
}

/// The local slot operand `a` names: a local, its value, or its value converted (as lowering hands a Record to a builtin).
fn local_operand(a: &crate::ir::Arg) -> Option<usize> {
    use crate::ir::{Arg, Expr, Place};
    match a {
        Arg::Ref(Place::Local(l)) | Arg::Value(Expr::Load(Place::Local(l))) => Some(*l),
        Arg::Value(Expr::Convert(_, e)) => match &**e {
            Expr::Load(Place::Local(l)) => Some(*l),
            _ => None,
        },
        _ => None,
    }
}

/// The operand a compiled `RecordRef.GetTable(Record)` site keeps as written when it names a local (`exec/compile.rs` blanks
/// every other value operand), for [`Session::gettable_source_measured`].
pub(crate) fn gettable_operand(id: BuiltinId, args: &[crate::ir::Arg]) -> Option<crate::ir::Arg> {
    let a = args.first().filter(|_| id == ids::RECORDREF_GETTABLE_1)?;
    local_operand(a).map(|_| a.clone())
}

/// The positions of the table's own fields (no system field).
fn own_fields(t: &TableDef) -> impl Iterator<Item = usize> + '_ {
    (0..t.fields.len()).filter(|&p| t.fields[p].id < SYSTEM_FIELD_BASE)
}

/// The table's own fields whose value in `now` differs from the one in `then`.
fn changed(t: &TableDef, now: &[Value], then: &[Value]) -> Vec<usize> {
    own_fields(t)
        .filter(|&p| al_builtins::ops::compare(&now[p], &then[p]).ok() != Some(std::cmp::Ordering::Equal))
        .collect()
}

/// A Normal Integer field outside the primary key.
fn plain_integer_field(t: &TableDef, p: usize) -> bool {
    (
        t.fields[p].ty == RtType::Integer,
        t.fields[p].stored,
        t.keys[0].contains(&p),
    ) == (true, true, false)
}

/// The probes' table: its own fields are Integer, Date, Time or DateTime fields (FvcTemporalIntoNumberPlaces.al:39-53 "LT FVR
/// Row"), its primary key one Integer field. A table with a Blob, a text or any other kind of field is not measured.
fn measured_table(t: &TableDef) -> bool {
    let kinds = own_fields(t).all(|p| {
        matches!(
            t.fields[p].ty,
            RtType::Integer | RtType::Date | RtType::Time | RtType::DateTime
        )
    });
    let key = matches!(t.keys.first().map(Vec::as_slice), Some([k]) if t.fields[*k].ty == RtType::Integer);
    (kinds, key) == (true, true)
}

impl Session {
    /// For builtin `id` the frame `f` runs, whether the operand this module reads is the measured one (`None`: it reads none):
    /// - the source `first` of a `RecordRef.GetTable(Record)` is a declared local variable of a codeunit procedure
    ///   (`blob_transfer::measured_local`), as `Row` and `Fetched` of FvcIntegerIntoDateRecordStates.al:61-62 are: a
    ///   parameter, a global, a return value or an expression is no measured source;
    /// - the `receiver` of a `FieldRef.Value` call is a parameter the routine got by `var`, as `FR` of `TryInt(var FR:
    ///   FieldRef; ...)` is (:39-47): a local, a global or a parameter passed by value is not.
    pub(crate) fn reach_operand_measured(
        &self,
        id: BuiltinId,
        receiver: Option<&crate::ir::Arg>,
        first: Option<&crate::ir::Arg>,
        f: &crate::Frame,
    ) -> Option<bool> {
        let (gettable, value) = (
            id == ids::RECORDREF_GETTABLE_1,
            id.written_base() == ids::FIELDREF_VALUE_1,
        );
        let operand = match (gettable, value) {
            (true, _) => first,
            (_, true) => receiver,
            _ => return None,
        };
        let object = &self.engine.program.objects[f.object];
        let r = &object.routines[f.routine];
        Some(operand.and_then(local_operand).is_some_and(|l| match gettable {
            true => {
                (
                    crate::blob_transfer::measured_local(object.kind, r, l),
                    l < r.locals.len(),
                ) == (true, true)
            }
            false => (l < r.params, r.by_var.get(l)) == (true, Some(&true)),
        }))
    }

    /// The way RecordRef `method` on `lib` with `args` reaches its buffer, worked out before it runs (`Session::recordref_op`
    /// sets the slot if it answers Ok): `Open(Table)` on a RecordRef that is not open (FvcIntegerIntoDateRecordStates.al:70-71;
    /// FvcTemporalIntoNumberPlaces.al:714-721 closes and opens again) and `GetTable(Row)` on one never opened (:72-103), run
    /// by a procedure of a codeunit that is no trigger, as `Cell`, `CellsInt` and `CellsVar` are. `None` for every other
    /// method: the trail decides what it does to the slot.
    pub(crate) fn recordref_reach(&mut self, method: &str, lib: &Lib, args: &[Value]) -> Option<Reach> {
        let never_opened = match &*lib.borrow() {
            LibraryValue::Empty => Some(true),
            LibraryValue::ClosedRecordRef => Some(false),
            _ => None,
        };
        let reach = match (method, args.len(), never_opened) {
            ("Open", 1, Some(_)) => Some(Reach::Opened),
            ("GetTable", 1, Some(true)) => self.gettable_reach(args),
            _ => None,
        }?;
        let (object, routine) = (*self.frames.last()?, self.call_stack.last()?.routine);
        let o = &self.engine.program.objects[object];
        ((o.kind, o.routines[routine].is_trigger) == (al_ir::ObjKind::Codeunit, false)).then_some(reach)
    }

    /// Sets the slot on the buffer of `lib`, which `RecordRef.Open` or `GetTable` reached by `reach` and answered Ok on. The
    /// record's kind (temporary, company, table) is checked at the write ([`Session::measured_reach`]): no builtin runs
    /// between that could change it without joining the trail.
    pub(crate) fn set_fieldref_reach(&mut self, reach: Reach, lib: &Lib) {
        self.fieldref_reach = ref_rec(lib)
            .zip(self.frames.last().copied())
            .map(|(rec, object)| ReachSlot {
                rec: Rc::downgrade(&rec),
                reach,
                fields: match reach {
                    Reach::Opened => None,
                    _ => Some(rec.borrow().fields.to_vec()),
                },
                trail: [ids::FIELDREF_VALUE_1; TRAIL],
                len: 0,
                calls_made: self.calls_made,
                rollbacks: self.rollbacks,
                depth: self.call_stack.len(),
                object,
            });
    }

    /// AL code ran builtin `id` (`None`: a DotNet call, a subscriber) while the slot is set (`Session::runner_log_op`): it
    /// joins the trail; no builtin, or a step more than the longest measured way takes, drops the slot.
    pub(crate) fn fieldref_reach_step(&mut self, id: Option<BuiltinId>) {
        let keep = match (id, &mut self.fieldref_reach) {
            (Some(id), Some(slot)) if slot.len < TRAIL => {
                slot.trail[slot.len] = id.written_base();
                slot.len += 1;
                true
            }
            _ => false,
        };
        if !keep {
            self.fieldref_reach = None;
        }
    }

    /// The way `RecordRef.GetTable(args[0])` reaches its buffer, when the source is a Record variable of the calling routine's
    /// `var` section (`Session::reach_operand`) in a measured state; no other source is. A Record in a Variant is not:
    /// where the Record in it came from is not known at run time.
    fn gettable_reach(&mut self, args: &[Value]) -> Option<Reach> {
        let Some(Value::Record(src)) = args.first() else {
            return None;
        };
        ((self.reach_operand, self.variant_refs.get_table) == (true, false)).then_some(())?;
        let t = self.table(src).ok().filter(|t| measured_table(t))?;
        let initial = self.initial_fields(src.borrow().table as usize);
        let s = src.borrow();
        let plain = (
            s.temporary,
            s.company.is_none(),
            s.filters.is_empty(),
            s.filter_group,
            s.marks.is_empty(),
            s.marked_only,
            s.fields_from_other,
            s.copied_in,
            s.load.partial,
        ) == (false, true, true, 0, true, false, false, false, false);
        plain.then_some(())?;
        let changed = changed(&t, &s.fields, &initial);
        let key = |c: &[usize]| matches!(c, [p] if t.keys[0] == [*p]);
        let trail = |ops: &[RecordOp]| s.methods.others_are(ops);
        let facts = (s.assigned, s.inserted, s.position.is_some());
        let reach = if trail(&[]) && facts == (false, false, false) && changed.is_empty() {
            Reach::GetTableNeverUsed
        } else if trail(&[RecordOp::Init]) && facts == (false, false, false) && changed.is_empty() {
            Reach::GetTableInit
        } else if trail(&[])
            && facts == (true, false, false)
            && matches!(changed.as_slice(), [p] if plain_integer_field(&t, *p))
        {
            Reach::GetTableIntegerAssigned
        } else if trail(&[RecordOp::DeleteAll, RecordOp::Insert]) && facts == (true, true, false) && key(&changed) {
            Reach::GetTableInserted
        } else if trail(&[RecordOp::Get]) && facts == (false, false, true) && key(&changed) {
            Reach::GetTableFetched
        } else {
            return None;
        };
        Some(reach)
    }

    /// The measured record state a `FieldRef.Value` write into the field at `pos` of `rec` goes into: the slot holds `rec`
    /// itself, its trail is one of the [`WAYS`] and then this write, the write runs in that way's call, nothing rolled back,
    /// `rec` is a non-temporary record of the probes' kind of table with no company named, the field is outside the
    /// primary key, and the buffer's fields are as the slot found them, or, for a way with a first write, differ in exactly
    /// one: an Integer in a Normal Integer field outside the key, or a Date in this Date field. `None` for every other record.
    pub(crate) fn measured_reach(&mut self, rec: &Rec, t: &TableDef, pos: usize) -> Option<MeasuredReach> {
        let slot = self.fieldref_reach.as_ref()?;
        let same = std::ptr::eq(slot.rec.as_ptr(), Rc::as_ptr(rec)) && slot.rec.upgrade().is_some();
        let (write, before) = slot.trail[..slot.len].split_last()?;
        let way = WAYS.iter().find(|w| {
            (same, *write, w.steps) == (true, ids::FIELDREF_VALUE_1, before)
                && matches!((w.opened_only, slot.reach), (false, _) | (true, Reach::Opened))
        })?;
        let call = match way.call {
            WriteCall::UsedTry => {
                (
                    self.call_stack.len(),
                    self.calls_made,
                    self.frames.last(),
                    self.in_own_used_try(),
                    self.reach_operand,
                ) == (slot.depth + 1, slot.calls_made + 1, Some(&slot.object), true, true)
            }
        };
        call.then_some(())?;
        let (reach, then, rollbacks) = (slot.reach, slot.fields.clone(), self.rollbacks == slot.rollbacks);
        let then = then.unwrap_or_else(|| self.initial_fields(rec.borrow().table as usize).to_vec());
        let now = rec.borrow();
        let kind = (now.temporary, now.company.is_none(), measured_table(t)) == (false, true, true);
        let fields = match (way.first_write, changed(t, &now.fields, &then).as_slice()) {
            (false, []) => true,
            (true, [p]) => match &now.fields[*p] {
                Value::Integer(_) => plain_integer_field(t, *p),
                Value::Date(..) => (*p, t.fields[*p].ty == RtType::Date) == (pos, true),
                _ => false,
            },
            _ => false,
        };
        let measured = (rollbacks, kind, fields, t.keys[0].contains(&pos)) == (true, true, true, false);
        // 1629 measured the fresh Open only (FvcTemporalIntoNumberPlaces.al:707-723); a first write on it is 1979's state.
        measured.then_some(match (reach, way.first_write) {
            (Reach::Opened, false) => MeasuredReach::Opened,
            _ => MeasuredReach::RecordState1979,
        })
    }
}
