//! The trigger bodies of the probe's fixtures (assumption `close-save-error-page-types`), by structural equality: one body per
//! trigger and per environment, read the way `probe_body` reads the insert triggers. The names of the probe's own objects map
//! to the page's: `Rec` is the record global (or the first parameter of a codeunit) of the source table, `Code` its primary
//! key field, `Name` the first field outside the key, `Note` the second, the log is the probe's log codeunit
//! (`probe_logger`). A helper the body calls is read the same way, to the end of its own calls, and a callee that is not one
//! of the cells' helpers keeps main.
//!
//! - `cells_routine`: the bodies of the first three files (Y67CloseSaveError.al:2888 on, ...CleanSave.al, ...Delayed.al): a
//!   log call, `if <Rec field> = '<text>' [or <Rec field> = '<text>'] then Error('<text>', ...)` (or `Codeunit.Run` of the
//!   cells' raising codeunit) and `exit(true)`, nothing else.
//! - `modify_page_routine`, `modify_table_routine`, `modify_table_extras`: the bodies of `Y67CloseSaveErrorBodies.al` (corpus PR
//!   2066 head 7c7ebca1c5, codeunit "LT Y67 CB Tests"), each bound to the trigger it was measured in: the page OnModifyRecord
//!   of G0 and G1 (:3126 G0_Baseline_List, :3210 to :3546 G1), G7 (:5250); the table OnModify of G0, G4 (:4470, :4554, :4646)
//!   and G7; the table extension and the subscriber of G5 (:4738, :4822). Commit and the write of another table are measured
//!   in the table OnModify only; a page OnModifyRecord assigns `Note` or a global Integer only.

use super::*;
use al_builtins::builtin_id::ids;
use al_builtins::value::RtType;
use ir::{Arg, BinOp, Const, Expr, ObjKind, Place, Stmt};

/// The first field number of the system fields every table carries (SystemId and the like).
const SYSTEM_FIELD_IDS: u32 = 2_000_000_000;

/// The routine being read: its object, the source table `table` and the routine.
#[derive(Clone, Copy)]
struct Site<'a> {
    table: usize,
    owner: usize,
    r: &'a ir::Routine,
}

/// What the helper of a call is the cells' (`helper_call`).
#[derive(Clone, Copy, PartialEq, Eq)]
enum Helper {
    /// `Helper.Note(Text)`: `Log.Add(<text>)`.
    Note,
    /// `Helper.Fail(Code)`: a log call, then an Error.
    Fail,
    /// `Cfg.TableModify(var Rec)`: the table's OnModify of G0.
    TableModify,
    /// `Cfg.PageModify(var Rec): Boolean`: a log call, then `exit(true)`.
    PageModify,
}

/// The statements of `stmts` without the markers the lowering adds.
fn code(stmts: &[Stmt]) -> Vec<&Stmt> {
    stmts
        .iter()
        .filter(|s| !matches!(s, Stmt::Pos(_) | Stmt::Assume(_) | Stmt::TddMark(_)))
        .collect()
}

fn exit_true(s: &Stmt) -> bool {
    matches!(s, Stmt::Exit(Some(e)) if matches!(e.unconverted(), Expr::Const(Const::Boolean(true))))
}

impl Session {
    /// `Rec` of the site: the record global named Rec of the source table, or the first parameter of a codeunit routine.
    fn site_rec(&self, s: Site, p: &Place) -> bool {
        let o = &self.engine.program.objects[s.owner];
        let of_table = |ty: &RtType| matches!(ty, RtType::Record(t, _) if *t as usize == s.table);
        match p {
            Place::Global(g) => o
                .globals
                .get(*g)
                .is_some_and(|x| x.name.eq_ignore_ascii_case("rec") && of_table(&x.ty)),
            Place::Local(0) => {
                o.kind == ObjKind::Codeunit
                    && s.r.params >= 1
                    && s.r
                        .locals
                        .first()
                        .is_some_and(|x| x.name.eq_ignore_ascii_case("rec") && of_table(&x.ty))
            }
            _ => false,
        }
    }

    /// `Rec.<field>`: its field position.
    fn site_field(&self, s: Site, e: &Expr) -> Option<usize> {
        match e {
            Expr::Load(Place::Field(base, f)) if self.site_rec(s, base) => Some(*f),
            _ => None,
        }
    }

