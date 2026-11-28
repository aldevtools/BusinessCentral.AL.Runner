//! A Decimal field handed to a `var` Decimal parameter (al-runner issue 9548): the field's range check runs at each `:=` to
//! the parameter inside the callee, so the field keeps its value even when the callee sets an in-range value later.
//! Assumption `decimal-var-field-range` (open corpus pull request 1669, tests/al-language/types/decimal-integer/
//! DecimalOverflowMore.al:391-399 the cells, :527-536 the callees, :1035-1049 VarArgument_Cells).
//!
//! Three parts, one per site:
//! - [`Session::decimal_fields_of`] (called by `finish_call`): which parameters of the callee are bound to a record field,
//!   and which of those in the measured shape; the bits go to the callee's `Frame::decimal_fields`.
//! - [`Session::var_decimal_store`] (`Op::VarDecimalStore`, emitted by the compiler before each `:=` to a `var` Decimal
//!   parameter, [`measured_right_side`] decides its `measured` flag): a value outside the field range raises on a measured
//!   statement of a measured binding and refuses on any other bound one, before the parameter holds it.
//! - [`field_handed_back`] (`interp.rs` `write_back`): a value outside the range that reaches a field through any other
//!   writer of the parameter (an event subscriber, a builtin's write-back, a call whose binding was not computed) is
//!   refused, so no unmeasured path stores a value no field holds.

use crate::{Frame, Session};
use al_builtins::assumptions::{Assumption, assume};
use al_builtins::native::Signal;
use al_builtins::value::{RtType, Value};
use al_ir as ir;
use std::cell::RefCell;
use std::rc::Rc;

/// Whether routine `r` declares a `var` Decimal parameter (`RoutineFacts::var_decimals`).
pub(crate) fn has_var_decimal_param(r: &ir::Routine) -> bool {
    (r.locals.iter().zip(&r.by_var).take(r.params)).any(|(l, v)| *v && matches!(l.ty, RtType::Decimal))
}

/// Whether the right side `e` of `:=` to a `var` Decimal parameter is one the cells measure: a by-value Decimal parameter
/// (`SetTo(var X; V)`, `X := V`, DecimalOverflowMore.al:527-530) or a Decimal literal (`SetPastAndBack`, :532-536).
pub(crate) fn measured_right_side(e: &ir::Expr, locals_ty: &[RtType], params: usize, by_var: &[bool]) -> bool {
    let inner = match e {
        ir::Expr::Convert(RtType::Decimal, x) => x,
        e => e,
    };
    match inner {
        ir::Expr::Const(ir::Const::Decimal(_)) => true,
        ir::Expr::Load(ir::Place::Local(j)) => {
            *j < params && by_var.get(*j) == Some(&false) && matches!(locals_ty.get(*j), Some(RtType::Decimal))
        }
        _ => false,
    }
}

/// A Decimal outside the field range handed back from a `var` parameter into a record field: no cell measures what the
/// field does then (the measured shape raised before the value got there, `Session::var_decimal_store`).
pub(crate) fn field_handed_back(p: &ir::Place, v: &Value) -> Result<(), Signal> {
    match (p, v) {
        (ir::Place::Field(..), Value::Decimal(d)) if al_builtins::format::decimal_range_signal(d).is_some() => {
            Err(Signal::unsupported(format!(
                "a Decimal field given {d} back from a `var` parameter (corpus pull request 1669 measures only `Param := V` in a \
             procedure of the caller's own codeunit, called from a TryFunction with the record as its `var` parameter)"
            )))
        }
        _ => Ok(()),
    }
}

/// The `var` Decimal parameters of a frame bound to a record field, one bit per parameter (parameters past 64 are never
/// bound): `field` for any field argument, or a bound parameter of the caller passed on; `measured` for the shape the cells
/// measure ([`Session::decimal_fields_of`]), a subset of `field`.
#[derive(Clone, Copy, Default, PartialEq, Eq, Debug)]
pub(crate) struct DecimalFields {
    pub(crate) field: u64,
    pub(crate) measured: u64,
}

impl Session {
    /// The bindings `finish_call` left for the frame of a routine with `var` Decimal parameters; none for any other routine.
    pub(crate) fn take_decimal_fields(&mut self, wanted: bool) -> DecimalFields {
        if wanted {
            std::mem::take(&mut self.events.next_decimal_fields)
        } else {
            DecimalFields::default()
        }
    }

