//! When a call reads the variable it hands to an interface parameter: after all its arguments ran, not at the argument's
//! own place. A later argument runs first, its error wins, and the variable's value after it is the one the procedure gets
//! (assumption `unassigned-interface-read`, which lists the measured calls). The indexes of an array element and a call
//! whose result is the argument still run at their place; only the check for an implementation waits.
//!
//! [`Compiler::waits`] is the one predicate that says which arguments wait. Every other argument, a Variant parameter
//! among them, is read at its place (`Compiler::arg_regs`). Entry point: `call_arg_regs`.

use super::*;

/// An interface argument whose read waits: its position, the register of the value at its place, and the variable to read
/// again (`None`: the result of a call, which no later argument can change).
struct Waiting {
    at: usize,
    early: u16,
    place: Option<u32>,
}

/// The expression whose interface value the argument `a` of an interface parameter reads, and that parameter's type: the
/// lowering has every such argument as the conversion of its read.
fn interface_source(a: &ir::Arg) -> Option<(&ir::Expr, &RtType)> {
    let ir::Arg::Value(ir::Expr::Convert(into, read)) = a else {
        return None;
    };
    match &**read {
        ir::Expr::Builtin { id, args, .. } if *id == ids::INTERFACE_READ_1 => match args.as_slice() {
            [ir::Arg::Value(source)] => Some((source, into)),
            _ => None,
        },
        _ => None,
    }
}

/// The argument a site keeps for a value in a register.
pub(super) fn blank() -> ir::Arg {
    ir::Arg::Value(ir::Expr::Const(ir::Const::Integer(0)))
}

impl<'a> Compiler<'a> {
    /// The registers of the arguments of a call of `callee` (object, routine), and the arguments as the site keeps them.
    pub(super) fn call_arg_regs(&mut self, callee: (usize, usize), args: &'a [ir::Arg]) -> R<(Vec<u16>, Vec<ir::Arg>)> {
        if !(0..args.len()).any(|i| self.waits(callee, args, i)) {
            return self.arg_regs(args);
        }
        let mut regs = Vec::with_capacity(args.len());
        let mut out = Vec::with_capacity(args.len());
        let mut waiting = Vec::new();
        for (i, a) in args.iter().enumerate() {
            let source = interface_source(a).filter(|_| self.waits(callee, args, i));
            let (r, arg) = match source {
                Some((source, _)) => {
                    let (early, place) = self.interface_at_its_place(source)?;
                    waiting.push(Waiting { at: i, early, place });
                    (early, blank())
                }
                None => self.arg_reg(a, args[i + 1..].iter().all(arg_pure))?,
            };
            regs.push(r);
            out.push(arg);
        }
        for w in waiting {
            regs[w.at] = self.read_interface_late(&w)?;
        }
        Ok((regs, out))
    }

    /// Marks the `Op::TryArgs` emitted after the one at `outer`, which guard TryFunction calls inside its arguments. With an
    /// unset interface such a call has no BC value (BC on Linux crashes the test), so its error is not trapped there or
    /// further out (`Session::op_try_args`).
    pub(super) fn mark_nested_try_args(&mut self, outer: usize) {
        for op in &mut self.chunk.code[outer + 1..] {
            if let Op::TryArgs { nested, .. } = op {
                *nested = true;
            }
        }
    }

    /// Whether argument `i` of a call of `callee` is read after the others: a by-value interface parameter of a codeunit's
    /// procedure, called from a codeunit, with a later argument that does more than name a variable or a literal. The
    /// argument is a variable, an element of an array variable or the result of a procedure, called on its object or
    /// through an interface, declared with the parameter's own interface (one that extends it is not measured).
    fn waits(&self, (object, routine): (usize, usize), args: &[ir::Arg], i: usize) -> bool {
        let codeunit = |o: usize| self.program.objects[o].kind == ir::ObjKind::Codeunit;
        let r = &self.program.objects[object].routines[routine];
        let returned = |(o, r): (usize, usize)| self.program.objects[o].routines[r].ret.as_ref();
        let Some((source, into @ RtType::Interface(_))) = interface_source(&args[i]) else {
            return false;
        };
        let declared = match source {
            ir::Expr::Load(ir::Place::Index(base, _)) => match self.variable_ty(base) {
                Some(RtType::Array(_, element)) => Some(&**element),
                _ => None,
            },
            ir::Expr::Load(p) => self.variable_ty(p),
            ir::Expr::Call { object, routine, .. } => returned((*object, *routine)),
            // Every implementation returns what the interface declares.
            ir::Expr::InterfaceCall { targets, .. } => ir::walk::interface_routines(targets).next().and_then(returned),
            _ => None,
        };
        declared == Some(into)
            && r.locals.get(i).map(|s| &s.ty) == Some(into)
            && r.by_var.get(i) == Some(&false)
            && !args[i + 1..].iter().all(trivial_arg)
            && codeunit(object)
            && codeunit(self.object)
    }

    /// The value of `source` at its place, unchecked, and the variable it came from with its indexes in registers.
    fn interface_at_its_place(&mut self, source: &'a ir::Expr) -> R<(u16, Option<u32>)> {
        let (value, place) = match source {
            ir::Expr::Load(p) => {
                let p = self.rplace(p)?;
                let (d, p) = (self.alloc()?, self.place(&p));
                self.emit(Op::ReadPlace {
                    d,
                    p,
                    how: PlaceRead::Value,
                });
                (d, Some(p))
            }
            call => (self.expr_copy(call)?, None),
        };
        self.keep(value);
        self.aux(AuxSite::InterfaceWaits { early: None }, value, value);
        Ok((value, place))
    }

    /// The read that waited, with the check of `Interface.Read`.
    fn read_interface_late(&mut self, w: &Waiting) -> R<u16> {
        let value = match w.place {
            Some(p) => {
                let d = self.alloc()?;
                self.emit(Op::ReadPlace {
                    d,
                    p,
                    how: PlaceRead::Value,
                });
                self.aux(AuxSite::InterfaceWaits { early: Some(w.early) }, d, d);
                d
            }
            None => w.early,
        };
        let id = ids::INTERFACE_READ_1;
        self.chunk.builtins.push(BuiltinSite {
            id,
            vm_class: false,
            native: al_builtins::native::by_id(id),
            class: id.class(),
            receiver: None,
            receiver_arg: None,
            receiver_place: false,
            single_write: None,
            arg_regs: vec![value],
            args: vec![blank()],
            ret_used: true,
            plain: true,
            in_place_local: None,
            temp_blob: crate::temp_blob_share::SiteCheck::Never,
            page_run_variant: false,
        });
        let s = (self.chunk.builtins.len() - 1) as u32;
        self.emit(Op::Builtin { s, d: value });
        Ok(value)
    }
}