    /// A value the cells' log lines and arguments build: constants, a parameter of the routine, a field of `Rec`, `+` and
    /// Format of those.
    fn value_ok(&self, s: Site, e: &Expr) -> bool {
        match e {
            Expr::Const(_) => true,
            Expr::Load(Place::Local(i)) => *i < s.r.params,
            Expr::Load(_) => self.site_field(s, e).is_some(),
            Expr::Convert(_, a) => self.value_ok(s, a),
            Expr::Binary(BinOp::Add, a, b) => self.value_ok(s, a) && self.value_ok(s, b),
            Expr::Builtin {
                id,
                receiver: None,
                args,
                ..
            } => {
                (*id == ids::SYSTEM_FORMAT_1 || *id == ids::SYSTEM_FORMAT_2)
                    && args.iter().all(|a| matches!(a, Arg::Value(e) if self.value_ok(s, e)))
            }
            _ => false,
        }
    }

    /// The local `inst` is a codeunit variable of the routine, of the codeunit `callee`.
    fn codeunit_var(s: Site, inst: &Expr, callee: usize) -> bool {
        matches!(inst, Expr::Load(Place::Local(i)) if *i >= s.r.params
            && matches!(s.r.locals.get(*i).map(|l| &l.ty), Some(RtType::Codeunit(c)) if *c as usize == callee))
    }

    /// `Log.Add(<value>)` of the probe's log codeunit.
    fn log_call(&self, s: Site, st: &Stmt) -> bool {
        let Stmt::Expr(Expr::Call {
            object,
            routine,
            instance: Some(inst),
            args,
            try_call: false,
        }) = st
        else {
            return false;
        };
        Self::codeunit_var(s, inst, *object)
            && self.probe_logger(*object, *routine)
            && matches!(args.as_slice(), [Arg::Value(a)] if self.value_ok(s, a))
    }

    /// `Error('<text>', <values>)`: a text, never empty.
    fn raises_error(&self, s: Site, st: &Stmt) -> bool {
        let Stmt::Expr(Expr::Builtin {
            id,
            receiver: None,
            args,
            ..
        }) = st
        else {
            return false;
        };
        (*id == ids::DIALOG_ERROR_1 || *id == ids::DIALOG_ERROR_2)
            && matches!(args.first(), Some(Arg::Value(e))
                if matches!(e.unconverted(), Expr::Const(Const::Text(t)) if !t.is_empty()))
            && args.iter().all(|a| matches!(a, Arg::Value(e) if self.value_ok(s, e)))
    }

    /// `Rec.<field> = '<text>'`; with `only` the field is that one.
    fn eq_term(&self, s: Site, e: &Expr, only: Option<usize>) -> bool {
        matches!(e, Expr::Binary(BinOp::Eq, a, b)
            if self.site_field(s, a).is_some_and(|f| only.is_none_or(|o| o == f))
                && matches!(&**b, Expr::Const(Const::Text(_))))
    }

    /// The guard of the first three files: one term or two joined by `or`.
    fn guard(&self, s: Site, e: &Expr) -> bool {
        match e {
            Expr::Binary(BinOp::Or, a, b) => self.eq_term(s, a, None) && self.eq_term(s, b, None),
            _ => self.eq_term(s, e, None),
        }
    }

    /// The locals of the routine beyond its parameters are all codeunits (and, with `others`, records of other tables).
    fn locals_are(&self, s: Site, others: bool) -> bool {
        s.r.locals.iter().skip(s.r.params).all(|l| match &l.ty {
            RtType::Codeunit(_) => true,
            RtType::Record(t, _) => others && *t as usize != s.table && self.other_table_is_cells(*t as usize),
            _ => false,
        })
    }

    /// The table the cells write besides the source: one `Code` field, no trigger, no extension, no subscriber.
    fn other_table_is_cells(&self, t: usize) -> bool {
        let o = &self.engine.program.objects[t];
        o.routines.is_empty()
            && o.table.as_ref().is_some_and(|x| {
                x.fields.iter().filter(|f| f.id < SYSTEM_FIELD_IDS).count() == 1
                    && x.keys.len() == 1
                    && x.keys[0] == [0]
                    && x.extensions.is_empty()
                    && matches!(x.fields[0].ty, RtType::Code(_))
            })
            && !self.engine.events.subscribers.keys().any(|(obj, _)| *obj == t)
            && !self.engine.events.missing.keys().any(|(obj, _)| *obj == t)
    }

    // ---- the first three files

