//! Lowering resolved syntax to the typed IR (ADR-011). Anything the IR or the
//! builtins registry cannot express yet becomes a reason on the routine
//! (`Routine::unsupported` in `Lowered`), never a guess.
//!
//! Lowers resolved syntax to the typed IR (ADR-011). Anything inexpressible becomes a refusal reason
//! on the routine. Holds `Lowered`, the `Lowerer` state and the module list. Entry points: `Lowered`,
//! `Lowerer`.

use crate::check::posmap::FxMap as HashMap;
use crate::check::{CheckResult, Res};
use crate::members::MemberTable;
use crate::types::Ty;
use crate::workspace::{ObjKind, Resolution, Workspace};
use al_builtins::refusal::Refusal;
use al_builtins::value::RtType;
use al_ir as ir;
use al_syntax::{SyntaxKind, SyntaxNode, ast};

/// Wall time of the parts of a compile (`--timings`).
#[derive(Debug, Clone, Copy, Default)]
pub struct CompileTimings {
    /// Reading the apps: parsing the workspace's files, scanning the dependencies'.
    pub load: std::time::Duration,
    pub members: std::time::Duration,
    pub check: crate::check::CheckTimings,
    pub lower: std::time::Duration,
    /// With the compile cache: checking the cache against the apps and reading its blocks.
    pub cache_blocks: std::time::Duration,
}

pub struct Lowered {
    /// Zero unless the compile ran through `compile_apps_with`.
    pub timings: CompileTimings,
    /// Shared with the engine that runs it: the program is big, and copying it cost as much as
    /// lowering the workspace's own code.
    pub program: std::sync::Arc<ir::Program>,
    /// Per object, per routine: why it cannot run (empty = it can).
    pub unsupported: Refusals,
    /// Per object, per routine: where the statement is that gave the routine's first reason in `unsupported`, when a
    /// statement gave it (`--explain` points at it; al-runner issue 6061). Empty for an object a compile cache supplied.
    pub refusal_at: Vec<Vec<Option<ir::SrcPos>>>,
    /// Per object: a call of its code had no callee the checker resolved (`Lowerer::unresolved_call`). The incremental
    /// compile cannot tell which object such a call reaches after a declaration changes (`incremental::readers`).
    pub(crate) unresolved_calls: Vec<bool>,
    /// Per object, per routine: the routines it calls directly, as (object, routine).
    pub calls: Calls,
    /// Per object: it belongs to a dependency app, so no test or install code of it runs (ADR-013).
    pub dependency: Vec<bool>,
    /// Per object: its lowered form came from a compile cache (`provided.rs`). `calls` holds only
    /// the direct calls of such an object; `calls_of` adds the rest.
    pub provided: Vec<bool>,
    /// What a variable of a page, report or xmlport can drive (see `Driven`); set with `provided`.
    driven: Option<DrivenCtx>,
    /// Per object a compile cache supplied, per routine: `DepFacts::drivers`, when the compile did not keep the cache's
    /// facts (`Calls::drivers` answers otherwise). Empty for the others.
    pub(crate) drivers: Vec<Vec<Vec<al_builtins::value::RtType>>>,
    /// With `lower_for_cache`: the lowered dependency objects and what the lowering of others
    /// reads about them, ready to be stored.
    pub exported: Option<crate::provided::DepSet>,
    /// The diagnostics with the AL compiler's own codes (`alcodes.rs`) that the check found in the
    /// workspace's apps. Code that BC rejects; the compile goes on.
    pub al_diagnostics: Vec<crate::workspace::Diagnostic>,
    /// Per object: where its source positions are in `Program::positions` (start, count). What the
    /// incremental compile (`incremental.rs`) needs to renew the lowering of some objects.
    pub(crate) pos_ranges: Vec<(u32, u32)>,
    /// What the checker raised about the objects (not the workspace-wide codes), for the same.
    pub(crate) checker_diags: Vec<crate::workspace::Diagnostic>,
    /// `CheckResult::skipped` of the compile, for the same.
    pub(crate) skipped: Vec<bool>,
    /// Per object: left out by a lean compile (`check::Roots::lean`), its routines refuse with `check::LEFT_OUT`.
    pub left_out: Vec<bool>,
    /// `--tdd` (ADR-051): the stub sites by the object that holds them (object, signature), for the incremental
    /// compile to renew `Program::tdd_stubs` (`check::tdd::sites_by_object`). Empty without `--tdd`.
    pub(crate) tdd_sites: Vec<(usize, String)>,
    /// `--tdd` (ADR-051 decision 10): the declarations the program needs that it does not have, for the compile
    /// that follows (`check::tdd_decl`). Empty without `--tdd` or without any.
    pub tdd_needs: Vec<crate::check::tdd_decl::TddNeed>,
    /// With `Roots::object_hashes` (ADR-050 decision 3): per object lowered from source, the hash of its symbolic form
    /// with its source positions (file paths as the app names them, so the hash does not depend on where the app is or
    /// on the place of the object in the program) and the objects that form refers to. `None` for an object a compile
    /// cache supplied or nothing lowered. Empty when off.
    pub object_hashes: Vec<Option<ObjectHash>>,
    /// In a run whose dependency objects come from a compile cache: the source that decodes them on first touch
    /// (ADR-054), which counts what it decoded. `None` otherwise.
    pub cached_objects: Option<std::sync::Arc<crate::provided::CachedObjects>>,
    /// How much of the program this compile lowered from source (the work ratchet of `al-test-cli`).
    pub work: LowerWork,
}

