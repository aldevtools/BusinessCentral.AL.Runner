//! The store cell of `ClearAll()` in a codeunit with a TableNo over a register tree that another variable shares and that
//! no call has made yet ([`super::Store::UncalledTree`], assumption clear-all-uncalled-register-tree, open corpus PR 1650,
//! tests/al-language/codeunits/clear-instance/ClearSharedCodeunitNeverCalledTree.al): the shape of "Sales-Post" clearing
//! the "Whse. Jnl.-Register Line" that "Whse.-Activity-Post" gave it through a setter (al-runner issue 8964). Which
//! codeunits form the tree is [`Session::uncalled_tree_node`]'s, which call path and holder [`Session::uncalled_tree_path`]'s
//! (one of the [`MEASURED`] paths, read from the [`RunCaller`]s that [`Session::codeunit_run_noting_caller`] keeps; also
//! ClearSharedCodeunitNeverCalledShapes.al of PR 1650, and the paths Microsoft's warehouse tests take into the holder of
//! open corpus PR 1723, ClearSharedCodeunitCallPaths.al: a yes/no codeunit, a library, `Codeunit.Run` by id and the posting
//! preview, [`Runner`]); the cell itself is [`super::measured`]'s.
//! Entry points: `Session::uncalled_tree_pair` (from `Session::store_kind_in`), `Session::uncalled_tree_path` (from
//! `Session::measured_cell`), `Session::codeunit_run_noting_caller` and `Session::codeunit_run_by_id_noting_caller` (from
//! `Session::vm_class_call`).

use super::*;

/// A `Codeunit.Run` of a codeunit variable that runs (`Session::run_callers`): who ran which instance, how.
pub(crate) struct RunCaller {
    /// The length of `Session::call_stack` when the Run began: the index of the frame of the run codeunit's OnRun.
    at: usize,
    /// The instance of the routine that called `Run`.
    caller: Weak<RefCell<Instance>>,
    /// The instance `Run` runs; `None` for `Codeunit.Run(Id, ...)`, the form by id (`Codeunit.Run#3`): the frame at `at`
    /// then runs the new instance.
    run: Option<Weak<RefCell<Instance>>>,
    /// The Run's result is used (`if X.Run(...) then`).
    guarded: bool,
    /// The one variable of the calling routine that holds the instance run, declared as its codeunit ([`Held`]); `None`
    /// for the form by id.
    held: Option<Held>,
}

impl RunCaller {
    /// Whether this Run runs instance `rc` (never for the form by id).
    fn runs(&self, rc: &Rc<RefCell<Instance>>) -> bool {
        self.ran().is_some_and(|x| Rc::ptr_eq(&x, rc))
    }

    /// The instance this Run runs, while it lives (never for the form by id).
    fn ran(&self) -> Option<Rc<RefCell<Instance>>> {
        self.run.as_ref().and_then(Weak::upgrade)
    }
}

/// The facts of the call path of a `ClearAll()` over a never-called register that corpus PR 1650 varies
/// ([`Session::uncalled_tree_path`]): the holder's kind, how the holder is entered and runs the owner, which variable of the
/// holder holds the owner, and the access of the owner's procedure between its OnRun and "ClearAllVariables".
#[derive(Clone, Copy, PartialEq, Eq)]
struct Path {
    holder: Owner,
    entry: Entry,
    held: Held,
    check: Access,
}

/// How the holder is entered and reaches the statement `Owner.Run(...)` ([`Session::holder_entry`]).
#[derive(Clone, Copy, PartialEq, Eq)]
enum Entry {
    /// A public procedure of the holder, called from a test codeunit, runs the owner.
    Public,
    /// A public procedure of the holder runs the owner, called from the holder's OnRun, which a test codeunit entered by the
    /// statement form of `Run` of a codeunit variable.
    PublicInOwnRun,
    /// A public procedure of the holder, called from a test codeunit, calls one local procedure that runs the owner.
    PublicThenLocal,
    /// The holder's OnRun, entered as [`Runner`] says, calls a chain of this many local procedures; the last runs the owner.
    OwnRunThenLocals(u8, Runner),
}

/// Who entered the holder's OnRun, and how ([`Session::holder_runner`]).
#[derive(Clone, Copy, PartialEq, Eq)]
enum Runner {
    /// A test codeunit, by the statement form of `Run` of a codeunit variable.
    Test,
    /// The "Whse.-Act.-Post (Yes/No)" shape ([`Session::yes_no_run`]): a codeunit with a TableNo, no Subtype and not
    /// SingleInstance holds the holder in a global and runs it by the statement form of `Run` in a local procedure, called by
    /// a local procedure, called by its OnRun, all on one instance; that OnRun entered as [`YesNoRun`] says.
    YesNo(YesNoRun),
    /// The "Library - Warehouse" shape ([`Session::library_run`]): a codeunit with no TableNo, no Subtype and not
    /// SingleInstance runs the holder by `Run` of a codeunit variable in one of its procedures.
    Library(Library),
}

