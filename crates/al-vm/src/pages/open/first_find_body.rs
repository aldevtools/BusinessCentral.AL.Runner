//! What the code of the open's OnFindRecord can do on the first-row rule, read before it runs (al-runner issue 10481,
//! review rounds 17 to 19 of runner PR 10506; al-runner issue 11156). The first-row rule asks that OnFindRecord `=>` where
//! main asks `=><`. Once the code has run with `=>`, main's path cannot be taken up again, so the rule serves only code whose
//! every outcome a cell measures, and every other code keeps main's `=><` from the start.
//!
//! The reading follows OnFindRecord and every procedure it calls, path by path, for one ask (`=>`, or the `=><` asked after
//! a false answer). A branch on `Which = '<text>'` (or `<>`) follows that ask. Each path ends in an outcome: what it answers (the result of a find, the constant `true` or
//! `false`, or a value the reading does not know) and how it read Rec (`Reads`). A find leaves Rec on the first row of the
//! unchanged view (`Find(Which)`, `FindSet`), on the last (`FindLast`, `Find('+')`) or on the row of a `Get`. The reading also lists the fields of
//! Rec the code reads.
//! Rec's code may only read fields and call those finds and `Get` with constants; besides that only value and text builtins (`VALUE_FAMILIES`,
//! `SYSTEM_VALUES`) and procedures are called: no other record, no page, report, codeunit, dialog, session or event is
//! reached, and nothing writes Rec or the Which. An `Error` is allowed only directly after a `case`, with no `else` and every
//! branch ending in `exit`, on a global no ask's code writes (never on the Which; `Reading::guard_written`). Anything else, or anything the reading does not know, is `Unmeasured`. Entry point: `first_find_outcomes`.

use al_builtins::builtin_id::ids;
use al_ir as ir;

/// Code the reading does not serve: the first-row rule keeps main's `=><`.
pub(super) struct Unmeasured;

type Read<T> = Result<T, Unmeasured>;

/// What a value is, as far as the answer goes.
#[derive(Clone, Copy, PartialEq, Eq, PartialOrd, Ord, Debug)]
pub(super) enum Answer {
    /// A value the reading does not know: it may be true or false (round 19, HIGH 1).
    Unknown,
    /// The constant `false`, or a Boolean not written since it was declared.
    False,
    /// The result of a find on Rec (true here: see the module header).
    Found,
    /// The constant `true`.
    True,
}

/// How one path of OnFindRecord ends.
#[derive(Clone, Copy, PartialEq, Eq, PartialOrd, Ord)]
pub(super) struct Outcome {
    pub(super) answer: Answer,
    /// How Rec was read on the way: its buffer is the stored row again (round 18, HIGH 1).
    pub(super) reads: Reads,
}

/// The kinds of find a path ran on Rec, as a set.
#[derive(Clone, Copy, PartialEq, Eq, PartialOrd, Ord, Debug)]
pub(super) struct Reads(u8);

impl Reads {
    pub(super) const NONE: Reads = Reads(0);
    // The reads cells run (corpus PR 2505 OpenFirstRowAnswers.al `Answer`): Find(Which) :222, FindLast :233, FindSet :240,
    // Find('+') :242; `Get` with constants (corpus PR 2567 OpenFirstRowCombos.al mode M; 2630 OpenFirstRowSecondAsk.al:279).
    /// `Find` with the trigger's Which.
    pub(super) const WHICH: Reads = Reads(1);
    pub(super) const FIND_LAST: Reads = Reads(2);
    pub(super) const FIND_PLUS: Reads = Reads(4);
    pub(super) const FIND_SET: Reads = Reads(8);
    /// `Get` with constants: it moves Rec to the stored row of that key.
    pub(super) const GET: Reads = Reads(16);

    /// No find, or finds of one kind: what a cell runs on one path.
    pub(super) fn one_kind(self) -> bool {
        self.0.count_ones() <= 1
    }

    fn and(self, other: Reads) -> Reads {
        Reads(self.0 | other.0)
    }
}

