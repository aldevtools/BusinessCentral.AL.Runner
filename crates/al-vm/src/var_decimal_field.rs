//! A Decimal field handed to a `var` Decimal parameter (al-runner issue 9548): BC checks the field's range at each write to
//! the parameter inside the callee, so the field keeps its value even when the callee sets an in-range value later.
//! Assumption `decimal-var-field-range` (corpus pull request 1669, merged as cd48874a, not yet in the pin:
//! tests/al-language/types/decimal-integer/DecimalOverflowMore.al, VarArgument_Cells, table 73112 and codeunits 73113-73116).
//! The value rule (which writes, record kinds and values raise) is al-builtins `ops/decimal_overflow/field_range.rs`'s,
//! writer `FieldWrite::VarArgument`; this module owns the binding. Every other shape keeps main's store.
//!
//! Parts, one per site:
//! - [`checked_store`] (the compiler, `exec/compile.rs`): which `:=` to a `var` Decimal parameter gets `AuxSite::VarDecimal`,
//!   and as which write; every other one keeps the typed store.
//! - [`Session::decimal_fields_of`] (called by `finish_call`): which parameters of the callee are bound to a field, and the
//!   field's value each was bound to ([`Bound`]); it goes to the callee's `Frame::decimal_fields`, or to the subscribers of a
//!   publisher ([`Session::subscriber_decimal_fields`]).
//! - [`Session::var_decimal_store`] (`AuxSite::VarDecimal`) and [`Session::var_decimal_builtin_back`] (a builtin's
//!   write-back): on a bound parameter not written since it was bound the value goes to the field range rule before the
//!   parameter holds it. In every cell the raising write is the first write to the parameter. Every write marks the
//!   parameter written ([`Bound::mark`]): each `:=` and loop variable of a `var` Decimal parameter (the compiler), each
//!   by-reference write of a native pass, a builtin's operand or a DotNet member's `var` argument ([`mark_place_written`]),
//!   each `var` argument a call writes back ([`mark_written_back`]) and each subscriber an event's binding reaches
//!   ([`Session::subscriber_decimal_fields`]). A later write then keeps main's store, also when the
//!   earlier write left the field's value: no cell writes the parameter before the raising write (cells
//!   `field_varset_in_then_past` and `field_varset_same_then_past` asked).

use crate::{Frame, Session};
use al_builtins::builtin_id::BuiltinId;
use al_builtins::native::Signal;
use al_builtins::ops::{self, VarStore};
use al_builtins::value::{RtType, Value};
use al_ir as ir;
use rust_decimal::Decimal;
use std::cell::Cell;

/// Whether a call to routine `r` may bind a field (`RoutineFacts::var_decimals`): a procedure (`is_trigger` false) with the
/// attributes of a callee, publisher or subscriber the cells measure ([`CALLEE_ATTRIBUTES`], `EventSubscriber`) that declares
/// a `var` Decimal parameter (DecimalOverflowMore.al codeunits 73113-73115 and table 73112). Calls to any other routine skip
/// [`Session::decimal_fields_of`].
pub(crate) fn may_bind_decimal_fields(r: &ir::Routine) -> bool {
    !r.is_trigger
        && (only_attribute(r, CALLEE_ATTRIBUTES) || only_attribute(r, &["EventSubscriber"]))
        && (r.locals.iter().zip(&r.by_var).take(r.params)).any(|(l, v)| *v && matches!(l.ty, RtType::Decimal))
}

/// The attributes of a measured callee: none (`SetTo`, `LT DOX Setter`, table 73112 `SetAmount`), `TryFunction`
/// (`TrySetTo`) or `IntegrationEvent` (`OnSet`, `OnSetBack`; its arguments are [`Session::publisher_decimal_fields`]'s).
const CALLEE_ATTRIBUTES: &[&str] = &["TryFunction", "IntegrationEvent"];

/// The attributes of a measured caller: none (`PlainCaller`, `PassOn`, `Cell`, `DiscardCell`, `AsserterrorCell`),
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

