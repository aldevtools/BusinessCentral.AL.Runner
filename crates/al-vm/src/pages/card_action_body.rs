//! The check of the body of a Card action before the landing rule serves it (`card_action_landing.rs`): the body must be, statement
//! for statement, one of the bodies the Card cells of corpus PR 2058 at c322d074 ran (`BODIES`). `HCL` is
//! tests/al-language/testpage/filters/HandedFilterCardLanding.al, `HPF` HandedFilterPageFacts.al. Every Card cell runs `SetRange` first,
//! once, then at most one more statement on the page's own Rec; nothing else is measured, so no other order, count, loop, call,
//! record, argument or combination is served, and the body is not walked for what it might do.
//!
//! The observer of HFS:233-:241 (`Spec.Snap('action', Rec)`, Card_FiltersBySource :1529) is the one call a cell makes: the callee must be a
//! routine that only reads Rec through a RecordRef and writes its own variables (`observer_only`), whatever its name.
//!
//! An argument varies only where a cell varied it: the field of `SetRange` (the Boolean field with `true`, or the Integer primary key with
//! a literal, HPF:911 and :920 `SetRange(Id, 3)` and `SetRange(Id, 9)`) and the literal of `Get` (HCL:186, :196: 2 and 1). The fields
//! are the cells' fields by their facts (`Facts`): the Boolean field is stored, Normal, declared by the table and outside the primary
//! key, which is one Integer field; the field `Modify` follows is a stored Text or Boolean field of the same kind.
//!
//! A `Modify` also needs the table to run no code of its own: no trigger, no table extension, no subscriber of its events and no
//! database-level event on Modify (table 62250, HCL:38-:59). An action with an extension trigger (`OnBeforeAction`,
//! `OnAfterAction`) or an action a page extension adds keeps main's row (no cell has either).

use super::*;
use al_builtins::value::RtType;
use al_ir::{Arg, BinOp, Const, Expr, Place, Stmt};

/// The end view a body leaves (`card_end_view_measured`): the Boolean field filtered to `true`, or one Integer value on the primary key.
#[derive(Clone, Copy, PartialEq, Eq, Debug)]
pub(super) enum BodyEnd {
    Flag,
    Id,
}

/// One statement of a measured body, as the lowered IR holds it.
#[derive(Clone, Copy, PartialEq, Eq, Debug)]
enum Op {
    /// `Rec.SetRange(Flag, true)`.
    SetRangeFlag,
    /// `Rec.SetRange(Id, n)`.
    SetRangeId(i32),
    /// `if Rec.FindFirst() then;`
    FindFirst,
    /// `if Rec.FindLast() then;`
    FindLast,
    /// `CurrPage.Update(false)`.
    UpdateFalse,
    /// `Rec.Txt := 'M'`.
    TxtM,
    /// `Rec.Flag := true`.
    FlagTrue,
    /// `Rec.Modify()`.
    Modify,
    /// `Rec.Get(n)`.
    Get(i32),
    /// `if Rec.Next() = 0 then;`
    NextIsZero,
    /// `Spec.Snap('action', Rec)`: a call of an observer routine of a codeunit with the text `action` and Rec.
    Observe,
}

use Op::*;