    /// A trigger of the first three files (the module header): log calls, guarded raises and `exit(true)`.
    pub(super) fn cells_routine(&self, table: usize, owner: usize, r: &ir::Routine) -> bool {
        let s = Site { table, owner, r };
        r.is_trigger
            && r.params <= 1
            && self.locals_are(s, false)
            && Self::trigger_code(r).iter().all(|st| self.cells_stmt(s, st))
    }

    fn cells_stmt(&self, s: Site, st: &Stmt) -> bool {
        match st {
            Stmt::Pos(_) | Stmt::Assume(_) | Stmt::TddMark(_) => true,
            _ if exit_true(st) => true,
            Stmt::If(cond, then, otherwise) => {
                otherwise.is_empty()
                    && self.guard(s, cond)
                    && matches!(code(then).as_slice(), [one] if self.raises_error(s, one) || self.plain_run(s, one))
            }
            _ => self.log_call(s, st),
        }
    }

    /// `Codeunit.Run(Codeunit::"X", Rec)` of the codeunit the cells' guard runs: only an OnRun over the source table that logs
    /// and raises an Error (Y67CloseSaveError.al:2331 "LT Y67 CS Fail Run").
    fn plain_run(&self, s: Site, st: &Stmt) -> bool {
        let Stmt::Expr(Expr::Builtin {
            id,
            receiver: None,
            args,
            ..
        }) = st
        else {
            return false;
        };
        let [Arg::Value(num), rec] = args.as_slice() else {
            return false;
        };
        let (Expr::Const(Const::Integer(n)), true) = (
            num.unconverted(),
            matches!(rec, Arg::Ref(p @ Place::Global(_)) | Arg::Value(Expr::Load(p @ Place::Global(_))) if self.site_rec(s, p)),
        ) else {
            return false;
        };
        let objects = &self.engine.program.objects;
        let Some(c) = objects
            .iter()
            .position(|o| o.kind == ObjKind::Codeunit && o.id.is_some_and(|i| i64::from(i) == i64::from(*n)))
        else {
            return false;
        };
        *id == ids::CODEUNIT_RUN_3
            && !objects[c].routines.is_empty()
            && objects[c].routines.iter().all(|r| {
                let cs = Site {
                    table: s.table,
                    owner: c,
                    r,
                };
                r.name.eq_ignore_ascii_case("onrun")
                    && r.params == 0
                    && self.locals_are(cs, false)
                    && matches!(Self::trigger_code(r).as_slice(),
                        [l, e] if self.log_call(cs, l) && self.raises_error(cs, e))
            })
    }

    // ---- the failing Modify of a List (Y67CloseSaveErrorBodies.al)

    /// A page routine of the cells of `Y67CloseSaveErrorBodies.al`: OnOpenPage logs a constant; OnModifyRecord is one of the
    /// bodies of G0, G1 and G7; the close triggers do not run after a failing save (G2, G3) and are not read.
    pub(super) fn modify_page_routine(&self, table: usize, owner: usize, r: &ir::Routine) -> bool {
        let s = Site { table, owner, r };
        let name = r.name.to_ascii_lowercase();
        match name.as_str() {
            "onqueryclosepage" | "onclosepage" => r.is_trigger,
            "onopenpage" => {
                r.is_trigger
                    && r.params == 0
                    && self.locals_are(s, false)
                    && matches!(Self::trigger_code(r).as_slice(), [l]
                        if self.log_call(s, l) && matches!(l, Stmt::Expr(Expr::Call { args, .. })
                            if matches!(args.as_slice(), [Arg::Value(a)] if matches!(a.unconverted(), Expr::Const(_)))))
            }
            "onmodifyrecord" => {
                r.is_trigger && r.params == 0 && self.locals_are(s, false) && self.modify_record_body(s)
            }
            _ => false,
        }
    }

    /// OnModifyRecord of G0 (a log call), G1 (exit(true) only, a helper that logs, a write of a global Integer, an assignment
    /// of `Note`) and G7 (`exit(Cfg.PageModify(Rec))`).
    fn modify_record_body(&self, s: Site) -> bool {
        let body = Self::trigger_code(s.r);
        match body.as_slice() {
            [e] if exit_true(e) => true,
            [Stmt::Exit(Some(e))] => self.helper_call(s, e.unconverted(), Helper::PageModify),
            [first, e] if exit_true(e) => match first {
                Stmt::Assign(Place::Global(g), v) if matches!(v.unconverted(), Expr::Binary(BinOp::Add, ..)) => {
                    let Expr::Binary(_, a, b) = v.unconverted() else {
                        return false;
                    };
                    matches!(&**a, Expr::Load(Place::Global(h)) if h == g)
                        && matches!(&**b, Expr::Const(Const::Integer(1)))
                        && self.engine.program.objects[s.owner]
                            .globals
                            .get(*g)
                            .is_some_and(|x| matches!(x.ty, RtType::Integer))
                }
                Stmt::Assign(Place::Field(base, f), v) if matches!(v.unconverted(), Expr::Const(Const::Text(_))) => {
                    self.site_rec(s, base) && self.second_outside_key(s.table) == Some(*f)
                }
                Stmt::Expr(call) => self.helper_call(s, call, Helper::Note) || self.log_call(s, first),
                _ => false,
            },
            _ => false,
        }
    }