/// What one compile lowered from source, counted for the work ratchet of the corpus run (`al-test-cli`,
/// `metrics/<major>/work.json`). The counts do not depend on threads or timing: the same apps give the same counts.
#[derive(Debug, Clone, Copy, Default, PartialEq, Eq)]
pub struct LowerWork {
    /// The objects of the program, compiled or not.
    pub objects: usize,
    /// Objects of the workspace's apps lowered from source.
    pub objects_lowered: usize,
    /// Routines of those objects whose bodies were lowered.
    pub routines_lowered: usize,
    /// Objects of dependency apps lowered from source (what the demand-driven compile reached).
    pub dependency_objects_lowered: usize,
    /// Routines of those objects whose bodies were lowered (the others are stubs that refuse).
    pub dependency_routines_lowered: usize,
    /// Objects a compile cache supplied.
    pub objects_from_cache: usize,
    /// Objects a kept compile supplied (ADR-063: a pass that grows the main pass's compile).
    pub objects_from_kept: usize,
}

/// See [`Lowered::object_hashes`].
#[derive(Debug, Clone, PartialEq, Eq, serde::Serialize, serde::Deserialize)]
pub struct ObjectHash {
    /// SHA-256 of the symbolic form, as hex.
    pub hash: String,
    /// The objects its references name (`Refs::objects`).
    pub refers: Vec<al_ir::sym::ObjKey>,
}

/// The routines a variable of a page, report or xmlport type can run besides the ones the code
/// calls: a test page drives every routine of its page, the page's extensions and its parts.
#[derive(Clone)]
pub(crate) struct DrivenCtx {
    /// Per page, and per report for its request page: the extensions in the order they apply.
    page_extensions: HashMap<usize, Vec<usize>>,
    /// Per report whose request page `ext_request_page` admits with triggers on its extensions' request pages: the order it
    /// gave, which the linked page keeps (`join_order`). Every other page: `ext_order::page_extension_key`.
    request_page_order: HashMap<usize, Vec<usize>>,
    page_parts: Vec<Vec<usize>>,
    page_runs: Vec<Vec<usize>>,
    /// Per object: an xmlport or report, whose triggers Import, Export and Run call.
    runs_triggers: Vec<bool>,
    report_extension: Vec<Vec<usize>>,
    /// Per object: whether it belongs to a dependency app.
    dependency: Vec<bool>,
    /// Per object: whether it is a codeunit (a `RunObject` target that runs its `OnRun`).
    codeunit: Vec<bool>,
    /// Per object: whether it is a report, report extension, xmlport or query. Using one reaches
    /// its triggers and the routines made for its properties, not its other procedures.
    triggers_only: Vec<bool>,
    /// Per object and routine: the `ROLE_*` bits of the routine. Structure only: the same for
    /// every compile of the same sources, whatever of them was compiled.
    routine_roles: Vec<Vec<u8>>,
}

/// Routine roles (`DrivenCtx::routine_roles`).
pub(crate) const ROLE_TRIGGER: u8 = 1;
/// A routine `pages::expand` generated for a control property (its name starts `__`).
pub(crate) const ROLE_SYNTHETIC: u8 = 2;
pub(crate) const ROLE_ON_RUN: u8 = 4;

/// The role bits of a routine.
pub(crate) fn role_of(r: &ast::Routine) -> u8 {
    let name = r.name();
    let mut role = 0;
    if r.is_trigger() {
        role |= ROLE_TRIGGER;
        if name.eq_ignore_ascii_case("OnRun") {
            role |= ROLE_ON_RUN;
        }
    }
    if name.starts_with("__") {
        role |= ROLE_SYNTHETIC;
    }
    role
}

impl Lowerer<'_> {
    /// Records a set the program decides and returns the index its site holds.
    pub(crate) fn expansion(&self, e: localize::Expanded) -> usize {
        let mut x = self.expansions.borrow_mut();
        x.list.push(e);
        x.list.len() - 1
    }

    /// The reference an expression holds to control `name` of page `page`, which is at `pos` in
    /// the page's layout.
    pub(crate) fn control_ref(&self, page: usize, name: &str, pos: usize) -> usize {
        self.control_refs.borrow_mut().intern(page, name, pos)
    }

    /// The reference an expression holds to field `id` of table `table` (a position in the
    /// workspace's objects), to be turned into a key when the object is made symbolic.
    pub(crate) fn field_ref(&self, table: usize, id: u32) -> usize {
        self.field_refs.borrow_mut().intern(table, id)
    }

    /// `slot` is a variable of the routine's `var` section: a slot past the parameters that is not the named return value.
    pub(crate) fn is_var_section_slot(&self, slot: usize) -> bool {
        slot >= self.var_params.len() && Some(slot) != self.named_ret
    }
}

