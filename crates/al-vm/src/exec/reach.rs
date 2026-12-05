//! Where a marked value reaches (ADR-086 step 3, the middle path; owner, 2026-12-04): a use of a marked value inside an
//! AL routine (`al_builtins::assumptions::marks_reach`: a marked row read, the login's WorkDate, a SingleInstance global,
//! a Global Triggers setup take) does not flag the test. Its marks go onto the values the running instruction writes, and
//! travel with them. The test is flagged with a value's marks only where the value reaches a sink:
//! 1. it decides a conditional jump, anywhere (`if`, `case`, `while`, `until`, a short-circuit `and`/`or`, the bounds of
//!    a `for`, the collection of a `foreach`; the `if not Equal(..) then Error(..)` of every Assert codeunit is one);
//! 2. it is an operand of `TestField` or `FieldError`;
//! 3. it is an operand of an instruction that raises an error (`Error`, a failing builtin, a call whose callee raised,
//!    also when `asserterror` or a TryFunction call catches it), or a use happened while that instruction ran; and,
//!    whether it raised or not, an operand that decides whether an instruction raises: a divisor (`div`, `mod`, `/`), a
//!    text converted into a Text or Code with a length (also the conversion lowering puts before a record field store),
//!    the value of `Record.Validate`, `FieldRef.Validate` and `FieldRef.Value`, the operands of a statement-form `Get`,
//!    `Find*`, `Insert`, `Modify`, `Delete`, `Rename`, `Evaluate`, `Run`, `SelectToken` or `ReadFrom`;
//! 4. it is written where this module does not follow it: a base or extension global (`Place::BaseGlobal`,
//!    `Place::ExtGlobal`).
//!
//! A use outside every routine (runner code between routines), and every use inside an install routine
//! (`assumptions::carrying`) or a value scope (`assumptions::value_scope`), flags or scopes as before: the collection is
//! al-builtins `assumptions::marks_reach`. Implicit flow is coarse (no precise step 4): a routine that starts inside an
//! instruction other than a user call (a trigger, a subscriber, a handler) while that instruction's operands or uses are
//! marked runs with those marks on every value it reads (its context), so any jump in it flags; what it gives back (its
//! returned value, its parameters, its object's globals) joins the instruction's result. A row written while the running
//! instruction's operands or its routine's context are marked stores them (`assumptions::set_write_marks`, read by
//! `assumptions::carried`), and a later read of the row is a use again. A buffer that several variables share carries its
//! own marks ([`cells`], one resolver `cells::cell_of` for a Blob and its streams, a record, a List, a Dictionary, a Json
//! value and a .NET handle): a read, an assignment or a move of a variable that holds it reads the buffer's marks. A
//! builtin or .NET call writes its own into the buffers of its receiver, of the `var` arguments it writes and of the
//! reference values it takes by value, an array included ([`held`]). A record it takes by value is the caller's buffer
//! too: the runtime writes one only whole, through [`content_replaced`] (`RecordRef.SetTable`), and a source it only
//! reads ([`reads_only`]) stays as it was. A write to a part of the variable joins the buffer's marks, and a whole-content write
//! (every write of another record's fields into a record, `Clear`, a record's `Copy`: [`content_replaced`]; `Clear` of an
//! array, which resets it in place) replaces them. So an OutStream write
//! reaches the Blob and every InStream, `CopyStream`, assignment and row copy of it, and a List passed by value carries
//! the callee's writes.
//!
//! The marks flow as an over-approximation. An instruction's target gets the union of its operand registers, the
//! routine's context and the uses that happened while it ran. A user call hands each argument's marks to the parameter at
//! its position (an event raise hands each subscriber the publisher arguments its parameters match by name, [`subscriber`]), gives back the marks of the returned value, and joins into each `var` argument's place the marks its
//! parameter held at the return. A builtin or .NET call gives the union of its receiver and arguments to its result, its
//! receiver's place and every `var` argument's place. A place's marks are its root's and its array indexes': a record field is its record
//! variable's, an interface call's result carries its receiver's, a global is per instance and slot (a new instance, also one of a later session, starts with none). A
//! global keeps its marks as long as its instance lives, also from one test to the next. Each test is its own unit
//! ([`start_test`]): the test runner's routines around it neither hand it their marks nor take what it gives back.

use super::{Chunk, Op};
use al_builtins::assumptions::{self, HitSet};
use al_builtins::value::{Instance, RtType, Value};
use al_ir as ir;
use std::cell::RefCell;
use std::collections::HashMap;
use std::rc::{Rc, Weak};

mod cells;
#[cfg(test)]
mod tests;
use cells::{Cell, Cells};

/// Where an instruction writes.
#[derive(Clone, Copy)]
enum Root {
    Reg(u16),
    Global(usize),
    /// A place this module does not follow (a base or extension global): a marked value written there is a sink.
    Untracked,
}

