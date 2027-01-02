//! The bytecode loop. Every instruction calls the helpers of its operation (`ops`, `Session::read`, `write`, ...).

use super::*;
use crate::interp::int;
use crate::interp::literal_beside_literal as beside;
use crate::temp_blob_share::SiteCheck;
use crate::{Frame, Session};
use al_builtins::describe::Describe;
use al_builtins::native::{ErrorOrigin, Signal};
use al_builtins::ops;
use al_builtins::value::{RtType, Value};

/// The value in register `r`: a temporary is moved out (so it holds nothing alive afterwards), a local is cloned.
#[inline(always)]
fn take(f: &mut Frame, r: u16, nl: u16) -> Value {
    if r >= nl {
        std::mem::replace(&mut f.locals[r as usize], Value::Null)
    } else {
        f.locals[r as usize].clone()
    }
}

/// Whether a value owns nothing (no text, no handle): letting go of it needs no drop glue.
#[inline(always)]
fn plain(v: &Value) -> bool {
    matches!(
        v,
        Value::Null
            | Value::Boolean(_)
            | Value::Integer(_)
            | Value::BigInteger(_)
            | Value::Decimal(_)
            | Value::Byte(_)
            | Value::Char(_)
            | Value::Date(..)
            | Value::Time(_)
            | Value::DateTime(_)
            | Value::Duration(_)
            | Value::Guid(_)
            | Value::Enum(..)
    )
}

/// `*slot = v` without the call to the drop glue when the old value owns nothing.
#[inline(always)]
fn set(slot: &mut Value, v: Value) {
    if plain(slot) {
        std::mem::forget(std::mem::replace(slot, v));
    } else {
        *slot = v;
    }
}

/// The capture's id of the loop whose register is `r`.
fn cap_id(f: &Frame, r: u16) -> Option<u32> {
    match f.locals[r as usize] {
        Value::Integer(n) => u32::try_from(n).ok(),
        _ => None,
    }
}

/// Lets go of temporary `r` after an instruction read it by reference.
#[inline(always)]
fn release(f: &mut Frame, r: u16, nl: u16) {
    if r >= nl {
        let slot = &mut f.locals[r as usize];
        if !plain(slot) {
            *slot = Value::Null;
        }
    }
}

/// An operator's result on registers `$a` and `$b` in `run_range`. An error goes on, unless it is a comparison without an answer in
/// the condition of an `if` or a `case` that needs none (`open_branch`, asked by the `RANGED` loop only): then the code after the
/// statement runs next. The names of the loop are passed in, as a macro cannot name them.
macro_rules! or_open {
    ([$s:tt $chunk:ident $f:ident $pc:ident], $result:expr, $a:expr, $b:expr) => {
        match $result {
            Ok(v) => v,
            Err(e) if !RANGED => return Err(e),
            Err(e) => {
                $pc = $s.open_branch($chunk, $f, $pc - 1, ($a, $b), e)?;
                continue;
            }
        }
    };
}

impl Session {
    /// `Op::ReadPlace`: the value of place `p` into register `d`.
    #[inline(always)]
    fn read_place_into(
        &mut self,
        chunk: &Chunk,
        (d, p, how): (u16, u32, PlaceRead),
        f: &mut Frame,
    ) -> Result<(), Signal> {
        let place = &chunk.places[p as usize];
        let v = match how {
            PlaceRead::MediaReceiver(id) => self.read_media_receiver(place, id, f)?,
            how => self.read_place(place, how == PlaceRead::Value, f)?,
        };
        set(&mut f.locals[d as usize], v);
        Ok(())
    }

    /// `Op::StorePlace`: `v` written to place `p`; `own` is the operator of the compound form into a record field.
    fn store_place(
        &mut self,
        chunk: &Chunk,
        p: u32,
        v: Value,
        f: &mut Frame,
        (from_fieldref, own): (bool, Option<ir::BinOp>),
    ) -> Result<(), Signal> {
        let place = &chunk.places[p as usize];
        let v = if from_fieldref && matches!(v, Value::Option(..) | Value::CaptionedOption(_)) {
            self.option_fieldref_assignment(place, v, f)?
        } else {
            v
        };
        mark_assigned_stream(&mut self.stream_variables, &v);
        let how = match own {
            Some(op) => crate::var_option::Store::AssignCompound(op),
            None => crate::var_option::Store::Assign,
        };
        self.write_as(place, v, f, how)
    }

    // Corpus PR 1464, corpus:"LT VarNum Enum Option": FieldRef_Value_OptionToTextAndCode_UsesCaption.
    #[cold]
    fn option_fieldref_assignment(&self, place: &ir::Place, v: Value, f: &Frame) -> Result<Value, Signal> {
        let ty = self.place_type(place, f);
        if !matches!(ty, RtType::Text(_) | RtType::Code(_)) || !self.supported_major() {
            return Ok(al_builtins::conv::option_field_variant::read(
                v,
                matches!(ty, RtType::Variant),
            ));
        }
        let v = al_builtins::conv::option_field_variant::read_text(self, v);
        match al_builtins::fieldref_value_text::fieldref_value_into_text(&v, &ty, self) {
            Some(Ok(text)) => {
                al_builtins::assumptions::assume(al_builtins::assumptions::Assumption::OptionFieldRefToTextField);
                Ok(text)
            }
            Some(Err(Signal::Error(_))) => Err(Signal::unsupported(
                "Option FieldRef.Value caption too long for the destination field (not pinned)",
            )),
            Some(Err(e)) => Err(e),
            None => Ok(v),
        }
    }

    /// `Op::StoreVarSectionValue`: `v`, a variable of the running routine's `var` section, into element place `p` of an
    /// array of memberless Options (`var_option::Store::AssignVarSection`).
    fn store_var_section(&mut self, chunk: &Chunk, p: u32, v: Value, f: &mut Frame) -> Result<(), Signal> {
        self.write_as(
            &chunk.places[p as usize],
            v,
            f,
            crate::var_option::Store::AssignVarSection,
        )
    }

    /// The record, RecordRef or Blob `Op::StoreLocal` stores into local place `p`: a record goes to
    /// `Session::store_variant_copy` when the assignment is a `variant_copy.rs` site, every value else to `write`.
    #[inline(never)]
    fn store_local_held(&mut self, chunk: &Chunk, p: u32, v: Value, f: &mut Frame) -> Result<(), Signal> {
        mark_assigned_stream(&mut self.stream_variables, &v);
        match chunk.variant_copies.iter().find(|site| site.at == p) {
            Some(site) if matches!(v, Value::Record(_)) => self.store_variant_copy(site, v, f),
            _ => self.write(&chunk.places[p as usize], v, f),
        }
    }

    /// `Op::StoreVariantCopy` (a target that is no local), out of the instruction loop: inlined, it made every other
    /// instruction of the loop slower. Only a record needs `Session::store_variant_copy`.
    #[inline(never)]
    fn variant_copy_op(&mut self, chunk: &Chunk, s: u32, a: u16, f: &mut Frame) -> Result<(), Signal> {
        let site = &chunk.variant_copies[s as usize];
        match take(f, a, chunk.nlocals) {
            v @ Value::Record(_) => self.store_variant_copy(site, v, f),
            v => self.write(&site.place, v, f),
        }
    }

    /// Runs `chunk` on frame `f`. The frame's locals already hold the temporaries. The stop flag is checked first, as at
    /// each round of a loop (`Op::CheckStop`): code that calls routines without a loop of its own (recursion, a native
    /// loop that runs a trigger or a subscriber per row) stops at its next call (al-runner issue 9941).
    pub(crate) fn run_chunk(&mut self, chunk: &Chunk, f: &mut Frame) -> Result<(), Signal> {
        self.check_stop()?;
        let end = chunk.code.len();
        // Only the `RANGED` loop asks `open_branch`: the other one stays without that arm (`perf_vm`, IntLoop).
        if chunk.open_branches.is_empty() {
            self.run_range::<false>(chunk, f, 0, end).map(|_| ())
        } else {
            self.run_range::<true>(chunk, f, 0, end).map(|_| ())
        }
    }

