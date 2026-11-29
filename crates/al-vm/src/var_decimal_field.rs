//! A Decimal field handed to a `var` Decimal parameter (al-runner issue 9548): in the measured shape the field's range check
//! runs at the `:=` to the parameter inside the callee, so the field keeps its value even when the callee sets an in-range
//! value later. Assumption `decimal-var-field-range` (open corpus pull request 1669, tests/al-language/types/decimal-integer/
//! DecimalOverflowMore.al:391-399 the cells, :527-536 the callees, :546-561 the caller `Cell`, :1035-1049
//! VarArgument_Cells). Every other shape keeps main's store until a cell measures it.
//!
//! Four parts, one per site:
//! - [`checked_store`] (the compiler, `exec/compile.rs`): which `:=` to a `var` Decimal parameter gets `AuxSite::VarDecimal`;
//!   every other one keeps the typed store.
//! - [`Session::try_local_records`] (called by `finish_call` for a TryFunction whose result is used, kept on its `UsedTry`):
//!   which of the TryFunction's `var` Record parameters its caller bound to a Record variable of its own `var` section.
//! - [`Session::decimal_fields_of`] (called by `finish_call`): which parameters of the callee are bound to a field in the
//!   measured shape; the bits go to the callee's `Frame::decimal_fields`.
//! - [`Session::var_decimal_store`] (`AuxSite::VarDecimal`): on a measured binding the value goes to the field range rule
//!   (al-builtins `ops::field_write_range`, writer `FieldWrite::VarArgument`) before the parameter holds it.

use crate::{Frame, Session};
use al_builtins::native::Signal;
use al_builtins::ops;
use al_builtins::value::{RtType, Value};
use al_ir as ir;
use std::cell::RefCell;
use std::rc::Rc;

/// Whether a call to routine `r` may bind a field in the measured shape (`RoutineFacts::var_decimals`): the callee of the
/// cells is a procedure with no attributes (DecimalOverflowMore.al:527-536) that declares a `var` Decimal parameter. Calls to
/// any other routine skip [`Session::decimal_fields_of`].
pub(crate) fn may_bind_decimal_fields(r: &ir::Routine) -> bool {
    !r.is_trigger
        && r.attributes.is_empty()
        && (r.locals.iter().zip(&r.by_var).take(r.params)).any(|(l, v)| *v && matches!(l.ty, RtType::Decimal))
}

/// Whether `:=` of the right side `e` to a `var` Decimal parameter gets the range check: a by-value Decimal parameter
/// (`SetTo(var X; V)`, `X := V`, DecimalOverflowMore.al:527-530) or a Decimal literal past the field range
/// (`SetPastAndBack`, :532-536; which values raise is `ops::field_write_range`'s). Any other right side, and any other
/// literal, keeps the typed store.
pub(crate) fn checked_store(e: &ir::Expr, locals_ty: &[RtType], params: usize, by_var: &[bool]) -> bool {
    let inner = match e {
        ir::Expr::Convert(RtType::Decimal, x) => x,
        e => e,
    };
    match inner {
        ir::Expr::Const(c @ ir::Const::Decimal(_)) => {
            matches!(crate::interp::constant(c), Value::Decimal(d) if ops::past_field_range(&d))
        }
        ir::Expr::Load(ir::Place::Local(j)) => {
            *j < params && by_var.get(*j) == Some(&false) && matches!(locals_ty.get(*j), Some(RtType::Decimal))
        }
        _ => false,
    }
}

/// The bit of parameter `i` in `Frame::decimal_fields` (bound in the measured shape), for `i` below [`BOUND`]; the bit
/// `i + BOUND` says the record is temporary.
const BOUND: usize = 32;

impl Session {
    /// The measured bindings `finish_call` left for the frame of a routine with `var` Decimal parameters; none for any other
    /// routine.
    pub(crate) fn take_decimal_fields(&mut self, wanted: bool) -> u64 {
        if wanted {
            std::mem::take(&mut self.events.next_decimal_fields)
        } else {
            0
        }
    }

