//! IR to bytecode. Returns `None` only when the routine needs more registers than an instruction can name.

use super::*;
use crate::blob_transfer::FieldRead;
use crate::single_unmeasured::receiver_unread;
use al_builtins::builtin_id::{Class, ids};
use al_builtins::value::RtType;
use types::{DeclaredTypes, ExprTypes, Ty, of_rt};

/// Compiles routine `routine` of object `o`.
/// `captured`: the form a value capture runs (ADR-030): statement and loop ops that tell the capture
/// what a statement did. That form runs every frame of a tracked routine, so it also keeps the carried lists (`compile_kept`).
pub(crate) fn compile(program: &ir::Program, o: usize, routine: usize, captured: bool) -> Option<Chunk> {
    compile_form(program, o, routine, captured, false, captured)
}

/// The form of routine `routine` of object `o` that a frame runs when a `var` Option parameter with members is bound to a
/// value that carries another list or none (`var_option::carried::carried_args`): the stores of such a parameter go through
/// `write_as` (`var_option::may_keep_carried`). Every other frame runs the plain form, whose stores are the usual ones.
pub(crate) fn compile_kept(program: &ir::Program, o: usize, routine: usize) -> Option<Chunk> {
    compile_form(program, o, routine, false, false, true)
}

/// The debug form of routine `routine` of object `o` (ADR-048): the plain form with an `Op::DbgHit` after each statement
/// marker, where a debugger may stop. The ops between two markers are the kept form's (`compile_kept`), whose stores give
/// the plain form's result in a frame without a carried binding, so a debugged test computes what it computes without one.
pub(crate) fn compile_debug(program: &ir::Program, o: usize, routine: usize) -> Option<Chunk> {
    compile_form(program, o, routine, false, true, true)
}

fn compile_form(
    program: &ir::Program,
    o: usize,
    routine: usize,
    captured: bool,
    debug: bool,
    kept: bool,
) -> Option<Chunk> {
    let kind = program.objects[o].kind;
    let r = &program.objects[o].routines[routine];
    let nlocals = u16::try_from(r.locals.len()).ok()?;
    let mut c = Compiler {
        locals_ty: r.locals.iter().map(|l| l.ty.clone()).collect(),
        tys: DeclaredTypes {
            locals: r.locals.iter().map(|l| l.ty.clone()).collect(),
            lowered: al_ir::types::ExprTypes::new(r),
        },
        chunk: Chunk {
            code: Vec::new(),
            cap_sites: Vec::new(),
            consts: Vec::new(),
            places: Vec::new(),
            types: Vec::new(),
            calls: Vec::new(),
            builtins: Vec::new(),
            fors: Vec::new(),
            appends: Vec::new(),
            open_branches: Vec::new(),
            dotnets: Vec::new(),
            aux: Vec::new(),
            foreachs: Vec::new(),
            specials: Vec::new(),
            faults: Vec::new(),
            ifaces: Vec::new(),
            variant_copies: Vec::new(),
            nlocals,
            temps: 0,
            report_locals: report_locals(program, r),
        },
        next: nlocals,
        max: nlocals,
        loops: Vec::new(),
        captured,
        cap_depth: 0,
        debug,
        params: r.params,
        by_var: &r.by_var,
        ret_local: r.ret_local,
        trigger: r.is_trigger,
        kept_params: if kept {
            (0..r.params)
                .map(|i| crate::var_option::may_keep_carried(program, kind, r, i))
                .collect()
        } else {
            Vec::new()
        },
        program,
        object: o,
        measured: Vec::new(),
    };
    c.block(&r.body).ok()?;
    c.chunk.temps = c.max - nlocals;
    if std::env::var_os("AL_EXEC_DUMP").is_some() {
        eprintln!("routine {} ({} locals, {} temps)", r.name, nlocals, c.chunk.temps);
        for (i, op) in c.chunk.code.iter().enumerate() {
            eprintln!("  {i:3} {op:?}");
        }
    }
    Some(c.chunk)
}

/// The slots of the report variables routine `r` declares, not its parameters (`Chunk::report_locals`).
fn report_locals(program: &ir::Program, r: &ir::Routine) -> Vec<usize> {
    let heads = program.objects.heads();
    let report = |t: &RtType| matches!(t, RtType::Codeunit(o) if heads[*o as usize].is_kind(ir::ObjKind::Report));
    (r.params..r.locals.len())
        .filter(|&i| report(&r.locals[i].ty))
        .collect()
}

struct LoopCtx {
    /// `cap_depth` at the loop statement: a `break` or `continue` closes the statements above it.
    depth: u32,
    /// Jumps to patch to the loop's exit and to its next round.
    brk: Vec<usize>,
    cont: Vec<usize>,
}

pub(super) struct Compiler<'a> {
    /// The declared type of each local.
    locals_ty: Vec<RtType>,
    /// Where the static types come from; the instruction selection asks only this.
    pub(super) tys: DeclaredTypes<'a>,
    pub(super) chunk: Chunk,
    next: u16,
    max: u16,
    loops: Vec<LoopCtx>,
    captured: bool,
    /// The statements open at this point of the code (captured form only).
    cap_depth: u32,
    /// The debug form (ADR-048).
    debug: bool,
    /// The number of parameters of the routine.
    params: usize,
    /// Which parameters are `var`.
    by_var: &'a [bool],
    /// The local of the named return value.
    ret_local: Option<usize>,
    /// The routine is a trigger.
    trigger: bool,
    /// Per parameter: a `var` Option parameter with members that a call may bind to a value carrying another list or none
    /// (`var_option::may_keep_carried`).
    kept_params: Vec<bool>,
    /// The program, for the attributes of a called procedure (`mark_measured`).
    program: &'a ir::Program,
    /// The object of the routine compiled.
    object: usize,
    /// The `FieldRef.Value()` conversions that sit in a place the probes measured (`FieldValueSite::Measured`).
    measured: Vec<&'a ir::Expr>,
}

type R<T> = Result<T, ()>;

/// An expression whose evaluation cannot fail: a constant or a plain variable.
fn trivial(e: &ir::Expr) -> bool {
    matches!(
        e,
        ir::Expr::Const(_) | ir::Expr::Load(ir::Place::Local(_) | ir::Place::Global(_))
    )
}

/// An argument whose evaluation cannot fail: [`trivial`], or a plain variable passed by reference.
fn trivial_arg(a: &ir::Arg) -> bool {
    match a {
        ir::Arg::Value(e) => trivial(e),
        ir::Arg::Ref(p) => matches!(p, ir::Place::Local(_) | ir::Place::Global(_)),
    }
}

/// Evaluating `e` cannot write a local or a global: no call, no builtin, no tree node.
fn pure(e: &ir::Expr) -> bool {
    use ir::Expr as E;
    match e {
        E::Const(_) | E::Load(ir::Place::Local(_) | ir::Place::Global(_)) => true,
        E::Unary(_, a) | E::Convert(_, a) => pure(a),
        E::Binary(_, a, b) => pure(a) && pure(b),
        _ => false,
    }
}

/// The builtins the VM runs itself on operands it holds (`Op::Special`).
fn special(id: al_builtins::builtin_id::BuiltinId) -> bool {
    matches!(
        id,
        ids::SESSION_BINDSUBSCRIPTION_1
            | ids::SESSION_UNBINDSUBSCRIPTION_1
            | ids::RECORD_SETCURRFIELDNO_1
            | ids::RECORD_CURRFIELDNO_1
            | ids::SYSTEM_CLEARALL_1
            | ids::SESSION_APPLICATIONAREA_1
            | ids::TEXT_MAXSTRLENOFVARPARAMETER_1
    )
}

/// The builtins the VM runs itself on evaluated operands (`Session::vm_class_call`).
fn vm_class(id: al_builtins::builtin_id::BuiltinId) -> bool {
    let class = id.class();
    class != Class::Other && class != Class::InStreamRead
        || matches!(
            id,
            ids::REQUESTPAGE_UPDATE_1
                | ids::REQUESTPAGE_CAPTION_1
                | ids::REQUESTPAGE_EDITABLE_1
                | ids::REQUESTPAGE_LOOKUPMODE_1
                | ids::REQUESTPAGE_OBJECTID_1
                | ids::REQUESTPAGE_ACTIVATE_1
                | ids::DATABASE_ISINWRITETRANSACTION_1
        )
}

/// An expression that cannot fail and writes nothing.
fn simple(e: &ir::Expr) -> bool {
    matches!(
        e,
        ir::Expr::Const(_) | ir::Expr::Load(ir::Place::Local(_) | ir::Place::Global(_))
    )
}

/// Whether a place has an index expression that evaluating it would run.
fn has_index(p: &ir::Place) -> bool {
    match p {
        ir::Place::Index(..) => true,
        ir::Place::Field(base, _) => has_index(base),
        _ => false,
    }
}

impl<'a> Compiler<'a> {
    fn emit(&mut self, op: Op) -> usize {
        self.chunk.code.push(op);
        self.chunk.code.len() - 1
    }

    fn here(&self) -> u32 {
        self.chunk.code.len() as u32
    }

    fn patch(&mut self, at: usize, to: u32) {
        match &mut self.chunk.code[at] {
            Op::Jump { t }
            | Op::JumpIfNot { t, .. }
            | Op::JumpIfNotBool { t, .. }
            | Op::JumpUnlessEqInt { t, .. }
            | Op::JumpUnlessNeInt { t, .. }
            | Op::JumpUnlessLtInt { t, .. }
            | Op::JumpUnlessLeInt { t, .. }
            | Op::JumpUnlessGtInt { t, .. }
            | Op::JumpUnlessGeInt { t, .. }
            | Op::JumpEq { t, .. }
            | Op::JumpLt { t, .. }
            | Op::JumpGt { t, .. }
            | Op::ForeachNext { t, .. }
            | Op::ForTest { t, .. } => *t = to,
            other => unreachable!("not a jump: {other:?}"),
        }
    }

    fn alloc(&mut self) -> R<u16> {
        let r = self.next;
        self.next = self.next.checked_add(1).ok_or(())?;
        self.max = self.max.max(self.next);
        Ok(r)
    }

    fn k(&mut self, c: &ir::Const) -> u32 {
        self.chunk.consts.push(c.clone());
        (self.chunk.consts.len() - 1) as u32
    }