    /// Runs the instructions `start..end` and returns where it stopped: `end` when the code ran off its end, otherwise
    /// the target of a jump that left the range (a `break` or `continue` out of an `asserterror` body).
    pub(crate) fn run_range<const RANGED: bool>(
        &mut self,
        chunk: &Chunk,
        f: &mut Frame,
        start: usize,
        end: usize,
    ) -> Result<usize, Signal> {
        let nl = chunk.nlocals;
        let code = &chunk.code[..];
        let mut pc = start;
        /// A typed Integer arithmetic op: the operands are Integers by the compiler's proof; any other kind takes the generic path.
        macro_rules! int_op {
            ($op:ident, $d:expr, $a:expr, $b:expr) => {{
                let (d, a, b) = ($d, $a, $b);
                if let (Value::Integer(x), Value::Integer(y)) = (&f.locals[a as usize], &f.locals[b as usize]) {
                    let n = ops::int_arith(ops::Arith::$op, *x, *y)?;
                    f.locals[d as usize] = Value::Integer(n);
                } else {
                    self.typed_fallback(ir::BinOp::$op, &Value::Null, d, a, b, f, nl, false)?;
                }
            }};
        }

        macro_rules! cmp_op {
            ($op:ident, $cmp:tt, $d:expr, $a:expr, $b:expr) => {{
                let (d, a, b) = ($d, $a, $b);
                if let (Value::Integer(x), Value::Integer(y)) = (&f.locals[a as usize], &f.locals[b as usize]) {
                    let r = *x $cmp *y;
                    f.locals[d as usize] = Value::Boolean(r);
                } else {
                    or_open!([self chunk f pc], self.typed_fallback(ir::BinOp::$op, &Value::Null, d, a, b, f, nl, false), a, b);
                }
            }};
        }

        macro_rules! jump_cmp {
            ($op:ident, $cmp:tt, $a:expr, $b:expr, $t:expr) => {{
                let (a, b) = ($a, $b);
                if let (Value::Integer(x), Value::Integer(y)) = (&f.locals[a as usize], &f.locals[b as usize]) {
                    if !(*x $cmp *y) {
                        pc = $t as usize;
                    }
                } else {
                    Self::note_typed_fallback();
                    let v = or_open!([self chunk f pc], Self::binary_op(ir::BinOp::$op, &f.locals[a as usize], &f.locals[b as usize]), a, b);
                    release(f, a, nl);
                    release(f, b, nl);
                    if !ops::truthy(&v)? {
                        pc = $t as usize;
                    }
                }
            }};
        }

        macro_rules! bool_op {
            ($op:ident, $bit:tt, $d:expr, $a:expr, $b:expr) => {{
                let (d, a, b) = ($d, $a, $b);
                if let (Value::Boolean(x), Value::Boolean(y)) = (&f.locals[a as usize], &f.locals[b as usize]) {
                    let r = *x $bit *y;
                    f.locals[d as usize] = Value::Boolean(r);
                } else {
                    self.typed_fallback(ir::BinOp::$op, &Value::Null, d, a, b, f, nl, false)?;
                }
            }};
        }
        while if RANGED {
            pc.wrapping_sub(start) < end - start
        } else {
            pc < end
        } {
            let op = code[pc];
            pc += 1;
            match op {
                Op::Move { d, a } => {
                    let v = f.locals[a as usize].clone();
                    set(&mut f.locals[d as usize], v);
                }
                Op::Const { d, k } => set(&mut f.locals[d as usize], self.constant_once(&chunk.consts[k as usize])),
                Op::ConstBesideLiteral { d, k } => set(&mut f.locals[d as usize], beside(&chunk.consts[k as usize])),
                Op::LoadGlobal { d, i } | Op::LoadGlobalUnread { d, i } => {
                    let v = self.global_value_as(i as usize, f, matches!(op, Op::LoadGlobal { .. }))?;
                    set(&mut f.locals[d as usize], v);
                }
                Op::SingleWrite { i, kind } => self.single_write_op(i as usize, kind, f),
                Op::ReadPlace { d, p, how } => self.read_place_into(chunk, (d, p, how), f)?,
                Op::StoreLocal { i, a, p } => {
                    let v = take(f, a, nl);
                    // A Blob goes through `write` too: a Variant takes a copy (`blob_transfer::moved`).
                    if matches!(v, Value::Record(_) | Value::Library(..) | Value::Blob(_)) {
                        self.store_local_held(chunk, p, v, f)?;
                    } else {
                        set(&mut f.locals[i as usize], v);
                    }
                }
                Op::StorePlace { p, a, fr, own } => self.store_place(chunk, p, take(f, a, nl), f, (fr, own))?,
                Op::StoreVarSectionValue { p, a } => self.store_var_section(chunk, p, take(f, a, nl), f)?,
                Op::StoreVariantCopy { s, a } => self.variant_copy_op(chunk, s, a, f)?,
                Op::Bin { op, d, a, b } => {
                    let (x, y) = (&f.locals[a as usize], &f.locals[b as usize]);
                    let v = or_open!([self chunk f pc], Self::binary_op(op, x, y), a, b);
                    release(f, a, nl);
                    release(f, b, nl);
                    set(&mut f.locals[d as usize], v);
                }
                Op::ConstI { d, v } => f.locals[d as usize] = Value::Integer(v),
                Op::BinI { op, d, a, b } => {
                    use ir::BinOp as B;
                    let fast = if let (Value::Integer(x), Value::Integer(y)) =
                        (&f.locals[a as usize], &f.locals[b as usize])
                    {
                        let (x, y) = (*x, *y);
                        match op {
                            B::Add => x.checked_add(y).map(Value::Integer),
                            B::Sub => x.checked_sub(y).map(Value::Integer),
                            B::Mul => x.checked_mul(y).map(Value::Integer),
                            // The smallest Integer mod -1 overflows (corpus:"LT ScT Int Arith"/Integer_Overflow `min_mod_neg`): `None` takes the general path.
                            B::Mod if y != 0 => x.checked_rem(y).map(Value::Integer),
                            B::Eq => Some(Value::Boolean(x == y)),
                            B::Ne => Some(Value::Boolean(x != y)),
                            B::Lt => Some(Value::Boolean(x < y)),
                            B::Le => Some(Value::Boolean(x <= y)),
                            B::Gt => Some(Value::Boolean(x > y)),
                            B::Ge => Some(Value::Boolean(x >= y)),
                            _ => None,
                        }
                    } else {
                        None
                    };
                    let v = match fast {
                        Some(v) => v,
                        None => {
                            or_open!([self chunk f pc], Self::binary_op(op, &f.locals[a as usize], &f.locals[b as usize]), a, b)
                        }
                    };
                    release(f, a, nl);
                    release(f, b, nl);
                    set(&mut f.locals[d as usize], v);
                }
                Op::AddInt { d, a, b } => int_op!(Add, d, a, b),
                Op::SubInt { d, a, b } => int_op!(Sub, d, a, b),
                Op::MulInt { d, a, b } => int_op!(Mul, d, a, b),
                Op::DivInt { d, a, b } => int_op!(IntDiv, d, a, b),
                Op::ModInt { d, a, b } => int_op!(Mod, d, a, b),
                Op::AddIntK { d, a, k } => {
                    if let Value::Integer(x) = f.locals[a as usize] {
                        match x.checked_add(k) {
                            Some(n) => f.locals[d as usize] = Value::Integer(n),
                            None => return Err(ops::int_arith(ops::Arith::Add, x, k).unwrap_err()),
                        }
                    } else {
                        self.typed_fallback(ir::BinOp::Add, &Value::Integer(k), d, a, a, f, nl, true)?;
                    }
                }
                Op::EqInt { d, a, b } => cmp_op!(Eq, ==, d, a, b),
                Op::NeInt { d, a, b } => cmp_op!(Ne, !=, d, a, b),
                Op::LtInt { d, a, b } => cmp_op!(Lt, <, d, a, b),
                Op::LeInt { d, a, b } => cmp_op!(Le, <=, d, a, b),
                Op::GtInt { d, a, b } => cmp_op!(Gt, >, d, a, b),
                Op::GeInt { d, a, b } => cmp_op!(Ge, >=, d, a, b),
                Op::JumpUnlessEqInt { a, b, t } => jump_cmp!(Eq, ==, a, b, t),
                Op::JumpUnlessNeInt { a, b, t } => jump_cmp!(Ne, !=, a, b, t),
                Op::JumpUnlessLtInt { a, b, t } => jump_cmp!(Lt, <, a, b, t),
                Op::JumpUnlessLeInt { a, b, t } => jump_cmp!(Le, <=, a, b, t),
                Op::JumpUnlessGtInt { a, b, t } => jump_cmp!(Gt, >, a, b, t),
                Op::JumpUnlessGeInt { a, b, t } => jump_cmp!(Ge, >=, a, b, t),
                Op::JumpIfNotBool { a, t } => {
                    let Value::Boolean(c) = f.locals[a as usize] else {
                        Self::note_typed_fallback();
                        if !ops::truthy(&f.locals[a as usize])? {
                            pc = t as usize;
                        }
                        release(f, a, nl);
                        continue;
                    };
                    if !c {
                        pc = t as usize;
                    }
                }
                Op::NotBool { d, a } => {
                    let v = if let Value::Boolean(x) = f.locals[a as usize] {
                        Value::Boolean(!x)
                    } else {
                        Self::note_typed_fallback();
                        Self::unary_op(ir::UnOp::Not, take(f, a, nl))?
                    };
                    set(&mut f.locals[d as usize], v);
                }
                Op::AndBool { d, a, b } => bool_op!(And, &, d, a, b),
                Op::OrBool { d, a, b } => bool_op!(Or, |, d, a, b),
                Op::XorBool { d, a, b } => bool_op!(Xor, ^, d, a, b),
                Op::Un { op, d, a } => {
                    let v = Self::unary_op(op, take(f, a, nl))?;
                    set(&mut f.locals[d as usize], v);
                }
                Op::Convert { d, a, t } => {
                    let v = take(f, a, nl);
                    let ty = &chunk.types[t as usize];
                    let v = self.convert_op(v, ty)?;
                    set(&mut f.locals[d as usize], v);
                }
                Op::ConvertFieldValue { d, a, t, slot, site } => {
                    let v = take(f, a, nl);
                    let v = self.convert_field_value(v, &chunk.types[t as usize], slot, site)?;
                    set(&mut f.locals[d as usize], v);
                }
                Op::DbgHit { p } => self.debug_hit(p, &f.locals[..nl as usize]),
                Op::CapHit { p } => self.cap_stmt_hit(p),
                Op::CapBegin { p } => self.cap_push_stmt(p),
                Op::CapEnd { s } => {
                    self.cap_pop_stmt();
                    self.cap_after_writes(&chunk.cap_sites[s as usize], f);
                }
                Op::CapPop => self.cap_pop_stmt(),
                Op::CapLoopEnter { d } => {
                    f.locals[d as usize] = match self.cap_loop_enter() {
                        Some(n) => Value::Integer(n as i32),
                        None => Value::Null,
                    };
                }
                Op::CapLoopPass { a } => self.cap_loop_pass(cap_id(f, a)),
                Op::CapLoopExit { a } => self.cap_loop_exit(cap_id(f, a)),
                Op::IfaceResolve { r, s } => {
                    let recv = std::mem::replace(&mut f.locals[r as usize], Value::Null);
                    let (_, _, inst) = self.interface_target_value(recv, &chunk.ifaces[s as usize].targets)?;
                    f.locals[r as usize] = Value::Codeunit(inst);
                }
                Op::Fault { k } => {
                    return Err(match &chunk.faults[k as usize] {
                        FaultKind::Unsupported(why) => Signal::unsupported(why.clone()),
                        FaultKind::Error { message, code } => Signal::Error(Box::new(al_builtins::native::AlError {
                            message: message.clone(),
                            code: code.clone(),
                            call_stack: String::new(),
                            ..Default::default()
                        })),
                        FaultKind::ControlAddIn(call) => self.control_add_in_call(call),
                    });
                }
                Op::DotNetClear => self.dotnet.clear_null_string(),
                Op::DotNetCoerce { d, a, t } => {
                    let v = take(f, a, nl);
                    let v = self.dotnet_coerce(v, &chunk.types[t as usize])?;
                    set(&mut f.locals[d as usize], v);
                }
                Op::DotNetOperand { d, a, h } => {
                    let v = take(f, a, nl);
                    let v = self.settle_operand(v, h)?;
                    set(&mut f.locals[d as usize], v);
                }
                Op::Special { s, d } => {
                    let v = self.run_special(&chunk.specials[s as usize], f, nl)?;
                    set(&mut f.locals[d as usize], v);
                }
                Op::Assume { a } => al_builtins::assumptions::assume(a),
                Op::Jump { t } => pc = t as usize,
                Op::JumpIfNot { a, t } => {
                    let c = ops::truthy(&f.locals[a as usize])?;
                    release(f, a, nl);
                    if !c {
                        pc = t as usize;
                    }
                }
                Op::CheckStop => self.check_stop()?,
                Op::SavePos { d } => {
                    f.locals[d as usize] = match self.call_stack.last() {
                        Some(top) => Value::Integer(top.pos as i32),
                        None => Value::Null,
                    };
                }
                Op::RestorePos { a } => {
                    if let Value::Integer(p) = f.locals[a as usize] {
                        self.restore_pos(Some(p as u32));
                    }
                }
                Op::Pos { p } => self.at_pos_checked(p)?,
                Op::ForStart { s } => self.for_start(&chunk.fors[s as usize], f, nl)?,
                Op::ForInit { s } => self.for_init(&chunk.fors[s as usize], f, nl)?,
                Op::ForTest { s, t } => {
                    let site = &chunk.fors[s as usize];
                    if let (Value::BigInteger(i), Value::BigInteger(e)) =
                        (&f.locals[site.i as usize], &f.locals[site.end as usize])
                    {
                        let go = if site.down { i >= e } else { i <= e };
                        if !go {
                            pc = t as usize;
                        }
                    }
                }
                Op::ForSet { s } => match chunk.fors[s as usize].cap_loop {
                    None => self.for_set(&chunk.fors[s as usize], f)?,
                    Some(r) => self.for_set_captured(&chunk.fors[s as usize], r, f)?,
                },
                Op::ForNext { s } => self.for_next(&chunk.fors[s as usize], f)?,
                Op::Call { s, d } => {
                    let v = self.run_call(&chunk.calls[s as usize], f, nl)?;
                    set(&mut f.locals[d as usize], v);
                }
                Op::Builtin { s, d } => {
                    let v = self.op_builtin(&chunk.builtins[s as usize], f, nl)?;
                    set(&mut f.locals[d as usize], v);
                }
                Op::CharAt { d, a, b } => self.op_char_at(f, d, a, b, nl)?,
                Op::BlobFieldRead { r, read } => self.op_blob_field_read(f, r, read)?,
                Op::AppendText { s, old, a } => self.op_append(&chunk.appends[s as usize], f, old, a, nl)?,
                Op::JumpEq { a, b, t } => {
                    let (x, y) = (&f.locals[a as usize], &f.locals[b as usize]);
                    if or_open!([self chunk f pc], ops::compare(x, y), a, b) == std::cmp::Ordering::Equal {
                        pc = t as usize;
                    }
                }
                // The ends of a range of `in [a .. z]` and of a `case`: see `ops::range_end`.
                Op::JumpLt { a, b, t } => {
                    let (x, y) = (&f.locals[a as usize], &f.locals[b as usize]);
                    if or_open!([self chunk f pc], ops::range_end(al_builtins::sqlcount::Cmp::Lt, x, y), a, b) {
                        pc = t as usize;
                    }
                }
                Op::JumpGt { a, b, t } => {
                    let (x, y) = (&f.locals[a as usize], &f.locals[b as usize]);
                    if or_open!([self chunk f pc], ops::range_end(al_builtins::sqlcount::Cmp::Gt, x, y), a, b) {
                        pc = t as usize;
                    }
                }
                Op::DotNet { s, d } => self.op_dotnet(&chunk.dotnets[s as usize], f, d, nl)?,
                Op::ThisInstance { d } => Self::op_this(f, d),
                Op::BaseInstance { d } => self.op_base(f, d)?,
                // The store of a `var` parameter reads the value in its register (`var_param_aux`).
                Op::Aux { s, d, a } if let Some(r) = self.var_param_aux(&chunk.aux[s as usize], f, d, a) => r?,
                Op::Aux { s, d, a } => self.op_aux(&chunk.aux[s as usize], f, d, a, nl)?,
                Op::Assert { end: stop, from, lone } => pc = self.op_assert(chunk, f, pc, stop as usize, from, lone)?,
                Op::TryArgs { end, d, nested } => pc = self.op_try_args(chunk, f, pc, end, d, nested)?,
                Op::ForeachInit { s } => self.op_foreach_init(&chunk.foreachs[s as usize], f, nl)?,
                Op::ForeachNext { s, t } => {
                    if !self.op_foreach_next(&chunk.foreachs[s as usize], f)? {
                        pc = t as usize;
                    }
                }
                Op::IfaceCall { s, d } => {
                    let v = self.run_iface(&chunk.ifaces[s as usize], f, nl)?;
                    set(&mut f.locals[d as usize], v);
                }
                Op::Clear { a } => f.locals[a as usize] = Value::Null,
                Op::Ret => return Err(Signal::Exit(None)),
                Op::RetVal { a } => return Err(Signal::Exit(Some(take(f, a, nl)))),
                Op::RaiseBreak => return Err(Signal::Break),
                Op::RaiseContinue => return Err(Signal::Continue),
            }
        }
        Ok(pc)
    }