impl Lowered {
    /// The routines routine `r` of object `o` can call: the ones its code names and the ones a
    /// variable of a page, report or xmlport type drives.
    pub fn calls_of(&self, o: usize, r: usize) -> Vec<(usize, usize)> {
        let mut out = Vec::new();
        self.calls_into(o, r, &mut out);
        out
    }

    /// Whether the compile was made for a selection and left workspace objects out of it: test codeunits the selection
    /// does not keep (`check::Roots::only_tests`) or objects a lean compile leaves out (`check::Roots::lean`). A run on it
    /// that meets a routine it left out (`check::UNSELECTED`, `check::LEFT_OUT`) is not the full run's answer.
    pub fn narrowed(&self) -> bool {
        self.skipped.iter().any(|s| *s)
    }

    /// [`calls_of`](Self::calls_of), appended to `out`.
    pub fn calls_into(&self, o: usize, r: usize, out: &mut Vec<(usize, usize)>) {
        self.calls.extend_into(o, r, out);
        self.cached_driven_into(o, r, out);
    }

    /// The part of [`calls_into`](Self::calls_into) that is calls the code of routine `r` of object `o` makes.
    pub fn direct_calls_into(&self, o: usize, r: usize, out: &mut Vec<(usize, usize)>) {
        self.calls.extend_direct_into(o, r, out);
    }

    /// The rest of [`calls_into`](Self::calls_into): what a variable of a page, report or xmlport type in routine `r` of
    /// object `o` drives.
    pub fn driven_into(&self, o: usize, r: usize, out: &mut Vec<(usize, usize)>) {
        self.calls.extend_driven_into(o, r, out);
        self.cached_driven_into(o, r, out);
    }

    /// What the variables of routine `r` of object `o` drive, for an object a compile cache supplied.
    fn cached_driven_into(&self, o: usize, r: usize, out: &mut Vec<(usize, usize)>) {
        if !self.provided.get(o).copied().unwrap_or(false) {
            return;
        }
        // From the facts the cache stored, so the object is not decoded to answer (ADR-054).
        let types = self
            .calls
            .drivers(o, r)
            .or_else(|| self.drivers.get(o).and_then(|t| t.get(r)).map(Vec::as_slice));
        if let (Some(d), Some(types)) = (&self.driven, types) {
            driven_edges_of_types(d, types.iter(), out);
        }
    }
}

pub(crate) type L<T> = Result<T, String>;

