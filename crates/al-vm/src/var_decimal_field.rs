//! A record field handed to a `var` parameter ([`Bound`], `Frame::bound_fields`): on BC the parameter is the field, so a write
//! to the parameter is a write to the record at that moment.
//!
//! The record's mark (al-runner issue 10002, assumption `load-fields-written`, corpus pull request 2606): each write marks
//! the record behind the parameter (`AreFieldsLoaded` answers true from there, also inside the callee and when the call fails
//! after it); a callee that writes nothing leaves no mark. The one fn is [`note_param_written`].
//!
//! The range of a Decimal field (al-runner issues 9548 and 9414): BC checks the field's range at each write to a `var` Decimal
//! parameter inside the callee, so the field keeps the value it had before that write, also when the callee sets an in-range
//! value later. The value rule and which writes a cell of the pinned corpus shows are al-builtins
//! `ops/decimal_overflow/field_range.rs`'s, writer `FieldWrite::VarArgument`; this module owns the binding.
//!
//! Parts, one per site:
//! - [`store_kind`] (the compiler, `exec/compile.rs`): which write a `:=` to a `var` Decimal parameter is; it goes through
//!   `AuxSite::VarParam`. A write to a `var` parameter of another type only notes the write.
//! - [`Session::bound_fields_of`] (called by `finish_call`): which parameters of the callee are bound to a field; it goes to the
//!   callee's `Frame::bound_fields`, or to the subscribers of a publisher ([`Session::subscriber_bound_fields`]).
//! - [`Session::var_param_store`] (`AuxSite::VarParam`), [`Session::loop_value`] and [`Session::get_into_field`] (`List.Get`
//!   and `Dictionary.Get`, also straight into a field): the value goes to the field range rule before it is stored.
//! - Every write marks the parameter written ([`BoundParam::written`]): a write after it is one no cell of the pinned corpus has.

use crate::{Frame, Session};
use al_builtins::builtin_id::BuiltinId;
use al_builtins::native::Signal;
use al_builtins::ops::{self, FieldProperty, FieldRecord, FieldWrite, VarStore, WrittenField};
use al_builtins::value::{RtType, Value};
use al_ir as ir;
use std::cell::{Cell, RefCell};
use std::rc::{Rc, Weak};

/// The record behind a bound parameter. Not counted as a holder of it: other code asks how many hold a record.
type BoundRecord = Weak<RefCell<al_builtins::value::RecordState>>;

/// Whether a call to routine `r` may bind a field (`RoutineFacts::binds_fields`): a procedure (`is_trigger` false) that
/// declares a `var` parameter a field can be handed to ([`field_type`]). Calls to any other routine skip
/// [`Session::bound_fields_of`].
pub(crate) fn may_bind_fields(r: &ir::Routine) -> bool {
    !r.is_trigger && (r.locals.iter().zip(&r.by_var).take(r.params)).any(|(l, v)| *v && field_type(&l.ty))
}

/// Whether a table field can have type `ty` and be handed to a `var` parameter of it.
pub(crate) fn field_type(ty: &RtType) -> bool {
    use RtType as T;
    matches!(
        ty,
        T::Boolean
            | T::Integer
            | T::BigInteger
            | T::Decimal
            | T::Text(_)
            | T::Code(_)
            | T::Date
            | T::Time
            | T::DateTime
            | T::Duration
            | T::Guid
            | T::DateFormula
            | T::Option(_)
            | T::Enum(_)
            | T::Library(al_builtins::library_kind::LibraryKind::RecordId)
    )
}

/// The attributes of a callee a cell has: none (`SetTo`, `LT DOX Setter`, table 73112 `SetAmount`), `TryFunction`
/// (`TrySetTo`) or `IntegrationEvent` (`OnSet`, `OnSetBack`; its arguments are [`Session::publisher_bound_fields`]'s).
const CALLEE_ATTRIBUTES: &[&str] = &["TryFunction", "IntegrationEvent"];

/// The attributes of a caller a cell has: none (`PlainCaller`, `PassOn`, `Cell`, `DiscardCell`, `AsserterrorCell`),
/// `TryFunction` (`TryVar`) or `Test` (codeunit 73116 `Reporter_AsserterrorSetPastAndBack`).
const CALLER_ATTRIBUTES: &[&str] = &["TryFunction", "Test"];