    /// The arguments of a TryFunction call whose result is used (`Op::TryArgs`): runs `pc..stop`, which evaluates
    /// them; on an error the call answers false and the code goes on after it.
    #[inline(never)]
    fn op_try_args(
        &mut self,
        chunk: &Chunk,
        f: &mut Frame,
        pc: usize,
        end: u32,
        d: u16,
        nested: bool,
    ) -> Result<usize, Signal> {
        let stop = end as usize;
        let open = self.cap_open_now();
        match self.run_range::<true>(chunk, f, pc, stop) {
            Ok(at) => Ok(at),
            // An error of a procedure the arguments call is pinned (its frame is in the error's call stack already). Of the
            // errors of the receiver and the argument expressions themselves only the use of an interface value is trapped
            // here (runner issue 12871; assumption `unassigned-interface-read`), whatever object holds the TryFunction.
            // Every other one (a conversion, a builtin, and the division by zero and the overflow that BC does raise there)
            // goes on at the call as before.
            Err(Signal::Error(e)) if e.call_stack.is_empty() && !e.raised_by.interface_use => Err(Signal::Error(e)),
            // A nested call does not trap it either, and takes the mark off for the calls around it
            // (`Compiler::mark_nested_try_args`).
            Err(Signal::Error(mut e)) if nested && e.call_stack.is_empty() => {
                e.raised_by.interface_use = false;
                Err(Signal::Error(e))
            }
            Err(Signal::Error(mut e)) => {
                if e.call_stack.is_empty() {
                    al_builtins::assumptions::assume(al_builtins::assumptions::Assumption::UnassignedInterfaceRead);
                }
                self.cap_close_to(open);
                self.add_top_frame(&mut e);
                // No cell of `runner_rollback::statements_kept` has an error in the arguments.
                self.catch_error(*e, crate::caught_errors::TrappedBy::TryArguments)?;
                set(&mut f.locals[d as usize], Value::Boolean(false));
                Ok(stop + 1)
            }
            Err(other) => Err(other),
        }
    }

    /// `asserterror`: runs the body `pc..stop`; returns where the code goes on. Its end without an error passes
    /// `pending_at_assert_end`; an `exit` with a value that left it is refused. The lowering turns every other leave into a
    /// refusal that runs where the leave would (al-sema `refuse_assert_error_leaves`).
    #[inline(never)]
    fn op_assert(
        &mut self,
        chunk: &Chunk,
        f: &mut Frame,
        pc: usize,
        stop: usize,
        from: u16,
        lone: LoneBody,
    ) -> Result<usize, Signal> {
        let nl = chunk.nlocals;
        let open = self.cap_open_now();
        self.tx.assert_frames.push(self.call_stack.len());
        // Whether this body is one `FieldRef.Value` write (`Session::lone_assert`), restored when it ends.
        let lone_write = (lone == LoneBody::FieldRefWrite).then_some(self.tx.assert_frames.len());
        let outer = std::mem::replace(&mut self.lone_assert, lone_write);
        let pending_before = self.tx.open.deferred_insert.is_some();
        let language_before = self.language_set_by_call();
        let body = self.run_range::<true>(chunk, f, pc, stop);
        self.lone_assert = outer;
        self.tx.assert_frames.pop();
        match body {
            Ok(at) if at == stop => {
                self.pending_at_assert_end(lone == LoneBody::Insert, pending_before)?;
                Err(Signal::Error(Box::new(al_builtins::native::AlError {
                    message: "An error was expected inside an ASSERTERROR statement.".into(),
                    code: "AssertError".into(),
                    call_stack: String::new(),
                    ..Default::default()
                })))
            }
            // An `exit` with a value that left the body (al-sema `refuse_assert_error_leaves` turns every other leave into a refusal).
            Ok(_) | Err(Signal::Exit(_)) => Err(Signal::unsupported(ir::ASSERT_ERROR_LEAVE)),
            Err(Signal::Error(mut e)) => {
                // The statements and the loops the error left open are closed first: the record events place the
                // rollback at the `asserterror`, outside the loops of its body (al-runner issue 10894 part 3).
                // Nothing in between reads them.
                self.cap_close_to(open);
                self.guarded_bodies_leave_pin();
                self.restore_language_set_by_call(language_before);
                self.trapped_error_rollback(&e, crate::records::TrappedRollback::AssertError)?;
                self.add_top_frame(&mut e);
                self.close_page_of_read_denial(&mut e);
                self.catch_error(*e, crate::caught_errors::TrappedBy::AssertError { lone })?;
                // Temporaries of the body that the error left behind hold nothing alive.
                for r in from.max(nl) as usize..f.locals.len() {
                    f.locals[r] = Value::Null;
                }
                Ok(stop)
            }
            Err(other) => Err(other),
        }
    }

    /// A typed instruction met an operand of another kind: the compiler's type was wrong (or a local held a value it should
    /// not). The result is the generic one; the count is in `AL_EXEC_REPORT`.
    #[cold]
    #[inline(never)]
    fn note_typed_fallback() {
        if counting() {
            STATS.typed_fallbacks.fetch_add(1, Ordering::Relaxed);
        }
    }

    /// The generic form of a typed binary instruction. `k_form`: `b` is the constant in `k` (an `AddIntK`).
    #[cold]
    #[inline(never)]
    #[allow(clippy::too_many_arguments)]
    fn typed_fallback(
        &self,
        op: ir::BinOp,
        k: &Value,
        d: u16,
        a: u16,
        b: u16,
        f: &mut Frame,
        nl: u16,
        k_form: bool,
    ) -> Result<(), Signal> {
        Self::note_typed_fallback();
        let v = if k_form {
            Self::binary_op(op, &f.locals[a as usize], k)?
        } else {
            Self::binary_op(op, &f.locals[a as usize], &f.locals[b as usize])?
        };
        release(f, a, nl);
        if !k_form {
            release(f, b, nl);
        }
        set(&mut f.locals[d as usize], v);
        Ok(())
    }

