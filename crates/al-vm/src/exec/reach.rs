//! The counting diagnostic of ADR-086 step 2 (off by default; al-testrun turns it on with [`enable`] under `AL_C3_REACH`): per test, whether a value that a marked
//! use gave (`al_builtins::assumptions::take_marked_uses`: a marked row read, the login's WorkDate, a SingleInstance
//! global or a Global Triggers setup take) reaches an assert, or is only read. It changes no value, mark, flag or result:
//! it only keeps one bit per register beside the frame and prints one line per test (al-testrun `reach_line`).
//!
//! The bit flows as an over-approximation. An instruction's target gets the union of its operand registers, and of the
//! marked uses that happened while it ran. A user call hands the bit of each argument to the parameter at its position,
//! gives back the bit of the returned value, and writes each `var` argument's place with the bit its parameter held at
//! the return. A builtin gives the union of its receiver and arguments to its result, its receiver's place and every
//! `var` argument's place. Frames that start inside a call or builtin (triggers, subscribers) other than the called
//! routine start with every parameter set to the union of the call's operands. A place's bit is its root's: a record
//! field is its record variable's, a global is per object and slot (every instance shares it).
//!
//! The assert rule: a marked value reaches an assert when it decides a conditional jump (an `if`, `case`, `while`, `until`
//! or a short-circuit `and`/`or`: the `if not Equal(..) then Error(..)` of every Assert codeunit is one), when it is an
//! operand of `TestField` or `FieldError`, or when it is an operand of an instruction that raises an error (`Error`, a
//! failing builtin, a call whose callee raised).
//!
//! Where it reaches, per frame ([`Site`]): in an Assert codeunit (`Assert` or `Library Assert`, and what it calls); in
//! setup or library code (a routine named `Initialize`, a codeunit whose name starts with `Library`, and what they
//! call); else in the test or the code under test. A raise counts where the error began (an `Error` or a failing
//! builtin), or as an operand of a user call whose callee raised.

use super::{Chunk, Op};
use al_ir as ir;
use std::cell::RefCell;
use std::collections::HashSet;
use std::sync::atomic::{AtomicBool, Ordering};

static ON: AtomicBool = AtomicBool::new(false);

/// Turns the diagnostic on for the process.
pub fn enable() {
    ON.store(true, Ordering::Relaxed);
}

/// Whether the diagnostic counts.
#[inline]
pub(crate) fn on() -> bool {
    ON.load(Ordering::Relaxed)
}

/// Where an instruction writes.
#[derive(Clone, Copy)]
enum Root {
    Reg(u16),
    Global(usize),
}

/// Where a routine runs, from its own object and name and the routine that started it (see the module comment).
#[derive(Clone, Copy, PartialEq)]
enum Site {
    Assert,
    Setup,
    Test,
}

impl Site {
    fn of(caller: Option<Site>, object: &str, routine: &str) -> Site {
        let starts = |s: &str, p: &str| s.get(..p.len()).is_some_and(|h| h.eq_ignore_ascii_case(p));
        if caller == Some(Site::Assert)
            || object.eq_ignore_ascii_case("Assert")
            || object.eq_ignore_ascii_case("Library Assert")
        {
            Site::Assert
        } else if caller == Some(Site::Setup) || routine.eq_ignore_ascii_case("Initialize") || starts(object, "Library")
        {
            Site::Setup
        } else {
            Site::Test
        }
    }
}

/// The bits of one running routine.
struct FrameBits {
    site: Site,
    regs: Vec<bool>,
    object: usize,
    params: usize,
    ret_local: Option<usize>,
    /// The bit of the value of the last `exit(value)`.
    ret: Option<bool>,
    /// What the instruction that ran last writes: its targets (`true` = replaces, `false` = joins), the union of its
    /// operands, and for a user call the `var` places by argument index.
    targets: Vec<(Root, bool)>,
    by_ref: Vec<(usize, Root)>,
    operands: bool,
    call: bool,
    builtin_check: bool,
    /// Marked uses that happened while the instruction ran, before a routine it started began.
    early_uses: u32,
}