/// Whether routine `r` has no attribute, or exactly one, named one of `names`.
fn only_attribute(r: &ir::Routine, names: &[&str]) -> bool {
    match r.attributes.as_slice() {
        [] => true,
        [a] => names.iter().any(|n| a.name.eq_ignore_ascii_case(n)),
        _ => false,
    }
}

/// The write `:=` of the right side `e` to `var` Decimal parameter `i` is, as the cells of codeunit 73113 tell writes apart: a
/// by-value Decimal parameter (`SetTo`, `X := V`), a Decimal literal (`SetPastAndBack`), `X + V` (`AddTo`, `X += V`) and
/// `V * 10` (`SetTimes10`), `V` a by-value Decimal parameter; `Other` for any other right side.
pub(crate) fn store_kind(i: usize, e: &ir::Expr, locals_ty: &[RtType], params: usize, by_var: &[bool]) -> VarStore {
    let by_value = |e: &ir::Expr| {
        matches!(bare(e), ir::Expr::Load(ir::Place::Local(j))
            if *j < params && by_var.get(*j) == Some(&false) && matches!(locals_ty.get(*j), Some(RtType::Decimal)))
    };
    match bare(e) {
        ir::Expr::Const(ir::Const::Decimal(_)) => VarStore::Literal,
        e if by_value(e) => VarStore::Param,
        ir::Expr::Binary(ir::BinOp::Add, a, b)
            if matches!(bare(a), ir::Expr::Load(ir::Place::Local(j)) if *j == i) && by_value(b) =>
        {
            VarStore::Add
        }
        ir::Expr::Binary(ir::BinOp::Mul, a, b)
            if by_value(a) && matches!(bare(b), ir::Expr::Const(ir::Const::Integer(10))) =>
        {
            VarStore::Product
        }
        _ => VarStore::Other,
    }
}

/// `e` without the conversions around it.
fn bare(mut e: &ir::Expr) -> &ir::Expr {
    while let ir::Expr::Convert(_, x) = e {
        e = x;
    }
    e
}

/// The parameters of a call bound to a record field (`Frame::bound_fields`): the first, and the others of a call that binds
/// more than one.
#[derive(Debug)]
pub(crate) struct Bound(BoundParam, Vec<BoundParam>);

#[derive(Debug)]
struct BoundParam {
    /// The parameter's slot.
    slot: usize,
    /// The record of the field.
    record: BoundRecord,
    /// The record had no write mark at the call: a write marks it.
    unmarked: bool,
    /// The field, when it is a Decimal one.
    decimal: Option<BoundField>,
    /// The parameter was written, or handed on by `var`, after it was bound.
    written: Cell<bool>,
}

/// A Decimal field behind a parameter. What the range rule asks about it ([`Session::written_field`]) is looked up only for a
/// value past the range.
#[derive(Debug, Clone, Copy)]
struct BoundField {
    /// Its position in the record.
    pos: usize,
    /// `WrittenField::route_pinned`.
    route: bool,
}

impl Bound {
    fn get(&self, slot: usize) -> Option<&BoundParam> {
        std::iter::once(&self.0).chain(&self.1).find(|p| p.slot == slot)
    }

    /// The record behind parameter `slot`, when a write has to mark it.
    fn record(&self, slot: usize) -> Option<&BoundRecord> {
        self.get(slot).filter(|p| p.unmarked).map(|p| &p.record)
    }

    /// Parameter `slot` was written.
    fn mark(&self, slot: usize) {
        if let Some(p) = self.get(slot) {
            p.written.set(true);
        }
    }

    /// Adds `param` to `bound`; nothing without a record to mark and a Decimal field.
    fn bind(bound: &mut Option<Box<Bound>>, param: BoundParam) {
        if !param.unmarked && param.decimal.is_none() {
            return;
        }
        match bound {
            Some(b) => b.1.push(param),
            None => *bound = Some(Box::new(Bound(param, Vec::new()))),
        }
    }
}

impl BoundParam {
    /// This parameter handed on to parameter `slot` of another routine; `decimal` as [`Self::field`] gives it.
    fn handed_on(&self, slot: usize, decimal: Option<BoundField>) -> BoundParam {
        BoundParam {
            slot,
            record: self.record.clone(),
            unmarked: self.unmarked,
            decimal,
            written: Cell::new(false),
        }
    }

    /// The Decimal field behind the parameter, for the next write to it; `route` says whether a cell has what the
    /// parameter goes through next.
    fn field(&self, route: bool) -> Option<BoundField> {
        self.decimal.map(|field| BoundField {
            route: field.route && !self.written.get() && route,
            ..field
        })
    }
}

