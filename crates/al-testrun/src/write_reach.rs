//! The tables a static reach writes: the record writes, `Validate`s, `NavApp.LoadPackageData` calls and `RecordRef`
//! writes in the bodies of a routine and of everything it calls. Entry points: `tables_written`,
//! `tables_written_or_loaded`, `tables_changed_or_loaded`, `tables_validated`, `recordref_opens` (one body).

use al_builtins::value::RtType;
use al_ir::{Arg, Expr, Place, Stmt};
use al_sema::lower::Lowered;
use std::collections::BTreeSet;

/// What a reach does through a `RecordRef` ([`tables_written_or_loaded`]).
#[derive(Default)]
struct RecRefWrites {
    /// The tables a `RecordRef.Open` with a constant id or a `RecordRef.GetTable` of a stored record opens.
    opens: BTreeSet<u32>,
    /// A RecordRef whose table `opens` may not hold: every source other than those two (an `Open` with a table id known
    /// only at run time, `GetTable` of a Variant or of a place that is not a stored record variable, `Get(RecordId)`, an
    /// assignment to a RecordRef variable such as `R := RecId.GetRecord()` or `R := FieldRef.Record()`), and every write
    /// whose RecordRef is not a local variable of the reach (a parameter of the root, a global, a returned value).
    any_table: bool,
    /// An Insert, Modify, Rename, ModifyAll, Delete, DeleteAll or Truncate on a RecordRef.
    writes: bool,
}

/// The tables that code reachable from `routine` of `object` writes rows to: a record variable's
/// `Insert`, `Modify`, `Rename`, `ModifyAll` or `Validate`-free equivalents, found in the lowered
/// bodies of everything it calls (not of event subscribers). Temporary
/// records are left out. Writes through a `RecordRef` are counted only by [`tables_written_or_loaded`].
pub(crate) fn tables_written(lowered: &Lowered, object: usize, routine: usize) -> BTreeSet<u32> {
    tables_written_in(lowered, object, routine, (false, false))
}

/// [`tables_written`] and the tables a `NavApp.LoadPackageData` with a constant table id fills (al-runner issue 7359): what
/// a root that stopped or could not run leaves without the rows BC has. The order analyses of the install routines keep
/// [`tables_written`] (a load writes no SystemCreatedAt the corpus orders).
///
/// Also the tables a `RecordRef` can write when the reach writes through one (Insert, Modify, Rename or ModifyAll on a
/// RecordRef): each table a `RecordRef.Open` with a constant table id or a `RecordRef.GetTable` of a record not declared
/// temporary opens; when one `RecordRef.Open` takes a table id known only at run time, every table. Code that stopped
/// did not write what came after the stop, and the static reach is all that shows it (review of al-runner PR 8119, probes
/// n19d, n23).
pub(crate) fn tables_written_or_loaded(lowered: &Lowered, object: usize, routine: usize) -> BTreeSet<u32> {
    tables_written_in(lowered, object, routine, (true, false))
}

/// [`tables_written_or_loaded`] and the tables a record variable's `Delete` or `DeleteAll` in the reach deletes from: every
/// table whose rows the reach can change. For the mark of assumption `subscriber-publisher-by-id` on a bare-id install
/// subscriber (`install::assume_by_id_install_tables`).
pub(crate) fn tables_changed_or_loaded(lowered: &Lowered, object: usize, routine: usize) -> BTreeSet<u32> {
    tables_written_in(lowered, object, routine, (true, true))
}

/// The tables the `RecordRef`s of routine `r` of `o` can open, by its own body ([`RecRefWrites::opens`]), whether or not
/// they write; `None` when one can open a table `opens` may not hold ([`RecRefWrites::any_table`]; a write through a
/// parameter counts as one from outside, as for a root). For `runtime/table_reads.rs`.
pub(crate) fn recordref_opens(lowered: &Lowered, o: usize, r: usize) -> Option<BTreeSet<u32>> {
    let obj = &lowered.program.objects[o];
    let rt = &obj.routines[r];
    let (mut out, mut validated, mut recref) = (BTreeSet::new(), BTreeSet::new(), RecRefWrites::default());
    WriteWalk {
        locals: &rt.locals,
        root_params: rt.params,
        globals: &obj.globals,
        heads: lowered.program.objects.heads(),
        loads: true,
        deletes: false,
        out: &mut out,
        validated: &mut validated,
        recref: &mut recref,
    }
    .stmts(&rt.body);
    if recref.any_table { None } else { Some(recref.opens) }
}


