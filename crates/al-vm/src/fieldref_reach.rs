//! Which way AL code reached the record a `FieldRef.Value` write goes into, for the cells that measured that write in named
//! record states (al-builtins `fieldref_variant_cells::integer_into_date_field`, issue 9264).
//!
//! One slot per session: the RecordRef buffer a measured `RecordRef.Open` or `RecordRef.GetTable` built (a weak handle, as
//! `records/xrec_operation.rs` keeps its `RenameSlot`), which way ([`Reach`]), a mark of the buffer's state then, the frame
//! it ran in, the FieldRef handle `RR.Field` gave there, and the [TryFunction] call that handle was passed to. It fails
//! closed:
//! - every RecordRef method but one `Field` in that frame ends it ([`Session::reach_recordref_plan`], at the one exit of
//!   `Session::recordref_op`), and so does every FieldRef method but a `Value` read and the one measured write
//!   ([`Session::reach_fieldref_plan`], around `Session::fieldref_op` in `ref_op`), every KeyRef method and every Record method
//!   ([`Session::end_fieldref_reach`], at the start of `keyref_op` and `record_op`), the assignment of a RecordRef or
//!   FieldRef handle another variable still holds (`interp.rs` `write_as_general`), and every RecordRef or FieldRef argument
//!   of a call but that handle passed by `var` to a [TryFunction] ([`Session::reach_on_param`], `call_inner`);
//! - a write is served only when the slot holds the FieldRef's own buffer and handle, its mark is unchanged, the write runs
//!   in that [TryFunction] call and its way is a measured one ([`Session::measured_reach`]). No slot, or any other buffer,
//!   handle or frame, is no measured state.

use crate::Session;
use crate::records::Rec;
use al_builtins::fieldref_variant_cells::{MeasuredReach, WrittenArg};
use al_builtins::record_op::RecordOp;
use al_builtins::value::{LibraryValue, RecordState, RtType, Value};
use al_data::TableDef;
use std::cell::RefCell;
use std::rc::{Rc, Weak};

type Lib = Rc<RefCell<LibraryValue>>;

/// The field numbers from here on are the platform's system fields.
const SYSTEM_FIELD_BASE: u32 = 2_000_000_000;

/// The ways to a RecordRef corpus PRs 1979 and 1629 measured (recordref-fieldref/fieldref-value-convert/
/// FvcIntegerIntoDateRecordStates.al:59-121 `Cell`; FvcTemporalIntoNumberPlaces.al:707-723 `CellsInt`, :800-815 `CellsVar`).
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub(crate) enum Reach {
    /// `RR.Open(Table)` on a RecordRef never opened or closed since (:70-71 `control`; 1629 closes and opens again for each
    /// call).
    Opened,
    /// Then an Integer written as an Integer into a Normal Integer field outside the primary key (:104-109 `otherfield`).
    OpenedIntegerWritten,
    /// Then a Date into the Date field at this position (:110-115 `samefield`).
    OpenedDateWritten(usize),
    /// `RR.GetTable(Row)`, Row a never-used Record (:72-73 `gettable_new`).
    GetTableNeverUsed,
    /// `RR.GetTable(V)`, V a Variant holding such a Record (:74-78 `gettable_var`).
    GetTableVariantNeverUsed,
    /// After `Row.Init()` (:79-83 `gettable_init`).
    GetTableInit,
    /// After an Integer field outside the primary key was assigned (:84-88 `gettable_set`).
    GetTableIntegerAssigned,
    /// After `Row.DeleteAll()`, the key assigned and `Row.Insert()` (:89-95 `inserted`).
    GetTableInserted,
    /// A Record that read the row by `Get` (:96-103 `fetched`).
    GetTableFetched,
}

/// What [`Mark::of`] keeps of a buffer: a method, a write or a copy into it since changes one of these.
#[derive(Debug, Clone, PartialEq, Eq)]
struct Mark {
    calls: u32,
    facts: [bool; 7],
    filters: usize,
}

impl Mark {
    fn of(r: &RecordState) -> Mark {
        Mark {
            calls: r.methods.calls,
            facts: [
                r.inserted,
                r.touched,
                r.assigned,
                r.position.is_some(),
                r.fields_from_other,
                r.copied_in,
                r.marked_only,
            ],
            filters: r.filters.len() + r.marks.len(),
        }
    }
}

/// A call frame: its depth in `Session::call_stack` and its serial (`CallFrame::serial`).
type FrameId = (usize, u64);