    fn place(&mut self, p: &ir::Place) -> u32 {
        self.chunk.places.push(p.clone());
        (self.chunk.places.len() - 1) as u32
    }

    fn is_local(&self, r: u16) -> bool {
        r < self.chunk.nlocals
    }

    // ---- expressions ----

    /// The register that holds the value of `e`, which may be a local itself: the caller must not let anything write
    /// that local before it reads the register.
    /// The constant index of `e`, a literal (`interp::literals_at_limit` checked it).
    fn literal_k(&mut self, e: &'a ir::Expr) -> u32 {
        let ir::Expr::Const(c) = e else {
            unreachable!("a literal")
        };
        self.k(c)
    }

    fn expr_any(&mut self, e: &'a ir::Expr) -> R<u16> {
        if let ir::Expr::Load(ir::Place::Local(i)) = e {
            return u16::try_from(*i).map_err(|_| ());
        }
        let d = self.alloc()?;
        self.expr_into(e, d)?;
        Ok(d)
    }

    /// The register that holds a copy of the value of `e` (a temporary), safe against later writes to locals.
    fn expr_copy(&mut self, e: &'a ir::Expr) -> R<u16> {
        let r = self.expr_any(e)?;
        if self.is_local(r) {
            let d = self.alloc()?;
            self.emit(Op::Move { d, a: r });
            Ok(d)
        } else {
            Ok(r)
        }
    }

    /// Operands `a` then `b`: `a` must be a copy when evaluating `b` could write a local.
    fn pair(&mut self, a: &'a ir::Expr, b: &'a ir::Expr) -> R<(u16, u16)> {
        let ra = if pure(b) { self.expr_any(a)? } else { self.expr_copy(a)? };
        let rb = self.expr_any(b)?;
        Ok((ra, rb))
    }

    fn aux(&mut self, site: AuxSite, d: u16, a: u16) {
        self.chunk.aux.push(site);
        let s = (self.chunk.aux.len() - 1) as u32;
        self.emit(Op::Aux { s, d, a });
    }

    /// `Expr::EnumImpl`: the enum value, then the cast to the codeunit of its ordinal (`Session::enum_implementation`).
    fn enum_impl(
        &mut self,
        value: &'a ir::Expr,
        by_ordinal: &[(i32, usize)],
        unknown: Option<usize>,
        cast_index: Option<u32>,
        d: u16,
    ) -> R<()> {
        let a = self.expr_any(value)?;
        let by_ordinal = by_ordinal.to_vec();
        self.aux(
            AuxSite::EnumImpl {
                by_ordinal,
                unknown,
                cast_index,
            },
            d,
            a,
        );
        Ok(())
    }

    fn typed_binary(&mut self, op: ir::BinOp, l: &'a ir::Expr, r: &'a ir::Expr, d: u16) -> R<bool> {
        use ir::BinOp as B;
        let (Some(tl), Some(tr)) = (self.tys.expr_ty(l), self.tys.expr_ty(r)) else {
            return Ok(false);
        };
        if (tl, tr) == (Ty::Boolean, Ty::Boolean) {
            if !matches!(op, B::And | B::Or | B::Xor) {
                return Ok(false);
            }
            let (a, b) = self.pair(l, r)?;
            self.emit(match op {
                B::And => Op::AndBool { d, a, b },
                B::Or => Op::OrBool { d, a, b },
                _ => Op::XorBool { d, a, b },
            });
            return Ok(true);
        }
        if (tl, tr) != (Ty::Integer, Ty::Integer) {
            return Ok(false);
        }
        if matches!(op, B::Add | B::Sub) {
            if let ir::Expr::Const(ir::Const::Integer(k)) = r {
                if op == B::Add || *k != i32::MIN {
                    let a = self.expr_any(l)?;
                    let k = if op == B::Add { *k } else { -*k };
                    self.emit(Op::AddIntK { d, a, k });
                    return Ok(true);
                }
            }
        }
        if !matches!(
            op,
            B::Add | B::Sub | B::Mul | B::IntDiv | B::Mod | B::Eq | B::Ne | B::Lt | B::Le | B::Gt | B::Ge
        ) {
            return Ok(false);
        }
        let (a, b) = self.pair(l, r)?;
        self.emit(match op {
            B::Add => Op::AddInt { d, a, b },
            B::Sub => Op::SubInt { d, a, b },
            B::Mul => Op::MulInt { d, a, b },
            B::IntDiv => Op::DivInt { d, a, b },
            B::Mod => Op::ModInt { d, a, b },
            B::Eq => Op::EqInt { d, a, b },
            B::Ne => Op::NeInt { d, a, b },
            B::Lt => Op::LtInt { d, a, b },
            B::Le => Op::LeInt { d, a, b },
            B::Gt => Op::GtInt { d, a, b },
            _ => Op::GeInt { d, a, b },
        });
        Ok(true)
    }

    /// Evaluates the condition `c` and emits the jump taken when it is false, to be patched; returns the jump's index.
    /// An Integer compare is fused with the jump.
    fn cond_jump(&mut self, c: &'a ir::Expr, t: u32) -> R<usize> {
        use ir::BinOp as B;
        if let ir::Expr::Binary(op @ (B::Eq | B::Ne | B::Lt | B::Le | B::Gt | B::Ge), l, r) = c {
            if (self.tys.expr_ty(l), self.tys.expr_ty(r)) == (Some(Ty::Integer), Some(Ty::Integer)) {
                let (a, b) = self.pair(l, r)?;
                return Ok(self.emit(match op {
                    B::Eq => Op::JumpUnlessEqInt { a, b, t },
                    B::Ne => Op::JumpUnlessNeInt { a, b, t },
                    B::Lt => Op::JumpUnlessLtInt { a, b, t },
                    B::Le => Op::JumpUnlessLeInt { a, b, t },
                    B::Gt => Op::JumpUnlessGtInt { a, b, t },
                    _ => Op::JumpUnlessGeInt { a, b, t },
                }));
            }
        }
        let boolean = self.tys.expr_ty(c) == Some(Ty::Boolean);
        let a = self.expr_any(c)?;
        Ok(self.emit(if boolean {
            Op::JumpIfNotBool { a, t }
        } else {
            Op::JumpIfNot { a, t }
        }))
    }

    /// A global passed by `var` to a procedure is written by it (ADR-066 amendment 3, R1).
    fn var_arg_writes(&mut self, args: &[ir::Arg]) {
        for a in args {
            if let ir::Arg::Ref(ir::Place::Global(g)) = a {
                self.emit(Op::SingleWrite {
                    i: *g as u32,
                    kind: SingleWriteKind::Modify,
                });
            }
        }
    }

    /// A builtin that writes a global in place (ADR-066 amendment 3, R1): emits `Op::SingleWrite` before the global is
    /// read as its receiver or argument, and returns the global, whose refill `op_builtin` notes after the call.
    fn single_write(
        &mut self,
        id: al_builtins::builtin_id::BuiltinId,
        receiver: Option<&ir::Arg>,
        args: &[ir::Arg],
    ) -> Option<u32> {
        let global = |a: Option<&ir::Arg>| match a {
            Some(ir::Arg::Ref(ir::Place::Global(g)) | ir::Arg::Value(ir::Expr::Load(ir::Place::Global(g)))) => {
                Some(*g as u32)
            }
            _ => None,
        };
        let (g, kind) = match id {
            ids::SYSTEM_CLEAR_1 | ids::SYSTEM_CLEAR_2 | ids::SYSTEM_CLEAR_3 => {
                let g = global(args.first())?;
                (g, SingleWriteKind::Replace)
            }
            ids::RECORD_GET_1
            | ids::RECORD_GETBYSYSTEMID_1
            | ids::RECORD_INIT_1
            | ids::RECORD_FIND_1
            | ids::RECORD_FINDFIRST_1
            | ids::RECORD_FINDLAST_1
            | ids::RECORD_FINDSET_1
            | ids::RECORD_FINDSET_2
            | ids::RECORD_COPY_1 => (global(receiver)?, SingleWriteKind::Replace),
            // The other entries stay: a write, never the refill of a guard (corpus
            // corpus:"XH Log": `if Entries.ContainsKey(Id) then Entries.Set(..) else Entries.Add(..)`
            // is a log that a later test codeunit reads, corpus:"LT BI XH Reader"/BiXh_Plain_Final, corpus:"LT BI XH Reader"/BiXh_Own_Final).
            ids::LIST_ADD_1
            | ids::LIST_ADDRANGE_1
            | ids::LIST_ADDRANGE_2
            | ids::LIST_ADDRANGEINTERFACES_1
            | ids::LIST_INSERT_1
            | ids::LIST_REMOVE_1
            | ids::LIST_REMOVEAT_1
            | ids::LIST_REMOVERANGE_1
            | ids::LIST_SET_1
            | ids::LIST_SET_2
            | ids::DICTIONARY_ADD_1
            | ids::DICTIONARY_SET_1
            | ids::DICTIONARY_SET_2
            | ids::DICTIONARY_REMOVE_1 => (global(receiver)?, SingleWriteKind::Modify),
            ids::RECORD_INSERT_1
            | ids::RECORD_INSERT_2
            | ids::RECORD_INSERT_3
            | ids::RECORD_DELETE_1
            | ids::RECORD_DELETEALL_1 => (global(receiver)?, SingleWriteKind::ModifyTemp),
            _ => return None,
        };
        self.emit(Op::SingleWrite { i: g, kind });
        Some(g)
    }