/// Per test: what the marked values did (see the module comment).
#[derive(Default, Clone, Copy)]
pub struct TestReach {
    /// Marked uses inside a routine, and outside every routine (runner code between routines).
    pub uses: u32,
    pub outside: u32,
    /// A marked value decided a conditional jump in an Assert codeunit, in the test or the code under test, in setup or
    /// library code ([`Site`]).
    pub branch_assert: u32,
    pub branch_test: u32,
    pub branch_setup: u32,
    /// A marked value was an operand of `TestField`/`FieldError`, of the instruction where an error began, or of a user
    /// call whose callee raised.
    pub check: u32,
    pub raise_origin: u32,
    pub raise_call: u32,
}

#[derive(Default)]
struct Reach {
    frames: Vec<FrameBits>,
    globals: HashSet<(usize, usize)>,
    /// The argument bits of the user call about to start its routine.
    call_in: Option<Vec<bool>>,
    /// What the routine that returned last gave back: its value's bit and its parameters' bits.
    returned: Option<(bool, Vec<bool>)>,
    test: TestReach,
}

thread_local! {
    static STATE: RefCell<Reach> = RefCell::new(Reach::default());
}

/// Routine `r` of object `object` of `program` starts on `chunk`.
pub(crate) fn enter(chunk: &Chunk, program: &ir::Program, object: usize, r: &ir::Routine) {
    let names = (program.objects[object].name.as_str(), r.name.as_str());
    STATE.with(|s| s.borrow_mut().enter(chunk, object, names, r.params, r.ret_local));
}

/// The routine that [`enter`] started ended; `raised`: with an error.
pub(crate) fn leave(raised: bool) {
    STATE.with(|s| s.borrow_mut().leave(raised));
}

/// An `asserterror` body caught an error in the running routine.
#[inline]
pub(crate) fn caught() {
    if !on() {
        return;
    }
    STATE.with(|s| s.borrow_mut().raised());
}

/// Instruction `op` of `chunk` is about to run.
#[inline]
pub(crate) fn step(chunk: &Chunk, op: &Op) {
    if !on() {
        return;
    }
    STATE.with(|s| s.borrow_mut().step(chunk, op));
}

/// What the marked values did since the last call (see [`TestReach`]); resets it.
pub fn take_test() -> TestReach {
    STATE.with(|s| {
        let mut s = s.borrow_mut();
        s.finish();
        std::mem::take(&mut s.test)
    })
}

fn place_root(p: &ir::Place, nlocals: u16) -> Option<Root> {
    match p {
        ir::Place::Local(i) => u16::try_from(*i).ok().filter(|&r| r < nlocals).map(Root::Reg),
        ir::Place::Global(i) => Some(Root::Global(*i)),
        ir::Place::Field(inner, _) | ir::Place::Index(inner, _) | ir::Place::RecGlobal(inner, ..) => {
            place_root(inner, nlocals)
        }
        ir::Place::BaseGlobal(_) | ir::Place::ExtGlobal(..) => None,
    }
}

impl Reach {
    fn enter(&mut self, chunk: &Chunk, object: usize, names: (&str, &str), params: usize, ret_local: Option<usize>) {
        // The instruction that starts the routine has not ended: its uses so far wait for its end.
        let uses = al_builtins::assumptions::take_marked_uses();
        match self.frames.last_mut() {
            Some(f) => f.early_uses += uses,
            None => self.test.outside += uses,
        }
        // A frame that starts inside a call or builtin other than its called routine: every parameter carries its operands.
        let ambient = self.frames.last().is_some_and(|f| f.operands);
        let mut regs = vec![false; usize::from(chunk.nlocals) + usize::from(chunk.temps)];
        match self.call_in.take() {
            Some(args) => (regs.iter_mut().zip(args).take(params)).for_each(|(r, a)| *r = a),
            None => regs.iter_mut().take(params).for_each(|r| *r = ambient),
        }
        let site = Site::of(self.frames.last().map(|f| f.site), names.0, names.1);
        self.frames.push(FrameBits {
            site,
            regs,
            object,
            params,
            ret_local,
            ret: None,
            targets: Vec::new(),
            by_ref: Vec::new(),
            operands: false,
            call: false,
            builtin_check: false,
            early_uses: 0,
        });
    }

