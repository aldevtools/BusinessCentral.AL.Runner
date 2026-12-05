//! Which way AL code reached the record a `FieldRef.Value` write goes into, for the cells that measured that write in named
//! record states (al-builtins `fieldref_variant_cells::integer_into_date_field`, issue 9264).
//!
//! One slot per session, with one set point, one recorder and one reader; nothing else touches it:
//! - set when `Session::recordref_op` answers Ok for a measured `RecordRef.Open` or `RecordRef.GetTable` on a declared local
//!   RecordRef ([`Session::recordref_reach`], [`Session::set_fieldref_reach`]): the buffer (a weak handle, as
//!   `records/xrec_operation.rs` keeps its `RenameSlot`), the way ([`Reach`]), the buffer's fields after a GetTable (after
//!   an Open they are the table's initial fields), the call count, the rollback count, the stack depth and the number of
//!   `asserterror` bodies running;
//! - every builtin AL code runs after that joins the slot's trail by its own id ([`Session::fieldref_reach_step`], from
//!   `Session::note_dispatch`); a step that is no builtin, or one more than the longest measured way, drops the slot;
//! - the write is served only when the trail, the counts, the depth, the call or `asserterror` it runs in, the FieldRef it
//!   writes through ([`Session::reach_operand_measured`]) and the buffer's fields each equal one of the measured ways
//!   ([`WAYS`], [`Session::measured_reach`]).
//!
//! That every builtin dispatch reaches the trail, and that every other op is a call (counted), an `asserterror` (counted
//! by its rollback and by the body count) or touches no session state, is held by tests: `exec::Op::session_effect`
//! (no catch-all arm), the dispatch test over every builtin id in `exec/builtin_log_tests.rs`, and the source scan in
//! al-test-cli `tests/dispatch_log_scan.rs`: `Session::note_dispatch` is the one caller of `Session::runner_log_op` and is
//! called at the listed dispatch sites only, and the run loop has one arm for each dispatch op and one call of each
//! dispatch function.
//!
//! Not counted, since none changes the RecordRef's buffer, the session or the last error without a builtin or a call: an
//! assignment of a variable (also one that copies the RecordRef or FieldRef handle; the write must still reach the slot's
//! own buffer), an assignment of a Record's field (`Row.N := 5` after `RR.GetTable(Row)` writes the Record, not the
//! RecordRef's copy: record/TestProbeRecordRefContracts.al:84-103), control flow, an argument expression with no call.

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
    /// `RR.Open(Table)` on a RecordRef never opened (:70-71 `control`, :104-115 `otherfield` and `samefield`;
    /// FvcIntegerIntoDateAssertError.al:46, corpus PR 1984).
    Opened,
    /// `RR.Open(Table)` on a RecordRef opened and closed before (1629 closes and opens again before each call,
    /// FvcTemporalIntoNumberPlaces.al:714-721).
    Reopened,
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

/// Which operand of the builtin running now `fieldref_reach` reads, as [`Session::reach_operand_measured`] classed it.
#[derive(Debug, Clone, Copy, PartialEq, Eq, Default)]
pub(crate) enum ReachOperand {
    /// Any operand no measured way names, and no builtin this module reads running.
    #[default]
    Other,
    /// The `FieldRef.Value` receiver is a parameter the routine got by `var` (`FR` of `TryInt(var FR: FieldRef; ...)`,
    /// FvcIntegerIntoDateRecordStates.al:39-47).
    VarParameter,
    /// The operand is a declared local variable of a codeunit procedure (`blob_transfer::measured_local`): the RecordRef of
    /// a `RecordRef.Open(Table)` (`RR` of :63, FvcTemporalIntoNumberPlaces.al:710 and :803, `RR0` of
    /// FvcIntegerIntoDateAssertError.al:34, corpus PR 1984), the RecordRef and the source of a `RecordRef.GetTable` (`RR`,
    /// and `Row`, `Fetched` or `V` of :60-66), the receiver of a `FieldRef.Value` (`FR0` of FvcIntegerIntoDateAssertError.al:37).
    DeclaredLocal,
}

