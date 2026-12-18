//! The check of the body of a Card action before the landing rule serves it (`card_action_landing.rs`): statement by
//! statement, on the lowered IR, the body must be what the cells of corpus PR 2058 at c322d074 ran
//! (tests/al-language/testpage/filters/HandedFilterCardLanding.al, `HCL`; HandedFilterSources.al:1562, `HFS`;
//! HandedFilterPageFacts.al:2709, `HPF`). A fact the body does not hold exactly keeps main's row. Each line of the gate reads
//! one fact of the cells:
//!
//! | fact of the cells | where the gate reads it | cell |
//! |---|---|---|
//! | the action belongs to the page itself | `action_body_measured`: a control owned by a page extension keeps main | none runs one |
//! | the record every record method acts on is Rec | `Walk::on_rec`: the receiver is Rec itself, or a `var` parameter or table procedure instance that is Rec, at any call depth | HCL:125-:215 |
//! | the methods: SetRange, SetFilter, FindFirst, FindLast, Get, Next, Modify | `Walk::builtin` ids | HCL:125-:215 |
//! | their arguments are literals | `literal`: a constant (or a conversion of one) | HCL:125-:215 |
//! | `Modify()` has no argument (RunTrigger false) | `args.is_empty()` | HCL:164-:185 |
//! | the table has no trigger, no extension, no subscriber of its events and no database-level event on Modify | `Session::table_runs_no_trigger`, `global_known_off` | table 62250 (HCL:38-:59) |
//! | the field assigned is a stored field of the table itself, outside the primary key, of type Text or Boolean, and gets a literal of that type | `Walk::measured_field`, `Walk::assign` | HCL:171 `Rec.Txt := 'M'`, :182 `Rec.Flag := true` |
//! | `CurrPage.Update(false)` | receiver CurrPage, argument `false` | HCL:161 |
//! | a call runs the body that is written: no event publisher (its subscribers run) | `Walk::call` refuses a routine with an event attribute | none |
//! | the RecordRef copy: a local RecordRef gets Rec with `GetTable`, FieldRef calls, then `SetTable` back into Rec | `Walk::loaded`: `SetTable(Rec)` needs a local RecordRef that `GetTable(Rec)` filled earlier in the same routine, with no Rec method or call between | HFS:436-:454 `Apply` |
//! | the observer: `Format`, `Dictionary.Set`, `RecordRef.Field`, `FieldRef.GetFilter`, calls of codeunit procedures | the walk follows every call to its body | HFS:113-:114, :218-:219 (`Spec.Apply(Rec)`, `Spec.Snap`) |
//!
//! Anything else keeps main's row: `Update(true)`, `SaveRecord`, `Insert`, `Delete`, `Rename`, `Reset`, `Codeunit.Run`, a method of
//! a record that is not Rec (a local, a by-value copy), `Modify(true)`, a table with code behind `Modify`, a whole-record
//! assignment, a key, FlowField, Option, Code or Integer field assigned, a field assigned from anything but a literal, a call of an
//! event publisher, a `SetTable` of a RecordRef that is a global or a parameter.
//!
//! A call by name inside the object runs on the same instance, so Rec is the same global. A variable that is not Rec may be
//! assigned what the walk accepts. The walk follows calls at any depth and ends a cycle at a call already seen (same routine,
//! same records that are Rec).

use super::*;
use al_builtins::builtin_id::BuiltinId;
use al_ir::{Arg, Const, Expr, Place, Stmt};

/// Which places of one routine are Rec: the global slots (the page's Rec, or the table's own Rec in a table procedure called on
/// Rec), the locals that are `var` parameters given Rec, and the slot of `CurrPage` in the page's own routines.
#[derive(Clone, PartialEq)]
struct Frame {
    /// The object whose routine runs.
    object: usize,
    globals: Vec<usize>,
    locals: u64,
    curr_page: Option<usize>,
    /// The parameters of the routine: the first locals.
    params: usize,
}

impl Frame {
    fn is_rec(&self, p: &Place) -> bool {
        match p {
            Place::Global(g) => self.globals.contains(g),
            Place::Local(i) => *i < 64 && self.locals >> i & 1 == 1,
            _ => false,
        }
    }
}