    /// The builtins the VM runs on operands it holds (`special`): `false` when the shape of the call is not one it knows, which
    /// then raises the error of a builtin nothing implements.
    fn special(
        &mut self,
        id: al_builtins::builtin_id::BuiltinId,
        receiver: Option<&'a ir::Arg>,
        args: &'a [ir::Arg],
        ret_used: bool,
        d: u16,
    ) -> R<bool> {
        let (mut place, mut arg) = (None, None);
        match id {
            ids::SESSION_BINDSUBSCRIPTION_1 | ids::SESSION_UNBINDSUBSCRIPTION_1 => {
                let Some(ir::Arg::Value(e)) = args.first() else {
                    return Ok(false);
                };
                arg = Some(self.expr_copy(e)?);
            }
            ids::RECORD_SETCURRFIELDNO_1 => {
                let (Some(ir::Arg::Ref(p)), Some(ir::Arg::Value(e))) = (receiver, args.first()) else {
                    return Ok(false);
                };
                place = Some(self.rplace(p)?);
                arg = Some(self.expr_copy(e)?);
            }
            ids::RECORD_CURRFIELDNO_1 => {
                let Some(ir::Arg::Ref(p)) = receiver else {
                    return Ok(false);
                };
                place = Some(self.rplace(p)?);
            }
            ids::SYSTEM_CLEARALL_1 => {}
            ids::TEXT_MAXSTRLENOFVARPARAMETER_1 => {
                let Some(ir::Arg::Ref(p)) = args.first() else {
                    return Ok(false);
                };
                place = Some(self.rplace(p)?);
            }
            ids::SESSION_APPLICATIONAREA_1 => match args.first() {
                None => {}
                Some(ir::Arg::Value(e)) => arg = Some(self.expr_copy(e)?),
                Some(_) => return Ok(false),
            },
            _ => return Ok(false),
        }
        self.chunk.specials.push(SpecialSite {
            id,
            place,
            arg,
            ret_used,
        });
        let s = (self.chunk.specials.len() - 1) as u32;
        self.emit(Op::Special { s, d });
        Ok(true)
    }

    fn fault(&mut self, k: FaultKind) {
        self.chunk.faults.push(k);
        let k = (self.chunk.faults.len() - 1) as u32;
        self.emit(Op::Fault { k });
    }

    /// A control add-in call (`ir::Expr::ControlAddInCall`): the arguments run, then the add-in's error is raised.
    fn add_in_call(&mut self, control: &str, page: &str, as_declared: bool, args: &'a [ir::Expr]) -> R<()> {
        for a in args {
            self.expr_any(a)?;
        }
        self.fault(FaultKind::ControlAddIn(crate::control_add_in::Call {
            control: control.to_string(),
            page: page.to_string(),
            as_declared,
            evaluated: !args.is_empty(),
        }));
        Ok(())
    }

    fn expr_into(&mut self, e: &'a ir::Expr, d: u16) -> R<()> {
        self.mark_measured_args(e);
        use ir::Expr as E;
        let mark = self.next;
        match e {
            E::Const(ir::Const::Integer(v)) => {
                self.emit(Op::ConstI { d, v: *v });
            }
            E::Const(c) => {
                let k = self.k(c);
                self.emit(Op::Const { d, k });
            }
            E::Load(ir::Place::Local(i)) => {
                let a = u16::try_from(*i).map_err(|_| ())?;
                self.emit(Op::Move { d, a });
            }
            E::Load(ir::Place::Global(i)) => {
                self.emit(Op::LoadGlobal { d, i: *i as u32 });
            }
            E::Load(p) => {
                let rp = self.rplace(p)?;
                let p = self.place(&rp);
                self.emit(Op::ReadPlace {
                    d,
                    p,
                    how: PlaceRead::Value,
                });
            }
            E::Unary(ir::UnOp::Not, a) if self.tys.expr_ty(a) == Some(Ty::Boolean) => {
                let a = self.expr_any(a)?;
                self.emit(Op::NotBool { d, a });
            }
            E::Unary(op, a) => {
                let a = self.expr_any(a)?;
                self.emit(Op::Un { op: *op, d, a });
            }
            // Two Decimal literals, one at the limit of a Decimal: BC folds them at full precision before it keeps 18 digits,
            // and so does main, whose literals keep their digits there. Both keep main's value, not `literal_at_limit`'s.
            E::Binary(op, l, r) if crate::interp::literals_at_limit(l, r) => {
                let (a, b) = (self.alloc()?, self.alloc()?);
                let (kl, kr) = (self.literal_k(l), self.literal_k(r));
                self.emit(Op::ConstBesideLiteral { d: a, k: kl });
                self.emit(Op::ConstBesideLiteral { d: b, k: kr });
                self.emit(Op::Bin { op: *op, d, a, b });
            }
            E::Binary(op, l, r) if self.discarded_operand(*op, l, r, d)? => {}
            E::Binary(op, l, r) if self.typed_binary(*op, l, r, d)? => {}
            E::Binary(op, l, r) => {
                let (a, b) = self.pair(l, r)?;
                use ir::BinOp as B;
                if matches!(
                    op,
                    B::Add | B::Sub | B::Mul | B::Mod | B::Eq | B::Ne | B::Lt | B::Le | B::Gt | B::Ge
                ) {
                    self.emit(Op::BinI { op: *op, d, a, b });
                } else {
                    self.emit(Op::Bin { op: *op, d, a, b });
                }
            }
            // A conversion to the type the operand is proven to have changes nothing.
            E::Convert(t, a) if of_rt(t).is_some() && of_rt(t) == self.tys.expr_ty(a) => {
                self.expr_into(a, d)?;
            }
            E::Convert(t, a) => self.convert_into(e, t, a, d)?,
            E::Call {
                object,
                routine,
                instance,
                args,
                try_call,
            } => {
                // Arguments that can fail are evaluated inside the try when the result is used (`Op::TryArgs`).
                let guard = (*try_call
                    && (instance.as_ref().is_some_and(|i| !trivial(i)) || !args.iter().all(trivial_arg)))
                .then(|| {
                    self.emit(Op::TryArgs {
                        end: 0,
                        d,
                        nested: false,
                    })
                });
                let instance = match instance {
                    Some(i) => Some(self.expr_copy(i)?),
                    None => None,
                };
                self.var_arg_writes(args);
                let (arg_regs, site_args) = self.call_arg_regs((*object, *routine), args)?;
                self.note_refs_into_var_variant(Some((*object, *routine)), args, &arg_regs);
                self.end_try_args(guard);
                self.chunk.calls.push(CallSite {
                    object: *object,
                    routine: *routine,
                    instance,
                    arg_regs,
                    args: site_args,
                    try_call: *try_call,
                    field_reads: self.field_reads(args),
                    local_values: self.local_values(args),
                    record_params: self.record_params(args),
                });
                let s = (self.chunk.calls.len() - 1) as u32;
                self.emit(Op::Call { s, d });
            }
            E::Builtin {
                id,
                receiver,
                args,
                ret_used,
            } if special(*id) && self.special(*id, receiver.as_deref(), args, *ret_used, d)? => {}
            E::Builtin {
                id,
                receiver,
                args,
                ret_used,
            } if !special(*id) && (vm_class(*id) || al_builtins::native::by_id(*id).is_some()) => {
                let vm = vm_class(*id);
                let native = if vm { None } else { al_builtins::native::by_id(*id) };
                let single_write = self.single_write(*id, receiver.as_deref(), args);
                let n = args.len();
                let mut regs = Vec::with_capacity(n + 1);
                let mut kept: Vec<ir::Arg> = Vec::with_capacity(n + 1);
                let mut all: Vec<&'a ir::Arg> = Vec::with_capacity(n + 1);
                if let Some(r) = receiver.as_deref() {
                    all.push(r);
                }
                all.extend(args.iter());
                // From the operands as written: the ones `arg_reg` hands back stand for their registers.
                let temp_blob = crate::temp_blob_share::site_check(*id, all.iter().copied(), |i| self.locals_ty.get(i));
                let page_run_variant = crate::unopened_refs::page_run_names_variant(*id, args, |p| self.variable_ty(p));
                for (i, a) in all.iter().enumerate() {
                    let rest_pure = all[i + 1..].iter().all(|b| arg_pure(b) || appended_cut(*id, b));
                    let (r, arg) = self.operand_reg(a, rest_pure, (i == 0 && receiver.is_some()).then_some(*id))?;
                    regs.push(r);
                    kept.push(arg);
                }
                let receiver_reg = if receiver.is_some() { Some(regs.remove(0)) } else { None };
                let receiver_arg = if receiver.is_some() { Some(kept.remove(0)) } else { None };
                let plain = !page_run_variant && plain_builtin(*id, vm, native.is_some(), receiver_arg.as_ref(), &kept);
                let in_place_local = native.and(in_place_local(
                    *id,
                    receiver_reg,
                    receiver_arg.as_ref(),
                    kept.len(),
                    |i| self.locals_ty.get(i),
                ));
                self.chunk.builtins.push(BuiltinSite {
                    id: *id,
                    vm_class: vm,
                    native,
                    class: id.class(),
                    receiver: receiver_reg,
                    receiver_arg,
                    receiver_place: receiver_is_place(receiver.as_deref()),
                    single_write,
                    arg_regs: regs,
                    args: kept,
                    ret_used: *ret_used,
                    plain,
                    in_place_local,
                    temp_blob,
                    page_run_variant,
                });
                let s = (self.chunk.builtins.len() - 1) as u32;
                self.emit(Op::Builtin { s, d });
            }
            E::CharAt(text, index) => {
                let (a, b) = self.pair(text, index)?;
                self.emit(Op::CharAt { d, a, b });
            }
            E::In(v, set) => {
                let a = self.expr_copy(v)?;
                let hits = self.label_tests(a, set)?;
                let k = self.k(&ir::Const::Boolean(false));
                self.emit(Op::Const { d, k });
                let over = self.emit(Op::Jump { t: 0 });
                let hit_at = self.here();
                for h in hits {
                    self.patch(h, hit_at);
                }
                let k = self.k(&ir::Const::Boolean(true));
                self.emit(Op::Const { d, k });
                let end = self.here();
                self.patch(over, end);
            }
            E::DotNet { .. } => self.dotnet_into(e, d)?,
            E::InterfaceCall {
                receiver,
                targets,
                args,
            } => {
                // The target is resolved before the arguments are evaluated (a receiver that holds nothing raises before an
                // argument runs). Plain operands cannot tell the order; for any other the target is resolved first.
                let plain = args.iter().all(|a| {
                    matches!(a, ir::Arg::Value(v) if simple(v))
                        || matches!(a, ir::Arg::Ref(ir::Place::Local(_) | ir::Place::Global(_)))
                });
                let recv = self.expr_copy(receiver)?;
                self.chunk.ifaces.push(IfaceSite {
                    targets: targets.clone(),
                    recv,
                    arg_regs: Vec::new(),
                    args: Vec::new(),
                    record_params: self.record_params(args),
                });
                let s = (self.chunk.ifaces.len() - 1) as u32;
                if !plain {
                    self.emit(Op::IfaceResolve { r: recv, s });
                }
                let (arg_regs, site_args) = self.arg_regs(args)?;
                // Every target has the parameters of the member.
                self.note_refs_into_var_variant(ir::walk::interface_routines(targets).next(), args, &arg_regs);
                self.chunk.ifaces[s as usize].arg_regs = arg_regs;
                self.chunk.ifaces[s as usize].args = site_args;
                self.emit(Op::IfaceCall { s, d });
            }
            E::DotNetCoerce(ty, inner) => {
                self.emit(Op::DotNetClear);
                let a = self.expr_any(inner)?;
                self.chunk.types.push(ty.clone());
                let t = (self.chunk.types.len() - 1) as u32;
                self.emit(Op::DotNetCoerce { d, a, t });
            }
            E::DotNetOperand(inner, h) => {
                self.emit(Op::DotNetClear);
                let a = self.expr_any(inner)?;
                self.emit(Op::DotNetOperand { d, a, h: *h });
            }
            E::ThisInstance => {
                self.emit(Op::ThisInstance { d });
            }
            E::BaseInstance => {
                self.emit(Op::BaseInstance { d });
            }
            E::Ternary(c, a, b) => self.ternary_into(c, a, b, d)?,
            E::InterfaceTest { value, objects, cast } => {
                let a = self.expr_any(value)?;
                self.aux(
                    AuxSite::InterfaceTest {
                        objects: objects.clone(),
                        cast: *cast,
                    },
                    d,
                    a,
                );
            }
            E::EnumImpl {
                value,
                by_ordinal,
                unknown,
                cast_index,
            } => self.enum_impl(value, by_ordinal, *unknown, *cast_index, d)?,
            E::Control { page, control, runtime } => {
                let a = self.expr_any(page)?;
                self.aux(
                    AuxSite::Control {
                        control: *control,
                        runtime: *runtime,
                    },
                    d,
                    a,
                );
            }
            E::FieldOf(base, pos) => {
                let a = self.expr_any(base)?;
                self.aux(AuxSite::FieldOf { pos: *pos }, d, a);
            }
            E::IndexOf(base, dims, idx) => self.index_of_into(base, dims, idx, d)?,
            E::QueryColumn { query, column } => self.query_column(query, *column, d)?,
            E::VarSectionValue(inner) | E::CompoundFieldValue(inner) => self.expr_into(inner, d)?,
            E::TddFit { max, why, inner } | E::FitOrRefuse { max, why, inner } => self.fit_into(*max, why, inner, d)?,
            E::TddStub { stub, args, ty } => {
                // The arguments run left to right for what they do, as a call's would; the stub reads none of them.
                for a in args {
                    self.expr_any(a)?;
                }
                self.aux(
                    AuxSite::TddStub {
                        stub: stub.clone(),
                        ty: ty.clone(),
                    },
                    d,
                    d,
                );
            }
            E::Refused(why) => self.fault(FaultKind::Unsupported(why.clone())),
            E::Fail { message, code } => self.fault(FaultKind::Error {
                message: message.clone(),
                code: code.clone(),
            }),
            E::ControlAddInCall {
                control,
                page,
                as_declared,
                args,
            } => self.add_in_call(control, page, *as_declared, args)?,
            // A builtin no native implements: it is refused before an operand is evaluated.
            E::Builtin { id, .. } => self.fault(FaultKind::Unsupported(format!("builtin {id}"))),
        }
        // Temporaries used inside `e` are free again; `d` itself stays allocated by the caller.
        self.next = mark;
        Ok(())
    }

