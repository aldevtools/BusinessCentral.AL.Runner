//! The check of the body of a Card action before the landing rule serves it (`card_action_landing.rs`): the body must be, statement
//! for statement, one of the bodies the Card cells of corpus PR 2058 at c322d074 ran (`BODIES`). `HCL` is
//! tests/al-language/testpage/filters/HandedFilterCardLanding.al, `HPF` HandedFilterPageFacts.al. Every Card cell runs `SetRange` first,
//! once, then at most one more statement on the page's own Rec; nothing else is measured, so no other order, count, loop, call,
//! record, argument or combination is served, and the body is not walked for what it might do.
//!
//! The one call a cell makes is the observation call of HFS:233-:241 (`Spec.Snap('action', Rec)`, invoked at :1545 by Card_FiltersBySource :1562). It is the one
//! argued shape: the call reads, and changes no state the landing reads (Rec's position, its filters, the database, the page). The callee,
//! whatever its name, may only read the handed Rec through a RecordRef or FieldRef, call `Format`, write its own local or global
//! variables of a scalar type that are no parameter (`Dictionary.Set` included) and call procedures of its own object that obey the same
//! rules (`Observer`); a recursion refuses. Everything else keeps main's row: a write to any record or field, Insert, Modify, Delete, Get or Find on Rec, a filter on
//! Rec, an event publisher, Commit, any UI and `Codeunit.Run`. The cell runs exactly one such callee.
//!
//! An argument varies only where a cell varied it: the field of `SetRange` (the Boolean field with `true`, or the Integer primary key with
//! a literal, HPF:911 and :920 `SetRange(Id, 3)` and `SetRange(Id, 9)`) and the literal of `Get` (HCL:186, :196: 2 and 1). The fields
//! are the cells' fields by their facts (`Facts`): the Boolean field is stored, Normal, declared by the table and outside the primary
//! key, which is one Integer field (a second stored Boolean field has the same facts, so the same measurement covers it); the field `Modify` follows is a stored Text or Boolean field of the same kind.
//!
//! A `Modify` also needs the table to run no code of its own: no trigger, no table extension, no subscriber of its events and no
//! database-level event on Modify (table 62250, HCL:38-:59). An action with an extension trigger (`OnBeforeAction`,
//! `OnAfterAction`) or an action a page extension adds keeps main's row (no cell has either).

use super::*;
use al_builtins::value::RtType;
use al_ir::{Arg, BinOp, Const, Expr, Place, Stmt};

/// The end view a body leaves (`card_end_view_measured`): the Boolean field filtered to `true`, or one Integer value on the primary key.
#[derive(Clone, Copy, PartialEq, Eq, Debug)]
pub(in crate::pages) enum BodyEnd {
    Flag,
    Id,
}

/// Which calls a landed Card answers, by the body that landed it: the cells ran different calls after different bodies
/// (`Measured::calls_after`). Ordered: each tier answers what the one before it answers.
#[derive(Clone, Copy, PartialEq, Eq, PartialOrd, Ord, Debug)]
pub(in crate::pages) enum Calls {
    /// A body only the cells `Card_A*` ran (HCL:853-:973): the landed row read as `start` and `after` (Value), Next, GetFilter, Close.
    Read,
    /// The bodies `Calls_Body_*` landed through (HandedFilterCardLanding.al :2810-:2907 at 259c15ffd5): also GoToKey, Previous, AsBoolean, AsInteger.
    Body,
    /// The bodies `Calls_Flag_*`, `Calls_Id_*` landed through (`SetRange(Flag, true)` alone, `SetRange(Id, 3)`): every call of the cells.
    All,
}

/// What a measured action body leaves: the end view and the calls the landed Card answers (`PageState::card_landed`).
#[derive(Clone, Copy, PartialEq, Eq, Debug)]
pub(in crate::pages) struct Measured {
    pub end: BodyEnd,
    pub calls: Calls,
}

