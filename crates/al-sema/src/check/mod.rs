//! Resolves every name, member access and call in routine bodies, inferring
//! expression types. The corpus compiles on BC, so a diagnostic here means
//! the model is missing something, not that the AL is wrong.
//!
//! Resolves every name, member access and call in routine bodies, inferring types. Holds
//! `CheckResult`, `Res`, `Roots`, the checker state and the entry points; `lean_left_out` (the
//! workspace objects a lean compile of a selection leaves out, `Roots::lean`, `LEFT_OUT`). Entry
//! points: `check_with`, `Checker`, `CheckResult`, `Res`, `Roots`.
//!
//! Files: `mod.rs` (this), `object.rs` (the statement walk), `infer.rs` (expression types), `calls.rs` (overloads,
//! AL0666), `member.rs`, `protected_member.rs`, `fit.rs` (argument fit), `conv.rs` (the implicit-conversion matrix),
//! `field_enum.rs`, `enum_overload.rs`, `blank_member.rs`, `variant_args.rs`, `diag_index.rs`, `posmap.rs`,
//! `demand.rs` and `demand/` (demand-driven compile), `tdd.rs` and `tdd_decl.rs` (`--tdd`), `recordref_record_arg.rs`
//! (a RecordRef as a run call's record), `joker_compound.rs` (compound assignment of a FieldRef value), `builtin_args.rs` (builtin arguments the AL compiler
//! rejects: AL0130, AL0133), `assign_call.rs` (`X.M := v` that is a call), `unused_return.rs` (AL0192), `fold_overflow.rs` (AL0371),
//! `with_region.rs` (the `with` statement), `tests.rs`.

use crate::members::{MemberTable, ProcSig};
use crate::types::Ty;
use crate::workspace::{Diagnostic, ObjKind, Resolution, Workspace};
use al_builtins::catalog::Catalog;
use al_builtins::signature::Signature;
use al_syntax::ast::NodeText;
use al_syntax::{SyntaxKind, SyntaxNode, ast};
use posmap::{FxMap as HashMap, FxSet as HashSet};

pub mod demand;

/// Wall time of the parts of a check (`--timings`).
#[derive(Debug, Clone, Copy, Default)]
pub struct CheckTimings {
    /// The workspace's own objects. With dependency apps they are the first round of the demand
    /// and counted there.
    pub workspace: std::time::Duration,
    /// The install baseline's roots.
    pub baseline: std::time::Duration,
    /// The demand fixpoint over the dependency apps.
    pub demand: std::time::Duration,
    /// Sorting the diagnostics and laying out the queries.
    pub rest: std::time::Duration,
}

pub struct CheckResult {
    pub timings: CheckTimings,
    pub diagnostics: Vec<Diagnostic>,
    /// Inferred type of every expression, keyed by (file index, start offset, end offset).
    pub types: PosMap<Ty>,
    /// What each name, member and call resolved to, same keys.
    pub resolutions: PosMap<Res>,
    /// The layout of every query object, by object index.
    pub queries: Vec<Option<crate::queries::QueryLayout>>,
    /// With dependency apps: which of their objects and routines the workspace reaches.
    /// `None` when every object is checked.
    pub demand: Option<demand::Demand>,
    /// Per object: a test codeunit a selection left out (`Roots::only_tests`), or an object a lean compile left out
    /// (`Roots::lean`). Empty without one.
    pub skipped: Vec<bool>,
    /// Per object: left out by a lean compile (`Roots::lean`); its routines refuse with [`LEFT_OUT`]. Empty without one.
    pub left_out: Vec<bool>,
    /// Checks that panicked, by (object, routine offset) -- `ANY_ROUTINE` for the whole object --
    /// with the panic message. A panic is a bug in the compiler; the routine (or object) is lowered
    /// as a refusal, so the run goes on and the tests that reach it are not run.
    pub panicked: HashMap<(usize, usize), String>,
    /// The diagnostics the check of the objects raised, in the order they were found, and the ones
    /// `alcodes::check_workspace` and `features::check` raised; `diagnostics` is both, sorted.
    pub from_checker: Vec<Diagnostic>,
    pub from_codes: Vec<Diagnostic>,
    /// The check ran with `--tdd` (`Roots::tdd`).
    pub tdd: bool,
    /// With `--tdd`: the stub declarations of the compile's stub files (ADR-051 decision 10), which lowering marks.
    pub tdd_decls: Option<std::sync::Arc<tdd_decl::TddDecls>>,
    /// `Roots::object_hashes`: lowering hashes the symbolic form of each object it lowers (`Lowered::object_hashes`).
    pub object_hashes: bool,
    /// With `Roots::keep_demand`: the rest of the demand state, which a later pass that grows the compile by apps
    /// continues ([`check_grown`]).
    pub kept_demand: Option<demand::KeptDemand>,
    /// With `Roots::keep_demand`: the findings of the rules of each object and of each app, which a grown check keeps.
    pub kept_codes: Option<KeptCodes>,
    /// `diagnostics` by position, built on the first [`CheckResult::diagnostic_at`]. Nothing changes `diagnostics`
    /// after that: lowering only reads it.
    diag_index: std::sync::OnceLock<diag_index::DiagIndex>,
}

/// The findings of the diagnostic rules that read one object (`alcodes::check_workspace_parts`, `features::check_from`)
/// or one app (`alcodes::check_context`), in the order they were found, kept for a check that grows the compile by apps.
#[derive(Debug, Clone, Default)]
pub struct KeptCodes {
    pub objects: Vec<Diagnostic>,
    pub contexts: Vec<Diagnostic>,
    pub features: Vec<Diagnostic>,
}

impl KeptCodes {
    /// The findings in the first `apps` apps only (ADR-063: the others left the workspace).
    pub fn truncate(&mut self, apps: usize) {
        self.objects.retain(|d| d.app < apps);
        self.contexts.retain(|d| d.app < apps);
        self.features.retain(|d| d.app < apps);
    }
}

/// A check a later pass continues on a workspace that grew by apps (ADR-063): what the check of the objects before the
/// new ones found, and the demand it ended with. See [`check_grown`].
pub struct PrevCheck {
    /// How many objects the workspace had: the new ones follow.
    pub objects: usize,
    pub demand: demand::Demand,
    pub kept: demand::KeptDemand,
    pub types: PosMap<Ty>,
    pub resolutions: PosMap<Res>,
    pub from_checker: Vec<Diagnostic>,
    pub panicked: HashMap<(usize, usize), String>,
    pub codes: KeptCodes,
}

/// Why a routine of an object a lean compile left out (`Roots::lean`) does not run. A run that meets it was compiled for
/// less than it needs: the runner compiles completely and runs the tests again.
pub const LEFT_OUT: &str =
    "not compiled: the compile for the selected tests left this object out, as no selected test names it";

/// Why a dependency routine the demand did not reach does not run (ADR-013). The full run gives it as well, so meeting it
/// does not make the runner compile again.
pub const NOT_REACHED: &str = "not compiled: no code reached it while compiling the workspace's dependencies (ADR-013)";

/// Why a workspace routine a compile for a selection left out does not run: a test codeunit the selection does not keep
/// (`Roots::only_tests`), or a procedure no selected test names (`Roots::reach_only`). The full run compiles it, so a run
/// that meets it, in a test or in the install code before it, runs the selection again on the full run's compile
/// (al-testrun `runtime/narrowing.rs`).
pub const UNSELECTED: &str = "not compiled: the compile for the selected tests left it out (a test codeunit they do not keep, or a procedure they do not name)";

/// The routine offset of a [`CheckResult::panicked`] entry that covers every routine of the object.
pub const ANY_ROUTINE: usize = usize::MAX;

/// The text of a panic payload.
pub(crate) fn panic_message(p: &(dyn std::any::Any + Send)) -> String {
    p.downcast_ref::<String>()
        .cloned()
        .or_else(|| p.downcast_ref::<&str>().map(|s| s.to_string()))
        .unwrap_or_else(|| "a panic without a message".into())
}

impl CheckResult {
    /// Why checking routine `offset` of object `oi` panicked, if it did (the routine's own panic,
    /// or one that took the whole object).
    pub fn panic_of(&self, oi: usize, offset: usize) -> Option<&str> {
        self.panicked
            .get(&(oi, offset))
            .or_else(|| self.panicked.get(&(oi, ANY_ROUTINE)))
            .map(String::as_str)
    }

    /// Whether object `oi` was left out of the check by a test selection.
    pub fn is_skipped(&self, oi: usize) -> bool {
        self.skipped.get(oi).copied().unwrap_or(false)
    }

    /// The first diagnostic (in `diagnostics` order) at `offset` of the file at `path` of `app` whose code is one of
    /// `codes`: what a scan of `diagnostics` finds, without the scan (lowering asks once per call it lowers).
    pub fn diagnostic_at(&self, app: usize, path: &str, offset: usize, codes: &[&str]) -> Option<&Diagnostic> {
        self.diag_index
            .get_or_init(|| diag_index::DiagIndex::build(&self.diagnostics))
            .find(&self.diagnostics, app, path, offset, codes)
    }

    /// The checker's note that refuses the routine spanning `range` of the file at `path` of `app`
    /// ([`diag_index::ROUTINE_REFUSALS`]), if one lies in it.
    pub fn routine_refusal(&self, app: usize, path: &str, range: std::ops::Range<usize>) -> Option<&Diagnostic> {
        self.diag_index
            .get_or_init(|| diag_index::DiagIndex::build(&self.diagnostics))
            .routine_refusal(&self.diagnostics, app, path, range)
    }

    /// Whether object `oi` was left out by a lean compile (`Roots::lean`).
    pub fn is_left_out(&self, oi: usize) -> bool {
        self.left_out.get(oi).copied().unwrap_or(false)
    }
}