/// The write `:=` of the right side `e` to `var` Decimal parameter `i` is, when a cell of codeunit 73113 measures it: a
/// by-value Decimal parameter (`SetTo`, `X := V`), a Decimal literal past the field range (`SetPastAndBack`; a literal inside
/// it never raises), `X + V` (`AddTo`, `X += V`) and `V * 10` (`SetTimes10`), `V` a by-value Decimal parameter. Any other right
/// side keeps the typed store.
pub(crate) fn checked_store(
    i: usize,
    e: &ir::Expr,
    locals_ty: &[RtType],
    params: usize,
    by_var: &[bool],
) -> Option<VarStore> {
    let by_value = |e: &ir::Expr| {
        matches!(bare(e), ir::Expr::Load(ir::Place::Local(j))
            if *j < params && by_var.get(*j) == Some(&false) && matches!(locals_ty.get(*j), Some(RtType::Decimal)))
    };
    match bare(e) {
        ir::Expr::Const(c @ ir::Const::Decimal(_)) => {
            matches!(crate::interp::constant(c), Value::Decimal(d) if ops::past_field_range(&d))
                .then_some(VarStore::Literal)
        }
        e if by_value(e) => Some(VarStore::Param),
        ir::Expr::Binary(ir::BinOp::Add, a, b)
            if matches!(bare(a), ir::Expr::Load(ir::Place::Local(j)) if *j == i) && by_value(b) =>
        {
            Some(VarStore::Add)
        }
        ir::Expr::Binary(ir::BinOp::Mul, a, b)
            if by_value(a) && matches!(bare(b), ir::Expr::Const(ir::Const::Integer(10))) =>
        {
            Some(VarStore::Product)
        }
        _ => None,
    }
}

/// `e` without the conversions around it.
fn bare(mut e: &ir::Expr) -> &ir::Expr {
    while let ir::Expr::Convert(_, x) = e {
        e = x;
    }
    e
}

/// The bit of parameter `i` in `Frame::decimal_fields` (bound), for `i` below [`BOUND`]; the bit `i + BOUND` says the record
/// is temporary.
const BOUND: usize = 32;

/// The parameters of a call bound to a record field (`Frame::decimal_fields`): one bit each for the first [`BOUND`]
/// parameters, one more bit each (`i + BOUND`) when the record is temporary, and per bound parameter the field's value at
/// the call that bound it (the origin; passed on and to the subscribers unchanged). `written` has bit `i` once parameter
/// `i` was written (or handed on) after it was bound. The origins of the first [`INLINE`] parameters are kept in place,
/// those of the others in `more` (index `i - INLINE`): a call makes one allocation for its bindings.
#[derive(Debug, Default)]
pub(crate) struct Bound {
    bits: u64,
    origin: [Decimal; INLINE],
    more: Vec<Decimal>,
    written: Cell<u32>,
}

/// The parameters whose origin [`Bound`] keeps in place.
const INLINE: usize = 4;

impl Bound {
    /// Parameter `i`: `Some` with the record's kind and the field's value when it is bound and not written since, `None`
    /// when not (or past [`BOUND`]).
    fn get(&self, i: usize) -> Option<(bool, Decimal)> {
        let bound = i < BOUND && self.bits & (1 << i) != 0 && self.written.get() & (1 << i) == 0;
        let origin = |i: usize| match i.checked_sub(INLINE) {
            None => self.origin[i],
            Some(j) => self.more[j],
        };
        bound.then(|| (self.bits & (1 << (i + BOUND)) != 0, origin(i)))
    }

    /// Parameter `i` was written: a later write keeps main's store.
    fn mark(&self, i: usize) {
        if i < BOUND {
            self.written.set(self.written.get() | (1 << i));
        }
    }

    /// Binds parameter `i` (below [`BOUND`]) of `bound` to a field of a record that is `temporary` or not, holding
    /// `origin`. The first binding makes the bindings: a call that binds no parameter has none.
    fn bind(bound: &mut Option<Box<Bound>>, i: usize, temporary: bool, origin: Decimal) {
        let b = bound.get_or_insert_with(Box::default);
        b.bits |= (1 << i) | (u64::from(temporary) << (i + BOUND));
        match i.checked_sub(INLINE) {
            None => b.origin[i] = origin,
            Some(j) => {
                if b.more.len() <= j {
                    b.more.resize(j + 1, Decimal::ZERO);
                }
                b.more[j] = origin;
            }
        }
    }
}