    /// The tests of the labels of `case` or of `in [...]` on the value in `a`: the jumps (to patch) taken on a match.
    /// A label is evaluated when it is reached, in order, and the first that matches ends the tests, as before.
    fn label_tests(&mut self, a: u16, labels: &'a [ir::SetElem]) -> R<Vec<usize>> {
        let mut hits = Vec::new();
        for l in labels {
            match l {
                ir::SetElem::One(e) => {
                    let b = self.expr_copy(e)?;
                    hits.push(self.emit(Op::JumpEq { a, b, t: 0 }));
                }
                ir::SetElem::Range(lo, hi) => {
                    let mut fails = Vec::new();
                    if let Some(lo) = lo {
                        let b = self.expr_copy(lo)?;
                        fails.push(self.emit(Op::JumpLt { a, b, t: 0 }));
                    }
                    if let Some(hi) = hi {
                        let b = self.expr_copy(hi)?;
                        fails.push(self.emit(Op::JumpGt { a, b, t: 0 }));
                    }
                    hits.push(self.emit(Op::Jump { t: 0 }));
                    let next = self.here();
                    for f in fails {
                        self.patch(f, next);
                    }
                }
            }
        }
        Ok(hits)
    }

    /// `p` with the index expressions of it evaluated now, into registers that stay allocated until the instruction that
    /// uses the place has run; the place that comes back reads them as locals.
    fn rplace(&mut self, p: &'a ir::Place) -> R<ir::Place> {
        Ok(match p {
            ir::Place::Local(_) | ir::Place::Global(_) | ir::Place::BaseGlobal(_) | ir::Place::ExtGlobal(..) => {
                p.clone()
            }
            ir::Place::Field(base, pos) => ir::Place::Field(Box::new(self.rplace(base)?), *pos),
            ir::Place::RecGlobal(base, o, slot) => ir::Place::RecGlobal(Box::new(self.rplace(base)?), *o, *slot),
            ir::Place::Index(base, idx) => {
                let base = self.rplace(base)?;
                let mut regs = Vec::with_capacity(idx.len());
                for e in idx {
                    let r = self.expr_copy(e)?;
                    self.keep(r);
                    regs.push(ir::Expr::Load(ir::Place::Local(r as usize)));
                }
                ir::Place::Index(Box::new(base), regs)
            }
        })
    }

    /// `ir::Expr::TddFit` and `ir::Expr::FitOrRefuse`: `inner`, refused when it is a text longer than `max`.
    fn fit_into(&mut self, max: u32, why: &str, inner: &'a ir::Expr, d: u16) -> R<()> {
        let a = self.expr_any(inner)?;
        let why = why.to_string();
        self.aux(AuxSite::Fit { max, why }, d, a);
        Ok(())
    }

    /// `c ? a : b`: each branch writes its value into `d`.
    fn ternary_into(&mut self, c: &'a ir::Expr, a: &'a ir::Expr, b: &'a ir::Expr, d: u16) -> R<()> {
        let jf = self.cond_jump(c, 0)?;
        self.expr_into(a, d)?;
        let jend = self.emit(Op::Jump { t: 0 });
        let else_at = self.here();
        self.patch(jf, else_at);
        self.expr_into(b, d)?;
        let end = self.here();
        self.patch(jend, end);
        Ok(())
    }

    /// `Call()[i]` (`ir::Expr::IndexOf`): the array the call returned, then each index in order, are held in temporaries and the
    /// element is read off the array (`Session::returned_element`).
    fn index_of_into(&mut self, base: &'a ir::Expr, dims: &[u32], idx: &'a [ir::Expr], d: u16) -> R<()> {
        let a = self.expr_copy(base)?;
        self.keep(a);
        let mut regs = Vec::with_capacity(idx.len());
        for e in idx {
            let r = self.expr_copy(e)?;
            self.keep(r);
            regs.push(r);
        }
        self.aux(
            AuxSite::IndexOf {
                dims: dims.to_vec(),
                indexes: regs,
            },
            d,
            a,
        );
        Ok(())
    }

    /// A query column read.
    fn query_column(&mut self, query: &'a ir::Expr, column: usize, d: u16) -> R<()> {
        let a = self.expr_any(query)?;
        self.aux(AuxSite::QueryColumn { column }, d, a);
        Ok(())
    }

    fn arg_regs(&mut self, args: &'a [ir::Arg]) -> R<(Vec<u16>, Vec<ir::Arg>)> {
        let mut regs = Vec::with_capacity(args.len());
        let mut out = Vec::with_capacity(args.len());
        for (i, a) in args.iter().enumerate() {
            let rest_pure = args[i + 1..].iter().all(arg_pure);
            let (r, arg) = self.arg_reg(a, rest_pure)?;
            regs.push(r);
            out.push(arg);
        }
        Ok((regs, out))
    }

    /// Compiles a call, property or constructor of a .NET type (`ir::Expr::DotNet`) into `d`; any other expression is left alone.
    fn dotnet_into(&mut self, e: &'a ir::Expr, d: u16) -> R<()> {
        let ir::Expr::DotNet { ty, receiver, op, args } = e else {
            return Ok(());
        };
        let recv = receiver.as_deref().map(|r| self.expr_copy(r)).transpose()?;
        let (arg_regs, site_args) = self.arg_regs(args)?;
        self.chunk.dotnets.push(DotNetSite {
            ty: *ty,
            result_ty: None,
            op: op.clone(),
            recv,
            arg_regs,
            args: site_args,
            header_pos: None,
        });
        let s = (self.chunk.dotnets.len() - 1) as u32;
        self.emit(Op::DotNet { s, d });
        Ok(())
    }

    /// Notes at run time each argument of a call that hands a RecordRef place to a `var` Variant parameter of `callee` (object,
    /// routine): `VariantRefs::note_bound_to_var`. `regs`: the registers of `args`.
    fn note_refs_into_var_variant(&mut self, callee: Option<(usize, usize)>, args: &[ir::Arg], regs: &[u16]) {
        let program = self.program;
        let Some((object, routine)) = callee else { return };
        let r = &program.objects[object].routines[routine];
        for (i, (a, reg)) in args.iter().zip(regs).enumerate() {
            let into_var_variant =
                r.by_var.get(i) == Some(&true) && matches!(r.locals.get(i).map(|s| &s.ty), Some(RtType::Variant));
            // A variable known to be a Variant is what BC takes there; the type of every other place is read at run time.
            if let ir::Arg::Ref(place) = a
                && into_var_variant
                && !matches!(self.variable_ty(place), Some(RtType::Variant))
            {
                let place = place.clone();
                self.aux(AuxSite::IntoVarVariant { place }, *reg, *reg);
            }
        }
    }