pub(crate) struct Lowerer<'a> {
    /// Global slot of the implicit `Rec` of the current object.
    rec_slot: Option<usize>,
    /// Global slot of a variable `Rec` that a codeunit with TableNo declares, when procedures read it apart from the
    /// implicit Rec (`table_no_rec::declared_rec_refusal`).
    declared_rec_slot: Option<usize>,
    table_of: &'a [Option<usize>],
    ws: &'a Workspace,
    members: &'a MemberTable<'a>,
    checked: &'a CheckResult,
    catalog: &'a al_builtins::catalog::Catalog,
    routine_at: &'a RoutineAt,
    oi: usize,
    file: usize,
    globals: HashMap<String, usize>,
    /// The globals of the request page of a report, by lowercase name; a trigger of the request page (`in_request_page`)
    /// finds them before the report's own variables.
    request_page_globals: HashMap<String, usize>,
    /// The names of `request_page_globals` that are also a field of the request page's source table: a control binds the
    /// field (`request_page_control_names`).
    request_page_field_names: std::collections::HashSet<String>,
    /// Such a name, when the routine is the getter or setter made for a control bound to it alone: the control binds the
    /// field and never runs the routine, which lowers as the variable so that the page is not refused for it.
    field_getter: Option<String>,
    in_request_page: bool,
    /// The routine's plain names find `request_page_globals` first: a request page's own code (`in_request_page`) or a
    /// routine made for a control of it (`pages::request_page_control_routine`).
    sees_request_page_vars: bool,
    /// The id of the report whose OnInitReport is being lowered, when its request page states `SourceTable`: a statement
    /// that names `Rec` raises ReportRequestPageNotInitialized when it runs (`run_failures`).
    in_report_init_with_rec: Option<i64>,
    locals: HashMap<String, usize>,
    /// The local variables of the routine whose declaration writes `Char`, `Byte`, or `Option` with named members, by
    /// lowercase name (`char_option_byte_get`). A parameter, a return value and a platform option type are not among them.
    local_char_option_byte_vars: std::collections::HashSet<String>,
    /// Every variable of the routine's `var` section, by lowercase name; a parameter and a return value are not among them
    /// (the `for` loop bounds of `for-char-literal-bounds` measured only such locals).
    local_var_section_names: std::collections::HashSet<String>,
    /// Declared text of Label variables, by lowercase name; reads lower to that constant.
    global_labels: HashMap<String, String>,
    local_labels: HashMap<String, String>,
    /// The XLIFF unit id of Label variables whose id is known (ADR-053 step 2), by lowercase name.
    global_label_xliff: HashMap<String, String>,
    local_label_xliff: HashMap<String, String>,
    /// The Label-typed variables declared `TextConst`, by lowercase name (a Label and a TextConst share `Ty::Label`).
    global_textconsts: std::collections::HashSet<String>,
    local_textconsts: std::collections::HashSet<String>,
    /// The Label and TextConst variables of the forms [`shared::plain_text_constant`] names, by lowercase name.
    global_plain_text_constants: std::collections::HashSet<String>,
    local_plain_text_constants: std::collections::HashSet<String>,
    /// The global Label and TextConst variables of the empty forms [`shared::empty_text_constant`] names, by lowercase name.
    global_empty_text_constants: std::collections::HashSet<String>,
    /// The Variant variables of the routine's `var` section, by lowercase name (no parameter, no named return value).
    local_variant_vars: std::collections::HashSet<String>,
    /// The TextConst variables whose text depends on the language in force, by lowercase name: their texts by language
    /// code ([`shared::textconst_languages`]).
    global_textconst_languages: HashMap<String, Vec<(String, String)>>,
    local_textconst_languages: HashMap<String, Vec<(String, String)>>,
    /// The Label variables declared `Locked = true`, by lowercase name: no translation changes them (ADR-053 step 1).
    global_locked_labels: std::collections::HashSet<String>,
    local_locked_labels: std::collections::HashSet<String>,
    /// The Label variables declared with `MaxLength`, by lowercase name (a conditional expression pairs them only where pinned),
    /// with their MaxLength.
    global_maxlength_labels: std::collections::HashMap<String, u32>,
    local_maxlength_labels: std::collections::HashMap<String, u32>,
    /// Attributes of variables the lowering reads (`shared::var_attribute_names`), by lowercase name.
    global_var_attrs: HashMap<String, Vec<String>>,
    local_var_attrs: HashMap<String, Vec<String>>,
    /// The reasons `place` gave for a variable whose attribute is not supported: a statement that fails with one of them
    /// refuses when it runs (`stmt_plain`) instead of refusing its routine.
    run_refusals: std::collections::HashSet<String>,
    /// The reasons `place` gave for a name that raises an AL error when it is read (the reason, then text and code): a
    /// statement that fails with one of them raises it when it runs (`stmt_plain`).
    run_failures: HashMap<String, (String, String)>,
    /// The record of each `with` statement being lowered, by the start offset of the statement.
    with_places: HashMap<usize, ir::Place>,
    reasons: Vec<String>,
    /// Where the statement is that gave the routine's first reason, when one did (`--explain`, al-runner issue 6061).
    refusal_at: Option<ir::SrcPos>,
    /// A call of the object had no callee the checker resolved (`Lowered::unresolved_calls`).
    unresolved_call: bool,
    calls: Vec<(usize, usize)>,
    /// Per object: why the test client cannot drive it yet (pages).
    page_reasons: &'a [Vec<String>],
    layouts: &'a Seq<'a>,
    /// Per object: why a variable of an xmlport is refused.
    xml_reasons: &'a [Option<String>],
    /// Per object: why a variable of a report is refused.
    report_reasons: &'a [Option<String>],
    /// The objects whose extensions or implementers the lowering read (`provided.rs`).
    embeds: std::cell::RefCell<std::collections::BTreeSet<usize>>,
    /// The fields the expressions of the object name, as (table, field number): `Place::Field`,
    /// `Expr::FieldOf` and `Const::FieldPos` hold an index into this list (`localize.rs`).
    field_refs: std::cell::RefCell<localize::FieldRefs>,
    /// The controls the expressions of the object name (`Expr::Control` holds an index into this list).
    control_refs: std::cell::RefCell<localize::ControlRefs>,
    /// The relations of a table's fields are worked out with the table (the cache build and the checks read them
    /// there); otherwise `lower_core` works them out after link, from the properties the extensions leave.
    early_relations: bool,
    /// What the `modify` blocks of page extensions change in the controls of the page being lowered.
    page_mods: std::cell::RefCell<localize::PageMods>,
    /// The sites that stand for sets only the whole program knows (`localize::Expanded`).
    expansions: std::cell::RefCell<localize::Expansions>,
    /// Answers many routines ask for, computed once per program.
    memo: &'a Memo,
    /// Return type of the routine being lowered (a DotNet result in `exit` is coerced to it).
    ret_ty: Option<RtType>,
    /// While an OnQueryClosePage with a named Boolean return is lowered: its return local and the local that notes an assignment to it.
    qcp_ret: Option<(usize, usize)>,
    /// Locals the lowering adds to the routine being lowered (after its declared ones, from `hidden_base`).
    hidden_locals: Vec<ir::Slot>,
    hidden_base: usize,
    /// While a call statement is lowered: the `CurrFieldNo` arguments it passes to `var` parameters, as (the local that
    /// stands in for it, the slot of the implicit Rec). `None` elsewhere.
    curr_field_args: Option<Vec<(usize, usize)>>,
    /// While a routine is lowered: the `CreateInStream` calls of the routine that create an InStream it hands back on one of
    /// its own locals, by the text range of the call (see `stream_of_a_local_handed_back`).
    stream_scope: Vec<(rowan::TextRange, StreamScope)>,
    /// One entry per loop around the statement being lowered, innermost last: whether it is a foreach nested in another
    /// loop (`if ... then continue else ...` is refused there, see the ForeachStmt lowering).
    loops: Vec<bool>,
    /// `by_var` of the parameters of the routine being lowered.
    var_params: Vec<bool>,
    /// Parallel to `var_params`: the parameter is a `MockGraphQuery` written by value (`is_mock_graph_query`).
    mock_value_params: Vec<bool>,
    /// The slot of the named return value of the routine being lowered.
    named_ret: Option<usize>,
    /// The routine being lowered reads MaxStrLen of a `var` parameter, or hands one on to a `var` parameter
    /// (`ir::Routine::reads_var_max_len`).
    reads_var_max_len: bool,
    /// The routine being lowered has a `with` (`ir::Routine::has_with`).
    has_with: bool,
    /// The declared return type of the routine being lowered (an interface result converts in `exit`).
    ret_decl: Option<Ty>,
    /// The routine nodes of every object, numbered as `routine_at` numbers them.
    routine_nodes: &'a Nodes<'a>,
    /// The global slot of each variable of a page extension (see `lower`).
    ext_slots: &'a [HashMap<String, usize>],
    /// The page extensions of each page, in the order they apply.
    page_extensions: &'a HashMap<usize, Vec<usize>>,
    /// `Program::positions` while the object is lowered (taken from and given back to the program).
    positions: Vec<ir::SrcPos>,
    /// The line table of the object's file; `None` when positions are off.
    lines: Option<std::rc::Rc<FileLines>>,
    /// Statements of the routine being lowered get position markers (off for made-up routines).
    emit_pos: bool,
    /// Index of the routine being lowered in its object.
    routine_idx: usize,
    /// The assumptions the lowering of each statement being lowered rests on (innermost last); `res` notes the ones the check
    /// recorded on a name (`Res::Assumed`).
    assumed: std::cell::RefCell<Vec<Vec<al_builtins::assumptions::Assumption>>>,
    /// `--tdd` (ADR-051 decision 10): the stub declarations each statement being lowered uses (innermost last); `res`
    /// notes them, so a `Stmt::TddMark` goes before the statement.
    tdd_marked: std::cell::RefCell<Vec<Vec<String>>>,
    /// `--tdd`: the globals of the object whose type is a stub object, by lowercase name, with the object's signature.
    /// A statement that names one is marked, as a routine with such a parameter or local is.
    tdd_globals: HashMap<String, String>,
    /// The types of the expressions of the routine being lowered, one record per node (see `tys.rs`).
    tys: Vec<tys::TyRec>,
    /// Records are made (inside a routine only).
    tys_on: bool,
    /// Scratch for `seal_stmts`.
    roots: Vec<tys::Shape>,
}