/// Marks each parameter of frame `f` that `args` of a call hand on by reference written, as the call writes them back
/// (`Session::write_backs`): the callee may have written them. The record behind each got its mark in the callee, which was
/// bound to it too, or none.
pub(crate) fn mark_written_back(f: &Frame, args: &[ir::Arg]) {
    let Some(bound) = f.bound_fields.as_deref() else {
        return;
    };
    for a in args {
        if let ir::Arg::Ref(ir::Place::Local(i)) = a {
            bound.mark(*i);
        }
    }
}

/// Notes a write to the parameter of frame `f` that `place` names. The one note of every by-reference write of a native pass
/// (`Session::note_by_ref_write`: a builtin's operands and receiver, a DotNet member's `var` arguments).
pub(crate) fn mark_place_written(f: &Frame, place: &ir::Place) {
    if let ir::Place::Local(i) = place {
        note_param_written(f, *i);
    }
}

/// AL code wrote parameter `i` of frame `f`: the parameter is marked written ([`Bound::mark`]), and the record behind it, as an
/// assignment to the field itself does (`load-fields-written`: also with the value the field has).
fn note_param_written(f: &Frame, i: usize) {
    let Some(bound) = f.bound_fields.as_deref() else {
        return;
    };
    bound.mark(i);
    if let Some(record) = bound.record(i).and_then(Weak::upgrade) {
        let mut record = record.borrow_mut();
        crate::partial::note_buffer_write(&mut record);
        record.assigned = true;
    }
}

/// Whether the call of builtin `id` that answered `ret` left its by-reference operand as it was: a form of `Evaluate`,
/// `List.Get` or `Dictionary.Get` that answers false (`load-fields-written`; an `InStream.ReadText` at the end of the stream
/// does write).
pub(crate) fn answered_without_store(id: BuiltinId, ret: &Value) -> bool {
    use al_builtins::builtin_id::ids;
    matches!(ret, Value::Boolean(false))
        && matches!(
            id,
            ids::SYSTEM_EVALUATE_1
                | ids::SYSTEM_EVALUATEBOOLEANVARIABLE_1
                | ids::SYSTEM_EVALUATEBOUNDED_1
                | ids::SYSTEM_EVALUATEDATEVARIABLE_1
                | ids::SYSTEM_EVALUATEENUMFIELD_1
                | ids::SYSTEM_EVALUATEENUMTARGET_1
                | ids::SYSTEM_EVALUATEENUMVARIABLE_1
                | ids::SYSTEM_EVALUATEISOLATIONLEVELVARIABLE_1
                | ids::SYSTEM_EVALUATELOCALVARIABLE_1
                | ids::SYSTEM_EVALUATEMEMBERLESSVAROPTION_1
                | ids::SYSTEM_EVALUATEMEMBERLESSVAROPTIONELEMENT_1
                | ids::SYSTEM_EVALUATEOPTIONFIELD_1
                | ids::SYSTEM_EVALUATEVARIABLEOPTION_1
                | ids::LIST_GET_2
                | ids::DICTIONARY_GET_2
        )
}

/// The value of a field a builtin is called on, to compare with what it hands back: every instance builtin takes its
/// receiver by place, so a receiver it left as it was is not written (`load-fields-written`). None for a Blob: BC
/// counts every Blob method as a write, and its buffer is shared, so it cannot be compared.
pub(crate) fn field_receiver_before(receiver: Option<&ir::Arg>, recv: Option<&Value>) -> Option<Value> {
    match (receiver, recv) {
        (Some(ir::Arg::Ref(ir::Place::Field(..))), Some(v)) if !matches!(v, Value::Blob(_)) => Some(v.clone()),
        _ => None,
    }
}

/// The property `name = value`, the only one of a Decimal field, as a cell of the pinned corpus has it (tables 73112 and 73117).
fn one_property(name: &str, value: &str) -> FieldProperty {
    let is = |n: &str| name.eq_ignore_ascii_case(n);
    let has = |v: &str| value.chars().filter(|c| !c.is_whitespace()).eq(v.chars());
    if is("Caption") {
        FieldProperty::Caption
    } else if is("MaxValue") && has("100") {
        FieldProperty::MaxValue100
    } else if is("MinValue") && has("-100") {
        FieldProperty::MinValueNeg100
    } else if is("DecimalPlaces") && (has("0:2") || has("2:5")) {
        FieldProperty::DecimalPlaces
    } else {
        FieldProperty::Other
    }
}