/// The marks of one running routine.
struct FrameMarks {
    regs: Vec<HitSet>,
    /// The instance whose globals the routine reads and writes (its address keys [`Reach::globals`]).
    instance: Weak<RefCell<Instance>>,
    params: usize,
    ret_local: Option<usize>,
    /// The marks every value of the routine carries: it started inside a marked instruction (see the module comment).
    ctx: HitSet,
    /// Started inside an instruction other than a user call: what it gives back joins that instruction's result.
    ambient: bool,
    /// The marks of the value of the last `exit(value)`.
    ret: Option<HitSet>,
    /// What the instruction that ran last writes: its targets (`true` = replaces, `false` = joins), the union of its
    /// operands, and for a user call the `var` places by argument index.
    targets: Vec<(Root, bool)>,
    by_ref: Vec<(usize, Root)>,
    operands: HitSet,
    call: bool,
    /// For a user call, what picked the code that ran or the places it writes: the receiver of an interface call (it
    /// chose the implementation) and the index expressions of the `var` places. They join the result and every `var`
    /// place.
    picks: HitSet,
    /// The instruction is `TestField` or `FieldError`.
    check: bool,
    /// Uses, and what routines it started gave back, while the instruction ran.
    inner: HitSet,
    /// The shared buffers the instruction writes into ([`cells`]).
    cells: Vec<Cell>,
}

#[derive(Default)]
struct Reach {
    frames: Vec<FrameMarks>,
    /// The marks of the globals per instance (its address) and slot: each instance's globals are its own.
    globals: Globals,
    /// The argument marks of the user call about to start its routine.
    call_in: Option<Vec<HitSet>>,
    /// What the routine that returned last gave back: its value's marks and its parameters' marks.
    returned: Option<(HitSet, Vec<HitSet>)>,
    /// The event raises running, innermost last ([`raising`]).
    raises: Vec<Raise>,
    /// The marks of the shared buffers ([`cells`]).
    cells: Cells,
    /// The buffers the running instruction replaced whole ([`content_replaced`]), each with the marks of its new content.
    replaced: Vec<(Cell, HitSet)>,
}

/// An event raise that a user call started (its call site targets a publisher, so no routine of the call site runs).
struct Raise {
    /// The number of frames when it started: its subscribers start on top of the caller.
    depth: usize,
    /// The marks of the call's arguments, by publisher parameter; `None` when no user call handed any.
    args: Option<Vec<HitSet>>,
    /// What its subscribers gave back, by publisher parameter (the union over the subscribers).
    back: Vec<HitSet>,
}

/// The marks of the globals by instance address and slot, and a weak handle per instance that keeps its address from
/// being reused while the marks are kept.
#[derive(Default)]
struct Globals {
    marks: HashMap<(usize, usize), HitSet>,
    pins: HashMap<usize, Weak<RefCell<Instance>>>,
}

impl Globals {
    fn get(&self, instance: &Weak<RefCell<Instance>>, slot: usize) -> HitSet {
        self.marks
            .get(&(instance.as_ptr() as usize, slot))
            .copied()
            .unwrap_or_default()
    }

    fn slot(&mut self, instance: &Weak<RefCell<Instance>>, slot: usize) -> &mut HitSet {
        let at = instance.as_ptr() as usize;
        self.pins.entry(at).or_insert_with(|| instance.clone());
        self.marks.entry((at, slot)).or_default()
    }

    /// The marks of every global of `instance`.
    fn of(&self, instance: &Weak<RefCell<Instance>>) -> impl Iterator<Item = HitSet> + '_ {
        let at = instance.as_ptr() as usize;
        self.marks.iter().filter(move |((i, _), _)| *i == at).map(|(_, &m)| m)
    }

    /// Drops the marks of every instance that no longer lives. A live instance keeps its globals' values from one test to
    /// the next (the test codeunit's own instance, a SingleInstance codeunit's until `reset_single_instances`), so it keeps
    /// their marks.
    fn drop_dead(&mut self) {
        self.pins.retain(|_, w| w.strong_count() > 0);
        let pins = &self.pins;
        self.marks.retain(|(at, _), _| pins.contains_key(at));
    }
}

thread_local! {
    static STATE: RefCell<Reach> = RefCell::new(Reach::default());
}

/// Routine `r` starts on `chunk`, on the globals of `instance`. End it with [`Entered::leave`]; when the run unwinds
/// past it instead (a panic the test run catches), dropping the guard ends it, so no frame or hand-over is left behind
/// for the code the thread runs next.
pub(crate) fn enter(chunk: &Chunk, instance: &Rc<RefCell<Instance>>, r: &ir::Routine) -> Entered {
    STATE.with(|s| {
        s.borrow_mut()
            .enter(chunk, Rc::downgrade(instance), r.params, r.ret_local)
    });
    Entered(())
}

/// A routine [`enter`] started that has not ended.
#[must_use]
pub(crate) struct Entered(());

impl Entered {
    /// The routine ended; `raised`: with an error.
    pub(crate) fn leave(self, raised: bool) {
        std::mem::forget(self);
        STATE.with(|s| s.borrow_mut().leave(raised));
    }
}

impl Drop for Entered {
    fn drop(&mut self) {
        // Unwinding: a borrow the panic interrupted is left alone rather than panicking again.
        STATE.with(|s| {
            if let Ok(mut s) = s.try_borrow_mut() {
                s.leave(false);
            }
        });
    }
}

/// The user call about to run raises an event instead of entering a routine. Each subscriber takes the marks of the
/// publisher arguments its parameters match ([`subscriber`]); what the subscribers give back joins the call's result and
/// `var` places when the returned guard drops.
pub(crate) fn raising() -> Raising {
    STATE.with(|s| {
        let mut s = s.borrow_mut();
        let args = s.call_in.take();
        let back = vec![HitSet::NONE; args.as_ref().map_or(0, Vec::len)];
        let depth = s.frames.len();
        s.raises.push(Raise { depth, args, back });
    });
    Raising(())
}

