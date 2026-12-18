//! Whether the code of the row triggers of a long list page leaves the walk of `Last` alone (`long_view_code.rs`, assumption
//! `last-long-list-code`). The cells of corpus PR 2357 measure which triggers run, and in which order, when `Last` reads the rows
//! after the first window: what a trigger body computes is the code running (the interpreter), and does not change that walk.
//! A body that moves Rec, writes the database, raises a dialog or an error, drives a page or leaves the interpreter's own code
//! would change the rows or the order the walk reads, and no cell has one: such a trigger keeps main's answer. The cells' bodies
//! only add to a log (corpus-pr2357:"PNL LC Log"/Add), so a body that assigns a field of Rec, calls a method of any record
//! variable but the reads above on Rec, or leaves what the cells' bodies do (a log, List and Dictionary, text and number functions)
//! keeps main's answer too. Entry point: `triggers_keep_rows`.

use crate::Engine;
use al_builtins::builtin_id::BuiltinId;
use al_ir::{Arg, Expr, Place, Stmt};
use std::collections::HashSet;

/// What a body may call on the page's own Rec and xRec: reads of the record and of its table that leave Rec where it is. Not
/// CalcFields and CalcSums (a FlowField computed on the row the walk reads: no cell has one).
const REC_READS: &[&str] = &[
    "FieldCaption",
    "FieldName",
    "FieldNo",
    "GetFilter",
    "GetFilters",
    "HasFilter",
    "IsTemporary",
    "RecordId",
    "TableCaption",
    "TableName",
];

/// What a body may call besides the reads of `effects::plain_builtin`: a collection's methods (the log of the cells is a List)
/// and the text functions every page trigger uses.
const MORE_SYSTEM: &[&str] = &[
    "CopyStr",
    "LowerCase",
    "Max",
    "Min",
    "StrLen",
    "StrSubstNo",
    "UpperCase",
];

/// Whether every routine of `triggers` (object, routine), and every routine they can reach, runs only code that keeps Rec where it
/// is and writes no row: the calls of Record methods that read, of lists, dictionaries and the reads of
/// `effects::plain_builtin`, calls of other routines (checked the same way, the subscribers of an event they publish too), and
/// assignments to anything but Rec or xRec as a whole. `base` is the page whose Rec the routines of a page extension share.
pub(super) fn triggers_keep_rows(engine: &Engine, base: usize, triggers: &[(usize, usize)]) -> bool {
    let mut walk = Walk {
        engine,
        base,
        seen: HashSet::new(),
    };
    triggers.iter().all(|&(object, routine)| walk.routine(object, routine))
}

struct Walk<'a> {
    engine: &'a Engine,
    base: usize,
    seen: HashSet<(usize, usize)>,
}