    #[inline(never)]
    fn run_special(&mut self, site: &SpecialSite, f: &mut Frame, nl: u16) -> Result<Value, Signal> {
        use al_builtins::builtin_id::ids;
        self.note_builtin_call(Some(site.id));
        match site.id {
            ids::SESSION_BINDSUBSCRIPTION_1 | ids::SESSION_UNBINDSUBSCRIPTION_1 => {
                let cu = site.arg.map_or(Value::Null, |a| take(f, a, nl));
                let bind = site.id == ids::SESSION_BINDSUBSCRIPTION_1;
                let new_declared_local =
                    matches!(&cu, Value::Codeunit(rc) if bind && self.binds_new_declared_local(f, rc));
                self.subscription(bind, cu, site.ret_used, new_declared_local)
            }
            ids::RECORD_SETCURRFIELDNO_1 => {
                let rec = match &site.place {
                    Some(p) => self.read(p, f)?,
                    None => Value::Null,
                };
                let n = site.arg.map_or(Value::Null, |r| take(f, r, nl));
                self.set_curr_field_no(rec, n)
            }
            ids::RECORD_CURRFIELDNO_1 => {
                let rec = match &site.place {
                    Some(p) => self.read(p, f)?,
                    None => Value::Null,
                };
                self.curr_field_no(rec)
            }
            ids::SYSTEM_CLEARALL_1 => self.clear_all(f),
            ids::TEXT_MAXSTRLENOFVARPARAMETER_1 => match &site.place {
                Some(p) => self.var_param_max_len(p, f),
                None => Err(Signal::Unsupported(
                    "MaxStrLen of a var parameter without its place".into(),
                )),
            },
            _ => {
                let set = site.arg.map(|r| take(f, r, nl));
                self.application_area(set)
            }
        }
    }

    #[inline(never)]
    fn op_foreach_init(&mut self, site: &ForeachSite, f: &mut Frame, nl: u16) -> Result<(), Signal> {
        let coll = take(f, site.coll, nl);
        // A .NET collection, or a DotNet variable that holds none (ADR-024 section 4); its enumerator takes the place of
        // the items and the loop is not tracked (ADR-030).
        let dotnet_var = matches!(coll, Value::Null)
            && matches!(&site.collection, Some(ir::Expr::Load(p)) if matches!(self.place_type(p, f), al_builtins::value::RtType::DotNet(_)));
        if matches!(coll, Value::DotNet(_)) || dotnet_var {
            let en = self.foreach_dotnet_start(coll, site.collection.as_ref(), f)?;
            f.locals[site.items as usize] = en;
            if let Some(r) = site.cap_loop {
                f.locals[r as usize] = Value::Null;
            }
            return Ok(());
        }
        if let Value::List(l) = &coll {
            f.locals[site.ver as usize] = Value::BigInteger(l.borrow().stamp());
            f.locals[site.watch as usize] = coll.clone();
        } else {
            f.locals[site.watch as usize] = Value::Null;
        }
        let items = Self::foreach_items(coll)?;
        f.locals[site.items as usize] = Value::Array(std::rc::Rc::new(std::cell::RefCell::new(items)));
        f.locals[site.at as usize] = Value::Integer(0);
        if let Some(r) = site.cap_loop {
            f.locals[r as usize] = match self.cap_loop_enter() {
                Some(n) => Value::Integer(n as i32),
                None => Value::Null,
            };
        }
        Ok(())
    }

    #[inline(never)]
    fn op_foreach_next(&mut self, site: &ForeachSite, f: &mut Frame) -> Result<bool, Signal> {
        if let Value::DotNet(_) = &f.locals[site.items as usize] {
            let en = f.locals[site.items as usize].clone();
            let Some(item) = self.foreach_dotnet_next(&site.var, &en, f)? else {
                return Ok(false);
            };
            self.write(&site.var, item, f)?;
            return Ok(true);
        }
        let Value::Integer(i) = f.locals[site.at as usize] else {
            return Err(Signal::Unsupported("a foreach loop that is not set up".into()));
        };
        if let (Value::List(l), Value::BigInteger(v)) = (&f.locals[site.watch as usize], &f.locals[site.ver as usize]) {
            if l.borrow().changed_since(*v) {
                return Err(Signal::Error(Box::new(al_builtins::native::AlError {
                    message: "Collection was modified; enumeration operation may not execute.".into(),
                    code: "AL:InvalidOperation".into(),
                    call_stack: String::new(),
                    // GetLastErrorText(true) leaves the text (corpus:"ERR LastErr Codes Test"/TryChangeListInForeach, corpus:"ERR LastErr Codes Test"/ListChangedInForeach_ExcludeFlag).
                    origin: al_builtins::native::ErrorOrigin::SameText,
                    ..Default::default()
                })));
            }
        }
        let item = match &f.locals[site.items as usize] {
            // The snapshot gives its item away, so that a Json loop variable is not counted as a second name of the object
            // (al-builtins `json/var.rs`).
            Value::Array(items) => (items.borrow_mut().get_mut(i as usize)).map(|v| std::mem::replace(v, Value::Null)),
            _ => None,
        };
        let Some(item) = item else { return Ok(false) };
        // An Integer item into an Enum loop variable is the enum value of that ordinal, an undeclared ordinal kept
        // (corpus:"LT F3 Enum Foreach"/Foreach_ListOfInteger_IntoEnumVariable, `7/7`); an Enum item into an Integer variable
        // is its ordinal (same file corpus:"LT F3 Enum Foreach"/Foreach_ListOfEnum_IntoIntegerVariable).
        let item = match item {
            Value::Integer(n) => match self.read(&site.var, f) {
                Ok(Value::Enum(id, _)) => Value::Enum(id, n),
                _ => Value::Integer(n),
            },
            Value::Enum(id, n) => match self.read(&site.var, f) {
                Ok(Value::Integer(_)) => Value::Integer(n),
                _ => Value::Enum(id, n),
            },
            other => other,
        };
        f.locals[site.at as usize] = Value::Integer(i + 1);
        if let Some(r) = site.cap_loop {
            self.cap_loop_pass(cap_id(f, r));
        }
        let item = self.rendered_into_place(&site.var, item, f)?;
        if f.bound_fields.is_some() {
            self.loop_value(&site.var, &item, f)?;
        }
        self.write(&site.var, item, f)?;
        if site.cap_loop.is_some() {
            self.cap_loop_var(&site.var, f);
        }
        Ok(true)
    }

    #[inline(never)]
    fn run_iface(&mut self, site: &IfaceSite, f: &mut Frame, nl: u16) -> Result<Value, Signal> {
        let recv = take(f, site.recv, nl);
        let (object, routine, inst) = self.interface_target_value(recv, &site.targets)?;
        let mut values = Vec::with_capacity(site.arg_regs.len());
        for &r in &site.arg_regs {
            values.push(take(f, r, nl));
        }
        self.hand_records((object, routine), true, &site.record_params, &mut values);
        self.next_call.own_records = self.own_record_args(&site.args, &values, f);
        // Taken by the callee's frame; cleared here too when the call ends before its frame (a refused or blocked call). The
        // frame's index stays noted in `iface_frames` while the call runs (records/running_call_xrec.rs reads it).
        self.next_interface_call = true;
        self.iface_frames.push(self.call_stack.len());
        let result = self.finish_call(object, routine, inst, &site.args, values, false, f);
        self.iface_frames.pop();
        self.next_interface_call = false;
        self.next_call = Default::default();
        result
    }

    #[inline(never)]
    fn op_char_at(&mut self, f: &mut Frame, d: u16, a: u16, b: u16, nl: u16) -> Result<(), Signal> {
        let v = {
            let Some(t) = al_builtins::native::text_of(&f.locals[a as usize]) else {
                return Err(Signal::unsupported(format!(
                    "indexing {} as a text",
                    f.locals[a as usize].describe()
                )));
            };
            let i = int(&f.locals[b as usize])?;
            Self::char_at(&t, i).map_err(|e| {
                // The flag hides the index 0 of a Text read (corpus PR 2462, LTExRaiseSitesExcludeFlag.al
                // `ArrayIndex_AssertError` `text_index_zero`).
                if i == 0 && matches!(f.locals[a as usize], Value::Text(_)) {
                    let redacted = ErrorOrigin::Redacted(
                        "The value of INDEXING parameter 1 is outside of the permitted range. The current value is: <redacted>. The permitted range is: from 1 to 2,147,483,647."
                            .into(),
                    );
                    al_builtins::native::flag_measured(e, redacted)
                } else {
                    e
                }
            })?
        };
        release(f, a, nl);
        release(f, b, nl);
        set(&mut f.locals[d as usize], v);
        Ok(())
    }

    #[inline(never)]
    fn op_append(&mut self, site: &AppendSite, f: &mut Frame, old: u16, a: u16, nl: u16) -> Result<(), Signal> {
        let old = take(f, old, nl);
        let rv = take(f, a, nl);
        self.append_finish(&site.place, site.max, old, rv, f)
    }

    #[inline(never)]
    fn op_dotnet(&mut self, site: &DotNetSite, f: &mut Frame, d: u16, nl: u16) -> Result<(), Signal> {
        self.note_builtin_call(None);
        let v = self.run_dotnet(site, f, nl)?;
        set(&mut f.locals[d as usize], v);
        Ok(())
    }

    #[inline(never)]
    fn op_this(f: &mut Frame, d: u16) {
        set(&mut f.locals[d as usize], Value::Codeunit(f.instance.clone()));
    }

    #[inline(never)]
    fn op_base(&mut self, f: &mut Frame, d: u16) -> Result<(), Signal> {
        let v = Value::Codeunit(self.base_instance(f)?);
        set(&mut f.locals[d as usize], v);
        Ok(())
    }

