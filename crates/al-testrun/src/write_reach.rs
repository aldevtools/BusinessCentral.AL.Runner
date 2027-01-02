//! The tables a static reach writes: the record writes, `Validate`s, `NavApp.LoadPackageData` calls and `RecordRef`
//! writes in the bodies of a routine and of everything it calls. Entry points: `tables_written`,
//! `tables_written_or_loaded`, `tables_changed_or_loaded`, `recordref_opens` (one body), `WriteReach` (many roots at once).

use al_builtins::value::RtType;
use al_ir::{Arg, Expr, Place, Stmt};
use al_sema::lower::Lowered;
use std::collections::{BTreeMap, BTreeSet, HashMap};
use std::sync::{Arc, Mutex, PoisonError};

#[cfg(test)]
pub(crate) mod tests;

/// A routine: (object, routine).
type Routine = (usize, usize);

/// Which changes of a table's rows a question counts.
#[derive(Clone, Copy, PartialEq, Eq)]
pub(crate) enum Counted {
    /// [`tables_written`].
    Written,
    /// [`tables_written_or_loaded`].
    WrittenOrLoaded,
    /// [`tables_changed_or_loaded`].
    ChangedOrLoaded,
}

/// What the body of one routine does to the rows of tables, apart from what it calls.
#[derive(Default)]
struct BodyWrites {
    /// The tables of a record variable's writes (`is_record_write`, without the deletes).
    written: BTreeSet<u32>,
    /// The tables of a record variable's `Delete`, `DeleteAll` and `Truncate`.
    deleted: BTreeSet<u32>,
    /// The tables of a `NavApp.LoadPackageData` with a constant table id.
    loaded: BTreeSet<u32>,
    /// The tables of a record variable's `Validate` (not a write; it runs the OnValidate triggers of the table).
    validated: BTreeSet<u32>,
    recref: RecRefWrites,
    /// A `FilterGroup(n)` of a record or a `RecordRef` whose `n` is 1 or known only at run time.
    enters_group1: bool,
}

/// What a body does through a `RecordRef` ([`tables_written_or_loaded`]).
#[derive(Default)]
struct RecRefWrites {
    /// The tables a `RecordRef.Open` with a constant id or a `RecordRef.GetTable` of a stored record opens.
    opens: BTreeSet<u32>,
    /// A RecordRef whose table `opens` may not hold: every source other than those two (an `Open` with a table id known
    /// only at run time, `GetTable` of a Variant or of a place that is not a stored record variable, `Get(RecordId)`, an
    /// assignment to a RecordRef variable such as `R := RecId.GetRecord()` or `R := FieldRef.Record()`), and every write
    /// whose RecordRef is neither a local variable nor a parameter (a global, a returned value).
    any_table: bool,
    /// A write through a parameter of the routine: its RecordRef comes from outside the reach when the routine is a
    /// root of it, so it counts as `any_table` there and nowhere else.
    parameter: bool,
    /// An Insert, Modify, Rename, ModifyAll, Delete, DeleteAll or Truncate on a RecordRef.
    writes: bool,
}

/// The tables that code reachable from `routine` of `object` writes rows to: a record variable's
/// `Insert`, `Modify`, `Rename`, `ModifyAll` or `Validate`-free equivalents, found in the lowered
/// bodies of everything it calls (not of event subscribers). Temporary
/// records are left out. Writes through a `RecordRef` are counted only by [`tables_written_or_loaded`].
pub(crate) fn tables_written(lowered: &Lowered, object: usize, routine: usize) -> BTreeSet<u32> {
    tables_of_one(lowered, object, routine, Counted::Written)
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
    tables_of_one(lowered, object, routine, Counted::WrittenOrLoaded)
}

/// [`tables_written_or_loaded`] of the routines `roots` together, and the tables a record variable's `Delete` or
/// `DeleteAll` in their reach deletes from: every table whose rows the reach can change. For the mark of assumption
/// `subscriber-publisher-by-id` on a bare-id install subscriber (`install::assume_by_id_install_tables`).
pub(crate) fn tables_changed_or_loaded(
    lowered: &Lowered,
    bodies: &Bodies,
    roots: impl IntoIterator<Item = Routine>,
) -> BTreeSet<u32> {
    let mut reach = WriteReach::new(lowered, bodies);
    reach.grow(roots);
    reach.tables(Counted::ChangedOrLoaded)
}

/// Whether the own body of `routine` can set a filter in group 1, which the session keeps
/// (`partner_login::changes_more_than_storage`).
pub(crate) fn enters_group1(bodies: &Bodies, lowered: &Lowered, routine: Routine) -> bool {
    bodies.of(lowered, routine).enters_group1
}