/// How the OnRun of the [`Runner::YesNo`] codeunit was entered.
#[derive(Clone, Copy, PartialEq, Eq)]
enum YesNoRun {
    /// By the `[Test]` method, by the statement form of `Run` of a declared local of it.
    TestVariable,
    /// By the `[Test]` method, by `Codeunit.Run(Codeunit::X, Row)`, its result used exactly when `guarded`.
    TestById { guarded: bool },
    /// The posting preview shape ([`Session::preview_subscriber`]): `Result := YesNo.Run(Row)` of a declared local of an
    /// event subscriber of the same codeunit.
    PreviewSubscriber,
}

/// The facts of a [`Runner::Library`] run that corpus PR 1723 varies.
#[derive(Clone, Copy, PartialEq, Eq)]
struct Library {
    /// The one variable of the library's procedure that holds the holder.
    held: Held,
    /// The Run's result is used (`if Holder.Run(Row) then`).
    guarded: bool,
}

/// Which variable of the routine that runs the owner holds the owner ([`RunCaller::held`]).
#[derive(Clone, Copy, PartialEq, Eq)]
pub(crate) enum Held {
    /// A global of the holder.
    HolderGlobal,
    /// A declared local of the routine that calls `Run` (no parameter, no return value).
    RunningLocal,
}

/// The access a routine declares.
#[derive(Clone, Copy, PartialEq, Eq)]
enum Access {
    Public,
    Local,
    Internal,
}

/// Whether value `v` of a variable declared as `ty` is codeunit instance `rc`, `ty` being `rc`'s codeunit.
fn holds(v: &Value, ty: &RtType, rc: &Rc<RefCell<Instance>>) -> bool {
    *ty == RtType::Codeunit(rc.borrow().object) && matches!(v, Value::Codeunit(x) if Rc::ptr_eq(x, rc))
}

fn access(r: &al_ir::Routine) -> Option<Access> {
    match (r.local, r.internal) {
        (false, false) => Some(Access::Public),
        (true, false) => Some(Access::Local),
        (false, true) => Some(Access::Internal),
        (true, true) => None,
    }
}

/// The call paths corpus PRs 1650 and 1723 measure. Each serves the never-called register the same way (the same values in every
/// cell, on a local BC of the three supported majors). The base shape, ClearSharedCodeunitNeverCalledTree.al: the plain
/// "CNC Holder" (:349-419) holds the register (:352) and the owner (:353) in globals and runs the owner by
/// `SalesPost.Run(TempHeader)` (:368) from its public `Post` (:360), called from the test codeunit; "CNC Owner"'s OnRun
/// (:295-301) reaches its ClearAll through the local "RunWithCheck" (:303) and the local "ClearAllVariables" (:314-317).
/// Each other row changes the facts its comment names: of ClearSharedCodeunitNeverCalledShapes.al (PR 1650: the first rows
/// at 03b9f669, the rows of its review round at its merge) or of ClearSharedCodeunitCallPaths.al (PR 1723).
const MEASURED: [Path; 16] = [
    // The base shape (NeverCalled_OwnerClearAll_EveryGlobal :470 to NeverCalled_OwnerRunsInOnRun_ThenHolderRuns :623).
    Path {
        holder: Owner::Plain,
        entry: Entry::Public,
        held: Held::HolderGlobal,
        check: Access::Local,
    },
    // "CNC Holder TableNo" (:87-155) has a TableNo, its public Post called from the test (TableNo_NeverCalled_* :478 :519).
    Path {
        holder: Owner::TableNo,
        entry: Entry::Public,
        held: Held::HolderGlobal,
        check: Access::Local,
    },
    // The same holder entered by `H.Run(Row)` (:552), its OnRun (:96-99) calling Post (TableNoRun_NeverCalled_* :543 :590).
    Path {
        holder: Owner::TableNo,
        entry: Entry::PublicInOwnRun,
        held: Held::HolderGlobal,
        check: Access::Local,
    },
    // "CNC Holder LocalProc" (:157-217): public Post calls the local PostSourceDocument, which runs the owner
    // (LocalProc_NeverCalled_* :617 :658).
    Path {
        holder: Owner::Plain,
        entry: Entry::PublicThenLocal,
        held: Held::HolderGlobal,
        check: Access::Local,
    },
    // "CNC Holder LocalOwner" (:219-276): the owner a local of Post (:228), which runs it (LocalOwner_NeverCalled_* :682
    // :723).
    Path {
        holder: Owner::Plain,
        entry: Entry::Public,
        held: Held::RunningLocal,
        check: Access::Local,
    },
    // "CNC Holder Internal" (:278-333) runs "CNC Owner Internal" (:30-85), whose OnRun calls the internal RunWithCheck
    // (:43), which calls the local ClearAllVariables (:57-60) (Internal_NeverCalled_* :747 :788).
    Path {
        holder: Owner::Plain,
        entry: Entry::Public,
        held: Held::HolderGlobal,
        check: Access::Internal,
    },
    // All four: "CNC Holder Activity" (:335-427, TableNo) entered by `H.Run(Row)`, OnRun -> local Code -> local
    // PostSourceDoc -> local PostSourceDocument, whose local SalesPost (:368) is "CNC Owner Internal"
    // (Activity_NeverCalled_* :812 :859 :884).
    real_path(3, Runner::Test),
    // The review round of PR 1650 (the file at its merge, 2026-11-29): "CNC Holder Activity4" (:1188) adds the local
    // PostWhseActivityLine (Activity4_NeverCalled_* :930 :977).
    real_path(4, Runner::Test),
    // "CNC YesNo" (:1276-1298) runs "CNC Holder Activity" from its local SetParamsAndRunWhseActivityPost; the test runs it by
    // `Y.Run(Row)` (YesNo_NeverCalled_* :1005 :1052).
    real_path(3, Runner::YesNo(YesNoRun::TestVariable)),
    // "CNC YesNo Real" (:1468) runs "CNC Holder Real" (:1343, four locals) (RealPath_NeverCalled_* :1086 :1137 :1161).
    real_path(4, Runner::YesNo(YesNoRun::TestVariable)),
    // Corpus PR 1723, ClearSharedCodeunitCallPaths.al: "CNP Library" (:116-193) runs "CNC Holder Real" from a local of a
    // procedure of it ([`Session::library_run`] has the calls that reach that procedure); "CNP Library Local"
    // (ClearSharedCodeunitLibraryLocal.al) from a local procedure below two others (LibraryLocalDepth_* :1397-:1565).
    library(Held::RunningLocal, false),
    // A global of the library holds the holder (PostWithGlobalHolder :151, LibraryGlobalHolder_NeverCalled_OwnerWritesInOnRun
    // :784; :804 is measured too, and refused: the register is called before the second ClearAll).
    library(Held::HolderGlobal, false),
    // `if WhseActivityPost.Run(Row) then` (PostGuarded :167) after a Commit (LibraryGuarded_*_AfterCommit :1162 :1183), and
    // `Success := WhseActivityPost.Run(Row)` of "CNP Library Local" (LibraryLocalDepth_*).
    library(Held::RunningLocal, true),
    // `Codeunit.Run(Codeunit::"CNP YesNo Run", Row)` (:196-235) from the test (CodeunitRun_NeverCalled_* :876 :926 :949),
    // and its guarded form after a Commit (CodeunitRunGuarded_NeverCalled_OwnerRunsInOnRun_ThenYesNoRuns_AfterCommit :1205).
    real_path(4, Runner::YesNo(YesNoRun::TestById { guarded: false })),
    real_path(4, Runner::YesNo(YesNoRun::TestById { guarded: true })),
    // The preview: "CNP YesNo Prev" (:360-456) runs "CNP Holder Prev" (:238-357) after its subscriber's
    // `Result := WhseActPostYesNo.Run(Row)` (:445) (Preview_*_AfterCommit :1233 :1298 :1328, PreviewNoRaise :1359).
    real_path(4, Runner::YesNo(YesNoRun::PreviewSubscriber)),
];