/// One statement of a measured body, as the lowered IR holds it.
#[derive(Clone, Copy, PartialEq, Eq, Debug)]
enum Op {
    /// `Rec.SetRange(Flag, true)`.
    SetRangeFlag,
    /// `Rec.SetRange(Id, n)`.
    SetRangeId(i32),
    /// `Rec.SetRange(Id, 2, 3)` (HCL page 62264 IdTwoToThree): only a second action runs it (`SECOND_INVOKE`).
    SetRangeIdTwoToThree,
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
        "HFS:233-:241 FlagTrue of the Card 93063 (invoked :1545, Card_FiltersBySource :1562)",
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

/// The calls the Card answers after the body `ops` landed it (`Measured::calls`): every call of the cells after `SetRange(Flag, true)` alone
/// (`Calls_Flag_*`) and `SetRange(Id, 3)` (`Calls_Id_*`, :2186-:2807 at 259c15ffd5), those of `Calls_Body_*` (:2810-:2907) after `Txt := 'M'` with
/// Modify, `Get(2)` and `Next()` in the Boolean view, and the reads of the old cells `Card_A*` after every other body of `BODIES`.
fn calls_after(ops: &[Op], end: BodyEnd) -> Calls {
    match (end, ops) {
        (BodyEnd::Flag, [SetRangeFlag]) | (BodyEnd::Id, [SetRangeId(3)]) => Calls::All,
        (BodyEnd::Flag, [SetRangeFlag, TxtM, Modify] | [SetRangeFlag, Get(2)] | [SetRangeFlag, NextIsZero]) => {
            Calls::Body
        }
        _ => Calls::Read,
    }
}

/// The bodies the cells invoked as a second action on the landed Card, with the view of the Card: `Calls_Flag_Invoke_*` (HandedFilterCardLanding.al
/// :1922-:1959 at d993559723) `inv-same`, `inv-update`, `inv-first`, `inv-last`, `inv-modtxt`; `Calls_Id_Invoke_*` (:2432-:2477 at 259c15ffd5)
/// `inv-same` (IdThree) and `inv-range` (IdTwoToThree).
const SECOND_INVOKE: &[(BodyEnd, &[Op])] = &[
    (BodyEnd::Flag, &[SetRangeFlag]),
    (BodyEnd::Flag, &[SetRangeFlag, UpdateFalse]),
    (BodyEnd::Flag, &[SetRangeFlag, FindFirst]),
    (BodyEnd::Flag, &[SetRangeFlag, FindLast]),
    (BodyEnd::Flag, &[SetRangeFlag, TxtM, Modify]),
    (BodyEnd::Id, &[SetRangeId(3)]),
    (BodyEnd::Id, &[SetRangeIdTwoToThree]),
];

/// The facts of the table of Rec that the cells' fields had.
struct Facts<'a> {
    engine: &'a Engine,
    /// The field `SetRange(Flag, true)` filtered: the Boolean field a later `Flag := true` must be (HCL:175-:185 Card_A5F assigns the filter field).
    flag: std::cell::Cell<Option<usize>>,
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
        if let [
            Arg::Value(Expr::Const(Const::FieldPos(p))),
            Arg::Value(Expr::Const(Const::Integer(2))),
            Arg::Value(Expr::Const(Const::Integer(3))),
        ] = args
        {
            return (self.integer_key() == Some(*p as usize)).then_some(SetRangeIdTwoToThree);
        }
        let [Arg::Value(Expr::Const(Const::FieldPos(p))), Arg::Value(Expr::Const(v))] = args else {
            return None;
        };
        let p = *p as usize;
        match v {
            Const::Boolean(true)
                if matches!(self.plain_field(p), Some(RtType::Boolean)) && self.integer_key().is_some() =>
            {
                self.flag.set(Some(p));
                Some(SetRangeFlag)
            }
            Const::Integer(n) if self.integer_key() == Some(p) => Some(SetRangeId(*n)),
            _ => None,
        }
    }

    /// `Rec.Txt := 'M'` (a Text[30] field, HCL:164-:174) or `Flag := true` on the field `SetRange` filtered (HCL:175-:185): a field of Rec
    /// of the cells' types, with the cells' literal.
    fn assign(&self, target: &Place, value: &Expr) -> Option<Op> {
        let Place::Field(base, pos) = target else {
            return None;
        };
        if !matches!(**base, Place::Global(g) if g == self.rec_slot) {
            return None;
        }
        match (self.plain_field(*pos)?, value) {
            (RtType::Text(Some(30)), Expr::Convert(RtType::Text(Some(30)), c)) if matches!(&**c, Expr::Const(Const::Text(t)) if t == "M") => {
                Some(TxtM)
            }
            (RtType::Boolean, Expr::Const(Const::Boolean(true))) if self.flag.get() == Some(*pos) => Some(FlagTrue),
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
    /// callee only observes (`Observer`).
    fn observer_call(&self, object: usize, routine: usize, inst: &Expr, args: &[Arg]) -> bool {
        let instance = matches!(inst, Expr::Load(Place::Global(g)) if *g != self.rec_slot);
        let args_ok = matches!(
            args,
            [Arg::Value(a), Arg::Ref(Place::Global(g))]
                if *g == self.rec_slot && matches!(Self::text(a), Some("action"))
        );
        instance && args_ok && Observer::new(self.engine).call(object, routine)
    }

    fn text(e: &Expr) -> Option<&str> {
        match e {
            Expr::Const(Const::Text(t)) => Some(t),
            Expr::Convert(_, x) => Self::text(x),
            _ => None,
        }
    }
}

/// An observation callee (module header): it reads a record through a RecordRef or FieldRef, formats, assigns its own scalar variables
/// that are no parameter, sets entries of a Dictionary and calls routines of its own object that do the same. Rec reaches a nested
/// routine as a `var` argument too (HFS:501-:507 `Snap` hands it to `FilterOf`), which is safe because no routine of the walk assigns a
/// parameter. No Record method, no field assignment, no other
/// builtin, no event publisher, no second object and no recursion, so nothing it runs changes Rec, the database or the page (HFS:471-:507
/// `FilterOf`, `Snap`). `path` holds the routines being walked: a routine met again on it is a recursion and refuses.
struct Observer<'a> {
    engine: &'a Engine,
    path: Vec<(usize, usize)>,
}