    /// The declared type of a local variable, a parameter or a global; `None` for any other place.
    fn variable_ty(&self, p: &ir::Place) -> Option<&RtType> {
        match p {
            ir::Place::Local(i) => self.locals_ty.get(*i),
            ir::Place::Global(i) => self.program.objects[self.object].globals.get(*i).map(|g| &g.ty),
            _ => None,
        }
    }

    /// The register of one call or builtin argument. A local is used in place when the arguments after it cannot write
    /// it; the register stays allocated until the instruction runs (the caller resets the temporaries per statement).
    /// The register of one argument, and the argument as the site keeps it: a value blanked, a place with its indexes in registers.
    /// [`Self::arg_reg`]; `receiver_of`: the builtin `a` is the receiver of. A global passed by reference as the receiver
    /// of a builtin that may write it and read nothing it held (`single_unmeasured::receiver_unread`) loads with
    /// `Op::LoadGlobalUnread`, and the write-back of `arg_reg`'s `Arg::Ref` stays. Every other argument reads.
    fn operand_reg(
        &mut self,
        a: &'a ir::Arg,
        rest_pure: bool,
        receiver_of: Option<al_builtins::builtin_id::BuiltinId>,
    ) -> R<(u16, ir::Arg)> {
        match a {
            ir::Arg::Ref(p @ ir::Place::Global(g)) if receiver_of.is_some_and(receiver_unread) => {
                let d = self.alloc()?;
                self.emit(Op::LoadGlobalUnread { d, i: *g as u32 });
                self.keep(d);
                Ok((d, ir::Arg::Ref(p.clone())))
            }
            // A Media or MediaSet field whose read depends on the method (`records/uncreated_import.rs`).
            ir::Arg::Ref(p @ ir::Place::Field(..)) if receiver_of.is_some_and(crate::records::reads_imported_media) => {
                let how = PlaceRead::MediaReceiver(receiver_of.expect("checked"));
                self.ref_reg(p, how)
            }
            // `CurrPage.<part>.Page.Update`: the part's page is taken for a call that reads nothing back.
            ir::Arg::Value(ir::Expr::Control {
                control, runtime: true, ..
            }) if receiver_of.is_some_and(crate::pages::updates_a_page) => {
                let r = self.arg_reg(a, rest_pure)?;
                if let Some(site) = self.chunk.aux.last_mut() {
                    *site = AuxSite::UpdatedPart { control: *control };
                }
                Ok(r)
            }
            _ => self.arg_reg(a, rest_pure),
        }
    }

    fn arg_reg(&mut self, a: &'a ir::Arg, rest_pure: bool) -> R<(u16, ir::Arg)> {
        let blank = late_interface_args::blank();
        match a {
            ir::Arg::Value(e) => {
                if rest_pure {
                    let r = self.expr_any(e)?;
                    self.keep(r);
                    Ok((r, blank))
                } else {
                    let r = self.expr_copy(e)?;
                    self.keep(r);
                    Ok((r, blank))
                }
            }
            ir::Arg::Ref(ir::Place::Local(i)) if rest_pure => {
                Ok((u16::try_from(*i).map_err(|_| ())?, ir::Arg::Ref(ir::Place::Local(*i))))
            }
            ir::Arg::Ref(p) => self.ref_reg(p, PlaceRead::Reference),
        }
    }

    /// The register of an argument passed by reference at `p`, read as `how` says.
    fn ref_reg(&mut self, p: &'a ir::Place, how: PlaceRead) -> R<(u16, ir::Arg)> {
        let rp = self.rplace(p)?;
        let d = self.alloc()?;
        let pi = self.place(&rp);
        self.emit(Op::ReadPlace { d, p: pi, how });
        Ok((d, ir::Arg::Ref(rp)))
    }

    /// Keeps a temporary allocated past the end of the expression that made it.
    fn keep(&mut self, r: u16) {
        if !self.is_local(r) && r >= self.next {
            self.next = r + 1;
            self.max = self.max.max(self.next);
        }
    }

    // ---- statements ----

    fn block(&mut self, stmts: &'a [ir::Stmt]) -> R<()> {
        if self.captured {
            return self.block_captured(stmts);
        }
        for s in stmts {
            let mark = self.next;
            self.stmt(s)?;
            self.next = mark;
        }
        Ok(())
    }

    /// A block as the capture sees it: a marker and the statement after it are one statement (`exec_block_captured`).
    fn block_captured(&mut self, stmts: &'a [ir::Stmt]) -> R<()> {
        let mut i = 0;
        while i < stmts.len() {
            let mark = self.next;
            if let ir::Stmt::Pos(p) = &stmts[i] {
                self.stmt(&stmts[i])?;
                self.emit(Op::CapHit { p: *p });
                // Markers of an assumption sit between the position and its statement.
                let mut j = i + 1;
                while let Some(m @ (ir::Stmt::Assume(_) | ir::Stmt::TddMark(_))) = stmts.get(j) {
                    self.stmt(m)?;
                    j += 1;
                }
                if let Some(next) = stmts.get(j) {
                    self.emit(Op::CapBegin { p: *p });
                    self.cap_depth += 1;
                    self.stmt(next)?;
                    self.cap_depth -= 1;
                    self.chunk.cap_sites.push(CapSite {
                        pos: *p,
                        writes: crate::capture::written_locals(next),
                        field: crate::capture::assigned_field(next),
                    });
                    let s = (self.chunk.cap_sites.len() - 1) as u32;
                    self.emit(Op::CapEnd { s });
                    self.next = mark;
                    i = j + 1;
                    continue;
                }
                self.next = mark;
                i = j;
                continue;
            }
            self.stmt(&stmts[i])?;
            self.next = mark;
            i += 1;
        }
        Ok(())
    }

    /// A loop statement starts: the register for the capture's id of it (captured form), after its `Enter` op.
    fn cap_loop_enter(&mut self) -> R<Option<u16>> {
        if !self.captured {
            return Ok(None);
        }
        let d = self.alloc()?;
        self.emit(Op::CapLoopEnter { d });
        Ok(Some(d))
    }

    fn cap_loop_pass(&mut self, lid: Option<u16>) {
        if let Some(a) = lid {
            self.emit(Op::CapLoopPass { a });
        }
    }

    fn cap_loop_exit(&mut self, lid: Option<u16>) {
        if let Some(a) = lid {
            self.emit(Op::CapLoopExit { a });
        }
    }

    /// The pops a `break` or `continue` needs before it leaves the statements open inside the innermost loop.
    fn cap_pops(&mut self) {
        if let Some(depth) = self.loops.last().map(|l| l.depth) {
            for _ in depth..self.cap_depth {
                self.emit(Op::CapPop);
            }
        }
    }

    fn patch_all(&mut self, list: Vec<usize>, to: u32) {
        for at in list {
            self.patch(at, to);
        }
    }

    /// `foreach var in collection do body`.
    fn foreach(&mut self, var: &'a ir::Place, collection: &'a ir::Expr, body: &'a [ir::Stmt]) -> R<()> {
        let coll = self.expr_copy(collection)?;
        // An error the DotNet member of the header raises is reported at the line of the first statement of the body
        // (corpus:"LT Y44 Zip Create Mode"/Zip_EntriesInCreateMode#'stack_list_create', corpus:"LT Y44 Zip Create Mode"/Zip_EntriesInCreateMode, Zip_EntriesInCreateMode `stack_list_create`
        // `List line 5` for `foreach ZipArchiveEntry in ZipArchive.Entries() do` at line 4 of the routine; corpus PR 962).
        if let (ir::Expr::DotNet { .. }, Some(ir::Stmt::Pos(p)), Some(site)) =
            (collection, body.first(), self.chunk.dotnets.last_mut())
        {
            site.header_pos = Some(*p);
        }
        let rvar = self.rplace(var)?;
        let lid = if self.captured { Some(self.alloc()?) } else { None };
        let items = self.alloc()?;
        let at = self.alloc()?;
        let watch = self.alloc()?;
        let ver = self.alloc()?;
        self.chunk.foreachs.push(ForeachSite {
            var: rvar,
            coll,
            items,
            at,
            watch,
            ver,
            collection: matches!(collection, ir::Expr::Load(_)).then(|| collection.clone()),
            cap_loop: lid,
        });
        let site = (self.chunk.foreachs.len() - 1) as u32;
        self.emit(Op::ForeachInit { s: site });
        let top = self.here();
        let next = self.emit(Op::ForeachNext { s: site, t: 0 });
        self.note_param_write(var)?;
        // Each round, as the other loops (al-runner issue 9941: nested `foreach` ran past the time limit).
        self.emit(Op::CheckStop);
        self.loops.push(LoopCtx {
            depth: self.cap_depth,
            brk: Vec::new(),
            cont: Vec::new(),
        });
        let mark = self.next;
        self.block(body)?;
        self.next = mark;
        let l = self.loops.pop().ok_or(())?;
        self.emit(Op::Jump { t: top });
        let end = self.here();
        if let Some(a) = lid {
            self.emit(Op::CapLoopExit { a });
        }
        self.emit(Op::Clear { a: items });
        self.patch(next, end);
        self.patch_all(l.cont, top);
        self.patch_all(l.brk, end);
        Ok(())
    }