    /// The parameters of routine `routine` of `object` that `args` bind to a record field. A measured binding has each
    /// fact of the cells (DecimalOverflowMore.al:42, :391-397): the caller is a TryFunction; the callee is a procedure of the
    /// caller's codeunit and instance with no attributes, called directly; the parameter is `var` Decimal; the argument is
    /// a field of a record that is a `var` parameter of the caller; the field is a stored Decimal field the record's table
    /// declares, with no properties.
    pub(crate) fn decimal_fields_of(
        &self,
        object: usize,
        routine: usize,
        inst: &Rc<RefCell<al_builtins::value::Instance>>,
        args: &[ir::Arg],
        f: &Frame,
    ) -> DecimalFields {
        let program = &self.engine.program;
        let callee = &program.objects[object].routines[routine];
        let caller = &program.objects[f.object].routines[f.routine];
        let own_procedure = object == f.object
            && Rc::ptr_eq(inst, &f.instance)
            && matches!(program.objects[object].kind, ir::ObjKind::Codeunit)
            && !callee.is_trigger
            && callee.attributes.is_empty()
            && !self.next_interface_call
            && self.engine.routine_facts(f.object, f.routine).is_try;
        let mut bits = DecimalFields::default();
        for (i, a) in args.iter().enumerate().take(callee.params.min(64)) {
            if callee.by_var.get(i) != Some(&true) || !matches!(callee.locals[i].ty, RtType::Decimal) {
                continue;
            }
            match a {
                ir::Arg::Ref(ir::Place::Field(base, pos)) => {
                    bits.field |= 1 << i;
                    let ir::Place::Local(j) = **base else {
                        continue;
                    };
                    let record_param = j < caller.params
                        && caller.by_var.get(j) == Some(&true)
                        && matches!(caller.locals[j].ty, RtType::Record(..));
                    if own_procedure && record_param && self.plain_decimal_field(&f.locals[j], *pos) {
                        bits.measured |= 1 << i;
                    }
                }
                // A bound parameter of the caller passed on to a second call.
                ir::Arg::Ref(ir::Place::Local(j)) if *j < 64 && f.decimal_fields.field & (1 << j) != 0 => {
                    bits.field |= 1 << i;
                }
                _ => {}
            }
        }
        bits
    }

    /// Whether field `pos` of the record `rec` holds is the measured field: `field(2; Amount; Decimal) { }` of the table
    /// itself (DecimalOverflowCells.al of corpus pull request 1630, table 73590).
    fn plain_decimal_field(&self, rec: &Value, pos: usize) -> bool {
        let Value::Record(rc) = rec else { return false };
        let table = rc.borrow().table;
        let Some(field) = self.engine.program.objects[table as usize]
            .table
            .as_ref()
            .and_then(|t| t.fields.get(pos))
        else {
            return false;
        };
        matches!(field.ty, RtType::Decimal)
            && field.stored
            && !field.flow_filter
            && field.properties.is_empty()
            && field.declared_in == Some(table)
    }

    /// `Op::VarDecimalStore`: the value in register `a` about to be stored by `:=` into `var` Decimal parameter `i`. A
    /// parameter bound to a record field ([`Session::decimal_fields_of`]) takes no value outside the field range: a measured
    /// statement on a measured binding raises the range error of `Format` (DecimalOverflowMore.al:1045-1046, :1048), any
    /// other one refuses.
    pub(crate) fn var_decimal_store(&self, f: &Frame, i: u16, a: u16, measured: bool) -> Result<(), Signal> {
        if i >= 64 || f.decimal_fields.field & (1 << i) == 0 {
            return Ok(());
        }
        let Value::Decimal(d) = &f.locals[a as usize] else {
            return Ok(());
        };
        let measured = measured && f.decimal_fields.measured & (1 << i) != 0 && d.is_sign_positive();
        match al_builtins::format::decimal_range_signal(d) {
            None => Ok(()),
            Some(e @ Signal::Error(_)) if measured => {
                assume(Assumption::DecimalVarFieldRange);
                Err(e)
            }
            Some(refused @ Signal::Unsupported(_)) => Err(refused),
            _ => Err(Signal::unsupported(format!(
                "a `var` Decimal parameter bound to a record field given {d} (corpus pull request 1669 measures only \
                 `Param := V` of a value above the range, V a by-value Decimal parameter or a Decimal literal, in a procedure \
                 of the caller's own codeunit, called from a TryFunction with the record as its `var` parameter)"
            ))),
        }
    }
}