    /// The `var` Record parameters of TryFunction `routine` of `object` that `args` of the calling frame `f` bind to a
    /// Record variable of the caller's own `var` section, one bit each (parameters past 64 never): the cells' records
    /// `Row` and `TempRow` are locals of `Cell`, which hands them to `TryCell` (DecimalOverflowMore.al:546-561).
    pub(crate) fn try_local_records(&self, object: usize, routine: usize, args: &[ir::Arg], f: &Frame) -> u64 {
        let program = &self.engine.program;
        let callee = &program.objects[object].routines[routine];
        let caller = &program.objects[f.object].routines[f.routine];
        // Parameters, then the named return value, then the `var` section (`ir::Routine::locals`).
        let declared_from = caller.params + usize::from(caller.ret_local.is_some());
        let mut bits = 0;
        for (i, a) in args.iter().enumerate().take(callee.params.min(64)) {
            if let ir::Arg::Ref(ir::Place::Local(j)) = a
                && callee.by_var.get(i) == Some(&true)
                && matches!(callee.locals[i].ty, RtType::Record(..))
                && *j >= declared_from
                && matches!(caller.locals.get(*j).map(|l| &l.ty), Some(RtType::Record(..)))
            {
                bits |= 1 << i;
            }
        }
        bits
    }

    /// The parameters of routine `routine` of `object` that `args` bind to a record field in the shape the cells measure,
    /// one bit each for the first [`BOUND`] parameters, and one more bit each when the record is temporary
    /// (DecimalOverflowMore.al:391-397, :546-561): the caller is a TryFunction whose result its own caller
    /// uses, outside `asserterror` (`Session::in_own_used_try`); the callee is a procedure of the caller's codeunit and
    /// instance with no attributes ([`may_bind_decimal_fields`], the only routines `finish_call` asks for), called directly;
    /// the parameter is `var` Decimal; the argument is a field of a record that is a `var` parameter of the TryFunction,
    /// bound to a Record variable of its caller's `var` section ([`Session::try_local_records`]); the field is a stored
    /// Decimal field the record's table declares, with no properties.
    pub(crate) fn decimal_fields_of(
        &self,
        object: usize,
        routine: usize,
        inst: &Rc<RefCell<al_builtins::value::Instance>>,
        args: &[ir::Arg],
        f: &Frame,
    ) -> u64 {
        let try_locals = self.own_used_try_local_records();
        let program = &self.engine.program;
        let callee = &program.objects[object].routines[routine];
        let own_procedure = try_locals != 0
            && object == f.object
            && Rc::ptr_eq(inst, &f.instance)
            && matches!(program.objects[object].kind, ir::ObjKind::Codeunit)
            && !self.next_interface_call;
        if !own_procedure {
            return 0;
        }
        let mut bits = 0;
        for (i, a) in args.iter().enumerate().take(callee.params.min(BOUND)) {
            if let ir::Arg::Ref(ir::Place::Field(base, pos)) = a
                && let ir::Place::Local(j) = **base
                && callee.by_var.get(i) == Some(&true)
                && matches!(callee.locals[i].ty, RtType::Decimal)
                && j < 64
                && try_locals & (1 << j) != 0
                && let Some(temporary) = self.plain_decimal_field(&f.locals[j], *pos)
            {
                bits |= (1 << i) | (u64::from(temporary) << (i + BOUND));
            }
        }
        bits
    }

    /// Whether the record is temporary, when field `pos` of the record `rec` holds is the measured field:
    /// `field(2; Amount; Decimal) { }` of the table itself (DecimalOverflowCells.al of corpus pull request 1630, table
    /// 73590). `None` for any other field.
    fn plain_decimal_field(&self, rec: &Value, pos: usize) -> Option<bool> {
        let Value::Record(rc) = rec else { return None };
        let r = rc.borrow();
        let field = self.engine.program.objects[r.table as usize]
            .table
            .as_ref()?
            .fields
            .get(pos)?;
        let plain = matches!(field.ty, RtType::Decimal)
            && field.stored
            && !field.flow_filter
            && field.properties.is_empty()
            && field.declared_in == Some(r.table);
        plain.then_some(r.temporary)
    }

    /// `AuxSite::VarDecimal`: the value `v` about to be stored by `:=` into `var` Decimal parameter `i`. On a measured
    /// binding ([`Session::decimal_fields_of`]) the field range rule decides, before the parameter holds the value
    /// (`ops::field_write_range`, writer `FieldWrite::VarArgument`; DecimalOverflowMore.al:1045-1046, :1048). Any other
    /// binding keeps main's store.
    pub(crate) fn var_decimal_store(&self, f: &Frame, i: u16, v: &Value) -> Result<(), Signal> {
        let i = usize::from(i);
        match v {
            Value::Decimal(d) if i < BOUND && f.decimal_fields & (1 << i) != 0 => {
                let temporary = f.decimal_fields & (1 << (i + BOUND)) != 0;
                ops::field_write_range(*d, ops::FieldWrite::VarArgument, || Some(temporary))
            }
            _ => Ok(()),
        }
    }
}