/// What lowering asks about an object again and again. Each answer is computed on first use and
/// shared by every routine of the program: walking the syntax tree for it per use was a third of
/// the lowering time.
#[derive(Default)]
pub(crate) struct Memo {
    /// The codeunits that implement an interface (or one that extends it), in object order.
    implementers: std::cell::RefCell<HashMap<usize, std::rc::Rc<Vec<usize>>>>,
    /// The `TableType` property of a table, trimmed.
    table_type: std::cell::RefCell<HashMap<usize, std::rc::Rc<Vec<String>>>>,
}

/// Line starts of a source file, for turning offsets into the author's line and column.
pub(crate) struct FileLines {
    file: u32,
    /// Offset of the first byte of every line of the file as the author wrote it.
    starts: Vec<u32>,
    /// Byte ranges the compiler added to the parsed text (page expression routines).
    synthetic: Vec<(usize, usize)>,
}

impl FileLines {
    fn new(ws: &Workspace, file: usize) -> FileLines {
        let text = ws.text(file);
        let mut starts = Vec::with_capacity(text.len() / 32 + 1);
        starts.push(0u32);
        // `match_indices` with a char searches by memchr.
        starts.extend(text.match_indices('\n').map(|(i, _)| i as u32 + 1));
        FileLines {
            file: file as u32,
            starts,
            synthetic: ws.synthetic(file).to_vec(),
        }
    }

    /// The 1-based (line, column) the author sees at `offset` of the parsed text.
    fn locate(&self, offset: usize) -> (u32, u32) {
        let added: usize = self
            .synthetic
            .iter()
            .take_while(|(_, b)| *b <= offset)
            .map(|(a, b)| b - a)
            .sum();
        let offset = offset - added;
        let line = self.starts.partition_point(|&s| s as usize <= offset) - 1;
        (line as u32 + 1, (offset - self.starts[line] as usize) as u32 + 1)
    }
}

/// The first and last token of `n` that are not whitespace or comments.
fn significant_span(n: &SyntaxNode) -> Option<(usize, usize)> {
    let mut first = n.first_token()?;
    while first.kind().is_trivia() {
        first = first.next_token()?;
    }
    let mut last = n.last_token()?;
    while last.kind().is_trivia() {
        last = last.prev_token()?;
    }
    Some((
        usize::from(first.text_range().start()),
        usize::from(last.text_range().end()).max(usize::from(first.text_range().start())),
    ))
}