/// The tables the `RecordRef`s of routine `r` of `o` can open, by its own body ([`RecRefWrites::opens`]), whether or not
/// they write; `None` when one can open a table `opens` may not hold ([`RecRefWrites::any_table`]; a write through a
/// parameter counts as one from outside, as for a root). For `runtime/table_reads.rs`.
pub(crate) fn recordref_opens(bodies: &Bodies, lowered: &Lowered, o: usize, r: usize) -> Option<BTreeSet<u32>> {
    let recref = &bodies.of(lowered, (o, r)).recref;
    (!recref.any_table && !recref.parameter).then(|| recref.opens.clone())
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

/// The walk of one routine body for its [`BodyWrites`].
struct WriteWalk<'a> {
    locals: &'a [al_ir::Slot],
    /// How many of `locals` are the parameters.
    params: usize,
    globals: &'a [al_ir::Slot],
    heads: &'a [al_ir::ObjectHead],
    own: BodyWrites,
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
            self.own.loaded.insert(t as u32);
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
                    self.own.recref.opens.extend(found.map(|t| t as u32));
                }
                _ => self.own.recref.any_table = true,
            },
            "GetTable" => {
                let place = match args.first() {
                    Some(Arg::Ref(p) | Arg::Value(Expr::Load(p))) => Some(p),
                    _ => None,
                };
                match place.and_then(|p| self.record_of(p)) {
                    Some(t) => {
                        self.own.recref.opens.insert(t);
                    }
                    None => self.own.recref.any_table = true,
                }
            }
            "Get" | "GetTableVariant" => self.own.recref.any_table = true,
            "Insert" | "Modify" | "Rename" | "ModifyAll" | "Delete" | "DeleteAll" | "Truncate" => {
                self.own.recref.writes = true;
                match receiver {
                    Arg::Ref(Place::Local(i)) | Arg::Value(Expr::Load(Place::Local(i))) => {
                        self.own.recref.parameter |= *i < self.params;
                    }
                    _ => self.own.recref.any_table = true,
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
            Expr::Const(_) | Expr::BaseInstance | Expr::ThisInstance | Expr::Refused(_) | Expr::Fail { .. } => {}
            Expr::TddStub { args, .. } | Expr::ControlAddInCall { args, .. } => args.iter().for_each(|a| self.expr(a)),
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
            Expr::IndexOf(a, _, idx) => {
                self.expr(a);
                idx.iter().for_each(|x| self.expr(x));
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
                if id.name() == "NavApp.LoadPackageData#1" {
                    self.package_data_table(args);
                }
                if matches!(id.name(), "Record.FilterGroup#1" | "RecordRef.FilterGroup#1") {
                    self.own.enters_group1 |= !matches!(args.first(),
                        Some(Arg::Value(Expr::Const(al_ir::Const::Integer(n)))) if i64::from(*n) != 1);
                }
                if let (Some(r), Some(rest)) = (receiver, id.name().strip_prefix("RecordRef.")) {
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
                            if is_record_write(method, false) {
                                self.own.written.insert(t);
                            } else if is_record_write(method, true) {
                                self.own.deleted.insert(t);
                            }
                        }
                        // A temporary record's Validate runs the triggers too, and they write real tables.
                        if let (true, Some(t)) = (
                            method == "Validate",
                            place
                                .and_then(|p| record_variable(self.locals, self.globals, p))
                                .map(|v| v.0),
                        ) {
                            self.own.validated.insert(t);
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
                    if self.is_recordref(p) {
                        self.own.recref.any_table = true;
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

/// The [`BodyWrites`] of the routines asked for, each body walked once. One for all questions of an engine
/// (`Engine::derived`), where the install code that could not run shares most of its reach.
#[derive(Default)]
pub(crate) struct Bodies(Mutex<HashMap<Routine, Arc<BodyWrites>>>);

impl Bodies {
    fn of(&self, lowered: &Lowered, at: Routine) -> Arc<BodyWrites> {
        let mut bodies = self.0.lock().unwrap_or_else(PoisonError::into_inner);
        let body = bodies.entry(at).or_insert_with(|| {
            let obj = &lowered.program.objects[at.0];
            let rt = &obj.routines[at.1];
            #[cfg(test)]
            tests::BODY_WALKS.with(|n| n.set(n.get() + 1));
            let mut walk = WriteWalk {
                locals: &rt.locals,
                params: rt.params,
                globals: &obj.globals,
                heads: lowered.program.objects.heads(),
                own: BodyWrites::default(),
            };
            walk.stmts(&rt.body);
            Arc::new(walk.own)
        });
        body.clone()
    }
}

/// What the reaches of several roots write together: the union of the answers for each root, from one walk that visits
/// each routine once. A record variable names its table wherever it is, so its writes are those of the routines
/// visited. A `RecordRef` write goes to the tables the reach of the same root opens (`RecRefWrites`), so
/// [`through_recordrefs`](Self::through_recordrefs) answers it per root.
pub(crate) struct WriteReach<'a> {
    lowered: &'a Lowered,
    bodies: &'a Bodies,
    roots: BTreeSet<Routine>,
    /// Each routine visited, with the routines it calls.
    calls: BTreeMap<Routine, Vec<Routine>>,
    /// The writes through a record variable and the package data loads; its `recref` stays empty.
    own: BodyWrites,
    /// The routines visited that write through a `RecordRef`.
    recref_writers: Vec<Routine>,
}

impl<'a> WriteReach<'a> {
    pub(crate) fn new(lowered: &'a Lowered, bodies: &'a Bodies) -> Self {
        WriteReach {
            lowered,
            bodies,
            roots: BTreeSet::new(),
            calls: BTreeMap::new(),
            own: BodyWrites::default(),
            recref_writers: Vec::new(),
        }
    }

    /// Adds the reach of each of `roots`.
    pub(crate) fn grow(&mut self, roots: impl IntoIterator<Item = Routine>) {
        let mut stack: Vec<Routine> = roots.into_iter().filter(|&r| self.roots.insert(r)).collect();
        while let Some(at) = stack.pop() {
            if self.calls.contains_key(&at) {
                continue;
            }
            let body = self.bodies.of(self.lowered, at);
            self.own.written.extend(&body.written);
            self.own.deleted.extend(&body.deleted);
            self.own.loaded.extend(&body.loaded);
            self.own.validated.extend(&body.validated);
            if body.recref.writes {
                self.recref_writers.push(at);
            }
            let mut calls = Vec::new();
            self.lowered.calls_into(at.0, at.1, &mut calls);
            stack.extend(&calls);
            self.calls.insert(at, calls);
        }
    }

    /// The tables the reach changes, as far as `counted` counts them.
    ///
    /// Rows that event subscribers of those writes add are not counted: which of them run depends on
    /// data (a subscriber that writes a table when something else is configured), and counting every
    /// subscriber the tables could reach marks tables BC does not fill (measured: Dimension
    /// Correction). A table only a subscriber fills stays unmarked (docs/probes-needed.md).
    pub(crate) fn tables(&self, counted: Counted) -> BTreeSet<u32> {
        let mut out = self.own.written.clone();
        if counted == Counted::Written {
            return out;
        }
        out.extend(&self.own.loaded);
        if counted == Counted::ChangedOrLoaded {
            out.extend(&self.own.deleted);
        }
        self.through_recordrefs(&mut out);
        out
    }

    /// The tables whose fields the reach `Validate`s through a record variable: the OnValidate triggers of those tables
    /// and their extensions run, whether or not the reach writes the table (ADR-083 amendment of 2026-12-13,
    /// `install::written_over`).
    pub(crate) fn validated(&self) -> &BTreeSet<u32> {
        &self.own.validated
    }

    /// Adds to `out` what the reach writes through a `RecordRef`: for each root whose own reach has such a write, the
    /// tables that reach opens, and every table when one is not known. The roots without such a write are left out, so
    /// the rest are walked together.
    fn through_recordrefs(&self, out: &mut BTreeSet<u32>) {
        if self.recref_writers.is_empty() {
            return;
        }
        let mut callers: HashMap<Routine, Vec<Routine>> = HashMap::new();
        for (&caller, calls) in &self.calls {
            for &callee in calls {
                callers.entry(callee).or_default().push(caller);
            }
        }
        let reaches_a_write = closure(self.recref_writers.clone(), |at| callers.get(at));
        let roots: Vec<Routine> = self.roots.intersection(&reaches_a_write).copied().collect();
        let recref = |at: Routine| self.bodies.of(self.lowered, at);
        let mut any_table = roots.iter().any(|&root| recref(root).recref.parameter);
        for at in closure(roots, |at| self.calls.get(at)) {
            let body = recref(at);
            any_table |= body.recref.any_table;
            out.extend(&body.recref.opens);
        }
        if any_table {
            let heads = self.lowered.program.objects.heads();
            out.extend(
                (0..heads.len())
                    .filter(|&t| heads[t].kind == al_ir::ObjKind::Table)
                    .map(|t| t as u32),
            );
        }
    }
}

/// `starts` and everything `next` leads to from them.
fn closure<'n>(starts: Vec<Routine>, next: impl Fn(&Routine) -> Option<&'n Vec<Routine>>) -> BTreeSet<Routine> {
    let mut seen = BTreeSet::new();
    let mut stack = starts;
    while let Some(at) = stack.pop() {
        if seen.insert(at) {
            stack.extend(next(&at).into_iter().flatten());
        }
    }
    seen
}

fn tables_of_one(lowered: &Lowered, object: usize, routine: usize, counted: Counted) -> BTreeSet<u32> {
    let bodies = Bodies::default();
    let mut reach = WriteReach::new(lowered, &bodies);
    reach.grow([(object, routine)]);
    reach.tables(counted)
}