/// An event raise [`raising`] started that has not ended.
#[must_use]
pub(crate) struct Raising(());

impl Drop for Raising {
    fn drop(&mut self) {
        STATE.with(|s| {
            if let Ok(mut s) = s.try_borrow_mut() {
                s.call_in = None;
                if let Some(Raise {
                    args: Some(_), back, ..
                }) = s.raises.pop()
                {
                    s.returned = Some((HitSet::NONE, back));
                }
            }
        });
    }
}

/// A subscriber is about to start; `map[i]`: the publisher parameter its parameter `i` binds (`None`: the sender). When a
/// user call raised the event, the subscriber starts as that call's callee, each parameter with its publisher argument's
/// marks. A raise a builtin started (a table event) hands nothing: the subscriber starts inside the builtin.
pub(crate) fn subscriber(map: &[Option<usize>]) {
    STATE.with(|s| {
        let mut s = s.borrow_mut();
        let depth = s.frames.len();
        let args = match s.raises.last() {
            Some(Raise {
                depth: d,
                args: Some(args),
                ..
            }) if *d == depth => map
                .iter()
                .map(|m| m.and_then(|j| args.get(j).copied()).unwrap_or_default())
                .collect(),
            _ => return,
        };
        s.call_in = Some(args);
    });
}

/// The subscriber [`subscriber`] started has ended: its parameters' marks join the raise's, by publisher parameter.
pub(crate) fn subscribed(map: &[Option<usize>]) {
    STATE.with(|s| {
        let mut s = s.borrow_mut();
        s.call_in = None;
        let depth = s.frames.len();
        let Some((_, params)) = s.returned.take() else {
            return;
        };
        if let Some(Raise {
            depth: d,
            args: Some(_),
            back,
        }) = s.raises.last_mut()
            && *d == depth
        {
            for (i, m) in map.iter().enumerate() {
                if let (Some(j), Some(p)) = (m, params.get(i)) {
                    if let Some(b) = back.get_mut(*j) {
                        *b = *b | *p;
                    }
                }
            }
        }
    });
}

/// An `asserterror` body caught an error in the running routine.
pub(crate) fn caught() {
    STATE.with(|s| s.borrow_mut().raised());
}

/// The runtime replaced the whole content of the record buffer `dst` by `src`'s, or by the default (`None`): every
/// writer of another record's fields into it (`Session::replace_record_fields`: an assignment, `RecordRef.SetTable`, the
/// Page writers), and `Clear` and `Copy` of a record (`Session::record_op`). The buffer's marks become `src`'s and the
/// running instruction's; the marks of the old content go with it. Also when nothing carries marks yet: the instruction's
/// own marks still reach the buffer, which `RecordRef.SetTable` writes without taking it as a place.
pub(crate) fn content_replaced(dst: &crate::records::Rec, src: Option<&crate::records::Rec>) {
    STATE.with(|s| {
        let mut s = s.borrow_mut();
        let m = src.map_or(HitSet::NONE, |r| s.cells.marks(&cells::shared_cell(r)));
        if s.frames.is_empty() && s.cells.is_empty() && m.is_none() {
            return;
        }
        s.replaced.push((cells::shared_cell(dst), m));
    });
}

/// Instruction `op` of `chunk` is about to run.
#[inline]
pub(crate) fn step(chunk: &Chunk, op: &Op, locals: &[Value]) {
    STATE.with(|s| s.borrow_mut().step(chunk, op, locals));
}

/// A test starts: the globals of instances that no longer live drop their marks; a live instance's globals keep theirs as
/// long as they keep their values. The test runs as its own unit until the returned guard drops: the routines still
/// running are the test runner's, inside the one instruction that runs every test of the codeunit (its `Codeunit.Run`),
/// and they neither hand their marks to the test, its runner steps and its method nor take what those give back.
pub fn start_test() -> TestUnit {
    STATE.with(|s| {
        let mut s = s.borrow_mut();
        s.globals.drop_dead();
        s.cells.drop_dead();
        s.call_in = None;
        s.returned = None;
        let uses = HitSet::of(assumptions::take_reached());
        if let Some(f) = s.frames.last_mut() {
            f.inner = f.inner | uses;
        }
        let runner = std::mem::take(&mut s.frames);
        assumptions::set_write_marks(HitSet::NONE);
        assumptions::reach_collect(false);
        TestUnit(runner)
    })
}

/// The test [`start_test`] started; dropping it gives the test runner's routines back their frames.
#[must_use]
pub struct TestUnit(Vec<FrameMarks>);

impl Drop for TestUnit {
    fn drop(&mut self) {
        let runner = std::mem::take(&mut self.0);
        STATE.with(|s| {
            // Unwinding: a borrow the panic interrupted is left alone rather than panicking again.
            let Ok(mut s) = s.try_borrow_mut() else { return };
            s.frames = runner;
            if let Some(f) = s.frames.last() {
                assumptions::set_write_marks(f.write_marks());
                assumptions::reach_collect(true);
            }
        });
    }
}

/// Where a write to `p` goes; `None` for a local beyond the routine's registers.
fn place_root(p: &ir::Place, nlocals: u16) -> Option<Root> {
    match p {
        ir::Place::Local(i) => u16::try_from(*i).ok().filter(|&r| r < nlocals).map(Root::Reg),
        ir::Place::Global(i) => Some(Root::Global(*i)),
        ir::Place::Field(inner, _) | ir::Place::Index(inner, _) | ir::Place::RecGlobal(inner, ..) => {
            place_root(inner, nlocals)
        }
        ir::Place::BaseGlobal(_) | ir::Place::ExtGlobal(..) => Some(Root::Untracked),
    }
}