/// The bodies of the Card cells, one row each, with the cell that ran it.
const BODIES: &[(&[Op], BodyEnd, &str)] = &[
    (
        &[SetRangeFlag],
        BodyEnd::Flag,
        "HCL:125-:133 SetRangeOnly (Card_A1_SetRange :853); HPF:882-:890 FlagTrue (:2709)",
    ),
    (
        &[SetRangeFlag, FindFirst],
        BodyEnd::Flag,
        "HCL:134-:143 FindFirstAct (Card_A2_FindFirst :869); HPF:891-:900 (:2709)",
    ),
    (
        &[SetRangeFlag, FindLast],
        BodyEnd::Flag,
        "HCL:144-:153 FindLastAct (Card_A3_FindLast :885)",
    ),
    (
        &[SetRangeFlag, UpdateFalse],
        BodyEnd::Flag,
        "HCL:154-:163 UpdateAct (Card_A4_Update :901); HPF:901-:910 (:2709)",
    ),
    (
        &[SetRangeFlag, TxtM, Modify],
        BodyEnd::Flag,
        "HCL:164-:174 ModifyTxt (Card_A5_ModifyTxt :917)",
    ),
    (
        &[SetRangeFlag, FlagTrue, Modify],
        BodyEnd::Flag,
        "HCL:175-:185 ModifyFlag (Card_A5F_ModifyFlag :933)",
    ),
    (
        &[SetRangeFlag, Get(2)],
        BodyEnd::Flag,
        "HCL:186-:195 GetTwo (Card_A6_GetOther :949)",
    ),
    (
        &[SetRangeFlag, Get(1)],
        BodyEnd::Flag,
        "HCL:196-:205 GetOne (Card_A6_GetOther :949)",
    ),
    (
        &[SetRangeFlag, NextIsZero],
        BodyEnd::Flag,
        "HCL:206-:215 NextAct (Card_A7_Next :973)",
    ),
    (
        &[SetRangeFlag, Observe],
        BodyEnd::Flag,
        "HFS:233-:241 FlagTrue of the Card 93063 (Card_FiltersBySource :1529, `action`)",
    ),
    (
        &[SetRangeId(3)],
        BodyEnd::Id,
        "HPF:911-:919 IdThree (Card_ActionFiltersItsOwnRowAway :2709)",
    ),
    (
        &[SetRangeId(9)],
        BodyEnd::Id,
        "HPF:920-:928 IdNine (Card_ActionFiltersItsOwnRowAway :2709)",
    ),
];

/// The facts of the table of Rec that the cells' fields had.
struct Facts<'a> {
    engine: &'a Engine,
    table: &'a al_ir::Table,
    /// The object index of the table.
    object: usize,
    rec_slot: usize,
    curr_page: usize,
}