    #[inline(never)]
    fn op_aux(&mut self, site: &AuxSite, f: &mut Frame, d: u16, a: u16, nl: u16) -> Result<(), Signal> {
        let v = take(f, a, nl);
        let r = match site {
            AuxSite::InterfaceTest { objects, cast } => self.interface_test(v, objects, *cast)?,
            AuxSite::EnumImpl {
                by_ordinal,
                unknown,
                cast_index,
            } => self.enum_implementation(v, by_ordinal, *unknown, *cast_index)?,
            AuxSite::Control { control, runtime } => self.page_control(v, *control, *runtime)?,
            // A field read off what a procedure returns is the field of the returned copy (corpus record/
            // corpus:"LT P98 RecResultField").
            AuxSite::FieldOf { pos } => self.read_record_field(v, *pos)?,
            AuxSite::IndexOf { dims, indexes } => {
                let ints = indexes
                    .iter()
                    .map(|r| int(&f.locals[*r as usize]))
                    .collect::<Result<Vec<_>, _>>()?;
                for r in indexes {
                    release(f, *r, nl);
                }
                self.returned_element(&v, dims, &ints)?
            }
            AuxSite::QueryColumn { column } => self.query_column(v, *column)?,
            AuxSite::Fit { max, why } => match &v {
                Value::Text(s) | Value::Code(s) if Value::text_len(s) > *max as usize => {
                    return Err(Signal::unsupported(why.clone()));
                }
                _ => v,
            },
            AuxSite::HeldBackCompare {
                op,
                left_pos,
                right,
                right_pos,
            } => self.held_back_compare(*op, (v, *left_pos), (take(f, *right, nl), *right_pos))?,
            AuxSite::HeldBackOr { other } => crate::records::discarded_xrec_read::joined(&v, &take(f, *other, nl))?,
            AuxSite::InterfaceWaits { early } => {
                crate::interfaces::note_late_read(&v, early.map(|r| take(f, r, nl)).as_ref());
                v
            }
            AuxSite::VarParam { i, store } => {
                self.var_param_store(f, *i, *store, &v)?;
                v
            }
            AuxSite::Chosen => {
                self.stream_variables.handed_out(&v);
                v
            }
            AuxSite::IntoVarVariant { place } => {
                if let Value::Library(al_builtins::library_kind::LibraryKind::RecordRef, h) = &v
                    && matches!(self.place_type(place, f), al_builtins::value::RtType::Library(_))
                {
                    self.variant_refs.note_bound_to_var(h);
                }
                v
            }
            AuxSite::TddStub { stub, ty } => {
                drop(v);
                if !self.tdd_reached.contains(stub) {
                    self.tdd_reached.insert(stub.clone());
                }
                match ty {
                    Some(t) => self.default_value(t),
                    None => Value::Null,
                }
            }
        };
        set(&mut f.locals[d as usize], r);
        Ok(())
    }

    /// The start of a `for` loop: the counter takes the start value and the loop variable holds it before the end
    /// bound is evaluated (corpus master language/ControlFlow.al:667-743: `for i := One() to i + n - 1` with `i = 0`,
    /// `n = 10` runs 1..10). A loop over an empty range so keeps the start value too
    /// (corpus:"LT SyT Control Flow"/ForLoop_VariableAfterLoop: `for i := 5 to 4` leaves 5).
    #[inline(never)]
    fn for_start(&mut self, site: &ForSite, f: &mut Frame, nl: u16) -> Result<(), Signal> {
        let from = take(f, site.from, nl);
        // Only Date bounds on a Date variable are pinned (corpus:"LT SyT Control Flow"/QX_ForLoop_DateControlVariable).
        if site.int_local.is_none()
            && (matches!(from, Value::Date(..))
                != matches!(self.place_type(&site.var, f), al_builtins::value::RtType::Date))
        {
            return Err(Signal::Unsupported(
                "a for loop over Dates whose variable is not a Date, or a Date variable with bounds of another type (not pinned)"
                    .into(),
            ));
        }
        let start = match from {
            Value::Date(..) => crate::interp::date_key(&from),
            v => int(&Self::for_bound(v))?,
        };
        f.locals[site.i as usize] = Value::BigInteger(start);
        self.for_set(site, f)
    }

    #[inline(never)]
    fn for_init(&mut self, site: &ForSite, f: &mut Frame, nl: u16) -> Result<(), Signal> {
        let to = take(f, site.to, nl);
        let date_var =
            site.int_local.is_none() && matches!(self.place_type(&site.var, f), al_builtins::value::RtType::Date);
        if date_var != matches!(to, Value::Date(..)) {
            return Err(Signal::Unsupported(
                "a for loop with a Date bound and a bound of another type (not pinned)".into(),
            ));
        }
        let big_end = match to {
            Value::BigInteger(e) if i32::try_from(e).is_err() => Some(e),
            _ => None,
        };
        let end = match to {
            Value::Date(..) => crate::interp::date_key(&to),
            v => int(&Self::for_bound(v))?,
        };
        f.locals[site.end as usize] = Value::BigInteger(end);
        // The end bound takes the type of the counter once the counter holds the start value: a BigInteger end beyond
        // Integer on an Integer counter raises ConversionCast, the counter keeps the start and no round runs
        // (corpus:"LT SyT Exit Recursion"/LT_BU_ForLoop_BigIntegerEndBoundOnInteger, corpus:"LT SyT Exit Recursion"/TryLoopToBig, corpus:"LT SyT Exit Recursion"/TryLoopToIntMax, LT_BU_ForLoop_BigIntegerEndBoundOnInteger: `end 10^14`,
        // `end max+1` give `|1000|0`). Only an ascending loop is pinned.
        if let Some(e) = big_end {
            let integer_counter = site.int_local.is_some()
                || matches!(self.place_type(&site.var, f), al_builtins::value::RtType::Integer);
            if integer_counter {
                if site.down {
                    return Err(Signal::Unsupported(
                        "a downto loop with a BigInteger bound beyond Integer on an Integer counter (not pinned)"
                            .into(),
                    ));
                }
                return al_builtins::native::raise(
                    format!("Overflow under conversion of System.Int64 value {e} to System.Int32."),
                    "ConversionCast",
                );
            }
        }
        Ok(())
    }

    /// `for_set` of a loop a capture tracks: the pass starts, the counter is set, and its value is a record.
    #[inline(never)]
    fn for_set_captured(&mut self, site: &ForSite, r: u16, f: &mut Frame) -> Result<(), Signal> {
        self.cap_loop_pass(cap_id(f, r));
        self.for_set(site, f)?;
        self.cap_loop_var(&site.var, f);
        Ok(())
    }

    /// The counter of the loop takes its next value: an Integer local here, any other counter in [`Self::for_set_general`].
    #[inline]
    fn for_set(&mut self, site: &ForSite, f: &mut Frame) -> Result<(), Signal> {
        if let (Some(v), Value::BigInteger(i)) = (site.int_local, &f.locals[site.i as usize])
            && let Ok(n) = i32::try_from(*i)
        {
            set(&mut f.locals[v as usize], Value::Integer(n));
            return Ok(());
        }
        self.for_set_general(site, f)
    }

    #[inline(never)]
    fn for_set_general(&mut self, site: &ForSite, f: &mut Frame) -> Result<(), Signal> {
        let Value::BigInteger(i) = f.locals[site.i as usize] else {
            return Err(Signal::Unsupported("a for loop counter that is not set".into()));
        };
        let slot_ty = self.place_type(&site.var, f);
        let kind = crate::interp::ForKind::of(&slot_ty);
        let counter = Self::for_counter(kind, i, &slot_ty)?;
        // Only this check can raise: the one of the write sees a value this one let through.
        self.loop_value(&site.var, &counter, f)?;
        self.write(&site.var, counter, f)
    }

    /// The step of the loop: from an Integer local here, from any other counter in [`Self::for_next_general`].
    #[inline]
    fn for_next(&mut self, site: &ForSite, f: &mut Frame) -> Result<(), Signal> {
        if let Some(v) = site.int_local
            && let Value::Integer(n) = f.locals[v as usize]
        {
            f.locals[site.i as usize] = Value::BigInteger(i64::from(n) + if site.down { -1 } else { 1 });
            return Ok(());
        }
        self.for_next_general(site, f)
    }

    #[inline(never)]
    fn for_next_general(&mut self, site: &ForSite, f: &mut Frame) -> Result<(), Signal> {
        let back = Self::for_bound(self.read(&site.var, f)?);
        if let Value::Date(_, closing) = back {
            return self.for_next_date(site, f, back, closing);
        }
        let i = int(&back)?;
        f.locals[site.i as usize] = Value::BigInteger(i + if site.down { -1 } else { 1 });
        Ok(())
    }

    /// The step of a `for` loop over Dates (corpus:"LT SyT Control Flow"/QX_ForLoop_DateControlVariable, QX_ForLoop_DateControlVariable): on
    /// the end bound the loop ends with the variable there ('one day', '0D to 0D'); else the variable moves one day by Date
    /// arithmetic before the test, so an end that is a closing date leaves the day after it ('to a closing date': after
    /// 2024-01-01), 0D cannot move ('0D to a date', 'date downto 0D': DateInvalid) and a closing date raises ClosingDateOperation
    /// ('from a closing date').
    #[inline(never)]
    fn for_next_date(&mut self, site: &ForSite, f: &mut Frame, d: Value, closing: bool) -> Result<(), Signal> {
        let Value::BigInteger(end) = f.locals[site.end as usize] else {
            return Err(Signal::Unsupported("a for loop bound that is not set".into()));
        };
        let step = if site.down { -1 } else { 1 };
        if crate::interp::date_key(&d) == end {
            f.locals[site.i as usize] = Value::BigInteger(end + step);
            return Ok(());
        }
        if closing {
            return al_builtins::native::closing_date_operation();
        }
        let op = if site.down {
            al_builtins::ops::Arith::Sub
        } else {
            al_builtins::ops::Arith::Add
        };
        let next = al_builtins::ops::arith(op, &d, &Value::Integer(1))?;
        f.locals[site.i as usize] = Value::BigInteger(crate::interp::date_key(&next));
        self.write(&site.var, next, f)
    }

    #[inline(never)]
    fn run_call(&mut self, site: &CallSite, f: &mut Frame, nl: u16) -> Result<Value, Signal> {
        let instance = site.instance.map(|r| take(f, r, nl));
        let mut values = self.spare_vec(site.arg_regs.len());
        for &r in &site.arg_regs {
            values.push(take(f, r, nl));
        }
        if !site.field_reads.is_empty() {
            self.call_field_reads(site, &mut values, f)?;
        }
        self.hand_records((site.object, site.routine), false, &site.record_params, &mut values);
        // Taken once by the callee's frame (`records::ByValueCall`); cleared here too when the call ends before its frame.
        let caller = self.engine.program.objects[f.object].kind;
        self.next_call = crate::records::NextCall {
            origins: if !site.local_values.is_empty()
                || caller == ir::ObjKind::Page
                || (caller == ir::ObjKind::Table && values.len() == 2 && f.object == site.object)
            {
                self.by_value_arg_origins(site, f, &values)
            } else {
                Vec::new()
            },
            receiver: site.instance.is_some(),
            own_records: self.own_record_args(&site.args, &values, f),
        };
        let r = self.call_site(
            site.object,
            site.routine,
            instance,
            &site.args,
            values,
            site.try_call,
            f,
        );
        self.next_call = Default::default();
        r
    }

    /// `Op::BlobFieldRead`: the value in register `r` moves as `Session::field_read_into_variant` says.
    #[cold]
    #[inline(never)]
    fn op_blob_field_read(
        &mut self,
        f: &mut Frame,
        r: u16,
        read: crate::blob_transfer::FieldRead,
    ) -> Result<(), Signal> {
        let v = std::mem::replace(&mut f.locals[r as usize], Value::Null);
        f.locals[r as usize] = self.field_read_into_variant(v, read, &f.locals)?;
        Ok(())
    }