fn key(file: usize, n: &SyntaxNode) -> (usize, usize, usize) {
    let r = n.text_range();
    (file, r.start().into(), r.end().into())
}

pub(crate) fn is_stmt(k: SyntaxKind) -> bool {
    use SyntaxKind::*;
    matches!(
        k,
        Block
            | AssignStmt
            | ExprStmt
            | IfStmt
            | CaseStmt
            | WhileStmt
            | RepeatStmt
            | ForStmt
            | ForeachStmt
            | ExitStmt
            | BreakStmt
            | AssertErrorStmt
            | WithStmt
            | ContinueStmt
    )
}

/// The builtin members AL writes as a property: `X.Name := v` is the call `X.Name(v)`. Each is a
/// property of its type in the AL language, so valid code assigns it. Listed by name, not by
/// shape: a method with one optional parameter is not a property (`Rec.Find(Which)`).
///
/// - `FieldRef.Value`: corpus:"Test RecordRef CRUD"/RecordRef_Insert_NewRecord_RecordExists.
/// - `Page.Editable`, `Page.PromptMode`: corpus:page:"Test Modal NRL ReEditable"/OnOpenPage;
///   `Page.Caption`: corpus:page:"TP Dynamic Caption Card"/OnOpenPage; `Page.LookupMode`: the property of the
///   same name on a page.
/// - `Notification.Id`, `.Message`, `.Scope`: corpus:"Test Notification Handler"/Notification_Send_WithMessage_HandlerCaptures, corpus:"Test Notification Handler"/Notification_Id_SetGet.
/// - `Record.ReadIsolation`, `RecordRef.ReadIsolation` and `.SecurityFiltering`: Base
///   Application (`Item.ReadIsolation := IsolationLevel::ReadUncommitted`).
/// - `ErrorInfo.Message`, `.DetailedMessage`, `.Title`, `.ControlName`, `.FieldNo`, `.PageNo`,
///   `.TableId`, `.Verbosity`, `.DataClassification`, `.Collectible`, `.ErrorType`,
///   `.CustomDimensions`: the call form pins getter and storage (corpus:"Test ErrorInfo Type":
///   249-271, corpus:"Test ErrorInfo Type"/EnumAccessors_RoundTrip_AndAreMutuallyIndependent, corpus:"Test ErrorInfo Type"/Verbosity_EachMemberRoundTrips, corpus:"Test ErrorInfo Type"/Collectible_RoundTripsInBothDirections, corpus:"Test ErrorInfo Type"/Create_CollectibleArgument_DecidesCollectibility; corpus:"Test ErrorInfo ErrorType"). Nothing sets `RecordId` in
///   the corpus (only `Create(.., Record)` does, :360-377): its native raises `Unsupported` when
///   run, so the assignment is refused when it is reached, not before. `SystemId` assigns and reads
///   back (corpus:"LT EnT ErrorInfo Props"/Create_FullOverload, corpus:"LT EnT ErrorInfo Props"/Properties_RecordId_SystemId).
/// - `Record.Ascending`, `.Mark`, `.MarkedOnly`: corpus:"Test Record Find"/Record_Mark_MarkTrue_MarksRecord, corpus:"Test Record Find"/Record_Mark_MarkFalse_UnmarksRecord, corpus:"Test Record Find"/Record_MarkedOnly_True_ShowsOnlyMarked, corpus:"Test Record Find"/Record_MarkedOnly_False_ShowsAll (`Mark`,
///   `MarkedOnly`), corpus:page:"SPO Desc Part"/OnOpenPage, corpus:page:"SPO Key Asc False List"/OnOpenPage (`Ascending(false)`),
///   corpus:page:"ARPV Target"/OnOpenPage (`Ascending()`).
/// - `Report.Language`, `.FormatRegion`: streams/TestReportCurrReportLanguage.al:58-103.
/// - `Report.UseRequestPage`: corpus:"RGF Tests"/Report_InstanceSetTableView_GetFilter_ReadsAppliedFilter_InOnPreReportAndOnPreDataItem and
///   corpus:"Test Write Tx Test Boundary"/WriteTxBoundary_Test11_AReportMayWriteUnderNone (`UseRequestPage(false)`).
/// - `System.WorkDate`: corpus:"Test Session Functions"/Session_SetWorkDate_ChangesWorkDate (`WorkDate(20240101D)`).
/// - `HttpRequestMessage.Method`: corpus:"Test HttpRequestMessage"/HttpRequestMessage_Construction_SetMethod_DoesNotThrow; `.Content`: corpus:"Test HttpRequestMessage"/HttpRequestMessage_SetContentAndHeaders_DoesNotThrow.
/// - `TestHttpResponseMessage.HttpStatusCode`, `.ReasonPhrase`, `.IsBlockedByEnvironment`, `.IsSuccessfulRequest` and
///   `HttpClient.Timeout`: the HTTP probes (corpus:"PZ Http Handler"; corpus:"LT HtT Client", corpus:"LT HtT Test Messages").
/// - `HttpClient.UseServerCertificateValidation`, `.UseResponseCookies` (`Client.UseResponseCookies := false`):
///   corpus:"LT SC HttpClient Prop Assign"/UseServerCertificateValidation_PropertyAssign, corpus:"LT SC HttpClient Prop Assign"/UseResponseCookies_PropertyAssign, corpus:"LT SC HttpClient Prop Assign"/PropertyAssign_ValueFromTableField.
/// - `File.TextMode`, `File.WriteMode`: Base Application's "Export Consolidation" report.
/// - `FilterPageBuilder.PageCaption`: the call form is pinned by corpus:"Test Filter Page Builder"/FilterPageBuilder_PageCaption_Assigned_ReplacesTheDefault.
/// - `XmlReadOptions.PreserveWhitespace`, `XmlWriteOptions.PreserveWhitespace` (al-runner issue 5647): the call form is
///   pinned by xml/XmlDocReadWrite.al:215-217 and :399-406, what `ReadFrom` then reads by corpus:"W4 Xml Options Tests"/Read
///   (ReadFrom_InnerWhitespace, _WhitespaceAroundTheRoot, _TextContentWhitespace), what `WriteTo` writes by
///   corpus:"Probe XmlDoc WriteTo OutStream".
pub(crate) fn is_property_setter(receiver: &str, name: &str) -> bool {
    matches!(
        (receiver, name),
        ("FieldRef" | "TestField", "Value")
            | ("FilterPageBuilder", "PageCaption")
            | ("InStream" | "OutStream", "Position")
            | ("Page", "Editable" | "PromptMode" | "Caption" | "LookupMode")
            | ("RequestPage", "Caption")
            | ("Notification", "Id" | "Message" | "Scope")
            | (
                "ErrorInfo",
                "Message"
                    | "DetailedMessage"
                    | "Title"
                    | "ControlName"
                    | "FieldNo"
                    | "PageNo"
                    | "TableId"
                    | "Verbosity"
                    | "DataClassification"
                    | "Collectible"
                    | "ErrorType"
                    | "CustomDimensions"
                    | "RecordId"
                    | "SystemId"
            )
            | ("Record" | "RecordRef", "ReadIsolation" | "SecurityFiltering")
            | ("Record", "FilterGroup" | "Ascending" | "Mark" | "MarkedOnly")
            // corpus:"Probe Property Assign Forms"/Y36_RecordRef_Mark_AssignInLoop_ThenMarkedOnly (Y36_RecordRef_Mark_AssignInLoop_ThenMarkedOnly, _AssignThenReadBothForms,
            // _Ascending_MarkedOnly_Assign, _Mark_AfterDuplicate): on a RecordRef the assignment is the call form, as on a Record.
            | ("RecordRef", "FilterGroup" | "Ascending" | "Mark" | "MarkedOnly")
            | (
                "Report",
                "UseRequestPage" | "Language" | "FormatRegion" | "PrintOnlyIfDetail"
            )
            | ("System", "WorkDate")
            // `ApplicationArea := <text>` is the call form (al-runner issue 7597): pinned by
            // corpus:"LT AA Assign Form" (literal, append, blank, in another codeunit).
            | ("Session", "ApplicationArea")
            | ("HttpRequestMessage", "Method" | "Content")
            | (
                "TestHttpResponseMessage",
                "HttpStatusCode" | "ReasonPhrase" | "IsBlockedByEnvironment" | "IsSuccessfulRequest"
            )
            // corpus:"LT SC HttpClient Prop Assign"/UseServerCertificateValidation_PropertyAssign, corpus:"LT SC HttpClient Prop Assign"/UseResponseCookies_PropertyAssign, corpus:"LT SC HttpClient Prop Assign"/PropertyAssign_ValueFromTableField
            | ("HttpClient", "Timeout" | "UseServerCertificateValidation" | "UseResponseCookies")
            | ("File", "TextMode" | "WriteMode")
            | ("DataTransfer", "UpdateAuditFields")
            // `currXMLport.FieldSeparator := ';'` (corpus:xmlport:"LT Y67 Sep Export"/Apply; an Integer
            // value is AL0133, must-not-compile 2650 and 2651).
            | (
                "Xmlport",
                "FieldSeparator" | "FieldDelimiter" | "RecordSeparator" | "TableSeparator" | "TextEncoding"
            )
            | ("XmlReadOptions" | "XmlWriteOptions", "PreserveWhitespace")
            // `NsMgr.NameTable := Doc.NameTable` (al-runner issue 6526; assumption `nametable-assign-is-call` until corpus
            // writer Y29's pin lands, corpus:"LT XmT XPath Namespaces" Y29_NameTable_AssignForm_SelectsLikeCallForm).
            | ("XmlNamespaceManager", "NameTable")
            // `S.Company := ''` (corpus:"LT PlT SessionSettings"/Properties_EdgeValues,
            // SettingsAreCopies).
            | (
                "SessionSettings",
                "Company" | "LanguageId" | "LocaleId" | "ProfileId" | "ProfileAppId" | "ProfileSystemScope" | "TimeZone"
            )
    )
}

