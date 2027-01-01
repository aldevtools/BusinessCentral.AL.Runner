//! What a login met, for a login whose data al-testrun `runtime/login_settled.rs` compares (al-runner issue 12677, assumption
//! `partner-login-isolated-storage`): the apps whose code, tables or fields it met, the tables it used, and whether it read
//! SystemRowVersion.
//!
//! - An app installed after the app of the login was not there when that app was published, so al-testrun
//!   `runtime/login_later_apps.rs` does not settle a login that met one ([`Session::login_apps`], [`Session::login_tables`]).
//!   Noted where the program does it: each routine entered (`Session::note_routine`), each codeunit run (`note_entered`),
//!   each record operation and indirect read (`note_table`, `note_indirect_read`), and each table or field named by a number
//!   or a text (RecordRef.Open and Field, Evaluate into a RecordId).
//! - The counter behind SystemRowVersion moves at each write of any session, so a login on BC finds another value than the
//!   logins here. A field read is no call, so the routine tells ([`reads_row_version`]): a static note, asked only while a
//!   login is watched. Counted as a read: the field of a record, also as an argument or a filter field, a FlowField over it,
//!   and SetView with a text that is not a constant or names the field. A FieldRef on such a field is noted where it is made.
//!
//! Entry points: `Session::note_login_routine`, `Session::note_login_object`, `Session::note_login_table`,
//! `Session::note_login_field`.

use crate::Session;
use crate::hostvalues::SYSTEM_ROW_VERSION;
use al_builtins::value::RtType;
use al_data::TableDef;
use al_ir::{Arg, Const, Expr, Place, Program};
use std::cell::RefCell;
use std::collections::BTreeSet;

/// What a watched login met.
#[derive(Default)]
pub(crate) struct Met {
    apps: RefCell<BTreeSet<u32>>,
    routines: RefCell<BTreeSet<(usize, usize)>>,
    tables: RefCell<BTreeSet<u32>>,
}

impl Met {
    pub(crate) fn clear(&self) {
        self.apps.borrow_mut().clear();
        self.routines.borrow_mut().clear();
        self.tables.borrow_mut().clear();
    }
}

impl Session {
    /// A call enters routine `routine` of `object`.
    #[inline]
    pub(crate) fn note_login_routine(&self, object: usize, routine: usize) {
        if self.events.event_stats.login_touched.watched() {
            self.meet_routine((object, routine));
        }
    }

    #[cold]
    fn meet_routine(&self, at: (usize, usize)) {
        let touched = &self.events.event_stats.login_touched;
        if !touched.met.routines.borrow_mut().insert(at) {
            return;
        }
        self.note_login_object(at.0);
        if reads_row_version(&self.engine, at) {
            touched.note_other();
        }
    }

    /// The login runs or names `object`.
    #[inline]
    pub(crate) fn note_login_object(&self, object: usize) {
        let touched = &self.events.event_stats.login_touched;
        if touched.watched() {
            let app = self.engine.program.objects[object].app;
            touched.met.apps.borrow_mut().insert(app);
        }
    }

    /// The login uses or names table `table` (an object index).
    #[inline]
    pub(crate) fn note_login_table(&self, table: u32) {
        let touched = &self.events.event_stats.login_touched;
        if touched.watched() {
            self.note_login_object(table as usize);
            touched.met.tables.borrow_mut().insert(table);
        }
    }

    /// AL code makes a FieldRef on field `pos` of `t`.
    pub(crate) fn note_login_field(&self, t: &TableDef, pos: usize) {
        let touched = &self.events.event_stats.login_touched;
        if touched.watched() {
            touched.met.apps.borrow_mut().insert(self.field_app(t, pos));
            if matches!(t.fields[pos].ty, RtType::Enum(_)) {
                touched.note_declared();
            }
            if is_row_version(&self.engine.program, t.object, pos) {
                touched.note_other();
            }
        }
    }

    /// The apps whose code ran in this session's login, or whose tables or fields it met.
    pub fn login_apps(&self) -> BTreeSet<u32> {
        self.events.event_stats.login_touched.met.apps.borrow().clone()
    }

    /// The tables (object indices) this session's login used.
    pub fn login_tables(&self) -> BTreeSet<u32> {
        self.events.event_stats.login_touched.met.tables.borrow().clone()
    }
}

/// Whether field `pos` of `table` is SystemRowVersion or a FlowField over it. A field not known here counts.
fn is_row_version(program: &Program, table: u32, pos: usize) -> bool {
    let field = |table: usize, pos: usize| program.objects[table].table.as_ref()?.fields.get(pos);
    let Some(f) = field(table as usize, pos) else {
        return true;
    };
    let over = (f.calc.as_ref()).and_then(|calc| field(calc.table, calc.field?));
    f.id == SYSTEM_ROW_VERSION || over.is_some_and(|source| source.id == SYSTEM_ROW_VERSION)
}

/// Whether routine `at` names SystemRowVersion of a record (module header). A field of a record whose table is not known here
/// counts.
fn reads_row_version(engine: &crate::Engine, at: (usize, usize)) -> bool {
    let program = &engine.program;
    let version = |ty: Option<&RtType>, pos: usize| match ty {
        Some(RtType::Record(t, _)) => is_row_version(program, *t, pos),
        _ => true,
    };
    let place = |p: &Place| matches!(p, Place::Field(base, pos) if version(engine.place_ty(base, at), *pos));
    let arg = |a: &Arg| matches!(a, Arg::Ref(p) if place(p));
    let ty_of = |e: &Expr| match e {
        Expr::Load(p) => engine.place_ty(p, at).cloned(),
        Expr::Call { object, routine, .. } => program.objects[*object].routines[*routine].ret.clone(),
        _ => None,
    };
    let mut found = false;
    al_ir::types::for_each_expr_post(&program.objects[at.0].routines[at.1].body, &mut |e| {
        found |= match e {
            Expr::Load(p) => place(p),
            Expr::FieldOf(base, pos) => version(ty_of(base).as_ref(), *pos),
            Expr::Call { args, .. } | Expr::InterfaceCall { args, .. } | Expr::DotNet { args, .. } => {
                args.iter().any(arg)
            }
            Expr::Builtin { id, receiver, args, .. } => {
                let on = receiver.as_deref().and_then(|r| match r {
                    Arg::Ref(p) => engine.place_ty(p, at).cloned(),
                    Arg::Value(e) => ty_of(e),
                });
                let field = |a: &Arg| matches!(a, Arg::Value(Expr::Const(Const::FieldPos(pos))) if version(on.as_ref(), *pos as usize));
                let view = id.written_base().method() == "SetView" && !args.iter().all(plain_view);
                view || args.iter().any(|a| arg(a) || field(a))
            }
            _ => false,
        };
    });
    found
}

/// Whether `a`, the argument of a SetView, is a constant text that does not name the field.
fn plain_view(a: &Arg) -> bool {
    let Arg::Value(e) = a else {
        return false;
    };
    let Expr::Const(Const::Text(text)) = e.unconverted() else {
        return false;
    };
    let text = text.to_string().to_ascii_lowercase();
    !["rowversion", "timestamp", "field0"]
        .iter()
        .any(|name| text.contains(name))
}