impl Facts<'_> {
    /// Field `pos` is a stored Normal field the table itself declares, outside the primary key.
    fn plain_field(&self, pos: usize) -> Option<&RtType> {
        let f = self.table.fields.get(pos)?;
        (f.declared_in == u32::try_from(self.object).ok()
            && f.stored
            && !f.flow_filter
            && f.calc.is_none()
            && !self.table.keys.first().is_some_and(|k| k.contains(&pos)))
        .then_some(&f.ty)
    }

    /// The primary key is one Integer field: its position.
    fn integer_key(&self) -> Option<usize> {
        let [pos] = self.table.keys.first()?.as_slice() else {
            return None;
        };
        matches!(self.table.fields.get(*pos)?.ty, RtType::Integer).then_some(*pos)
    }

    fn rec(&self, a: &Option<Box<Arg>>) -> bool {
        matches!(a.as_deref(), Some(Arg::Ref(Place::Global(g))) if *g == self.rec_slot)
    }

    fn builtin<'e>(&self, e: &'e Expr, name: &str) -> Option<(&'e Option<Box<Arg>>, &'e [Arg])> {
        match e {
            Expr::Builtin { id, receiver, args, .. } if id.name() == name => Some((receiver, args)),
            _ => None,
        }
    }

    /// `Builtin(name)` on Rec with no argument.
    fn rec_call(&self, e: &Expr, name: &str) -> bool {
        self.builtin(e, name).is_some_and(|(r, a)| self.rec(r) && a.is_empty())
    }

    fn set_range(&self, args: &[Arg]) -> Option<Op> {
        let [Arg::Value(Expr::Const(Const::FieldPos(p))), Arg::Value(Expr::Const(v))] = args else {
            return None;
        };
        let p = *p as usize;
        match v {
            Const::Boolean(true)
                if matches!(self.plain_field(p), Some(RtType::Boolean)) && self.integer_key().is_some() =>
            {
                Some(SetRangeFlag)
            }
            Const::Integer(n) if self.integer_key() == Some(p) => Some(SetRangeId(*n)),
            _ => None,
        }
    }

    /// `Rec.Txt := 'M'` or `Rec.Flag := true`: a field of Rec of the cells' types, with the cells' literal.
    fn assign(&self, target: &Place, value: &Expr) -> Option<Op> {
        let Place::Field(base, pos) = target else {
            return None;
        };
        if !matches!(**base, Place::Global(g) if g == self.rec_slot) {
            return None;
        }
        match (self.plain_field(*pos)?, value) {
            (RtType::Text(_), Expr::Convert(RtType::Text(_), c)) if matches!(&**c, Expr::Const(Const::Text(t)) if t == "M") => {
                Some(TxtM)
            }
            (RtType::Boolean, Expr::Const(Const::Boolean(true))) => Some(FlagTrue),
            _ => None,
        }
    }

    fn op(&self, s: &Stmt) -> Option<Op> {
        match s {
            Stmt::Expr(e) => {
                if let Some((r, args)) = self.builtin(e, "Record.SetRange#1") {
                    return self.rec(r).then(|| self.set_range(args)).flatten();
                }
                if self.rec_call(e, "Record.Modify#1") {
                    return Some(Modify);
                }
                if let Some((r, [Arg::Value(Expr::Const(Const::Integer(n)))])) = self.builtin(e, "Record.Get#1") {
                    return self.rec(r).then_some(Get(*n));
                }
                if let Expr::Call {
                    object,
                    routine,
                    instance: Some(inst),
                    args,
                    try_call: false,
                } = e
                {
                    return self.observer_call(*object, *routine, inst, args).then_some(Observe);
                }
                if let Some((Some(r), [Arg::Value(Expr::Const(Const::Boolean(false)))])) =
                    self.builtin(e, "Page.Update#1")
                {
                    return matches!(&**r, Arg::Ref(Place::Global(g)) if *g == self.curr_page).then_some(UpdateFalse);
                }
                None
            }
            Stmt::Assign(t, v) => self.assign(t, v),
            Stmt::If(c, then, otherwise) if then.iter().chain(otherwise).all(|s| matches!(s, Stmt::Pos(_))) => {
                if self.rec_call(c, "Record.FindFirst#1") {
                    Some(FindFirst)
                } else if self.rec_call(c, "Record.FindLast#1") {
                    Some(FindLast)
                } else if let Expr::Binary(BinOp::Eq, n, z) = c
                    && self.rec_call(n, "Record.Next#1")
                    && matches!(**z, Expr::Const(Const::Integer(0)))
                {
                    Some(NextIsZero)
                } else {
                    None
                }
            }
            _ => None,
        }
    }
}

impl Facts<'_> {
    /// `Spec.Snap('action', Rec)`: the instance is a variable that is not Rec, the arguments are the text `action` and Rec, and the
    /// callee only observes (`observer_only`).
    fn observer_call(&self, object: usize, routine: usize, inst: &Expr, args: &[Arg]) -> bool {
        let instance = matches!(inst, Expr::Load(Place::Global(g)) if *g != self.rec_slot);
        let args_ok = matches!(
            args,
            [Arg::Value(a), Arg::Ref(Place::Global(g))]
                if *g == self.rec_slot && matches!(Self::text(a), Some("action"))
        );
        instance && args_ok && Observer { engine: self.engine }.call(object, routine, 0)
    }

    fn text(e: &Expr) -> Option<&str> {
        match e {
            Expr::Const(Const::Text(t)) => Some(t),
            Expr::Convert(_, x) => Self::text(x),
            _ => None,
        }
    }
}

/// A routine that only observes: it reads a record through a RecordRef, formats, sets entries of a Dictionary and writes its own
/// variables, and calls routines of its own object that do the same, to depth 4. No Record method, no field assignment, no
/// other builtin and no event publisher, so nothing it runs changes Rec, the database or the page (HFS:471-:507 `FilterOf`, `Snap`).
struct Observer<'a> {
    engine: &'a Engine,
}