/// The session's slot (see the module doc).
pub(crate) struct ReachSlot {
    rec: Weak<RefCell<RecordState>>,
    reach: Reach,
    mark: Mark,
    /// The frame the RecordRef method ran in: `RR.Field` and the first write run in it (FvcIntegerIntoDateRecordStates.al:
    /// 59-121 builds every state and calls `RR.Field(5)` in `Cell`).
    frame: FrameId,
    /// The FieldRef handle `RR.Field` gave in that frame.
    field: Option<Weak<RefCell<LibraryValue>>>,
    /// The serial of the [TryFunction] call that handle was passed to as a `var` FieldRef parameter, the one place the cells
    /// write (FvcIntegerIntoDateRecordStates.al:39-47 and :119 `TryInt(FR, Call, 1)`; FvcTemporalIntoNumberPlaces.al:694-702,
    /// :718 and :787-795, :811).
    passed: Option<u64>,
}

impl ReachSlot {
    fn new(rec: &Rec, reach: Reach, frame: FrameId) -> ReachSlot {
        ReachSlot {
            rec: Rc::downgrade(rec),
            reach,
            mark: Mark::of(&rec.borrow()),
            frame,
            field: None,
            passed: None,
        }
    }

    /// `lib` is the FieldRef handle `RR.Field` gave.
    fn holds_field(&self, lib: &Lib) -> bool {
        self.field
            .as_ref()
            .is_some_and(|f| std::ptr::eq(f.as_ptr(), Rc::as_ptr(lib)))
    }

    /// The way to `rec`, when the slot holds `rec` itself and nothing changed it since.
    fn of(&self, rec: &Rec) -> Option<Reach> {
        let same = std::ptr::eq(self.rec.as_ptr(), Rc::as_ptr(rec)) && self.rec.upgrade().is_some();
        (same && self.mark == Mark::of(&rec.borrow())).then_some(self.reach)
    }
}

/// What a RecordRef method does to the slot, worked out before it runs and applied after ([`Session::reach_recordref_after`]).
pub(crate) enum RecordRefPlan {
    /// `Field` on the slot's own buffer.
    Keep,
    /// The method reaches its buffer by this way, if it answers Ok.
    Set(Reach),
    /// Every other method.
    End,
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

/// The operand a compiled `RecordRef.GetTable` site keeps as written when it names a local (`exec/compile.rs` blanks every
/// other value operand), for [`Session::gettable_source_measured`].
pub(crate) fn gettable_operand(
    id: al_builtins::builtin_id::BuiltinId,
    args: &[crate::ir::Arg],
) -> Option<crate::ir::Arg> {
    use al_builtins::builtin_id::ids;
    let get_table = matches!(id, ids::RECORDREF_GETTABLE_1 | ids::RECORDREF_GETTABLEVARIANT_1);
    let a = args.first().filter(|_| get_table)?;
    local_operand(a).map(|_| a.clone())
}

/// The positions of the table's own fields (no system field).
fn own_fields(t: &TableDef) -> impl Iterator<Item = usize> + '_ {
    (0..t.fields.len()).filter(|&p| t.fields[p].id < SYSTEM_FIELD_BASE)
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
    /// The running frame.
    fn frame_id(&self) -> FrameId {
        (self.call_stack.len(), self.call_stack.last().map_or(0, |f| f.serial))
    }

    /// Whether the operand `arg` of a `RecordRef.GetTable` the frame `f` runs is a declared local variable of a codeunit
    /// procedure (`blob_transfer::measured_local`), as `Row`, `V` and `Fetched` of FvcIntegerIntoDateRecordStates.al:59-67 are:
    /// a parameter, a global, a return value or an expression is no measured source.
    pub(crate) fn gettable_source_measured(&self, arg: Option<&crate::ir::Arg>, f: &crate::Frame) -> bool {
        let Some(l) = arg.and_then(local_operand) else {
            return false;
        };
        let object = &self.engine.program.objects[f.object];
        let r = &object.routines[f.routine];
        (
            crate::blob_transfer::measured_local(object.kind, r, l),
            l < r.locals.len(),
        ) == (true, true)
    }

    /// Ends the slot: a KeyRef or Record method ran.
    pub(crate) fn end_fieldref_reach(&mut self) {
        self.fieldref_reach = None;
    }