/// The target of a resolved name, member or call.
#[derive(Debug, Clone, PartialEq, Eq)]
pub enum Res {
    /// A variable in the routine's scope (parameter, return value, local).
    Local(String),
    /// A global variable of the object (or an implicit one such as `Rec`).
    Global(String),
    /// Field `id` of table object `table`.
    Field {
        table: usize,
        id: u32,
    },
    /// Field `id` of the Moved stub `stub` on a Record that binds the stub (`Workspace::binds_moved_stub`), when the live
    /// table has no field of that id or the stub's field is not one the run time serves as the live one
    /// (`Checker::moved_stub_field`). Lowering raises BC's error for a plain assignment of a field the live table lacks
    /// and refuses every other use.
    MovedStubField {
        stub: usize,
        id: u32,
    },
    /// A procedure: declaring object and the offset of its routine node.
    Proc {
        object: usize,
        offset: usize,
    },
    /// A `protected var` variable of the page or report that the page or report extension extends
    /// (ADR-023), by lower-case name.
    BaseGlobal(String),
    /// A `protected var` variable that another page extension of the same page declares (`ext`, an object index), by
    /// lower-case name (al-runner issue 6159).
    ExtGlobal {
        ext: usize,
        name: String,
    },
    /// `Other.<protected var>` in a table extension, where `Other` is a record of the extended table: the variable of table or
    /// table extension `object` (an object index) on that record, by lower-case name (al-runner issue 6984).
    RecGlobal {
        object: usize,
        name: String,
    },
    /// `this.<protected variable of the base>` in an extension, by lower-case name: BC compiles it and raises when it
    /// runs (corpus:"PY This Probe"/ReportExtension_ThisBaseVariable_ReadInATrigger).
    ThisBaseGlobal(String),
    /// A catalog builtin overload id (ADR-008).
    Builtin(String),
    /// An enum value by its declared integer value (what `AsInteger()` returns).
    EnumValue {
        object: usize,
        value: i32,
    },
    OptionValue(i32),
    /// `Database::X` and friends: the object id.
    ObjectId(i32),
    /// Column `column` (position in `ir::Query::columns`) of query object `query`.
    QueryColumn {
        query: usize,
        column: usize,
    },
    /// A member of a `DotNet` value: only its name is known at compile time (ADR-014).
    DotNetMember(String),
    /// `--tdd` (ADR-051): a call of a procedure the target object does not declare, in a test app. It runs as a stub.
    TddStub(Box<tdd::TddSite>),
    /// `Ns.Sub."Enum"` as the receiver of `FromInteger`: enum `object` named through its namespace (al-runner issue 7920,
    /// assumption `NamespacedEnumReceiver`; `infer.rs` `member_receiver`).
    NamespacedEnumReceiver(usize),
    /// A bare name that the record of a `with` statement supplied (corpus events/binding-senders/
    /// corpus:"LT WithAmb", corpus:"LT WithN"): `with` is the offset of the `WithStmt` node in its
    /// file, `inner` what the name resolved to as a member of that record. Lowering reads `inner` through
    /// [`Res::inner`] and takes the record from the statement.
    With {
        with: usize,
        inner: Box<Res>,
    },
    /// `inner`, resolved on an unprobed assumption the lowering marks when it reads the name (`Rec.Field` whose type is the
    /// field's enum where the file names the enum's name otherwise, `check/field_enum.rs`).
    Assumed {
        assumption: al_builtins::assumptions::Assumption,
        inner: Box<Res>,
    },
    /// The target of `X.M := v` that is the call `X.M(v)` of the method inside (`check/assign_call.rs`).
    AssignCall(Box<Res>),
    /// At a `WithStmt` whose subject is more than a record variable: the code the statement stands for, checked.
    WithRegion(std::sync::Arc<with_region::WithRegion>),
}

impl Res {
    /// What the name resolved to, without the `with` statement that supplied it, the assumption it rests on and the mark of
    /// an assignment that is a call.
    pub fn inner(&self) -> &Res {
        match self {
            Res::With { inner, .. } | Res::Assumed { inner, .. } | Res::AssignCall(inner) => inner.inner(),
            r => r,
        }
    }

    /// The `WithStmt` (its start offset) that supplied the name, if one did.
    pub fn with_stmt(&self) -> Option<usize> {
        match self {
            Res::With { with, .. } => Some(*with),
            Res::Assumed { inner, .. } => inner.with_stmt(),
            _ => None,
        }
    }

    /// The unprobed assumption the resolution rests on, if any.
    pub fn assumption(&self) -> Option<al_builtins::assumptions::Assumption> {
        match self {
            Res::Assumed { assumption, .. } => Some(*assumption),
            Res::With { inner, .. } | Res::AssignCall(inner) => inner.assumption(),
            _ => None,
        }
    }
}

/// Extra roots of the demand-driven check, besides the workspace's own code (ADR-013 decision 5).
#[derive(Debug, Clone, Default)]
pub struct Roots {
    /// The install baseline: the install codeunits of the dependency apps and Base Application's
    /// `Company-Initialize` (codeunit 2).
    pub baseline: bool,
    /// Company Triggers raised by dependency installs: in selected backup companies (ADR-046 amendment 9), and in a
    /// partner dependency app's install session (al-testrun `baseline_roots.rs`).
    pub company_install_events: bool,
    /// With `baseline`: dependency codeunits (by id) whose `OnRun` the install baseline runs after `Company-Initialize`
    /// to build the company's data (`--company-data demotool`: the DemoTool's `Create Demo Data from Config`). Empty: none.
    pub company_data: Vec<u32>,
    /// With `baseline`: methods (codeunit id, method name) of codeunits in `company_data` that the install baseline runs
    /// instead of their `OnRun` (the Contoso company's steps, al-testrun `CompanyData::method`).
    pub company_methods: Vec<(u32, String)>,
    /// A test selection (`al-test-cli --codeunit ...`): the test codeunits to run, as (app index,
    /// object id). Every other test codeunit of a workspace app is neither checked nor compiled
    /// (its routines are stubs that refuse), so the demand starts from the selected tests and the
    /// workspace's non-test code only. `None`: every test codeunit is a root.
    pub only_tests: Option<Vec<(usize, u32)>>,
    /// With `only_tests`: a procedure of a workspace codeunit (one with no Subtype) that no selected
    /// test names, directly or through the procedures it names, is neither checked nor compiled (a
    /// stub that refuses). Names are matched by spelling, so the set is a superset of what can be
    /// called. Triggers, event subscribers and codeunits with a Subtype always stay. For the compile
    /// that weighs whether a pure test needs the install baseline: code beside the test that touches
    /// tables must not drag the dependency apps in.
    pub reach_only: bool,
    /// With `only_tests` and `reach_only`: a workspace object that no selected test codeunit names, directly or through the
    /// objects it names, is left out as well: it is neither checked nor compiled, and its routines refuse with [`LEFT_OUT`]
    /// (see `lean_left_out`). For the compile that weighs whether pure tests need the install baseline, and runs them when
    /// they do not: the tables, pages, listeners and install code beside them reach most of Base Application through the
    /// demand. The caller must run the tests again on a complete compile when one of them meets a routine left out.
    pub lean: bool,
    /// Leave out the roots of Base Application's login code (`demand::LOGIN_WORK_DATE` and `demand::LOGIN_AREAS`, which
    /// the test session calls when it opens the company). For the lean compile of tests that do not read WorkDate
    /// (al-testrun `observe.rs`): the login code's demand reaches most of Base Application (al-runner issue 5872). Such a
    /// run sets no application areas either.
    pub no_login_root: bool,
    /// Check and lower every dependency routine instead of what the workspace reaches. The
    /// environment variable `AL_EAGER_DEPENDENCIES` does the same for a whole process. Used to
    /// compare the demand-driven compile with the complete one (outcomes must not differ).
    pub eager: bool,
    /// How many threads check the routines the demand reaches in dependency apps. `None`: the
    /// environment variable `AL_CHECK_THREADS`, else the number of cores. The result does not
    /// depend on it.
    pub workers: Option<usize>,
    /// Per object: its lowered form comes from a compile cache (`provided.rs`), so it is neither
    /// checked nor given a query layout. Only with `eager`; empty: none.
    pub provided: Vec<bool>,
    /// With `provided`: the query layouts of the objects that come from the cache (the lowering of
    /// the workspace's code reads them), by object index.
    pub provided_queries: Vec<Option<crate::queries::QueryLayout>>,
    /// Check only these objects (the incremental compile: the objects of the files that changed). The
    /// result then holds the types, resolutions and diagnostics of those objects only; everything else
    /// is as for the complete check. Only without a demand state (`eager`).
    pub only_objects: Option<Vec<usize>>,
    /// With `only_objects`: `CheckResult::skipped` of the check before the change. Of the objects that
    /// are not checked again it is still right (a test codeunit is left out or not by its own text).
    pub skipped_before: Option<Vec<bool>>,
    /// `--tdd` (ADR-051): a call in a test app of a procedure that does not exist becomes a stub site
    /// ([`Res::TddStub`]) instead of an error. Off, nothing changes.
    pub tdd: bool,
    /// With `tdd`: the `idRanges` of each app by app id, for the ids of stub declarations (`tdd_decl::stub_files`).
    pub tdd_id_ranges: std::collections::BTreeMap<String, Vec<(u32, u32)>>,
    /// `--affected` (ADR-050 decision 3): lowering hashes the symbolic form of each object it lowers, with its source
    /// positions, so the next run can tell which objects changed. Off, nothing is hashed.
    pub object_hashes: bool,
    /// What the AL compiler knows of each app under test besides its source (its app.json: target, runtime, keys),
    /// by app id. An app named here is also checked by the rules that depend on it (`alcodes::check_context`,
    /// `alcodes::check_resolved_scope`: AL0296 for an OnPrem method a Cloud app calls), as the must-not-compile
    /// harness checks its cases. A dependency app is never checked: its publisher compiled it. Empty: no app is.
    pub app_contexts: Vec<(String, crate::alcodes::AppContext)>,
    /// Keep the whole demand state (`CheckResult::kept_demand`) for a later pass that grows the compile by apps
    /// (ADR-063). Changes nothing else.
    pub keep_demand: bool,
    /// Dependency test runner codeunits (by id) a run goes through (ADR-066): their triggers and `Test Suite Mgt.`.RunNextTest
    /// are roots. Empty: none.
    pub test_runners: Vec<u32>,
}