/// One path: how Rec was read, and what each Boolean local of the running routine holds (`False`, the
/// value it is declared with, when it is not listed).
#[derive(Clone, PartialEq, Eq, PartialOrd, Ord)]
struct Path {
    reads: Reads,
    locals: Vec<(usize, Answer)>,
}

impl Path {
    fn set(&mut self, local: usize, answer: Answer) {
        self.locals.retain(|&(l, _)| l != local);
        if answer != Answer::False {
            self.locals.push((local, answer));
            self.locals.sort_unstable();
        }
    }

    fn answer_of(&self, local: usize) -> Answer {
        self.locals
            .iter()
            .find(|&&(l, _)| l == local)
            .map_or(Answer::False, |&(_, a)| a)
    }

    /// The path a callee is entered on: none of the caller's locals.
    fn entering(&self) -> Path {
        Path {
            reads: self.reads,
            locals: Vec::new(),
        }
    }
}

/// The builtin families the code may call: values and text only (no record, page, report, codeunit, dialog or session).
const VALUE_FAMILIES: [&str; 16] = [
    "Text.",
    "TextBuilder.",
    "Label.",
    "TextConst.",
    "Guid.",
    "Integer.",
    "Decimal.",
    "Date.",
    "Time.",
    "DateTime.",
    "Boolean.",
    "Code.",
    "Char.",
    "BigInteger.",
    "List.",
    "Dictionary.",
];
/// The `System` builtins the code may call, by name: values, dates, text and formats (round 19, MED 1: no `Sleep`, no
/// error, encryption, object or code coverage call).
const SYSTEM_VALUES: [&str; 46] = [
    "Abs",
    "ArrayLen",
    "CalcDate",
    "ClosingDate",
    "CreateDateTime",
    "CreateGuid",
    "CurrentDateTime",
    "DMY2Date",
    "DT2Date",
    "DT2Time",
    "DWY2Date",
    "Date2DMY",
    "Date2DWY",
    "Evaluate",
    "EvaluateBooleanVariable",
    "EvaluateBounded",
    "EvaluateDateVariable",
    "EvaluateEnumField",
    "EvaluateEnumTarget",
    "EvaluateEnumVariable",
    "EvaluateIsolationLevelVariable",
    "EvaluateLocalVariable",
    "EvaluateMemberlessVarOption",
    "EvaluateMemberlessVarOptionElement",
    "EvaluateNumber",
    "EvaluateOptionField",
    "EvaluateOtherNumber",
    "EvaluateVariableOption",
    "Format",
    "FormatAutoFormatField",
    "FormatDecimalField",
    "FormatOptionColumn",
    "FormatRecordId",
    "FormatVariant",
    "FormatXmlNode",
    "IsNull",
    "IsNullGuid",
    "NormalDate",
    "Power",
    "Round",
    "RoundDateTime",
    "Time",
    "Today",
    "Variant2Date",
    "Variant2Time",
    "WorkDate",
];

/// What a reading gives: the outcomes, path by path, the fields of Rec the code reads, the globals it writes and the globals
/// its `Error` guards rest on, each as (object, slot).
pub(super) struct Reading {
    pub(super) outcomes: Vec<Outcome>,
    pub(super) rec_fields: Vec<usize>,
    written: Vec<(usize, usize)>,
    guards: Vec<(usize, usize)>,
}

impl Reading {
    /// Adds the reading of a later ask of the same trigger: it runs on what this one left.
    pub(super) fn then(&mut self, later: Reading) {
        self.rec_fields.extend(later.rec_fields);
        self.written.extend(later.written);
        self.guards.extend(later.guards);
    }

    /// Whether an `Error` guard's `case` is on a global one of the asks writes: that value may reach the `Error`.
    pub(super) fn guard_written(&self) -> bool {
        self.guards.iter().any(|g| self.written.contains(g))
    }
}