/// The call a measured write runs in.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
enum WriteCall {
    /// A TryFunction of the same object whose result its caller uses, the one call since the state was built, made from the
    /// routine that built it with no more `asserterror` bodies running than when it built it, writing through the FieldRef
    /// parameter it got by `var` (FvcIntegerIntoDateRecordStates.al:39-47
    /// and :119 `Ok := TryInt(FR, Call, 1)`;
    /// FvcTemporalIntoNumberPlaces.al:694-702 and :718, :787-795 and :811).
    UsedTry,
    /// The write is the one statement of an `asserterror` in the `[Test]` method the test runner called, which opened the
    /// RecordRef with no `asserterror` running, no call made since, no TryFunction call running, through a declared local
    /// FieldRef (corpus PR 1984, FvcIntegerIntoDateAssertError.al:44-48, the writes at :48, :56, :64, :115, :123, :131, :182,
    /// :190, :198, :249, :257 and :265).
    OwnAssert,
}

/// The first write of a way that writes one field before the measured write.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
enum FirstWrite {
    /// `Other := RR.Field(2); Other.Value := 7;`: the Integer literal 7 by `:=` into a Normal Integer field
    /// outside the key (FvcIntegerIntoDateRecordStates.al:106-108 `otherfield`).
    IntegerSeven,
    /// `Other := RR.Field(5); Other.Value := 20260115D;`: the Date literal 2026-01-15 by `:=` into the Date field
    /// the measured write then writes (:112-114 `samefield`).
    DateSameField,
}

/// The record states a way was measured after.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
enum After {
    /// Every [`Reach`].
    AnyState,
    /// An Open of a RecordRef never opened ([`Reach::Opened`]): 1979's `otherfield` and `samefield` open the local `RR` of
    /// `Cell` (FvcIntegerIntoDateRecordStates.al:63, :104-115), 1984's cells each their own RecordRef (:34-36, :46).
    AFirstOpen,
}

impl After {
    fn admits(self, reach: Reach) -> bool {
        matches!((self, reach), (After::AnyState, _) | (After::AFirstOpen, Reach::Opened))
    }
}

/// A measured way from the Open or GetTable to the write: the builtins between, in order, by the id lowering gave each (so
/// the first write's operand and form are part of it: `FieldRef.ValueIntegerAssign#1` is `FR.Value := X` with `X` an Integer
/// literal, `FieldRef.ValueDateAssign#1` the same with a Date literal; `FR.Value(X)`, a variable or any other operand are
/// other ids, al-sema `Lowerer::fieldref_value_written_id`),
/// the call the write runs in, the first write, and the record states the cells took it after.
struct Way {
    steps: &'static [BuiltinId],
    call: WriteCall,
    first_write: Option<FirstWrite>,
    after: After,
}