/// A holder with a TableNo whose OnRun calls `locals` local procedures, entered as `runner` says, the last running the owner
/// held by a declared local, whose first procedure is internal: the "Whse.-Activity-Post" shape.
const fn real_path(locals: u8, runner: Runner) -> Path {
    Path {
        holder: Owner::TableNo,
        entry: Entry::OwnRunThenLocals(locals, runner),
        held: Held::RunningLocal,
        check: Access::Internal,
    }
}

/// [`real_path`] with four locals, run by a [`Runner::Library`] of these facts.
const fn library(held: Held, guarded: bool) -> Path {
    real_path(4, Runner::Library(Library { held, guarded }))
}

/// Whether a routine of `object` on `instance` is a table's on a record that is not temporary. A walk of the call stack
/// cannot read a frame's record later ([`crate::CallFrame::instance`] is an address), so each call notes it.
pub(crate) fn runs_on_stored_record(object: &al_ir::Object, instance: &Rc<RefCell<Instance>>) -> bool {
    object.kind == al_ir::ObjKind::Table
        && object.rec_slot.is_some_and(|slot| {
            instance.try_borrow().is_ok_and(|i| {
                matches!(i.globals.get(slot), Some(Value::Record(rec)) if rec.try_borrow().is_ok_and(|r| !r.temporary))
            })
        })
}

/// The references to the owner instance when its `Run` begins in a measured path: the one variable that holds it (1650
/// runs the owner only through the declared variable: ClearSharedCodeunitNeverCalledShapes.al LocalProc :617, LocalOwner
/// :682) and the receiver moved into the Run. A parameter copy, a variable of the test or of another codeunit adds one.
/// The same two hold the instance Preview binds when its `BindSubscription` runs: the new declared local and the argument
/// moved into the call (CallPaths.al :398-405, `Session::binds_new_declared_local`).
const HELD_AT_RUN: usize = 2;