struct Walk<'a> {
    engine: &'a Engine,
    /// The routines checked or being checked, with the frame they were checked in.
    visited: Vec<(usize, usize, Frame)>,
    /// A `Modify` of Rec is in the body.
    modifies: bool,
    /// The table of Rec.
    table: usize,
    /// The local RecordRefs (bit per local) that `GetTable(Rec)` filled and nothing has changed since.
    loaded: u64,
}

/// A constant, or a conversion of one: what the cells pass to a record method and assign to a field.
fn literal(e: &Expr) -> bool {
    match e {
        Expr::Const(_) => true,
        Expr::Convert(_, x) => matches!(**x, Expr::Const(_)),
        _ => false,
    }
}

fn literal_arg(a: &Arg) -> bool {
    matches!(a, Arg::Value(e) if literal(e))
}

impl Walk<'_> {
    fn place(&mut self, p: &Place, f: &Frame) -> bool {
        match p {
            Place::Local(_) | Place::Global(_) => true,
            Place::Index(base, ix) => self.place(base, f) && ix.iter().all(|e| self.expr(e, f)),
            Place::Field(base, _) => self.place(base, f),
            _ => false,
        }
    }

    fn arg(&mut self, a: &Arg, f: &Frame) -> bool {
        match a {
            Arg::Value(e) => self.expr(e, f),
            Arg::Ref(p) => self.place(p, f),
        }
    }

    /// The argument is Rec itself, as a `var` argument or a value read of its place.
    fn rec_arg(a: &Arg, f: &Frame) -> bool {
        matches!(a, Arg::Ref(p) | Arg::Value(Expr::Load(p)) if f.is_rec(p))
    }

    fn on_rec(receiver: &Option<Box<Arg>>, f: &Frame) -> bool {
        receiver.as_deref().is_some_and(|a| Self::rec_arg(a, f))
    }

    fn stmts(&mut self, stmts: &[Stmt], f: &Frame) -> bool {
        stmts.iter().all(|s| match s {
            Stmt::Pos(_) | Stmt::Assume(_) | Stmt::TddMark(_) => true,
            Stmt::Expr(e) => self.expr(e, f),
            Stmt::If(c, a, b) => {
                if !self.expr(c, f) {
                    return false;
                }
                let before = self.loaded;
                let ok = self.stmts(a, f);
                let after_a = std::mem::replace(&mut self.loaded, before);
                let ok = ok && self.stmts(b, f);
                self.loaded &= after_a;
                ok
            }
            Stmt::Assign(target, value) => self.assign(target, value, f),
            Stmt::Exit(e) => e.as_ref().is_none_or(|e| self.expr(e, f)),
            Stmt::Case {
                scrutinee,
                branches,
                otherwise,
                ..
            } => {
                if !self.expr(scrutinee, f) {
                    return false;
                }
                let before = self.loaded;
                let mut after = before;
                let mut ok = true;
                for body in branches.iter().map(|(_, b)| b).chain([otherwise]) {
                    self.loaded = before;
                    ok = ok && self.stmts(body, f);
                    after &= self.loaded;
                }
                self.loaded = after;
                ok && branches
                    .iter()
                    .all(|(pats, _)| pats.iter().all(|p| matches!(p, al_ir::SetElem::One(Expr::Const(_)))))
            }
            Stmt::For { from, to, body, .. } => {
                if !(self.expr(from, f) && self.expr(to, f)) {
                    return false;
                }
                let before = self.loaded;
                let ok = self.stmts(body, f);
                self.loaded &= before;
                ok
            }
            _ => false,
        })
    }

    /// The constant a literal is, under a conversion.
    fn constant(e: &Expr) -> Option<&Const> {
        match e {
            Expr::Const(c) => Some(c),
            Expr::Convert(_, x) => Self::constant(x),
            _ => None,
        }
    }

    /// Field `pos` of Rec is one the cells assigned (HCL:171 `Txt`, :182 `Flag`): a stored field the table itself declares, outside
    /// the primary key, a Normal field (no FlowField, no FlowFilter), of type Text or Boolean, and `value` is a literal of that type.
    fn measured_field(&self, pos: usize, value: &Expr) -> bool {
        let Some(table) = self.engine.program.objects[self.table].table.as_ref() else {
            return false;
        };
        let Some(field) = table.fields.get(pos) else {
            return false;
        };
        field.declared_in == u32::try_from(self.table).ok()
            && field.stored
            && !field.flow_filter
            && field.calc.is_none()
            && !table.keys.first().is_some_and(|k| k.contains(&pos))
            && matches!(
                (&field.ty, Self::constant(value)),
                (al_builtins::value::RtType::Text(_), Some(Const::Text(_)))
                    | (al_builtins::value::RtType::Boolean, Some(Const::Boolean(_)))
            )
    }

    /// A field of Rec the cells assigned gets a literal (`measured_field`); a variable that is not Rec gets what the walk accepts
    /// (the observer's text, a FieldRef from `RecordRef.Field`). The whole of Rec, a field of another record and anything else keep
    /// main.
    fn assign(&mut self, target: &Place, value: &Expr, f: &Frame) -> bool {
        match target {
            Place::Field(base, pos) => {
                self.loaded = 0;
                f.is_rec(base) && literal(value) && self.measured_field(*pos, value)
            }
            Place::Local(_) | Place::Global(_) => !f.is_rec(target) && self.expr(value, f),
            _ => false,
        }
    }

    fn builtin(&mut self, id: &BuiltinId, receiver: &Option<Box<Arg>>, args: &[Arg], f: &Frame) -> bool {
        let rec_method = |ok: bool| ok && Self::on_rec(receiver, f);
        let name = id.name();
        if name.starts_with("Record.") {
            self.loaded = 0;
        }
        match name {
            "Record.SetRange#1" | "Record.SetFilter#1" | "Record.Get#1" => rec_method(args.iter().all(literal_arg)),
            "Record.FindFirst#1" | "Record.FindLast#1" | "Record.Next#1" => rec_method(args.is_empty()),
            "Record.Modify#1" => {
                let ok = rec_method(args.is_empty());
                self.modifies |= ok;
                ok
            }
            "Page.Update#1" => {
                let curr = receiver.as_deref().is_some_and(
                    |a| matches!(a, Arg::Ref(Place::Global(g)) | Arg::Value(Expr::Load(Place::Global(g))) if Some(*g) == f.curr_page),
                );
                curr && matches!(args, [Arg::Value(Expr::Const(Const::Boolean(false)))])
            }
            // The copy through a RecordRef: a local one is filled from Rec and written back to Rec (HFS:436-:454 `Apply`).
            "RecordRef.GetTable#1" | "RecordRef.SetTable#1" => {
                if !matches!(args, [a] if Self::rec_arg(a, f)) {
                    return false;
                }
                let local = match receiver.as_deref() {
                    Some(Arg::Ref(Place::Local(i)) | Arg::Value(Expr::Load(Place::Local(i))))
                        if *i >= f.params && *i < 64 =>
                    {
                        Some(*i)
                    }
                    _ => None,
                };
                if name == "RecordRef.GetTable#1" {
                    if let Some(i) = local {
                        self.loaded |= 1 << i;
                    }
                    receiver.as_deref().is_none_or(|r| self.arg(r, f))
                } else {
                    local.is_some_and(|i| self.loaded >> i & 1 == 1)
                }
            }
            "System.Format#1"
            | "Dictionary.Set#1"
            | "RecordRef.Field#1"
            | "RecordRef.Field#2"
            | "FieldRef.GetFilter#1"
            | "FieldRef.SetRange#1"
            | "FieldRef.SetFilter#1" => {
                args.iter().all(|a| self.arg(a, f)) && receiver.as_deref().is_none_or(|r| self.arg(r, f))
            }
            _ => false,
        }
    }

    fn expr(&mut self, e: &Expr, f: &Frame) -> bool {
        match e {
            Expr::Const(_) => true,
            Expr::Load(p) => self.place(p, f),
            Expr::Convert(_, x) => self.expr(x, f),
            Expr::Binary(_, a, b) => self.expr(a, f) && self.expr(b, f),
            Expr::Builtin { id, receiver, args, .. } => self.builtin(id, receiver, args, f),
            Expr::Call {
                object,
                routine,
                instance,
                args,
                try_call: false,
            } => self.call(*object, *routine, instance.as_deref(), args, f),
            _ => false,
        }
    }

    /// A call: the callee's body is checked with the records that are Rec there: the table's own Rec when it is called on Rec,
    /// and the `var` parameters given Rec.
    fn call(&mut self, object: usize, routine: usize, instance: Option<&Expr>, args: &[Arg], f: &Frame) -> bool {
        if !args.iter().all(|a| self.arg(a, f)) {
            return false;
        }
        let callee = &self.engine.program.objects[object];
        let r = &callee.routines[routine];
        // The subscribers of an event run when its publisher is called: no cell has one.
        if r.attributes.iter().any(|a| al_ir::is_event_attribute(&a.name)) {
            return false;
        }
        let mut globals = Vec::new();
        let mut curr_page = None;
        match instance {
            Some(Expr::Load(p)) if f.is_rec(p) => globals.extend(callee.rec_slot),
            Some(x) if !self.expr(x, f) => return false,
            // A call by name inside the object runs on the same instance: its globals are the caller's.
            None if object == f.object => {
                globals.clone_from(&f.globals);
                curr_page = f.curr_page;
            }
            _ => {}
        }
        let mut locals = 0u64;
        for (i, a) in args.iter().enumerate() {
            if i < 64 && r.by_var.get(i) == Some(&true) && matches!(a, Arg::Ref(p) if f.is_rec(p)) {
                locals |= 1 << i;
            }
        }
        let frame = Frame {
            object,
            globals,
            locals,
            curr_page,
            params: r.params,
        };
        if self
            .visited
            .iter()
            .any(|(o, rt, fr)| (*o, *rt) == (object, routine) && *fr == frame)
        {
            return true;
        }
        self.visited.push((object, routine, frame.clone()));
        let engine = self.engine;
        // What the callee leaves in a RecordRef is its own; the caller's copies are stale after it.
        self.loaded = 0;
        let ok = engine.program.objects[object].routines[routine]
            .body
            .read(|stmts| self.stmts(stmts, &frame));
        self.loaded = 0;
        ok
    }
}