impl<'a> Observer<'a> {
    fn new(engine: &'a Engine) -> Self {
        Self {
            engine,
            path: Vec::new(),
        }
    }

    fn call(&mut self, object: usize, routine: usize) -> bool {
        let r = &self.engine.program.objects[object].routines[routine];
        if self.path.contains(&(object, routine)) || r.attributes.iter().any(|a| al_ir::is_event_attribute(&a.name)) {
            return false;
        }
        self.path.push((object, routine));
        let ok = r.body.read(|stmts| self.stmts(object, stmts));
        self.path.pop();
        ok
    }

    /// The type of the variable `p` names in the routine being walked.
    fn slot_ty(&self, p: &Place) -> Option<&RtType> {
        let (o, r) = *self.path.last()?;
        let object = &self.engine.program.objects[o];
        match p {
            Place::Local(i) => object.routines[r].locals.get(*i).map(|s| &s.ty),
            Place::Global(g) => object.globals.get(*g).map(|s| &s.ty),
            _ => None,
        }
    }

    /// A variable the routine owns and the callee may assign: a local that is no parameter, or a global, of a scalar type (no Record,
    /// RecordRef, FieldRef or other handle), so that no assignment can overwrite Rec, which the callee holds as a `var` parameter.
    fn own_scalar(&self, p: &Place) -> bool {
        let Some(&(o, r)) = self.path.last() else {
            return false;
        };
        let own = match p {
            Place::Local(i) => *i >= self.engine.program.objects[o].routines[r].params,
            Place::Global(_) => true,
            _ => false,
        };
        own && matches!(
            self.slot_ty(p),
            Some(
                RtType::Boolean
                    | RtType::Integer
                    | RtType::BigInteger
                    | RtType::Decimal
                    | RtType::Byte
                    | RtType::Char
                    | RtType::Text(_)
                    | RtType::Code(_)
                    | RtType::Date
                    | RtType::Time
                    | RtType::DateTime
                    | RtType::Duration
                    | RtType::Guid
                    | RtType::Option(_)
                    | RtType::Enum(_)
            )
        )
    }

    fn place(p: &Place) -> bool {
        matches!(p, Place::Local(_) | Place::Global(_))
    }