impl Session {
    /// The bindings `finish_call` left for the frame of a routine that may bind fields; none for any other routine.
    pub(crate) fn take_bound_fields(&mut self, wanted: bool) -> Option<Box<Bound>> {
        if wanted {
            self.events.next_bound_fields.take()
        } else {
            None
        }
    }

    /// The parameters of routine `callee` that `args` (their values `values`) of the calling frame `f` bind to a record field
    /// ([`Bound`]): the argument is a field of a record in any place, or a parameter of the caller that is bound itself. A
    /// record that has its write mark already needs no binding for it.
    pub(crate) fn bound_fields_of(
        &mut self,
        (object, routine): (usize, usize),
        args: &[ir::Arg],
        values: &[Value],
        try_call: bool,
        f: &mut Frame,
    ) -> Result<Option<Box<Bound>>, Signal> {
        // Only a field argument, or a parameter of a frame with bindings, can bind: every other call leaves at once.
        let may_bind = args.iter().any(|a| match a {
            ir::Arg::Ref(ir::Place::Field(..)) => true,
            ir::Arg::Ref(ir::Place::Local(_)) => f.bound_fields.is_some(),
            _ => false,
        });
        if !may_bind {
            return Ok(None);
        }
        let route = !try_call && self.route_pinned((object, routine), f);
        let mut bound = None;
        for (i, a) in args.iter().enumerate() {
            let callee = &self.engine.program.objects[object].routines[routine];
            if callee.by_var.get(i) != Some(&true) {
                continue;
            }
            let decimal =
                matches!(callee.locals[i].ty, RtType::Decimal) && matches!(values.get(i), Some(Value::Decimal(_)));
            match a {
                ir::Arg::Ref(ir::Place::Field(base, pos)) => {
                    let Value::Record(rc) = self.read(base, f)? else {
                        continue;
                    };
                    let param = BoundParam {
                        slot: i,
                        record: Rc::downgrade(&rc),
                        unmarked: !rc.borrow().load.write_mark.written(),
                        decimal: decimal.then(|| BoundField {
                            pos: *pos,
                            route: route && self.record_variable(base, f),
                        }),
                        written: Cell::new(false),
                    };
                    Bound::bind(&mut bound, param);
                }
                ir::Arg::Ref(ir::Place::Local(j)) => {
                    if let Some(p) = f.bound_fields.as_deref().and_then(|b| b.get(*j)) {
                        Bound::bind(&mut bound, p.handed_on(i, p.field(route).filter(|_| decimal)));
                    }
                }
                _ => {}
            }
        }
        Ok(bound)
    }

    /// Whether a cell of the pinned corpus hands a field on as this call does (DecimalOverflowMore.al codeunit 73113 `TryVar`,
    /// `PlainCaller`, `PassOn`, the callers `Cell`, `GlobalRowCell`, `VarRowCell`, `DiscardCell`, `AsserterrorCell`, and
    /// codeunit 73116): the caller is a procedure of a codeunit with the attributes of [`CALLER_ATTRIBUTES`]; the callee a
    /// procedure of a codeunit (its own, another, through an interface, a TryFunction called as a statement:
    /// `field_trycallee_1e16`; an event publisher) or of a table, with the attributes of [`CALLEE_ATTRIBUTES`].
    fn route_pinned(&self, (object, routine): (usize, usize), f: &Frame) -> bool {
        let program = &self.engine.program;
        let callee = &program.objects[object];
        self.pinned_caller(f)
            && matches!(callee.kind, ir::ObjKind::Codeunit | ir::ObjKind::Table)
            && only_attribute(&callee.routines[routine], CALLEE_ATTRIBUTES)
    }

    /// Whether the running routine is a procedure of a codeunit with the attributes of [`CALLER_ATTRIBUTES`].
    fn pinned_caller(&self, f: &Frame) -> bool {
        let caller = &self.engine.program.objects[f.object];
        let routine = &caller.routines[f.routine];
        caller.kind == ir::ObjKind::Codeunit && !routine.is_trigger && only_attribute(routine, CALLER_ATTRIBUTES)
    }