/// The variable place `p` is or indexes into (`Local` or `Global`); `None` for a field and for the variable of another
/// object's instance (ADR-023: page and report extension code, which no install routine runs).
pub(crate) fn variable_of(p: &Place) -> Option<&Place> {
    match p {
        Place::Local(_) | Place::Global(_) => Some(p),
        Place::Index(inner, _) => variable_of(inner),
        Place::Field(..) | Place::BaseGlobal(_) | Place::ExtGlobal(..) | Place::RecGlobal(..) => None,
    }
}

/// The table of the record variable place `p` is, among `locals` and `globals`, and whether it is declared temporary.
pub(crate) fn record_variable(locals: &[al_ir::Slot], globals: &[al_ir::Slot], p: &Place) -> Option<(u32, bool)> {
    let ty = match variable_of(p)? {
        Place::Local(i) => &locals.get(*i)?.ty,
        Place::Global(i) => &globals.get(*i)?.ty,
        _ => return None,
    };
    match ty {
        RtType::Record(t, temporary) => Some((*t, *temporary)),
        _ => None,
    }
}

/// The table of the record variable (not declared temporary) place `p` is, among `locals` and `globals`.
pub(crate) fn record_table(locals: &[al_ir::Slot], globals: &[al_ir::Slot], p: &Place) -> Option<u32> {
    record_variable(locals, globals, p).and_then(|(t, temporary)| (!temporary).then_some(t))
}

/// The record methods [`tables_written`] counts as writes; `Delete` and `DeleteAll` too when `deletes`.
pub(crate) fn is_record_write(method: &str, deletes: bool) -> bool {
    matches!(method, "Insert" | "Modify" | "Rename" | "ModifyAll")
        || (deletes && matches!(method, "Delete" | "DeleteAll" | "Truncate"))
}