/// The outcomes of OnFindRecord (`routine` of page `page`, whose Rec is global `rec_slot`) asked `ask`, path by path.
pub(super) fn first_find_outcomes(
    program: &ir::Program,
    page: usize,
    routine: usize,
    rec_slot: usize,
    ask: &str,
) -> Read<Reading> {
    read_outcomes(program, page, routine, rec_slot, ask, false)
}

/// `first_find_outcomes`; with `past_foreign_calls`, a statement that calls a procedure on a variable other than Rec, of
/// another object, with every argument by value is read as its arguments only: it cannot change the page's Rec or the Which, as a logging call.
pub(super) fn read_outcomes(
    program: &ir::Program,
    page: usize,
    routine: usize,
    rec_slot: usize,
    ask: &str,
    past_foreign_calls: bool,
) -> Read<Reading> {
    let mut reader = Reader {
        past_foreign_calls,
        program,
        page,
        rec_slot,
        ask,
        stack: Vec::new(),
        rec_fields: Vec::new(),
        written: Vec::new(),
        guards: Vec::new(),
    };
    let r = program.objects[page].routines.get(routine).ok_or(Unmeasured)?;
    // OnFindRecord(Which: Text): its one parameter is the Which.
    if r.params != 1 || r.by_var.first() == Some(&true) {
        return Err(Unmeasured);
    }
    let frame = Frame {
        object: page,
        routine: r,
        rec_locals: Vec::new(),
        which_locals: vec![0],
    };
    let mut outcomes = reader.routine(
        &frame,
        Path {
            reads: Reads::NONE,
            locals: Vec::new(),
        },
    )?;
    outcomes.sort_unstable();
    outcomes.dedup();
    let mut rec_fields = reader.rec_fields;
    rec_fields.sort_unstable();
    rec_fields.dedup();
    Ok(Reading {
        outcomes,
        rec_fields,
        written: reader.written,
        guards: reader.guards,
    })
}

struct Reader<'a> {
    past_foreign_calls: bool,
    program: &'a ir::Program,
    page: usize,
    rec_slot: usize,
    /// The Which the trigger is asked.
    ask: &'a str,
    /// The calls being read, to stop at recursion. Depth is no limit (round 19, HIGH 4): with no recursion the call chain
    /// ends with the program, and the paths are bounded by the Boolean locals, so every reading finishes.
    stack: Vec<(usize, usize)>,
    rec_fields: Vec<usize>,
    /// The globals written, as (object, slot).
    written: Vec<(usize, usize)>,
    /// The globals an `Error` guard's `case` is on, as (object, slot).
    guards: Vec<(usize, usize)>,
}

/// The routine being read, with the places that stand for Rec and for the Which.
struct Frame<'a> {
    object: usize,
    routine: &'a ir::Routine,
    /// Locals bound to Rec (`var` parameters it was passed to).
    rec_locals: Vec<usize>,
    /// Locals that hold the Which (parameters it was passed to).
    which_locals: Vec<usize>,
}

impl Frame<'_> {
    fn is_rec(&self, p: &ir::Place, page: usize, rec_slot: usize) -> bool {
        match p {
            ir::Place::Local(l) => self.rec_locals.contains(l),
            ir::Place::Global(g) => self.object == page && *g == rec_slot,
            _ => false,
        }
    }

    fn is_which(&self, p: &ir::Place) -> bool {
        matches!(p, ir::Place::Local(l) if self.which_locals.contains(l))
    }

    /// A Boolean local: the only kind of local whose value can be the answer, so the only kind a path follows.
    fn boolean(&self, local: usize) -> bool {
        self.routine
            .locals
            .get(local)
            .is_some_and(|s| s.ty == al_builtins::value::RtType::Boolean)
    }
}

/// The global a `case` with no `else` is on, when its every branch ends in `exit`.
fn exiting_case(st: &ir::Stmt) -> Option<usize> {
    let ir::Stmt::Case {
        scrutinee,
        branches,
        otherwise,
    } = st
    else {
        return None;
    };
    let ir::Expr::Load(ir::Place::Global(global)) = bare(scrutinee) else {
        return None;
    };
    (last_stmt(otherwise).is_none()
        && branches
            .iter()
            .all(|(_, b)| matches!(last_stmt(b), Some(ir::Stmt::Exit(_)))))
    .then_some(*global)
}