    /// Moves the Blobs among the field reads handed to `site`'s callee (`CallSite::field_reads`) where
    /// `blob_transfer::FieldRead::handed_to` names the parameter.
    #[cold]
    #[inline(never)]
    fn call_field_reads(&mut self, site: &CallSite, values: &mut [Value], f: &Frame) -> Result<(), Signal> {
        let engine = self.engine.clone();
        let callee = &engine.program.objects[site.object].routines[site.routine];
        for &(arg, read) in site.field_reads.iter() {
            let arg = usize::from(arg);
            if crate::blob_transfer::FieldRead::handed_to(callee, site.instance.is_none(), arg) {
                let v = std::mem::replace(&mut values[arg], Value::Null);
                values[arg] = self.field_read_into_variant(v, read, &f.locals)?;
            }
        }
        Ok(())
    }

    #[inline(never)]
    fn run_dotnet(&mut self, site: &DotNetSite, f: &mut Frame, nl: u16) -> Result<Value, Signal> {
        let recv = match site.recv {
            Some(r) => take(f, r, nl),
            None => Value::Null,
        };
        let mut values = Vec::with_capacity(site.arg_regs.len());
        let mut places = Vec::with_capacity(site.arg_regs.len());
        for (&r, a) in site.arg_regs.iter().zip(&site.args) {
            let v = take(f, r, nl);
            self.stream_variables.handed_out(&v);
            values.push(v);
            places.push(match a {
                ir::Arg::Ref(p) => Some(p.clone()),
                ir::Arg::Value(_) => None,
            });
        }
        if al_builtins::placeholder_output::sizes_made() {
            al_builtins::placeholder_output::size_guard(self, "a DotNet member", None, &values)?;
        }
        let rendered = if al_builtins::rendered_text::active() {
            self.rendered_dotnet_guard(site.ty, &recv, &site.op, &values)?
        } else {
            None
        };
        self.dotnet.result_ty = site.result_ty;
        self.dotnet.al_datetime_args = self.al_datetime_args(&site.args, &values, f);
        let r = self.dotnet_apply_closing_entry_streams(site.ty, recv, values, places, &site.op, f);
        let r = match rendered {
            Some(input) => Self::rendered_dotnet_answer(&input, r),
            None => r,
        };
        if let (Err(Signal::Error(_)), Some(p)) = (&r, site.header_pos) {
            self.at_line_of(p);
        }
        r
    }

    /// A builtin whose operands are all values (`BuiltinSite::plain`): what `run_builtin` does for it, without the
    /// write-back of by-reference operands and the special cases, which it has none of.
    #[inline(never)]
    fn run_plain_builtin(
        &mut self,
        site: &BuiltinSite,
        native: al_builtins::native::NativeFn,
        f: &mut Frame,
        nl: u16,
    ) -> Result<Value, Signal> {
        let mut recv = site.receiver.map(|r| take(f, r, nl));
        // No operands need no vector (an empty one does not allocate).
        let mut values = if site.arg_regs.is_empty() {
            Vec::new()
        } else {
            self.spare_vec(site.arg_regs.len())
        };
        for &r in &site.arg_regs {
            values.push(take(f, r, nl));
        }
        self.builtin_prologue(site, recv.as_ref(), &mut values, f)?;
        if let Some(answer) = self.value_builtin_guards(site, recv.as_ref(), &values)? {
            return Ok(answer);
        }
        self.ret_used = site.ret_used;
        let result =
            al_builtins::conv::option_field_variant::call_on_receiver(native, self, recv.as_mut(), &mut values);
        // In the order `run_native` lets go of them: the receiver, then the operands.
        drop(recv);
        self.return_vec(values);
        result.map_err(|e| Self::name_builtin_refusal(site, e))
    }

    /// A call on [`BuiltinSite::in_place_local`] while local `i` holds a stream or a TextBuilder: the call sequence of `run_builtin` and
    /// `run_native` (the shared `builtin_prologue`, `value_builtin_guards` and `builtin_write_back`), with the native run on
    /// the local in place and the arguments on the stack. The write-back of the receiver is left out: it would put the same
    /// handle back into the local (`write_as` of such a handle into a local stores it as it is), and these natives never
    /// put another value in their receiver (`al_builtins::stream::keeps_receiver`).
    #[inline(never)]
    fn run_in_place_builtin(
        &mut self,
        site: &BuiltinSite,
        native: al_builtins::native::NativeFn,
        i: usize,
        f: &mut Frame,
        nl: u16,
    ) -> Result<Value, Signal> {
        let mut args = [Value::Null, Value::Null];
        for (slot, &r) in args.iter_mut().zip(&site.arg_regs) {
            set(slot, take(f, r, nl));
        }
        let values = &mut args[..site.arg_regs.len()];
        self.builtin_prologue(site, Some(&f.locals[i]), values, f)?;
        if let Some(answer) = self.value_builtin_guards(site, Some(&f.locals[i]), values)? {
            return Ok(answer);
        }
        self.ret_used = site.ret_used;
        let drain_pending = self.pages.bg_drain_after_call.is_some();
        let ret = native(self, Some(&mut f.locals[i]), values).map_err(|e| Self::name_builtin_refusal(site, e))?;
        debug_assert!(holds_in_place_kind(&f.locals[i]));
        self.builtin_write_back(site.id, site.class, None, &site.args, values, drain_pending, f)
            .map_err(|e| Self::name_builtin_refusal(site, e))?;
        Ok(ret)
    }

    /// The steps every builtin call takes on its evaluated operands before the guards: the
    /// audits, the record and Blob bookkeeping and the TextConstant arguments. Shared by `run_builtin`, `run_plain_builtin`
    /// and `run_in_place_builtin`.
    #[inline]
    fn builtin_prologue(
        &mut self,
        site: &BuiltinSite,
        recv: Option<&Value>,
        values: &mut [Value],
        f: &Frame,
    ) -> Result<(), Signal> {
        self.receiver.place = site.receiver_place;
        // A held TestPage field may be passed by value. Check the callback before
        // dispatch so the plain, stream and VM paths use the same allowlist.
        if let Some(hook) = &mut self.tx.open.locks.failed_insert_hook_get {
            let base_caller = matches!(hook, crate::stale_own_modify::HookGet::FilteredStock { .. })
                .then(|| self.frames.last())
                .flatten()
                .map(|&object| &self.engine.program.objects[object])
                .filter(|o| self.engine.program.apps[o.app as usize].id == al_ir::BASE_APPLICATION_APP_ID)
                .map(|o| o.name.as_str());
            hook.note_call(site.id, base_caller);
        }
        self.note_builtin_call(Some(site.id));
        self.note_stream_write(recv, values);
        self.note_stream_call(site.id, recv, &site.args, values, f);
        // The steps below look for a record, a reference to one or a TextConstant.
        if values.iter().all(is_scalar) && recv.is_none_or(|r| is_scalar(r) || holds_in_place_kind(r)) {
            return Ok(());
        }
        crate::assigned_audit::own_read_end_for_operands(site.id, values);
        crate::records::rolled_read_end_for_operands(values);
        crate::records::uncreated_import_end_for_operands(values);
        crate::blob_transfer::records_into_builtin(self.blob_sources, site.id, recv, values);
        text_constant_arguments(self, site, values)
    }

    /// The guards every builtin call takes after the temp Blob step: SQL count, placeholder sizes, rendered text and the
    /// client-less answer (`Some`). Shared by `run_builtin` and [`Self::value_builtin_guards`].
    #[inline]
    fn builtin_guards(
        &mut self,
        site: &BuiltinSite,
        recv: Option<&Value>,
        values: &[Value],
    ) -> Result<Option<Value>, Signal> {
        self.appended_key_args(site.id, values)?;
        if self.sql.active {
            crate::sqlcount::guard(site.id, recv, values)?;
        }
        if al_builtins::placeholder_output::sizes_made() {
            let answer = al_builtins::placeholder_output::size_guard(self, site.id.name(), recv, values)?;
            if answer.is_some() {
                return Ok(answer);
            }
        }
        if al_builtins::rendered_text::active() {
            al_builtins::rendered_text::guard(site.id.name(), recv, values, site.ret_used)?;
        }
        if self.without_client() {
            return self.clientless_guard(site.id, values);
        }
        Ok(None)
    }

    /// The guards of a builtin none of whose operands is by reference (`run_plain_builtin`, `run_in_place_builtin`):
    /// `temp_blob_share_guard` checks a Blob field only through a by-reference operand, so only the OutStreams the call
    /// takes are checked, then [`Self::builtin_guards`].
    #[inline]
    fn value_builtin_guards(
        &mut self,
        site: &BuiltinSite,
        recv: Option<&Value>,
        values: &[Value],
    ) -> Result<Option<Value>, Signal> {
        if site.temp_blob != SiteCheck::Never && crate::temp_blob_share::streams_kept() {
            self.check_temp_out_streams(site.id, recv, values)?;
        }
        self.builtin_guards(site, recv, values)
    }

    /// Whether the run's BC major is one the assumption entries of this file measured (each supported major).
    pub(crate) fn supported_major(&self) -> bool {
        matches!(self.engine.target.as_ref().map_or(29, |t| t.bc.major), 27..=29)
    }