    /// A RecordRef or FieldRef handle `v` stored into a variable (`interp.rs` `write_as_general`, `assign` for `:=`): the
    /// slot ends when the handle is one another variable still holds (`RR := RR2`, `FR := FR2`, `FR := V` share the buffer,
    /// and no cell measures a second holder) or holds no record (`Clear`).
    pub(crate) fn reach_on_ref_store(&mut self, v: &Value, assign: bool) {
        use al_builtins::library_kind::LibraryKind;
        let Value::Library(LibraryKind::RecordRef | LibraryKind::FieldRef, cell) = v else {
            return;
        };
        let holds_record = matches!(&*cell.borrow(), LibraryValue::RecordRef(_) | LibraryValue::FieldRef(..));
        let own = (assign && Rc::strong_count(cell) > 1, holds_record) == (false, true);
        if self.fieldref_reach.is_some() && !own {
            self.fieldref_reach = None;
        }
    }

    /// What RecordRef `method` on `lib` with `args` does to the slot. Called first in `Session::recordref_op`.
    pub(crate) fn reach_recordref_plan(&mut self, method: &str, lib: &Lib, args: &[Value]) -> RecordRefPlan {
        let unopened = matches!(&*lib.borrow(), LibraryValue::Empty | LibraryValue::ClosedRecordRef);
        match (method, unopened) {
            // `FR := RR.Field(5)` once, in the frame that built the state (FvcIntegerIntoDateRecordStates.al:116).
            ("Field", false) => match (ref_rec(lib), &self.fieldref_reach) {
                (Some(rec), Some(slot))
                    if (
                        slot.of(&rec).is_some(),
                        slot.frame == self.frame_id(),
                        slot.field.is_none(),
                    ) == (true, true, true) =>
                {
                    RecordRefPlan::Keep
                }
                _ => RecordRefPlan::End,
            },
            // `RR.Open(Table)`, one argument (FvcIntegerIntoDateRecordStates.al:70-71).
            ("Open", true) if args.len() == 1 => RecordRefPlan::Set(Reach::Opened),
            // `RR.GetTable(Row)` on a RecordRef never opened (:72-103).
            ("GetTable", true) if matches!(&*lib.borrow(), LibraryValue::Empty) => match self.gettable_reach(args) {
                Some(reach) => RecordRefPlan::Set(reach),
                None => RecordRefPlan::End,
            },
            _ => RecordRefPlan::End,
        }
    }

    /// Applies `plan` after the RecordRef method answered `r`.
    pub(crate) fn reach_recordref_after(
        &mut self,
        plan: RecordRefPlan,
        lib: &Lib,
        r: &Result<Value, al_builtins::native::Signal>,
    ) {
        let frame = self.frame_id();
        self.fieldref_reach = match (plan, r, ref_rec(lib)) {
            (RecordRefPlan::Keep, Ok(Value::Library(_, field)), _)
                if matches!(&*field.borrow(), LibraryValue::FieldRef(..)) =>
            {
                self.fieldref_reach.take().map(|mut slot| {
                    slot.field = Some(Rc::downgrade(field));
                    slot
                })
            }
            (RecordRefPlan::Set(reach), Ok(_), Some(rec))
                if (rec.borrow().temporary, rec.borrow().company.is_none()) == (false, true)
                    && self.table(&rec).is_ok_and(|t| measured_table(&t)) =>
            {
                Some(ReachSlot::new(&rec, reach, frame))
            }
            _ => None,
        };
    }

