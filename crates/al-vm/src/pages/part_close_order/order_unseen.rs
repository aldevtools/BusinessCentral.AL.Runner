//! Whether AL code can see in which order the parts of a page close, when all of them are instances of one part page.
//! Entry point: `Session::part_order_unseen`.
//!
//! The rule: the instances run the same close code, one after the other. When nothing that code reads or writes belongs to
//! one instance, every order gives the same run, so the order rests on no assumption. The close code of a page is its
//! OnQueryClosePage and OnClosePage, those of its page extensions, and the subscribers of its two close events.
//!
//! The check is an allow list over the lowered bodies: a body passes only when it consists of the statements, expressions
//! and places named here. Everything else can be seen: Rec, xRec, CurrPage, a variable of the page, a record parameter, a
//! database call, a dialog, a procedure that is not followed. A followed procedure is one of the running object itself or
//! of a SingleInstance codeunit, without an attribute (an event publisher, a TryFunction) and without recursion.
//! The answer depends on the program alone, so it is worked out once per page (`Engine::derived`).

use super::super::{St, page_of};
use crate::{Engine, Session};
use al_builtins::builtin_id::ids;
use al_builtins::value::RtType;
use al_ir::{Arg, BinOp, Expr, ObjKind, Place, Routine, Stmt, UnOp};
use std::collections::HashMap;
use std::sync::{Mutex, PoisonError};

/// The answer per part page (object index).
#[derive(Default)]
struct Unseen(Mutex<HashMap<usize, bool>>);

impl Session {
    /// All `parts` are instances of one part page whose close code cannot tell one instance from another.
    pub(super) fn part_order_unseen(&self, parts: &[St]) -> bool {
        let [first, rest @ ..] = parts else {
            return true;
        };
        let page = first.borrow().object;
        if rest.iter().any(|part| part.borrow().object != page) {
            return false;
        }
        let engine = self.engine();
        let answers = engine.derived(Unseen::default);
        let mut answers = answers.0.lock().unwrap_or_else(PoisonError::into_inner);
        *answers
            .entry(page as usize)
            .or_insert_with(|| close_code_unseen(&engine, first))
    }
}

fn close_code_unseen(engine: &Engine, part: &St) -> bool {
    let object = part.borrow().object as usize;
    let page = page_of(engine, part);
    let closes = |name: &str| matches!(name, "onqueryclosepage" | "onclosepage");
    let own = page
        .triggers
        .iter()
        .filter(|(n, _)| closes(n))
        .map(|(_, r)| (object, *r));
    let extensions = page
        .ext_triggers
        .iter()
        .filter(|(n, _, _)| closes(n))
        .map(|(_, extension, r)| (*extension, *r));
    let events = ["onqueryclosepageevent", "onclosepageevent"];
    let subscribers = events
        .iter()
        .filter_map(|event| engine.events.subscribers_at(object, event))
        .flatten()
        .map(|s| (s.object, s.routine));
    let all_known = !events
        .iter()
        .any(|event| engine.events.missing.contains_key(&(object, event.to_string())));
    all_known
        && own
            .chain(extensions)
            .chain(subscribers)
            .all(|(object, routine)| Code::new(engine, object, routine, &[]).unseen())
}

/// One routine whose body is checked.
struct Code<'a> {
    engine: &'a Engine,
    object: usize,
    routine: &'a Routine,
    /// This routine and those that called it, as (object, routine).
    running: Vec<(usize, usize)>,
}

impl<'a> Code<'a> {
    fn new(engine: &'a Engine, object: usize, routine: usize, callers: &[(usize, usize)]) -> Code<'a> {
        let mut running = callers.to_vec();
        running.push((object, routine));
        Code {
            engine,
            object,
            routine: &engine.program.objects[object].routines[routine],
            running,
        }
    }

    fn unseen(&self) -> bool {
        !self.routine.has_with && self.routine.body.read(|body| body.iter().all(|s| self.stmt(s)))
    }

    fn stmt(&self, s: &Stmt) -> bool {
        match s {
            Stmt::Pos(_) | Stmt::Exit(None) => true,
            Stmt::Assign(place, value) => self.place(place) && self.expr(value),
            Stmt::Expr(e) | Stmt::Exit(Some(e)) => self.expr(e),
            Stmt::If(condition, then, other) => self.expr(condition) && then.iter().chain(other).all(|s| self.stmt(s)),
            _ => false,
        }
    }

    fn expr(&self, e: &Expr) -> bool {
        match e {
            Expr::Const(_) => true,
            Expr::Load(place) => self.place(place),
            Expr::Convert(ty, value) => plain(ty) && self.expr(value),
            Expr::Unary(UnOp::Not, value) => self.expr(value),
            Expr::Binary(BinOp::Add | BinOp::And | BinOp::Or | BinOp::Eq | BinOp::Ne, a, b) => {
                self.expr(a) && self.expr(b)
            }
            Expr::Builtin {
                id: ids::SYSTEM_FORMAT_1,
                receiver: None,
                args,
                ..
            } => self.args(args),
            Expr::Call {
                object,
                routine,
                instance,
                args,
                try_call: false,
            } => self.args(args) && self.followed(*object, *routine, instance.as_deref()),
            _ => false,
        }
    }

    fn args(&self, args: &[Arg]) -> bool {
        args.iter().all(|a| match a {
            Arg::Value(e) => self.expr(e),
            Arg::Ref(place) => self.place(place),
        })
    }

    /// The call runs on the running instance or on a SingleInstance codeunit in a variable, and the called body passes too.
    fn followed(&self, object: usize, routine: usize, instance: Option<&Expr>) -> bool {
        let receiver = match instance {
            None => object == self.object,
            Some(Expr::Load(Place::Local(_) | Place::Global(_))) => self.single_instance(object),
            Some(_) => false,
        };
        receiver && !self.running.contains(&(object, routine)) && {
            let callee = Code::new(self.engine, object, routine, &self.running);
            callee.routine.attributes.is_empty() && callee.unseen()
        }
    }

    /// A plain value in a variable that no instance of the page owns: a local or a parameter, or a global of a
    /// SingleInstance codeunit.
    fn place(&self, place: &Place) -> bool {
        match place {
            Place::Local(l) => self.routine.locals.get(*l).is_some_and(|slot| plain(&slot.ty)),
            Place::Global(g) => {
                let globals = &self.engine.program.objects[self.object].globals;
                self.single_instance(self.object) && globals.get(*g).is_some_and(|slot| plain(&slot.ty))
            }
            _ => false,
        }
    }

    fn single_instance(&self, object: usize) -> bool {
        self.engine.program.objects[object].is_kind(ObjKind::Codeunit)
            && self.engine.object_facts[object].single_instance
    }
}

/// The types whose value holds no record, page or other object.
fn plain(ty: &RtType) -> bool {
    matches!(
        ty,
        RtType::Boolean | RtType::Integer | RtType::Text(_) | RtType::Code(_) | RtType::Option(_) | RtType::Enum(_)
    )
}