/// The test is flagged with `m` (inside a value scope: the scope gets it).
fn flag(m: HitSet) {
    if !m.is_none() {
        assumptions::flag(m.bits());
    }
}

impl FrameMarks {
    /// The marks of register `r`.
    fn reg(&self, r: u16) -> HitSet {
        self.regs.get(usize::from(r)).copied().unwrap_or_default() | self.ctx
    }

    /// The marks of what `root` holds.
    fn root(&self, globals: &Globals, root: Option<Root>) -> HitSet {
        match root {
            Some(Root::Reg(r)) => self.reg(r),
            Some(Root::Global(i)) => globals.get(&self.instance, i) | self.ctx,
            Some(Root::Untracked) | None => self.ctx,
        }
    }

    /// The marks of the index expressions of `p` (each a register, see `compile.rs` `rplace`): an index picks the element
    /// read or written.
    fn index_marks(&self, p: &ir::Place) -> HitSet {
        match p {
            ir::Place::Index(inner, idx) => idx.iter().fold(self.index_marks(inner), |m, e| match e {
                ir::Expr::Load(ir::Place::Local(r)) => m | u16::try_from(*r).map_or(HitSet::NONE, |r| self.reg(r)),
                _ => m,
            }),
            ir::Place::Field(inner, _) | ir::Place::RecGlobal(inner, ..) => self.index_marks(inner),
            ir::Place::Local(_) | ir::Place::Global(_) | ir::Place::BaseGlobal(_) | ir::Place::ExtGlobal(..) => {
                HitSet::NONE
            }
        }
    }

    /// The marks of the index expressions of every `var` argument's place.
    fn ref_index_marks<'a>(&self, args: impl Iterator<Item = &'a ir::Arg>) -> HitSet {
        args.fold(HitSet::NONE, |m, a| match a {
            ir::Arg::Ref(p) => m | self.index_marks(p),
            _ => m,
        })
    }

    fn union_of(&self, rs: &[u16]) -> HitSet {
        rs.iter().fold(self.ctx, |m, &r| m | self.reg(r))
    }

    /// The marks a row written by the running instruction stores.
    fn write_marks(&self) -> HitSet {
        self.ctx | self.operands | self.inner
    }
}

impl Reach {
    fn enter(&mut self, chunk: &Chunk, instance: Weak<RefCell<Instance>>, params: usize, ret_local: Option<usize>) {
        if self.frames.is_empty() {
            assumptions::reach_collect(true);
        }
        // The instruction that starts the routine has not ended: its uses so far join it.
        let uses = HitSet::of(assumptions::take_reached());
        let caller = self.frames.last_mut();
        if let Some(f) = caller {
            f.inner = f.inner | uses;
        } else {
            flag(uses);
        }
        let mut regs = vec![HitSet::NONE; usize::from(chunk.nlocals) + usize::from(chunk.temps)];
        let (ctx, ambient) = match (self.call_in.take(), self.frames.last()) {
            (Some(args), f) => {
                regs.iter_mut().zip(args).take(params).for_each(|(r, a)| *r = a);
                (f.map_or(HitSet::NONE, |f| f.ctx), false)
            }
            // Started inside an instruction other than a user call: it runs under that instruction's marks.
            (None, Some(f)) => (f.ctx | f.operands | f.inner, true),
            (None, None) => (HitSet::NONE, false),
        };
        self.frames.push(FrameMarks {
            regs,
            instance,
            params,
            ret_local,
            ctx,
            ambient,
            ret: None,
            targets: Vec::new(),
            by_ref: Vec::new(),
            operands: HitSet::NONE,
            call: false,
            picks: HitSet::NONE,
            check: false,
            inner: HitSet::NONE,
            cells: Vec::new(),
        });
        assumptions::set_write_marks(ctx);
    }

    fn leave(&mut self, raised: bool) {
        if raised {
            self.raised();
        }
        self.finish();
        if let Some(f) = self.frames.pop() {
            let ret = f
                .ret
                .unwrap_or_else(|| f.ret_local.map_or(HitSet::NONE, |l| f.reg(l as u16)));
            let params: Vec<HitSet> = (0..f.params.min(f.regs.len())).map(|p| f.reg(p as u16)).collect();
            if f.ambient {
                // A trigger, subscriber or handler: what it gives back joins the instruction that started it.
                let own = self.globals.of(&f.instance);
                let back = params.iter().copied().chain(own).fold(ret, |m, p| m | p);
                if let Some(c) = self.frames.last_mut() {
                    c.inner = c.inner | back;
                }
                self.returned = None;
            } else {
                self.returned = Some((ret, params));
            }
        }
        self.call_in = None;
        match self.frames.last() {
            Some(f) => assumptions::set_write_marks(f.write_marks()),
            None => {
                self.returned = None;
                assumptions::set_write_marks(HitSet::NONE);
                assumptions::reach_collect(false);
            }
        }
    }

    /// The instruction that ran last raised an error: its operands, and the uses while it ran, reach a sink.
    fn raised(&mut self) {
        let uses = HitSet::of(assumptions::take_reached());
        if let Some(f) = self.frames.last_mut() {
            f.inner = f.inner | uses;
            flag(f.operands | f.inner);
        } else {
            flag(uses);
        }
    }

