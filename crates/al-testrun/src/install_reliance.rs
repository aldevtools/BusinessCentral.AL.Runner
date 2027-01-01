//! Which writes of one install routine depend on other code that runs before it in the install session (review of PR
//! 9620, round 2, finding H1). Entry: `relying_writes`.
//!
//! The other code is what `Sources` describes: the tables it changes (`written`) and the SingleInstance codeunits it
//! reaches (`singles`). A value is tainted when it comes from a call whose static closure reads a table of `written` or
//! reaches a codeunit of `singles`, from a record variable of a table in `written`, or from a variable or object state
//! that a tainted value or tainted control flow set. A write of the routine relies on the other code when:
//! 1. a condition on its path is tainted: an `if`, `case` or loop that holds it, or a stop before it that tainted control
//!    flow or a tainted value decides (an `exit`, a break, anything that can raise an error);
//! 2. its record or one of its arguments is tainted;
//! 3. it sits in a called routine whose closure reaches the other code, or that runs under 1 or 2: every table that
//!    routine writes counts.
//!
//! A routine with a call edge the walk does not see (what a page, report or xmlport variable drives), or that names the
//! variable of another object's instance, counts whole: every table it writes. The tables are those
//! `write_reach::tables_written` counts for the routine.

use crate::install::{Closure, closure};
use al_builtins::value::RtType;
use al_ir::{Arg, BinOp, Expr, Place, SetElem, Stmt, UnOp};
use al_sema::lower::Lowered;
use std::collections::{BTreeMap, BTreeSet, HashMap};

/// The other code that runs before the install routine: what it changes and reaches.
pub(crate) struct Sources<'a> {
    pub(crate) written: &'a BTreeSet<u32>,
    pub(crate) singles: &'a BTreeSet<usize>,
}

/// The tables of `c.written` whose writes rely on `sources` (module header). `sole_writer(t)`: no other install routine
/// or subscriber of the session writes table `t`, so a plain `Insert` of the routine's only write to `t` cannot meet a
/// row and raise an error that depends on a tainted key.
pub(crate) fn relying_writes(
    lowered: &Lowered,
    sources: &Sources,
    c: &Closure,
    sole_writer: impl Fn(u32) -> bool,
) -> BTreeSet<u32> {
    let (o, r) = c.root;
    let obj = &lowered.program.objects[o];
    let rt = &obj.routines[r];
    let mut w = Walk {
        lowered,
        sources,
        object: o,
        locals: &rt.locals,
        globals: &obj.globals,
        sole_writer: &sole_writer,
        closures: HashMap::new(),
        census: None,
        seen: Census::default(),
        vars: BTreeSet::new(),
        objects: BTreeSet::new(),
        ctl: false,
        after: false,
        loops: 0,
        whole: false,
        out: BTreeSet::new(),
    };
    // The census of the routine's own writes and calls, for the `Insert` of a sole writer.
    w.pass(&rt.body);
    w.census = Some(std::mem::take(&mut w.seen));
    // The census pass took every plain `Insert` as one that can raise: its taint is a superset, start again.
    (w.vars, w.objects, w.out) = Default::default();
    loop {
        let before = (w.vars.len(), w.objects.len());
        w.pass(&rt.body);
        if (w.vars.len(), w.objects.len()) == before {
            break;
        }
    }
    let mut edges = Vec::new();
    lowered.calls_into(o, r, &mut edges);
    let targets = &w.census.as_ref().expect("the census ran").targets;
    if w.whole || edges.iter().any(|e| !targets.contains(e)) {
        return c.written.clone();
    }
    w.out.intersection(&c.written).copied().collect()
}

/// What the routine's own body writes and calls.
#[derive(Default)]
struct Census {
    /// Per table, the writes of the body (`write_reach::is_record_write`).
    writes: BTreeMap<u32, usize>,
    /// The routines the body calls.
    targets: BTreeSet<(usize, usize)>,
    /// The tables those routines write.
    callee_writes: BTreeSet<u32>,
}

/// A variable of the routine: a local (`false`) or a global of its object (`true`), by slot.
type Var = (bool, usize);