    fn stmt(&mut self, s: &'a ir::Stmt) -> R<()> {
        use ir::Stmt as S;
        match s {
            S::Pos(p) => {
                self.emit(Op::Pos { p: *p });
                if self.debug {
                    self.emit(Op::DbgHit { p: *p });
                }
            }
            S::Assign(p, e) => self.assign(p, e)?,
            S::Expr(e) => {
                let d = self.alloc()?;
                self.expr_into(e, d)?;
                self.emit(Op::Clear { a: d });
            }
            S::If(c, t, e) => {
                let test = self.here();
                let jf = self.cond_jump(c, 0)?;
                let then_at = self.here();
                self.block(t)?;
                if e.is_empty() {
                    let end = self.here();
                    self.patch(jf, end);
                    self.note_open_if(c, test..then_at, [(t, then_at..end), (e, end..end)]);
                } else {
                    let jend = self.emit(Op::Jump { t: 0 });
                    let else_at = self.here();
                    self.patch(jf, else_at);
                    self.block(e)?;
                    let end = self.here();
                    self.patch(jend, end);
                    self.note_open_if(c, test..then_at, [(t, then_at..jend as u32), (e, else_at..end)]);
                }
            }
            S::While(c, body) => {
                let saved = self.alloc()?;
                self.emit(Op::SavePos { d: saved });
                let lid = self.cap_loop_enter()?;
                let top = self.here();
                let mark = self.next;
                let jf = self.cond_jump(c, 0)?;
                self.next = mark;
                self.emit(Op::CheckStop);
                self.cap_loop_pass(lid);
                self.loops.push(LoopCtx {
                    depth: self.cap_depth,
                    brk: Vec::new(),
                    cont: Vec::new(),
                });
                self.block(body)?;
                let l = self.loops.pop().ok_or(())?;
                let cont = self.here();
                self.emit(Op::RestorePos { a: saved });
                self.emit(Op::Jump { t: top });
                let end = self.here();
                self.cap_loop_exit(lid);
                self.patch(jf, end);
                self.patch_all(l.cont, cont);
                self.patch_all(l.brk, end);
            }
            S::Repeat(body, until) => {
                let saved = self.alloc()?;
                self.emit(Op::SavePos { d: saved });
                let lid = self.cap_loop_enter()?;
                let top = self.here();
                self.emit(Op::CheckStop);
                self.cap_loop_pass(lid);
                self.loops.push(LoopCtx {
                    depth: self.cap_depth,
                    brk: Vec::new(),
                    cont: Vec::new(),
                });
                self.block(body)?;
                let l = self.loops.pop().ok_or(())?;
                let cont = self.here();
                self.emit(Op::RestorePos { a: saved });
                let mark = self.next;
                self.cond_jump(until, top)?;
                self.next = mark;
                let end = self.here();
                self.cap_loop_exit(lid);
                self.patch_all(l.cont, cont);
                self.patch_all(l.brk, end);
            }
            S::For {
                var,
                from,
                to,
                down,
                body,
            } => {
                let i = self.alloc()?;
                let end_reg = self.alloc()?;
                let lid = if self.captured { Some(self.alloc()?) } else { None };
                // The loop variable holds the start value before the end bound is evaluated, so an end bound that reads
                // it sees the start (corpus master language/ControlFlow.al:667-743, al-runner issue 7458).
                let fr = self.expr_copy(from)?;
                let rvar = self.rplace(var)?;
                let int_local = match var {
                    ir::Place::Local(v) if matches!(self.locals_ty.get(*v), Some(RtType::Integer)) => {
                        u16::try_from(*v).ok()
                    }
                    _ => None,
                };
                self.chunk.fors.push(ForSite {
                    var: rvar,
                    down: *down,
                    from: fr,
                    to: 0,
                    i,
                    end: end_reg,
                    int_local,
                    cap_loop: lid,
                });
                let site = (self.chunk.fors.len() - 1) as u32;
                self.emit(Op::ForStart { s: site });
                self.note_param_write(var)?;
                let tr = self.expr_any(to)?;
                self.chunk.fors[site as usize].to = tr;
                self.emit(Op::ForInit { s: site });
                if let Some(d) = lid {
                    self.emit(Op::CapLoopEnter { d });
                }
                let top = self.here();
                let test = self.emit(Op::ForTest { s: site, t: 0 });
                self.emit(Op::CheckStop);
                self.emit(Op::ForSet { s: site });
                self.loops.push(LoopCtx {
                    depth: self.cap_depth,
                    brk: Vec::new(),
                    cont: Vec::new(),
                });
                let mark = self.next;
                self.block(body)?;
                self.next = mark;
                let l = self.loops.pop().ok_or(())?;
                let cont = self.here();
                self.emit(Op::ForNext { s: site });
                self.emit(Op::Jump { t: top });
                let end = self.here();
                if let Some(a) = lid {
                    self.emit(Op::CapLoopExit { a });
                }
                self.patch(test, end);
                self.patch_all(l.cont, cont);
                self.patch_all(l.brk, end);
            }
            S::Exit(None) => {
                self.emit(Op::Ret);
            }
            S::Exit(Some(ir::Expr::Convert(t @ (RtType::Text(_) | RtType::Code(_)), inner)))
                if is_fieldref_value(inner) =>
            {
                self.field_value_exit(t, inner)?;
            }
            S::Exit(Some(e)) => {
                self.mark_measured(e);
                let a = self.expr_any(e)?;
                self.emit(Op::RetVal { a });
            }
            S::Break => match self.loops.last_mut() {
                Some(_) => {
                    self.cap_pops();
                    let at = self.emit(Op::Jump { t: 0 });
                    if let Some(l) = self.loops.last_mut() {
                        l.brk.push(at);
                    }
                }
                None => {
                    self.emit(Op::RaiseBreak);
                }
            },
            S::Continue => match self.loops.last_mut() {
                Some(_) => {
                    self.cap_pops();
                    let at = self.emit(Op::Jump { t: 0 });
                    if let Some(l) = self.loops.last_mut() {
                        l.cont.push(at);
                    }
                }
                None => {
                    self.emit(Op::RaiseContinue);
                }
            },
            S::Case {
                scrutinee,
                branches,
                otherwise,
            } => {
                let a = self.expr_copy(scrutinee)?;
                let mut ends = Vec::new();
                let (mut tests, mut bodies) = (Vec::new(), Vec::new());
                for (labels, body) in branches {
                    let test = self.here();
                    let hits = self.label_tests(a, labels)?;
                    let miss = self.emit(Op::Jump { t: 0 });
                    let hit_at = self.here();
                    for h in hits {
                        self.patch(h, hit_at);
                    }
                    self.emit(Op::Clear { a });
                    self.block(body)?;
                    tests.push((&labels[..], test..hit_at));
                    bodies.push((&body[..], hit_at..self.here()));
                    ends.push(self.emit(Op::Jump { t: 0 }));
                    let next = self.here();
                    self.patch(miss, next);
                }
                let else_at = self.here();
                self.emit(Op::Clear { a });
                self.block(otherwise)?;
                let end = self.here();
                bodies.push((&otherwise[..], else_at..end));
                self.note_open_case(tests, bodies);
                for j in ends {
                    self.patch(j, end);
                }
            }
            S::AssertError(body) => {
                let at = self.emit(Op::Assert {
                    end: 0,
                    from: self.next,
                    lone: LoneBody::of(body),
                });
                self.block(body)?;
                let end = self.here();
                if let Op::Assert { end: e, .. } = &mut self.chunk.code[at] {
                    *e = end;
                }
            }
            S::Foreach { var, collection, body } => self.foreach(var, collection, body)?,
            S::Assume(a) => {
                self.emit(Op::Assume { a: *a });
            }
            // `--tdd` (ADR-051 decision 10): the stub is noted as reached; the slot it writes is a scratch one.
            S::TddMark(stub) => {
                let mark = self.next;
                let t = self.alloc()?;
                self.aux(
                    AuxSite::TddStub {
                        stub: stub.clone(),
                        ty: None,
                    },
                    t,
                    t,
                );
                self.next = mark;
            }
        }
        Ok(())
    }

    /// A DotNet call stored into a DotNet variable (lowered as `Convert(DotNet(i), call)`): its site records the variable's
    /// declared type, the type argument of a generic-only method (`dotnet_apply`). The call's site is the last one pushed
    /// (after the sites of its arguments).
    fn note_dotnet_result_ty(&mut self, t: &RtType, inner: &ir::Expr) {
        if let (
            RtType::DotNet(i),
            ir::Expr::DotNet {
                op: ir::DotNetOp::Call(_),
                ..
            },
        ) = (t, inner)
            && let Some(site) = self.chunk.dotnets.last_mut()
        {
            site.result_ty = Some(*i as usize);
        }
    }

    /// `p := e`. The one place that notes a parameter write of an assignment: `store_assigned` does it for a Decimal parameter
    /// (checked before the store), `note_param_write` for every other.
    fn assign(&mut self, p: &'a ir::Place, e: &'a ir::Expr) -> R<()> {
        self.store_assigned(p, e)?;
        if !matches!(p, ir::Place::Local(i) if self.var_decimal_param(*i)) {
            self.note_param_write(p)?;
        }
        Ok(())
    }