    /// Applies what the instruction that ran last writes.
    fn finish(&mut self) {
        let uses = HitSet::of(assumptions::take_reached());
        let Some(f) = self.frames.last_mut() else {
            for (c, m) in self.replaced.drain(..) {
                self.cells.set(&c, m);
            }
            flag(uses);
            return;
        };
        let inner = std::mem::take(&mut f.inner) | uses;
        let returned = if f.call { self.returned.take() } else { None };
        // A call that entered no routine (a refused callee) leaves no hand-over for the next routine to take.
        self.call_in = None;
        // A user call's result is its callee's returned value, not its arguments.
        let v = match &returned {
            Some((ret, _)) => inner | *ret | f.picks,
            None if f.call => inner | f.picks,
            None => inner | f.operands,
        } | f.ctx;
        let (targets, by_ref) = (std::mem::take(&mut f.targets), std::mem::take(&mut f.by_ref));
        for &(root, replace) in &targets {
            set(f, &mut self.globals, root, v, replace);
        }
        for (c, m) in self.replaced.drain(..) {
            self.cells.set(&c, m | v);
        }
        for c in f.cells.drain(..) {
            self.cells.join(&c, v);
        }
        if let Some((_, params)) = &returned {
            for &(k, root) in &by_ref {
                let m = params.get(k).copied().unwrap_or_default() | inner | f.picks | f.ctx;
                set(f, &mut self.globals, root, m, false);
            }
        }
        if f.check {
            flag(f.operands);
        }
        (f.operands, f.call, f.picks, f.check) = (HitSet::NONE, false, HitSet::NONE, false);
    }