/// The builtin methods whose assignment form `X.M := v` is the call `X.M(v)` though M is no property: alc accepts
/// `X.M := v` where M has one form that takes one value. Pinned by corpus writer Y29 on the SaaS sandbox
/// (corpus:"Probe Property Assign Forms" on branch al-runtime-rs-staging-y29, al-runner issue 6526): the result is the
/// one of the call form, for TextBuilder.Append, List.Add, Dictionary.Remove, Text.Contains (the text is unchanged),
/// XmlElement.Add, HttpClient.SetBaseAddress, HttpRequestMessage.SetRequestUri, RecordRef.CurrentKeyIndex and
/// Dialog.HideSubsequentDialogs (tests Y29_TextBuilder_AssignForms, Y29_Collections_Text_Sleep_AssignForms,
/// Y29_XmlNodes_AssignForms, Y29_HttpClient_AssignForms, Y29_HttpRequestMessage_AssignForms,
/// Y29_RecordRef_FilterPage_Session_AssignForms). Other members stay refused ("is not assignable").
pub(crate) fn is_assign_call(receiver: &str, name: &str) -> bool {
    matches!(
        (receiver, name),
        ("TextBuilder", "Append")
            | ("List", "Add")
            | ("Dictionary", "Remove")
            | ("Text", "Contains")
            | ("XmlElement", "Add")
            | ("HttpClient", "SetBaseAddress")
            | ("HttpRequestMessage", "SetRequestUri")
            | ("RecordRef", "CurrentKeyIndex")
            // `RR.ChangeCompany := CompanyName()` and `FR.Validate := 'v'` (corpus:"Probe Property Assign Forms"/Y36_RecordRef_Other_AssignForms
            // Y36_RecordRef_Other_AssignForms). `RR.LockTable :=`, `RR.ReadConsistency :=`, `FR.SetRange :=` and
            // `FR.SetFilter :=` do not compile (must-not-compile 2501-2504).
            | ("RecordRef", "ChangeCompany")
            | ("FieldRef", "Validate")
            | ("Dialog", "HideSubsequentDialogs")
            // `Sleep := 1` is `Sleep(1)` (corpus:"Probe Property Assign Forms"/Y29_Collections_Text_Sleep_AssignForms).
            | ("System", "Sleep")
            // `currXMLport.Filename := 'probe.txt'` in OnPreXmlPort and `Xp.Filename := 'var.txt'` on an XmlPort variable are
            // `Filename(v)` (corpus:"CU AssignCall Rule"/AssignCall_XmlPortFilename_ExportToStream, corpus:"CU AssignCall Rule"/AssignCall_XmlPortFilename_Variable
            // AssignCall_XmlPortFilename_Variable; corpus:xmlport:"XP RTV Filename"/OnPreXmlPort RTV_Filename_OnPre_*;
            // al-runner issue 7714).
            | ("Xmlport", "Filename")
    )
}