struct Walk<'a, F: Fn(u32) -> bool> {
    lowered: &'a Lowered,
    sources: &'a Sources<'a>,
    object: usize,
    locals: &'a [al_ir::Slot],
    globals: &'a [al_ir::Slot],
    sole_writer: &'a F,
    closures: HashMap<(usize, usize), Closure>,
    census: Option<Census>,
    seen: Census,
    /// Tainted variables.
    vars: BTreeSet<Var>,
    /// Objects whose state is tainted: a SingleInstance codeunit, or the routine's own object (its globals).
    objects: BTreeSet<usize>,
    /// The control flow of the statement walked now is tainted.
    ctl: bool,
    /// A stop that tainted control flow or a tainted value decides came before: everything after it is tainted.
    after: bool,
    loops: usize,
    whole: bool,
    out: BTreeSet<u32>,
}

impl<F: Fn(u32) -> bool> Walk<'_, F> {
    fn pass(&mut self, body: &[Stmt]) {
        if self.sources.singles.contains(&self.object) {
            self.objects.insert(self.object);
        }
        (self.ctl, self.after, self.loops) = (false, false, 0);
        self.stmts(body);
    }

    fn tainted_ctl(&self) -> bool {
        self.ctl || self.after
    }

    fn closure_of(&mut self, at: (usize, usize)) -> &Closure {
        let lowered = self.lowered;
        self.closures.entry(at).or_insert_with(|| closure(lowered, at.0, at.1))
    }

    /// The variable place `p` reads or writes; `None` (and the routine counts whole) for another object's variable.
    fn var(&mut self, p: &Place) -> Option<Var> {
        match p {
            Place::Local(i) => Some((false, *i)),
            Place::Global(i) => Some((true, *i)),
            Place::Index(inner, _) | Place::Field(inner, _) => self.var(inner),
            Place::BaseGlobal(_) | Place::ExtGlobal(..) | Place::RecGlobal(..) => {
                self.whole = true;
                None
            }
        }
    }

    fn slot_ty(&self, (global, i): Var) -> Option<&RtType> {
        let slots = if global { self.globals } else { self.locals };
        slots.get(i).map(|s| &s.ty)
    }

    /// Whether the value of variable `v` is tainted.
    fn var_tainted(&self, v: Var) -> bool {
        self.vars.contains(&v)
            || (v.0 && self.objects.contains(&self.object))
            || matches!(self.slot_ty(v), Some(RtType::Record(t, false)) if self.sources.written.contains(t))
    }

    fn taint(&mut self, p: &Place) {
        if let Some(v) = self.var(p) {
            self.vars.insert(v);
            if v.0 {
                self.objects.insert(self.object);
            }
        }
    }

    /// Walks place `p`: whether what it holds is tainted, and whether it can raise an error (an array index).
    fn place(&mut self, p: &Place) -> (bool, bool) {
        match p {
            Place::Index(inner, idx) => {
                let (mut t, _) = self.place(inner);
                for e in idx {
                    t |= self.expr(e).0;
                }
                (t, true)
            }
            Place::Field(inner, _) => self.place(inner),
            _ => (self.var(p).is_some_and(|v| self.var_tainted(v)), false),
        }
    }

    fn arg(&mut self, a: &Arg) -> (bool, bool) {
        match a {
            Arg::Value(e) => self.expr(e),
            Arg::Ref(p) => self.place(p),
        }
    }

    fn arg_place(a: &Arg) -> Option<&Place> {
        match a {
            Arg::Ref(p) | Arg::Value(Expr::Load(p)) => Some(p),
            Arg::Value(_) => None,
        }
    }

    /// A routine that calls nothing and only assigns and returns values that cannot raise an error.
    fn is_getter(&self, (o, r): (usize, usize)) -> bool {
        let mut edges = Vec::new();
        self.lowered.calls_into(o, r, &mut edges);
        edges.is_empty()
            && self.lowered.program.objects[o].routines[r]
                .body
                .iter()
                .all(|s| match s {
                    Stmt::Exit(Some(e)) => cannot_raise(e),
                    Stmt::Assign(Place::Local(_) | Place::Global(_), e) => cannot_raise(e),
                    Stmt::Exit(None) | Stmt::Pos(_) => true,
                    _ => false,
                })
    }

    /// A call of routine `at` with tainted inputs `inputs` and the places it gets: whether its result is tainted, and
    /// whether it can stop on a tainted condition.
    fn call(&mut self, at: (usize, usize), inputs: bool, places: &[&Place]) -> (bool, bool) {
        self.seen.targets.insert(at);
        let written = crate::write_reach::tables_written(self.lowered, at.0, at.1);
        self.seen.callee_writes.extend(written.iter().copied());
        let (reaches, state) = {
            let (sources, objects) = (self.sources, &self.objects);
            let objects = objects.clone();
            let c = self.closure_of(at);
            (
                c.touches(sources.written, sources.singles),
                c.objects.intersection(&objects).next().is_some(),
            )
        };
        let tainted = reaches || state || inputs || self.tainted_ctl();
        if !tainted {
            return (false, false);
        }
        self.out.extend(written);
        for p in places {
            self.taint(p);
        }
        // What it sets in a SingleInstance codeunit or in the routine's own globals carries to later calls.
        let kept: Vec<usize> = {
            let own = self.object;
            let heads = self.lowered.program.objects.heads();
            (self.closure_of(at).objects.iter().copied())
                .filter(|&x| x == own || crate::install::is_single_instance(&heads[x]))
                .collect()
        };
        self.objects.extend(kept);
        (true, !self.is_getter(at))
    }

    /// Walks `e`: whether its value is tainted, and whether it can stop the routine on a tainted condition. Records
    /// the writes that rely on the other code.
    fn expr(&mut self, e: &Expr) -> (bool, bool) {
        let ctl = self.tainted_ctl();
        // A node that can raise an error: a stop on a tainted condition when control flow or an input is tainted.
        let raising = |(t, s): (bool, bool)| (t, s || t || ctl);
        if cannot_raise(e) && !matches!(e, Expr::Load(_)) {
            // A constant, or `not` and comparisons over constants and variables: tainted when a variable is.
            return (self.reads_tainted(e), false);
        }
        match e {
            Expr::Const(_) | Expr::BaseInstance | Expr::ThisInstance => (false, false),
            Expr::Refused(_) | Expr::Fail { .. } => (false, ctl),
            // The call always raises; its arguments run first.
            Expr::ControlAddInCall { args, .. } => (false, args.iter().fold(ctl, |stops, a| self.expr(a).1 || stops)),
            Expr::Load(p) => self.place(p),
            Expr::VarSectionValue(a) | Expr::CompoundFieldValue(a) | Expr::Unary(UnOp::Not, a) => self.expr(a),
            Expr::TddFit { inner: a, .. }
            | Expr::FitOrRefuse { inner: a, .. }
            | Expr::Unary(_, a)
            | Expr::Convert(_, a)
            | Expr::DotNetCoerce(_, a)
            | Expr::DotNetOperand(a, _)
            | Expr::FieldOf(a, _)
            | Expr::InterfaceTest { value: a, .. }
            | Expr::EnumImpl { value: a, .. }
            | Expr::Control { page: a, .. }
            | Expr::QueryColumn { query: a, .. } => raising(self.expr(a)),
            Expr::Binary(op, a, b) => {
                let (ta, sa) = self.expr(a);
                let (tb, sb) = self.expr(b);
                let both = (ta || tb, sa || sb);
                if is_arithmetic(*op) { raising(both) } else { both }
            }
            Expr::CharAt(a, b) => {
                let (ta, sa) = self.expr(a);
                let (tb, sb) = self.expr(b);
                raising((ta || tb, sa || sb))
            }
            Expr::IndexOf(a, _, idx) => {
                let (mut t, mut s) = self.expr(a);
                for i in idx {
                    let (ti, si) = self.expr(i);
                    (t, s) = (t || ti, s || si);
                }
                raising((t, s))
            }
            Expr::In(a, set) => {
                let (mut t, mut s) = self.expr(a);
                for x in set {
                    for e in set_exprs(x) {
                        let (te, se) = self.expr(e);
                        (t, s) = (t || te, s || se);
                    }
                }
                (t, s)
            }
            Expr::Ternary(a, b, c) => {
                let (ta, sa) = self.expr(a);
                let (tb, sb) = self.expr(b);
                let (tc, sc) = self.expr(c);
                (ta || tb || tc, sa || sb || sc)
            }
            Expr::TddStub { args, .. } => {
                let (mut t, mut s) = (false, false);
                for a in args {
                    let (ta, sa) = self.expr(a);
                    (t, s) = (t || ta, s || sa);
                }
                raising((t, s))
            }
            Expr::DotNet { receiver, args, .. } => {
                let (mut t, mut s) = receiver.as_ref().map_or((false, false), |r| self.expr(r));
                for a in args {
                    let (ta, sa) = self.arg(a);
                    (t, s) = (t || ta, s || sa);
                }
                if t || ctl {
                    if let Some(Expr::Load(p)) = receiver.as_deref() {
                        self.taint(p);
                    }
                    args.iter().filter_map(Self::arg_place).for_each(|p| self.taint(p));
                }
                raising((t, s))
            }
            Expr::Call {
                object,
                routine,
                instance,
                args,
                ..
            } => {
                let (mut t, mut s) = instance.as_ref().map_or((false, false), |i| self.expr(i));
                for a in args {
                    let (ta, sa) = self.arg(a);
                    (t, s) = (t || ta, s || sa);
                }
                let mut places: Vec<&Place> = args.iter().filter_map(Self::arg_place).collect();
                if let Some(Expr::Load(p)) = instance.as_deref() {
                    places.push(p);
                }
                let (tc, sc) = self.call((*object, *routine), t, &places);
                (tc, s || sc)
            }
            Expr::InterfaceCall {
                receiver,
                targets,
                args,
            } => {
                let (mut t, mut s) = self.expr(receiver);
                for a in args {
                    let (ta, sa) = self.arg(a);
                    (t, s) = (t || ta, s || sa);
                }
                let mut places: Vec<&Place> = args.iter().filter_map(Self::arg_place).collect();
                if let Expr::Load(p) = &**receiver {
                    places.push(p);
                }
                let (mut out_t, mut out_s) = (false, s);
                for at in al_ir::walk::interface_routines(targets) {
                    let (tc, sc) = self.call(at, t, &places);
                    (out_t, out_s) = (out_t || tc, out_s || sc);
                }
                // An interface call can find no implementer and raise.
                (out_t, out_s || t || ctl)
            }
            Expr::Builtin {
                id,
                receiver,
                args,
                ret_used,
            } => self.builtin(*id, receiver.as_deref(), args, *ret_used),
        }
    }

    fn builtin(
        &mut self,
        id: al_builtins::builtin_id::BuiltinId,
        receiver: Option<&Arg>,
        args: &[Arg],
        ret_used: bool,
    ) -> (bool, bool) {
        let ctl = self.tainted_ctl();
        let (mut t, mut s) = receiver.map_or((false, false), |r| self.arg(r));
        for a in args {
            let (ta, sa) = self.arg(a);
            (t, s) = (t || ta, s || sa);
        }
        let method = id.method();
        let table = (id.name().starts_with("Record.") && crate::write_reach::is_record_write(method, false))
            .then(|| receiver.and_then(Self::arg_place))
            .flatten()
            .and_then(|p| crate::write_reach::record_table(self.locals, self.globals, p));
        if let Some(table) = table {
            *self.seen.writes.entry(table).or_default() += 1;
            if t || ctl {
                self.out.insert(table);
            }
        }
        if t || ctl {
            receiver
                .and_then(Self::arg_place)
                .into_iter()
                .for_each(|p| self.taint(p));
            args.iter().filter_map(Self::arg_place).for_each(|p| self.taint(p));
        }
        let cannot_meet_a_row =
            method == "Insert" && args.is_empty() && !ret_used && table.is_some_and(|table| self.sole_insert(table));
        (t, s || ((t || ctl) && !cannot_meet_a_row))
    }

    /// A plain `Insert` into `table` that is the only write to it in the session's install code before the tests: it
    /// meets no row, so whether it raises does not depend on its key.
    fn sole_insert(&self, table: u32) -> bool {
        let Some(c) = &self.census else {
            return false;
        };
        self.loops == 0
            && (self.sole_writer)(table)
            && !self.sources.written.contains(&table)
            && c.writes.get(&table) == Some(&1)
            && !c.callee_writes.contains(&table)
    }

    /// Walks `body` with control flow tainted when `cond` is; restores the control flow after it.
    fn under(&mut self, cond: bool, body: &[Stmt]) {
        let saved = self.ctl;
        self.ctl |= cond;
        self.stmts(body);
        self.ctl = saved;
    }

    /// Walks a loop: when a stop inside it taints what comes after, the iterations after the first run tainted too.
    fn looped(&mut self, walk: impl Fn(&mut Self)) {
        let before = self.after;
        self.loops += 1;
        walk(self);
        if !before && self.after {
            walk(self);
        }
        self.loops -= 1;
    }

    /// The end of a statement that can stop on a tainted condition: everything after it is tainted.
    fn stops(&mut self, s: bool) {
        self.after |= s;
    }

    fn stmts(&mut self, body: &[Stmt]) {
        for s in body {
            self.stmt(s);
        }
    }

    fn stmt(&mut self, s: &Stmt) {
        match s {
            Stmt::Assign(p, e) => {
                let (_, sp) = self.place(p);
                let (t, se) = self.expr(e);
                let ctl = self.tainted_ctl();
                if t || ctl {
                    self.taint(p);
                }
                self.stops(se || (sp && ctl));
            }
            Stmt::Expr(e) => {
                let (_, s) = self.expr(e);
                self.stops(s);
            }
            Stmt::If(c, a, b) => {
                let (t, s) = self.expr(c);
                self.stops(s);
                self.under(t, a);
                self.under(t, b);
            }
            Stmt::While(c, b) | Stmt::Repeat(b, c) => self.looped(|w| {
                let (t, s) = w.expr(c);
                w.stops(s);
                w.under(t, b);
            }),
            Stmt::For {
                var, from, to, body, ..
            } => self.looped(|w| {
                let (tf, sf) = w.expr(from);
                let (tt, st) = w.expr(to);
                let t = tf || tt;
                if t || w.tainted_ctl() {
                    w.taint(var);
                }
                w.stops(sf || st);
                w.under(t, body);
            }),
            Stmt::Foreach { var, collection, body } => self.looped(|w| {
                let (t, s) = w.expr(collection);
                if t || w.tainted_ctl() {
                    w.taint(var);
                }
                w.stops(s);
                w.under(t, body);
            }),
            Stmt::Case {
                scrutinee,
                branches,
                otherwise,
            } => {
                let (mut t, mut s) = self.expr(scrutinee);
                for e in branches
                    .iter()
                    .flat_map(|(labels, _)| labels.iter().flat_map(set_exprs))
                {
                    let (te, se) = self.expr(e);
                    (t, s) = (t || te, s || se);
                }
                self.stops(s);
                for (_, b) in branches {
                    self.under(t, b);
                }
                self.under(t, otherwise);
            }
            Stmt::Exit(e) => {
                let s = e.as_ref().is_some_and(|e| self.expr(e).1);
                let ctl = self.tainted_ctl();
                self.stops(s || ctl);
            }
            Stmt::Break | Stmt::Continue => {
                let ctl = self.tainted_ctl();
                self.stops(ctl);
            }
            Stmt::AssertError(b) => self.stmts(b),
            Stmt::Pos(_) | Stmt::Assume(_) | Stmt::TddMark(_) => {}
        }
    }
}