    fn step(&mut self, chunk: &Chunk, op: &Op, locals: &[Value]) {
        self.finish();
        let Some(f) = self.frames.last_mut() else {
            return;
        };
        let cells = &self.cells;
        let nl = chunk.nlocals;
        let mut u = HitSet::NONE;
        let mut sink = false;
        match *op {
            // A copy of a value carries the marks of the buffer it holds, as a read of the variable does.
            Op::Move { d, a } => {
                u = reg_held(f, cells, locals, a);
                f.targets.push((Root::Reg(d), true));
            }
            Op::AddIntK { d, a, .. }
            | Op::NotBool { d, a }
            | Op::Un { d, a, .. }
            | Op::ConvertFieldValue { d, a, .. }
            | Op::DotNetCoerce { d, a, .. }
            | Op::DotNetOperand { d, a, .. }
            | Op::Aux { d, a, .. } => {
                u = f.reg(a);
                f.targets.push((Root::Reg(d), true));
            }
            Op::StoreLocal { i, a, .. } => {
                u = reg_held(f, cells, locals, a);
                f.targets.push((Root::Reg(i), true));
            }
            // A division raises when its divisor is 0: the divisor decides whether it raises.
            Op::Bin {
                d,
                a,
                b,
                op: ir::BinOp::IntDiv | ir::BinOp::Div | ir::BinOp::Mod,
            }
            | Op::BinI {
                d,
                a,
                b,
                op: ir::BinOp::IntDiv | ir::BinOp::Div | ir::BinOp::Mod,
            }
            | Op::DivInt { d, a, b }
            | Op::ModInt { d, a, b } => {
                u = f.reg(a) | f.reg(b);
                f.targets.push((Root::Reg(d), true));
                sink = !f.reg(b).is_none();
            }
            // A conversion into a Text or Code with a length raises when the text is longer: the text decides it.
            Op::Convert { d, a, t } => {
                u = f.reg(a);
                f.targets.push((Root::Reg(d), true));
                sink = matches!(chunk.types[t as usize], RtType::Text(Some(_)) | RtType::Code(Some(_)));
            }
            Op::Bin { d, a, b, .. }
            | Op::BinI { d, a, b, .. }
            | Op::AddInt { d, a, b }
            | Op::SubInt { d, a, b }
            | Op::MulInt { d, a, b }
            | Op::EqInt { d, a, b }
            | Op::NeInt { d, a, b }
            | Op::LtInt { d, a, b }
            | Op::LeInt { d, a, b }
            | Op::GtInt { d, a, b }
            | Op::GeInt { d, a, b }
            | Op::AndBool { d, a, b }
            | Op::OrBool { d, a, b }
            | Op::XorBool { d, a, b }
            | Op::CharAt { d, a, b } => {
                u = f.reg(a) | f.reg(b);
                f.targets.push((Root::Reg(d), true));
            }
            Op::Const { d, .. }
            | Op::ConstBesideLiteral { d, .. }
            | Op::ConstI { d, .. }
            | Op::ThisInstance { d }
            | Op::BaseInstance { d }
            | Op::Clear { a: d }
            | Op::TryArgs { d, .. } => f.targets.push((Root::Reg(d), true)),
            Op::LoadGlobal { d, i } | Op::LoadGlobalUnread { d, i } => {
                u = f.root(&self.globals, Some(Root::Global(i as usize)));
                f.targets.push((Root::Reg(d), true));
            }
            Op::ReadPlace { d, p, .. } => {
                let place = &chunk.places[p as usize];
                u = read_marks(f, &self.globals, cells, place, (locals, nl));
                f.targets.push((Root::Reg(d), true));
            }
            Op::StorePlace { p, a, .. } | Op::StoreVarSectionValue { p, a } => {
                u = reg_held(f, cells, locals, a) | f.index_marks(&chunk.places[p as usize]);
                store(f, &chunk.places[p as usize], nl, locals);
            }
            Op::StoreVariantCopy { s, a } => {
                u = reg_held(f, cells, locals, a) | f.index_marks(&chunk.variant_copies[s as usize].place);
                store(f, &chunk.variant_copies[s as usize].place, nl, locals);
            }
            Op::AppendText { s, old, a } => {
                u = f.reg(old) | f.reg(a) | f.index_marks(&chunk.appends[s as usize].place);
                store(f, &chunk.appends[s as usize].place, nl, locals);
            }
            Op::Special { s, d } => {
                let site = &chunk.specials[s as usize];
                let root = site.place.as_ref().and_then(|p| place_root(p, nl));
                u = site
                    .place
                    .as_ref()
                    .map_or(HitSet::NONE, |p| read_marks(f, &self.globals, cells, p, (locals, nl)))
                    | site.arg.map_or(HitSet::NONE, |r| f.reg(r));
                f.targets.push((Root::Reg(d), true));
                if let Some(root) = root {
                    f.targets.push((root, false));
                }
            }
            Op::JumpUnlessEqInt { a, b, .. }
            | Op::JumpUnlessNeInt { a, b, .. }
            | Op::JumpUnlessLtInt { a, b, .. }
            | Op::JumpUnlessLeInt { a, b, .. }
            | Op::JumpUnlessGtInt { a, b, .. }
            | Op::JumpUnlessGeInt { a, b, .. }
            | Op::JumpEq { a, b, .. }
            | Op::JumpLt { a, b, .. }
            | Op::JumpGt { a, b, .. } => {
                u = f.reg(a) | f.reg(b);
                sink = true;
            }
            Op::JumpIfNotBool { a, .. } | Op::JumpIfNot { a, .. } => {
                u = f.reg(a);
                sink = true;
            }
            // The bounds of a `for` and the collection of a `foreach` decide the loop's jumps.
            Op::ForStart { s } | Op::ForInit { s } => {
                let site = &chunk.fors[s as usize];
                u = f.reg(site.from) | f.reg(site.to);
                sink = true;
            }
            Op::ForeachInit { s } => {
                let coll = chunk.foreachs[s as usize].coll;
                u = reg_held(f, cells, locals, coll);
                sink = true;
            }
            Op::Call { s, d } => {
                let site = &chunk.calls[s as usize];
                let args: Vec<HitSet> = site.arg_regs.iter().map(|&r| reg_held(f, cells, locals, r)).collect();
                f.picks = f.ref_index_marks(site.args.iter());
                u = args.iter().fold(f.picks, |m, &a| m | a);
                (self.call_in, self.returned) = (Some(args), None);
                user_call(f, &site.args, nl, d);
            }
            Op::IfaceCall { s, d } => {
                let site = &chunk.ifaces[s as usize];
                let args: Vec<HitSet> = site.arg_regs.iter().map(|&r| reg_held(f, cells, locals, r)).collect();
                f.picks = f.reg(site.recv) | f.ref_index_marks(site.args.iter());
                u = args.iter().fold(f.picks, |m, &a| m | a);
                (self.call_in, self.returned) = (Some(args), None);
                user_call(f, &site.args, nl, d);
            }
            Op::Builtin { s, d } => {
                let site = &chunk.builtins[s as usize];
                if let Some(target) = whole_write_target(site, nl) {
                    // The target's old content is no operand: its register takes the sources' marks, its buffer is
                    // replaced (`content_replaced`).
                    let sources = if site.receiver.is_some() {
                        &site.arg_regs[..]
                    } else {
                        &[]
                    };
                    u = sources
                        .iter()
                        .fold(HitSet::NONE, |m, &r| m | reg_held(f, cells, locals, r));
                    f.targets.push((Root::Reg(d), true));
                    f.targets.push((target, true));
                    // `Clear` resets an array in place (al-builtins `array_clears_in_place`): the marks of its old
                    // elements go with them.
                    let in_place = |v: &Value| match v {
                        Value::Array(a) if al_builtins::native::array_clears_in_place(&a.borrow()) => cells::cell_of(v),
                        _ => None,
                    };
                    if let Some(c) = with_root(f, Some(target), locals, in_place).flatten() {
                        self.replaced.push((c, HitSet::NONE));
                    }
                } else {
                    u = site.receiver.map_or(HitSet::NONE, |r| f.reg(r))
                        | f.union_of(&site.arg_regs)
                        | f.ref_index_marks(site.receiver_arg.iter().chain(&site.args))
                        | held(
                            f,
                            cells,
                            locals,
                            (site.receiver, site.receiver_arg.as_ref()),
                            (&site.arg_regs, &site.args),
                            (Some(site.id), nl),
                        );
                    by_value_call(f, (site.receiver_arg.as_ref(), &site.args), Some(site.id), (nl, d));
                    f.check = matches!(site.id.method(), "TestField" | "FieldError");
                    sink = stores_into_field(site) || raises_unless_used(site);
                }
            }
            Op::DotNet { s, d } => {
                let site = &chunk.dotnets[s as usize];
                u = site.recv.map_or(HitSet::NONE, |r| f.reg(r))
                    | f.union_of(&site.arg_regs)
                    | f.ref_index_marks(site.args.iter())
                    | held(
                        f,
                        cells,
                        locals,
                        (site.recv, None),
                        (&site.arg_regs, &site.args),
                        (None, nl),
                    );
                by_value_call(f, (None, &site.args), None, (nl, d));
            }
            Op::RetVal { a } => f.ret = Some(f.reg(a)),
            Op::Ret => f.ret = None,
            Op::SingleWrite { .. }
            | Op::Jump { .. }
            | Op::CheckStop
            | Op::SavePos { .. }
            | Op::RestorePos { .. }
            | Op::Pos { .. }
            | Op::ForTest { .. }
            | Op::ForSet { .. }
            | Op::ForNext { .. }
            | Op::BlobFieldRead { .. }
            | Op::Assert { .. }
            | Op::ForeachNext { .. }
            | Op::IfaceResolve { .. }
            | Op::DbgHit { .. }
            | Op::CapHit { .. }
            | Op::CapBegin { .. }
            | Op::CapEnd { .. }
            | Op::CapPop
            | Op::CapLoopEnter { .. }
            | Op::CapLoopPass { .. }
            | Op::CapLoopExit { .. }
            | Op::Fault { .. }
            | Op::DotNetClear
            | Op::Assume { .. }
            | Op::RaiseBreak
            | Op::RaiseContinue => {}
        }
        f.operands = u | f.ctx;
        if sink {
            flag(f.operands);
        }
        assumptions::set_write_marks(f.write_marks());
    }
}