impl Session {
    /// `Codeunit.Run` of codeunit instance `rc` from frame `f` (`Codeunit.Run#1`), noted in `run_callers` while it runs.
    pub(crate) fn codeunit_run_noting_caller(
        &mut self,
        rc: Rc<RefCell<Instance>>,
        receiver: Option<&al_ir::Arg>,
        values: &[Value],
        guarded: bool,
        f: &Frame,
    ) -> Result<Value, Signal> {
        let held = self.held_by(f, &rc, receiver);
        let run = Some(Rc::downgrade(&rc));
        self.noting_run(f, run, guarded, held, |s| {
            s.codeunit_run(
                al_builtins::builtin_id::ids::CODEUNIT_RUN_1,
                Some(Value::Codeunit(rc)),
                values,
                guarded,
            )
        })
    }

    /// `Codeunit.Run(Id, ...)` (`Codeunit.Run#3`) from frame `f`, noted in `run_callers` while it runs.
    pub(crate) fn codeunit_run_by_id_noting_caller(
        &mut self,
        values: &[Value],
        guarded: bool,
        f: &Frame,
    ) -> Result<Value, Signal> {
        self.noting_run(f, None, guarded, None, |s| {
            s.codeunit_run(al_builtins::builtin_id::ids::CODEUNIT_RUN_3, None, values, guarded)
        })
    }

    /// Runs `body` with the Run of `run` (`None`: the form by id) from frame `f` noted in `run_callers`.
    fn noting_run(
        &mut self,
        f: &Frame,
        run: Option<Weak<RefCell<Instance>>>,
        guarded: bool,
        held: Option<Held>,
        body: impl FnOnce(&mut Session) -> Result<Value, Signal>,
    ) -> Result<Value, Signal> {
        self.run_callers.push(RunCaller {
            at: self.call_stack.len(),
            caller: Rc::downgrade(&f.instance),
            run,
            guarded,
            held,
        });
        let ran = body(self);
        self.run_callers.pop();
        ran
    }

    /// Which one variable of frame `f` declared as `rc`'s codeunit holds `rc`: exactly one global of its instance and no
    /// declared local, or exactly one declared local (not a parameter, not the return value) and no global; no other
    /// variable anywhere holds `rc` ([`HELD_AT_RUN`]); and the `Run`'s receiver is that variable itself, not a procedure
    /// result or another expression of the same instance.
    fn held_by(&self, f: &Frame, rc: &Rc<RefCell<Instance>>, receiver: Option<&al_ir::Arg>) -> Option<Held> {
        let globals = self.globals_holding(&f.instance, rc);
        let locals = self.declared_locals_holding(f, rc);
        let r = &self.engine.program.objects[f.object].routines[f.routine];
        let Some(al_ir::Arg::Ref(place)) = receiver else {
            return None;
        };
        match (Rc::strong_count(rc), globals, locals, place) {
            (HELD_AT_RUN, 1, 0, al_ir::Place::Global(g)) if self.global_holds(&f.instance, *g, rc) => {
                Some(Held::HolderGlobal)
            }
            (HELD_AT_RUN, 0, 1, al_ir::Place::Local(l))
                if *l >= r.params
                    && r.ret_local != Some(*l)
                    && f.locals
                        .get(*l)
                        .zip(r.locals.get(*l))
                        .is_some_and(|(v, s)| holds(v, &s.ty, rc)) =>
            {
                Some(Held::RunningLocal)
            }
            _ => None,
        }
    }

    /// Whether the `BindSubscription` frame `f` runs now binds a new declared local, as Preview does (CallPaths.al :398-405,
    /// its first statement `BindSubscription(WhseActPostYesNo)` on a declared local): the statement that runs is the first
    /// of the routine, in the statement form, its argument a declared local itself (`Expr::Load(Place::Local(l))`), and
    /// that local is the one variable that holds `rc` ([`Session::held_by`], [`HELD_AT_RUN`]: the local and the argument
    /// moved into the call). At the first statement nothing of the routine ran on the local yet.
    pub(crate) fn binds_new_declared_local(&self, f: &Frame, rc: &Rc<RefCell<Instance>>) -> bool {
        use al_ir::{Arg, Expr, Stmt};
        let r = &self.engine.program.objects[f.object].routines[f.routine];
        let at = self.call_stack.last().map(|c| c.pos);
        match r.body.stmts().as_slice() {
            [
                Stmt::Pos(p),
                Stmt::Expr(Expr::Builtin {
                    id,
                    receiver: None,
                    args,
                    ret_used: false,
                }),
                ..,
            ] if Some(*p) == at && *id == al_builtins::builtin_id::ids::SESSION_BINDSUBSCRIPTION_1 => {
                matches!(args.as_slice(), [Arg::Value(Expr::Load(place @ al_ir::Place::Local(_)))]
                    if self.held_by(f, rc, Some(&Arg::Ref(place.clone()))) == Some(Held::RunningLocal))
            }
            _ => false,
        }
    }

    /// How many declared locals of frame `f` (not a parameter, not the return value) declared as `rc`'s codeunit hold `rc`.
    fn declared_locals_holding(&self, f: &Frame, rc: &Rc<RefCell<Instance>>) -> usize {
        let r = &self.engine.program.objects[f.object].routines[f.routine];
        (f.locals.iter().zip(&r.locals).enumerate())
            .filter(|&(i, (v, s))| i >= r.params && r.ret_local != Some(i) && holds(v, &s.ty, rc))
            .count()
    }