    fn store_assigned(&mut self, p: &'a ir::Place, e: &'a ir::Expr) -> R<()> {
        self.mark_measured(e);
        // `S += x` and `S := S + x` on a text variable append in place: the append routine does it.
        if let (ir::Place::Local(_) | ir::Place::Global(_), ir::Expr::Convert(RtType::Text(_), inner)) = (p, e) {
            if let ir::Expr::Binary(ir::BinOp::Add, l, _) = &**inner {
                if matches!(&**l, ir::Expr::Load(lp) if lp == p) {
                    let ir::Expr::Convert(RtType::Text(max), inner) = e else {
                        unreachable!("matched above")
                    };
                    let ir::Expr::Binary(_, _, r) = &**inner else {
                        unreachable!("matched above")
                    };
                    // The old value is read before `x` is evaluated.
                    let old = self.alloc()?;
                    let pi = self.place(p);
                    self.emit(Op::ReadPlace {
                        d: old,
                        p: pi,
                        how: PlaceRead::Reference,
                    });
                    let a = self.expr_any(r)?;
                    self.chunk.appends.push(AppendSite {
                        place: p.clone(),
                        max: *max,
                    });
                    let s = (self.chunk.appends.len() - 1) as u32;
                    self.emit(Op::AppendText { s, old, a });
                    return Ok(());
                }
            }
        }
        // `G := x` where `x` is made without `G` replaces the value without using it: after a guard that read `G`, the
        // refill (ADR-066 amendment 3, R1b; `WhenGotGLSetup := CurrentDateTime` in Get Shortcut Dimension Values). The
        // note is emitted after `x` is evaluated, just before the store: code that `x` calls may read `G` first.
        let single = match p {
            ir::Place::Global(g) if free_of_global(e, *g, 0) => Some((*g as u32, SingleWriteKind::Replace)),
            _ => None,
        };
        if self.variant_copy(p, e, single)? {
            return Ok(());
        }
        match p {
            // `FieldRef.Value` into a local, parameter or named return value of type Date, Time or DateTime (al-builtins
            // `fieldref_value_temporal`, which owns the measured cells and refuses the rest). A global, a field, an array element,
            // an argument and an exit value convert as `Op::Convert` does.
            ir::Place::Local(i)
                if let ir::Expr::Convert(t @ (RtType::Date | RtType::Time | RtType::DateTime), inner) = e
                    && is_fieldref_value(inner)
                    && let Some(slot) = self.temporal_slot(*i) =>
            {
                let i = u16::try_from(*i).map_err(|_| ())?;
                let a = self.expr_any(inner)?;
                self.chunk.types.push(t.clone());
                let t = (self.chunk.types.len() - 1) as u32;
                let d = self.alloc()?;
                self.emit(Op::ConvertFieldValue {
                    d,
                    a,
                    t,
                    slot: Some(slot),
                    site: FieldValueSite::Measured,
                });
                let pi = self.place(p);
                self.emit(Op::StoreLocal { i, a: d, p: pi });
            }
            // A `var` Option parameter declared without members may hold its caller's members, one declared with members a
            // value that carries another list or none (`var_option::may_keep_carried`): its stores go through `write_as`
            // (`var_option::param_store`).
            ir::Place::Local(i)
                if self.by_var.get(*i) == Some(&true)
                    && matches!(self.locals_ty.get(*i), Some(RtType::Option(m)) if al_builtins::option_members::memberless(m))
                    || self.kept_params.get(*i) == Some(&true) =>
            {
                self.store_place(p, e, single)?;
            }
            // An element of an array of memberless Options stored from a variable of the `var` section (`var_option::element_store`).
            ir::Place::Index(..) if let ir::Expr::VarSectionValue(inner) = e => {
                let a = self.expr_copy(inner)?;
                let rp = self.rplace(p)?;
                let p = self.place(&rp);
                self.emit(Op::StoreVarSectionValue { p, a });
            }
            // The value is checked before the store, which a field bound to the parameter may raise on, and the store marks the
            // parameter written (`var_decimal_field`).
            ir::Place::Local(i) if self.var_decimal_param(*i) => {
                let store = crate::var_decimal_field::store_kind(*i, e, &self.locals_ty, self.params, self.by_var);
                let i = u16::try_from(*i).map_err(|_| ())?;
                let a = self.expr_any(e)?;
                self.aux(AuxSite::VarParam { i, store: Some(store) }, a, a);
                let pi = self.place(p);
                self.emit(Op::StoreLocal { i, a, p: pi });
            }
            // A local of a typed kind takes a proven value of that kind straight into its register.
            ir::Place::Local(i)
                if self.locals_ty.get(*i).and_then(of_rt).is_some_and(|t| {
                    let inner = if let ir::Expr::Convert(_, x) = e { x } else { e };
                    self.tys.expr_ty(inner) == Some(t)
                }) =>
            {
                let i = u16::try_from(*i).map_err(|_| ())?;
                let inner = if let ir::Expr::Convert(_, x) = e { x } else { e };
                self.expr_into(inner, i)?;
            }
            ir::Place::Local(i) => {
                let i = u16::try_from(*i).map_err(|_| ())?;
                let a = self.expr_any(e)?;
                let pi = self.place(p);
                self.emit(Op::StoreLocal { i, a, p: pi });
            }
            _ => self.store_place(p, e, single)?,
        }
        Ok(())
    }

    /// Whether local `i` is a `var` Decimal parameter: a value past the range raises before the store when a field is bound to it
    /// (`Session::var_param_store`).
    fn var_decimal_param(&self, i: usize) -> bool {
        matches!(self.locals_ty.get(i), Some(RtType::Decimal)) && self.field_param(i)
    }

    /// Whether local `i` is a `var` parameter a record field can be handed to (`var_decimal_field::may_bind_fields`).
    fn field_param(&self, i: usize) -> bool {
        !self.trigger
            && i < self.params
            && self.by_var.get(i) == Some(&true)
            && (self.locals_ty.get(i)).is_some_and(crate::var_decimal_field::field_type)
    }

    /// A statement wrote `place`: when it is a `var` parameter a field can be handed to (`field_param`), or a character of one,
    /// the write is noted after the store (`Session::var_param_store`). A `for` writes its variable also without an
    /// iteration, a `foreach` over an empty list does not (assumption `load-fields-written`).
    fn note_param_write(&mut self, place: &'a ir::Place) -> R<()> {
        let base = match place {
            ir::Place::Index(base, _) => base,
            _ => place,
        };
        if let ir::Place::Local(i) = base
            && self.field_param(*i)
        {
            let i = u16::try_from(*i).map_err(|_| ())?;
            self.aux(AuxSite::VarParam { i, store: None }, i, i);
        }
        Ok(())
    }

    /// The slot of local `i` for `fieldref_value_temporal`: a parameter (`var` or by value), the named return value, or a local
    /// declared in a procedure. A trigger's locals are not measured.
    fn temporal_slot(&self, i: usize) -> Option<al_builtins::fieldref_value_temporal::TemporalSlot> {
        use al_builtins::fieldref_value_temporal::TemporalSlot as S;
        // The probes measured procedures only: a trigger's parameters and locals refuse.
        if self.trigger {
            return None;
        }
        if i < self.params {
            return Some(if self.by_var.get(i) == Some(&true) {
                S::VarParam
            } else {
                S::ByValueParam
            });
        }
        Some(if self.ret_local == Some(i) {
            S::NamedReturn
        } else {
            S::PlainLocal
        })
    }

    /// `p := e` through `Op::StorePlace`, which writes through `Session::write_as`.
    fn store_place(&mut self, p: &'a ir::Place, e: &'a ir::Expr, single: Option<(u32, SingleWriteKind)>) -> R<()> {
        let a = if has_index(p) {
            self.expr_copy(e)?
        } else {
            self.expr_any(e)?
        };
        let rp = self.rplace(p)?;
        // A field read stored in a global or an array element: a Blob moves first (`blob_transfer::FieldRead`).
        if let Some(mut read) = self.blob_field_read(e).filter(|_| FieldRead::stored_in(p)) {
            read.global = matches!(p, ir::Place::Global(_));
            self.emit(Op::BlobFieldRead { r: a, read });
        }
        let pi = self.place(&rp);
        if let Some((i, kind)) = single {
            self.emit(Op::SingleWrite { i, kind });
        }
        let fr = matches!(p, ir::Place::Field(..)) && is_fieldref_value(e);
        // Only the compound form al-sema marks: an explicit `field := field op x` is an ordinary assignment.
        let own = match e {
            ir::Expr::CompoundFieldValue(v) => match v.unconverted() {
                ir::Expr::Binary(op, ..) => Some(*op),
                _ => None,
            },
            _ => None,
        };
        self.emit(Op::StorePlace { p: pi, a, fr, own });
        Ok(())
    }

    /// `p := Convert(Variant, x)` where `x` may be a Variant (`variant_copy::source_of`): a site of `variant_copy.rs`, which
    /// decides at run time what a temporary record does there. False for every other assignment.
    /// `single`: the `Op::SingleWrite` of a global `p`, emitted before the store.
    fn variant_copy(&mut self, p: &'a ir::Place, e: &'a ir::Expr, single: Option<(u32, SingleWriteKind)>) -> R<bool> {
        let ir::Expr::Convert(RtType::Variant, inner) = e else {
            return Ok(false);
        };
        let Some(source) = crate::variant_copy::source_of(inner, &self.locals_ty, self.params, self.by_var) else {
            return Ok(false);
        };
        if let ir::Place::Local(i) = p {
            // A local takes `Op::StoreLocal`, as every other value it is assigned; its record goes to the site of its place.
            let i = u16::try_from(*i).map_err(|_| ())?;
            let a = self.expr_any(e)?;
            let at = self.place(p);
            self.chunk.variant_copies.push(crate::variant_copy::VariantCopySite {
                place: p.clone(),
                source,
                at,
            });
            self.emit(Op::StoreLocal { i, a, p: at });
            return Ok(true);
        }
        let a = if has_index(p) {
            self.expr_copy(e)?
        } else {
            self.expr_any(e)?
        };
        let place = self.rplace(p)?;
        self.chunk.variant_copies.push(crate::variant_copy::VariantCopySite {
            place,
            source,
            at: u32::MAX,
        });
        let s = u32::try_from(self.chunk.variant_copies.len() - 1).map_err(|_| ())?;
        if let Some((i, kind)) = single {
            self.emit(Op::SingleWrite { i, kind });
        }
        self.emit(Op::StoreVariantCopy { s, a });
        Ok(true)
    }

    /// Ends the `Op::TryArgs` at `guard` here: the arguments of the call are evaluated. `Op::Call` must be the next instruction:
    /// a trapped error of an argument skips exactly that one (`Session::op_try_args`).
    fn end_try_args(&mut self, guard: Option<usize>) {
        let Some(at) = guard else { return };
        let here = self.here();
        if let Op::TryArgs { end, .. } = &mut self.chunk.code[at] {
            *end = here;
        }
        self.mark_nested_try_args(at);
    }

    /// The arguments of a call that are record field reads (`CallSite::field_reads`).
    fn field_reads(&self, args: &'a [ir::Arg]) -> Box<[(u16, FieldRead)]> {
        args.iter()
            .enumerate()
            .filter_map(|(i, a)| match a {
                ir::Arg::Value(e) => Some((u16::try_from(i).ok()?, self.blob_field_read(e)?)),
                ir::Arg::Ref(_) => None,
            })
            .collect()
    }

    /// `CallSite::record_params` of a call with `args`.
    fn record_params(&self, args: &'a [ir::Arg]) -> Box<[(u16, crate::variant_copy::RecordArg)]> {
        crate::variant_copy::record_params(self.program, args, &self.locals_ty, self.params, self.by_var)
    }

    /// The by-value arguments of a call that are a plain local Record variable of this routine, not a parameter
    /// (`CallSite::local_values`): the lowering hands one into its parameter's type as `Convert(Record, Load(Local))`.
    fn local_values(&self, args: &'a [ir::Arg]) -> Box<[u16]> {
        args.iter()
            .enumerate()
            .filter_map(|(i, a)| match a {
                ir::Arg::Value(ir::Expr::Convert(RtType::Record(..), e))
                    if matches!(&**e, ir::Expr::Load(ir::Place::Local(slot))
                        if *slot >= self.params && matches!(self.locals_ty.get(*slot), Some(RtType::Record(..)))) =>
                {
                    u16::try_from(i).ok()
                }
                _ => None,
            })
            .collect()
    }