impl<F: Fn(u32) -> bool> Walk<'_, F> {
    /// Whether an expression of [`cannot_raise`] reads a tainted variable.
    fn reads_tainted(&mut self, e: &Expr) -> bool {
        match e {
            Expr::Load(p) => self.place(p).0,
            Expr::Unary(_, a) | Expr::Convert(_, a) => self.reads_tainted(a),
            Expr::Binary(_, a, b) => self.reads_tainted(a) | self.reads_tainted(b),
            _ => false,
        }
    }
}

fn set_exprs(x: &SetElem) -> Vec<&Expr> {
    match x {
        SetElem::One(e) => vec![e],
        SetElem::Range(a, b) => a.iter().chain(b).collect(),
    }
}

fn is_arithmetic(op: BinOp) -> bool {
    matches!(
        op,
        BinOp::Add | BinOp::Sub | BinOp::Mul | BinOp::Div | BinOp::IntDiv | BinOp::Mod
    )
}

/// An expression that cannot raise an error: constants, variables, `not`, and comparisons and logic over those.
fn cannot_raise(e: &Expr) -> bool {
    match e {
        Expr::Const(_) | Expr::Load(Place::Local(_) | Place::Global(_)) => true,
        Expr::Unary(UnOp::Not, a) => cannot_raise(a),
        // A text constant that fits the text or code type it converts to.
        Expr::Convert(RtType::Text(max) | RtType::Code(max), a) => match &**a {
            Expr::Const(al_ir::Const::Text(t)) => max.is_none_or(|m| t.chars().count() <= m as usize),
            _ => false,
        },
        Expr::Binary(op, a, b) => !is_arithmetic(*op) && cannot_raise(a) && cannot_raise(b),
        _ => false,
    }
}