    /// `FieldRef.Value` into a Text, Code or Blob, into a local Date, Time or DateTime, or into an Integer, BigInteger,
    /// Decimal, Duration, Option, Boolean, Byte or Char. A number is its Format text and an Enum its caption, checked
    /// against the variable's or parameter's length (corpus:"LT Y13 FV Tests"/All, corpus:"LT Y13 FV Tests"/Y13_FV_IntegerDecimal, corpus:"LT Y13 FV Tests"/Y13_FV_BigInteger, corpus:"LT Y13 FV Tests"/Y13_FV_TimestampField0;
    /// corpus:"LT Y49 FieldRef Text"/FrEnum_IntoText250Param, corpus:"LT Y49 FieldRef Text"/FrEnum_IntoTextVariable, corpus:"LT Y49 FieldRef Text"/FrEnum_RoundTripEvaluate, corpus:"LT Y49 FieldRef Text"/TryValidateText, corpus:"LT Y49 FieldRef Text"/FrNumberAndOption_IntoTextParam). A Date, Time or DateTime value into one of those number types
    /// takes the cells of `fieldref_value_temporal::temporal_into_number` (issue 9265); any other value converts as an
    /// assignment does.
    /// `site`: where the value goes; an `exit` into a Text or Code return takes `convert_field_value_at_exit`.
    fn convert_field_value(
        &self,
        v: Value,
        ty: &al_builtins::value::RtType,
        slot: Option<al_builtins::fieldref_value_temporal::TemporalSlot>,
        site: super::FieldValueSite,
    ) -> Result<Value, Signal> {
        // A Text or Code target of any place takes the caption in force of a held Option (corpus PR 2594,
        // localization/app-xliff/TranslatedOptionConversionsDa.al); every other target gets what was read.
        let text = matches!(ty, RtType::Text(_) | RtType::Code(_));
        let held = text && matches!(v, Value::CaptionedOption(_));
        let v = match text {
            true => al_builtins::conv::option_field_variant::read_text(self, v),
            false => al_builtins::conv::option_field_variant::read(v, false),
        };
        if site == super::FieldValueSite::TextExit {
            // An exit outside an en-US session is measured for a held Option only.
            if !held || al_builtins::format::en_us_session(self) {
                return self.convert_field_value_at_exit(v, ty);
            }
            al_builtins::assumptions::assume(al_builtins::assumptions::Assumption::TranslatedOptionFieldrefValueText);
        }
        let from28 = self.has(al_version::Gate::FieldRefTextNumberEvaluateErrorFrom28);
        if matches!(ty, RtType::Date | RtType::Time | RtType::DateTime) {
            let cell = slot.filter(|_| self.supported_major()).and_then(|slot| {
                al_builtins::fieldref_value_temporal::fieldref_value_into_temporal(&v, ty, slot, from28, self)
            });
            return cell.unwrap_or_else(|| ops::convert_plain(v, ty));
        }
        match al_builtins::fieldref_value_text::fieldref_value_into_text(&v, ty, self)
            .or_else(|| al_builtins::fieldref_value_text::fieldref_value_into_blob(&v, ty, self, from28))
            .or_else(|| {
                let measured = site == super::FieldValueSite::Measured;
                let unmeasured =
                    al_builtins::fieldref_value_temporal::unmeasured(measured, self.supported_major(), self);
                al_builtins::fieldref_value_temporal::temporal_into_number(&v, ty, from28, self, unmeasured)
            }) {
            Some(r) => r,
            None => ops::convert_plain(v, ty),
        }
    }

    /// The value of `exit(FR.Value())` into a Text or Code return: the cells the corpus measured, in an en-US session
    /// of a supported major (`fieldref_value_text::fieldref_value_at_exit`, which also refuses a number or an Enum
    /// outside them); any other value converts as every exit value does.
    #[cold]
    #[inline(never)]
    fn convert_field_value_at_exit(&self, v: Value, ty: &RtType) -> Result<Value, Signal> {
        let unmeasured = if !self.supported_major() {
            Some("on a major the corpus does not cover")
        } else if !al_builtins::format::en_us_session(self) {
            Some("outside an en-US session")
        } else {
            None
        };
        al_builtins::fieldref_value_text::fieldref_value_at_exit(&v, ty, self, unmeasured)
            .unwrap_or_else(|| ops::convert_plain(v, ty))
    }

    /// A refusal about a text argument names the builtin that refused it.
    #[cold]
    #[inline(never)]
    fn name_builtin_refusal(site: &BuiltinSite, e: Signal) -> Signal {
        match e {
            Signal::Unsupported(m) if m.starts_with("text argument ") => {
                Signal::unsupported(format!("{}: {m}", site.id.name()))
            }
            other => other,
        }
    }

    #[inline(never)]
    /// `Media.ImportStream` on a field of a record, from a stream on a Blob field of that same record. Two shapes are pinned:
    /// - the Blob was written, then the row inserted and the Blob fetched with CalcFields: on BC 29 the field gets no value and no
    ///   Tenant Media row is written (corpus:"LT PnE Media Import"/ImportStream_ThreeArguments_ForComparison, ImportStream_ThreeArguments_ForComparison);
    /// - the row was inserted, then the Blob written, the row modified and the Blob fetched: the import works on every major
    ///   (corpus:"LT P102 Media"/P102_MediaImportStreamPng with corpus:"LT P102 Helper"/Fresh, corpus:"LT P102 Helper"/Png).
    ///
    /// Why BC drops the first import is not pinned, so a Blob whose content an Insert stored (`BlobBuf::inserted`) is refused.
    /// Probe wanted (docs/probes-needed.md).
    fn refuse_media_import_from_own_blob(
        &mut self,
        site: &BuiltinSite,
        values: &[Value],
        f: &mut Frame,
    ) -> Result<(), Signal> {
        let Some(ir::Arg::Ref(ir::Place::Field(rec, _))) = &site.receiver_arg else {
            return Ok(());
        };
        let blob = match values.first() {
            Some(Value::Library(_, h)) => match &*h.borrow() {
                al_builtins::value::LibraryValue::InStream(s) => s.live_blob().cloned(),
                _ => None,
            },
            _ => None,
        };
        let Some(blob) = blob else {
            return Ok(());
        };
        if let Value::Record(r) = self.read(rec, f)? {
            if blob.borrow().inserted
                && r.borrow()
                    .fields
                    .iter()
                    .any(|v| matches!(v, Value::Blob(b) if std::sync::Arc::ptr_eq(b, &blob)))
            {
                return Err(Signal::Unsupported(
                    "Media.ImportStream from a stream on a Blob field of the same record that an Insert stored (BC imports nothing there; why is not pinned)"
                        .into(),
                ));
            }
        }
        Ok(())
    }

    /// A media imported into a field of a Media Resources row: BC keeps no Tenant Media row for it once the row is
    /// inserted (metadata/platform-tables/PtCloudTables.al:352 'tenant media' = 'no tenant media row'); before the
    /// Insert it is not pinned. So the runtime's Tenant Media row of that media is refused (`MediaStore::outside_tenant`).
    fn note_media_resources_import(&mut self, site: &BuiltinSite, id: [u8; 16], f: &mut Frame) -> Result<(), Signal> {
        use al_builtins::builtin_id::ids;
        if !matches!(
            site.id,
            ids::MEDIA_IMPORTSTREAM_1 | ids::MEDIA_IMPORTSTREAM_2 | ids::MEDIA_IMPORTFILE_1
        ) || id == [0; 16]
        {
            return Ok(());
        }
        let Some(ir::Arg::Ref(ir::Place::Field(rec, _))) = &site.receiver_arg else {
            return Ok(());
        };
        if let Value::Record(r) = self.read(rec, f)? {
            let table = r.borrow().table;
            if self.engine.program.objects[table as usize].id == Some(crate::platform::MEDIA_RESOURCES) {
                self.media.outside_tenant.borrow_mut().insert(id);
            }
        }
        Ok(())
    }

    /// `Op::Builtin`: runs the builtin on its short or full path, lets an error leave it (`leave_builtin`), then lets the
    /// profiler book a pending tick to it.
    #[inline(always)]
    fn op_builtin(&mut self, site: &BuiltinSite, f: &mut Frame, nl: u16) -> Result<Value, Signal> {
        let v = match (site.plain, site.native, site.in_place_local) {
            (true, Some(native), _) => self.run_plain_builtin(site, native, f, nl),
            (_, Some(native), Some(i)) if holds_in_place_kind(&f.locals[i as usize]) => {
                self.run_in_place_builtin(site, native, i as usize, f, nl)
            }
            _ => self.run_builtin(site, f, nl),
        };
        // The one place an error crosses a builtin (al-builtins `leave_builtin`): it notes the call that raised it and keeps
        // the answer of `Error(<global Text variable>)` only where measured.
        let v = al_builtins::native::leave_builtin(site.id, v);
        if let Some(g) = site.single_write {
            self.single_written(&f.instance, g as usize);
        }
        self.profile_builtin();
        v
    }

    #[inline]
    fn single_write_op(&mut self, i: usize, kind: SingleWriteKind, f: &Frame) {
        match kind {
            SingleWriteKind::Replace => self.single_replaced(&f.instance, i),
            SingleWriteKind::ModifyTemp => self.single_wrote_temp(&f.instance, i),
            SingleWriteKind::Modify => self.single_wrote(&f.instance, i),
        }
    }