/// The measured ways, each by equality: `FR := RR.Field(5); ClearLastError(); Ok := TryInt(FR, ...)` after every state
/// (FvcIntegerIntoDateRecordStates.al:116-119; FvcTemporalIntoNumberPlaces.al:716-718, :809-811); `otherfield` and
/// `samefield`, which write one field through another FieldRef first after an Open (:104-115); and the asserterror write
/// right after `FR := RR.Field(5)` on an Open (FvcIntegerIntoDateAssertError.al:46-48). `RecordRef.Field(Integer)` is
/// overload 2.
const WAYS: &[Way] = &[
    Way {
        steps: &[ids::RECORDREF_FIELD_2, ids::SYSTEM_CLEARLASTERROR_1],
        call: WriteCall::UsedTry,
        first_write: None,
        after: After::AnyState,
    },
    Way {
        steps: &[
            ids::RECORDREF_FIELD_2,
            ids::FIELDREF_VALUEINTEGERASSIGN_1,
            ids::RECORDREF_FIELD_2,
            ids::SYSTEM_CLEARLASTERROR_1,
        ],
        call: WriteCall::UsedTry,
        first_write: Some(FirstWrite::IntegerSeven),
        after: After::AFirstOpen,
    },
    Way {
        steps: &[
            ids::RECORDREF_FIELD_2,
            ids::FIELDREF_VALUEDATEASSIGN_1,
            ids::RECORDREF_FIELD_2,
            ids::SYSTEM_CLEARLASTERROR_1,
        ],
        call: WriteCall::UsedTry,
        first_write: Some(FirstWrite::DateSameField),
        after: After::AFirstOpen,
    },
    Way {
        steps: &[ids::RECORDREF_FIELD_2],
        call: WriteCall::OwnAssert,
        first_write: None,
        after: After::AFirstOpen,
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
    /// The `asserterror` bodies running when it was set.
    asserts: usize,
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

/// `RecordRef.Open(Table)` by table number, the overload every cell calls (`RR.Open(Database::"LT FVR Row")`,
/// FvcIntegerIntoDateRecordStates.al:70; FvcTemporalIntoNumberPlaces.al:714; FvcIntegerIntoDateAssertError.al:46).
fn open(id: BuiltinId) -> bool {
    id == ids::RECORDREF_OPEN_2
}

/// `RecordRef.GetTable` of a Record, or of a Variant (`RR.GetTable(V)`, FvcIntegerIntoDateRecordStates.al:74-78).
fn gettable(id: BuiltinId) -> bool {
    matches!(id, ids::RECORDREF_GETTABLE_1 | ids::RECORDREF_GETTABLEVARIANT_1)
}

/// The operand a compiled `RecordRef.GetTable` site keeps as written when it names a local (`exec/compile.rs` blanks
/// every other value operand), for [`Session::reach_operand_measured`].
pub(crate) fn gettable_operand(id: BuiltinId, args: &[crate::ir::Arg]) -> Option<crate::ir::Arg> {
    let a = args.first().filter(|_| gettable(id))?;
    local_operand(a).map(|_| a.clone())
}

/// An `asserterror` body that is one `FieldRef.Value` write and nothing else, as each cell of corpus PR 1984 writes it
/// (`asserterror FR0.Value(X);`, FvcIntegerIntoDateAssertError.al:48; `asserterror FR0.Value := X;`, :115). Lowering's
/// position markers are no statement.
pub(crate) fn lone_write(body: &[crate::ir::Stmt]) -> bool {
    use crate::ir::{Expr, Stmt};
    let mut real = body.iter().filter(|s| !matches!(s, Stmt::Pos(_)));
    matches!(
        (real.next(), real.next()),
        (Some(Stmt::Expr(Expr::Builtin { id, .. })), None) if id.written_base() == ids::FIELDREF_VALUE_1
    )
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
    /// For builtin `id` the frame `f` runs, which operand this module reads it has (`None`: it reads none):
    /// - the `receiver` of a `RecordRef.Open(Table)` is a declared local variable of a codeunit procedure, as `RR` of
    ///   FvcIntegerIntoDateRecordStates.al:63 is; for a `RecordRef.GetTable` the `receiver` and the source `first` both
    ///   are, as `RR` and `Row`, `Fetched` and `V` of :60-66 are: a parameter, a global, a return value or an expression is
    ///   [`ReachOperand::Other`];
    /// - the `receiver` of a `FieldRef.Value` call is a parameter the routine got by `var`, as `FR` of `TryInt(var FR:
    ///   FieldRef; ...)` is (:39-47), or a declared local variable of a codeunit procedure, as `FR0` of
    ///   FvcIntegerIntoDateAssertError.al:37 is: a global or a parameter passed by value is [`ReachOperand::Other`].
    pub(crate) fn reach_operand_measured(
        &self,
        id: BuiltinId,
        receiver: Option<&crate::ir::Arg>,
        first: Option<&crate::ir::Arg>,
        f: &crate::Frame,
    ) -> Option<ReachOperand> {
        let (open, gettable, value) = (open(id), gettable(id), id.written_base() == ids::FIELDREF_VALUE_1);
        (open || gettable || value).then_some(())?;
        let object = &self.engine.program.objects[f.object];
        let r = &object.routines[f.routine];
        let declared = |l: usize| {
            (
                crate::blob_transfer::measured_local(object.kind, r, l),
                l < r.locals.len(),
            ) == (true, true)
        };
        let var_param = |l: usize| (value, l < r.params, r.by_var.get(l)) == (true, true, Some(&true));
        let class = |a: Option<&crate::ir::Arg>| match a.and_then(local_operand) {
            Some(l) if var_param(l) => ReachOperand::VarParameter,
            Some(l) if declared(l) => ReachOperand::DeclaredLocal,
            _ => ReachOperand::Other,
        };
        Some(match (gettable, class(receiver)) {
            (true, ReachOperand::DeclaredLocal) => class(first),
            (true, _) => ReachOperand::Other,
            (false, operand) => operand,
        })
    }

    /// The way RecordRef `method` on `lib` with `args` reaches its buffer, worked out before it runs (`Session::recordref_op`
    /// sets the slot if it answers Ok): `Open(Table)` on a RecordRef that is not open (FvcIntegerIntoDateRecordStates.al:70-71;
    /// FvcTemporalIntoNumberPlaces.al:714-721 closes and opens again) and `GetTable(Row)` on one never opened (:72-103), on a
    /// RecordRef that is a declared local ([`Session::reach_operand_measured`]) of a procedure of a codeunit that is no
    /// trigger, as `Cell`, `CellsInt` and `CellsVar` are. `None` for every other method: the trail decides what it does to
    /// the slot.
    pub(crate) fn recordref_reach(&mut self, method: &str, lib: &Lib, args: &[Value]) -> Option<Reach> {
        let never_opened = match &*lib.borrow() {
            LibraryValue::Empty => Some(true),
            LibraryValue::ClosedRecordRef => Some(false),
            _ => None,
        };
        let reach = match (method, args.len(), never_opened) {
            ("Open", 1, Some(true)) => Some(Reach::Opened),
            ("Open", 1, Some(false)) => Some(Reach::Reopened),
            ("GetTable", 1, Some(true)) => self.gettable_reach(args),
            _ => None,
        }?;
        (self.reach_operand == ReachOperand::DeclaredLocal).then_some(())?;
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
                    Reach::Opened | Reach::Reopened => None,
                    _ => Some(rec.borrow().fields.to_vec()),
                },
                trail: [ids::FIELDREF_VALUE_1; TRAIL],
                len: 0,
                calls_made: self.calls_made,
                rollbacks: self.rollbacks,
                depth: self.call_stack.len(),
                asserts: self.tx.assert_frames.len(),
                object,
            });
    }

    /// AL code ran builtin `id` (`None`: a DotNet call, a subscriber) while the slot is set (`Session::note_dispatch`): it
    /// joins the trail by its own id; no builtin, or a step more than the longest measured way takes, drops the slot.
    pub(crate) fn fieldref_reach_step(&mut self, id: Option<BuiltinId>) {
        let keep = match (id, &mut self.fieldref_reach) {
            (Some(id), Some(slot)) if slot.len < TRAIL => {
                slot.trail[slot.len] = id;
                slot.len += 1;
                true
            }
            _ => false,
        };
        if !keep {
            self.fieldref_reach = None;
        }
    }

    /// The way `RecordRef.GetTable(args[0])` reaches its buffer, when the source (a variable of the calling routine's `var`
    /// section, [`Session::recordref_reach`] checks) holds a Record in a measured state; no other source is. Through a
    /// Variant only the never-used state was measured (FvcIntegerIntoDateRecordStates.al:74-78 `gettable_var`); a Variant that
    /// holds a RecordRef is no Record.
    fn gettable_reach(&mut self, args: &[Value]) -> Option<Reach> {
        let Some(Value::Record(src)) = args.first() else {
            return None;
        };
        let through_variant = self.variant_refs.get_table;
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
        matches!((through_variant, reach), (false, _) | (true, Reach::GetTableNeverUsed)).then_some(reach)
    }

    /// The measured record state a `FieldRef.Value` write into the field at `pos` of `rec` goes into: the slot holds `rec`
    /// itself, its trail is one of the [`WAYS`] and then this write, the write runs in that way's call or `asserterror`,
    /// nothing rolled back, `rec` is a non-temporary record of the probes' kind of table with no company named, the field is
    /// outside the primary key, and the buffer's fields are as the slot found them, or, for a way with a first write, differ
    /// in exactly the field and value that write measured. `None` for every other record.
    pub(crate) fn measured_reach(&mut self, rec: &Rec, t: &TableDef, pos: usize) -> Option<MeasuredReach> {
        let slot = self.fieldref_reach.as_ref()?;
        let same = std::ptr::eq(slot.rec.as_ptr(), Rc::as_ptr(rec)) && slot.rec.upgrade().is_some();
        let (write, before) = slot.trail[..slot.len].split_last()?;
        let way = WAYS.iter().find(|w| {
            (same, write.written_base(), w.steps) == (true, ids::FIELDREF_VALUE_1, before) && w.after.admits(slot.reach)
        })?;
        self.write_call_measured(way.call, slot).then_some(())?;
        let (reach, then, rollbacks) = (slot.reach, slot.fields.clone(), self.rollbacks == slot.rollbacks);
        let then = then.unwrap_or_else(|| self.initial_fields(rec.borrow().table as usize).to_vec());
        let now = rec.borrow();
        let kind = (now.temporary, now.company.is_none(), measured_table(t)) == (false, true, true);
        let fields = match (way.first_write, changed(t, &now.fields, &then).as_slice()) {
            (None, []) => true,
            (Some(FirstWrite::IntegerSeven), [p]) => {
                (plain_integer_field(t, *p), matches!(now.fields[*p], Value::Integer(7))) == (true, true)
            }
            (Some(FirstWrite::DateSameField), [p]) => {
                let day = al_builtins::format::day_from_civil(2026, 1, 15);
                (*p, matches!(now.fields[*p], Value::Date(d, false) if d == day)) == (pos, true)
            }
            _ => false,
        };
        let measured = (rollbacks, kind, fields, t.keys[0].contains(&pos)) == (true, true, true, false);
        // 1629 measured an Open (again after a Close, FvcTemporalIntoNumberPlaces.al:707-723) with no first write; a first
        // write on a first Open is 1979's state; 1984 measured the asserterror write on a first Open.
        measured.then_some(match (way.call, reach, way.first_write) {
            (WriteCall::OwnAssert, ..) => MeasuredReach::AssertErrorOpened,
            (WriteCall::UsedTry, Reach::Opened | Reach::Reopened, None) => MeasuredReach::Opened,
            (WriteCall::UsedTry, ..) => MeasuredReach::RecordState1979,
        })
    }

    /// The write runs in the call or `asserterror` way `call` names, relative to `slot` (see [`WriteCall`]).
    fn write_call_measured(&self, call: WriteCall, slot: &ReachSlot) -> bool {
        let now = (self.call_stack.len(), self.calls_made, self.frames.last().copied());
        match call {
            WriteCall::UsedTry => {
                (
                    now,
                    self.tx.assert_frames.len(),
                    self.in_own_used_try(),
                    self.reach_operand,
                ) == (
                    (slot.depth + 1, slot.calls_made + 1, Some(slot.object)),
                    slot.asserts,
                    true,
                    ReachOperand::VarParameter,
                )
            }
            WriteCall::OwnAssert => {
                let test_method = self
                    .call_stack
                    .last()
                    .is_some_and(|c| self.is_test_method(slot.object, c.routine));
                (
                    now,
                    (slot.depth, slot.asserts),
                    (
                        self.tx.assert_frames.len(),
                        self.tx.assert_frames.last().copied(),
                        self.lone_assert,
                    ),
                    (test_method, self.tx.used_tries.is_empty()),
                    self.reach_operand,
                ) == (
                    (slot.depth, slot.calls_made, Some(slot.object)),
                    (self.test_frame_base() + 1, 0),
                    (1, Some(slot.depth), Some(1)),
                    (true, true),
                    ReachOperand::DeclaredLocal,
                )
            }
        }
    }
}