    fn leave(&mut self, raised: bool) {
        if raised {
            self.raised();
        }
        self.finish();
        if let Some(f) = self.frames.pop() {
            let ret = f
                .ret
                .unwrap_or_else(|| f.ret_local.is_some_and(|l| f.regs.get(l).copied().unwrap_or(false)));
            self.returned = Some((ret, f.regs[..f.params.min(f.regs.len())].to_vec()));
        }
        self.call_in = None;
    }

    /// The instruction that ran last raised an error: its operands reach an assert when marked.
    fn raised(&mut self) {
        if let Some(f) = self.frames.last()
            && f.operands
        {
            *(if f.call {
                &mut self.test.raise_call
            } else {
                &mut self.test.raise_origin
            }) += 1;
        }
    }

    /// Applies what the instruction that ran last writes.
    fn finish(&mut self) {
        let mut uses = al_builtins::assumptions::take_marked_uses();
        let Some(f) = self.frames.last_mut() else {
            self.test.outside += uses;
            return;
        };
        uses += std::mem::take(&mut f.early_uses);
        self.test.uses += uses;
        let mut v = f.operands || uses > 0;
        let returned = if f.call { self.returned.take() } else { None };
        if f.call {
            // A user call's result is its callee's returned value, not its arguments.
            v = uses > 0 || returned.as_ref().is_some_and(|r| r.0);
        }
        let (targets, by_ref) = (std::mem::take(&mut f.targets), std::mem::take(&mut f.by_ref));
        for &(root, replace) in &targets {
            set(f, &mut self.globals, root, v, replace);
        }
        if let Some((_, params)) = &returned {
            for &(k, root) in &by_ref {
                let b = params.get(k).copied().unwrap_or(false) || uses > 0;
                set(f, &mut self.globals, root, b, false);
            }
        }
        if f.builtin_check && f.operands {
            self.test.check += 1;
        }
        (f.operands, f.call, f.builtin_check) = (false, false, false);
    }