/// The walk of [`tables_written_in`] over one routine body.
struct WriteWalk<'a> {
    locals: &'a [al_ir::Slot],
    /// The parameters of the routine when it is the root of the walk (they come from outside the reach), else 0.
    root_params: usize,
    globals: &'a [al_ir::Slot],
    heads: &'a [al_ir::ObjectHead],
    loads: bool,
    /// A record variable's `Delete` and `DeleteAll` count too ([`tables_changed_or_loaded`]).
    deletes: bool,
    out: &'a mut BTreeSet<u32>,
    /// The tables of a record variable's `Validate` (not a write; it runs the OnValidate triggers of the table).
    validated: &'a mut BTreeSet<u32>,
    recref: &'a mut RecRefWrites,
}
impl WriteWalk<'_> {
    /// `NavApp.LoadPackageData(Database::X)` with a constant table id writes the rows of table X (al-runner issue 7359:
    /// a refused load leaves the table without the rows the app ships, as a stopped root's Insert does).
    fn package_data_table(&mut self, args: &[Arg]) {
        let Some(Arg::Value(Expr::Const(al_ir::Const::Integer(n)))) = args.first() else {
            return;
        };
        let found = self
            .heads
            .iter()
            .position(|o| o.kind == al_ir::ObjKind::Table && o.id.is_some_and(|id| i64::from(id) == i64::from(*n)));
        if let Some(t) = found {
            self.out.insert(t as u32);
        }
    }
    /// `RecordRef.Open`, `RecordRef.GetTable`, `RecordRef.Get` and the RecordRef writes on `receiver`, for
    /// [`RecRefWrites`].
    fn recordref(&mut self, method: &str, receiver: &Arg, args: &[Arg]) {
        match method {
            "Open" => match args.first() {
                Some(Arg::Value(Expr::Const(al_ir::Const::Integer(n)))) => {
                    let found = self.heads.iter().position(|o| {
                        o.kind == al_ir::ObjKind::Table && o.id.is_some_and(|id| i64::from(id) == i64::from(*n))
                    });
                    self.recref.opens.extend(found.map(|t| t as u32));
                }
                _ => self.recref.any_table = true,
            },
            "GetTable" => {
                let place = match args.first() {
                    Some(Arg::Ref(p) | Arg::Value(Expr::Load(p))) => Some(p),
                    _ => None,
                };
                match place.and_then(|p| self.record_of(p)) {
                    Some(t) => {
                        self.recref.opens.insert(t);
                    }
                    None => self.recref.any_table = true,
                }
            }
            "Get" | "GetTableVariant" => self.recref.any_table = true,
            "Insert" | "Modify" | "Rename" | "ModifyAll" | "Delete" | "DeleteAll" | "Truncate" => {
                self.recref.writes = true;
                let local = match receiver {
                    Arg::Ref(Place::Local(i)) | Arg::Value(Expr::Load(Place::Local(i))) => *i >= self.root_params,
                    _ => false,
                };
                if !local {
                    self.recref.any_table = true;
                }
            }
            _ => {}
        }
    }
    /// Whether place `p` is a RecordRef variable.
    fn is_recordref(&self, p: &Place) -> bool {
        let ty = match p {
            Place::Local(i) => self.locals.get(*i).map(|s| &s.ty),
            Place::Global(i) => self.globals.get(*i).map(|s| &s.ty),
            _ => None,
        };
        matches!(
            ty,
            Some(RtType::Library(al_builtins::library_kind::LibraryKind::RecordRef))
        )
    }
    fn record_of(&self, p: &Place) -> Option<u32> {
        record_table(self.locals, self.globals, p)
    }
    fn arg(&mut self, a: &Arg) {
        match a {
            Arg::Value(e) => self.expr(e),
            Arg::Ref(p) => self.place(p),
        }
    }
    fn place(&mut self, p: &Place) {
        match p {
            Place::Index(inner, idx) => {
                self.place(inner);
                idx.iter().for_each(|e| self.expr(e));
            }
            Place::Field(inner, _) => self.place(inner),
            _ => {}
        }
    }
    fn expr(&mut self, e: &Expr) {
        match e {
            Expr::Const(_)
            | Expr::BaseInstance
            | Expr::ThisInstance
            | Expr::Refused(_)
            | Expr::Fail { .. }
            | Expr::ControlAddInCall { .. } => {}
            Expr::TddStub { args, .. } => args.iter().for_each(|a| self.expr(a)),
            Expr::TddFit { inner, .. }
            | Expr::FitOrRefuse { inner, .. }
            | Expr::VarSectionValue(inner)
            | Expr::CompoundFieldValue(inner) => self.expr(inner),
            Expr::Load(p) => self.place(p),
            Expr::Unary(_, a) | Expr::Convert(_, a) | Expr::DotNetCoerce(_, a) | Expr::DotNetOperand(a, _) => {
                self.expr(a)
            }
            Expr::Binary(_, a, b) | Expr::CharAt(a, b) => {
                self.expr(a);
                self.expr(b);
            }
            Expr::In(a, set) => {
                self.expr(a);
                for s in set {
                    match s {
                        al_ir::SetElem::One(e) => self.expr(e),
                        al_ir::SetElem::Range(a, b) => {
                            a.iter().chain(b).for_each(|e| self.expr(e));
                        }
                    }
                }
            }
            Expr::Ternary(a, b, c) => {
                self.expr(a);
                self.expr(b);
                self.expr(c);
            }
            Expr::Call { instance, args, .. } => {
                instance.iter().for_each(|e| self.expr(e));
                args.iter().for_each(|a| self.arg(a));
            }
            Expr::InterfaceCall { receiver, args, .. } => {
                self.expr(receiver);
                args.iter().for_each(|a| self.arg(a));
            }
            Expr::InterfaceTest { value, .. } | Expr::EnumImpl { value, .. } => self.expr(value),
            Expr::Control { page, .. } => self.expr(page),
            Expr::QueryColumn { query, .. } => self.expr(query),
            Expr::FieldOf(base, _) => self.expr(base),
            Expr::DotNet { receiver, args, .. } => {
                receiver.iter().for_each(|e| self.expr(e));
                args.iter().for_each(|a| self.arg(a));
            }
            Expr::Builtin { id, receiver, args, .. } => {
                if self.loads && id.name() == "NavApp.LoadPackageData#1" {
                    self.package_data_table(args);
                }
                if let (true, Some(r), Some(rest)) = (self.loads, receiver, id.name().strip_prefix("RecordRef.")) {
                    self.recordref(rest.split('#').next().unwrap_or(""), r, args);
                }
                if let Some(r) = receiver {
                    if let Some(rest) = id.name().strip_prefix("Record.") {
                        let method = rest.split('#').next().unwrap_or("");
                        let place = match &**r {
                            Arg::Ref(p) => Some(p),
                            Arg::Value(Expr::Load(p)) => Some(p),
                            Arg::Value(_) => None,
                        };
                        if let Some(t) = place.and_then(|p| self.record_of(p)) {
                            if is_record_write(method, self.deletes) {
                                self.out.insert(t);
                            }
                        }
                        // A temporary record's Validate runs the triggers too, and they write real tables.
                        if let (true, Some(t)) = (
                            method == "Validate",
                            place
                                .and_then(|p| record_variable(self.locals, self.globals, p))
                                .map(|v| v.0),
                        ) {
                            self.validated.insert(t);
                        }
                    }
                    self.arg(r);
                }
                args.iter().for_each(|a| self.arg(a));
            }
        }
    }
    fn stmts(&mut self, body: &[Stmt]) {
        for s in body {
            match s {
                Stmt::Assign(p, e) => {
                    if self.loads && self.is_recordref(p) {
                        self.recref.any_table = true;
                    }
                    self.place(p);
                    self.expr(e);
                }
                Stmt::Expr(e) => self.expr(e),
                Stmt::If(c, a, b) => {
                    self.expr(c);
                    self.stmts(a);
                    self.stmts(b);
                }
                Stmt::While(c, b) | Stmt::Repeat(b, c) => {
                    self.expr(c);
                    self.stmts(b);
                }
                Stmt::For {
                    var, from, to, body, ..
                } => {
                    self.place(var);
                    self.expr(from);
                    self.expr(to);
                    self.stmts(body);
                }
                Stmt::Foreach { var, collection, body } => {
                    self.place(var);
                    self.expr(collection);
                    self.stmts(body);
                }
                Stmt::Case {
                    scrutinee,
                    branches,
                    otherwise,
                } => {
                    self.expr(scrutinee);
                    for (labels, b) in branches {
                        for l in labels {
                            match l {
                                al_ir::SetElem::One(e) => self.expr(e),
                                al_ir::SetElem::Range(a, b) => {
                                    a.iter().chain(b).for_each(|e| self.expr(e));
                                }
                            }
                        }
                        self.stmts(b);
                    }
                    self.stmts(otherwise);
                }
                Stmt::Exit(e) => e.iter().for_each(|e| self.expr(e)),
                Stmt::AssertError(b) => self.stmts(b),
                Stmt::Break | Stmt::Continue | Stmt::Pos(_) | Stmt::Assume(_) | Stmt::TddMark(_) => {}
            }
        }
    }
}