    /// Whether global `g` of `instance` is declared as `rc`'s codeunit and holds `rc`.
    fn global_holds(&self, instance: &Rc<RefCell<Instance>>, g: usize, rc: &Rc<RefCell<Instance>>) -> bool {
        let instance = instance.borrow();
        let globals = &self.engine.program.objects[instance.object as usize].globals;
        instance
            .globals
            .get(g)
            .zip(globals.get(g))
            .is_some_and(|(v, d)| holds(v, &d.ty, rc))
    }

    /// Whether the `ClearAll()` in `owner` that meets register instance `rc` runs in a call path corpus PR 1650
    /// (ClearSharedCodeunitNeverCalledShapes.al) or PR 1723 (ClearSharedCodeunitCallPaths.al) measures ([`MEASURED`]): in
    /// the owner's OnRun trigger through a procedure ("RunWithCheck") and the local "ClearAllVariables", with no event frame,
    /// each on the instance run; the OnRun entered by the statement form of `Run` of a codeunit variable, its result not
    /// used, from a holder whose kind, entry and variable holding the owner are a measured row; and
    /// a global of that holder declared as the register's codeunit holds `rc`.
    pub(super) fn uncalled_tree_path(&self, owner: usize, rc: &Rc<RefCell<Instance>>) -> bool {
        let Some(run) = self.run_callers.last() else {
            return false;
        };
        let (Some(holder), Some(ran), Some(held)) = (run.caller.upgrade(), run.ran(), run.held) else {
            return false;
        };
        let holder_object = holder.borrow().object as usize;
        let n = self.call_stack.len();
        let check = match (run.at + 3 == n).then(|| self.frame_access(n - 2, &ran, false)) {
            Some(Some(check @ (Access::Local | Access::Internal))) => check,
            _ => return false,
        };
        let Some(holder_kind) = self.owner_kind(holder_object) else {
            return false;
        };
        let Some(entry) = run
            .at
            .checked_sub(1)
            .and_then(|below| self.holder_entry(below, &holder))
        else {
            return false;
        };
        let path = Path {
            holder: holder_kind,
            entry,
            held,
            check,
        };
        !run.guarded
            && MEASURED.contains(&path)
            && ran.borrow().object as usize == owner
            && self.frame_access(n - 1, &ran, false) == Some(Access::Local)
            && self.is_on_run(run.at, &ran)
            && self.globals_holding(&holder, rc) > 0
    }

    /// How many globals of `instance` declared as `rc`'s codeunit hold `rc`.
    fn globals_holding(&self, instance: &Rc<RefCell<Instance>>, rc: &Rc<RefCell<Instance>>) -> usize {
        let instance = instance.borrow();
        let globals = &self.engine.program.objects[instance.object as usize].globals;
        instance
            .globals
            .iter()
            .zip(globals)
            .filter(|(v, g)| holds(v, &g.ty, rc))
            .count()
    }

    /// How the holder (instance `holder`, every frame of the chain on it) reached the `Run` its frame `below` makes
    /// ([`Entry`]).
    fn holder_entry(&self, below: usize, holder: &Rc<RefCell<Instance>>) -> Option<Entry> {
        let mut first = below;
        while self.frame_access(first, holder, false) == Some(Access::Local) {
            first = first.checked_sub(1)?;
        }
        let locals = u8::try_from(below - first).ok()?;
        let caller = first.checked_sub(1)?;
        if self.frame_access(first, holder, false) == Some(Access::Public) {
            let from_test = self.is_test_frame(caller);
            let in_own_run = self.own_run_from_test(caller, holder);
            return match (locals, from_test, in_own_run) {
                (0, true, false) => Some(Entry::Public),
                (0, false, true) => Some(Entry::PublicInOwnRun),
                (1, true, false) => Some(Entry::PublicThenLocal),
                _ => None,
            };
        }
        self.holder_runner(first, holder)
            .map(|runner| Entry::OwnRunThenLocals(locals, runner))
    }

    /// Whether frame `i` is the OnRun of instance `holder` that the codeunit variable run next below the current one entered
    /// by the statement form of `Run`, its result not used, called from a test codeunit.
    fn own_run_from_test(&self, i: usize, holder: &Rc<RefCell<Instance>>) -> bool {
        self.holder_runner(i, holder) == Some(Runner::Test)
    }

    /// Who entered frame `i`, the OnRun of instance `holder`, by `Run` of a codeunit variable, the Run next below the
    /// current one ([`Runner`]).
    fn holder_runner(&self, i: usize, holder: &Rc<RefCell<Instance>>) -> Option<Runner> {
        let run = (self.run_callers.iter().rev().nth(1)).filter(|r| r.at == i && r.runs(holder))?;
        let below = i.checked_sub(1)?;
        if !self.is_on_run(i, holder) {
            return None;
        }
        if !run.guarded && self.is_test_frame(below) {
            return Some(Runner::Test);
        }
        let caller = run.caller.upgrade()?;
        match (
            self.owner_kind(caller.borrow().object as usize)?,
            run.held?,
            run.guarded,
        ) {
            (Owner::TableNo, Held::HolderGlobal, false) => self.yes_no_run(below, &caller).map(Runner::YesNo),
            (Owner::Plain, held, guarded) => self.library_run(below, &caller, held, guarded).map(Runner::Library),
            _ => None,
        }
    }