impl Session {
    /// Whether the OnAction routine `r` of control `idx` of page `st` holds only what the cells ran (module header). A `Modify` in
    /// it also needs the table to run no code of its own: no trigger, no table extension, no subscriber of its events and no
    /// database-level event on Modify (`table_runs_no_trigger`, `global_known_off`).
    pub(super) fn action_body_measured(&self, st: &St, idx: usize, r: usize) -> bool {
        let engine = self.engine();
        let page = page_of(&engine, st);
        let own = st.borrow().object as usize;
        // An action a page extension adds: no cell runs one.
        if page.controls[idx].owner.is_some_and(|o| o != own) {
            return false;
        }
        let object = own;
        let Some(rec_slot) = engine.program.objects[object].rec_slot else {
            return false;
        };
        let frame = Frame {
            object,
            globals: vec![rec_slot],
            locals: 0,
            curr_page: Some(page.curr_page_slot),
            params: engine.program.objects[object].routines[r].params,
        };
        let table = self.page_rec(st).borrow().table as usize;
        let mut walk = Walk {
            engine: &engine,
            visited: vec![(object, r, frame.clone())],
            modifies: false,
            table,
            loaded: 0,
        };
        let measured = engine.program.objects[object].routines[r]
            .body
            .read(|stmts| walk.stmts(stmts, &frame));
        if !measured {
            return false;
        }
        if !walk.modifies {
            return true;
        }
        let rec = self.page_rec(st);
        self.table_runs_no_trigger(table)
            && self
                .table(&rec)
                .is_ok_and(|t| self.global_known_off(&t, crate::globaltriggers::GlobalOp::Modify))
    }
}