/// The last statement of `body`, a position mark aside.
fn last_stmt(body: &[ir::Stmt]) -> Option<&ir::Stmt> {
    body.iter().rev().find(|s| !matches!(s, ir::Stmt::Pos(_)))
}

/// A statement that is an `Error` call.
fn is_error(st: &ir::Stmt) -> bool {
    matches!(st, ir::Stmt::Expr(ir::Expr::Builtin { id, .. }) if id.name().starts_with("Dialog.") && id.method() == "Error")
}

/// An argument that is a constant.
fn constant(a: &ir::Arg) -> bool {
    matches!(a, ir::Arg::Value(e) if matches!(bare(e), ir::Expr::Const(_)))
}

/// `e` without the conversions the compiler inserts.
fn bare(e: &ir::Expr) -> &ir::Expr {
    match e {
        ir::Expr::Convert(_, inner) => bare(inner),
        _ => e,
    }
}

impl Reader<'_> {
    fn is_rec(&self, f: &Frame, p: &ir::Place) -> bool {
        f.is_rec(p, self.page, self.rec_slot)
    }

    /// The outcomes of the routine of `f`, entered on `path`.
    fn routine(&mut self, f: &Frame, path: Path) -> Read<Vec<Outcome>> {
        let mut done = Vec::new();
        let left = self.stmts(f, f.routine.body.stmts(), vec![path], &mut done)?;
        for p in left {
            done.push(self.end(f, &p));
        }
        Ok(done)
    }

    /// The outcome of a path that leaves the routine of `f` with no value: its named return, else the default (false) of a
    /// Boolean routine.
    fn end(&self, f: &Frame, p: &Path) -> Outcome {
        let answer = match (f.routine.ret_local, &f.routine.ret) {
            (Some(l), _) if f.boolean(l) => p.answer_of(l),
            (None, Some(al_builtins::value::RtType::Boolean)) => Answer::False,
            _ => Answer::Unknown,
        };
        Outcome { answer, reads: p.reads }
    }

    fn stmts(
        &mut self,
        f: &Frame,
        stmts: &[ir::Stmt],
        mut paths: Vec<Path>,
        done: &mut Vec<Outcome>,
    ) -> Read<Vec<Path>> {
        // The global the statement before was an exiting `case` on.
        let mut after_exiting_case = None;
        for st in stmts {
            if paths.is_empty() {
                break;
            }
            if matches!(st, ir::Stmt::Pos(_)) {
                continue;
            }
            // `case Mode of ... exit(..) ... end; Error(..)`: the guard for a value no branch lists. The path ends there.
            // Corpus PR 2505 OpenFirstRowAnswers.al:220-:248 (`Answer`).
            if let Some(global) = after_exiting_case
                && is_error(st)
            {
                self.guards.push((f.object, global));
                return Ok(Vec::new());
            }
            after_exiting_case = exiting_case(st);
            paths = self.stmt(f, st, paths, done)?;
            paths.sort_unstable();
            paths.dedup();
        }
        Ok(paths)
    }

    fn stmt(&mut self, f: &Frame, st: &ir::Stmt, paths: Vec<Path>, done: &mut Vec<Outcome>) -> Read<Vec<Path>> {
        Ok(match st {
            ir::Stmt::Pos(_) | ir::Stmt::Assume(_) | ir::Stmt::TddMark(_) => paths,
            ir::Stmt::Expr(ir::Expr::Call {
                object,
                instance: Some(instance),
                args,
                try_call: false,
                ..
            }) if self.past_foreign_calls
                && *object != self.page
                && matches!(bare(instance), ir::Expr::Load(p) if !self.is_rec(f, p))
                && args.iter().all(|a| matches!(a, ir::Arg::Value(_))) =>
            {
                let mut paths = paths;
                for a in args {
                    paths = self.operand(f, a, paths)?;
                }
                paths
            }
            ir::Stmt::Expr(e) => self.effects(f, e, paths)?,
            ir::Stmt::Assign(place, e) => {
                let values = self.values(f, e, paths)?;
                let mut out = Vec::new();
                for (answer, mut p) in values {
                    self.write(f, place, &mut p)?;
                    if let ir::Place::Local(l) = place
                        && f.boolean(*l)
                    {
                        p.set(*l, answer);
                    }
                    out.push(p);
                }
                out
            }
            ir::Stmt::Exit(None) => {
                done.extend(paths.iter().map(|p| self.end(f, p)));
                Vec::new()
            }
            ir::Stmt::Exit(Some(e)) => {
                for (answer, p) in self.values(f, e, paths)? {
                    done.push(Outcome { answer, reads: p.reads });
                }
                Vec::new()
            }
            ir::Stmt::If(cond, then, other) => match self.which_test(f, cond) {
                Some(true) => self.stmts(f, then, paths, done)?,
                Some(false) => self.stmts(f, other, paths, done)?,
                None => {
                    let paths = self.effects(f, cond, paths)?;
                    let mut out = self.stmts(f, then, paths.clone(), done)?;
                    out.extend(self.stmts(f, other, paths, done)?);
                    out
                }
            },
            ir::Stmt::Case {
                scrutinee,
                branches,
                otherwise,
            } => {
                let paths = self.effects(f, scrutinee, paths)?;
                let mut out = Vec::new();
                for (values, body) in branches {
                    let mut entered = paths.clone();
                    for v in values {
                        let ir::SetElem::One(e) = v else {
                            return Err(Unmeasured);
                        };
                        entered = self.effects(f, e, entered)?;
                    }
                    out.extend(self.stmts(f, body, entered, done)?);
                }
                out.extend(self.stmts(f, otherwise, paths, done)?);
                out
            }
            ir::Stmt::While(cond, body) => {
                let paths = self.effects(f, cond, paths)?;
                self.repeat(f, body, Some(cond), paths, done)?
            }
            ir::Stmt::Repeat(body, until) => {
                let first = self.stmts(f, body, paths, done)?;
                let first = self.effects(f, until, first)?;
                self.repeat(f, body, Some(until), first, done)?
            }
            ir::Stmt::For {
                var, from, to, body, ..
            } => {
                let paths = self.effects(f, from, paths)?;
                let mut paths = self.effects(f, to, paths)?;
                for p in &mut paths {
                    self.write(f, var, p)?;
                }
                self.repeat(f, body, None, paths, done)?
            }
            ir::Stmt::Foreach { var, collection, body } => {
                let mut paths = self.effects(f, collection, paths)?;
                for p in &mut paths {
                    self.write(f, var, p)?;
                }
                self.repeat(f, body, None, paths, done)?
            }
            _ => return Err(Unmeasured),
        })
    }

    /// The paths after a loop entered on `paths`: none, one or more turns of `body` (then `cond`), until no new path comes.
    fn repeat(
        &mut self,
        f: &Frame,
        body: &[ir::Stmt],
        cond: Option<&ir::Expr>,
        paths: Vec<Path>,
        done: &mut Vec<Outcome>,
    ) -> Read<Vec<Path>> {
        let mut all = paths;
        loop {
            let mut next = self.stmts(f, body, all.clone(), done)?;
            if let Some(c) = cond {
                next = self.effects(f, c, next)?;
            }
            next.extend(all.iter().cloned());
            next.sort_unstable();
            next.dedup();
            if next == all {
                return Ok(all);
            }
            all = next;
        }
    }

    /// The branch a test of the Which against a text takes on the ask (`Which = '=>'`, `'=>' <> Which`), or
    /// `None` for any other condition.
    fn which_test(&self, f: &Frame, cond: &ir::Expr) -> Option<bool> {
        let ir::Expr::Binary(op @ (ir::BinOp::Eq | ir::BinOp::Ne), a, b) = bare(cond) else {
            return None;
        };
        let text = match (bare(a), bare(b)) {
            (ir::Expr::Load(p), ir::Expr::Const(ir::Const::Text(t)))
            | (ir::Expr::Const(ir::Const::Text(t)), ir::Expr::Load(p))
                if f.is_which(p) =>
            {
                t
            }
            _ => return None,
        };
        let same = text == self.ask;
        Some(if *op == ir::BinOp::Eq { same } else { !same })
    }

    /// A write to `place`: never to Rec, a field of it or the Which; a local written another way no longer holds a find.
    fn write(&mut self, f: &Frame, place: &ir::Place, p: &mut Path) -> Read<()> {
        match place {
            ir::Place::Field(base, _) if self.is_rec(f, base) => Err(Unmeasured),
            ir::Place::Local(l) => {
                if f.rec_locals.contains(l) || f.is_which(place) {
                    return Err(Unmeasured);
                }
                if f.boolean(*l) {
                    p.set(*l, Answer::Unknown);
                }
                Ok(())
            }
            ir::Place::Global(_) if self.is_rec(f, place) => Err(Unmeasured),
            ir::Place::Global(g) => {
                self.written.push((f.object, *g));
                Ok(())
            }
            ir::Place::Field(..) => Ok(()),
            ir::Place::Index(base, at) => {
                for e in at {
                    match bare(e) {
                        ir::Expr::Const(_) => {}
                        ir::Expr::Load(index) => self.read(f, index)?,
                        _ => return Err(Unmeasured),
                    }
                }
                self.write(f, base, p)
            }
            _ => Err(Unmeasured),
        }
    }

    /// The paths after evaluating `e` for its effects.
    fn effects(&mut self, f: &Frame, e: &ir::Expr, paths: Vec<Path>) -> Read<Vec<Path>> {
        Ok(self.values(f, e, paths)?.into_iter().map(|(_, p)| p).collect())
    }

    /// `e` on each path: whether its value is a find's result, and the path after it.
    fn values(&mut self, f: &Frame, e: &ir::Expr, paths: Vec<Path>) -> Read<Vec<(Answer, Path)>> {
        let mut out = Vec::new();
        for p in paths {
            out.extend(self.value(f, e, p)?);
        }
        Ok(out)
    }

    fn value(&mut self, f: &Frame, e: &ir::Expr, p: Path) -> Read<Vec<(Answer, Path)>> {
        let plain = |paths: Vec<Path>| paths.into_iter().map(|p| (Answer::Unknown, p)).collect();
        Ok(match e {
            ir::Expr::Const(ir::Const::Boolean(true)) => vec![(Answer::True, p)],
            ir::Expr::Const(ir::Const::Boolean(false)) => vec![(Answer::False, p)],
            ir::Expr::Const(_) => vec![(Answer::Unknown, p)],
            ir::Expr::Load(place) => {
                self.read(f, place)?;
                let answer = match place {
                    ir::Place::Local(l) if f.boolean(*l) => p.answer_of(*l),
                    _ => Answer::Unknown,
                };
                vec![(answer, p)]
            }
            ir::Expr::Convert(_, inner) => self.value(f, inner, p)?,
            ir::Expr::Unary(_, x) | ir::Expr::FieldOf(x, _) => plain(self.effects(f, x, vec![p])?),
            ir::Expr::Binary(_, a, b) | ir::Expr::CharAt(a, b) => {
                let paths = self.effects(f, a, vec![p])?;
                plain(self.effects(f, b, paths)?)
            }
            ir::Expr::In(x, elems) => {
                let mut paths = self.effects(f, x, vec![p])?;
                for el in elems {
                    let ir::SetElem::One(v) = el else {
                        return Err(Unmeasured);
                    };
                    paths = self.effects(f, v, paths)?;
                }
                plain(paths)
            }
            ir::Expr::Ternary(c, a, b) => {
                let paths = self.effects(f, c, vec![p])?;
                let mut out = self.values(f, a, paths.clone())?;
                out.extend(self.values(f, b, paths)?);
                out
            }
            ir::Expr::Builtin { id, receiver, args, .. } => self.builtin(f, *id, receiver.as_deref(), args, p)?,
            ir::Expr::Call {
                object,
                routine,
                instance,
                args,
                try_call: false,
            } => self.call(f, *object, *routine, instance.as_deref(), args, p)?,
            _ => return Err(Unmeasured),
        })
    }

    /// A read of `place`: Rec only by a field (a whole-record use, a copy, is not read), each field of Rec read noted.
    fn read(&mut self, f: &Frame, place: &ir::Place) -> Read<()> {
        match place {
            ir::Place::Local(_) | ir::Place::Global(_) if self.is_rec(f, place) => Err(Unmeasured),
            ir::Place::Field(base, field) if self.is_rec(f, base) => {
                self.rec_fields.push(*field);
                Ok(())
            }
            ir::Place::Local(_) | ir::Place::Global(_) | ir::Place::Field(..) => Ok(()),
            ir::Place::Index(base, at) => {
                for e in at {
                    match bare(e) {
                        ir::Expr::Const(_) => {}
                        ir::Expr::Load(index) => self.read(f, index)?,
                        _ => return Err(Unmeasured),
                    }
                }
                self.read(f, base)
            }
            _ => Err(Unmeasured),
        }
    }

    /// A builtin: on Rec only the finds of `Reads`; otherwise a value builtin, with no record among its
    /// operands.
    fn builtin(
        &mut self,
        f: &Frame,
        id: al_builtins::builtin_id::BuiltinId,
        receiver: Option<&ir::Arg>,
        args: &[ir::Arg],
        p: Path,
    ) -> Read<Vec<(Answer, Path)>> {
        let on_rec = receiver.is_some_and(|r| match r {
            ir::Arg::Ref(place) => self.is_rec(f, place),
            ir::Arg::Value(e) => matches!(bare(e), ir::Expr::Load(place) if self.is_rec(f, place)),
        });
        if on_rec {
            let reads = match (id, args) {
                (ids::RECORD_FIND_1, [ir::Arg::Value(w)]) => match bare(w) {
                    ir::Expr::Load(place) if f.is_which(place) => Reads::WHICH,
                    ir::Expr::Const(ir::Const::Text(t)) if t == "+" => Reads::FIND_PLUS,
                    _ => return Err(Unmeasured),
                },
                (ids::RECORD_FINDLAST_1, []) => Reads::FIND_LAST,
                (ids::RECORD_GET_1, keys) if keys.iter().all(constant) => Reads::GET,
                (ids::RECORD_FINDSET_1 | ids::RECORD_FINDSET_2, []) => Reads::FIND_SET,
                _ => return Err(Unmeasured),
            };
            return Ok(vec![(
                Answer::Found,
                Path {
                    reads: p.reads.and(reads),
                    ..p
                },
            )]);
        }
        let name = id.name();
        let value = match name.strip_prefix("System.") {
            // `WorkDate(Date)` sets the session's work date (`hostvalues.rs` `work_date_op`): only the read is a value
            // (round 20, HIGH 1; no cell measures a session write under `=>`).
            Some(_) => SYSTEM_VALUES.contains(&id.method()) && (id.method() != "WorkDate" || args.is_empty()),
            None => VALUE_FAMILIES.iter().any(|family| name.starts_with(family)),
        };
        if !value {
            return Err(Unmeasured);
        }
        let mut paths = vec![p];
        for a in receiver.into_iter().chain(args) {
            paths = self.operand(f, a, paths)?;
        }
        Ok(paths.into_iter().map(|p| (Answer::Unknown, p)).collect())
    }

    /// An operand handed to a builtin: no record of Rec, whole or a field by `var`; a local handed by `var` no longer holds a
    /// find.
    fn operand(&mut self, f: &Frame, a: &ir::Arg, paths: Vec<Path>) -> Read<Vec<Path>> {
        match a {
            ir::Arg::Value(e) => self.effects(f, e, paths),
            ir::Arg::Ref(place) => {
                let mut paths = paths;
                for p in &mut paths {
                    self.write(f, place, p)?;
                }
                Ok(paths)
            }
        }
    }

    /// A call of a procedure: no event, no try call, not on Rec; Rec only by `var`, the Which only by value. The callee is
    /// read with what it was handed, a Boolean by value too (the cells' `Answered(Rec, Which, false)`, corpus PR 2666
    /// OpenFirstRowSingleAnswer.al); a local the caller handed by `var` no longer holds a find, and a Boolean `var`
    /// parameter is not known.
    fn call(
        &mut self,
        f: &Frame,
        object: usize,
        routine: usize,
        instance: Option<&ir::Expr>,
        args: &[ir::Arg],
        p: Path,
    ) -> Read<Vec<(Answer, Path)>> {
        let callee = self
            .program
            .objects
            .get(object)
            .and_then(|o| o.routines.get(routine))
            .ok_or(Unmeasured)?;
        if callee
            .attributes
            .iter()
            .any(|a| a.name.to_ascii_lowercase().ends_with("event"))
            || self.stack.contains(&(object, routine))
        {
            return Err(Unmeasured);
        }
        let mut paths = vec![p];
        if let Some(i) = instance {
            if matches!(bare(i), ir::Expr::Load(place) if self.is_rec(f, place)) {
                return Err(Unmeasured);
            }
            paths = self.effects(f, i, paths)?;
        }
        // Each path with what it hands the callee's Boolean parameters by value.
        let mut entries: Vec<(Path, Vec<(usize, Answer)>)> = paths.into_iter().map(|p| (p, Vec::new())).collect();
        let by_value = |i: usize| {
            callee
                .locals
                .get(i)
                .is_some_and(|s| s.ty == al_builtins::value::RtType::Boolean)
                && callee.by_var.get(i) != Some(&true)
        };
        let mut rec_locals = Vec::new();
        let mut which_locals = Vec::new();
        for (i, a) in args.iter().enumerate() {
            match a {
                ir::Arg::Ref(place) if self.is_rec(f, place) => rec_locals.push(i),
                ir::Arg::Ref(place) if f.is_which(place) => return Err(Unmeasured),
                ir::Arg::Value(e) if matches!(bare(e), ir::Expr::Load(place) if f.is_which(place)) => {
                    which_locals.push(i);
                }
                _ => {
                    let mut next = Vec::new();
                    for (p, handed) in entries {
                        match a {
                            ir::Arg::Value(e) if by_value(i) => {
                                for (answer, p) in self.value(f, e, p)? {
                                    let mut handed = handed.clone();
                                    handed.push((i, answer));
                                    next.push((p, handed));
                                }
                            }
                            _ => next.extend(self.operand(f, a, vec![p])?.into_iter().map(|p| (p, handed.clone()))),
                        }
                    }
                    entries = next;
                }
            }
        }
        let frame = Frame {
            object,
            routine: callee,
            rec_locals,
            which_locals,
        };
        self.stack.push((object, routine));
        let mut out = Vec::new();
        for (p, handed) in entries {
            let mut entering = p.entering();
            for l in (0..frame.routine.params).filter(|&l| frame.boolean(l)) {
                entering.set(l, Answer::Unknown);
            }
            for (l, answer) in handed {
                entering.set(l, answer);
            }
            let outcomes = self.routine(&frame, entering);
            let outcomes = match outcomes {
                Ok(o) => o,
                Err(e) => {
                    self.stack.pop();
                    return Err(e);
                }
            };
            for o in outcomes {
                out.push((
                    o.answer,
                    Path {
                        reads: o.reads,
                        locals: p.locals.clone(),
                    },
                ));
            }
        }
        self.stack.pop();
        Ok(out)
    }
}