    /// How the "Whse.-Act.-Post (Yes/No)" codeunit instance `yes_no` came to run the holder from frame `below`
    /// ([`Runner::YesNo`]): `below` a local procedure, called by a local procedure, called by its OnRun, entered as
    /// [`YesNoRun`] says by the Run next below the holder's.
    fn yes_no_run(&self, below: usize, yes_no: &Rc<RefCell<Instance>>) -> Option<YesNoRun> {
        let on_run = below.checked_sub(2)?;
        let chain = self.frame_access(below, yes_no, false) == Some(Access::Local)
            && self.frame_access(below - 1, yes_no, false) == Some(Access::Local)
            && self.is_on_run(on_run, yes_no);
        let run = (self.run_callers.iter().rev().nth(2)).filter(|r| chain && r.at == on_run)?;
        let caller = on_run.checked_sub(1)?;
        match (run.run.is_none(), run.guarded, run.held) {
            (true, guarded, None) if self.is_test_method_frame(caller) => Some(YesNoRun::TestById { guarded }),
            (false, false, Some(Held::RunningLocal)) if run.runs(yes_no) && self.is_test_method_frame(caller) => {
                Some(YesNoRun::TestVariable)
            }
            (false, true, Some(Held::RunningLocal)) if run.runs(yes_no) && self.preview_subscriber(caller, yes_no) => {
                Some(YesNoRun::PreviewSubscriber)
            }
            _ => None,
        }
    }

    /// Whether frame `s` is the posting preview's event subscriber that runs instance `yes_no`, as corpus PR 1723 has it
    /// (ClearSharedCodeunitCallPaths.al), every fact by equality:
    /// - `s`: a local procedure with an EventSubscriber attribute of `yes_no`'s codeunit ("CNP YesNo Prev".OnRunPreview
    ///   :437-456), a codeunit that states `EventSubscriberInstance = Manual` (:363),
    ///   on an instance other than `yes_no` whose one binding the call that is frame `s - 5` now made by its first statement,
    ///   `BindSubscription` of a new declared local, `s - 5` running on another instance (Preview, :398-405; `bound_in`);
    /// - `s - 1`: the event frame of a local procedure of the preview codeunit with exactly the attribute
    ///   `[IntegrationEvent(false, false)]` (OnRunPreview :490-493);
    /// - `s - 2`: a local procedure of a codeunit with no TableNo, no Subtype and not SingleInstance, with no CommitBehavior
    ///   (RunPreview :482); `s - 3`: a local procedure of it with `[CommitBehavior(CommitBehavior::Error)]` (PreviewStart
    ///   :469-480); `s - 4`: a public procedure of it with no CommitBehavior (Preview :464); all three on one instance;
    /// - `s - 5`: a public procedure of `yes_no`'s codeunit on an instance other than `yes_no` (Preview :398);
    /// - `s - 6`: the `[Test]` method.
    fn preview_subscriber(&self, s: usize, yes_no: &Rc<RefCell<Instance>>) -> bool {
        let Some(test) = s.checked_sub(6) else {
            return false;
        };
        let object = yes_no.borrow().object as usize;
        let at = |i: usize| self.frame_routine(i);
        let other_yes_no = |i: usize, want: Access| {
            at(i).is_some_and(|(o, inst, r)| {
                o == object && inst != Rc::as_ptr(yes_no) && !r.is_trigger && access(r) == Some(want)
            })
        };
        let subscriber = other_yes_no(s, Access::Local)
            && self.engine.object_facts[object].manual_subscriber
            && at(s)
                .is_some_and(|(_, inst, r)| Session::has_attribute(r, "EventSubscriber") && self.bound_in(s - 5, inst));
        let preview = at(s - 4).filter(|(o, _, _)| self.owner_kind(*o) == Some(Owner::Plain));
        let chain = preview.is_some_and(|(o, inst, _)| {
            let same = |i: usize| self.frame_access_on(i, o, inst, false);
            let commit = |i: usize| self.engine.routine_facts(o, self.call_stack[i].routine).commit_behavior;
            same(s - 4) == Some(Access::Public)
                && same(s - 2) == Some(Access::Local)
                && same(s - 3) == Some(Access::Local)
                && commit(s - 4).is_none()
                && commit(s - 3) == Some(crate::transactions::CommitBehavior::Error)
                && commit(s - 2).is_none()
                && self.own_integration_event(s - 1, o)
        });
        subscriber && chain && other_yes_no(s - 5, Access::Public) && self.is_test_method_frame(test)
    }