    fn step(&mut self, chunk: &Chunk, op: &Op) {
        self.finish();
        let Some(f) = self.frames.last_mut() else {
            return;
        };
        let nl = chunk.nlocals;
        let t = |f: &FrameBits, r: u16| f.regs.get(usize::from(r)).copied().unwrap_or(false);
        let g = |f: &FrameBits, globals: &HashSet<(usize, usize)>, root: Option<Root>| match root {
            Some(Root::Reg(r)) => t(f, r),
            Some(Root::Global(i)) => globals.contains(&(f.object, i)),
            None => false,
        };
        let mut u = false;
        let mut branch = false;
        match *op {
            Op::Move { d, a }
            | Op::AddIntK { d, a, .. }
            | Op::NotBool { d, a }
            | Op::Un { d, a, .. }
            | Op::Convert { d, a, .. }
            | Op::ConvertFieldValue { d, a, .. }
            | Op::DotNetCoerce { d, a, .. }
            | Op::DotNetOperand { d, a, .. }
            | Op::Aux { d, a, .. } => {
                u = t(f, a);
                f.targets.push((Root::Reg(d), true));
            }
            Op::StoreLocal { i, a, .. } => {
                u = t(f, a);
                f.targets.push((Root::Reg(i), true));
            }
            Op::Bin { d, a, b, .. }
            | Op::BinI { d, a, b, .. }
            | Op::AddInt { d, a, b }
            | Op::SubInt { d, a, b }
            | Op::MulInt { d, a, b }
            | Op::DivInt { d, a, b }
            | Op::ModInt { d, a, b }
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
                u = t(f, a) || t(f, b);
                f.targets.push((Root::Reg(d), true));
            }
            Op::Const { d, .. }
            | Op::ConstBesideLiteral { d, .. }
            | Op::ConstI { d, .. }
            | Op::ThisInstance { d }
            | Op::BaseInstance { d }
            | Op::Clear { a: d }
            | Op::TryArgs { d, .. }
            | Op::DotNet { d, .. } => f.targets.push((Root::Reg(d), true)),
            Op::LoadGlobal { d, i } | Op::LoadGlobalUnread { d, i } => {
                u = g(f, &self.globals, Some(Root::Global(i as usize)));
                f.targets.push((Root::Reg(d), true));
            }
            Op::ReadPlace { d, p, .. } => {
                u = g(f, &self.globals, place_root(&chunk.places[p as usize], nl));
                f.targets.push((Root::Reg(d), true));
            }
            Op::StorePlace { p, a, .. } | Op::StoreVarSectionValue { p, a } => {
                let place = &chunk.places[p as usize];
                u = t(f, a);
                if let Some(root) = place_root(place, nl) {
                    let whole = matches!(place, ir::Place::Local(_) | ir::Place::Global(_));
                    f.targets.push((root, whole));
                }
            }
            Op::AppendText { s, old, a } => {
                u = t(f, old) || t(f, a);
                if let Some(root) = place_root(&chunk.appends[s as usize].place, nl) {
                    f.targets.push((root, false));
                }
            }
            Op::Special { s, d } => {
                let site = &chunk.specials[s as usize];
                let root = site.place.as_ref().and_then(|p| place_root(p, nl));
                u = g(f, &self.globals, root) || site.arg.is_some_and(|r| t(f, r));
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
                u = t(f, a) || t(f, b);
                branch = true;
            }
            Op::JumpIfNotBool { a, .. } | Op::JumpIfNot { a, .. } => {
                u = t(f, a);
                branch = true;
            }
            Op::Call { s, d } => {
                let site = &chunk.calls[s as usize];
                let args: Vec<bool> = site.arg_regs.iter().map(|&r| t(f, r)).collect();
                u = args.contains(&true);
                (self.call_in, self.returned) = (Some(args), None);
                user_call(f, &site.args, nl, d);
            }
            Op::IfaceCall { s, d } => {
                let site = &chunk.ifaces[s as usize];
                let args: Vec<bool> = site.arg_regs.iter().map(|&r| t(f, r)).collect();
                u = args.contains(&true) || t(f, site.recv);
                (self.call_in, self.returned) = (Some(args), None);
                user_call(f, &site.args, nl, d);
            }
            Op::Builtin { s, d } => {
                let site = &chunk.builtins[s as usize];
                u = site.receiver.is_some_and(|r| t(f, r)) || site.arg_regs.iter().any(|&r| t(f, r));
                f.targets.push((Root::Reg(d), true));
                let refs = site.receiver_arg.iter().chain(&site.args);
                for root in refs.filter_map(|a| match a {
                    ir::Arg::Ref(p) => place_root(p, nl),
                    ir::Arg::Value(_) => None,
                }) {
                    f.targets.push((root, false));
                }
                f.builtin_check = matches!(site.id.method(), "TestField" | "FieldError");
            }
            Op::RetVal { a } => f.ret = Some(t(f, a)),
            Op::Ret => f.ret = None,
            Op::SingleWrite { .. }
            | Op::StoreVariantCopy { .. }
            | Op::Jump { .. }
            | Op::CheckStop
            | Op::SavePos { .. }
            | Op::RestorePos { .. }
            | Op::Pos { .. }
            | Op::ForStart { .. }
            | Op::ForInit { .. }
            | Op::ForTest { .. }
            | Op::ForSet { .. }
            | Op::ForNext { .. }
            | Op::BlobFieldRead { .. }
            | Op::Assert { .. }
            | Op::ForeachInit { .. }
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
        f.operands = u;
        if branch && u {
            *match f.site {
                Site::Assert => &mut self.test.branch_assert,
                Site::Setup => &mut self.test.branch_setup,
                Site::Test => &mut self.test.branch_test,
            } += 1;
        }
    }
}

/// A user call into register `d`: its result and its `var` arguments' places take what the callee gives back.
fn user_call(f: &mut FrameBits, args: &[ir::Arg], nl: u16, d: u16) {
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

fn set(f: &mut FrameBits, globals: &mut HashSet<(usize, usize)>, root: Root, v: bool, replace: bool) {
    match root {
        Root::Reg(r) => {
            if let Some(slot) = f.regs.get_mut(usize::from(r)) {
                *slot = v || (!replace && *slot);
            }
        }
        Root::Global(i) => {
            if v {
                globals.insert((f.object, i));
            } else if replace {
                globals.remove(&(f.object, i));
            }
        }
    }
}