    fn arg(&mut self, object: usize, a: &Arg) -> bool {
        match a {
            Arg::Value(e) => self.expr(object, e),
            Arg::Ref(p) => Self::place(p),
        }
    }

    fn expr(&mut self, object: usize, e: &Expr) -> bool {
        match e {
            Expr::Const(_) => true,
            Expr::Load(p) => Self::place(p),
            Expr::Convert(_, x) => self.expr(object, x),
            Expr::Binary(_, a, b) => self.expr(object, a) && self.expr(object, b),
            Expr::Builtin { id, receiver, args, .. } => {
                matches!(
                    id.name(),
                    "System.Format#1"
                        | "Dictionary.Set#1"
                        | "RecordRef.GetTable#1"
                        | "RecordRef.Field#1"
                        | "RecordRef.Field#2"
                        | "FieldRef.GetFilter#1"
                ) && receiver.as_deref().is_none_or(|r| self.arg(object, r))
                    && args.iter().all(|a| self.arg(object, a))
            }
            Expr::Call {
                object: o,
                routine,
                instance: None,
                args,
                try_call: false,
            } => *o == object && args.iter().all(|a| self.arg(object, a)) && self.call(*o, *routine),
            _ => false,
        }
    }

    fn stmts(&mut self, object: usize, stmts: &[Stmt]) -> bool {
        stmts.iter().all(|s| match s {
            Stmt::Pos(_) | Stmt::Assume(_) | Stmt::TddMark(_) => true,
            Stmt::Expr(e) => self.expr(object, e),
            Stmt::Assign(t, v) => self.own_scalar(t) && self.expr(object, v),
            Stmt::Exit(e) => e.as_ref().is_none_or(|e| self.expr(object, e)),
            Stmt::For { from, to, body, .. } => {
                self.expr(object, from) && self.expr(object, to) && self.stmts(object, body)
            }
            _ => false,
        })
    }
}

impl Session {
    /// What the OnAction routine `r` of control `idx` of page `st` leaves when its body is one the Card cells ran (module header),
    /// else `None`: the body, the action and the table keep main's row.
    pub(super) fn action_body_measured(&self, st: &St, idx: usize, r: usize) -> Option<Measured> {
        self.measured_body(st, idx, r).map(|(ops, end)| Measured {
            end,
            calls: calls_after(ops, end),
        })
    }

    /// Before a second action runs on a Card the landing measured (`PageState::card_landed`): its body must be one the cells
    /// invoked after a landing in that view (`SECOND_INVOKE`), on an action with no extension trigger; any other body
    /// (a Delete, an Insert, a body no cell ran) keeps the refusal.
    pub(super) fn refuse_second_invoke(&self, st: &St, idx: usize, r: usize, ext: bool) -> Result<(), Signal> {
        let Some(landed) = st.borrow().card_landed else {
            return Ok(());
        };
        let measured = !ext
            && landed.calls == Calls::All
            && self.routine_ops(st, idx, r).is_some_and(|ops| {
                SECOND_INVOKE
                    .iter()
                    .any(|(end, body)| *end == landed.end && **body == *ops)
            });
        if measured {
            return Ok(());
        }
        unsupported(
            "a second action on a Card the landing measured, whose body no cell invoked after a landing in that view (HandedFilterCardLanding.al Calls_Flag_Invoke_*, Calls_Id_Invoke_*)",
        )
    }

    /// The row of `BODIES` the OnAction routine `r` of control `idx` equals, with the facts of its table (`action_body_measured`).
    fn measured_body(&self, st: &St, idx: usize, r: usize) -> Option<(&'static [Op], BodyEnd)> {
        let ops = self.routine_ops(st, idx, r)?;
        let (body, end, _) = BODIES.iter().find(|(body, _, _)| **body == *ops)?;
        Some((*body, *end))
    }

    /// The statements of the OnAction routine `r` of control `idx` as measured ops (the `Op` it is built of, each with the facts of its
    /// table), else `None`; a Modify needs a table that runs no trigger on it.
    fn routine_ops(&self, st: &St, idx: usize, r: usize) -> Option<Vec<Op>> {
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
            flag: std::cell::Cell::new(None),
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
        Some(ops)
    }
}