/// A statement-form builtin call that raises when it fails (its result unused): its operands decide whether it raises.
fn raises_unless_used(site: &super::BuiltinSite) -> bool {
    !site.ret_used
        && matches!(
            site.id.method(),
            "Get"
                | "GetBySystemId"
                | "Find"
                | "FindFirst"
                | "FindLast"
                | "FindSet"
                | "Insert"
                | "Modify"
                | "Delete"
                | "Rename"
                | "Evaluate"
                | "Run"
                | "SelectToken"
                | "ReadFrom"
        )
}

/// A record field store through a builtin: `Record.Validate` with its value, `FieldRef.Validate` and `FieldRef.Value` with
/// theirs. The value and the field's type and length decide whether it raises, as for the `Op::Convert` lowering puts
/// before a direct field store.
fn stores_into_field(site: &super::BuiltinSite) -> bool {
    use al_builtins::builtin_id::ids;
    match site.id {
        ids::RECORD_VALIDATE_1 => site.args.len() == 2,
        ids::FIELDREF_VALIDATE_1 | ids::FIELDREF_VALUE_1 => site.args.len() == 1,
        _ => false,
    }
}

/// The marks a read of `place` gets: its root's, its array indexes' and those of the buffer its root holds.
fn read_marks(
    f: &FrameMarks,
    globals: &Globals,
    cells: &Cells,
    place: &ir::Place,
    (locals, nl): (&[Value], u16),
) -> HitSet {
    let root = place_root(place, nl);
    f.root(globals, root) | f.index_marks(place) | with_root(f, root, locals, |v| cells.of(v)).unwrap_or_default()
}

/// The instruction writes `place`: a whole variable is replaced, a part of one joins, and so does the buffer the variable
/// shares with other holders.
fn store(f: &mut FrameMarks, place: &ir::Place, nl: u16, locals: &[Value]) {
    if let Some(root) = place_root(place, nl) {
        let whole = matches!(place, ir::Place::Local(_) | ir::Place::Global(_));
        f.targets.push((root, whole));
        if !whole && let Some(c) = with_root(f, Some(root), locals, cells::cell_of).flatten() {
            f.cells.push(c);
        }
    }
}

/// `k` of the value `root` holds in the running routine; `None` for no root, a place this module does not follow, or a
/// global whose instance is borrowed.
fn with_root<R>(f: &FrameMarks, root: Option<Root>, locals: &[Value], k: impl FnOnce(&Value) -> R) -> Option<R> {
    match root? {
        Root::Reg(r) => locals.get(usize::from(r)).map(k),
        Root::Global(i) => {
            let inst = f.instance.upgrade()?;
            let inst = inst.try_borrow().ok()?;
            inst.globals.get(i).map(k)
        }
        Root::Untracked => None,
    }
}