    /// Whether the instance at address `inst` has one binding, made by the call that is frame `i` now (its index and its
    /// serial) with `BindSubscription` of a new declared local ([`Session::binds_new_declared_local`]), frame `i` running on
    /// an instance other than `inst`.
    fn bound_in(&self, i: usize, inst: *const RefCell<Instance>) -> bool {
        let mut bindings = (self.events.bindings.iter())
            .filter(|b| b.instance.upgrade().is_some_and(|x| std::ptr::eq(Rc::as_ptr(&x), inst)));
        match (bindings.next(), bindings.next(), self.call_stack.get(i)) {
            (Some(b), None, Some(call)) => b.bound_in.is_some_and(|by| {
                by.frame == i && by.serial == call.serial && by.new_declared_local && !std::ptr::eq(call.instance, inst)
            }),
            _ => false,
        }
    }

    /// Whether frame `i` is the event frame of a local procedure of codeunit `o` whose one attribute is
    /// `[IntegrationEvent(false, false)]`.
    fn own_integration_event(&self, i: usize, o: usize) -> bool {
        let Some(frame) = self.call_stack.get(i).filter(|f| f.event && self.frames[i] == o) else {
            return false;
        };
        let r = &self.engine.program.objects[o].routines[frame.routine];
        access(r) == Some(Access::Local)
            && !r.is_trigger
            && r.attributes.len() == 1
            && Session::integration_event_measured(r)
    }

    /// How the library instance `library` came to run the holder from frame `below` ([`Runner::Library`]). Each call of the
    /// path is accepted by its kind, however often it repeats; a kind no cell has refuses. From `below` to the test:
    /// - public and local procedures of the library on that instance (CallPaths.al LibraryLocalDepth_* :1397-:1565,
    ///   "CNP Library" PostInventoryActivity :122 -> PostAndPrintInventoryActivity :127), the first of them public;
    /// - at most one public procedure of a table ([`Session::is_table_procedure_call`], its record not temporary) that
    ///   called it, directly or through
    ///   an interface variable (LibraryLocalDepth_TableProc_* :1495 :1518, _TableProcInterface_* :1542 :1565; the test
    ///   calls the library through an interface too, _Interface_* :1444 :1469);
    /// - local procedures of a test codeunit (LibraryViaLocals_* :697 :718 :739) on the instance its `[Test]` method runs
    ///   on, and that method.
    fn library_run(&self, below: usize, library: &Rc<RefCell<Instance>>, held: Held, guarded: bool) -> Option<Library> {
        let of_library = |i: usize| {
            matches!(
                self.frame_access(i, library, false),
                Some(Access::Public | Access::Local)
            )
        };
        if !of_library(below) {
            return None;
        }
        let mut entry = below;
        while entry.checked_sub(1).is_some_and(of_library) {
            entry -= 1;
        }
        if self.frame_access(entry, library, false) != Some(Access::Public) {
            return None;
        }
        let mut top = entry.checked_sub(1)?;
        if self.is_table_procedure_call(top) {
            top = top.checked_sub(1)?;
        }
        self.reached_from_test_method(top).then_some(Library { held, guarded })
    }

    /// Whether frame `i` runs a public procedure that a table declares, on a record that is not temporary, not as an event:
    /// the "CNP Pick Journal" procedures of LibraryLocalDepth_TableProc_* (ClearSharedCodeunitCallPaths.al :1495-:1565).
    fn is_table_procedure_call(&self, i: usize) -> bool {
        self.frame_routine(i).is_some_and(|(_, _, routine)| {
            self.call_stack[i].stored_rec && !routine.is_trigger && access(routine) == Some(Access::Public)
        })
    }

    /// Whether frame `i` is a `[Test]` method, or a local procedure of its test codeunit that the method reaches through
    /// local procedures on its own instance.
    fn reached_from_test_method(&self, mut i: usize) -> bool {
        let Some((test_object, test_instance, _)) = self.frame_routine(i) else {
            return false;
        };
        while !self.is_test_method_frame(i) {
            let local_of_test = self.frame_access_on(i, test_object, test_instance, false) == Some(Access::Local);
            let Some(below) = i.checked_sub(1) else {
                return false;
            };
            if !local_of_test || self.owner_kind(test_object) != Some(Owner::Test) {
                return false;
            }
            i = below;
        }
        self.frame_routine(i)
            .is_some_and(|(o, instance, _)| o == test_object && instance == test_instance)
    }

    /// The object, the instance and the routine of frame `i`, not run as an event.
    pub(super) fn frame_routine(&self, i: usize) -> Option<(usize, *const RefCell<Instance>, &al_ir::Routine)> {
        let frame = self.call_stack.get(i).filter(|f| !f.event)?;
        let object = self.frames[i];
        Some((
            object,
            frame.instance,
            &self.engine.program.objects[object].routines[frame.routine],
        ))
    }

    /// Whether frame `i` runs a `[Test]` method, not as an event.
    pub(super) fn is_test_method_frame(&self, i: usize) -> bool {
        self.frame_routine(i)
            .is_some_and(|(o, _, _)| self.is_test_method(o, self.call_stack[i].routine))
    }

    /// The access of the routine of frame `i` when it runs on `instance` (a routine of its codeunit), a trigger exactly when
    /// `trigger`, not run as an event.
    fn frame_access(&self, i: usize, instance: &Rc<RefCell<Instance>>, trigger: bool) -> Option<Access> {
        self.frame_access_on(i, instance.borrow().object as usize, Rc::as_ptr(instance), trigger)
    }