fn sig_tokens(n: &SyntaxNode) -> Vec<ast::GreenTok<'_>> {
    ast::significant_green_tokens(n).collect()
}

/// Whether the assignment statement `n` is a compound assignment (`+=`, `-=`, `*=`, `/=`).
fn is_compound_assign(n: &SyntaxNode) -> bool {
    sig_tokens(n).iter().any(|t| {
        matches!(
            t.kind(),
            SyntaxKind::PlusAssign | SyntaxKind::MinusAssign | SyntaxKind::StarAssign | SyntaxKind::SlashAssign
        )
    })
}

mod assemble;
mod bare_control_name;
mod bare_report_name;
mod blob_length_sign;
mod call;
mod compile;
mod conv_matrix;
mod convert;
mod copy_array;
mod coverage_ids;
mod dotnet;
mod dotnet_arg;
mod enum_lists_both;
mod error_global_text;
mod evaluate_id;
mod expr;
mod ext_mirror;
mod ext_order;
mod ext_request_page;
pub(crate) mod ext_request_triggers;
mod extend;
mod isolation_level;
mod moved_stub;
mod multi_extends;
mod option_field_variant;
mod setrange_written;

#[cfg(test)]
mod abp_refusal_tests;
mod localize;
#[cfg(test)]
mod object_hash_tests;
mod page_client_expr;
mod pages;
mod request_procs;
mod routine_lists;
#[cfg(test)]
mod setrange_written_tests;
mod shared;
mod stmt;
pub mod stored;
mod table_no_rec;
mod tables;
mod test_handlers;
#[cfg(test)]
mod tests;
mod tys;
mod var_option_arg;
mod with_events;

/// What the lowering does with a `CreateInStream` call that creates a handed-back InStream on a local of the routine.
#[derive(Clone)]
pub(crate) enum StreamScope {
    /// A pinned shape: after the call (the routine's last statement) the stream reads as empty; the node is the stream.
    Gone(SyntaxNode),
    /// Not pinned: the call is refused when it runs, with this reason.
    Refuse(String),
    /// Not pinned, and the call is no statement of its own: the routine is refused, with this reason.
    Static(String),
}

pub use self::assemble::*;
pub use self::compile::*;
pub use self::extend::*;

pub use self::routine_lists::{Calls, Refusals};
pub use self::shared::dependency_positions;
pub(crate) use self::shared::*;