    /// Whether a cell of the pinned corpus assigns to a field of the record `place` as the running routine does: a Record variable
    /// of a codeunit procedure, but no global one (the cells hand a global record's field on by `var` only).
    pub(crate) fn pinned_holder(&self, place: &ir::Place, f: &Frame) -> bool {
        self.pinned_caller(f) && !matches!(place, ir::Place::Global(_)) && self.record_variable(place, f)
    }

    /// Whether `place` is a Record variable of the caller as the cells have it: of its `var` section, a global, or a `var`
    /// parameter (`LRow`, `GRow`, `Row` of `TryVar` and `VarRowCell`).
    fn record_variable(&self, place: &ir::Place, f: &Frame) -> bool {
        let r = &self.engine.program.objects[f.object].routines[f.routine];
        match *place {
            // Parameters, then the named return value, then the `var` section (`ir::Routine::locals`).
            ir::Place::Local(j) if j < r.params => r.by_var.get(j) == Some(&true),
            ir::Place::Local(j) => j >= r.params + usize::from(r.ret_local.is_some()),
            ir::Place::Global(_) => true,
            _ => false,
        }
    }

    /// Field `pos` of record `r` as the field range rule tells fields apart (`ops::field_write_range`); the writer says whether
    /// its route is pinned.
    pub(crate) fn written_field(&self, r: &al_builtins::value::RecordState, pos: usize) -> WrittenField {
        let object = r.table as usize;
        let field = (self.engine.program.objects[object].table.as_ref()).and_then(|t| t.fields.get(pos));
        let property = match field {
            Some(field) if field.stored && !field.flow_filter && field.declared_in == Some(r.table) => {
                match field.properties.as_slice() {
                    [] => FieldProperty::None,
                    [(name, value)] => one_property(name, value),
                    _ => FieldProperty::Other,
                }
            }
            _ => FieldProperty::Other,
        };
        let record = match &self.engine.object_facts[object].table_type {
            Some(ir::TableType::Temporary) => FieldRecord::TemporaryTable,
            _ if r.temporary => FieldRecord::TemporaryVariable,
            _ => FieldRecord::Normal,
        };
        WrittenField {
            record,
            property,
            route_pinned: false,
        }
    }

    /// The bound parameters `publisher` of a publisher call ([`Session::bound_fields_of`]) that reach its subscribers
    /// (`publish`). A cell of the pinned corpus has only an `IntegrationEvent(false, false)` of a codeunit
    /// (DecimalOverflowMore.al codeunit 73113 `OnSet`, `OnSetBack`; `field_event_1e16`, `field_event_back`).
    pub(crate) fn publisher_bound_fields(
        &self,
        publisher: Option<Box<Bound>>,
        event: &crate::events::Publisher,
    ) -> Option<Box<Bound>> {
        let pinned = event.kind == crate::events::EventKind::Integration
            && self.engine.program.objects[event.object].kind == ir::ObjKind::Codeunit
            && !event.include_sender
            && !event.global_var_access
            && !event.isolated;
        let mut publisher = publisher?;
        let Bound(first, more) = &mut *publisher;
        for p in std::iter::once(first).chain(more) {
            p.decimal = p.field(pinned);
        }
        Some(publisher)
    }

    /// The bindings of the parameters of subscriber `subscriber` of a raise whose bound publisher parameters are `publisher`
    /// ([`Session::publisher_bound_fields`]); `map` gives the publisher parameter of each subscriber parameter. A cell of the
    /// pinned corpus has a subscriber in a codeunit, with the one attribute `EventSubscriber` (codeunit 73115, one subscriber
    /// per event). Called for every subscriber of the raise: each publisher parameter it reaches is marked written (the
    /// subscriber may write it).
    pub(crate) fn subscriber_bound_fields(
        &self,
        publisher: Option<&Bound>,
        subscriber: (usize, usize),
        map: &[Option<usize>],
    ) -> Option<Box<Bound>> {
        let publisher = publisher?;
        let program = &self.engine.program;
        let r = &program.objects[subscriber.0].routines[subscriber.1];
        let binds = self.engine.routine_facts(subscriber.0, subscriber.1).binds_fields;
        let pinned =
            program.objects[subscriber.0].kind == ir::ObjKind::Codeunit && only_attribute(r, &["EventSubscriber"]);
        let mut bound = None;
        for (i, m) in map.iter().enumerate() {
            if let Some(p) = m.and_then(|j| publisher.get(j))
                && binds
                && r.by_var.get(i) == Some(&true)
            {
                let decimal = p.field(pinned).filter(|_| matches!(r.locals[i].ty, RtType::Decimal));
                Bound::bind(&mut bound, p.handed_on(i, decimal));
            }
        }
        for j in map.iter().flatten() {
            publisher.mark(*j);
        }
        bound
    }