    /// [`Session::frame_access`] of a routine of codeunit `object` on the instance at address `instance`.
    fn frame_access_on(
        &self,
        i: usize,
        object: usize,
        instance: *const RefCell<Instance>,
        trigger: bool,
    ) -> Option<Access> {
        let (o, at, r) = self.frame_routine(i)?;
        (o == object && std::ptr::eq(at, instance) && r.is_trigger == trigger).then(|| access(r))?
    }

    /// Whether frame `i` runs the OnRun trigger of its codeunit on `instance`, not as an event.
    fn is_on_run(&self, i: usize, instance: &Rc<RefCell<Instance>>) -> bool {
        let object = instance.borrow().object as usize;
        self.frame_access(i, instance, true).is_some()
            && self.engine.program.objects[object].routines[self.call_stack[i].routine]
                .name
                .eq_ignore_ascii_case("OnRun")
    }

    /// Whether frame `i` runs a routine of a codeunit that states `Subtype = Test` ([`Owner::Test`]), not as an event.
    fn is_test_frame(&self, i: usize) -> bool {
        self.call_stack.get(i).is_some_and(|frame| !frame.event) && self.owner_kind(self.frames[i]) == Some(Owner::Test)
    }

    /// Whether `ClearAll()` in `owner` of its global of codeunit `store` is the pair corpus PR 1650 measures
    /// (ClearSharedCodeunitNeverCalledTree.al): the owner a codeunit with a TableNo ([`Owner::TableNo`], "CNC Owner"
    /// :287-293) and the store the register of an [`Session::uncalled_tree_node`] tree ("CNC Reg" :215-229).
    pub(super) fn uncalled_tree_pair(&self, owner: usize, store: usize) -> bool {
        self.owner_kind(owner) == Some(Owner::TableNo) && self.uncalled_tree_node(store, 0)
    }

    /// Whether codeunit `object`, `depth` levels below the register (0: the register), is a node of the tree corpus PR 1650
    /// measures, by its role ([`Node`]) and the kinds of its globals ([`node_kind`]). The measured tree: the register
    /// (TableNo, not SingleInstance) "CNC Reg" holds the plain "CNC A" and "CNC B" one level below it (:224-225); "CNC B"
    /// holds "CNC A" and the plain "CNC W" two levels below it (:174-175); "CNC A" holds the SingleInstance "CNC C" and
    /// "CNC U" (:124-125), two or three levels below; "CNC C" holds the SingleInstance "CNC I" (:73), three or four levels
    /// below. No codeunit of the tree states a Subtype.
    pub(super) fn uncalled_tree_node(&self, object: usize, depth: u8) -> bool {
        let o = &self.engine.program.objects[object];
        let role = match (
            depth,
            self.engine.object_facts[object].single_instance,
            o.rec_slot.is_some(),
        ) {
            (0, false, true) => Node::Register,
            (1 | 2, false, false) => Node::Plain,
            (2..=4, true, false) => Node::SingleInstance,
            _ => return false,
        };
        o.kind == al_ir::ObjKind::Codeunit
            && self.declared_subtype(object).is_none()
            && o.globals.iter().enumerate().all(|(i, g)| {
                o.rec_slot == Some(i)
                    || match g.ty {
                        RtType::Codeunit(c) if !g.label => self.uncalled_tree_node(c as usize, depth + 1),
                        _ => node_kind(role, g),
                    }
            })
    }
}

/// The role of a codeunit in the tree of corpus PR 1650 ([`Session::uncalled_tree_node`]).
#[derive(Clone, Copy)]
enum Node {
    /// "CNC Reg" (:215-229): the register, with a TableNo, not SingleInstance.
    Register,
    /// "CNC A" (:116-133), "CNC B" (:165-181) and "CNC W" (:104-108): not SingleInstance, no TableNo.
    Plain,
    /// "CNC U" (:81-89), "CNC C" (:68-73) and "CNC I" (:50-55): SingleInstance, no TableNo.
    SingleInstance,
}

/// Whether global `g`, which is not a codeunit, is of a kind a node of role `role` declares in corpus PR 1650: records
/// that are not temporary, Integer, Boolean, `Label 'text', Comment = 'text'` and `Label 'text'` in the register
/// (:220-229); also temporary records and Date in a plain node (:119-133, :168-181, :107-108); records that are not
/// temporary, Boolean and the two Labels in a SingleInstance node (:86-89, :55).
fn node_kind(role: Node, g: &al_ir::Slot) -> bool {
    if g.label {
        return g.comment_label || g.plain_label;
    }
    match role {
        Node::Register => matches!(g.ty, RtType::Record(_, false) | RtType::Integer | RtType::Boolean),
        Node::Plain => matches!(
            g.ty,
            RtType::Record(..) | RtType::Integer | RtType::Date | RtType::Boolean
        ),
        Node::SingleInstance => matches!(g.ty, RtType::Record(_, false) | RtType::Boolean),
    }
}