    fn run_builtin(&mut self, site: &BuiltinSite, f: &mut Frame, nl: u16) -> Result<Value, Signal> {
        let mut recv = site.receiver.map(|r| take(f, r, nl));
        let mut values = if site.arg_regs.is_empty() {
            Vec::new()
        } else {
            self.spare_vec(site.arg_regs.len())
        };
        for &r in &site.arg_regs {
            values.push(take(f, r, nl));
        }
        self.builtin_prologue(site, recv.as_ref(), &mut values, f)?;
        let open = match site.temp_blob {
            SiteCheck::Never => None,
            SiteCheck::StreamsKept if !crate::temp_blob_share::streams_kept() => None,
            _ => self.temp_blob_share_guard(site, nl, &mut recv, &values, f)?,
        };
        if !self.validate_sites.is_empty() {
            self.note_builtin_field_write(site, f)?;
        }
        if let Some(answer) = self.builtin_guards(site, recv.as_ref(), &values)? {
            return Ok(answer);
        }
        if site.vm_class {
            // `Report.Run` on a variable: the variable gets a new instance afterwards (see `report_fresh_instance`).
            if site.id == al_builtins::builtin_id::ids::REPORT_RUN_1 {
                if let (Some(Value::Codeunit(old)), Some(ir::Arg::Ref(place))) = (recv.clone(), &site.receiver_arg) {
                    self.report.rebind_after_run = true;
                    let r = self.vm_class_call(
                        site.id,
                        site.class,
                        recv,
                        site.receiver_arg.as_ref(),
                        values,
                        site.ret_used,
                        f,
                    );
                    self.report.rebind_after_run = false;
                    self.report_mark_started(&old, crate::reports::running::Started::Run);
                    let fresh = self.report_fresh_instance(&old);
                    self.write(place, Value::Codeunit(fresh), f)?;
                    return r;
                }
            }
            let modal = match (&recv, &site.receiver_arg) {
                (Some(Value::Codeunit(old)), Some(ir::Arg::Ref(place)))
                    if site.id == al_builtins::builtin_id::ids::REPORT_RUNMODAL_1 =>
                {
                    Some((old.clone(), place))
                }
                _ => None,
            };
            let receiver = site.receiver_arg.as_ref();
            let r = self.vm_class_call(site.id, site.class, recv, receiver, values, site.ret_used, f);
            return match modal {
                Some((old, place)) => self.report_after_run_modal(r, &old, place, f),
                None => r,
            };
        }
        let Some(mut native) = site.native else {
            return Err(Signal::unsupported(format!("builtin {}", site.id)));
        };
        let dotnet_stream = self.dotnet_stream_into_instream(site.id, &mut values)?;
        if matches!(
            site.id,
            al_builtins::builtin_id::ids::MEDIA_IMPORTSTREAM_1 | al_builtins::builtin_id::ids::MEDIA_IMPORTSTREAM_2
        ) {
            self.refuse_media_import_from_own_blob(site, &values, f)?;
        }
        if open.is_none()
            && let Some(answer) = self.media_import_from_uncreated(site, recv.as_ref(), &values, f)?
        {
            return Ok(answer);
        }
        if site.id == al_builtins::builtin_id::ids::SYSTEM_CLEAR_1 {
            // `Clear` of a Variant empties it, whatever it holds (types/lt-variant/VaTIs*.al:Is_Empty_Variant `V := 5; Clear(V)`
            // has no type flag left); the native clears a value to the default of its own kind.
            if let Some(ir::Arg::Ref(p)) = site.args.first() {
                if self.json_clear_keeps(p, f) {
                    al_builtins::assumptions::assume(al_builtins::assumptions::Assumption::JsonVariableObjectAndNode);
                    return Ok(Value::Null);
                }
                if let Some(v) = values.first_mut() {
                    self.clear_shared_codeunit(p, v, f)?;
                    self.temp_blob_cleared(v);
                    if self.clear_shared_elements(p, v, f)? {
                        return Ok(Value::Null);
                    }
                }
                // What Clear does to a row of a multi-dimensional array is not pinned (only a row as an argument is).
                if let ir::Place::Index(base, idx) = p {
                    let base_type = self.place_type(base, f);
                    if let al_builtins::value::RtType::Array(d, el) = base_type {
                        if idx.len() < d.len() {
                            // The cells of that row become the default of their type and the other rows stay (misc/lt-probes-needed-6/
                            // corpus:"LT PnF Array Row Clear"/Array_ClearRow, an Integer array[3, 4]; corpus:"LT Clear Array Row":
                            // Clear_Row_TextArray2D, _DecimalArray2D, _RecordArray2D; a record cell loses its filters too). Other
                            // element types are not pinned.
                            if !matches!(
                                *el,
                                al_builtins::value::RtType::Integer
                                    | al_builtins::value::RtType::Decimal
                                    | al_builtins::value::RtType::Text(_)
                                    | al_builtins::value::RtType::Record(..)
                            ) {
                                return Err(Signal::Unsupported(
                                    "Clear of a row of a multi-dimensional array of a type the corpus does not pin"
                                        .into(),
                                ));
                            }
                            drop(values);
                            let Some((arr, start, len)) = self.row_range(base, idx, f)? else {
                                return Err(Signal::Unsupported("Clear of a row of an array (not pinned)".into()));
                            };
                            if matches!(*el, al_builtins::value::RtType::Record(..)) {
                                let cells: Vec<Value> = arr.borrow()[start..start + len].to_vec();
                                for c in cells {
                                    if let Value::Record(rc) = c {
                                        self.record_op(al_builtins::record_op::RecordOp::Clear, &rc, &mut [])?;
                                    }
                                }
                                return Ok(Value::Null);
                            }
                            for c in &mut arr.borrow_mut()[start..start + len] {
                                *c = Value::default_for(&el);
                            }
                            return Ok(Value::Null);
                        }
                    }
                }
                // An Interface variable too: it is unassigned afterwards and a call raises "Interface not initialized"
                // (corpus:"LT P95 Clear Interface"/ClearInterface; corpus:"LT OjT Interface Basics"/Uninitialized_AfterClear).
                if matches!(
                    self.place_type(p, f),
                    al_builtins::value::RtType::Variant | al_builtins::value::RtType::Interface(_)
                ) {
                    drop(values);
                    self.write(p, Value::Null, f)?;
                    return Ok(Value::Null);
                }
            }
        }
        // CopyArray: a multi-dimensional source raises (corpus:"LT SyT Arrays"/Array_MultiDimensional_ClearAndCopy
        // `af172`); a multi-dimensional destination with a one-dimensional source is not pinned. A row of a two-dimensional array as
        // the destination is a copy that is written back (corpus:"LT ARR Tests"/TwoDim_CopyArrayRow).
        let mut copy_array_row_back = None;
        let mut copy_array_own = None;
        if site.id == al_builtins::builtin_id::ids::SYSTEM_COPYARRAY_1 {
            let multi = |s: &mut Self, p: &ir::Place, f: &mut Frame| matches!(s.place_type(p, f), al_builtins::value::RtType::Array(d, _) if d.len() > 1);
            let src_multi = match site.args.get(1) {
                Some(ir::Arg::Ref(p)) => multi(self, p, f),
                _ => false,
            };
            let dst_multi = match site.args.first() {
                Some(ir::Arg::Ref(p)) => multi(self, p, f),
                _ => false,
            };
            // The source decides; a source that is the array a procedure returns has no place, there the destination does.
            let json = |s: &Self, i: usize| matches!(site.args.get(i), Some(ir::Arg::Ref(p)) if crate::json_vars::is_json_array(&s.place_type(p, f)));
            if json(self, 1) || json(self, 0) {
                native = al_builtins::array_builtins::copy_json_array;
            }
            if src_multi {
                return al_builtins::native::raise(
                    "CopyArray: The source array must be one dimensional.",
                    "ArrayDimension",
                );
            }
            if dst_multi {
                return Err(Signal::Unsupported(
                    "CopyArray into a multi-dimensional array from a one-dimensional one (not pinned)".into(),
                ));
            }
            if let (Some(ir::Arg::Ref(ir::Place::Index(..))), Some(v @ Value::Array(_))) =
                (site.args.first(), values.first())
            {
                copy_array_row_back = Some(v.clone());
            }
            if let (Some(ir::Arg::Ref(p)), Some(Value::Array(a))) = (site.args.first(), values.first()) {
                self.note_replacing(a, p, f);
                // The type of a row is the one of its elements (`place_type`).
                let element = match self.place_type(p, f) {
                    al_builtins::value::RtType::Array(_, element) => *element,
                    element => element,
                };
                // Interfaces in a row of a 2D array, or in an array copied onto itself, are not measured.
                let unmeasured = matches!(element, al_builtins::value::RtType::Interface(_))
                    && (copy_array_row_back.is_some()
                        || matches!(values.get(1), Some(Value::Array(b)) if std::rc::Rc::ptr_eq(a, b)));
                copy_array_own = (!unmeasured).then(|| (a.clone(), a.borrow().clone(), element));
            }
        }
        let dead_record = copy_array_own.as_ref().is_some_and(|(into, _, element)| {
            crate::returned_array::reads_dead_record(element, into.borrow().len(), &values)
        });
        let opened_stream = crate::stream_holder::opened_stream(site.id, &values);
        if site.page_run_variant {
            self.variant_refs.page_run_record = true;
        }
        let mut result = self.run_native(
            native,
            site.id,
            site.class,
            site.receiver_arg.as_ref(),
            &site.args,
            recv,
            values,
            site.ret_used,
            f,
        );
        if dead_record && matches!(result, Err(Signal::Unsupported(_))) {
            result = Err(crate::returned_array::copy_of_dead_record());
        }
        if site.page_run_variant {
            self.variant_refs.page_run_record = false;
        }
        if let (Some(open), Ok(_)) = (open, &result) {
            self.temp_blob_attach_open(*open);
        }
        if result.is_ok() {
            self.note_temp_blob_impl_field(site.id, site.receiver_arg.as_ref(), &site.args, f);
            self.note_stream_holder(opened_stream, site.receiver_arg.as_ref(), f);
        }
        if let (Some((into, own, element)), Ok(_)) = (copy_array_own, &result) {
            self.copyarray_elements(&into, own, &element)?;
        }
        if let (Some(row), Some(ir::Arg::Ref(p)), Ok(_)) = (copy_array_row_back, site.args.first(), &result) {
            self.write(p, row, f)?;
        }
        if let Some(arg) = dotnet_stream {
            self.dotnet_stream_after(arg, &result)?;
        }
        if let Ok(Value::Guid(id)) = &result {
            self.note_media_resources_import(site, *id, f)?;
        }
        // Name the builtin whose argument was not the text it takes.
        result.map_err(|e| Self::name_builtin_refusal(site, e))
    }
}

/// `:=` (`Op::StoreLocal`, `Op::StorePlace`) of an InStream shares the stream with the target; the stream keeps that a
/// variable assignment shared it (`al_builtins::stream_line_breaks`). An OutStream's copy loses its stamp
/// (`dotnet::unstamp_out_stream`).
#[inline]
fn mark_assigned_stream(followed: &mut crate::stream_variables::StreamVariables, v: &Value) {
    followed.handed_out(v);
    if let Value::Library(al_builtins::library_kind::LibraryKind::InStream, h) = v
        && let al_builtins::value::LibraryValue::InStream(s) = &mut *h.borrow_mut()
    {
        s.shared_by_assign = true;
    }
    crate::dotnet::unstamp_out_stream(v);
}

/// A value [`Session::run_in_place_builtin`] runs on: an InStream, OutStream or TextBuilder handle.
#[inline(always)]
fn holds_in_place_kind(v: &Value) -> bool {
    matches!(
        v,
        Value::Library(
            al_builtins::library_kind::LibraryKind::InStream
                | al_builtins::library_kind::LibraryKind::OutStream
                | al_builtins::library_kind::LibraryKind::TextBuilder,
            _
        )
    )
}

/// A number, a Boolean or a text: it leads to no record and is no TextConstant.
#[inline(always)]
pub(super) fn is_scalar(v: &Value) -> bool {
    matches!(
        v,
        Value::Integer(_)
            | Value::BigInteger(_)
            | Value::Decimal(_)
            | Value::Boolean(_)
            | Value::Byte(_)
            | Value::Char(_)
            | Value::Text(_)
            | Value::Code(_)
    )
}

/// The arguments of a builtin as it gets them when one is a TextConstant or a captioned Option field a Variant held
/// (`al_builtins::conv::text_constant`).
#[inline]
fn text_constant_arguments(s: &Session, site: &BuiltinSite, values: &mut [Value]) -> Result<(), Signal> {
    if !values
        .iter()
        .any(|v| matches!(v, Value::TextConst(..) | Value::CaptionedOption(_)))
    {
        return Ok(());
    }
    al_builtins::conv::text_constant::read_arguments(s, site.id.name(), values, |i| {
        matches!(site.args.get(i), Some(ir::Arg::Ref(_)))
    })
}

impl Session {
    /// `Some` when `site` is the store of a `var` parameter, emitted with `d == a` (the value stays in its register):
    /// `Session::var_param_store` reads the value in register `a` where it is, and a frame with no bound field skips the
    /// call (nothing to check or mark). `None` for any other site.
    #[inline]
    fn var_param_aux(&self, site: &AuxSite, f: &Frame, d: u16, a: u16) -> Option<Result<(), Signal>> {
        let (AuxSite::VarParam { i, store }, true) = (site, d == a) else {
            return None;
        };
        if f.bound_fields.is_none() {
            return Some(Ok(()));
        }
        Some(self.var_param_store(f, *i, *store, &f.locals[a as usize]))
    }
}