impl Walk<'_> {
    fn routine(&mut self, object: usize, routine: usize) -> bool {
        if !self.seen.insert((object, routine)) {
            return true;
        }
        let Some(r) = self
            .engine
            .program
            .objects
            .get(object)
            .and_then(|o| o.routines.get(routine))
        else {
            return false;
        };
        let body = r.body.stmts();
        let mut ok = self.places(body, object);
        let mut calls = Vec::new();
        al_ir::types::for_each_expr_post(body, &mut |e| ok &= self.expr(e, object, &mut calls));
        ok && calls.into_iter().all(|(o, r)| self.callee(o, r))
    }

    /// A routine a body calls, and the subscribers of the event it publishes.
    fn callee(&mut self, object: usize, routine: usize) -> bool {
        let subscribers = self
            .engine
            .events
            .publishers
            .get(&(object, routine))
            .and_then(|p| self.engine.events.subscribers_at(p.object, &p.event))
            .map(|subs| subs.iter().map(|s| (s.object, s.routine)).collect::<Vec<_>>())
            .unwrap_or_default();
        self.routine(object, routine) && subscribers.into_iter().all(|(o, r)| self.routine(o, r))
    }

    /// The places the statements assign to or loop over: none is Rec or xRec as a whole.
    fn places(&self, body: &[Stmt], object: usize) -> bool {
        body.iter().all(|s| match s {
            Stmt::Assign(p, _) => !self.whole_rec(p, object) && !self.field_of_rec(p, object),
            Stmt::For { var, body, .. } | Stmt::Foreach { var, body, .. } => {
                !self.whole_rec(var, object) && self.places(body, object)
            }
            Stmt::If(_, a, b) => self.places(a, object) && self.places(b, object),
            Stmt::While(_, b) | Stmt::Repeat(b, _) | Stmt::AssertError(b) => self.places(b, object),
            Stmt::Case {
                branches, otherwise, ..
            } => branches.iter().all(|(_, b)| self.places(b, object)) && self.places(otherwise, object),
            _ => true,
        })
    }

    fn expr(&self, e: &Expr, object: usize, calls: &mut Vec<(usize, usize)>) -> bool {
        match e {
            Expr::Const(_)
            | Expr::Load(_)
            | Expr::Unary(..)
            | Expr::Binary(..)
            | Expr::In(..)
            | Expr::Ternary(..)
            | Expr::Convert(..)
            | Expr::FieldOf(..)
            | Expr::CharAt(..)
            | Expr::BaseInstance => true,
            Expr::Call {
                object: o,
                routine,
                args,
                ..
            } => {
                calls.push((*o, *routine));
                self.args_keep_rec(args, object)
            }
            Expr::Builtin { id, receiver, args, .. } => self.builtin(*id, receiver.as_deref(), args, object),
            _ => false,
        }
    }

    fn builtin(&self, id: BuiltinId, receiver: Option<&Arg>, args: &[Arg], object: usize) -> bool {
        let id = id.written_base();
        let (class, _) = id.name().split_once('.').unwrap_or(("", id.name()));
        let method = id.method();
        let allowed = crate::effects::plain_builtin(id)
            || matches!(class, "List" | "Dictionary")
            || (class == "System" && MORE_SYSTEM.contains(&method));
        let on_rec = receiver.is_some_and(|r| self.arg_is_rec(r, object));
        // A method of a record variable is allowed on Rec and xRec, and only the reads of `REC_READS`: the cells' bodies call none.
        let record_ok = class != "Record" || (on_rec && REC_READS.contains(&method));
        allowed && self.args_keep_rec(args, object) && record_ok && (!on_rec || class == "Record")
    }

    /// No argument hands Rec or xRec on by reference.
    fn args_keep_rec(&self, args: &[Arg], object: usize) -> bool {
        args.iter()
            .all(|a| !matches!(a, Arg::Ref(p) if self.whole_rec(p, object)))
    }

    fn arg_is_rec(&self, a: &Arg, object: usize) -> bool {
        match a {
            Arg::Ref(p) | Arg::Value(Expr::Load(p)) => self.whole_rec(p, object),
            Arg::Value(_) => false,
        }
    }

    /// Whether `p` is a field of the page's Rec or xRec (`Rec.Name := ..`).
    fn field_of_rec(&self, p: &Place, object: usize) -> bool {
        match p {
            Place::Field(inner, _) => self.whole_rec(inner, object) || self.field_of_rec(inner, object),
            Place::Index(inner, _) => self.field_of_rec(inner, object),
            _ => false,
        }
    }

    /// Whether `p` is the page's Rec or xRec as a whole (a page extension names them as globals of its own or of the page).
    fn whole_rec(&self, p: &Place, object: usize) -> bool {
        let is_rec = |o: usize, slot: usize| {
            self.engine.program.objects[o].globals.get(slot).is_some_and(|g| {
                matches!(g.ty, al_builtins::value::RtType::Record(..))
                    && (g.name.eq_ignore_ascii_case("Rec") || g.name.eq_ignore_ascii_case("xRec"))
            })
        };
        match p {
            Place::Global(slot) => is_rec(object, *slot),
            Place::BaseGlobal(slot) => is_rec(self.base, *slot),
            _ => false,
        }
    }
}