/// Members that platform enums do not have, as the AL compiler says (corpus must-not-compile 0010
/// to 0013 and 0019, BC 27.5: ExecutionMode has Standard and Debug). Only members a case pins are listed;
/// the member lists in `al_builtins::sysenum` are not complete enough to judge a name absent.
const ABSENT_ENUM_MEMBERS: &[(&str, &[&str])] = &[(
    "ExecutionMode",
    &["Install", "Uninstall", "Upgrade", "Report", "Profile"],
)];

/// Names the platform gives some objects as variables. A bare name like these is never judged unknown
/// (not every object type models all of them).
const SYSTEM_VARIABLES: &[&str] = &[
    "this",
    "rec",
    "xrec",
    "currfieldno",
    "currpage",
    "currreport",
    "currxmlport",
    "currquery",
    "requestoptionspage",
];

pub fn check(ws: &Workspace, members: &MemberTable<'_>, catalog: &Catalog) -> CheckResult {
    check_with(ws, members, catalog, Roots::default())
}

pub fn check_with(ws: &Workspace, members: &MemberTable<'_>, catalog: &Catalog, roots: Roots) -> CheckResult {
    check_inner(ws, members, catalog, roots, None)
}

/// The check of a workspace that grew by apps after `prev` checked the objects before them (ADR-063): the result is the
/// one [`check_with`] gives for the whole workspace, except that it may hold more than that one does (what `prev`'s roots
/// reached that `roots` do not; a compile of more than the demand needs runs the same, as the eager compile does). The
/// objects of `prev` are not checked again: their types, resolutions, diagnostics and what they reached are kept, the
/// demand continues from where `prev` ended with the new apps' objects and roots, and every rule that reads the lists of
/// the workspace runs again (`Checker::refire`). Only with dependency apps (a demand) and when `prev` checked every
/// object it had (no selection).
pub fn check_grown(
    ws: &Workspace,
    members: &MemberTable<'_>,
    catalog: &Catalog,
    roots: Roots,
    prev: PrevCheck,
) -> CheckResult {
    check_inner(ws, members, catalog, roots, Some(prev))
}

fn check_inner(
    ws: &Workspace,
    members: &MemberTable<'_>,
    catalog: &Catalog,
    roots: Roots,
    prev: Option<PrevCheck>,
) -> CheckResult {
    let mut roots = roots;
    // The apps under test that have a context, by index in `ws.apps`.
    let contexts: Vec<(usize, crate::alcodes::AppContext)> = std::mem::take(&mut roots.app_contexts)
        .into_iter()
        .filter_map(|(id, ctx)| {
            let app = ws.apps.iter().position(|a| a.id.eq_ignore_ascii_case(&id))?;
            (ws.kinds.get(app) != Some(&crate::workspace::AppKind::Dependency)).then_some((app, ctx))
        })
        .collect();
    let t_start = std::time::Instant::now();
    let narrate = roots.only_objects.is_some() && std::env::var_os("ALRUNNER_INCR_TIMINGS").is_some();
    // With dependency apps, only what the workspace's code reaches in them is checked.
    let demand_mode = ws.kinds.contains(&crate::workspace::AppKind::Dependency)
        && !roots.eager
        && std::env::var_os("AL_EAGER_DEPENDENCIES").is_none();
    // A test codeunit the selection leaves out is not a root; nothing else in the workspace is.
    let skipped: Vec<bool> = match &roots.only_tests {
        None => Vec::new(),
        Some(keep) => match (&roots.only_objects, &roots.skipped_before) {
            // The incremental compile: an object that did not change keeps its decision; one that changed is decided by
            // its own text and, when that newly leaves it out, by what names it. `relower_objects` compiles everything
            // again when a changed object names a test codeunit that was left out.
            (Some(only), Some(before)) if before.len() == ws.objects.len() => {
                let mut skipped: Vec<bool> = (0..ws.objects.len())
                    .map(|oi| {
                        if only.contains(&oi) {
                            unselected_test(ws, oi, keep)
                        } else {
                            before[oi]
                        }
                    })
                    .collect();
                if only.iter().any(|&oi| skipped[oi] && !before[oi]) {
                    for oi in named_by_kept(ws, &skipped, None) {
                        skipped[oi] = false;
                    }
                }
                skipped
            }
            _ => {
                let mut skipped: Vec<bool> = (0..ws.objects.len()).map(|oi| unselected_test(ws, oi, keep)).collect();
                for oi in named_by_kept(ws, &skipped, None) {
                    skipped[oi] = false;
                }
                skipped
            }
        },
    };
    // A lean compile also leaves out the workspace objects no selected test names (`Roots::lean`); a test codeunit
    // the selection left out keeps its own reason.
    let left_out: Vec<bool> = match &roots.only_tests {
        Some(keep) if roots.lean && roots.reach_only && roots.only_objects.is_none() => lean_left_out(ws, keep)
            .into_iter()
            .zip(&skipped)
            .map(|(out, unselected)| out && !unselected)
            .collect(),
        _ => Vec::new(),
    };
    let skipped: Vec<bool> = if left_out.is_empty() {
        skipped
    } else {
        skipped.iter().zip(&left_out).map(|(s, l)| *s || *l).collect()
    };
    let skip = |oi: usize| skipped.get(oi).copied().unwrap_or(false);
    if narrate {
        eprintln!("incremental: check: skipped {:.3}", t_start.elapsed().as_secs_f64());
    }
    if roots.reach_only && roots.only_tests.is_some() {
        ws.set_unreached(unreached_routines(ws, &skip));
    }
    let provided = |oi: usize| roots.provided.get(oi).copied().unwrap_or(false);
    let mut timings = CheckTimings::default();
    let mut c = Checker::new(ws, members, catalog, system_enums(catalog), demand_mode);
    c.tdd_apps = roots.tdd.then(|| std::sync::Arc::new(tdd::test_apps(ws)));
    c.keep_demand = roots.keep_demand;
    // A grown check starts where the kept one ended: the objects before `n_old` are checked, their findings are kept.
    let mut prev_codes: Option<KeptCodes> = None;
    let n_old = match prev {
        Some(prev) => {
            prev_codes = Some(prev.codes);
            assert!(demand_mode, "a grown check continues a demand");
            c.types = prev.types;
            c.resolutions = prev.resolutions;
            c.diags = prev.from_checker;
            c.panicked = prev.panicked;
            *c.demand.borrow_mut() = Some(demand::State::restore(prev.demand, prev.kept, ws.objects.len()));
            prev.objects
        }
        None => 0,
    };
    if roots.baseline {
        c.company_data_apps = (0..ws.objects.len())
            .filter(|&oi| {
                ws.is_dependency(oi)
                    && ws.objects[oi].kind == ObjKind::Codeunit
                    && ws.objects[oi].id.is_some_and(|id| roots.company_data.contains(&id))
            })
            .map(|oi| ws.objects[oi].app)
            .collect();
    }
    // The files of the dependency objects the checker reaches are parsed ahead on other
    // threads; parsing is a third of the cost and the checker only waits for what is not ready.
    let demand = if demand_mode {
        let (tx, rx) = std::sync::mpsc::channel::<usize>();
        let rx = std::sync::Mutex::new(rx);
        let workers = std::thread::available_parallelism().map_or(2, |n| n.get().min(8));
        let token = crate::halt::current();
        std::thread::scope(|scope| {
            for _ in 0..workers {
                let (token, rx) = (token.clone(), &rx);
                scope.spawn(move || prefetch_files(ws, rx, token));
            }
            c.prefetch = Some(tx);
            // The workspace's own objects are the first round of the demand: they are checked
            // with everything else, on the worker threads.
            let objects: Vec<usize> = (n_old..ws.objects.len())
                .filter(|&oi| !ws.is_dependency(oi) && !skip(oi))
                .collect();
            let started = std::time::Instant::now();
            if roots.baseline {
                c.reach_baseline(&roots.company_data, &roots.company_methods);
            }
            // Install code of an app under test that runs: an install codeunit, or a subscriber to the install events
            // of `Extension Triggers` (ADR-046 decision 1), that the selection keeps.
            let install_code = (0..ws.objects.len()).any(|oi| {
                !ws.is_dependency(oi)
                    && !skip(oi)
                    && ws.objects[oi].kind == ObjKind::Codeunit
                    && ws.object_ast(oi).properties().any(|p| {
                        p.name().eq_ignore_ascii_case("Subtype") && p.value_text().eq_ignore_ascii_case("Install")
                    })
            }) || ws
                .extension_triggers_subscribers()
                .into_iter()
                .any(|(o, _)| !ws.is_dependency(o) && !skip(o));
            // An app under test that subscribes to a login event: the test session raises the login (al-testrun
            // `login.rs`, al-runner issue 7343).
            let login = (n_old..ws.objects.len())
                .any(|oi| !ws.is_dependency(oi) && !skip(oi) && ws.declares_login_subscriber(oi));
            c.reach_install_events(roots.baseline, install_code || roots.company_install_events, login);
            c.reach_test_runner(&roots.test_runners);
            c.reach_dependencies_on_workspace();
            if !roots.no_login_root {
                c.reach_login_code();
            }
            if n_old > 0 {
                c.refire(n_old);
            }
            timings.baseline = started.elapsed();
            let started = std::time::Instant::now();
            let demand = c.run_demand(roots.workers.map_or_else(check_workers, |w| w.clamp(1, 32)), objects);
            timings.demand = started.elapsed();
            c.prefetch = None;
            demand
        })
    } else {
        let started = std::time::Instant::now();
        let objects: Vec<usize> = (0..ws.objects.len())
            .filter(|&oi| !skip(oi) && !provided(oi))
            .filter(|oi| roots.only_objects.as_ref().is_none_or(|only| only.contains(oi)))
            .collect();
        let workers = roots.workers.map_or_else(check_workers, |w| w.clamp(1, 32));
        if workers > 1 && objects.len() >= PARALLEL_OBJECTS {
            c.check_objects_parallel(workers, &objects);
        } else {
            for oi in objects {
                c.guard((oi, ANY_ROUTINE), |c| c.check_object(oi));
                c.take_calls();
            }
        }
        timings.workspace = started.elapsed();
        None
    };
    if narrate {
        eprintln!("incremental: check: objects {:.3}", t_start.elapsed().as_secs_f64());
    }
    let rest_started = std::time::Instant::now();
    // What the selection left out of the check is still checked for its compile errors: the AL compiler rejects an app
    // for an error anywhere in it (al-runner issue 5602).
    let mut left_out_resolutions: Option<PosMap<Res>> = None;
    if roots.only_tests.is_some() {
        let started = std::time::Instant::now();
        // A grown check: the kept check checked every object it had, so only the new ones are left out of anything.
        let skip_new = |oi: usize| oi >= n_old && skip(oi);
        let (more, resolved) = left_out_diagnostics(ws, members, catalog, &roots, &skip_new, &provided, &c.diags);
        c.diags.extend(more);
        left_out_resolutions = resolved;
        timings.workspace += started.elapsed();
    }
    let positions = ws.file_order();
    let from_checker = c.diags.clone();
    // A grown check: the rules of each object and of each app ran for the kept objects and apps; their findings are kept.
    let n_old_apps = if n_old > 0 { ws.objects[n_old - 1].app + 1 } else { 0 };
    let (mut from_codes, objects_codes, after_codes) = crate::alcodes::check_workspace_parts(ws, n_old);
    let mut kept_codes = KeptCodes::default();
    if let Some(k) = &prev_codes {
        from_codes.extend(k.objects.iter().cloned());
    }
    kept_codes.objects = objects_codes.clone();
    from_codes.extend(objects_codes);
    from_codes.extend(after_codes);
    for (app, ctx) in &contexts {
        let found = match &prev_codes {
            Some(k) if *app < n_old_apps => k.contexts.iter().filter(|d| d.app == *app).cloned().collect(),
            _ => crate::alcodes::check_context(ws, *app, ctx),
        };
        kept_codes.contexts.extend(found.iter().cloned());
        from_codes.extend(found);
    }
    // Language features newer or older than an app's runtime (AL0666, al-runner issue 5573).
    if let Some(k) = &prev_codes {
        from_codes.extend(k.features.iter().cloned());
    }
    let features = crate::features::check_from(ws, catalog, n_old);
    kept_codes.features = features.clone();
    from_codes.extend(features);
    if let Some(k) = prev_codes {
        // What is kept for a later growth covers every object and app the result has.
        let mut all = k;
        all.objects.extend(kept_codes.objects);
        all.contexts.retain(|d| d.app < n_old_apps);
        all.contexts
            .extend(kept_codes.contexts.into_iter().filter(|d| d.app >= n_old_apps));
        all.features.extend(kept_codes.features);
        kept_codes = all;
    }
    c.diags.extend(from_codes.iter().cloned());
    positions.sort(&mut c.diags);
    // Without a demand state (the eager compile) every dependency object is lowered, so every one
    // needs its layout.
    if narrate {
        eprintln!("incremental: check: codes {:.3}", t_start.elapsed().as_secs_f64());
    }
    let wanted = |oi: usize| !provided(oi) && (!ws.is_dependency(oi) || demand.as_ref().is_none_or(|d| d.active(oi)));
    for oi in 0..ws.objects.len() {
        if wanted(oi) {
            c.query(oi);
        }
    }
    let queries = c
        .queries
        .into_iter()
        .enumerate()
        .map(|(oi, cell)| {
            if provided(oi) {
                roots.provided_queries.get(oi).cloned().flatten()
            } else {
                cell.into_inner().flatten().filter(|_| wanted(oi))
            }
        })
        .collect();
    timings.rest = rest_started.elapsed();
    let mut result = CheckResult {
        timings,
        diagnostics: c.diags,
        types: c.types,
        resolutions: c.resolutions,
        queries,
        demand,
        skipped,
        left_out,
        panicked: c.panicked,
        from_checker,
        from_codes,
        tdd: c.tdd_apps.is_some(),
        tdd_decls: c.tdd_apps.is_some().then(|| std::sync::Arc::new(tdd_decl::decls(ws))),
        object_hashes: roots.object_hashes,
        kept_demand: c.kept_demand.take(),
        kept_codes: roots.keep_demand.then_some(kept_codes),
        diag_index: Default::default(),
    };
    resolved_scope_findings(
        ws,
        &mut result,
        &contexts,
        n_old_apps,
        left_out_resolutions.as_ref(),
        &positions,
    );
    result
}