    /// The record field read `e` is (`blob_transfer::FieldRead`), unless lowering recorded a scalar type for it: a Blob
    /// field's type is `Other`.
    fn blob_field_read(&self, e: &'a ir::Expr) -> Option<FieldRead> {
        use al_ir::types::ExprTy;
        let inner = match e {
            ir::Expr::Convert(RtType::Variant, x) => &**x,
            e => e,
        };
        matches!(self.tys.lowered.of(inner), ExprTy::Other | ExprTy::Unknown)
            .then(|| FieldRead::of(e, self.params))
            .flatten()
    }
}

fn arg_pure(a: &ir::Arg) -> bool {
    match a {
        ir::Arg::Value(e) => pure(e),
        ir::Arg::Ref(ir::Place::Local(_) | ir::Place::Global(_)) => true,
        ir::Arg::Ref(_) => false,
    }
}

impl<'a> Compiler<'a> {
    /// `e`, the conversion of `inner` into `t`, into register `d`: `Op::ConvertFieldValue` for a `FieldRef.Value()` (at the
    /// site `mark_measured` gave it), `Op::Convert` for any other value.
    fn convert_into(&mut self, e: &'a ir::Expr, t: &RtType, inner: &'a ir::Expr, d: u16) -> R<()> {
        let a = self.expr_any(inner)?;
        self.note_dotnet_result_ty(t, inner);
        let field_value = is_field_value_conversion(t, inner);
        self.chunk.types.push(t.clone());
        let t = (self.chunk.types.len() - 1) as u32;
        if field_value {
            let site = if self.measured.iter().any(|m| std::ptr::eq(*m, e)) {
                FieldValueSite::Measured
            } else {
                FieldValueSite::Other
            };
            self.emit(Op::convert_field_value(d, a, t, site));
        } else {
            self.emit(Op::Convert { d, a, t });
        }
        Ok(())
    }

    /// `e` sits in a place the probes measured for a `FieldRef.Value()` of a Date, Time or DateTime into a number: the
    /// value of an assignment or of `exit` (recordref-fieldref/fieldref-value-convert/FvcTemporalIntoNumberPlaces.al
    /// `<Source>_Places`, corpus PR 1629; issue 9265).
    fn mark_measured(&mut self, e: &'a ir::Expr) {
        if matches!(e, ir::Expr::Convert(_, inner) if is_fieldref_value(inner)) {
            self.measured.push(e);
        }
    }

    /// Whether `e` calls a local procedure of the same object without attributes on the current instance.
    fn calls_own_local_procedure(&self, e: &ir::Expr) -> bool {
        let ir::Expr::Call {
            object,
            routine,
            instance,
            ..
        } = e
        else {
            return false;
        };
        let callee = &self.program.objects[*object].routines[*routine];
        ir::is_same_object_procedure_argument(
            *object == self.object,
            instance.is_none(),
            callee.local,
            !callee.attributes.is_empty(),
        )
    }

    /// The arguments of `e` that sit in a measured place: a by-value argument of a local procedure of the same object
    /// without attributes, called on the current instance (`ir::is_same_object_procedure_argument`), and the value
    /// `List.Add` adds (FvcTemporalIntoNumberPlaces.al `argument`, `list_*`). Other procedures (a codeunit or record
    /// variable's, a global one, a publisher, a TryFunction), other builtins, an interface method and every other place
    /// are not measured.
    fn mark_measured_args(&mut self, e: &'a ir::Expr) {
        let args = match e {
            ir::Expr::Call { args, .. } if self.calls_own_local_procedure(e) => args.as_slice(),
            ir::Expr::Builtin { id, args, .. } if *id == al_builtins::builtin_id::ids::LIST_ADD_1 => args.as_slice(),
            _ => return,
        };
        for a in args {
            if let ir::Arg::Value(v) = a {
                self.mark_measured(v);
            }
        }
    }

    /// `exit(FR.Value())` from a procedure that returns a Text or Code: `Op::ConvertFieldValue` marked as an exit
    /// (al-builtins `fieldref_value_text::fieldref_value_at_exit`, issue 9285).
    fn field_value_exit(&mut self, t: &RtType, inner: &'a ir::Expr) -> R<()> {
        let a = self.expr_any(inner)?;
        self.chunk.types.push(t.clone());
        let t = (self.chunk.types.len() - 1) as u32;
        let d = self.alloc()?;
        self.emit(Op::convert_field_value(d, a, t, FieldValueSite::TextExit));
        self.emit(Op::RetVal { a: d });
        Ok(())
    }
}

/// Whether the object a builtin changes stands in a place. Without a receiver (`Evaluate`) it is a `var` argument, which
/// is always a place.
fn receiver_is_place(receiver: Option<&ir::Arg>) -> bool {
    receiver.is_none_or(|a| matches!(a, ir::Arg::Ref(_) | ir::Arg::Value(ir::Expr::Load(_))))
}

/// A conversion of `FieldRef.Value` into a Text, Code or Blob, or into a number (where a Date, Time or DateTime takes
/// the measured cells in a measured place and refuses elsewhere, `Session::convert_field_value`), which runs
/// `Op::ConvertFieldValue` (as does one into a local Date, Time or DateTime, `Compiler::assign`).
fn is_field_value_conversion(t: &RtType, inner: &ir::Expr) -> bool {
    (matches!(t, RtType::Text(_) | RtType::Code(_))
        || matches!(t, RtType::Library(n) if n.eq_ignore_ascii_case("Blob"))
        || al_builtins::fieldref_value_temporal::is_number_target(t))
        && is_fieldref_value(inner)
}

fn is_fieldref_value(e: &ir::Expr) -> bool {
    matches!(e, ir::Expr::Builtin { id, .. } if *id == al_builtins::builtin_id::ids::FIELDREF_VALUE_1)
}

/// Whether evaluating `e` surely does not read global `g` of the running instance: only shapes known not to (a constant,
/// a local, another global, an operator or a builtin over such operands, a procedure of another instance). A procedure
/// of the same instance may read it, so it does not count.
fn free_of_global(e: &ir::Expr, g: usize, depth: u8) -> bool {
    if depth > 8 {
        return false;
    }
    let ex = |x: &ir::Expr| free_of_global(x, g, depth + 1);
    let arg = |a: &ir::Arg| match a {
        ir::Arg::Value(x) => ex(x),
        ir::Arg::Ref(p) => place_free_of_global(p, g, depth + 1),
    };
    match e {
        ir::Expr::Const(_) => true,
        ir::Expr::Load(p) => place_free_of_global(p, g, depth + 1),
        ir::Expr::Unary(_, a) | ir::Expr::Convert(_, a) => ex(a),
        ir::Expr::Binary(_, a, b) => ex(a) && ex(b),
        ir::Expr::Ternary(a, b, c) => ex(a) && ex(b) && ex(c),
        ir::Expr::Builtin { receiver, args, .. } => receiver.as_deref().is_none_or(arg) && args.iter().all(arg),
        ir::Expr::Call {
            instance: Some(i),
            args,
            ..
        } => ex(i) && args.iter().all(arg),
        _ => false,
    }
}

fn place_free_of_global(p: &ir::Place, g: usize, depth: u8) -> bool {
    if depth > 8 {
        return false;
    }
    match p {
        ir::Place::Local(_) => true,
        ir::Place::Global(h) => *h != g,
        ir::Place::Field(base, _) => place_free_of_global(base, g, depth + 1),
        ir::Place::Index(base, idx) => {
            place_free_of_global(base, g, depth + 1) && idx.iter().all(|x| free_of_global(x, g, depth + 1))
        }
        _ => false,
    }
}

/// `a` is the text of a `TextBuilder.Append` or `AppendLine` and a `CopyStr` whose own arguments are [`pure`]: evaluating it
/// cuts a text the operands hold, so it neither reads nor writes the builder, runs no AL code and cannot suspend. The
/// receiver then stays in place as it does for a pure text. Every other builtin keeps the receiver in a temporary.
fn appended_cut(id: al_builtins::builtin_id::BuiltinId, a: &ir::Arg) -> bool {
    matches!(id, ids::TEXTBUILDER_APPEND_1 | ids::TEXTBUILDER_APPENDLINE_1)
        && matches!(a, ir::Arg::Value(e) if matches!(e.unconverted(),
            ir::Expr::Builtin { id, receiver: None, args, .. } if *id == ids::TEXT_COPYSTR_1
                && args.iter().all(|x| matches!(x, ir::Arg::Value(v) if pure(v)))))
}

/// [`BuiltinSite::in_place_local`]: the local register of the receiver of a builtin that keeps its
/// receiver (`al_builtins::stream::keeps_receiver`) with at most two arguments, when the receiver is that local in place
/// (`arg_reg`) and its declared type is a stream or a TextBuilder.
fn in_place_local<'t>(
    id: al_builtins::builtin_id::BuiltinId,
    receiver_reg: Option<u16>,
    receiver: Option<&ir::Arg>,
    n_args: usize,
    local_ty: impl Fn(usize) -> Option<&'t RtType>,
) -> Option<u16> {
    use al_builtins::library_kind::LibraryKind;
    let Some(ir::Arg::Ref(ir::Place::Local(i))) = receiver else {
        return None;
    };
    let handle = matches!(
        local_ty(*i),
        Some(RtType::Library(
            LibraryKind::InStream | LibraryKind::OutStream | LibraryKind::TextBuilder
        ))
    );
    let r = u16::try_from(*i).ok()?;
    (handle && receiver_reg == Some(r) && n_args <= 2 && al_builtins::stream::keeps_receiver(id)).then_some(r)
}

/// A registered native whose receiver and arguments are all values and that `run_builtin` does not handle itself
/// (`BuiltinSite::plain`).
fn plain_builtin(
    id: al_builtins::builtin_id::BuiltinId,
    vm: bool,
    native: bool,
    receiver: Option<&ir::Arg>,
    args: &[ir::Arg],
) -> bool {
    let by_ref = |a: &ir::Arg| matches!(a, ir::Arg::Ref(_));
    !vm && native
        && id != ids::SYSTEM_CLEAR_1
        && id != ids::SYSTEM_COPYARRAY_1
        && !receiver.is_some_and(by_ref)
        && !args.iter().any(by_ref)
}

mod discarded_operand;
#[cfg(test)]
#[path = "in_place_local_tests.rs"]
mod in_place_local_tests;
mod late_interface_args;