/// Parameter `i` of `bound`, as [`Bound::get`].
fn binding(bound: Option<&Bound>, i: usize) -> Option<(bool, Decimal)> {
    bound.and_then(|b| b.get(i))
}

/// Marks each parameter of frame `f` that `args` of a call hand on by reference written, as the call writes them back
/// (`Session::write_backs`): the callee may have written them.
pub(crate) fn mark_written_back(f: &Frame, args: &[ir::Arg]) {
    if f.decimal_fields.is_none() {
        return;
    }
    for a in args {
        if let ir::Arg::Ref(place) = a {
            mark_place_written(f, place);
        }
    }
}

/// Marks the parameter of frame `f` that `place` names written. The one mark of every by-reference write of a native pass
/// (a builtin's operands, `interp.rs` `builtin_write_back`; a DotNet member's `var` arguments, `dotnet/mod.rs`) and of a call's
/// write-back ([`mark_written_back`]).
pub(crate) fn mark_place_written(f: &Frame, place: &ir::Place) {
    if let (Some(bound), ir::Place::Local(i)) = (f.decimal_fields.as_deref(), place) {
        bound.mark(*i);
    }
}

impl Session {
    /// The bindings `finish_call` left for the frame of a routine with `var` Decimal parameters; none for any other routine.
    pub(crate) fn take_decimal_fields(&mut self, wanted: bool) -> Option<Box<Bound>> {
        if wanted {
            self.events.next_decimal_fields.take()
        } else {
            None
        }
    }

    /// The parameters of routine `routine` of `object` that `args` (their values `values`) of the calling frame `f` bind to a
    /// record field, with the field's value ([`Bound`]). Measured
    /// (DecimalOverflowMore.al codeunit 73113 `TryVar`, `PlainCaller`, `PassOn`, the callers `Cell`, `GlobalRowCell`,
    /// `VarRowCell`, `DiscardCell`, `AsserterrorCell`, and codeunit 73116): the caller is a procedure of a codeunit with the
    /// attributes of [`CALLER_ATTRIBUTES`]; the callee a procedure of a codeunit (its own, another, through an interface, a
    /// TryFunction called as a statement, `try_call` false: `field_trycallee_1e16`; an event publisher) or of a table, with the
    /// attributes of [`CALLEE_ATTRIBUTES`]; the parameter is `var` Decimal; the argument is a field ([`Session::bound_decimal_field`]) of a Record variable of the caller (its `var`
    /// section, a global, or a `var` parameter: `LRow`, `GRow`, `Row` of `TryVar` and `VarRowCell`), or a `var` Decimal
    /// parameter of the caller that is bound itself (`PassOn`; the field's value is the caller's binding's).
    pub(crate) fn decimal_fields_of(
        &self,
        (object, routine): (usize, usize),
        args: &[ir::Arg],
        values: &[Value],
        try_call: bool,
        f: &Frame,
    ) -> Option<Box<Bound>> {
        // Only a field argument, or a parameter of a frame with bindings, can bind: every other call leaves at once.
        let may_bind = args.iter().any(|a| match a {
            ir::Arg::Ref(ir::Place::Field(..)) => true,
            ir::Arg::Ref(ir::Place::Local(_)) => f.decimal_fields.is_some(),
            _ => false,
        });
        if !may_bind {
            return None;
        }
        let program = &self.engine.program;
        let caller = &program.objects[f.object];
        let callee = &program.objects[object];
        let caller_routine = &caller.routines[f.routine];
        let callee_routine = &callee.routines[routine];
        let measured = caller.kind == ir::ObjKind::Codeunit
            && !caller_routine.is_trigger
            && only_attribute(caller_routine, CALLER_ATTRIBUTES)
            && matches!(callee.kind, ir::ObjKind::Codeunit | ir::ObjKind::Table)
            && only_attribute(callee_routine, CALLEE_ATTRIBUTES)
            && !try_call;
        if !measured {
            return None;
        }
        // Parameters, then the named return value, then the `var` section (`ir::Routine::locals`).
        let declared_from = caller_routine.params + usize::from(caller_routine.ret_local.is_some());
        let record_variable =
            |j: usize| j >= declared_from || (j < caller_routine.params && caller_routine.by_var.get(j) == Some(&true));
        let mut bound = None;
        for (i, a) in args.iter().enumerate().take(callee_routine.params.min(BOUND)) {
            if callee_routine.by_var.get(i) != Some(&true) || !matches!(callee_routine.locals[i].ty, RtType::Decimal) {
                continue;
            }
            let field = |rec: &Value, pos: usize| match (self.bound_decimal_field(rec, pos), values.get(i)) {
                (Some(temporary), Some(Value::Decimal(d))) => Some((temporary, *d)),
                _ => None,
            };
            let binds = match a {
                ir::Arg::Ref(ir::Place::Field(base, pos)) => match **base {
                    ir::Place::Local(j) if record_variable(j) => field(&f.locals[j], *pos),
                    ir::Place::Global(g) => field(&f.instance.borrow().globals[g], *pos),
                    _ => None,
                },
                ir::Arg::Ref(ir::Place::Local(j)) => binding(f.decimal_fields.as_deref(), *j),
                _ => None,
            };
            if let Some((temporary, origin)) = binds {
                Bound::bind(&mut bound, i, temporary, origin);
            }
        }
        bound
    }