/// The context rules that need what the check resolved. They count as the checker's (`from_checker`): an incremental
/// compile resolves the changed objects only and keeps the earlier findings of the other files.
fn resolved_scope_findings(
    ws: &Workspace,
    result: &mut CheckResult,
    contexts: &[(usize, crate::alcodes::AppContext)],
    n_old_apps: usize,
    left_out_resolutions: Option<&PosMap<Res>>,
    positions: &crate::workspace::FileOrder<'_>,
) {
    if contexts.is_empty() {
        return;
    }
    let mut more = Vec::new();
    // A grown check: what these rules found in the kept apps is among the checker's findings it kept.
    for (app, ctx) in contexts.iter().filter(|(app, _)| *app >= n_old_apps) {
        more.extend(crate::alcodes::check_resolved_scope(ws, *app, ctx, result));
        // What the selection left out is still compiled by alc (al-runner issue 5602).
        if let Some(r) = left_out_resolutions {
            more.extend(crate::alcodes::resolved_scope(ws, *app, ctx, r));
        }
    }
    more.sort_by(|a, b| a.site().cmp(&b.site()));
    more.dedup_by(|a, b| a.site() == b.site());
    if !more.is_empty() {
        result.from_checker.extend(more.iter().cloned());
        result.diagnostics.extend(more);
        positions.sort(&mut result.diagnostics);
    }
}

/// The compile errors of the workspace code a selection left out of the check (`Roots::only_tests`): test codeunits it
/// did not select, objects a lean compile left out, and procedures `reach_only` found unreached. They are checked on a
/// checker of their own without a demand state, so nothing they name in the dependency apps is reached or compiled;
/// only the diagnostics are kept, without the ones `found` already holds.
fn left_out_diagnostics(
    ws: &Workspace,
    members: &MemberTable<'_>,
    catalog: &Catalog,
    roots: &Roots,
    skip: &dyn Fn(usize) -> bool,
    provided: &dyn Fn(usize) -> bool,
    found: &[Diagnostic],
) -> (Vec<Diagnostic>, Option<PosMap<Res>>) {
    let objects: Vec<usize> = (0..ws.objects.len())
        .filter(|&oi| !ws.is_dependency(oi) && !provided(oi))
        .filter(|oi| roots.only_objects.as_ref().is_none_or(|only| only.contains(oi)))
        .filter(|&oi| {
            skip(oi)
                || (roots.reach_only
                    && ast::routines_in(ws.object_ast(oi).syntax())
                        .iter()
                        .any(|r| ws.routine_unreached(oi, usize::from(r.syntax().text_range().start()))))
        })
        .collect();
    if objects.is_empty() {
        return (Vec::new(), None);
    }
    let mut c = Checker::new(ws, members, catalog, system_enums(catalog), false);
    c.tdd_apps = roots.tdd.then(|| std::sync::Arc::new(tdd::test_apps(ws)));
    c.all_routines = true;
    // Spread over the workers like the complete check: in the corpus TestLibraries pass this is the whole main app.
    let workers = roots.workers.map_or_else(check_workers, |w| w.clamp(1, 32));
    if workers > 1 && objects.len() >= PARALLEL_OBJECTS {
        c.check_objects_parallel(workers, &objects);
    } else {
        for oi in objects {
            c.guard((oi, ANY_ROUTINE), |c| c.check_object(oi));
            c.take_calls();
        }
    }
    let seen: HashSet<_> = found.iter().map(Diagnostic::site).collect();
    let diags = c.diags.into_iter().filter(|d| !seen.contains(&d.site())).collect();
    (diags, Some(c.resolutions))
}

/// A thread that parses the files the checker will reach, ahead of it (`check_inner`). A compile the memory limit stops
/// (`halt.rs`) unwinds the checker while the queue's sender is still alive: the thread then stops on its own instead of
/// waiting for it.
fn prefetch_files(
    ws: &Workspace,
    rx: &std::sync::Mutex<std::sync::mpsc::Receiver<usize>>,
    token: Option<std::sync::Arc<std::sync::atomic::AtomicBool>>,
) {
    let _armed = crate::halt::arm(token);
    loop {
        let next = rx
            .lock()
            .expect("prefetch queue")
            .recv_timeout(std::time::Duration::from_millis(20));
        match next {
            Ok(fi) => {
                crate::halt::check();
                ws.green(fi);
            }
            Err(std::sync::mpsc::RecvTimeoutError::Timeout) => crate::halt::check(),
            Err(_) => break,
        }
    }
}

/// The complete check of fewer objects than this stays on the calling thread.
const PARALLEL_OBJECTS: usize = 64;

/// How many threads check the reached routines of dependency apps. `AL_CHECK_THREADS` sets it
/// (1 checks on one thread); the default is the number of cores.
fn check_workers() -> usize {
    std::env::var("AL_CHECK_THREADS")
        .ok()
        .and_then(|v| v.parse().ok())
        .unwrap_or_else(|| std::thread::available_parallelism().map_or(1, |n| n.get()))
        .clamp(1, 32)
}