    /// `AuxSite::VarParam`: the value `v` stored into `var` parameter `i` by the write `store` (`Some`: a write to a Decimal one,
    /// before the store; `None`: any other write). On a parameter bound to a Decimal field the field range rule decides before
    /// the parameter holds the value (`ops::field_write_range`, writer `FieldWrite::VarArgument`).
    pub(crate) fn var_param_store(&self, f: &Frame, i: u16, store: Option<VarStore>, v: &Value) -> Result<(), Signal> {
        let i = usize::from(i);
        if let (Some(store), Value::Decimal(d)) = (store, v) {
            self.param_range(f, i, *d, store)?;
        }
        note_param_written(f, i);
        Ok(())
    }

    /// The range check of the write `store` putting `d` into parameter `slot` of frame `f`, when it is bound to a Decimal field.
    fn param_range(&self, f: &Frame, slot: usize, d: rust_decimal::Decimal, store: VarStore) -> Result<(), Signal> {
        let Some(param) = f.bound_fields.as_deref().and_then(|b| b.get(slot)) else {
            return Ok(());
        };
        let Some(field) = param.field(true) else {
            return Ok(());
        };
        ops::field_write_range(d, FieldWrite::VarArgument(store), self.global_language(), || {
            match param.record.upgrade() {
                Some(record) => WrittenField {
                    route_pinned: field.route,
                    ..self.written_field(&record.borrow(), field.pos)
                },
                // The record is gone: no cell has that.
                None => WrittenField {
                    record: FieldRecord::Normal,
                    property: FieldProperty::Other,
                    route_pinned: false,
                },
            }
        })
    }

    /// The value `v` a loop is about to put into its variable `place`, the item of a `foreach` or the start value or a step of a
    /// `for`: into a Decimal field, or a `var` parameter bound to one, it is checked as a `:=` is. (A `foreach` has no field as
    /// its variable: AL0104.)
    pub(crate) fn loop_value(&mut self, place: &ir::Place, v: &Value, f: &mut Frame) -> Result<(), Signal> {
        let Value::Decimal(d) = v else { return Ok(()) };
        if !ops::past_field_range(d) {
            return Ok(());
        }
        match place {
            ir::Place::Local(i) => self.param_range(f, *i, *d, VarStore::Other),
            ir::Place::Field(base, pos) => match self.read(base, f)? {
                Value::Record(rc) => self.decimal_field_range(&rc, *pos, *d, FieldWrite::Other, || false),
                _ => Ok(()),
            },
            _ => Ok(()),
        }
    }

    /// What builtin `id` answers after it left `values` in its operands `args`, before they are written back. `List.Get` and
    /// `Dictionary.Get` into a record field, or into a `var` parameter bound to one, write the field: a value past the range
    /// raises, or with the result used is the last error and the call answers false (assumption `decimal-field-write-range`).
    /// A cell of the pinned corpus has `L.Get(1, X)` as a statement into a parameter (codeunit 73113 `ListGet`,
    /// `field_listget_1e16`, `field_listget_back`). Any other builtin, or another operand, answers `ret`.
    pub(crate) fn get_into_field(
        &mut self,
        id: BuiltinId,
        args: &[ir::Arg],
        values: &[Value],
        ret: Value,
        ret_used: bool,
        f: &mut Frame,
    ) -> Result<Value, Signal> {
        use al_builtins::builtin_id::ids;
        if !matches!(id, ids::LIST_GET_2 | ids::DICTIONARY_GET_2) {
            return Ok(ret);
        }
        let (Some(ir::Arg::Ref(place)), Some(Value::Decimal(d))) = (args.get(1), values.get(1)) else {
            return Ok(ret);
        };
        if !ops::past_field_range(d) || matches!(ret, Value::Boolean(false)) {
            return Ok(ret);
        }
        // The site's value arguments are blanked (`BuiltinSite::args`): the index is the value the call read.
        let pinned = id == ids::LIST_GET_2 && !ret_used && matches!(values.first(), Some(Value::Integer(1)));
        let store = if pinned { VarStore::ListGet } else { VarStore::Other };
        let Some(checked) = self.field_write_of_builtin(place, *d, store, f).transpose() else {
            return Ok(ret);
        };
        match checked {
            Err(Signal::Error(e)) if ret_used => {
                self.set_last_error_of_builtin(*e);
                Ok(Value::Boolean(false))
            }
            checked => checked.map(|()| ret),
        }
    }