    /// The way `RecordRef.GetTable(args[0])` reaches its buffer, when the source is a Record of the calling routine's `var`
    /// section (`Session::gettable_source_local`) in a measured state: none other is. Through a Variant only the never-used Record.
    fn gettable_reach(&mut self, args: &[Value]) -> Option<Reach> {
        let Some(Value::Record(src)) = args.first() else {
            return None;
        };
        let from_variant = self.variant_refs.get_table;
        if !self.gettable_source_local {
            return None;
        }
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
        if !plain {
            return None;
        }
        // The table's own fields whose value differs from the initial one.
        let changed: Vec<usize> = own_fields(&t)
            .filter(|&p| al_builtins::ops::compare(&s.fields[p], &initial[p]).ok() != Some(std::cmp::Ordering::Equal))
            .collect();
        let key = |c: &[usize]| matches!(c, [p] if t.keys[0] == [*p]);
        let trail = |ops: &[RecordOp]| s.methods.others_are(ops);
        let facts = (s.assigned, s.inserted, s.position.is_some());
        let reach = if trail(&[]) && facts == (false, false, false) && changed.is_empty() {
            if from_variant {
                Reach::GetTableVariantNeverUsed
            } else {
                Reach::GetTableNeverUsed
            }
        } else if from_variant {
            return None;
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

    /// What FieldRef `method` on `lib` with `args` (as AL code wrote them) leaves in the slot, worked out before it runs: a
    /// `Value` read keeps it; on a buffer `RecordRef.Open` built and nothing else since, the measured first write (an
    /// Integer written as an Integer into a Normal Integer field outside the primary key, a Date value into a Date field)
    /// moves it on (`Some(Some(reach))`, set if the write answers Ok); everything else ends it (`Some(None)`). `None`: keep.
    pub(crate) fn reach_fieldref_plan(&self, method: &str, lib: &Lib, args: &[Value]) -> Option<Option<Reach>> {
        let (rec, pos) = match &*lib.borrow() {
            LibraryValue::FieldRef(r, p) => (r.clone(), *p),
            _ => return Some(None),
        };
        match (method, args) {
            ("Value", []) => None,
            ("Value", [v]) => {
                // Through the handle `RR.Field` gave, in the frame of `RR.Open` (:104-115).
                let opened = self.fieldref_reach.as_ref().is_some_and(|s| {
                    (s.of(&rec), s.holds_field(lib), s.frame == self.frame_id(), s.passed)
                        == (Some(Reach::Opened), true, true, None)
                });
                let t = self.table(&rec).ok()?;
                let next = match (opened, v, self.written_arg) {
                    (true, Value::Integer(_), Some(WrittenArg::FieldRefValueInteger))
                        if plain_integer_field(&t, pos) =>
                    {
                        Some(Reach::OpenedIntegerWritten)
                    }
                    (true, Value::Date(..), None)
                        if (t.fields[pos].ty == RtType::Date, t.fields[pos].stored) == (true, true) =>
                    {
                        Some(Reach::OpenedDateWritten(pos))
                    }
                    _ => None,
                };
                Some(next)
            }
            _ => Some(None),
        }
    }

    /// Applies `plan` after the FieldRef method on `lib` answered `r`.
    pub(crate) fn reach_fieldref_after(
        &mut self,
        plan: Option<Option<Reach>>,
        lib: &Lib,
        r: &Result<Value, al_builtins::native::Signal>,
    ) {
        let Some(next) = plan else { return };
        self.fieldref_reach = match (next, r.is_ok(), &*lib.borrow()) {
            (Some(reach), true, LibraryValue::FieldRef(rec, _)) => Some(ReachSlot::new(rec, reach, self.frame_id())),
            _ => None,
        };
    }

    /// An argument `a` bound to a parameter of the call about to run (`call_inner`): a RecordRef or FieldRef ends the slot,
    /// but the handle `RR.Field` gave, passed by `var` from the frame that built the state to a [TryFunction] (`is_try`),
    /// marks that call as the one the write may run in.
    pub(crate) fn reach_on_param(&mut self, a: &Value, by_var: bool, is_try: bool) {
        use al_builtins::library_kind::LibraryKind;
        let Value::Library(LibraryKind::RecordRef | LibraryKind::FieldRef, h) = a else {
            return;
        };
        let (caller, callee) = (self.frame_id(), self.calls_made);
        self.fieldref_reach = self.fieldref_reach.take().and_then(|mut slot| {
            let pass = (by_var, is_try, slot.holds_field(h), slot.frame == caller, slot.passed)
                == (true, true, true, true, None);
            pass.then(|| {
                slot.passed = Some(callee);
                slot
            })
        });
    }

    /// The measured record state a `FieldRef.Value` write through handle `lib` into the field at `pos` of `rec` goes into:
    /// the slot holds `rec` itself, unchanged since, `lib` is the handle `RR.Field` gave, the write runs in the [TryFunction]
    /// call it was passed to (`reach_on_param`) and not deeper, the field is outside the primary key, and for
    /// [`Reach::OpenedDateWritten`] it is the field written first. `None` for every other record.
    pub(crate) fn measured_reach(&self, lib: &Lib, rec: &Rec, t: &TableDef, pos: usize) -> Option<MeasuredReach> {
        let slot = self.fieldref_reach.as_ref()?;
        let reach = slot.of(rec)?;
        let here = self.frame_id();
        let call = (
            slot.holds_field(lib),
            slot.passed == Some(here.1),
            here.0 == slot.frame.0 + 1,
        );
        let field = match reach {
            Reach::OpenedDateWritten(p) => p == pos,
            _ => true,
        };
        ((call, field, t.keys[0].contains(&pos)) == ((true, true, true), true, false)).then_some(match reach {
            Reach::Opened => MeasuredReach::Opened,
            _ => MeasuredReach::RecordState1979,
        })
    }
}