/// The workspace objects a lean compile leaves out (`Roots::lean`): the ones [`lean_named`] does not name. Dependency
/// objects are not decided here: the demand does that.
fn lean_left_out(ws: &Workspace, keep: &[(usize, u32)]) -> Vec<bool> {
    lean_named(ws, keep)
        .into_iter()
        .enumerate()
        .map(|(oi, named)| !ws.is_dependency(oi) && !named)
        .collect()
}

/// Per object: a workspace object the selected test codeunits (`keep`, app index and id) name, directly or through the
/// objects they name; what a lean compile compiles of the workspace (`Roots::lean`). A name is an identifier or quoted
/// identifier that is a workspace object's name, or an integer literal that is a workspace object's id, anywhere in a
/// named object's text: a superset of what its code and properties can refer to (as in `unreached_routines`). The
/// extensions of a named object, and the object a named extension extends, are named with it. Dependency objects are
/// `false`.
pub fn lean_named(ws: &Workspace, keep: &[(usize, u32)]) -> Vec<bool> {
    let n = ws.objects.len();
    let mut by_name: HashMap<String, Vec<usize>> = HashMap::default();
    let mut by_id: HashMap<u32, Vec<usize>> = HashMap::default();
    let mut queue = Vec::new();
    for (oi, o) in ws.objects.iter().enumerate() {
        if ws.is_dependency(oi) {
            continue;
        }
        by_name.entry(o.name.to_lowercase()).or_default().push(oi);
        if let Some(id) = o.id {
            by_id.entry(id).or_default().push(oi);
            if o.kind == ObjKind::Codeunit && keep.contains(&(o.app, id)) {
                queue.push(oi);
            }
        }
    }
    let mut named = vec![false; n];
    for &oi in &queue {
        named[oi] = true;
    }
    let name = |oi: usize, named: &mut Vec<bool>, queue: &mut Vec<usize>| {
        if !ws.is_dependency(oi) && !named[oi] {
            named[oi] = true;
            queue.push(oi);
        }
    };
    while let Some(oi) = queue.pop() {
        if let Some(t) = ws.extension_target(oi) {
            name(t, &mut named, &mut queue);
        }
        for &e in ws.extensions_of(oi) {
            name(e, &mut named, &mut queue);
        }
        for e in ws.object_ast(oi).syntax().descendants_with_tokens() {
            let Some(t) = e.into_token() else { continue };
            let hits = match t.kind() {
                SyntaxKind::Ident | SyntaxKind::QuotedIdent => by_name.get(&ast::ident_text(&t).to_lowercase()),
                SyntaxKind::Integer => t.text().parse::<u32>().ok().and_then(|id| by_id.get(&id)),
                _ => None,
            };
            for &h in hits.into_iter().flatten() {
                name(h, &mut named, &mut queue);
            }
        }
    }
    named
}

/// The procedures of the workspace's normal codeunits that no root names (`Roots::reach_only`). The
/// roots are every other routine of the objects that are checked: test codeunits, triggers, event
/// subscribers, objects that are not normal codeunits. A name in a root's text, or in the text of a
/// procedure so named, makes every procedure of that name reachable.
fn unreached_routines(ws: &Workspace, skip: &dyn Fn(usize) -> bool) -> HashSet<(usize, usize)> {
    let names_in = |r: &ast::Routine| -> HashSet<String> {
        r.syntax()
            .descendants_with_tokens()
            .filter_map(|e| e.into_token())
            .filter(|t| matches!(t.kind(), SyntaxKind::Ident | SyntaxKind::QuotedIdent))
            .map(|t| ast::ident_text(&t).to_lowercase())
            .collect()
    };
    // Free procedures by lower-case name; the rest are roots.
    let mut free: HashMap<String, Vec<(usize, usize, HashSet<String>)>> = HashMap::default();
    let mut wanted: HashSet<String> = HashSet::default();
    for oi in 0..ws.objects.len() {
        if ws.is_dependency(oi) || skip(oi) {
            continue;
        }
        let obj = ws.object_ast(oi);
        let normal_codeunit = ws.objects[oi].kind == ObjKind::Codeunit
            && !obj.properties().any(|p| p.name().eq_ignore_ascii_case("Subtype"));
        for r in ast::routines_in(obj.syntax()) {
            let is_root = !normal_codeunit
                || r.is_trigger()
                || r.attributes().any(|a| {
                    let n = a.name();
                    n.eq_ignore_ascii_case("EventSubscriber") || n.to_ascii_lowercase().ends_with("event")
                });
            let names = names_in(&r);
            if is_root {
                wanted.extend(names);
            } else {
                let offset = usize::from(r.syntax().text_range().start());
                free.entry(r.name().to_lowercase())
                    .or_default()
                    .push((oi, offset, names));
            }
        }
    }
    let mut reached: HashSet<(usize, usize)> = HashSet::default();
    let mut queue: Vec<String> = wanted.iter().cloned().collect();
    let mut asked: HashSet<String> = wanted;
    while let Some(name) = queue.pop() {
        if let Some(rs) = free.get(&name) {
            for (oi, offset, names) in rs {
                if reached.insert((*oi, *offset)) {
                    for n in names {
                        if asked.insert(n.clone()) {
                            queue.push(n.clone());
                        }
                    }
                }
            }
        }
    }
    free.into_values()
        .flatten()
        .map(|(oi, offset, _)| (oi, offset))
        .filter(|k| !reached.contains(k))
        .collect()
}

/// The test codeunits a selection would leave out (`skipped`) that the code it keeps names, directly or through the test
/// codeunits so named: a selected test that calls a procedure of another test codeunit (a test library that is a test
/// codeunit) runs it as it does when both are selected. A test's outcome must not depend on which other test codeunits
/// are selected (ADR-013, demand-driven compile; found on NP Retail, where a test of one codeunit calls a procedure of
/// another). A name is an identifier or quoted identifier that is the codeunit's name anywhere in a kept object's text, or
/// its id where an integer names a codeunit (`names_codeunit_by_id`). A codeunit run by an id the code computes is not
/// found. With `among`,
/// only those objects' texts are searched, kept or not (the changed objects of an incremental compile), an object's own
/// name does not count, and the codeunits found are not searched in turn.
pub(crate) fn named_by_kept(ws: &Workspace, skipped: &[bool], among: Option<&[usize]>) -> Vec<usize> {
    let mut by_name: HashMap<String, Vec<usize>> = HashMap::default();
    let mut by_id: HashMap<u32, Vec<usize>> = HashMap::default();
    for (oi, o) in ws.objects.iter().enumerate() {
        if skipped.get(oi).copied().unwrap_or(false) {
            by_name.entry(o.name.to_lowercase()).or_default().push(oi);
            if let Some(id) = o.id {
                by_id.entry(id).or_default().push(oi);
            }
        }
    }
    if by_name.is_empty() {
        return Vec::new();
    }
    let mut queue: Vec<usize> = match among {
        Some(objects) => objects.to_vec(),
        None => (0..ws.objects.len()).collect(),
    };
    queue.retain(|&oi| !ws.is_dependency(oi) && (among.is_some() || !skipped.get(oi).copied().unwrap_or(false)));
    let mut found: Vec<usize> = Vec::new();
    let mut seen: HashSet<usize> = HashSet::default();
    while let Some(oi) = queue.pop() {
        // The last three tokens before this one that are not trivia, the latest first.
        let mut before: [String; 3] = Default::default();
        for e in ws.object_ast(oi).syntax().descendants_with_tokens() {
            let Some(t) = e.into_token() else { continue };
            if t.kind().is_trivia() {
                continue;
            }
            let hits = match t.kind() {
                SyntaxKind::Ident | SyntaxKind::QuotedIdent => by_name.get(&ast::ident_text(&t).to_lowercase()),
                SyntaxKind::Integer if names_codeunit_by_id(&before) => {
                    t.text().parse::<u32>().ok().and_then(|id| by_id.get(&id))
                }
                _ => None,
            };
            before.rotate_right(1);
            before[0] = t.text().to_ascii_lowercase();
            for &h in hits.into_iter().flatten() {
                if (among.is_none() || h != oi) && seen.insert(h) {
                    found.push(h);
                    if among.is_none() {
                        queue.push(h);
                    }
                }
            }
        }
    }
    found.sort_unstable();
    found
}

/// Whether an integer literal after `before` (the tokens before it, the latest first, in lower case) names a codeunit by
/// its id: `Codeunit 50100` (a variable's type, a property such as `RunObject`) or `Codeunit.Run(50100`. Other integers
/// are not taken for ids: field numbers and constants would keep about a tenth of the corpus's test codeunits.
fn names_codeunit_by_id(before: &[String; 3]) -> bool {
    before[0] == "codeunit" || (before[0] == "(" && before[1] == "run" && before[2] == ".")
}

/// Whether object `oi` is a test codeunit of a workspace app that `keep` (app index, id) leaves out.
fn unselected_test(ws: &Workspace, oi: usize, keep: &[(usize, u32)]) -> bool {
    let o = &ws.objects[oi];
    if o.kind != ObjKind::Codeunit || ws.is_dependency(oi) {
        return false;
    }
    let Some(id) = o.id else { return false };
    if keep.contains(&(o.app, id)) {
        return false;
    }
    let ast = ws.object_ast(oi);
    let is_test = ast
        .properties()
        .any(|p| p.name().eq_ignore_ascii_case("Subtype") && p.value_text().eq_ignore_ascii_case("Test"));
    // A test codeunit that subscribes to events listens during every test, so it stays compiled. The text
    // of the object is searched token by token (no word of the search spans two tokens): a chunk of a node's text is
    // the text of one token. No token holds the word when the file's text does not: the tree of a workspace file is its
    // text, with the routines `pages::expand` makes from the file's own property expressions.
    if !is_test {
        return false;
    }
    let f = &ws.files[o.file];
    if ws.apps[f.app]
        .files
        .get(f.file_in_app)
        .is_some_and(|(_, text)| !contains_ignore_case(text, b"eventsubscriber"))
    {
        return true;
    }
    ast.syntax()
        .text()
        .try_for_each_chunk(|chunk| {
            if contains_ignore_case(chunk, b"eventsubscriber") {
                Err(())
            } else {
                Ok(())
            }
        })
        .is_ok()
}