    /// `List.Set(I, New, Old)` and `Dictionary.Set(K, New, Old)` with a record field, or a `var` parameter bound to one, as `Old`
    /// write the old value to the field: one past the range raises before anything is set. `List.Set` with the result used
    /// answers false instead, as `List.Get` does, and `Dictionary.Set` raises in both forms (assumption
    /// `decimal-field-write-range`; corpus PR 2896 `Direct_ListSetOldValue_PastRange`, `Direct_DictionarySetOldValue_PastRange`,
    /// `Var_ListAndDictionarySetOldValue_PastRange`). `None`: the call goes on.
    pub(crate) fn old_value_into_field(
        &mut self,
        id: BuiltinId,
        args: &[ir::Arg],
        recv: Option<&Value>,
        values: &[Value],
        ret_used: bool,
        f: &mut Frame,
    ) -> Option<Result<Value, Signal>> {
        use al_builtins::builtin_id::ids;
        if !matches!(id, ids::LIST_SET_2 | ids::DICTIONARY_SET_2) {
            return None;
        }
        let Some(ir::Arg::Ref(place)) = args.get(2) else {
            return None;
        };
        let old = al_builtins::collections::held_decimal(recv?, values.first()?).filter(ops::past_field_range)?;
        match self
            .field_write_of_builtin(place, old, VarStore::Other, f)
            .transpose()?
        {
            Err(Signal::Error(e)) if ret_used && id == ids::LIST_SET_2 => {
                self.set_last_error_of_builtin(*e);
                Some(Ok(Value::Boolean(false)))
            }
            Err(e) => Some(Err(e)),
            Ok(()) => None,
        }
    }

    /// The range check of a builtin that writes `d` to `place`: a record field or a bound `var` parameter (`store`). `None`: any
    /// other place, which has no range.
    fn field_write_of_builtin(
        &mut self,
        place: &ir::Place,
        d: rust_decimal::Decimal,
        store: VarStore,
        f: &mut Frame,
    ) -> Result<Option<()>, Signal> {
        match place {
            ir::Place::Field(base, pos) => match self.read(base, f)? {
                Value::Record(rc) => self
                    .decimal_field_range(&rc, *pos, d, FieldWrite::Other, || false)
                    .map(Some),
                _ => Ok(None),
            },
            ir::Place::Local(i) => self.param_range(f, *i, d, store).map(Some),
            _ => Ok(None),
        }
    }

    /// The by-reference operands of a builtin that stored nothing in them ([`answered_without_store`]): those of `args` still to
    /// write back. A field, or a parameter in a frame with bindings, is not written back: the record gets no mark. The Decimal
    /// rule counts the parameter as written.
    pub(crate) fn unstored_operands<'a>(
        &mut self,
        args: &'a [ir::Arg],
        f: &mut Frame,
    ) -> Result<&'a [ir::Arg], Signal> {
        for a in args {
            match a {
                ir::Arg::Ref(p @ ir::Place::Field(base, _)) => {
                    self.note_by_ref_write(p, f)?;
                    if let Value::Record(rc) = self.read(base, f)? {
                        rc.borrow_mut().load.write_mark.handed_back();
                    }
                }
                ir::Arg::Ref(ir::Place::Local(i)) if f.bound_fields.is_some() => {
                    if let Some(rc) = f.bound_fields.as_deref().and_then(|b| b.record(*i)?.upgrade()) {
                        rc.borrow_mut().load.write_mark.handed_back();
                    }
                    mark_written_back(f, args)
                }
                _ => continue,
            }
            return Ok(&[]);
        }
        Ok(args)
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    /// The id lowering picks for an Enum target of another kind stores nothing when it answers false, as `Evaluate` does:
    /// the target may be a `var` parameter bound to a record field.
    #[test]
    fn an_enum_target_evaluate_that_answers_false_stored_nothing() {
        use al_builtins::builtin_id::ids;
        let answered_false = Value::Boolean(false);
        assert!(answered_without_store(
            ids::SYSTEM_EVALUATEENUMTARGET_1,
            &answered_false
        ));
    }
}