    /// The second field outside the primary key: `Note`, which G1 assigns.
    fn second_outside_key(&self, table: usize) -> Option<usize> {
        let t = self.engine.program.objects[table].table.as_ref()?;
        let first = self.first_outside_key(table)?;
        (first + 1..t.fields.len()).find(|p| !t.keys[0].contains(p) && matches!(t.fields[*p].ty, RtType::Text(_)))
    }

    /// The call `e` is `Instance.Proc(args)` of the helper `which`: a codeunit variable of the routine, a callee whose body is
    /// the cells' (`helper_body`), the arguments the cells pass.
    fn helper_call(&self, s: Site, e: &Expr, which: Helper) -> bool {
        let Expr::Call {
            object,
            routine,
            instance: Some(inst),
            args,
            try_call: false,
        } = e
        else {
            return false;
        };
        let rec_arg = |a: &Arg| matches!(a, Arg::Ref(p @ Place::Global(_)) | Arg::Value(Expr::Load(p @ Place::Global(_))) if self.site_rec(s, p));
        let args_ok = match which {
            Helper::Note | Helper::Fail => matches!(args.as_slice(), [Arg::Value(a)] if self.value_ok(s, a)),
            Helper::TableModify | Helper::PageModify => matches!(args.as_slice(), [a] if rec_arg(a)),
        };
        Self::codeunit_var(s, inst, *object) && args_ok && self.helper_body(s.table, *object, *routine, which)
    }

    /// Procedure `routine` of codeunit `callee` has the body of the cells' helper `which`.
    fn helper_body(&self, table: usize, callee: usize, routine: usize, which: Helper) -> bool {
        let o = &self.engine.program.objects[callee];
        let Some(r) = o.routines.get(routine) else {
            return false;
        };
        let s = Site {
            table,
            owner: callee,
            r,
        };
        if o.kind != ObjKind::Codeunit || r.is_trigger || !self.locals_are(s, false) {
            return false;
        }
        let body = Self::trigger_code(r);
        match (which, body.as_slice()) {
            (Helper::Note, [l]) => r.params == 1 && matches!(r.locals[0].ty, RtType::Text(_)) && self.log_call(s, l),
            (Helper::Fail, [l, e]) => r.params == 1 && self.log_call(s, l) && self.raises_error(s, e),
            (Helper::PageModify, [l, e]) => {
                r.params == 1
                    && r.by_var[0]
                    && self.log_call(s, l)
                    && exit_true(e)
                    && matches!(r.ret, Some(RtType::Boolean))
            }
            (Helper::TableModify, _) => r.params == 1 && r.by_var[0] && self.table_modify_body(s, &body, true),
            _ => false,
        }
    }

    /// OnModify of the table of G0 (`delegated`: the body of `Cfg.TableModify`, the same lines over its parameter), G4 (the
    /// guarded raise in a helper, after a write of another table, after a Commit) and G7 (`Cfg.TableModify(Rec)`).
    pub(super) fn modify_table_routine(&self, table: usize, owner: usize, r: &ir::Routine) -> bool {
        let s = Site { table, owner, r };
        if !(r.is_trigger && r.name.eq_ignore_ascii_case("onmodify") && r.params == 0 && self.locals_are(s, true)) {
            return false;
        }
        let body = Self::trigger_code(r);
        match body.as_slice() {
            [Stmt::Expr(call)] => self.helper_call(s, call, Helper::TableModify),
            _ => self.table_modify_body(s, &body, false),
        }
    }