/// Whether `haystack` holds `needle` (lower case ASCII) in any case.
fn contains_ignore_case(haystack: &str, needle: &[u8]) -> bool {
    let h = haystack.as_bytes();
    h.len() >= needle.len()
        && h.windows(needle.len())
            .any(|w| w.iter().zip(needle).all(|(a, b)| a.to_ascii_lowercase() == *b))
}

/// Types that appear in the catalog's signatures but are not receivers or
/// primitives: the platform's option/enum types (`Verbosity`, `ObjectType`, ...),
/// whose values are written `Verbosity::Normal`.
fn system_enums(catalog: &Catalog) -> HashSet<String> {
    let receivers: HashSet<String> = catalog.signatures.iter().map(|s| s.receiver.to_lowercase()).collect();
    let mut out = HashSet::default();
    for s in &catalog.signatures {
        for t in s.params.iter().map(|p| p.ty.as_str()).chain([s.ret.as_str()]) {
            let t = t.to_lowercase();
            if !t.is_empty() && !t.contains(' ') && !receivers.contains(&t) {
                out.insert(t);
            }
        }
    }
    for extra in [
        "objecttype",
        "fieldtype",
        "fieldclass",
        "action",
        "pagebackgroundtaskerrorlevel",
        "testpermissions",
        "defaultlayout",
        "transactionmodel",
        "commitbehavior",
        "errorbehavior",
        "pagestyle",
        "tableconnectiontype",
    ] {
        out.insert(extra.to_string());
    }
    out
}

/// What an expression denotes before it is used as a value.
#[derive(Debug, Clone)]
pub(crate) enum E {
    Val(Ty),
    /// A type used as a scope: `"ALT Status"` in `"ALT Status"::Open`, `Verbosity`.
    TypeName(Ty),
    /// `Database`, `Codeunit`, `Page`, ... before `::Name`.
    ObjKeyword(ObjKind),
    /// `Enum` before `::"Name"`.
    EnumKeyword,
    /// `Database::A.B` while the qualified name is still being read.
    PartialObj(ObjKind, Vec<String>),
    Callable(Vec<Cand>),
}

#[derive(Debug, Clone)]
pub(crate) struct Cand {
    min: usize,
    max: usize,
    ret: Ty,
    target: Res,
    /// Declared parameter types (catalog spelling or `Ty` display), for tie-breaks.
    param_tys: Vec<String>,
    /// Per parameter position: the argument names a field of the receiver
    /// (catalog parameters named `Field`, `Field1`, `Fields`, `FromField`, `Column`).
    fields: Vec<bool>,
    /// The variadic tail is a field list.
    rest_field: bool,
    /// Set when this overload exists only in a newer runtime than the target's
    /// (ADR-015 3.3). Such a candidate is never called; it only explains a refusal.
    hidden: Option<al_version::Runtime>,
    /// Set when the candidate is a member of the record of a `with` statement (its start offset).
    with_off: Option<usize>,
}

impl Cand {
    fn is_field_pos(&self, i: usize) -> bool {
        self.fields.get(i).copied().unwrap_or(self.rest_field)
    }
}

pub(crate) struct Scope {
    oi: usize,
    file: usize,
    /// The object's variables, shared by the routines of the object.
    globals: std::rc::Rc<posmap::FxMap<String, Ty>>,
    /// The routine's own frames (parameters and locals), the last first.
    vars: Vec<posmap::FxMap<String, Ty>>,
    /// The implicit record of table/page code (and `Rec` in codeunits with TableNo).
    rec: Option<Ty>,
    /// Whether the implicit record's fields and methods can be used unqualified.
    rec_unqualified: bool,
    /// Object whose procedures are callable unqualified.
    self_obj: usize,
    /// In a page or report extension: the page or report it extends (ADR-023).
    base_obj: Option<usize>,
    /// The names of the base object's variables that this extension sees (they are also in
    /// `globals`).
    base_vars: std::rc::Rc<std::collections::HashSet<String>>,
    /// The protected variables of other extensions of the same page this page extension sees, by lower-case name, with
    /// the extension that declares each (they are also in `globals`).
    ext_vars: std::rc::Rc<HashMap<String, usize>>,
    /// The `with` statements around the code being checked, the innermost last.
    withs: Vec<with_region::With>,
    /// Whether the routine being checked is the `OnRun` trigger of a codeunit.
    codeunit_on_run: bool,
    /// Whether the code being checked is a trigger or column source of a report's own data item (`rec` is its record).
    report_item: bool,
}

/// A section with its first argument (its name, for controls and data items).
type NamedSection = (Option<String>, ast::Section);

pub(crate) struct Checker<'a> {
    ws: &'a Workspace,
    members: &'a MemberTable<'a>,
    catalog: &'a Catalog,
    diags: Vec<Diagnostic>,
    types: PosMap<Ty>,
    resolutions: PosMap<Res>,
    system_enums: HashSet<String>,
    /// `sections_of` memo by object, for `named_section`.
    sections: std::cell::RefCell<HashMap<usize, Vec<NamedSection>>>,
    /// The layout of each query object, computed when first asked for.
    queries: Vec<std::cell::OnceCell<Option<crate::queries::QueryLayout>>>,
    /// Procedures the routine being checked calls, as (object, routine offset).
    calls: Vec<(usize, usize)>,
    /// Which dependency objects the workspace reaches (`None`: everything is checked).
    demand: std::cell::RefCell<Option<demand::State>>,
    /// Files to parse ahead on other threads: those of the dependency objects just reached.
    prefetch: Option<std::sync::mpsc::Sender<usize>>,
    /// What `resolve_ref` found for a name written in a file, by (file, kind) and then name. While
    /// a check runs the answer does not change (nothing is left out of the compile before it ends),
    /// and the same few names are asked for again and again by the routines of a file.
    resolved: std::cell::RefCell<Resolved>,
    /// Checks that panicked (see [`CheckResult::panicked`]).
    panicked: HashMap<(usize, usize), String>,
    /// For the next `pick`: the arguments that are a bare field name of the receiver's table where no value of that name
    /// is in scope (`Row.Validate(Note, 'x')` in a codeunit). Such an argument fits a built-in's field parameter only, not
    /// a procedure's (corpus:"LT Y36 SameArity"/Y36_SameArity_Validate_FieldAndValue, corpus:"LT Y36 SameArity"/Y36_SameArity_Insert_InsideTable).
    field_only_args: Vec<usize>,
    /// For the next `pick`: the arguments that are a `FieldRef.Value()` call, which fit a procedure's Variant parameter only
    /// (`is_fieldref_value`).
    variant_args: Vec<usize>,
    /// The result type of the routine being checked (`None`: a trigger or a procedure without a result).
    cur_ret: Option<Ty>,
    /// The name of the routine being checked when `exit` with a value is AL0139 in it: a procedure or trigger of a
    /// codeunit without a return value (must-not-compile 0048, 0348).
    cur_no_result: Option<String>,
    /// `--tdd` (ADR-051): per app, whether its call sites may become stubs (a workspace app that declares a test
    /// codeunit). `None`: `--tdd` is off.
    tdd_apps: Option<std::sync::Arc<Vec<bool>>>,
    /// The stub sites of the routine being checked whose return type is not known yet.
    tdd_pending: Vec<posmap::PosKey>,
    /// Check the routines a selection left out as unreached too (`Workspace::routine_unreached`): the check of what a
    /// selection leaves out, for its compile errors only (`left_out_diagnostics`).
    all_routines: bool,
    /// The apps (indexes) of the company data codeunits (`Roots::company_data`): their code reaches the reports it
    /// hands to a call, as workspace code does (`reach_named_object`).
    company_data_apps: Vec<usize>,
    /// Keep the whole demand state when the demand ends (`Roots::keep_demand`), in `kept_demand`.
    keep_demand: bool,
    kept_demand: Option<demand::KeptDemand>,
    /// What the walk over the outermost `with` statement found so far, when that statement gets a region.
    with_draft: Option<with_region::WithDraft>,
    /// The page variables that a `with` statement around the code names as `CurrPage.X`.
    currpage_subjects: Vec<String>,
}

/// Names resolved so far, by (file, kind) and then name; see [`Checker::resolved`].
type Resolved = HashMap<(usize, ObjKind), HashMap<String, Option<usize>>>;

/// What every routine of an object sees.
pub(crate) struct ObjCtx {
    oi: usize,
    file: usize,
    globals: std::rc::Rc<posmap::FxMap<String, Ty>>,
    rec: Option<Ty>,
    rec_unqualified: bool,
    self_obj: usize,
    base_items: HashMap<String, String>,
    base_obj: Option<usize>,
    base_vars: std::rc::Rc<std::collections::HashSet<String>>,
    /// The protected variables of other extensions of the same page this page extension sees, by lower-case name, with
    /// the extension that declares each (they are also in `globals`).
    ext_vars: std::rc::Rc<HashMap<String, usize>>,
    /// In a codeunit with TableNo, the globals its procedures see: the object's own variables, without the implicit
    /// `Rec` and `xRec` (`object_ctx`).
    table_no_procedure_globals: Option<std::rc::Rc<posmap::FxMap<String, Ty>>>,
}

/// The `this` keyword: the object whose code is running (Microsoft Learn, "this keyword"). Only the unquoted spelling
/// is the keyword, and it is always the keyword, even where a variable is declared as `this` or `"this"`; the quoted
/// `"this"` is a plain variable (corpus:"LT Y73 Tests", al-runner issue 6750).
pub(crate) fn is_this_keyword(node: &SyntaxNode) -> bool {
    node.kind() == SyntaxKind::NameRef
        && ast::significant_green_tokens(node)
            .find(|t| {
                matches!(
                    t.kind,
                    SyntaxKind::Ident | SyntaxKind::QuotedIdent | SyntaxKind::Integer
                )
            })
            .is_some_and(|t| t.kind == SyntaxKind::Ident && t.text.eq_ignore_ascii_case("this"))
}