    /// Whether the record is temporary, when field `pos` of the record `rec` holds is a field the cells bind: a stored Decimal
    /// field the table itself declares, with no properties, or with only `Caption`, or with only `MaxValue = 100` (tables
    /// 73590 and 73112: `Amount`, `"Cap Amount"`, `"Max Amount"`; BC does not check MaxValue at the write, `prop_max_500`).
    /// `None` for any other field.
    fn bound_decimal_field(&self, rec: &Value, pos: usize) -> Option<bool> {
        let Value::Record(rc) = rec else { return None };
        let r = rc.borrow();
        let field = self.engine.program.objects[r.table as usize]
            .table
            .as_ref()?
            .fields
            .get(pos)?;
        let properties = match field.properties.as_slice() {
            [] => true,
            [(k, _)] if k.eq_ignore_ascii_case("Caption") => true,
            [(k, v)] => k.eq_ignore_ascii_case("MaxValue") && v.trim() == "100",
            _ => false,
        };
        let bound = matches!(field.ty, RtType::Decimal)
            && field.stored
            && !field.flow_filter
            && properties
            && field.declared_in == Some(r.table);
        bound.then_some(r.temporary)
    }

    /// The bound parameters `publisher` of a publisher call ([`Session::decimal_fields_of`]) that reach its subscribers
    /// (`publish`): an `IntegrationEvent(false, false)` of a codeunit (DecimalOverflowMore.al codeunit 73113 `OnSet`,
    /// `OnSetBack`; `field_event_1e16`, `field_event_back`). `0` for every other event.
    pub(crate) fn publisher_decimal_fields(
        &self,
        publisher: Option<Box<Bound>>,
        event: &crate::events::Publisher,
    ) -> Option<Box<Bound>> {
        let measured = event.kind == crate::events::EventKind::Integration
            && self.engine.program.objects[event.object].kind == ir::ObjKind::Codeunit
            && !event.include_sender
            && !event.global_var_access
            && !event.isolated;
        if measured { publisher } else { None }
    }

    /// The bindings of the parameters of subscriber `subscriber` of a raise whose bound publisher parameters are `publisher`
    /// ([`Session::publisher_decimal_fields`]); `map` gives the publisher parameter of each subscriber parameter. Measured:
    /// a subscriber in a codeunit, with the one attribute `EventSubscriber`, and the `var` Decimal parameter (codeunit 73115,
    /// one subscriber per event). Each keeps the field's value of the publisher's binding. `None` for any other subscriber.
    /// Called for every subscriber of the raise: each publisher parameter it reaches is marked written, so a later
    /// subscriber keeps main's store (the earlier one may have written it).
    pub(crate) fn subscriber_decimal_fields(
        &self,
        publisher: Option<&Bound>,
        subscriber: (usize, usize),
        map: &[Option<usize>],
    ) -> Option<Box<Bound>> {
        let publisher = publisher?;
        let program = &self.engine.program;
        let r = &program.objects[subscriber.0].routines[subscriber.1];
        let measured = self.engine.routine_facts(subscriber.0, subscriber.1).var_decimals
            && program.objects[subscriber.0].kind == ir::ObjKind::Codeunit
            && only_attribute(r, &["EventSubscriber"]);
        let mut bound = None;
        for (i, m) in map.iter().enumerate().take(BOUND) {
            if let Some((temporary, origin)) = m.and_then(|j| publisher.get(j))
                && measured
                && r.by_var.get(i) == Some(&true)
                && matches!(r.locals[i].ty, RtType::Decimal)
            {
                Bound::bind(&mut bound, i, temporary, origin);
            }
        }
        for j in map.iter().flatten() {
            publisher.mark(*j);
        }
        bound
    }