/// The tables the reach writes ([`tables_written`], [`tables_written_or_loaded`], [`tables_changed_or_loaded`] by
/// `(loads, deletes)`) and the tables of a record variable's `Validate` in it (run their OnValidate triggers; no row
/// changes).
fn write_reach(
    lowered: &Lowered,
    object: usize,
    routine: usize,
    (loads, deletes): (bool, bool),
) -> (BTreeSet<u32>, BTreeSet<u32>) {
    let mut out = BTreeSet::new();
    let mut validated = BTreeSet::new();
    let mut recref = RecRefWrites::default();
    let mut seen = BTreeSet::new();
    let mut stack = vec![(object, routine)];
    while let Some((o, r)) = stack.pop() {
        if !seen.insert((o, r)) {
            continue;
        }
        let obj = &lowered.program.objects[o];
        let rt = &obj.routines[r];
        WriteWalk {
            locals: &rt.locals,
            root_params: if (o, r) == (object, routine) { rt.params } else { 0 },
            globals: &obj.globals,
            heads: lowered.program.objects.heads(),
            loads,
            deletes,
            out: &mut out,
            validated: &mut validated,
            recref: &mut recref,
        }
        .stmts(&rt.body);
        lowered.calls_into(o, r, &mut stack);
    }
    if recref.writes {
        out.extend(recref.opens);
        if recref.any_table {
            let heads = lowered.program.objects.heads();
            out.extend(
                (0..heads.len())
                    .filter(|&t| heads[t].kind == al_ir::ObjKind::Table)
                    .map(|t| t as u32),
            );
        }
    }
    // Rows that event subscribers of those writes add are not counted: which of them run depends on
    // data (a subscriber that writes a table when something else is configured), and counting every
    // subscriber the tables could reach marks tables BC does not fill (measured: Dimension
    // Correction). A table only a subscriber fills stays unmarked (docs/probes-needed.md).
    (out, validated)
}

fn tables_written_in(lowered: &Lowered, object: usize, routine: usize, mode: (bool, bool)) -> BTreeSet<u32> {
    write_reach(lowered, object, routine, mode).0
}

/// The tables whose fields the reach `Validate`s through a record variable (not declared temporary): the OnValidate
/// triggers of those tables and their extensions run, whether or not the reach writes the table (ADR-083 amendment of
/// 2026-12-13, `install::written_over`).
pub(crate) fn tables_validated(lowered: &Lowered, object: usize, routine: usize) -> BTreeSet<u32> {
    write_reach(lowered, object, routine, (false, false)).1
}