/// Whether `node` sits in a procedure (no trigger) of a codeunit, with no `with` statement around it: the call site that
/// must-not-compile 2628, 2640 and 3833 measure.
fn in_codeunit_procedure_without_with(ws: &Workspace, sc: &Scope, node: &SyntaxNode) -> bool {
    ws.objects[sc.oi].kind == ObjKind::Codeunit
        && sc.withs.is_empty()
        && node
            .ancestors()
            .find_map(ast::Routine::cast)
            .is_some_and(|r| r.syntax().kind() == SyntaxKind::Procedure)
}

/// Whether a variable of this name is in scope, whatever frame.
fn sc_has_var(sc: &Scope, name: &str) -> bool {
    sc.globals.contains_key(name) || sc.vars.iter().any(|frame| frame.contains_key(name))
}

/// Whether `node` is a bare name of a variable the enclosing routine declares in its own `var` section (not a parameter,
/// a return value or a global).
fn is_local_var_ref(node: &SyntaxNode) -> bool {
    if node.kind() != SyntaxKind::NameRef || is_this_keyword(node) {
        return false;
    }
    let name = name_of(node);
    node.ancestors().find_map(ast::Routine::cast).is_some_and(|r| {
        r.local_var_decls()
            .any(|v| v.names().iter().any(|n| n.eq_ignore_ascii_case(&name)))
    })
}

fn name_of(node: &SyntaxNode) -> String {
    ast::significant_green_tokens(node)
        .find(|t| {
            matches!(
                t.kind,
                SyntaxKind::Ident | SyntaxKind::QuotedIdent | SyntaxKind::Integer
            )
        })
        .map(|t| ast::unquote_ident(t.text))
        .unwrap_or_default()
}

fn is_expr(k: SyntaxKind) -> bool {
    use SyntaxKind::*;
    matches!(
        k,
        Literal
            | NameRef
            | BinExpr
            | PrefixExpr
            | MemberExpr
            | ScopeExpr
            | CallExpr
            | IndexExpr
            | ParenExpr
            | SetExpr
            | RangeExpr
            | TernaryExpr
    )
}

fn split_qualified(name: &str) -> Vec<String> {
    crate::types::qualified_parts(name)
}

fn first_token(node: &SyntaxNode) -> String {
    al_syntax::ast::significant_green_tokens(node)
        .find(|t| !t.kind().is_trivia())
        .map(|t| t.text().to_string())
        .unwrap_or_default()
}

/// A text literal of exactly one character (`'A'`), as written. Next to a Char under `+` or `-` it is read as a Char and
/// the result is an Integer (corpus:"LT AF Char Literal Arithmetic"/AF_Char_Literal_Arithmetic: `Ch - 'A'` is 2, `'A' + Ch` 132;
/// `Ch + 'AB'` and `Ch + ''` stay texts).
pub(crate) fn one_char_literal(node: &SyntaxNode) -> bool {
    if node.kind() != SyntaxKind::Literal {
        return false;
    }
    let Some(tok) = al_syntax::ast::significant_green_tokens(node).find(|t| t.kind() == SyntaxKind::StringLit) else {
        return false;
    };
    al_syntax::ast::string_lit_text(tok.text()).chars().count() == 1
}

/// The `for` loops over a Char or an Integer variable whose bounds are one-character literals, the shapes language/ForCharBounds.al
/// measured (open corpus PR 1525, assumption `for-char-literal-bounds`): a local Char loop variable with bounds (literal, literal)
/// `to` and `downto`; with `to` only (literal, local Char variable), (local Char variable, literal) (Char_LiteralStart_CharVariableEnd,
/// Char_CharVariableStart_LiteralEnd), (literal, 52)
/// (Char_LiteralStart_IntegerEnd, `'0' to 52`) and (48, literal) (Char_IntegerStart_LiteralEnd, `48 to '4'`); a local Integer
/// loop variable with (literal, literal). `kids` are the loop variable, the start and the end. Every other loop variable, bound
/// kind, integer value, position and pair is not measured and keeps its refusal.
pub(crate) fn for_one_char_literal_bounds(
    kids: &[SyntaxNode],
    down: bool,
    ty: &dyn Fn(&SyntaxNode) -> Ty,
    local_variable: &dyn Fn(&SyntaxNode) -> bool,
) -> bool {
    let [var, from, to, ..] = kids else {
        return false;
    };
    if var.kind() != SyntaxKind::NameRef || !local_variable(var) {
        return false;
    }
    // A literal is measured only inside the Basic Multilingual Plane (BC counts UTF-16 units; a non-BMP literal is a
    // two-character text, AL0122).
    let bmp_char =
        |n: &SyntaxNode| one_char_literal(n) && literal_text(n).is_some_and(|t| t.chars().all(|c| c as u32 <= 0xFFFF));
    let int_literal = |n: &SyntaxNode, value: &str| {
        n.kind() == SyntaxKind::Literal
            && matches!(literal_ty(n), Ty::Integer)
            && literal_text(n).is_some_and(|t| t == value)
    };
    let (lit_from, lit_to) = (bmp_char(from), bmp_char(to));
    let char_var = |n: &SyntaxNode| n.kind() == SyntaxKind::NameRef && matches!(ty(n), Ty::Char) && local_variable(n);
    match ty(var) {
        Ty::Char => {
            (lit_from && lit_to)
                || (!down && lit_from && char_var(to))
                || (!down && char_var(from) && lit_to)
                || (!down && lit_from && int_literal(to, "52"))
                || (!down && int_literal(from, "48") && lit_to)
        }
        Ty::Integer => lit_from && lit_to,
        _ => false,
    }
}

/// `Ch + 'X'`, `'X' - Ch` and the like: a Char variable and a one-character literal under `+` or `-` ([`one_char_literal`];
/// corpus:"LT AF Char Literal Arithmetic"/AF_Char_Literal_Arithmetic). A character taken by index from a Text or Code variable counts too (`S[1] - '0'`,
/// `'A' + C[1]`: format-evaluate/AtTextCharLiteral.al:15-112), and so does such a sum or difference followed by
/// another one-character literal (`'a' + S[1] + 'b'` is 250, corpus:"LT AT Text Char Literal"/AT_TextIndex_Chains). A character of another text
/// expression joins a literal as text (corpus:"Test Json Xml Deep Contracts"/JsonObject_EscapeChars_RoundTrip, `'line1' + Format(10, 0, '<Integer>')[1] +
/// 'line2'`, a longer literal), and other Char expressions are not pinned.
pub(crate) fn char_and_one_char_literal(
    op: &str,
    kids: &[SyntaxNode],
    l: &Ty,
    r: &Ty,
    ty: &dyn Fn(&SyntaxNode) -> Option<Ty>,
) -> bool {
    let var = |n: &SyntaxNode| {
        n.kind() == SyntaxKind::NameRef
            || (n.kind() == SyntaxKind::IndexExpr
                && n.children().count() == 2
                && n.children().next().is_some_and(|b| {
                    b.kind() == SyntaxKind::NameRef && matches!(ty(&b), Some(Ty::Text(_) | Ty::Code(_)))
                }))
    };
    // An earlier `Char op literal` of the same kind: its result is an Integer.
    let chained = |n: &SyntaxNode, t: &Ty| {
        matches!(t, Ty::Integer) && n.kind() == SyntaxKind::BinExpr && {
            let inner: Vec<SyntaxNode> = n.children().collect();
            inner.len() == 2 && {
                let char_side = |k: &SyntaxNode| k.kind() == SyntaxKind::IndexExpr && var(k);
                matches!(op_token(n).as_str(), "+" | "-")
                    && ((char_side(&inner[0]) && one_char_literal(&inner[1]))
                        || (char_side(&inner[1]) && one_char_literal(&inner[0])))
            }
        }
    };
    matches!(op, "+" | "-")
        && kids.len() == 2
        && ((matches!(l, Ty::Char) && var(&kids[0]) && one_char_literal(&kids[1]))
            || (matches!(r, Ty::Char) && var(&kids[1]) && one_char_literal(&kids[0]))
            || (chained(&kids[0], l) && one_char_literal(&kids[1])))
}

/// `Num + '-'`, `'A' - Num`, `Num = '-'` and `Num > '-'`: an Integer next to a one-character literal under `+`, `-`, `=` or `>`.
/// The literal is a Char, so the two add, subtract and compare as numbers (corpus:"LT WC Int Char Literal"/WC_Integer_Plus_CharLiteral, corpus:"LT WC Int Char Literal"/WC_Integer_CharLiteral_Compare: a literal
/// Integer, an Integer variable and an earlier such sum on the left, a variable on the right). Other operators and other number
/// types are not pinned.
pub(crate) fn integer_and_one_char_literal(op: &str, kids: &[SyntaxNode], l: &Ty, r: &Ty) -> bool {
    matches!(op, "+" | "-" | "=" | ">")
        && kids.len() == 2
        && ((matches!(l, Ty::Integer) && one_char_literal(&kids[1]))
            || (matches!(r, Ty::Integer) && one_char_literal(&kids[0])))
}

fn op_token(node: &SyntaxNode) -> String {
    al_syntax::ast::significant_green_tokens(node)
        .find(|t| !t.kind().is_trivia())
        .map(|t| t.text().to_ascii_lowercase())
        .unwrap_or_default()
}

/// The name written as the right operand of `is` and `as`: `I`, `"A B"` or `Ns.I`.
pub(crate) fn type_name_text(node: &SyntaxNode) -> String {
    match node.kind() {
        SyntaxKind::MemberExpr => node
            .children()
            .map(|k| type_name_text(&k))
            .collect::<Vec<_>>()
            .join("."),
        _ => name_of(node),
    }
}