/// A builtin or .NET call takes its receiver (its register and, when it writes it back, its place), the values of
/// `arg_regs` and the places of its `var` arguments: the marks of the buffers they hold are its operands. Its written
/// marks go into the buffers it writes or shares: its receiver's, its `var` arguments' and those of the reference values
/// it takes by value (a Blob and its streams, a List, a Dictionary, a Json value, a .NET object, a RecordRef, an array:
/// `CompressArray` and `HttpHeaders.GetValues` write the caller's array in place, al-builtins `stream.rs`
/// `compress_array`, `http/headers.rs`). A record taken by value is the caller's buffer too, but the call joins nothing
/// into it: the one builtin that writes such a record, `RecordRef.SetTable` (`refs.rs` `rr_set_table_into`), writes it
/// whole through `Session::replace_record_fields`, which replaces its marks ([`content_replaced`]). A source the
/// builtin only reads ([`reads_only`]) stays as it was.
fn held(
    f: &mut FrameMarks,
    cells: &Cells,
    locals: &[Value],
    (receiver, receiver_arg): (Option<u16>, Option<&ir::Arg>),
    (arg_regs, args): (&[u16], &[ir::Arg]),
    (id, nl): (Option<al_builtins::builtin_id::BuiltinId>, u16),
) -> HitSet {
    let local = |r: u16| locals.get(usize::from(r));
    let mut m = HitSet::NONE;
    if let Some(v) = receiver.and_then(local) {
        m = m | cells.of(v);
        f.cells.extend(cells::cell_of(v));
    }
    for (k, &r) in arg_regs.iter().enumerate() {
        let Some(v) = local(r) else { continue };
        m = m | cells.of(v);
        let by_value_record = matches!(v, Value::Record(_)) && !matches!(args.get(k), Some(ir::Arg::Ref(_)));
        if by_value_record || reads_only(id, k) {
            continue;
        }
        f.cells.extend(cells::cell_of(v));
    }
    let places = receiver_arg
        .map(|a| (a, false))
        .into_iter()
        .chain(args.iter().enumerate().map(|(k, a)| (a, reads_only(id, k))));
    for (p, only_read) in places.filter_map(|(a, o)| match a {
        ir::Arg::Ref(p) => Some((p, o)),
        _ => None,
    }) {
        if let Some(c) = with_root(f, place_root(p, nl), locals, cells::cell_of).flatten() {
            m = m | cells.marks(&c);
            if !only_read {
                f.cells.push(c);
            }
        }
    }
    m
}

/// The marks of register `r` and of the buffer its value holds (a read of the variable).
fn reg_held(f: &FrameMarks, cells: &Cells, locals: &[Value], r: u16) -> HitSet {
    f.reg(r) | cells.of(&locals[usize::from(r)])
}

/// A record or array argument the builtin takes but only reads: the runtime writes only the target, never this source.
/// The source of `TransferFields` (`recmeta.rs` `Session::transfer_fields` borrows only the receiver mutably; the source
/// keeps its Blob, streams/BlobValueCopyShapes.al:252-275 E4b), of `CopyFilters` (`views.rs` `copy_filters` clones the
/// source's filters into the receiver) and of `CopyArray` (al-builtins `stream.rs` `copy_array` borrows only the target
/// mutably). A source that is also the target (`CopyArray(A, A, ..)`) takes the marks as the target.
fn reads_only(id: Option<al_builtins::builtin_id::BuiltinId>, k: usize) -> bool {
    use al_builtins::builtin_id::ids;
    let Some(id) = id else { return false };
    matches!(
        (id, k),
        (
            ids::RECORD_TRANSFERFIELDS_1 | ids::RECORD_TRANSFERFIELDS_2 | ids::RECORD_COPYFILTERS_1,
            0
        ) | (ids::SYSTEM_COPYARRAY_1, 1)
    )
}

/// The place a builtin replaces whole, from its arguments or with the default: `Clear` of its argument (every field takes
/// its default, types/TestClearContracts.al:85-97), a record's `Copy` of its receiver (a clean source makes a dirty target
/// clean, record/ACRecordIsDirty.al:296-312). `None` for every other builtin, and for a target this module does not follow.
fn whole_write_target(site: &super::BuiltinSite, nl: u16) -> Option<Root> {
    use al_builtins::builtin_id::ids;
    let target = match site.id {
        ids::SYSTEM_CLEAR_1 | ids::SYSTEM_CLEAR_2 | ids::SYSTEM_CLEAR_3 if site.receiver.is_none() => site.args.first(),
        ids::RECORD_COPY_1 => site.receiver_arg.as_ref(),
        _ => None,
    };
    match target? {
        ir::Arg::Ref(p @ (ir::Place::Local(_) | ir::Place::Global(_))) => place_root(p, nl),
        _ => None,
    }
}

/// A builtin or .NET call into register `d`: its result, its receiver's place and the places of the `var` arguments it
/// writes (not a source it only reads, [`reads_only`]) take the union of its operands.
fn by_value_call(
    f: &mut FrameMarks,
    (receiver_arg, args): (Option<&ir::Arg>, &[ir::Arg]),
    id: Option<al_builtins::builtin_id::BuiltinId>,
    (nl, d): (u16, u16),
) {
    f.targets.push((Root::Reg(d), true));
    let written = args.iter().enumerate().filter(|&(k, _)| !reads_only(id, k));
    for a in receiver_arg.into_iter().chain(written.map(|(_, a)| a)) {
        if let ir::Arg::Ref(p) = a
            && let Some(root) = place_root(p, nl)
        {
            f.targets.push((root, false));
        }
    }
}

/// A user call into register `d`: its result and its `var` arguments' places take what the callee gives back.
fn user_call(f: &mut FrameMarks, args: &[ir::Arg], nl: u16, d: u16) {
    f.call = true;
    f.targets.push((Root::Reg(d), true));
    for (k, a) in args.iter().enumerate() {
        if let ir::Arg::Ref(p) = a
            && let Some(root) = place_root(p, nl)
        {
            f.by_ref.push((k, root));
        }
    }
}

fn set(f: &mut FrameMarks, globals: &mut Globals, root: Root, m: HitSet, replace: bool) {
    match root {
        Root::Reg(r) => {
            if let Some(slot) = f.regs.get_mut(usize::from(r)) {
                *slot = if replace { m } else { *slot | m };
            }
        }
        Root::Global(i) => {
            let slot = globals.slot(&f.instance, i);
            *slot = if replace { m } else { *slot | m };
        }
        Root::Untracked => flag(m),
    }
}
