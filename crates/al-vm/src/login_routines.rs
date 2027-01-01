//! What the code of a login is and names, for a login whose data al-testrun `runtime/login_settled.rs` compares (al-runner
//! issue 12677, assumption `partner-login-isolated-storage`): the apps whose code, objects or fields it met, the tables and
//! objects its routines hold, and whether a routine it ran reads SystemRowVersion.
//!
//! - An app installed after the app of the login was not there when that app was published, so al-testrun
//!   `runtime/login_later_apps.rs` does not settle a login that met one ([`Session::login_apps`]).
//! - The counter behind SystemRowVersion moves at each write of any session, so a login on BC finds another value than the
//!   logins here. A field read is no call, so the routine tells ([`reads_row_version`]): a static note, asked only while a
//!   login is watched. Counted as a read: the field of a record, also as an argument or a filter field, and SetView with a
//!   text that is not a constant or names the field. Field 0 of a RecordRef is noted where the FieldRef is made.
//!
//! Entry points: `Session::note_login_routine`, `Session::note_login_field`, `Session::note_login_opened`.

use crate::Session;
use crate::hostvalues::SYSTEM_ROW_VERSION;
use al_builtins::value::{LibraryValue, RtType};
use al_ir::{Arg, Const, Expr, Place};
use std::cell::RefCell;
use std::collections::BTreeSet;

/// The apps a watched login met and the objects it ran or opened.
#[derive(Default)]
pub(crate) struct Met {
    apps: RefCell<BTreeSet<u32>>,
    routines: RefCell<BTreeSet<(usize, usize)>>,
    opened: RefCell<BTreeSet<u32>>,
}

impl Met {
    pub(crate) fn clear(&self) {
        self.apps.borrow_mut().clear();
        self.routines.borrow_mut().clear();
        self.opened.borrow_mut().clear();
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
        let app = self.engine.program.objects[at.0].app;
        touched.met.apps.borrow_mut().insert(app);
        if reads_row_version(&self.engine, at) {
            touched.note_other();
        }
    }

    /// AL code makes a FieldRef on the field with the number `id`, which app `app` declares.
    pub(crate) fn note_login_field(&self, id: u32, app: u32) {
        let touched = &self.events.event_stats.login_touched;
        if touched.watched() {
            touched.met.apps.borrow_mut().insert(app);
            if id == SYSTEM_ROW_VERSION {
                touched.note_other();
            }
        }
    }

    /// AL code opened `lib`, a RecordRef, on a table by number.
    pub(crate) fn note_login_opened(&self, lib: &RefCell<LibraryValue>) {
        let touched = &self.events.event_stats.login_touched;
        if !touched.watched() {
            return;
        }
        if let LibraryValue::RecordRef(rec) = &*lib.borrow() {
            let table = rec.borrow().table;
            let app = self.engine.program.objects[table as usize].app;
            touched.met.apps.borrow_mut().insert(app);
            touched.met.opened.borrow_mut().insert(table);
        }
    }

    /// The apps whose code ran in this session's login, or whose tables or fields it asked for by number.
    pub fn login_apps(&self) -> BTreeSet<u32> {
        self.events.event_stats.login_touched.met.apps.borrow().clone()
    }

    /// The tables (object indices) this session's login can have read: those of a record variable of a routine it ran or of
    /// that routine's object, and those it opened by number.
    pub fn login_tables(&self) -> BTreeSet<u32> {
        let met = &self.events.event_stats.login_touched.met;
        let mut tables = met.opened.borrow().clone();
        for &(o, r) in met.routines.borrow().iter() {
            let object = &self.engine.program.objects[o];
            for slot in object.globals.iter().chain(&object.routines[r].locals) {
                tables.extend(record_table(&slot.ty));
            }
        }
        tables
    }
}

/// The table of a record, or of the elements of an array of records.
fn record_table(ty: &RtType) -> Option<u32> {
    match ty {
        RtType::Record(t, _) => Some(*t),
        RtType::Array(_, el) => record_table(el),
        _ => None,
    }
}

/// Whether routine `at` names SystemRowVersion of a record (module header). A field of a record whose table is not known here
/// counts.
fn reads_row_version(engine: &crate::Engine, at: (usize, usize)) -> bool {
    let program = &engine.program;
    let version = |ty: Option<&RtType>, pos: usize| {
        let Some(RtType::Record(t, _)) = ty else {
            return true;
        };
        let fields = program.objects[*t as usize].table.as_ref().map(|t| &t.fields);
        fields.is_none_or(|f| f.get(pos).is_none_or(|f| f.id == SYSTEM_ROW_VERSION))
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
            Expr::Call { args, .. } | Expr::InterfaceCall { args, .. } | Expr::DotNet { args, .. } => args.iter().any(arg),
            Expr::Builtin { id, receiver, args, .. } => {
                let on = receiver.as_deref().and_then(|r| match r {
                    Arg::Ref(p) => engine.place_ty(p, at).cloned(),
                    Arg::Value(e) => ty_of(e),
                });
                let field = |a: &Arg| {
                    matches!(a, Arg::Value(Expr::Const(Const::FieldPos(pos))) if version(on.as_ref(), *pos as usize))
                };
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
    !["rowversion", "timestamp", "field0"].iter().any(|name| text.contains(name))
}