    /// `Log.Add(...)`, then `if Rec.Name = '<text>' then <the raise>` with the raise one of G0's `Error`, G4's helper that
    /// fails, a write of another table and then an Error, and the same with a Commit before the Error. `Cfg.TableModify` is G0's.
    fn table_modify_body(&self, s: Site, body: &[&Stmt], delegated: bool) -> bool {
        let [log, Stmt::If(cond, then, otherwise)] = body else {
            return false;
        };
        let name = self.first_outside_key(s.table);
        if !(self.log_call(s, log) && otherwise.is_empty() && name.is_some() && self.eq_term(s, cond, name)) {
            return false;
        }
        let then = code(then);
        match then.as_slice() {
            [e] if self.raises_error(s, e) => true,
            [Stmt::Expr(call)] if !delegated => self.helper_call(s, call, Helper::Fail),
            [w, i, rest @ ..] if !delegated => {
                self.writes_other(s, w, i)
                    && match rest {
                        [e] => self.raises_error(s, e),
                        [c, e] => self.commit(c) && self.raises_error(s, e),
                        _ => false,
                    }
            }
            _ => false,
        }
    }

    /// `Other.Code := Rec.Code; Other.Insert();` of a local record of another table (`Insert()` without a RunTrigger).
    fn writes_other(&self, s: Site, assign: &Stmt, insert: &Stmt) -> bool {
        let pk = self.engine.program.objects[s.table]
            .table
            .as_ref()
            .and_then(|t| t.keys[0].first().copied());
        let other = |p: &Place| {
            matches!(p, Place::Local(i) if *i >= s.r.params
            && matches!(s.r.locals.get(*i).map(|l| &l.ty), Some(RtType::Record(t, _)) if *t as usize != s.table))
        };
        matches!(assign, Stmt::Assign(Place::Field(base, 0), v)
            if other(base) && pk.is_some() && self.site_field(s, v.unconverted()) == pk)
            && matches!(insert, Stmt::Expr(Expr::Builtin { id, receiver: Some(r), args, .. })
                if *id == ids::RECORD_INSERT_1 && args.is_empty() && matches!(&**r, Arg::Ref(p) if other(p)))
    }

    fn commit(&self, st: &Stmt) -> bool {
        matches!(st, Stmt::Expr(Expr::Builtin { id, receiver: None, args, .. })
            if *id == ids::DATABASE_COMMIT_1 && args.is_empty())
    }

    /// The code around the table of G5: at most one table extension whose OnModify raises for a name, at most one subscriber
    /// of OnBeforeModifyEvent that raises for a name, nothing else.
    pub(super) fn modify_table_extras(&self, table: usize) -> bool {
        let engine = self.engine();
        let Some(t) = engine.program.objects[table].table.as_ref() else {
            return false;
        };
        let guarded_raise = |s: Site, body: &[&Stmt]| {
            matches!(body, [Stmt::If(cond, then, otherwise)]
                if otherwise.is_empty()
                    && self.first_outside_key(table).is_some()
                    && self.eq_term(s, cond, self.first_outside_key(table))
                    && matches!(code(then).as_slice(), [l, e] if self.log_call(s, l) && self.raises_error(s, e)))
        };
        let ext_ok = t.extensions.len() <= 1
            && t.extensions.iter().all(|e| {
                let ext = &engine.program.objects[*e];
                matches!(ext.routines.as_slice(), [r]
                if r.is_trigger && r.field.is_none() && r.name.eq_ignore_ascii_case("onmodify") && r.params == 0 && {
                    let s = Site { table, owner: *e, r };
                    self.locals_are(s, false)
                        && guarded_raise(s, &Self::trigger_code(r))
                })
            });
        let events = &engine.events;
        let subs: Vec<_> = events.subscribers.iter().filter(|((o, _), _)| *o == table).collect();
        let sub_ok = !events.missing.keys().any(|(o, _)| *o == table)
            && match subs.as_slice() {
                [] => true,
                [((_, event), list)] => {
                    event == "onbeforemodifyevent"
                        && matches!(list.as_slice(), [sub] if !sub.manual && sub.element.is_empty() && {
                            let o = &engine.program.objects[sub.object];
                            o.routines.get(sub.routine).is_some_and(|r| {
                                let s = Site { table, owner: sub.object, r };
                                o.kind == ObjKind::Codeunit
                                    && r.params == 3
                                    && matches!(r.locals.get(1).map(|l| &l.ty), Some(RtType::Record(t, _)) if *t as usize == table)
                                    && matches!(r.locals.get(2).map(|l| &l.ty), Some(RtType::Boolean))
                                    && self.locals_are(s, false)
                                    && guarded_raise(s, &Self::trigger_code(r))
                            })
                        })
                }
                _ => false,
            };
        ext_ok && sub_ok
    }
}