    /// `AuxSite::VarDecimal`: the value `v` about to be stored into `var` Decimal parameter `i` by the write `store` (`None`:
    /// a write no cell measures, or a loop variable). On a bound parameter not written since it was bound (in every cell the
    /// raising write is the first) the field range rule decides before the parameter holds the value
    /// (`ops::field_write_range`, writer `FieldWrite::VarArgument`). Then the parameter is marked written: a later write
    /// keeps main's store, as does any other parameter.
    pub(crate) fn var_decimal_store(
        &self,
        f: &Frame,
        i: u16,
        store: Option<VarStore>,
        v: &Value,
    ) -> Result<(), Signal> {
        let i = usize::from(i);
        let Some(bound) = f.decimal_fields.as_deref() else {
            return Ok(());
        };
        if let (Some(store), Value::Decimal(d), Some((temporary, origin))) = (store, v, bound.get(i)) {
            // A write path that set no mark keeps main's store too when it changed the value (`Value::identical`: the
            // same value at the same scale).
            if f.locals.get(i).is_some_and(|x| x.identical(&Value::Decimal(origin))) {
                ops::field_write_range(*d, ops::FieldWrite::VarArgument(store), || Some(temporary))?;
            }
        }
        bound.mark(i);
        Ok(())
    }

    /// The values builtin `id` left in its by-reference operands `values` (`args`), before they are written back, in a frame
    /// with a bound parameter: `L.Get(1, X)` as a statement, the index 1, into a bound `X` goes to the field range rule as
    /// `VarStore::ListGet` (codeunit 73113 `ListGet`, `field_listget_1e16`, `field_listget_back`). Every other builtin keeps
    /// main's write-back. `builtin_write_back` then marks each by-reference operand written (`mark_place_written`).
    pub(crate) fn var_decimal_builtin_back(
        &self,
        id: BuiltinId,
        args: &[ir::Arg],
        values: &[Value],
        f: &Frame,
    ) -> Result<(), Signal> {
        // The site's value arguments are blanked (`BuiltinSite::args`): the index is the value the call read.
        let index_one = matches!(values.first(), Some(Value::Integer(1)));
        if !(id == al_builtins::builtin_id::ids::LIST_GET_2 && !self.ret_used && index_one) {
            return Ok(());
        }
        for (a, v) in args.iter().zip(values) {
            if let ir::Arg::Ref(ir::Place::Local(i)) = a {
                let i = u16::try_from(*i).unwrap_or(u16::MAX);
                self.var_decimal_store(f, i, Some(VarStore::ListGet), v)?;
            }
        }
        Ok(())
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn a_binding_keeps_each_origin_in_place_and_past_the_inline_ones() {
        let mut bound = None;
        Bound::bind(&mut bound, 1, false, Decimal::ONE);
        Bound::bind(&mut bound, INLINE + 2, true, Decimal::TEN);
        let b = bound.expect("bound");
        assert_eq!(b.get(1), Some((false, Decimal::ONE)));
        assert_eq!(b.get(INLINE + 2), Some((true, Decimal::TEN)));
        assert_eq!(b.get(0), None);
        assert_eq!(b.get(INLINE + 1), None);
        b.mark(INLINE + 2);
        assert_eq!(b.get(INLINE + 2), None);
        assert_eq!(b.get(1), Some((false, Decimal::ONE)));
    }
}