impl Observer<'_> {
    fn call(&self, object: usize, routine: usize, depth: usize) -> bool {
        let r = &self.engine.program.objects[object].routines[routine];
        depth < 4
            && !r.attributes.iter().any(|a| al_ir::is_event_attribute(&a.name))
            && r.body.read(|stmts| self.stmts(object, stmts, depth))
    }

    fn place(p: &Place) -> bool {
        matches!(p, Place::Local(_) | Place::Global(_))
    }

    fn arg(&self, object: usize, a: &Arg, depth: usize) -> bool {
        match a {
            Arg::Value(e) => self.expr(object, e, depth),
            Arg::Ref(p) => Self::place(p),
        }
    }

    fn expr(&self, object: usize, e: &Expr, depth: usize) -> bool {
        match e {
            Expr::Const(_) => true,
            Expr::Load(p) => Self::place(p),
            Expr::Convert(_, x) => self.expr(object, x, depth),
            Expr::Binary(_, a, b) => self.expr(object, a, depth) && self.expr(object, b, depth),
            Expr::Builtin { id, receiver, args, .. } => {
                matches!(
                    id.name(),
                    "System.Format#1"
                        | "Dictionary.Set#1"
                        | "RecordRef.GetTable#1"
                        | "RecordRef.Field#1"
                        | "RecordRef.Field#2"
                        | "FieldRef.GetFilter#1"
                ) && receiver.as_deref().is_none_or(|r| self.arg(object, r, depth))
                    && args.iter().all(|a| self.arg(object, a, depth))
            }
            Expr::Call {
                object: o,
                routine,
                instance: None,
                args,
                try_call: false,
            } => *o == object && args.iter().all(|a| self.arg(object, a, depth)) && self.call(*o, *routine, depth + 1),
            _ => false,
        }
    }

    fn stmts(&self, object: usize, stmts: &[Stmt], depth: usize) -> bool {
        stmts.iter().all(|s| match s {
            Stmt::Pos(_) | Stmt::Assume(_) | Stmt::TddMark(_) => true,
            Stmt::Expr(e) => self.expr(object, e, depth),
            Stmt::Assign(t, v) => Self::place(t) && self.expr(object, v, depth),
            Stmt::Exit(e) => e.as_ref().is_none_or(|e| self.expr(object, e, depth)),
            Stmt::For { from, to, body, .. } => {
                self.expr(object, from, depth) && self.expr(object, to, depth) && self.stmts(object, body, depth)
            }
            _ => false,
        })
    }
}

impl Session {
    /// The end view the OnAction routine `r` of control `idx` of page `st` leaves when its body is one the Card cells ran (module header),
    /// else `None`: the body, the action and the table keep main's row.
    pub(super) fn action_body_measured(&self, st: &St, idx: usize, r: usize) -> Option<BodyEnd> {
        let engine = self.engine();
        let page = page_of(&engine, st);
        let object = st.borrow().object as usize;
        // An action a page extension adds: no cell runs one.
        if page.controls[idx].owner.is_some_and(|o| o != object) {
            return None;
        }
        let rec_slot = engine.program.objects[object].rec_slot?;
        let table = self.page_rec(st).borrow().table as usize;
        let facts = Facts {
            engine: &engine,
            table: engine.program.objects[table].table.as_ref()?,
            object: table,
            rec_slot,
            curr_page: page.curr_page_slot,
        };
        let ops: Vec<Op> = engine.program.objects[object].routines[r].body.read(|stmts| {
            stmts
                .iter()
                .filter(|s| !matches!(s, Stmt::Pos(_) | Stmt::Assume(_) | Stmt::TddMark(_)))
                .map(|s| facts.op(s))
                .collect::<Option<Vec<_>>>()
        })?;
        let (_, end, _) = BODIES.iter().find(|(body, _, _)| **body == *ops)?;
        if ops.contains(&Modify) {
            let rec = self.page_rec(st);
            let quiet = self.table_runs_no_trigger(table)
                && self
                    .table(&rec)
                    .is_ok_and(|t| self.global_known_off(&t, crate::globaltriggers::GlobalOp::Modify));
            if !quiet {
                return None;
            }
        }
        Some(*end)
    }
}