fn member_name(node: &SyntaxNode) -> String {
    match node.kind() {
        SyntaxKind::MemberExpr | SyntaxKind::ScopeExpr => {
            node.children().nth(1).map(|n| name_of(&n)).unwrap_or_default()
        }
        _ => name_of(node),
    }
}

/// The source text of a literal's first token.
fn literal_text(node: &SyntaxNode) -> Option<String> {
    al_syntax::ast::significant_green_tokens(node)
        .find(|t| !t.kind().is_trivia())
        .map(|t| t.text().to_string())
}

fn literal_ty(node: &SyntaxNode) -> Ty {
    let Some(t) = al_syntax::ast::significant_green_tokens(node).find(|t| !t.kind().is_trivia()) else {
        return Ty::Unknown;
    };
    match t.kind() {
        SyntaxKind::Integer => Ty::Integer,
        SyntaxKind::Decimal => Ty::Decimal,
        SyntaxKind::StringLit => Ty::Text(None),
        SyntaxKind::DateLit => Ty::Date,
        SyntaxKind::TimeLit => Ty::Time,
        SyntaxKind::DateTimeLit => Ty::DateTime,
        SyntaxKind::BigIntLit => Ty::BigInteger,
        SyntaxKind::Ident => Ty::Boolean,
        _ => Ty::Unknown,
    }
}

fn is_numeric(t: &Ty) -> bool {
    matches!(t, Ty::Integer | Ty::BigInteger | Ty::Decimal | Ty::Char | Ty::Byte)
}

fn binary_ty(op: &str, l: &Ty, r: &Ty) -> Ty {
    // An Enum operand of `+ - * / div mod` is its ordinal, an Integer (warning AL0603 in alc), next to a number or another Enum
    // (corpus:"LT UF Enum Arithmetic"/Variable_Operators, corpus:"LT UF Enum Arithmetic"/Field_Operators, corpus:"LT UF Enum Arithmetic"/ResultIntoOtherTypes `Usage / 2` is a Decimal; al-runner issue 6156).
    if matches!(op, "+" | "-" | "*" | "/" | "div" | "mod")
        && (matches!(l, Ty::Enum(_)) || matches!(r, Ty::Enum(_)))
        && [l, r].iter().all(|t| matches!(t, Ty::Enum(_)) || is_numeric(t))
    {
        let ord = |t: &Ty| {
            if matches!(t, Ty::Enum(_)) {
                Ty::Integer
            } else {
                t.clone()
            }
        };
        return binary_ty(op, &ord(l), &ord(r));
    }
    match op {
        "=" | "<>" | "<" | "<=" | ">" | ">=" | "in" | "and" | "or" | "xor" => Ty::Boolean,
        // Duration div / mod a number is a Decimal18 (corpus:"LT Dur Div Int Overflow": it formats as
        // '2,160,000,000' and an assignment to an Integer overflows with the Decimal18 text).
        "div" | "mod" if matches!(l, Ty::Duration) => Ty::Decimal,
        // The type the operator gives at run time (al-builtins `ops.rs`), so `:=` into an Integer converts it (al-runner issue
        // 6660): a BigInteger operand makes a BigInteger (corpus:"LT P Binary Unary Expressions"/PBinary_ResultTypes
        // `Big div 2` is `BigInteger 2`), and a Decimal mod keeps its fraction (corpus:"LT ScT Dec Arith"/Decimal_Basic
        // `mod_int` is 1.5).
        "mod" if matches!(l, Ty::Decimal) || matches!(r, Ty::Decimal) => Ty::Decimal,
        "div" | "mod" if matches!(l, Ty::BigInteger) || matches!(r, Ty::BigInteger) => Ty::BigInteger,
        "div" | "mod" => Ty::Integer,
        "/" if is_numeric(l) && is_numeric(r) => Ty::Decimal,
        "+" | "-" | "*" | "/" => match (l, r) {
            (Ty::Decimal, _) | (_, Ty::Decimal) if is_numeric(l) && is_numeric(r) => Ty::Decimal,
            (Ty::BigInteger, _) | (_, Ty::BigInteger) if is_numeric(l) && is_numeric(r) => Ty::BigInteger,
            (a, b) if is_numeric(a) && is_numeric(b) => Ty::Integer,
            (Ty::Text(_) | Ty::Code(_) | Ty::Label, _) | (_, Ty::Text(_) | Ty::Code(_) | Ty::Label) if op == "+" => {
                Ty::Text(None)
            }
            // An operand whose type is known only when the code runs gives a result of the same
            // kind (ADR-024); the VM's operators decide from the settled kinds.
            (Ty::DotNet(_), _) | (_, Ty::DotNet(_)) => Ty::DotNet("".into()),
            (Ty::Date, Ty::Date) if op == "-" => Ty::Integer,
            (Ty::Date, _) => Ty::Date,
            (Ty::DateTime, Ty::DateTime) if op == "-" => Ty::Duration,
            (Ty::DateTime, _) => Ty::DateTime,
            // Time - Time is a number of milliseconds, not a Duration (types/operators-expressions/
            // corpus:"LT Binary DateTime Ops"/P195_Binary_TimeAndDateTimeOperands: `Format(T1 - T2, 0, 9)` is `-9000000`); the result is an Integer
            // (corpus:"LT P Binary Unary Expressions"/PBinary_ResultTypes, TypeOf is Integer; a Time is under 86 400 000 so it always fits).
            (Ty::Time, Ty::Time) if op == "-" => Ty::Integer,
            (Ty::Time, _) => Ty::Time,
            // Duration +/- Duration is a BigInteger of milliseconds (corpus:"LT DurAdd Arithmetic").
            (Ty::Duration, Ty::Duration) if op == "+" || op == "-" => Ty::BigInteger,
            // So is Duration +/- a whole number and a whole number +/- Duration (corpus types/duration/
            // corpus:"LT DurInt DurPlusInt"/DurationPlusInteger_ResultType_Result, corpus:"LT DurInt IntPlusDur", corpus:"LT DurInt IntMinusDur").
            (Ty::Duration, n) | (n, Ty::Duration) if (op == "+" || op == "-") && is_numeric(n) => Ty::BigInteger,
            // Duration * a whole number is a BigInteger and Duration / a number a Decimal (P195_Binary_DurationOperands: `A * 2` formats
            // `180000`, `A / 4` `22500`); a Duration variable takes either back.
            (Ty::Duration, n) | (n, Ty::Duration) if op == "*" && is_numeric(n) => Ty::BigInteger,
            (Ty::Duration, n) if op == "/" && (is_numeric(n) || matches!(n, Ty::Duration)) => Ty::Decimal,
            (Ty::Duration, _) => Ty::Duration,
            _ => Ty::Unknown,
        },
        _ => Ty::Unknown,
    }
}

fn kind_receiver(k: ObjKind) -> &'static str {
    match k {
        ObjKind::Codeunit => "Codeunit",
        ObjKind::Page => "Page",
        ObjKind::Report => "Report",
        ObjKind::Query => "Query",
        ObjKind::XmlPort => "XmlPort",
        ObjKind::Table => "Record",
        _ => "",
    }
}

/// The catalog receiver whose instance methods a value of `t` has.
fn receiver_of(t: &Ty) -> Option<String> {
    Some(
        match t {
            Ty::Integer => "Integer",
            Ty::BigInteger => "BigInteger",
            Ty::Decimal => "Decimal",
            Ty::Boolean => "Boolean",
            Ty::Byte => "Byte",
            Ty::Text(_) | Ty::Code(_) | Ty::Char => "Text",
            Ty::Label => "Label",
            Ty::Date => "Date",
            Ty::Time => "Time",
            Ty::DateTime => "DateTime",
            Ty::Duration => "Duration",
            Ty::Guid => "Guid",
            Ty::Enum(_) => "Enum",
            Ty::Record { .. } => "Record",
            Ty::Object(k, _) => kind_receiver(*k),
            Ty::TestPage(_) => "TestPage",
            Ty::TestRequestPage(_) => "TestRequestPage",
            Ty::TestPart(_) => "TestPart",
            Ty::TestFilter(_) => "TestFilter",
            Ty::List(_) => "List",
            Ty::Dictionary(..) => "Dictionary",
            Ty::Variant => "Variant",
            Ty::Builtin(n) => return Some(n.to_string()),
            _ => return None,
        }
        .to_string(),
    )
}

/// For `Rec.ReadIsolation` and `Rec.SecurityFiltering` written before `::`: the system option the
/// property takes and the position of member `member` in it.
fn system_option_of_property(base: &SyntaxNode, member: &str) -> Option<(&'static str, usize)> {
    let text = base.text_string();
    let last = text.rsplit('.').next()?.trim().trim_matches('"').to_ascii_lowercase();
    let enum_name = match last.as_str() {
        "readisolation" => "IsolationLevel",
        "securityfiltering" => "SecurityFilter",
        _ => return None,
    };
    let i = al_builtins::sysenum::members(enum_name)?
        .iter()
        .position(|m| m.eq_ignore_ascii_case(member))?;
    Some((enum_name, i))
}

mod assign_call;
mod blank_member;
mod calls;
pub(crate) use calls::BARE_REPORT_MEMBERS;
mod builtin_args;
#[cfg(test)]
mod compile_parity_tests;
mod conv;
mod diag_index;
mod enum_overload;
mod field_enum;
pub(crate) use enum_overload::EnumFit;
pub(crate) use infer::in_request_page;
mod fit;
mod fold_overflow;
mod for_loop;
mod infer;
mod joker_compound;
mod member;
mod object;
mod option_values;
mod own_named;
pub(crate) mod posmap;
mod protected_member;
mod recordref_record_arg;
pub mod tdd;
pub mod tdd_decl;
#[cfg(test)]
mod tests;
mod unused_return;
mod variant_args;
pub(crate) mod with_region;

pub(crate) use self::fit::*;
pub use self::posmap::*;
