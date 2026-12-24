//! Tree-walking interpreter over the typed IR (ADR-011). `Engine` is the
//! immutable program (ADR-001); `Session` holds all mutable state.
//!
//! Engine (immutable program) and Session (mutable state, grouped into the sub-states of `state.rs`),
//! construction and the transaction entry points. The executor is the bytecode in `exec/`;
//! `interp.rs` holds what both it and the rest of the VM use.

use al_builtins::describe::Describe;
use al_builtins::native::{AlError, Signal};
use al_builtins::ops;
use al_builtins::value::{Instance, RecordState, RtType, Value, VersionHow};
use al_ir as ir;

/// A media object a Modify or Delete removed from Tenant Media, kept so a rollback can put it back; with the set and the
/// place it left when a DeleteAll released it from that set (`release_set_items`).
pub(crate) type RemovedMedia = (
    al_builtins::media::Id,
    al_builtins::media::MediaObject,
    Option<(al_builtins::media::Id, usize)>,
);
use std::{cell::RefCell, cmp::Ordering, rc::Rc, sync::Arc};

mod autoinc;
mod bg_readisolation_lock;
mod bgsession;
mod blob_copy;
mod blob_transfer;
mod by_value;
mod clientless;
mod consistent_marks;
mod decimal_column;
mod get_key_value;
mod lock_table_wait;
mod module_dependencies;
mod package_data;
mod partial_gone;
mod placeholder_files;
mod run_restore;
mod session_language;
pub mod single_track;
mod single_unmeasured;
mod state;
pub(crate) use state::*;
mod baseline;
mod held_login;
pub use held_login::{HELD_LOGIN_MARKS, HeldLogin, HeldLogins, OwnLogin, ThreadFollows};
mod hub_sequences;
mod sequence_start;
mod sequence_tx;
mod storage_kind;
pub use hostvalues::INSTALL_LEAD_MS;
pub use native_rows::TriggersAsked;
pub use raise_watch::{AskChangers, RaiseChanges, WatchNotes};
pub use sequence_start::{CommitBy, DataAccess, Interval, Reached, RefLoads, SequenceSite, SequenceStart};
pub use single_unmeasured::MarkedUses;
pub use storage_kind::{IsoScope, SeqScope, StorageCalls, StorageKind, StorageKinds, StorageSet};
pub use test_runner_host::effective_test_permissions;
mod storage_checkpoint;
pub use autoinc::AutoIncrementCounters;
pub use pages::{FunctionRunner, PageValuesCheckpoint};
pub use storage_checkpoint::{StorageCheckpoint, TestEnd, Unkept, UnkeptSequence};
mod capture;
mod ctx;
mod debug;
mod exec;
mod interp;
mod isolated_commit;
mod isolated_storage_reads;
pub use baseline::{Baseline, NotShared, SharedBaseline, SkippedInstall};
pub use capture::{
    AssignedField, CaptureConfig, Captured, ClosedBy, FieldChange, FieldValue, LoadEvent, LoopRecord,
    MAX_RECORD_EVENTS, MAX_RECORDS, MessageRecord, RecordEvents, Rendered, TxEndBy, TxEndEvent, TxEndOp, ValueRecord,
    WriteEvent,
};
pub(crate) use ctx::base_slot_missing;
pub use debug::{DebugFrame, DebugHook, DebugView, Resume};
pub use exec::{disassemble as exec_disassemble, report as exec_report};
pub use faultsite::FaultFrame;
pub(crate) use interp::constant;
#[doc(hidden)]
pub use platform::objects::{listed_facts, metadata_fact};
pub use platform::{FieldGetByKey, RECORD_LINK, field_get_by_key_pairs};
pub use profile::frame_name as profile_frame_name;
pub use profile::{
    DbStat, PosStat, ProfFrame, ProfNode, ProfileMode, ProfileTree, reaches_database,
    routine_label as profile_routine_label,
};
pub use profile_ops::{FieldName, OpFilter, OpStat};
pub use state_stamp::{LeftChange, LeftStamp, NotComparable, StateLines, StateStamp};
pub use tasks::SCHEDULED_TASK;
pub use test_runner_host::TestCodeunitHost;
pub mod app_graph;
mod assigned_audit;
mod auto_format_writer;
mod caller_writes;
mod callstack;
mod caught_errors;
mod clear_all_page_ext;
mod clear_all_reset;
mod clear_shared_codeunit;
mod code_storage_check;
mod column_formatter;
mod companies;
mod control_add_in;
mod crm;
mod data_file_types;
mod dataset;
mod datatransfer;
mod dev_endpoint_ui;
mod dispatch;
pub mod dotnet;
mod effects;
pub mod emit_version;
mod enum_caption_ml;
mod enum_list_order;
mod errorcollect;
pub mod events;
mod ext_validate_order;
mod faultsite;
mod field_error_flag;
mod fieldref_length;
mod fieldref_media_filter;
mod fieldref_media_text;
mod fieldref_option_text;
mod fieldref_validate;
mod fieldref_value_into;
mod filter_text_arg;
mod filterevents;
mod filterpage;
mod flowfields;
mod geturl;
mod globaltriggers;
pub mod group1_sessions;
mod hostvalues;
mod http;
mod http_prompt;
pub mod impact;
mod install_left;
mod login_image;
mod page_held_bindings;
mod raise_watch;
pub mod stop_left;
pub use login_image::{
    BaseShape, ImageSize, KindSize, LoginBase, LoginImage, NODE_KINDS, NotImaged, NotThawed, PortableBase,
};
mod interfaces;
mod isdirty;
mod license_ceiling;
mod load_fields_request;
mod media_orphans;
mod min_row_version;
mod native_rows;
mod object_ids;
pub mod observer_tap;
mod pages;
mod partial;
mod permission_bulk_no_match;
mod permission_shadow;
mod permission_system_flowfield;
mod permission_system_table_reads;
mod permission_trigger_setup;
mod permission_triggers;
mod permissions;
mod platform;
mod profile;
mod profile_ops;
mod queries;
mod query_cache;
mod query_date_filter;
mod query_reopen;
mod query_save_as;
mod raise_to;
mod rdlc_fields;
mod read_only_tables;
mod recmeta;
mod recordid_bookmark;
mod recordid_code_text;
mod recordid_key_values;
mod recordid_table_name;
mod recordref_copy;
mod recordref_load_fields;
mod recordref_variant;
mod records;
mod refs;
pub mod refusal;
mod relations;
mod rename;
mod rename_blank_key;
mod rename_short_field;
mod rename_value;
mod report_handler_unshown;
mod report_layout_export;
mod report_layout_streams;
mod report_no_layout_file;
pub mod report_placeholder;
mod report_render;
mod setup_ask_cells;
pub use report_render::WORD_HTML_NEEDS;
mod key_enabled;
pub(crate) mod missing_object;
mod report_save;
mod reports;
mod resource_reads;
mod row_writes;
mod run_page_link_open;
mod session_fields;
mod sessionops;
mod setrange_convert;
mod slot_default;
mod sqlcount;
mod sqltime;
mod stale_buffer_origin;
mod stale_own_modify;
mod stale_rename;
mod state_facts;
mod state_render;
mod state_stamp;
mod stream_holder;
mod table_facts;
mod table_filter_captions;
mod tasks;
mod temp_blob_impl_field;
mod temp_blob_share;
mod tenant_layout_cfg;
mod tenant_layouts;
mod tenant_set_delete;
mod test_object;
mod test_rows;
mod test_runner_host;
mod testdata;
mod transaction_type;
mod transactions;
mod translations;
mod ui;
mod unopened_refs;
mod used_try_name;
mod user_account_keys;
mod user_email;
mod user_password;
mod usertable;
mod var_decimal_field;
mod var_option;
mod variant_copy;
mod version_entry;
mod view_empty;
mod view_malformed;
mod view_unknown;
mod views;
mod views_cross_enum;
mod xmlports;
mod xrec_blobs;
pub use install_left::InstallLeft;
pub use resource_reads::{ResourceReads, TextsRead};
pub use transactions::TxModel;
pub use ui::{UiHandler, UiKind, Unexecuted};

static NEXT_ENGINE_UID: std::sync::atomic::AtomicU64 = std::sync::atomic::AtomicU64::new(1);

/// Program app index -> the resource files a run replaces in that app (`Engine::resource_overrides`): name, the content
/// read in place of the program's. Only the replaced files: the app's other files are read from the program, which
/// every entry shares (al-runner issue 8026).
pub type ResourceOverrides = std::collections::HashMap<usize, Arc<Vec<(String, Vec<u8>)>>>;

pub struct Engine {
    pub program: Arc<ir::Program>,
    /// Per object, per routine: why it cannot run, if it cannot.
    pub blocked: Vec<Vec<Option<String>>>,
    /// Store schema per table object.
    pub tables: Arc<[Option<Arc<al_data::TableDef>>]>,
    /// Event publishers and their subscribers, resolved by name.
    /// Shared with the engine's siblings ([`Engine::sibling`]): it does not change once the engine is set up.
    pub events: Arc<events::Registry>,
    /// The BC version this program runs as; `None` gets the newest behaviour (ADR-015 3.4).
    pub target: Option<al_version::Target>,
    /// The .NET host, the registry of runtime-provided classes and the policy (ADR-014).
    pub dotnet: dotnet::DotNetConfig,
    /// Table objects whose rows the install baseline should have created and did not (ADR-013
    /// decision 5): a `Get` that finds nothing in dependency code is not BC's answer for them. Each with the root that
    /// should have written it and why it stopped, for the refusal of a read (al-runner issue 8104).
    pub unseeded: std::collections::HashMap<usize, std::sync::Arc<str>>,
    /// Stored platform tables whose fresh-tenant rows nothing pins (`al_builtins::platform::UNSEEDED_ROWS`):
    /// unseeded for the tests, but not for install code, which writes them.
    pub platform_unseeded: std::collections::HashSet<usize>,
    /// Tables whose demo rows the corpus database holds and the runtime does not (ADR-047 rejected): a `Count` or `IsEmpty`
    /// of one that the session's own code has not written to is refused (`al_testrun::baseline::demo_row_tables`).
    pub demo_tables: std::collections::HashSet<usize>,
    /// Why the company the tests run in could not be built (`al_testrun::company_data`): every test codeunit is then not
    /// run, with this reason. `None`: the company is as the install baseline left it.
    pub company_refusal: Option<String>,
    /// The dependency apps the run skipped (no package with their source was found), each named as the log names it
    /// (`` `Name` by Publisher ``). With one, a lookup by id of an object no loaded app declares may land in a skipped
    /// app, where BC finds it: it is refused instead of raising the missing-object error (al-runner issue 5749).
    pub skipped_apps: Vec<String>,
    /// The resource files a run replaces in some apps (an entry of a `serve` request, issue 5635): program app index ->
    /// the replaced files only ([`ResourceOverrides`]). Set between the passes of a run, while no session runs.
    pub resource_overrides: std::sync::RwLock<ResourceOverrides>,
    /// A session read the resource files of an app (`NavApp.GetResourceAsText` and the like).
    pub resources_read: std::sync::atomic::AtomicBool,
    /// The most milliseconds a session of the run logged in later than it was made, because the install code it started from
    /// ran longer than its lead (`Session::log_in_after_install`); the run says so. Set back to 0 for a kept engine's next run.
    pub tests_start_late_ms: std::sync::atomic::AtomicI64,
    /// A session made a `DotNet` call that may answer from more than its arguments (`dotnet::pure`): files,
    /// environment variables, the machine's clock, the assemblies of `--dotnet-assembly-dir`. That is outside the
    /// program, so an install baseline whose code made one is not kept on disk (al-testrun `baseline_cache`).
    pub dotnet_called: std::sync::atomic::AtomicBool,
    /// Rows of a restored company, read when a session first touches a table (ADR-020). `None`: a
    /// run without test data.
    pub test_data: Option<al_host::testdata::TestData>,
    /// The BC license of the run (ADR-060): License Permission answers from it. `None`: no license was available, and
    /// only the pinned rows are served.
    pub license: Option<Arc<al_host::license::License>>,
    /// Whether the license gives some table of the program less than Yes on Read, Insert, Modify or Delete, so that
    /// record accesses check it also in an unrestricted session (license_ceiling.rs). Worked out on first use.
    pub(crate) license_caps: std::sync::OnceLock<bool>,
    /// The emit version of the run's build, which the missing-object error names (`emit_version.rs`). Default: none known.
    pub emit_version: emit_version::EmitVersion,
    /// The service-tier setting DisableWriteInsideTryFunctions is off (`al-runner test --allow-write-in-try-functions`, al-runner
    /// issue 7143), as on Business Central online. Default `false`: the setting at its default, as on a BC container and the
    /// corpus CI, where a write inside a TryFunction whose result is used raises TryFunctionWrite.
    pub write_in_try_allowed: bool,
    /// `al-runner test --dependencies-published-global`: "Published As" of "NAV App Installed App" is Global for a dependency app
    /// by another publisher than Microsoft (a documented setting, assumption `dependency-published-as-global`). Default
    /// `false`: Dev, as published through the development endpoint (al-runner issue 7169).
    pub dependencies_published_global: bool,
    /// (table object, field position) -> the error BC raises when it evaluates the field's
    /// `InitValue` (`0DT` on a DateTime, a closing-date literal on a Date).
    pub unevaluable_init: Arc<std::collections::HashMap<(u32, usize), String>>,
    /// What the VM asks of a table on every record operation, worked out once (ADR-035 decision 4).
    pub(crate) table_facts: Arc<[table_facts::TableFacts]>,
    /// What the VM reads of each object's properties, worked out once (ADR-032 decision 5).
    pub(crate) object_facts: Arc<[ir::ObjectFacts]>,
    /// The same for each field of each table object, by field position.
    pub(crate) field_facts: Arc<[Vec<ir::FieldFacts>]>,
    /// Per table object, the positions of the fields `RecordRef.FieldCount` and `FieldIndex` enumerate, in their order
    /// (`refs.rs` `enumerable_fields`), worked out on first use: they depend on the program alone (al-runner issue 5911).
    pub(crate) enumerable_fields: Arc<[std::sync::OnceLock<refs::FieldOrder>]>,
    /// Names this engine among all those the process built: state shared between sessions of one engine is keyed by it.
    pub uid: u64,
    /// The lookups of `platform::objects::Catalog` by object name and id, built on the first ask. The program is shared
    /// with the siblings and does not change under them, so they share the lookups too.
    pub(crate) catalog_maps: Arc<std::sync::OnceLock<platform::objects::Maps>>,
    /// Per (codeunit, Boolean global), whether nothing in the program ever sets it (`pages/trace_boolean.rs`), found on the
    /// first ask; shared with the siblings, which have the same program.
    pub(crate) trace_never_on: Arc<std::sync::Mutex<std::collections::HashMap<(usize, usize), bool>>>,
    /// The tables a non-manual subscriber listens to the delete events of (see
    /// `autoinc::tables_with_delete_subscribers`), found when `Truncate` first asks.
    /// The profiles that get an All Profile row (see `platform::profiles::profile_seeds`).
    pub(crate) profile_seeds: std::sync::OnceLock<Vec<(usize, i32, bool)>>,
    /// The tables `seed_platform_rows` visits (`platform::seed::seed_tables`), found on the first session; shared with
    /// sibling engines, which have the same program.
    pub(crate) seed_tables: Arc<std::sync::OnceLock<Box<[usize]>>>,
    /// The seed rows that depend on the program only (`platform::seed::program_seed_rows`), per object index, found on the
    /// first session.
    pub(crate) seed_rows: std::sync::OnceLock<Option<platform::seed::SeedRows>>,
    /// The rows of the test data, built once for every thread of this engine (ADR-069 decision 4, `test_rows.rs`).
    pub(crate) test_rows: Arc<test_rows::TestRows>,
    /// ADR-069 decision 11 (`AL_PRIVATE_BASELINE=1`): each thread builds its own rows of the test data, as before
    /// `test_rows`. The reference side of the differential check; only time and memory depend on it.
    pub private_test_rows: bool,
    pub(crate) delete_subscribed: std::sync::OnceLock<std::collections::HashSet<String>>,
    /// What a run of a routine on a transient instance can leave behind (`effects.rs`), per (object, routine, reads of collections count as none).
    pub(crate) lasting_effects: std::sync::Mutex<std::collections::HashMap<(usize, usize, bool), effects::Walked>>,
    /// What a run of a page's DataCaptionExpression can raise or leave behind (`effects/open_risk.rs`), per (object, routine).
    pub(crate) caption_open_risks: std::sync::Mutex<std::collections::HashMap<(usize, usize), Option<String>>>,
    /// Per object, per routine: what a call needs to know about the routine, found once (see [`RoutineFacts`]).
    facts: Arc<[std::sync::OnceLock<Box<[RoutineFacts]>>]>,
    /// The register bytecode of the routines, compiled on first call (`exec/`).
    pub(crate) exec: Arc<exec::ExecProgram>,
    /// Per object, the ids of its source positions in ascending order, found when the Code Coverage table is first built.
    pub(crate) positions_by_object: std::sync::OnceLock<Vec<Vec<u32>>>,
    /// Codeunit objects by id (see [`Engine::compiled_codeunit`] and [`Engine::codeunit_object`]).
    codeunits: Arc<std::collections::HashMap<Option<u32>, CodeunitsWithId>>,
    /// Per object, the provider of a virtual platform table, found when the first session is made (`platform/mod.rs`).
    pub(crate) served_tables: std::sync::OnceLock<Arc<[Option<al_builtins::platform::Virtual>]>>,
    /// What crates above the VM work out from this engine's program once, by type (see [`Engine::derived`]).
    derived: std::sync::Mutex<std::collections::HashMap<std::any::TypeId, Arc<dyn std::any::Any + Send + Sync>>>,
    /// What the install code of the program leaves that this runtime cannot know (ADR-046), worked out from the program
    /// once by the runner (`al-testrun` `install.rs`) before the first install routine runs.
    pub install_facts: std::sync::OnceLock<InstallFacts>,
}

/// The tables whose install rows a test may not read (ADR-046), found from the static closures of the install routines.
#[derive(Debug, Default, Clone)]
pub struct InstallFacts {
    /// Table object -> why its rows are not known: a table whose rows depend on the order of the install routines of one
    /// app and part (amendment 1, A2 items a to c). (Decision 4c, a shared table that per-company install code writes, is
    /// gone: the default mode models a database with one company, amendment 4.) A read whose answer depends on the rows
    /// is refused outside install code, as for `Engine::unseeded`.
    pub unknown: std::collections::HashMap<usize, String>,
    /// The tables of the apps under test (ADR-046 decision 5): under the opt-in, the only per-company tables answered in
    /// a declared company other than the session company.
    pub under_test_tables: std::collections::HashSet<usize>,
    /// Table object -> why the row versions of its install rows are not known: tables an app with two or more install
    /// routines in one part writes (A2 item d). A read of `SystemRowVersion` of a row install code wrote is refused.
    pub row_order: std::collections::HashMap<usize, String>,
    /// Table object -> why `SystemCreatedAt` and `SystemModifiedAt` of its install rows are not known: tables written by
    /// an install routine whose order against another one of its app and part is not pinned. A read of one of them of a
    /// row install code wrote is refused.
    pub stamp_order: std::collections::HashMap<usize, String>,
    /// Table object -> the assumptions its install rows rely on: the install session of an app under test raises Company
    /// Triggers OnCompanyOpen(Completed) to the subscribers of every installed app (ADR-046 amendment 1, A4 item 4, owner
    /// decision 2026-10-19), an assumption until probe Q3; the install order of ids above the probed range; an install
    /// subscriber written with the bare id (al-testrun `install::assume_by_id_install_tables`). A test that touches the
    /// table outside install code is a flagged pass, through each of them.
    pub assumed: std::collections::HashMap<usize, std::collections::BTreeSet<al_builtins::assumptions::Assumption>>,
    /// Tables of the apps under test refused in a declared company other than the session company (decision 5): see
    /// al-testrun `install::refuse_company_open_elsewhere`.
    pub company_open_elsewhere: std::collections::HashSet<usize>,
    /// App (index in `Program::apps`) -> the assumptions every test of its test codeunits carries: the apps whose
    /// install rests on an assumption (al-testrun `install::assume_implied_install_order`).
    pub assumed_apps: std::collections::HashMap<u32, std::collections::BTreeSet<al_builtins::assumptions::Assumption>>,
    /// What the Company Triggers subscribers of other apps changed in each app's install session, as the install run saw
    /// it (al-testrun `company_open_marks::OtherOpens`); the run's end turns it into `company_triggers_marks`.
    pub opened_by_others: Arc<std::sync::Mutex<OpenedByOthers>>,
    /// The tables the install run followed `install-company-triggers-all-apps` to: set by the end of the install run.
    /// Until then, and where the run could not follow, `assumed` marks it (`InstallFacts::assumed_for`).
    pub company_triggers_marks: std::sync::OnceLock<std::collections::BTreeSet<u32>>,
}

/// The tables (object indexes) the Company Triggers subscribers of apps other than the installing one changed, per
/// installing app (index in `Program::apps`), in every install session of the run.
#[derive(Debug, Default, Clone)]
pub struct OpenedByOthers {
    pub changed: std::collections::BTreeMap<u32, std::collections::BTreeSet<u32>>,
    /// Installing apps where a subscriber of another app did not run to its end: its writes cannot be followed.
    pub unfollowed: std::collections::BTreeSet<u32>,
}

impl OpenedByOthers {
    /// What the other apps' subscribers changed in the install sessions of `app`; `None` when the run did not see one run
    /// there, or one of them did not run to its end.
    pub fn followed(&self, app: u32) -> Option<&std::collections::BTreeSet<u32>> {
        match self.unfollowed.contains(&app) {
            true => None,
            false => self.changed.get(&app),
        }
    }
}

impl InstallFacts {
    /// The assumptions the install rows of table `object` rely on (`assumed`). `install-company-triggers-all-apps` follows
    /// what the install run saw the subscribers write once it ended (`company_triggers_marks`).
    pub fn assumed_for(&self, object: u32) -> impl Iterator<Item = al_builtins::assumptions::Assumption> + '_ {
        use al_builtins::assumptions::Assumption::InstallCompanyTriggersAllApps as Triggers;
        let followed = self.company_triggers_marks.get();
        let all = self.assumed.get(&(object as usize)).into_iter().flatten().copied();
        let others = all.filter(move |&a| followed.is_none() || a != Triggers);
        let own = followed.is_some_and(|m| m.contains(&object)).then_some(Triggers);
        others.chain(own)
    }
}

/// The codeunit objects with one id, first in program order.
#[derive(Clone, Copy, Default)]
struct CodeunitsWithId {
    /// The first compiled one (`Object::is_kind`).
    compiled: Option<usize>,
    /// The first one, compiled or a shell of a dependency app that was not compiled.
    any: Option<usize>,
}

/// What a call of a routine asks of the routine's declaration, answered once when the engine is built instead of by
/// scanning the attributes and the publisher table on every call.
#[derive(Clone, Copy, Default)]
pub(crate) struct RoutineFacts {
    /// The routine is an event publisher: a call raises the event (`dispatch.rs`).
    pub publisher: bool,
    /// `[TryFunction]`.
    pub is_try: bool,
    /// `[CommitBehavior(...)]`, when the routine declares one that is understood.
    pub commit_behavior: Option<transactions::CommitBehavior>,
    /// `[ErrorBehavior(ErrorBehavior::Collect)]`.
    pub collects: bool,
    /// An attribute is declared that the runtime does not understand (`CommitBehavior` other than Ignore and Error,
    /// `ErrorBehavior` other than Collect, or more than one of either): the call takes the slow path, which reports it.
    pub odd_attributes: bool,
    /// A call hands the routine the declared lengths of its `var` Text and Code arguments (`ir::Routine::reads_var_max_len`;
    /// never for a publisher, whose subscribers would see them).
    pub var_lens: bool,
    /// A `var` Option parameter declared with members, of a routine that is no publisher: a call hands it whether its argument
    /// is a variable the probes measure handing on to a publisher (`var_option::option_hops_of`, `Frame::option_hops`).
    pub option_hops: bool,
    /// A `var` Option parameter declared without members (`var_option::option_carried_of`, `Frame::option_carried`).
    pub option_carries: bool,
    /// A `var` Codeunit parameter, of a routine that is no publisher (`Frame::var_codeunits`).
    pub var_codeunits: bool,
    /// A `var` Decimal parameter of a routine that is no trigger (`var_decimal_field::may_bind_decimal_fields`,
    /// `Frame::decimal_fields`).
    pub var_decimals: bool,
    /// A DotNet parameter passed by reference: a call hands the frame how each one is bound (`dotnet/mock_param.rs`).
    pub dotnet_refs: bool,
}

fn routine_facts(r: &ir::Routine, publisher: bool) -> RoutineFacts {
    let mut f = RoutineFacts {
        publisher,
        ..Default::default()
    };
    let mut commits = 0;
    let mut collects = 0;
    for a in &r.attributes {
        if a.name.eq_ignore_ascii_case("TryFunction") {
            f.is_try = true;
        } else if a.name.eq_ignore_ascii_case("CommitBehavior") {
            commits += 1;
            f.commit_behavior = transactions::CommitBehavior::from_attribute(&a.text);
            f.odd_attributes |= f.commit_behavior.is_none();
        } else if a.name.eq_ignore_ascii_case("ErrorBehavior") {
            collects += 1;
            f.collects = errorcollect::declares_collect(std::slice::from_ref(a)).unwrap_or(false);
            f.odd_attributes |= !f.collects;
        }
    }
    f.odd_attributes |= commits > 1 || collects > 1;
    f.var_lens = r.reads_var_max_len && !publisher;
    f.var_codeunits = !publisher
        && (r.locals.iter().zip(&r.by_var).take(r.params)).any(|(l, v)| *v && matches!(l.ty, RtType::Codeunit(_)));
    f.var_decimals = var_decimal_field::may_bind_decimal_fields(r);
    f.dotnet_refs = dotnet::mock_param::has_dotnet_ref_param(r);
    f.option_hops = !publisher && crate::var_option::has_var_option_param(r, false);
    f.option_carries = crate::var_option::has_var_option_param(r, true);
    f
}

impl Engine {
    /// Reads about how many bytes the test data rows this engine's threads share hold now (ADR-069 decisions 4 and
    /// 10), for the memory budget, which counts them once. Holds the rows' cache, not the engine.
    pub fn shared_test_rows_meter(&self) -> impl Fn() -> u64 + Send + Sync + 'static {
        let rows = self.test_rows.clone();
        move || rows.bytes()
    }

    /// Whether this engine and `other` read one cache of test data rows (an engine and its [`Engine::sibling`]): the
    /// memory budget then counts the rows once (ADR-069 decision 10).
    pub fn shares_test_rows_with(&self, other: &Engine) -> bool {
        Arc::ptr_eq(&self.test_rows, &other.test_rows)
    }

    pub fn new(program: impl Into<Arc<ir::Program>>, blocked: Vec<Vec<Option<String>>>) -> Arc<Engine> {
        Engine::with_config(program, blocked, None, dotnet::DotNetConfig::default())
    }

    /// An engine that runs as `target`: version-gated behaviour follows it (ADR-015 3.4).
    pub fn with_target(
        program: impl Into<Arc<ir::Program>>,
        blocked: Vec<Vec<Option<String>>>,
        target: Option<al_version::Target>,
    ) -> Arc<Engine> {
        Engine::with_config(program, blocked, target, dotnet::DotNetConfig::default())
    }

    /// An engine whose `DotNet` calls are served by `dotnet` (ADR-014). `new` uses no .NET.
    pub fn with_dotnet(
        program: impl Into<Arc<ir::Program>>,
        blocked: Vec<Vec<Option<String>>>,
        dotnet: dotnet::DotNetConfig,
    ) -> Arc<Engine> {
        Engine::with_config(program, blocked, None, dotnet)
    }

    /// Target and .NET host together.
    pub fn with_config(
        program: impl Into<Arc<ir::Program>>,
        blocked: Vec<Vec<Option<String>>>,
        target: Option<al_version::Target>,
        dotnet: dotnet::DotNetConfig,
    ) -> Arc<Engine> {
        // A declared TestPage or Page variable holds a page state of this crate (ADR-072 decision 3).
        pages::state::register_closed_page();
        let program: Arc<ir::Program> = program.into();
        // Every pass here reads heads, so a program whose objects are made on first read makes none (ADR-054).
        let heads = program.objects.heads();
        let tables: Vec<Option<Arc<al_data::TableDef>>> = heads
            .iter()
            .enumerate()
            .map(|(i, o)| {
                o.table.as_ref().map(|t| {
                    Arc::new(al_data::TableDef {
                        object: i as u32,
                        name: o.name.clone(),
                        fields: t
                            .fields
                            .iter()
                            .map(|f| al_data::FieldDef {
                                id: f.id,
                                name: f.name.clone(),
                                ty: f.ty.clone(),
                                stored: f.stored,
                                code_storage: code_storage_check::code_storage(f),
                            })
                            .collect(),
                        keys: t.keys.clone(),
                        per_company: t.per_company,
                    })
                })
            })
            .collect();
        let events = events::Registry::build(&program);
        let facts = (0..heads.len()).map(|_| std::sync::OnceLock::new()).collect();
        let table_facts = table_facts::of_heads(heads);
        let object_facts: Vec<ir::ObjectFacts> = heads
            .iter()
            .map(|h| ir::ObjectFacts::of_properties(&h.properties))
            .collect();
        let field_facts: Vec<Vec<ir::FieldFacts>> = heads
            .iter()
            .map(|o| {
                o.table
                    .iter()
                    .flat_map(|t| t.fields.iter().map(ir::FieldFacts::of))
                    .collect()
            })
            .collect();
        let enumerable_fields = (0..heads.len()).map(|_| Default::default()).collect();
        let mut unevaluable_init = std::collections::HashMap::new();
        for (i, o) in heads.iter().enumerate() {
            for (pos, f) in o.table.iter().flat_map(|t| t.fields.iter().enumerate()) {
                if let Some(message) = records::initial::unevaluable_init_value(f) {
                    unevaluable_init.insert((i as u32, pos), message);
                }
            }
        }
        let unseeded = heads
            .iter()
            .enumerate()
            .filter(|(_, o)| {
                o.kind == ir::ObjKind::Table
                    && o.id
                        .is_some_and(|id| al_builtins::platform::UNSEEDED_ROWS.contains(&id))
            })
            .map(|(i, _)| i)
            .collect();
        let exec = exec::ExecProgram::new(&program);
        let mut codeunits: std::collections::HashMap<Option<u32>, CodeunitsWithId> = Default::default();
        for (i, o) in heads.iter().enumerate() {
            if o.kind == ir::ObjKind::Codeunit {
                let e = codeunits.entry(o.id).or_default();
                e.any.get_or_insert(i);
                if o.is_kind(ir::ObjKind::Codeunit) {
                    e.compiled.get_or_insert(i);
                }
            }
        }
        Arc::new(Engine {
            program,
            blocked,
            tables: tables.into(),
            events: Arc::new(events),
            target,
            dotnet,
            unseeded: Default::default(),
            platform_unseeded: unseeded,
            demo_tables: Default::default(),
            company_refusal: None,
            skipped_apps: Vec::new(),
            resource_overrides: Default::default(),
            resources_read: Default::default(),
            tests_start_late_ms: Default::default(),
            dotnet_called: Default::default(),
            test_data: None,
            license: None,
            license_caps: Default::default(),
            emit_version: Default::default(),
            write_in_try_allowed: false,
            dependencies_published_global: false,
            unevaluable_init: Arc::new(unevaluable_init),
            table_facts: table_facts.into(),
            object_facts: object_facts.into(),
            field_facts: field_facts.into(),
            enumerable_fields,
            uid: NEXT_ENGINE_UID.fetch_add(1, std::sync::atomic::Ordering::Relaxed),
            catalog_maps: Default::default(),
            trace_never_on: Default::default(),
            delete_subscribed: Default::default(),
            lasting_effects: Default::default(),
            caption_open_risks: Default::default(),
            profile_seeds: Default::default(),
            seed_tables: Default::default(),
            seed_rows: Default::default(),
            test_rows: Default::default(),
            private_test_rows: false,
            facts,
            exec: Arc::new(exec),
            positions_by_object: Default::default(),
            codeunits: Arc::new(codeunits),
            served_tables: Default::default(),
            derived: Default::default(),
            install_facts: Default::default(),
        })
    }

    /// A new engine over this one's program, refusals, target and .NET host that shares what [`Engine::with_config`]
    /// works out from the program (table definitions, event registry, per-object and per-routine facts, bytecode), so
    /// it is not worked out again: a run's install baseline and its tests each have an engine. Everything a run sets is
    /// as `with_config` leaves it, and the engine has its own `uid`. The event registry is shared as it is, with what
    /// the runner set in it (`unavailable_global`), which reads only the compile. The cache of test data rows is shared
    /// too (`test_rows.rs`).
    pub fn sibling(&self) -> Arc<Engine> {
        Arc::new(Engine {
            program: self.program.clone(),
            blocked: self.blocked.clone(),
            tables: self.tables.clone(),
            events: self.events.clone(),
            target: self.target.clone(),
            dotnet: self.dotnet.clone(),
            unseeded: Default::default(),
            platform_unseeded: self.platform_unseeded.clone(),
            demo_tables: Default::default(),
            company_refusal: None,
            skipped_apps: Vec::new(),
            resource_overrides: Default::default(),
            resources_read: Default::default(),
            tests_start_late_ms: Default::default(),
            dotnet_called: Default::default(),
            test_data: None,
            license: None,
            license_caps: Default::default(),
            emit_version: Default::default(),
            write_in_try_allowed: false,
            dependencies_published_global: false,
            unevaluable_init: self.unevaluable_init.clone(),
            table_facts: self.table_facts.clone(),
            object_facts: self.object_facts.clone(),
            field_facts: self.field_facts.clone(),
            enumerable_fields: self.enumerable_fields.clone(),
            uid: NEXT_ENGINE_UID.fetch_add(1, std::sync::atomic::Ordering::Relaxed),
            catalog_maps: self.catalog_maps.clone(),
            trace_never_on: self.trace_never_on.clone(),
            delete_subscribed: Default::default(),
            lasting_effects: Default::default(),
            caption_open_risks: Default::default(),
            profile_seeds: Default::default(),
            seed_tables: self.seed_tables.clone(),
            seed_rows: Default::default(),
            // The rows are a function of the test data and the program, which the sibling shares: one cache for the
            // run's install engine and tests engine, so each table is built once per process (ADR-069 decision 4).
            test_rows: self.test_rows.clone(),
            private_test_rows: false,
            facts: self.facts.clone(),
            exec: self.exec.clone(),
            positions_by_object: Default::default(),
            codeunits: self.codeunits.clone(),
            served_tables: Default::default(),
            derived: Default::default(),
            install_facts: Default::default(),
        })
    }

    /// What a call of routine `routine` of object `object` needs to know about it, worked out for all routines of the
    /// object the first time one of them is asked about (the call makes the object anyway).
    #[inline]
    pub(crate) fn routine_facts(&self, object: usize, routine: usize) -> RoutineFacts {
        match self.facts[object].get() {
            Some(facts) => facts[routine],
            None => self.object_routine_facts(object)[routine],
        }
    }

    #[cold]
    fn object_routine_facts(&self, object: usize) -> &[RoutineFacts] {
        self.facts[object].get_or_init(|| {
            self.program.objects[object]
                .routines
                .iter()
                .enumerate()
                .map(|(r, routine)| routine_facts(routine, self.events.publishers.contains_key(&(object, r))))
                .collect()
        })
    }

    /// Puts back what a run sets on an engine after [`Engine::with_config`], so that a warm server can run its next
    /// request on the engine of the last one (al-runner issue 5856) as on a new engine. Every field is named here: a new
    /// field fails to compile until it is either reset or listed as worked out from the program and the config alone.
    /// The .NET host is the caller's to set again (`dotnet`).
    pub fn reset_run_state(&mut self) {
        let Engine {
            // Set by a run.
            unseeded,
            demo_tables,
            company_refusal,
            skipped_apps,
            resource_overrides,
            resources_read,
            tests_start_late_ms,
            dotnet_called,
            test_data,
            license,
            license_caps,
            emit_version,
            write_in_try_allowed,
            dependencies_published_global,
            // From the program and the config of `with_config` (and al-testrun's `global_triggers_find_unavailable`,
            // which reads only the compile): the same for every run over this program.
            program: _,
            blocked: _,
            tables: _,
            events: _,
            target: _,
            dotnet: _,
            platform_unseeded: _,
            unevaluable_init: _,
            table_facts: _,
            object_facts: _,
            field_facts: _,
            facts: _,
            exec: _,
            codeunits: _,
            // Caches that are worked out from the program on first use.
            profile_seeds: _,
            seed_tables: _,
            seed_rows: _,
            test_rows,
            private_test_rows: _,
            delete_subscribed: _,
            lasting_effects: _,
            caption_open_risks: _,
            positions_by_object: _,
            enumerable_fields: _,
            served_tables: _,
            derived: _,
            install_facts: _,
            catalog_maps: _,
            trace_never_on: _,
            // Kept: state shared between the sessions of this engine is keyed by it.
            uid: _,
        } = self;
        unseeded.clear();
        test_rows.clear();
        demo_tables.clear();
        *company_refusal = None;
        skipped_apps.clear();
        match resource_overrides.get_mut() {
            Ok(o) => o.clear(),
            Err(e) => e.into_inner().clear(),
        }
        *resources_read.get_mut() = false;
        *tests_start_late_ms.get_mut() = 0;
        *dotnet_called.get_mut() = false;
        *test_data = None;
        *license = None;
        *license_caps = Default::default();
        *emit_version = Default::default();
        *write_in_try_allowed = false;
        *dependencies_published_global = false;
    }

    /// The first compiled codeunit with this id, in program order: the object `Codeunit.Run(Id)` runs. Found in an index
    /// built with the engine; the test runner runs codeunits by id around every test method (al-testrun runner_reset.rs).
    pub fn compiled_codeunit(&self, id: Option<u32>) -> Option<usize> {
        self.codeunits.get(&id).and_then(|c| c.compiled)
    }

    /// The first codeunit with this id in program order, compiled or a shell of a dependency app that was not compiled.
    pub fn codeunit_object(&self, id: Option<u32>) -> Option<usize> {
        self.codeunits.get(&id).and_then(|c| c.any)
    }

    /// The value of type `T` made by `make` the first time it is asked for and shared by every session and thread of the
    /// engine after that: for data that depends on the program alone (al-testrun's index of the static reach), and for
    /// state that lives as long as the engine and that every session adds to, as one value (al-testrun's login replay
    /// check, `login_replay.rs`: its tally behind a lock, across the engine's requests). `make` must not ask the engine
    /// for derived data itself.
    pub fn derived<T: std::any::Any + Send + Sync>(&self, make: impl FnOnce() -> T) -> Arc<T> {
        let mut slots = self.derived.lock().unwrap_or_else(std::sync::PoisonError::into_inner);
        let slot = slots
            .entry(std::any::TypeId::of::<T>())
            .or_insert_with(|| Arc::new(make()) as Arc<dyn std::any::Any + Send + Sync>)
            .clone();
        drop(slots);
        slot.downcast::<T>()
            .expect("a derived value is stored under its own type")
    }
}

/// How many emptied vectors a session keeps for the next calls, and the largest capacity it keeps (`Session::spare_vec`):
/// as many as calls are nested in a deep stack of ordinary code, none of the large ones.
const SPARE_VECS: usize = 64;
const SPARE_CAPACITY: usize = 256;

/// The reason `Signal::Unsupported` carries when the runner stopped the test (`Session::stop_flag`).
pub const STOPPED: &str = "the runner stopped the test";

/// An Integer, BigInteger or Boolean for a parameter of its own type: `ops::convert_plain` hands it back unchanged, so a
/// call binds it without a look at the other kinds of argument.
#[inline]
fn passed_unchanged(a: &Value, t: &RtType) -> bool {
    matches!(
        (a, t),
        (Value::Integer(_), RtType::Integer)
            | (Value::BigInteger(_), RtType::BigInteger)
            | (Value::Boolean(_), RtType::Boolean)
    )
}

/// The session's encryption key.
#[derive(Clone, Copy, PartialEq, Eq, Debug)]
pub(crate) enum EncryptionKey {
    Present,
    Deleted,
    /// Created after a delete; whether `EncryptionEnabled` answers Yes again is not pinned.
    Recreated,
}

/// The session language and WorkDate at the start of a test ([`Session::carried_state`]).
#[derive(Debug, Clone, Copy)]
pub struct CarriedState {
    language: i32,
    work_date: Option<i32>,
}

/// One part of a [`CarriedState`].
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum CarriedPart {
    /// `GlobalLanguage`.
    Language,
    /// `WorkDate`.
    WorkDate,
}

impl CarriedState {
    /// Whether `other` holds another value for `part`.
    pub fn differs(&self, other: &CarriedState, part: CarriedPart) -> bool {
        match part {
            CarriedPart::Language => self.language != other.language,
            CarriedPart::WorkDate => self.work_date != other.work_date,
        }
    }

    /// This state with `part` taken from `from`.
    pub fn with_part(mut self, from: &CarriedState, part: CarriedPart) -> CarriedState {
        match part {
            CarriedPart::Language => self.language = from.language,
            CarriedPart::WorkDate => self.work_date = from.work_date,
        }
        self
    }
}

pub struct Session {
    pub engine: Arc<Engine>,
    pub last_error: AlError,
    /// How many errors AL code caught in this session (`Session::catch_error`, caught_errors.rs).
    caught_errors: u64,
    depth: usize,
    /// Emptied vectors of call values (arguments, a frame's slots, a builtin's operands), taken again by the next call
    /// (`spare_vec`, `return_vec`): a call of a procedure or a builtin allocates nothing once there are some.
    spare_vecs: Vec<Vec<Value>>,
    /// The view each table element with LinkTable and no LinkFields below another table element had at its first pass of the running
    /// export, by (xmlport instance address, node): every later pass starts from it again (`xmlports.rs` `xp_pass_start`).
    pub(crate) xp_pass_views: Vec<(usize, usize, xmlports::PassView)>,
    /// The objects of the routines on the call stack, innermost last (builtins scoped to an app,
    /// `NavApp.GetCallerModuleInfo`).
    pub(crate) frames: Vec<usize>,
    /// How many of the test runner's steps around a test run now (`single_unmeasured.rs` `in_runner_step`).
    pub(crate) runner_steps: u32,
    /// The state of `records/xrec_operation.rs`: the xRec each `Rename` left on its record variable, and whether a
    /// `DeleteAll(true)` row's xRec was served.
    pub(crate) xrec_operation: records::xrec_operation::XrecOperation,
    /// Set by `exec/run.rs` `run_iface` around an interface call, taken by the callee's frame (`records::ByValueCall`).
    pub(crate) next_interface_call: bool,
    /// What `exec/run.rs` `run_call` knows of the next call: where each argument comes from (`Session::by_value_arg_origins`) and
    /// whether it names a receiver (`Rec.Proc(Rec)`, not `Proc(Rec)`); taken once by the callee's frame
    /// (`records::ByValueCall`), cleared by `run_call` when the call ends before its frame.
    pub(crate) next_call: records::NextCall,
    /// The state of each table element without LinkTable right below another table element at the end of its last pass of the
    /// running export, by (xmlport instance address, node) (`xmlports.rs` `xp_unlinked_pass_start`).
    pub(crate) xp_unlinked_passes: Vec<(usize, usize, xmlports::UnlinkedPass)>,
    /// The table element records (by address) of linked elements with LinkFields whose link filter an export under
    /// SourceTableView moved into the view's group: their GetFilters reads '' afterwards (xmlports.rs, corpus PR 896).
    pub(crate) xp_link_hidden: Vec<usize>,
    /// The routine and current statement position of every frame, parallel to `frames` (`callstack.rs`).
    pub(crate) call_stack: Vec<CallFrame>,
    /// The object whose routine raised the last AL error that left a routine (the innermost frame of its call stack).
    pub(crate) error_raised_in: Option<usize>,
    /// `error_raised_in` before that error (`faultsite.rs`).
    raised_before: Option<usize>,
    /// The test runner's frames below a test, in `Callstack` form (`callstack.rs`); empty outside a test run.
    pub(crate) runner_frames: String,
    /// `faultsite.rs`: whether to record where errors and refusals leave from, and the last one.
    fault_trace: bool,
    fault_site: Vec<faultsite::FaultFrame>,
    /// A refusal was raised where `fault_site` cannot name its statement (`Session::refusal_site`).
    fault_site_lost: bool,
    /// `IsolatedStorage` by (scope, key): the value, whether it was stored encrypted, and whether it was stored from a
    /// SecretText (corpus:"LT CU Try Tests"/SecretText_GetIntoText_InTryFunction, corpus:"LT CU Try Tests"/SecretText_GetIntoText_Direct: such a value cannot be read into a Text).
    pub(crate) isolated_storage: std::collections::HashMap<(String, String), (String, bool, bool)>,
    /// What the isolated storage held at the last commit: a rollback goes back to it (session/
    /// corpus:"PA Misc Contracts"/IsolatedStorage_NotRolledBack, whose name is the opposite of its result).
    pub(crate) isolated_committed: std::collections::HashMap<(String, String), (String, bool, bool)>,
    /// The isolated storage keys the running test method set (a page background task reads them differently, sessionops.rs Get).
    pub(crate) isolated_set_in_test: std::collections::HashSet<(String, String)>,
    /// The isolated storage keys this test codeunit set, in this test or an earlier one (isolated_storage_reads.rs).
    pub(crate) isolated_written_in_codeunit: std::collections::HashSet<(String, String)>,
    /// The rows this test codeunit wrote and the tables it locked, as a page background task's locking read meets them.
    pub(crate) row_locks: bg_readisolation_lock::CodeunitRowLocks,
    /// What a later test of the running codeunit may not reach (`storage_checkpoint.rs`).
    unmeasured: storage_checkpoint::Unmeasured,
    /// The TaskScheduler tasks this session created (`tasks.rs`).
    pub(crate) tasks: tasks::Tasks,
    /// An install codeunit is running.
    install_scope: bool,
    /// The company data codeunit (Microsoft's DemoTool) builds the company (`set_company_build`).
    company_build: bool,
    /// The code runs in a session without a client (`set_no_client`).
    no_client: bool,
    /// The code runs in a session `StartSession` started (`bgsession.rs`).
    pub(crate) background_session: bool,
    /// The store's `mutations()` after the last write of a kind a cell measures in the session `StartSession` started (`bgsession.rs`).
    pub(crate) background_measured_at: u64,
    /// What decides the end of that session when it fails (`bgsession.rs`).
    pub(crate) background_notes: bgsession::BgNotes,
    /// How many sessions `StartSession` started in this session (`bgsession.rs`).
    pub(crate) sessions_started: i32,
    /// An install routine runs in BC's install session, which has no client (`set_install_without_client`).
    install_without_client: bool,
    /// The session's data comes from a baseline in which the company data codeunit built the company to its end
    /// (`Baseline::company_built`).
    pub(crate) company_built: bool,
    /// The logins whose writes the session's data holds (`Baseline::held_logins`).
    pub(crate) held_logins: HeldLogins,
    /// The session's data is what a test codeunit left (`Baseline::codeunit_left`).
    pub(crate) codeunit_left: bool,
    /// The sequences whose calls in a later codeunit pass through the assumption beside them: those of the baseline the
    /// session started from and those a rollback's rule answered (`Baseline::later_codeunit_sequences`).
    pub(crate) later_codeunit_sequences: baseline::LaterCodeunitMarks,
    /// The demo tables the running test's own code wrote, while the write stands (`records/demo_written.rs`).
    demo_written: crate::records::demo_written::DemoWritten,
    /// The running test's own code (not install code) wrote General Ledger Setup (table 98), before any caption of areas 1 or 101
    /// was resolved (`setup_caption_read_early`): such captions read the test's row (`refuse_setup_caption`).
    pub(crate) gl_setup_written: bool,
    /// A caption of areas 1 or 101 was resolved before the session's code wrote General Ledger Setup: Base Application's
    /// SingleInstance resolvers then keep the row install code wrote.
    pub(crate) setup_caption_read_early: bool,
    /// Registered table connections by (type member, lower-case name), and the default name per type.
    pub(crate) table_connections: std::collections::HashSet<(i32, String)>,
    pub(crate) default_table_connection: std::collections::HashMap<i32, String>,
    /// The CRM table connections and their rows (`crm.rs`).
    pub(crate) crm_stores: crm::CrmConnections,
    /// Number sequences by (company, name); a global sequence has an empty company.
    pub(crate) sequences: std::collections::HashMap<(String, String), sessionops::Sequence>,
    /// Each sequence this session restarted or deleted, as it was just before the first of those (`numbers_taken.rs` in
    /// al-testrun: what a codeunit under runner 130450 leaves of it).
    pub(crate) sequences_changed: std::collections::HashMap<(String, String), sessionops::SequenceChange>,
    /// What AL code reached of the table data and when each sequence was inserted (`sequence_start.rs`).
    access_notes: sequence_start::Notes,
    /// The number sequences of the running test codeunit as transactional state (`sequence_tx.rs`).
    sequence_tx: sequence_tx::SequenceTx,
    /// Why no NumberSequence call of this session can have BC's answer (`storage_checkpoint.rs`); `None`: every call runs.
    numbers_unmeasured: Option<Rc<str>>,
    /// The one instance of each `SingleInstance = true` codeunit in this session.
    singletons: std::collections::HashMap<usize, Rc<RefCell<Instance>>>,
    /// The notes on the watched single instances' globals (`single_track.rs`).
    si_track: Option<Box<single_track::Track>>,
    /// Single instances moved in from an earlier test codeunit's session that this session has not used yet.
    singles_unclaimed: std::collections::HashSet<usize>,
    pub(crate) store: al_data::memory::MemStore,
    /// Private tables of temporary records, by temp id.
    pub(crate) temps: std::collections::HashMap<u64, al_data::memory::MemStore>,
    next_temp: u64,
    /// Ids of temporary tables whose last record variable has gone (`TempId`); freed on the next use of a temporary table.
    pub(crate) temp_release: Rc<RefCell<Vec<u64>>>,
    pub(crate) next_guid: u64,
    /// The key mixed into every Guid the session makes (see [`Session::fresh_guid`]): the host's seed
    /// (`al_host::seed::fixed_guid_key`), or the test method's (`Session::seed_test_method`, ADR-061).
    guid_key: u64,
    /// What `Randomize()` without a seed reseeds from, plus a count: the host's seed, or the test method's derived seed
    /// (ADR-061).
    pub(crate) unseeded_base: i32,
    /// AL code of this session called `Randomize(n)`: the sequence goes on into the next test of the codeunit, as in BC
    /// (corpus:"Probe Random Seeded"/RJ_Randomize_Seed7_InOneTest, corpus:"Probe Random Seeded"/RJ_Randomize_Seed7_RandomInTheNextTest), so a test method's start no longer reseeds it (ADR-061).
    pub(crate) randomized_with_seed: bool,
    /// The session's `Random` (`System.Random`, `Randomize`); see `hostvalues.rs`.
    pub(crate) rng: al_host::random::NetRandom,
    /// How many numbers `Random` has drawn in this session (a test that draws after tests that did not run sees another
    /// sequence than BC's).
    pub(crate) random_draws: u64,
    /// How many AL routine calls the session has made: `Record.IsDirty` notes whether a record write ran triggers or
    /// subscribers (isdirty.rs).
    pub(crate) calls_made: u64,
    /// `SessionInformation.SqlStatementsExecuted` and `SqlRowsRead` (sqlcount.rs).
    pub(crate) sql: sqlcount::SqlCounters,
    /// How many record methods that Record.IsDirty tracks are running (isdirty.rs).
    pub(crate) dirty_ops_open: u32,
    /// The writes with triggers that are running, innermost last (isdirty.rs `DirtyFrame`).
    pub(crate) dirty_frames: Vec<crate::isdirty::DirtyFrame>,
    /// The xRec handles that triggers and table events were given, while they live (xrec_blobs.rs).
    pub(crate) live_xrecs: Vec<std::rc::Weak<std::cell::RefCell<al_builtins::value::RecordState>>>,
    /// Whether the test running has reseeded the `Random` sequence (`Randomize`); see [`Session::inherited_random_draws`].
    pub(crate) reseeded_in_test: bool,
    /// How many numbers `Random` has drawn from a sequence the test running did not seed itself.
    pub(crate) inherited_draws: u64,
    /// The run seed reseeded `Random` when the test running began (`Session::seed_test_method`, ADR-061).
    pub(crate) run_seeded_in_test: bool,
    /// Of `inherited_draws`, those from a sequence the run seed did not restart either: they go on with what the tests
    /// before drew (after a `Randomize(n)` of theirs).
    pub(crate) carried_draws: u64,
    /// How many `Randomize()` calls without a seed the session has seen.
    pub(crate) unseeded_randomizes: i32,
    pub(crate) next_row_version: i64,
    /// The write clock (al-data `row_writes.rs`): every write that stamps a row, every Delete and DeleteAll call that found a
    /// row and every Truncate call (on an empty table too) moves it; page code reads it to tell whether code wrote.
    pub(crate) writes: al_data::memory::WriteClock,
    /// How many times the store rolled back (`rollback_transaction`): a rollback takes rows back and moves neither count above.
    pub(crate) rollbacks: u64,
    /// The highest SystemRowVersion install code gave a row (`Session::mark_install_end`): a row at or below it was
    /// written by install code (ADR-046 amendment 1, A2 item d).
    pub(crate) install_row_version: i64,
    /// The last row version of the restored database (`TableProvider::last_row_version`), 0 without one: the session's
    /// counter starts there, and rows at or below it are restored rows, not install code's.
    pub(crate) restored_row_version: i64,
    /// `SessionId()` of an install session, which is not the test session (ADR-046 amendment 1, A4 item 1).
    session_id_override: Option<i32>,
    /// Last AutoIncrement value handed out per table (and company). It is not part of the
    /// store: a rollback undoes rows but not the counter (corpus:"Test AutoInc Explicit Key"/AutoInc_DeleteAll_DoesNotRewindCounter).
    pub(crate) autoinc: std::collections::HashMap<(String, u32), i64>,
    /// The counter each table had before the first Truncate of the open transaction; a rollback puts it back (corpus record/TestAutoIncrementEdges.al:36-170).
    pub(crate) truncate_undo: std::collections::HashMap<(String, u32), i64>,
    /// Records inside an OnValidate (by handle) with the field values from before the outermost Validate, which nested
    /// Validates of the same record see as xRec (corpus record/TestXRecContracts.al:133), and the mark that xRec gets (`records::BeforeImage`).
    pub(crate) validating: Vec<(usize, crate::records::BeforeImage)>,
    /// The records (by handle) whose `validating` entry a part's link stamp pushed (`stamp_from_filters_seen_as`): the platform validates the link value, so the entry holds whatever code runs at that moment.
    pub(crate) stamp_validating: Vec<usize>,
    /// The OnBeforeValidateEvent or OnAfterValidateEvent being raised now, innermost last (`records/validate_event_xrec.rs`).
    pub(crate) validate_events: Vec<crate::records::validate_event_xrec::ValidateEvent>,
    /// The call site named for the Validate about to start, with its record's handle (`Session::validate_at`).
    pub(crate) validate_site: Option<(usize, crate::records::ValidateSite)>,
    /// The Validates running now, innermost last (`Session::while_validating`).
    pub(crate) validate_sites: Vec<crate::records::ValidateRun>,
    /// The (Rec, xRec) pairs that have one view (`records/xrec_view_to_rec.rs`).
    pub(crate) shared_views: crate::records::SharedViews,
    /// The insert, modify and delete triggers running now, innermost last (`records/running_call_xrec.rs` `WriteTriggerRun`).
    pub(crate) write_trigger_runs: Vec<crate::records::WriteTriggerRun>,
    /// The table procedures that run on a record by a plain call (no operation of the record called them), innermost
    /// last: the record's handle, the depth of `call_stack` inside the procedure and its blank xRec. A Validate of that
    /// record in the procedure's own body passes this xRec (`RecordOp::Validate`).
    pub(crate) plain_proc_xrec: Vec<(usize, usize, crate::records::Rec)>,
    /// How many table extension insert or delete triggers run now (`Session::run_ext_trigger_unmeasured_xrec`).
    pub(crate) ext_xrec_triggers: u32,
    /// Per record handle, the `touched` flag of an `Insert(true)` or `Delete(true)` of the measured shape whose subscribers
    /// or extension trigger may still run (`records/ext_trigger_xrec.rs` `AtCall`, which drops its entry when the call ends).
    pub(crate) ext_before_watch: crate::records::ext_trigger_xrec::ExtBeforeWatch,
    /// The measured `Insert(true)` and `Delete(true)` calls still running, newest last (`records/insert_delete_xrec.rs`
    /// `CallXRec`, which drops its entry when the call ends).
    pub(crate) insert_delete_calls: crate::records::insert_delete_xrec::InsertDeleteCalls,
    /// The running calls of `records/write_call_xrec.rs`, newest last.
    pub(crate) write_calls: crate::records::write_call_xrec::WriteCalls,
    /// Every running `Insert`, `Delete`, `Modify`, `Rename` and `DeleteAll` row, admitted as a call or not, newest last
    /// (`records/running_ops.rs`).
    pub(crate) running_ops: crate::records::running_ops::RunningOps,
    /// The `call_stack` lengths at which a table's own `OnInsert` or `OnDelete` of a single statement runs, innermost last
    /// (`records/insert_delete_xrec.rs` `Session::run_insert_delete_table_trigger`).
    pub(crate) statement_table_triggers: Vec<usize>,
    /// A row of a `ModifyAll(.., true)` whose xRec gets the primary key runs now (`records/same_dep_cell.rs`
    /// `Session::same_dep_bulk_row`, `BulkServe::XRecKey`); set and restored around the row's Modify (`recmeta.rs`
    /// `modify_all_rows`).
    pub(crate) modify_all_pk_xrec: bool,
    /// Per running row of a descending DeleteAll, whether its row code read a stored row or wrote a temporary table (`records/delete_all_order.rs`).
    pub(crate) row_code_unmeasured: crate::records::delete_all_order::RowCodeUnmeasured,
    /// The xRecs of the table procedures that run on a record with an xRec they share with their caller or a running call
    /// (`ProcXrec::Shared` and `ProcXrec::SharedReadOnly`), innermost last.
    pub(crate) shared_proc_xrec: Vec<crate::records::Rec>,
    /// The `call_stack` index of each frame an interface method call entered (`run_iface`), innermost last: the codeunit
    /// procedure is reached through an interface (records/running_call_xrec.rs tells the chains apart by it).
    pub(crate) iface_frames: Vec<usize>,
    /// Each `Codeunit.Run` of a codeunit variable that runs, innermost last
    /// (`clear_shared_codeunit/uncalled_tree.rs` reads who ran the owner of a `ClearAll`).
    pub(crate) run_callers: Vec<clear_shared_codeunit::RunCaller>,
    /// The Codeunit locals of the test codeunit's frame at the call it runs now (`clear_shared_codeunit/walk.rs`).
    pub(crate) walk_test_locals: clear_shared_codeunit::TestLocals,
    pub(crate) cx: al_data::AccessContext,
    /// The tables that held a row when the install baseline was captured (none without one).
    pub(crate) baseline_rows: std::collections::BTreeSet<u32>,
    /// The origin of the baseline the session restored and the store's change counter right after
    /// (`Session::baseline_origin`).
    pub(crate) baseline_origin: Option<(u64, u64)>,
    /// Why a write of the platform's seed rows was refused (`platform::seed`); the session then refuses every test.
    pub(crate) seed_refusal: Option<String>,
    /// Whether the builtin being called has its result used (ADR-011 `ret_used`).
    pub(crate) ret_used: bool,
    /// The routine `call` returned from last ended by running `exit(value)` (al-vm pages/record_trigger_answer.rs).
    pub(crate) exited_with_value: bool,
    /// The form of the text of the `FieldError` being called, for the text `GetLastErrorText(true)` answers
    /// (`Ctx::field_error_with_form`); `None` outside such a call.
    pub(crate) field_error_form: Option<al_builtins::native::ErrorTextForm>,
    /// The parameters of the routine that just failed with an error, as it left them:
    /// the caller writes its `var` arguments back before it handles the error. Each call site clears it before its call
    /// (interp.rs), so it takes only what its own routine left; see caught_errors.rs.
    pub(crate) error_finals: Option<Vec<Value>>,
    /// The scalar globals passed by `var`, and the globals handed to a MockGraphQuery parameter by reference
    /// (`dotnet/mock_param.rs`), of a procedure call that is still running. BC passes the argument by reference,
    /// the runtime copies it in and back; the two differ only when code reaches the global by its own name while the call
    /// runs. To a procedure of the same instance the callee's parameter aliases the global (`interp::alias_access`,
    /// corpus:"LT QP Var Global Alias"); to another instance such an access is refused. Empty almost always,
    /// so the check on a global access is one length test.
    pub(crate) var_alias_watch: Vec<AliasWatch>,
    /// The transaction model of the running test method (set by the test runner).
    pub tx_model: TxModel,
    /// Whether a test codeunit is executing (a test codeunit cannot be run from one).
    pub in_test_codeunit: bool,
    /// The test session runs the code it runs when it opens the company: the Company Triggers subscribers and the login
    /// (set by al-testrun `install::test_session_company_open`, cleared on every exit). Read by `setup_ask_cells.rs`.
    pub opening_company: bool,
    /// The marks of install facts (`InstallFacts::assumed`) the code of that step reached by reading a table, kept for the
    /// tests that see what the step wrote (`Session::install_assumed`, al-testrun `install::company_open_marks`).
    pub company_open_assumed: std::cell::Cell<al_builtins::assumptions::HitBits>,
    /// The test codeunit runs under its RequiredTestIsolation = Function or Disabled, as BC's TestRunnerHub runs it
    /// (al-testrun `RunOptions::required_isolation`), not under a test runner codeunit's TestIsolation.
    pub isolation_from_hub: bool,
    /// The test codeunit runs under Disabled isolation: from the hub (`isolation_from_hub` set) or from a test runner's
    /// TestIsolation = Disabled.
    pub hub_disabled: bool,
    /// What Insert and Modify keep of a Blob the record never loaded (`records/blob_saves.rs`).
    pub(crate) blob_saves: crate::records::blob_saves::BlobSaves,
    /// `MinimumActiveRowVersion` while the tests of a test codeunit run (`min_row_version.rs`).
    pub(crate) iso_min: min_row_version::IsoMin,
    /// The test runner's step that assigns the permission sets of a test method runs (codeunit 130302 "Set State Test
    /// Run", al-testrun `runner_reset.rs`): `PermissionTestHelper.AddEffectivePermissionSet` runs there on the assumption
    /// `runner-permission-sets-grant-all` instead of refusing.
    pub runner_permission_step: bool,
    /// The TestPermissions of the running test method (`effective_test_permissions`) and the test codeunit it was set for, as the runner's
    /// reset step found them; `None` outside a test method (an OnRun, an install). Read by `test_method_permissions_disabled`.
    pub test_method_permissions: Option<(Option<usize>, String)>,
    /// ADR-066 decision 1: the test codeunit run of a test runner codeunit (`test_runner_host.rs`).
    pub(crate) runner_host: test_runner_host::RunnerHost,
    /// `al-runner test --ignore-permission-mock`: a test that assigns a permission set itself
    /// (`PermissionTestHelper.AddEffectivePermissionSet`) runs on with every access granted, on the assumption
    /// `permissions-not-enforced`, instead of being refused.
    pub ignore_permission_mock: bool,
    /// `al-runner test --permissions off` (ADR-062 section 5): no access kind is enforced, whatever stage is on by
    /// default (`permissions::Stage`).
    pub permissions_off: bool,
    /// The Role IDs `PermissionTestHelper.AddEffectivePermissionSet` assigned since the last `Clear` (ADR-062).
    pub(crate) permission_roles: Vec<String>,
    /// What the assigned sets give; `None` when the session is unrestricted (no set assigned, or sets that grant
    /// everything such as SUPER). Every access point checks only `is_some()` (`permissions.rs`).
    pub(crate) permissions: Option<Arc<permissions::EffectivePermissions>>,
    /// The test runner's step assigned its sets since the last `Clear` (they are not composed: assumption
    /// `runner-permission-sets-grant-all`); a set the test assigns on top of them leaves a session that is not fully
    /// composed (ADR-062 probe P25).
    pub(crate) runner_permission_sets: bool,
    /// The shadow run (`permission_shadow.rs`): the roles of the runner's step, and whether the session evaluates them.
    pub(crate) shadow_roles: Vec<String>,
    pub(crate) shadow_active: bool,
    pub(crate) shadow_lower_bound: bool,
    /// Set by AL code's record method call right before `record_op` of a restricted session, taken there (ADR-062).
    pub(crate) permission_from_al: bool,
    /// With `permission_from_al`: the call is a RecordRef's (`refs.rs`), taken by `record_op` with it.
    pub(crate) permission_from_recordref: bool,
    /// The record methods that run while the permission gate is on, innermost last (`permission_bulk_no_match.rs`).
    pub(crate) record_calls: Vec<crate::permission_bulk_no_match::RecordCall>,
    /// Set by AL code's `Record.SetFilter` right before `record_op_from_al`, taken by the SetFilter of `record_op_inner`.
    pub(crate) setfilter_from_al: bool,
    /// Set by `FieldRef.SetFilter` right before `record_op_from_al`, taken by the SetFilter of `record_op_inner`
    /// (`records/option_caption_filter.rs`).
    pub(crate) setfilter_from_fieldref: bool,
    /// True while the fields of `SetAutoCalcFields` are calculated after a read: that read is allowed (corpus:"LT Y24 Perm Reads"
    /// Y24_P15_FlowFieldsNothingOnSource, `autocalc_findfirst`).
    pub(crate) permission_autocalc: bool,
    /// True while a page calculates the FlowFields of its controls: BC drops such a control when the session cannot read the
    /// source table (corpus:"LT Y24 Perm Reads" Y24_P15, `testpage_field`), which the runtime does not model, so a denial refuses.
    pub(crate) permission_page_calc: bool,
    /// True while the AL call `Record.FindFirst` of a fresh, stored record scans for its row and loads it (`Session::as_find_first`): the FlowField filters checked
    /// then are checked for it (permission_system_flowfield.rs).
    pub(crate) find_first_read: bool,
    /// The record method AL code is calling on a Record variable, with that variable's identity (`Ctx::record`,
    /// `Session::begin_al_record_call`): the one fact of an AL call site the system FlowField permission reads
    /// (permission_system_flowfield.rs).
    pub(crate) al_record_call: Option<(usize, al_builtins::record_op::RecordOp)>,
    /// The source table (object index) of a page while it opens (`open_page_as`): a read the page makes of it, when the table is
    /// empty, raises nothing (`Session::page_open_read_allowed`).
    pub(crate) permission_opening_source: Option<usize>,
    /// Why a report the running test reaches cannot run (set by the test runner from the static reach, `None`: no such
    /// report). A permission denial the test would catch is refused when it is set: the test goes on to the report, is
    /// refused there, and by then has changed state a later test of the codeunit reads (ADR-062 stage 2).
    pub report_refusal_after_denial: Option<String>,
    /// The object whose `Permissions` property and app decide the accesses of the next checks, where no AL frame makes them
    /// (a query, xmlport or report reading its tables, ADR-062 stage 2). `None`: the object of the current frame.
    pub(crate) permission_caller: Option<usize>,
    /// The xmlport whose export runs: the reads the runtime makes for it (not AL code) are decided as that object's.
    pub(crate) permission_run_object: Option<usize>,
    /// The global variable (object index of the routine, slot) a query method is called on, from `run_native` to `query_op`.
    pub(crate) query_receiver: Option<(usize, usize)>,
    /// The KeyRef method that runs was called on a declared local variable of a codeunit procedure, from `run_native` to
    /// `unopened_refs.rs` `keyref_unassigned_measured`.
    pub(crate) keyref_receiver_local: bool,
    /// The object index of the test codeunit being run (set by the test runner).
    pub(crate) test_object: test_object::TestObject,
    /// The `TestHttpRequestPolicy` of the running test codeunit (`None`: the property is absent).
    pub(crate) http_policy: Option<&'static str>,
    /// A scratch run (`al-runner serve`'s `execute`): the text of every `Message` raised outside a test
    /// method, in order. `None`: such a call is refused, as BC's behaviour then is not pinned.
    pub(crate) scratch_messages: Option<Vec<String>>,
    /// `--tdd` (ADR-051 decision 5): the stubs that ran since the last [`Session::take_tdd_reached`].
    pub(crate) tdd_reached: std::collections::BTreeSet<String>,
    /// The filters in filter group 1 (the global group) per table object, and when they end (`group1_sessions.rs`).
    pub(crate) global_group1: group1_sessions::Group1Filters,
    /// Value capture and loop tracking (`capture.rs`); `None`: off, and the statements run as they always did.
    pub(crate) capture: Option<Box<capture::Capture>>,
    /// Which executable form the next routine runs (one byte): the plain one, the captured one (a capture is on and the
    /// routine is one of the run's apps), or the debug one (a debugger is attached, ADR-048).
    pub(crate) form: Form,
    /// The debugger attached to this session (ADR-048); `None`: no debugger, and the statements run as they always did.
    pub(crate) debug: Option<Box<debug::Debugger>>,
    /// The constants of the program that cost something to build (a Decimal parsed from its text, a shared text, an
    /// Option's member list), built the first time a node is evaluated, by the address of the node: the program does not
    /// change while the session runs.
    constants: std::collections::HashMap<usize, Value, interp::PtrHash>,
    /// Set from another thread to stop the AL code of this session: every loop iteration checks it
    /// and ends the running test with `Signal::Unsupported` (the runner's per-test time limit).
    pub(crate) stop: Arc<std::sync::atomic::AtomicBool>,
    /// How many times the session made its changes durable (`commit_transaction`). A runner reads
    /// it around a test method to see whether the method committed (test isolation, `isolation.rs` in al-test-cli).
    pub commits: u64,
    /// Whether a record of the session may be a measured Blob source (`blob_transfer::Sources`).
    pub(crate) blob_sources: blob_transfer::Sources,
    /// The `[ErrorBehavior(Collect)]` scopes on the call stack and the errors they hold (see `errorcollect.rs`).
    pub(crate) error_scopes: errorcollect::Scopes,
    /// The field values of a fresh record, by table: see `Session::initial_fields`.
    pub(crate) initial_cache: std::collections::HashMap<usize, records::InitialFields>,
    /// Tables with an ad-hoc key appended, by (table object, key fields): see `Session::table`.
    pub(crate) adhoc_tables: RefCell<AdhocTables>,
    /// Imported media objects and media sets (the platform tables behind Media fields).
    pub(crate) media: al_builtins::media::MediaStore,
    /// Media objects a Modify or Delete removed from Tenant Media: `.0` since the last commit (a rollback puts them back),
    /// `.1` committed since the test runner's checkpoint (its restore puts them back). See `Session::release_media`.
    pub(crate) media_removed: (Vec<RemovedMedia>, Vec<RemovedMedia>),
    /// A `ModifyAll(Field, Value, false)` of a table without modify events is running: every row is written, also one whose value
    /// does not change (recmeta.rs `modify_all`).
    pub(crate) bulk_modify: bool,
    pub(crate) appended_key_marked: bool,
    /// The RecordRefs that Variants hold, and whether the `RecordRef.GetTable` that runs was given a Variant
    /// (`recordref_variant.rs`).
    pub(crate) variant_refs: recordref_variant::VariantRefs,
    /// Set while a `TestField.SetValue` written with a Variant argument runs (`TestField.SetValueVariant#1`).
    pub(crate) set_value_from_variant: bool,
    /// Set while a call lowering picked by the written type of its argument runs (`Ctx::set_written_arg`).
    pub(crate) written_arg: Option<al_builtins::fieldref_variant_cells::WrittenArg>,
    /// Set while the body of an `asserterror` that is one `FieldRef.Value` write runs (`fieldref_value_into::lone_write`): the
    /// number of `asserterror` bodies running, that one included.
    pub(crate) lone_assert: Option<usize>,
    /// Set while a host page's `TestPage.New()` runs: the parts it links afresh run no OnNewRecord.
    pub(crate) host_new_running: Option<bool>,
    /// Set while a host page's open links its parts (`sync_parts_at_open`).
    pub(crate) part_open_running: bool,
    /// The host move whose parts are reading again: Next and Previous, a GoToKey or GoToRecord that stayed on the row, and the
    /// moves `pageops.rs` syncs in its last branch (GoToRecord, GoToKey and the others) (`pages/empty_part_rec.rs`).
    pub(crate) host_move_running: Option<pages::HostMove>,
    /// The part whose calls after the test's own filter take the steps of `pages/part_update_left_view.rs`
    /// (`TestFilterReread`): a test call on any other page ends them.
    pub(crate) test_filter_steps: Option<std::rc::Weak<std::cell::RefCell<pages::PageState>>>,
    /// A host move syncs a part that serves its rows from OnFindRecord or OnNextRecord: the part keeps its rows when its link
    /// values did not change (`pages/parts.rs` `sync_parts_with`).
    /// `Some(true)`: a part that shows no row or only its blank line stays as it is too (a part linked through a Provider that
    /// stayed on its row).
    pub(crate) part_sync_keeps_same_link: Option<bool>,
    /// The host session behind `DotNet` values; ends with the session (ADR-014 section 6).
    pub(crate) dotnet: dotnet::DotNetState,
    /// The session's application areas as `ApplicationArea()` reads them: `#Basic,#Suite`, or the
    /// empty text, which enables every area. The test runner empties it before each test method
    /// (corpus session-system/TestSessionApplicationAreaTestBoundary.al:67552).
    pub application_areas: String,
    /// The clock and the identity (ADR-006).
    pub(crate) host: al_host::Host,
    /// The companies the run declared, the session company first (ADR-046 decision 2, `--companies`); empty for the
    /// default of one company.
    pub(crate) companies: Vec<String>,
    /// Companies the selected test-data provider explicitly backs; this does not add companies to the host's declaration.
    pub(crate) backed_companies: Vec<String>,
    /// (company, table) -> why the rows of a per-company table in a company other than the session company are not known
    /// (ADR-046 decision 6, `Session::mark_company_unknown`).
    pub(crate) company_unknown: std::collections::HashMap<(String, u32), String>,
    /// The companies made by `Database.CopyCompany` from the session company (or from another such company): they hold
    /// the session company's rows as they were, so the rows install code wrote there are known
    /// (`Session::copy_company`, `Session::cx_for`).
    pub(crate) full_copies: std::collections::BTreeSet<String>,
    /// Rows whose SystemRowVersion is the Insert's, not BC's (`crate::state::RestampedRows`).
    pub(crate) restamped_rows: Vec<crate::state::RestampedRows>,
    /// While `Database.CopyCompany` inserts the Company row: that row and what the copy needs between the Before and the After
    /// event (`companies::CopyCompanyInsert`).
    pub(crate) copy_company: Option<companies::CopyCompanyInsert>,
    /// While `NavApp.LoadPackageData` inserts the rows of a data file: no table event is raised (`package_data`).
    pub(crate) package_load: bool,
    /// The time `Sleep` has waited, added to every clock reading.
    pub(crate) waited_ms: i64,
    /// The resource files AL code of this session read (`resource_reads.rs`).
    pub(crate) resource_reads: std::cell::RefCell<resource_reads::ResourceReads>,
    /// The running test's time limit in milliseconds, which its `Sleep` calls count toward (al-runner issue 5605), and
    /// the time they have asked for since the test started. `None` outside a test with a limit.
    pub(crate) sleep_budget: Option<i64>,
    pub(crate) slept_in_test: i64,
    /// Text this session encrypted: ciphertext to plain text (`Encrypt`, `Decrypt`).
    pub(crate) encrypted: std::collections::HashMap<String, String>,
    /// Where the session's encryption key stands: a key exists at the start (misc: corpus:"LT Encryption Key Delete"
    /// State_AtStart), `DeleteEncryptionKey` removes it and `CreateEncryptionKey` makes a new one.
    pub(crate) encryption_key: EncryptionKey,
    /// Temporary files created so far (`File.CreateTempFile` names them in order).
    pub(crate) temp_files: u32,
    /// ADR-040: the files a report on the allow-list was saved to in a rendered format, and for which nothing was
    /// written (path in lower case with `/`, name of the report). Any look at one is refused; a write by AL over the
    /// path ends the mark.
    pub(crate) render_pending_files: std::collections::HashMap<String, Arc<str>>,
    /// How a placeholder file came to be and whether an AL File holds it open (`placeholder_files.rs`).
    pub(crate) placeholder_files: placeholder_files::PlaceholderFiles,
    /// The Blob fields "Temp Blob Impl." opened a stream on (`temp_blob_impl_field.rs`).
    pub(crate) temp_blob_impl_fields: temp_blob_impl_field::TempBlobImplFields,
    /// The Blob fields of local temporary-table records a `[Test]` method opened streams on (`temp_blob_impl_field.rs`).
    pub(crate) test_local_blob_fields: temp_blob_impl_field::TestLocalBlobFields,
    /// The instant of the last system stamp (milliseconds since the Unix epoch).
    pub(crate) last_stamp: i64,
    /// The key and count of the draws of how far past a stamp the clock lands (`Session::stamp_millis`): the run seed's
    /// (`al_host::seed::clock_key`), per test method once `Session::seed_test_method` ran (ADR-045 amendment 2026-10-31).
    pub(crate) clock_key: u64,
    pub(crate) clock_draws: u64,
    /// The date `WorkDate(Date)` set; today until then.
    pub(crate) work_date: Option<i32>,
    /// The language `GlobalLanguage(Id)` set (`session_language.rs`).
    pub(crate) global_language: session_language::SessionLanguage,
    /// What `CaptionClassTranslate` translated in this session: (class text, GlobalLanguage then, caption). Cleared by
    /// `SelectLatestVersion` (types/PSCaptionClass.al:94-115).
    pub(crate) caption_translations: Vec<(String, i32, String)>,
    /// The rows a full `Get` read in the running test (`partial::FullGetRows`).
    pub(crate) full_get_rows: partial::FullGetRows,
    /// The (class text, GlobalLanguage) pairs the `CaptionClassTranslate` statement raised the UI Helper event for.
    pub(crate) ui_caption_translated: Vec<(String, i32)>,
    /// The row `load` is about to read came from `Get` (partial.rs: a `Get` of the row the buffer holds keeps what is loaded).
    pub(crate) get_load: bool,
    /// The row `load` is about to read came from `GetBySystemId` (al-runner issue 5913: a read in the transaction that wrote
    /// the row's version, record/crud/SbStaleOwnModify.al:467-640).
    pub(crate) sysid_load: bool,
    /// The row `load` is about to read came from `Find`, `FindFirst`, `FindLast` or `FindSet`: its buffer gets the origin a Get
    /// buffer gets (corpus:"LT Y76 Stale Buffers" Y76_Part1_FindFirst_FindLast, Y76_Part1_FindSet_Assign).
    pub(crate) find_load: Option<VersionHow>,
    /// The find about to start runs through a RecordRef: its flagged error text has its own rules (`empty_find_origin.rs`).
    pub(crate) find_through_recordref: bool,
    /// A RecordRef method that forwards to the record method of its name is running: that method, and those nested in it,
    /// are not a Record variable's (`assigned_audit.rs`).
    pub(crate) through_recordref: bool,
    /// How each RecordRef over the database Field table reached its row and who set its filters on RelationFieldNo
    /// (`platform/relation_field_no_readers.rs`).
    pub(crate) relation_field_no_refs: crate::platform::relation_field_no_readers::RecordRefTraces,
    /// The marks of the stored rows of temporary Field tables (`platform/relation_field_no_readers/marks.rs`).
    pub(crate) relation_field_no_stored: crate::platform::relation_field_no_readers::StoredMarks,
    /// Transactions: the depth of transaction-beginning constructs, and where the open transaction stands.
    pub(crate) tx: TxState,
    /// Handler functions and notifications of the running test method.
    pub(crate) ui_state: UiState,
    /// What the TestPage client keeps between calls.
    pub(crate) pages: PageClients,
    /// Event subscriptions and what the Event Subscription table reports.
    pub(crate) events: EventState,
    /// Code coverage recording.
    pub(crate) coverage: CoverageState,
    /// The report being run: language, trigger flow, dataset.
    pub(crate) report: ReportState,
}

/// Nested AL calls allowed before the session gives up. The corpus pins that a chain of 990 calls
/// completes and one of 5000 is refused (corpus:"Test Codeunit Recursion Depth").
/// The deepest call chain, the test method included: 991 recursive calls under a test run (codeunit/
/// corpus:"Test Codeunit Recursion Depth"/RecursionDepth_JustInsideTheCeiling_Completes); a [TryFunction] counts for two frames
/// (corpus:"PA Misc Contracts"/CallDepth_990, CallDepth_1000, CallDepth_1001).
pub const MAX_CALL_DEPTH: usize = 992;

/// The companies the selected test-data provider explicitly backs (`Session::backed_companies`).
fn backed_companies(engine: &Engine) -> Vec<String> {
    engine
        .test_data
        .as_ref()
        .and_then(|data| data.provider.known_companies())
        .unwrap_or_default()
}

/// The number sequences of the restored database, as a new session starts with them: the company's own under its
/// name, the others under none. A sequence that is not known to have handed out a value (its current value is its
/// start) hands out the start first.
fn restored_sequences(
    engine: &Engine,
    company: &str,
) -> std::collections::HashMap<(String, String), sessionops::Sequence> {
    let mut out = std::collections::HashMap::new();
    if let Some(td) = &engine.test_data {
        for s in td.provider.sequences() {
            let scope = if s.company_specific {
                company.to_string()
            } else {
                String::new()
            };
            out.insert(
                (scope, s.name),
                sessionops::Sequence {
                    increment: s.increment,
                    seed: s.start,
                    last: (s.current != s.start).then_some(s.current),
                },
            );
        }
    }
    out
}

/// The platform identity of a session on `host`, its companies resolved: those `host` declares, or with a restored database
/// that declares all of them, the companies the database knows.
fn session_ident(engine: &Engine, host: &al_host::Host, company: &str) -> platform::Ident {
    let mut ident = platform::Ident::of(host);
    let declared = declared_companies(engine, host, company);
    let restored = match declared {
        al_host::Companies::All => engine
            .test_data
            .as_ref()
            .map(|td| td.provider.known_companies().unwrap_or_else(|| td.provider.companies())),
        _ => None,
    };
    ident.resolve_companies(declared, restored);
    ident
}

/// The companies the host declares for a session of `engine` working in `company`. Without test data the session company
/// is the host's (ADR-058 `company.name` may rename it), and it is the first of the list (ADR-046 decision 2): the list
/// follows it, so install code, the Company table and `CompanyName()` agree. A list the rename would give a company twice
/// stays as given: the command line refuses it before the run (`alrunner-cli` `stability::check_company_names`). With
/// test data the restored company and the backup's list stay as they are.
fn declared_companies(engine: &Engine, host: &al_host::Host, company: &str) -> al_host::Companies {
    let declared = host.identity.companies();
    match &engine.test_data {
        None => declared.with_session_renamed(company).unwrap_or(declared),
        Some(_) => declared,
    }
}

/// The bytecode names a register with 16 bits; a routine that needs more is refused, never run in part.
fn too_many_registers(routine: &str) -> Signal {
    Signal::unsupported(format!(
        "routine `{routine}` needs more than 65,535 registers (locals and temporaries); the executable form cannot name them"
    ))
}

impl Session {
    /// How many `SetTableView` views the session still holds (tests only: an entry must not outlive its record).
    #[doc(hidden)]
    pub fn set_view_filter_entries(&self) -> usize {
        self.report.set_view_filters.len()
    }

    /// A session on the deterministic test host: a frozen clock and AL Runner's identity.
    pub fn new(engine: Arc<Engine>) -> Session {
        Session::with_host(engine, al_host::Host::default())
    }

    /// The files AL code wrote through the `File` type, for a test or a front end to inspect.
    pub fn files(&self) -> &dyn al_host::FileSystem {
        &*self.host.files
    }

    /// A session whose clock, identity and file system come from `host`.
    pub fn with_host(engine: Arc<Engine>, host: al_host::Host) -> Session {
        // The session of a run with test data works in the restored company.
        let host = match &engine.test_data {
            Some(td) => host.in_company(td.provider.company()),
            None => host,
        };
        let (company, user) = (host.identity.company_name(), host.identity.user_id());
        let (random_seed, guid_seed) = (host.random_seed, host.guid_seed);
        let clock_key = al_host::seed::clock_key(host.run_seed, 0, "");
        let ident = session_ident(&engine, &host, &company);
        let companies = ident.companies.clone();
        let backed_companies = backed_companies(&engine);
        let event_stats = Rc::new(platform::EventStats::default());
        event_stats.login.set(hostvalues::LoginTime {
            start: host.clock.now_utc_millis(),
            ..Default::default()
        });
        let media = al_builtins::media::MediaStore::default();
        let store = testdata::session_store(&engine, &ident, &event_stats, &media);
        let sequences = restored_sequences(&engine, &company);
        // A restored database hands out row versions after its own: every row a session writes sorts after the restored
        // rows, as on BC, where the counter is database wide (`TableProvider::last_row_version`).
        let restored_row_version = engine
            .test_data
            .as_ref()
            .and_then(|td| td.provider.last_row_version())
            .map_or(0, |v| i64::try_from(v).unwrap_or(i64::MAX));
        let mut session = Session {
            global_language: session_language::SessionLanguage::unset(),
            caption_translations: Vec::new(),
            full_get_rows: Default::default(),
            ui_caption_translated: Vec::new(),
            get_load: false,
            sysid_load: false,
            find_load: None,
            find_through_recordref: false,
            through_recordref: false,
            relation_field_no_refs: Default::default(),
            relation_field_no_stored: Default::default(),
            host,
            waited_ms: 0,
            resource_reads: Default::default(),
            companies,
            backed_companies,
            company_unknown: Default::default(),
            full_copies: Default::default(),
            restamped_rows: Vec::new(),
            copy_company: None,
            package_load: false,
            sleep_budget: None,
            slept_in_test: 0,
            encrypted: Default::default(),
            encryption_key: EncryptionKey::Present,
            temp_files: 0,
            render_pending_files: std::collections::HashMap::new(),
            placeholder_files: Default::default(),
            temp_blob_impl_fields: Default::default(),
            test_local_blob_fields: Default::default(),
            last_stamp: i64::MIN / 2,
            clock_key,
            clock_draws: 0,
            work_date: None,
            engine,
            last_error: AlError::default(),
            caught_errors: 0,
            depth: 0,
            spare_vecs: Vec::new(),
            xp_pass_views: Vec::new(),
            numbers_unmeasured: None,
            singletons: Default::default(),
            si_track: None,
            singles_unclaimed: Default::default(),
            xp_unlinked_passes: Vec::new(),
            xp_link_hidden: Vec::new(),
            store,
            temps: Default::default(),
            next_temp: 0,
            temp_release: Default::default(),
            next_guid: 0,
            guid_key: al_host::seed::fixed_guid_key(guid_seed.unwrap_or(random_seed)),
            unseeded_base: random_seed,
            randomized_with_seed: false,
            rng: al_host::random::NetRandom::new(random_seed),
            random_draws: 0,
            calls_made: 0,
            sql: sqlcount::SqlCounters::new_session(),
            dirty_ops_open: 0,
            dirty_frames: Vec::new(),
            live_xrecs: Vec::new(),
            reseeded_in_test: false,
            inherited_draws: 0,
            run_seeded_in_test: false,
            carried_draws: 0,
            unseeded_randomizes: 0,
            next_row_version: restored_row_version,
            writes: al_data::memory::WriteClock::default(),
            rollbacks: 0,
            install_row_version: restored_row_version,
            restored_row_version,
            session_id_override: None,
            autoinc: Default::default(),
            truncate_undo: Default::default(),
            validating: Vec::new(),
            stamp_validating: Vec::new(),
            validate_events: Vec::new(),
            validate_site: None,
            validate_sites: Vec::new(),
            shared_views: Default::default(),
            write_trigger_runs: Vec::new(),
            plain_proc_xrec: Vec::new(),
            ext_xrec_triggers: 0,
            ext_before_watch: Default::default(),
            insert_delete_calls: Default::default(),
            write_calls: Default::default(),
            running_ops: Default::default(),
            statement_table_triggers: Vec::new(),
            modify_all_pk_xrec: false,
            row_code_unmeasured: Default::default(),
            shared_proc_xrec: Vec::new(),
            iface_frames: Vec::new(),
            run_callers: Vec::new(),
            walk_test_locals: Default::default(),
            cx: al_data::AccessContext {
                company: company.into(),
                user: user.into(),
            },
            baseline_rows: Default::default(),
            baseline_origin: None,
            seed_refusal: None,
            ret_used: true,
            exited_with_value: false,
            field_error_form: None,
            error_finals: None,
            var_alias_watch: Vec::new(),
            frames: Vec::new(),
            runner_steps: 0,
            xrec_operation: Default::default(),
            next_interface_call: false,
            next_call: Default::default(),
            call_stack: Vec::new(),
            error_raised_in: None,
            raised_before: None,
            runner_frames: String::new(),
            fault_trace: false,
            fault_site_lost: false,
            fault_site: Vec::new(),
            isolated_storage: Default::default(),
            isolated_committed: Default::default(),
            isolated_set_in_test: Default::default(),
            isolated_written_in_codeunit: Default::default(),
            row_locks: Default::default(),
            unmeasured: Default::default(),
            tasks: Default::default(),
            install_scope: false,
            company_build: false,
            no_client: false,
            background_session: false,
            background_measured_at: 0,
            background_notes: Default::default(),
            sessions_started: 0,
            install_without_client: false,
            company_built: false,
            held_logins: Default::default(),
            codeunit_left: false,
            later_codeunit_sequences: Default::default(),
            demo_written: Default::default(),
            gl_setup_written: false,
            setup_caption_read_early: false,
            sequences,
            sequences_changed: Default::default(),
            access_notes: Default::default(),
            sequence_tx: Default::default(),
            table_connections: Default::default(),
            default_table_connection: Default::default(),
            crm_stores: Default::default(),
            tx_model: TxModel::default(),
            in_test_codeunit: false,
            opening_company: false,
            company_open_assumed: Default::default(),
            isolation_from_hub: false,
            iso_min: Default::default(),
            hub_disabled: false,
            blob_saves: Default::default(),
            runner_permission_step: false,
            test_method_permissions: None,
            runner_host: Default::default(),
            ignore_permission_mock: false,
            permissions_off: false,
            permission_roles: Vec::new(),
            runner_permission_sets: false,
            shadow_roles: Vec::new(),
            shadow_active: false,
            shadow_lower_bound: false,
            permission_from_al: false,
            permission_from_recordref: false,
            record_calls: Vec::new(),
            setfilter_from_al: false,
            setfilter_from_fieldref: false,
            permission_autocalc: false,
            permission_page_calc: false,
            find_first_read: false,
            al_record_call: None,
            permission_opening_source: None,
            report_refusal_after_denial: None,
            permission_caller: None,
            permission_run_object: None,
            query_receiver: None,
            keyref_receiver_local: false,
            permissions: None,
            test_object: Default::default(),
            http_policy: None,
            scratch_messages: None,
            tdd_reached: Default::default(),
            global_group1: Default::default(),
            capture: None,
            form: Form::Plain,
            debug: None,
            constants: Default::default(),
            stop: Arc::new(std::sync::atomic::AtomicBool::new(false)),
            commits: 0,
            blob_sources: Default::default(),
            error_scopes: Default::default(),
            initial_cache: Default::default(),
            adhoc_tables: Default::default(),
            media,
            media_removed: Default::default(),
            bulk_modify: false,
            appended_key_marked: false,
            variant_refs: Default::default(),
            set_value_from_variant: false,
            written_arg: None,
            lone_assert: None,
            host_new_running: None,
            part_open_running: false,
            host_move_running: None,
            test_filter_steps: None,
            part_sync_keeps_same_link: None,
            dotnet: Default::default(),
            application_areas: String::new(),
            tx: TxState {
                committed_row_version: restored_row_version,
                ..TxState::fresh()
            },
            ui_state: UiState::default(),
            pages: PageClients::default(),
            events: EventState {
                event_stats,
                ..EventState::default()
            },
            coverage: CoverageState::default(),
            report: ReportState::default(),
        };
        // No permission is lowered yet: what a session run before this one on the thread left in the thread-local that new
        // instances read must not make this run's first instances (the `Permissions Mock` of its first test) born restricted.
        al_builtins::value::set_born_restricted(false);
        session.set_language(session.host.identity.global_language());
        session.seed_platform_rows(&ident);
        session
    }

    /// What the AL test runner does before each test method: every application area on, and the transaction type of the
    /// method's start (`start_test_transaction`: UpdateNoLocks for the first one of a codeunit, the type the one before
    /// left for a later one). What an earlier test wrote to a demo table does not count for this one: the corpus
    /// tests that write setup rows put the demo values back afterwards (corpus:"LT QK Setup Rows"), which leaves the
    /// runtime with the install-code row (record/captions/QdCaptionClassAreas.al:798 QF_GLSetup_CorpusRow).
    pub fn start_test_method(&mut self) {
        // A full Get of an earlier test or of OnRun does not serve this test's partial Gets (partial.rs `FullGetRows`).
        self.full_get_rows.clear();
        // A test method starts with no permission set of its own assigned: the runner's mock step (131006 OnRun) and
        // its set step clear the assignment first; a test whose lowering was refused leaves none behind. The runner's
        // sets, which its set step assigned just before, stay (`runner_permission_sets`; the test runner calls this
        // again after its steps).
        let runner = self.runner_permission_sets;
        let shadow_roles = std::mem::take(&mut self.shadow_roles);
        self.clear_permission_sets();
        self.runner_permission_sets = runner;
        self.shadow_roles = shadow_roles;
        self.shadow_begin();
        self.application_areas.clear();
        self.isolated_set_in_test.clear();
        self.demo_written.clear();
        self.gl_setup_written = false;
        self.start_test_transaction();
        self.pages.test_methods_started += 1;
    }

    /// The test runner took a checkpoint of the committed data: what was removed before it stays removed.
    pub fn media_checkpoint(&mut self) {
        self.media_removed.1.clear();
    }

    /// Media a Modify or Delete removed come back into Tenant Media, with a value again.
    fn restore_media(&mut self, removed: Vec<RemovedMedia>) {
        let mut gone = self.media.removed.borrow_mut();
        let mut sets = self.media.sets.borrow_mut();
        let mut objects = self.media.objects.borrow_mut();
        // Last out, first back: each item returns to the place it left.
        for (id, obj, slot) in removed.into_iter().rev() {
            gone.remove(&id);
            if let Some(members) = slot.and_then(|(set, at)| sets.get_mut(&set).map(|m| (m, at))) {
                members.0.insert(members.1.min(members.0.len()), id);
            }
            objects.insert(id, obj);
        }
    }

    /// The test runner went back to its checkpoint: the media removed since come back, as the rows that held them do.
    pub fn restore_media_checkpoint(&mut self) {
        let removed = std::mem::take(&mut self.media_removed.1);
        self.restore_media(removed);
    }

    /// The open transaction has ended, at a Commit or a rollback: what it held goes (`OpenTx`), and so does the
    /// `Consistent(false)` mark. The transaction a write call started has ended too (corpus:"PA RecordRef Contracts":
    /// WriteTransaction_State starts it with a write that changes nothing; codeunits/TestWriteTxTestBoundary.al:Test10 to
    /// Test13d end it with the run or the page operation, and a rollback ends it too).
    fn end_open_transaction(&mut self) {
        self.tx.open = Default::default();
        self.tx.ended += 1;
        self.tx.commit_counter = self.store.change_counter();
        if self.tx.phase == crate::transactions::TxPhase::Write {
            self.tx.phase = crate::transactions::TxPhase::Fresh;
        }
    }

    /// Discards every change since the last commit. The AutoIncrement counters are not
    /// part of the data and stay (corpus:"Test AutoInc Explicit Key"/AutoInc_DeleteAll_DoesNotRewindCounter), except
    /// those a Truncate of this transaction changed.
    /// A rollback inside the run (asserterror, a guarded `Codeunit.Run`): refused while a Feature Key change of this
    /// transaction is pending, since whether BC undoes it is not settled (metadata/platform-tables/AwTests.al:557-576
    /// says it does not, on the Linux CI only).
    pub(crate) fn rollback_in_run(&mut self) -> Result<(), Signal> {
        if self.store.virtual_write_pending() {
            return Err(Signal::Unsupported(
                "a rollback of an uncommitted Feature Key change (whether it is undone is a Linux suspect, not settled)".into(),
            ));
        }
        self.rollback_transaction();
        Ok(())
    }

    pub fn rollback_transaction(&mut self) {
        self.note_row_locks_rollback();
        self.note_rollback_for_stale_rule();
        al_data::Store::rollback(&mut self.store);
        (self.tx.followed).rolled_back(self.tx.committed_row_version);
        self.rollbacks += 1;
        self.crm_rolled_back();
        self.sequence_tx_rollback();
        self.note_tx_end(false);
        self.sql.rolled_back();
        let runner_tx = self.tx.open.runner_tx;
        self.end_open_transaction();
        self.tx.open.runner_tx = runner_tx;
        self.tx.rolled_back = true;
        self.isolated_storage = self.isolated_committed.clone();
        self.demo_written.rollback();
        // What SaveValues pages stored is kept in the database: a rollback takes back what was stored since the last commit. An
        // asserterror under TestIsolation = Codeunit (one transaction for the codeunit) takes back what an earlier test stored
        // (pages/PnF02SaveValuesExt.al:207-234, SaveValues_Ext_CancelThenReopen after SaveValues_Ext_OkThenReopen),
        // while without one the next test reads it (session-system/session/SaveValuesAcrossCodeunits.al
        // Dialog_NextTestOfSameCodeunit_Reads, corpus:"W3 RpState Probe"
        // SaveValues_2_RunLaterTest_ReadsWhatTheFirstTestConfirmed).
        self.pages.saved_values = self.pages.saved_values_committed.clone();
        self.tasks.rollback();
        // The Tenant Media rows a Modify or Delete of this transaction removed come back with the rows.
        let removed = std::mem::take(&mut self.media_removed.0);
        self.restore_media(removed);
        // The code coverage tables keep their rows through a rollback (corpus:"PW Code Coverage Rows Probe":
        // Rollback_RowsReadBeforeAnAsserterror, Rollback_RowsFirstReadInsideFailingScope): what was
        // recorded is written into them again at the next read.
        self.coverage_rolled_back();
        for (slot, value) in std::mem::take(&mut self.truncate_undo) {
            self.autoinc.insert(slot, value);
        }
    }

    /// The signatures of the `--tdd` stubs that ran since the last call, sorted (ADR-051 decision 5).
    pub fn take_tdd_reached(&mut self) -> Vec<String> {
        std::mem::take(&mut self.tdd_reached).into_iter().collect()
    }

    /// The session's database, for runners that manage transactions around tests.
    pub fn store_mut(&mut self) -> &mut al_data::memory::MemStore {
        &mut self.store
    }

    /// What `ModuleInfo` reports for app `index` of the program, from its manifest.
    fn module_of_app(&self, index: usize) -> Option<al_builtins::value::ModuleInfoState> {
        let app = self.engine.program.apps.get(index)?;
        let version = {
            let parts: Vec<Option<i32>> = app.version.split('.').map(|p| p.parse().ok()).collect();
            match parts.as_slice() {
                [Some(a), Some(b), Some(c), Some(d)] => Some([*a, *b, *c, *d]),
                _ => None,
            }
        };
        let (dependencies, dependencies_assume) =
            crate::module_dependencies::module_dependencies(&self.engine.program.apps, &self.engine.events.apps, index);
        Some(al_builtins::value::ModuleInfoState {
            id: ops::parse_guid(&app.id)?,
            name: app.name.clone(),
            publisher: app.publisher.clone(),
            version,
            dependencies,
            synthesized: false,
            dependencies_assume,
        })
    }

    /// How many private tables of temporary records the session holds (a table is freed once no record
    /// variable uses it any more).
    pub fn temporary_tables_held(&mut self) -> usize {
        for dead in self.temp_release.borrow_mut().drain(..) {
            self.relation_field_no_stored.free(&mut self.temps, dead);
        }
        self.temps.len()
    }

    /// The identity of a new private table for a temporary record.
    /// An empty vector with room for `n` values of a call, from the spares when there is one.
    #[inline]
    pub(crate) fn spare_vec(&mut self, n: usize) -> Vec<Value> {
        let mut v = self.spare_vecs.pop().unwrap_or_default();
        v.reserve(n);
        v
    }

    /// Gives `v` back to the spares, emptied (its values are dropped in order, as a drop of the vector does).
    #[inline]
    pub(crate) fn return_vec(&mut self, mut v: Vec<Value>) {
        v.clear();
        if v.capacity() != 0 && self.spare_vecs.len() < SPARE_VECS && v.capacity() <= SPARE_CAPACITY {
            self.spare_vecs.push(v);
        }
    }

    pub(crate) fn new_temp_id(&mut self) -> al_builtins::value::TempId {
        self.next_temp += 1;
        al_builtins::value::TempId::new(self.next_temp, self.temp_release.clone())
    }

    /// [`Session::new_temp_id`] for the table of a temporary record's copy handed by value (`TempId::is_by_value_copy`).
    pub(crate) fn new_by_value_temp_id(&mut self, source: &Rc<RefCell<RecordState>>) -> al_builtins::value::TempId {
        self.next_temp += 1;
        al_builtins::value::TempId::new_by_value_copy(self.next_temp, self.temp_release.clone(), source)
    }

    /// The runner marks the time install codeunits run: `DataTransfer` is usable in it. Changes
    /// install code makes to rows the restored company holds are allowed and written down
    /// (ADR-020 amendment).
    pub fn set_install_scope(&mut self, on: bool) {
        if on != self.install_scope {
            self.move_install_clock(on);
        }
        self.install_scope = on;
        self.store.record_restored_changes(on);
    }

    /// The session runs on a server of kind `environment` from now on (`Environment Information` and the tenant helper
    /// answer for it). The install baseline runs a company data codeunit on the server kind its recipe names
    /// (`al-testrun/src/company_data.rs`); the tests keep the run's own `--environment`.
    pub fn set_environment(&mut self, environment: al_host::Environment) {
        let host = std::mem::take(&mut self.host);
        self.host = host.in_environment(environment);
    }

    /// The server kind the session runs on.
    pub fn environment(&self) -> al_host::Environment {
        self.host.identity.environment()
    }

    /// The apps (indexes in `Program::apps`) that are not installed yet: their event subscribers do not run. `None`:
    /// every app is installed. Microsoft's Legacy lane installs only its base apps before the DemoTool runs, the rest
    /// after it (BCApps build/scripts/ImportTestDataInBcContainer.ps1:907-923), so the install baseline holds the others
    /// back while the company is built.
    pub fn set_apps_not_installed(&mut self, apps: Option<std::collections::BTreeSet<u32>>) {
        self.events.event_stats.install_view.borrow_mut().not_installed = apps.clone().unwrap_or_default();
        self.events.not_installed_apps = apps;
    }

    /// The apps not installed yet ([`Session::set_apps_not_installed`]).
    pub fn apps_not_installed(&self) -> Option<&std::collections::BTreeSet<u32>> {
        self.events.not_installed_apps.as_ref()
    }

    /// The app whose install session runs ([`Session::set_installing_app`]).
    pub fn installing_app(&self) -> Option<u32> {
        self.events.event_stats.install_view.borrow().installing
    }

    /// The app (index in `Program::apps`) whose install code runs: its own row of "NAV App Installed App" does not exist yet.
    pub fn set_installing_app(&mut self, app: Option<u32>) {
        self.events.event_stats.install_view.borrow_mut().installing = app;
    }

    /// The company data codeunit runs (al-testrun baseline.rs): the rules that hold only while the company is built apply
    /// (owner decision 2026-10-22: `Report.SaveAsPdf` to a file runs the report and writes no file, reports.rs).
    pub fn set_company_build(&mut self, on: bool) {
        self.company_build = on;
    }

    /// The code runs in a session without a client, as a step of the Contoso company build does (al-testrun baseline.rs,
    /// `CompanyData::no_client`; owner decision 2026-10-23): `GuiAllowed` answers false and marks
    /// `contoso-build-no-client`. Nothing else changes: Message is captured and Confirm refused as in any company build.
    pub fn set_no_client(&mut self, on: bool) {
        self.no_client = on;
    }

    /// `--no-client` (al-runner issue 7564): the test session is a session without a client, a web-service session as the
    /// reporter of al-runner issues 8154, 8158 and 8028 measured it: what each call does there is in `clientless.rs`.
    pub fn set_clientless_session(&mut self, on: bool) {
        self.ui_state.clientless = on;
        self.sync_no_client_test_session();
    }

    /// An install routine of an app runs (or no longer runs): BC runs it in a session without a client. `GuiAllowed()` is
    /// false, `CurrentClientType()` is SOAP, a `Message` does not stop it, and StrMenu, Confirm and `Page.Run` raise
    /// CallbackNotAllowed (errors/RlInstallUi.al:210-241, metadata/CmInstallLeads.al:54-61).
    /// Not set while the company is built: Company-Initialize and the company data codeunit keep their own rules.
    pub fn set_install_without_client(&mut self, on: bool) {
        self.install_without_client = on;
        self.sync_no_client_test_session();
    }

    /// The session state a test method can change for the next test besides the database and the globals: the language
    /// (`GlobalLanguage`) and WorkDate (`restore_carried` puts it back).
    pub fn carried_state(&self) -> CarriedState {
        CarriedState {
            language: self.global_language(),
            work_date: self.work_date,
        }
    }

    /// Puts back what [`Session::carried_state`] took (al-testrun `stopped_state.rs` decides when).
    pub fn restore_carried(&mut self, state: CarriedState) {
        self.set_language(state.language);
        self.work_date = state.work_date;
    }

    /// Sets the session's WorkDate to the day number `day`, as `WorkDate(d)` does.
    pub fn set_work_date(&mut self, day: i32) {
        self.work_date = Some(day);
    }

    /// The session's WorkDate as a day number: the date set, or today.
    pub fn work_date(&self) -> i32 {
        self.work_date_day().expect("always a date")
    }

    /// The milliseconds the session's clock moved on besides the real clock (`Sleep`, and each reading by AL code):
    /// a run of code that leaves it unchanged read no clock.
    pub fn clock_offset_ms(&self) -> i64 {
        self.waited_ms
    }

    /// Whether the session notes the code it runs: AL code coverage, `--coverage` counts or the impact trace.
    pub fn notes_code_run(&self) -> bool {
        self.coverage.code_coverage || self.coverage.coverage_counts.is_some() || self.coverage.impact_on
    }

    /// Whether the session holds the single instance of codeunit `object` (one of its routines or variables used it).
    pub fn has_single_instance(&self, object: usize) -> bool {
        self.singletons.contains_key(&object)
    }

    /// The company the session's record operations work in.
    pub fn access_company(&self) -> &str {
        &self.cx.company
    }

    /// The change stamp of table object `object` in the session's company ([`al_data::memory::MemStore::table_stamp`]:
    /// equal stamps mean the same rows; 0, the rows the backing offers). `None` for a table without a schema or whose
    /// rows are computed.
    pub fn table_stamp(&self, object: u32) -> Option<u64> {
        let t = self.engine.tables.get(object as usize)?.as_ref()?;
        if self.store.is_virtual(t) {
            return None;
        }
        Some(self.store.table_stamp(&self.cx, t))
    }

    /// Whether the session has a client that is not a background session: BC's login code runs only then
    /// (Base Application `LogInManagement.CompanyOpen`, guarded by GuiAllowed and a client type other than Background).
    pub fn has_interactive_client(&self) -> bool {
        !self.install_without_client
            && !self.no_client
            && !self.ui_state.clientless
            && self.host.identity.gui_allowed()
            && self.host.identity.current_client_type() != al_host::ClientType::Background
    }

    /// Whether an install routine runs (`set_install_scope`).
    pub fn in_install_scope(&self) -> bool {
        self.install_scope
    }

    /// Install code has ended: every row whose SystemRowVersion is at or below the current one was written by it, or
    /// before it (ADR-046 amendment 1, A2 item d).
    /// How many row versions the session has handed out so far.
    pub fn row_versions_handed_out(&self) -> i64 {
        self.next_row_version
    }

    pub fn mark_install_end(&mut self) {
        self.install_row_version = self.next_row_version;
        self.reset_query_cache();
    }

    /// The `SessionId()` this session answers: an install session's own id, else the host's.
    pub fn session_id(&self) -> i32 {
        self.session_id_override
            .unwrap_or_else(|| self.host.identity.session_id())
    }

    /// The session runs as an install session with id `id`, or again as the host's session (`None`). BC installs each
    /// app in a session of its own, which is not the test session (corpus:"LT BF Install Tests"/InstallLog_RowsOfThisApp_InIdOrder,
    /// corpus:"LT BF Install Tests"/FixtureLog_RowsOfTheDependencyApp_InIdOrder; ADR-046 amendment 1, A4 item 1).
    pub fn set_install_session_id(&mut self, id: Option<i32>) {
        self.session_id_override = id;
    }

    /// Drops the session's SingleInstance codeunit instances: the next use starts from the initial state. BC's install
    /// session does this at the start of each company and of the per-database part
    /// (corpus:"LT BF Install Tests"/InstallLog_RowsOfThisApp_InIdOrder; ADR-046 amendment 1, A4 item 2).
    pub fn reset_single_instances(&mut self) {
        self.singletons.clear();
    }

    /// Runs one subscriber of a platform event that has no parameters (the install events of `Extension Triggers`) on
    /// the instance the event would give it: the session's one instance of a SingleInstance codeunit, else a fresh one.
    pub fn call_parameterless_subscriber(&mut self, object: usize, routine: usize) -> Result<(), Signal> {
        let r = &self.engine.program.objects[object].routines[routine];
        if r.params != 0 {
            return Err(Signal::unsupported(format!(
                "subscriber {}.{} declares parameters, and the event it subscribes to has none",
                self.engine.program.objects[object].name, r.name
            )));
        }
        let fresh = al_builtins::instance_cycles::shared(Instance {
            object: object as u32,
            ..Default::default()
        });
        let inst = self.shared_instance(fresh);
        self.call(object, routine, inst, Vec::new()).map(|_| ())
    }

    /// The changes made to restored rows since install scope was last entered.
    pub fn restored_changes(&self) -> Vec<al_data::memory::RestoredChange> {
        self.store.restored_changes()
    }

    /// How many numbers `Random` has drawn in this session.
    pub fn random_draws(&self) -> u64 {
        self.random_draws
    }

    /// How many numbers `Random` has drawn, in this session, before the test drawing them reseeded the sequence: those
    /// numbers depend on what the tests before it drew. A draw after `Randomize` in the same test does not (the
    /// sequence restarts from the seed), so it is not counted.
    pub fn inherited_random_draws(&self) -> u64 {
        self.inherited_draws
    }

    /// Of [`Session::inherited_random_draws`], the numbers drawn from a sequence that the run seed did not restart at the
    /// start of the test either (ADR-061): they go on with what the tests before drew, after a `Randomize(n)` of theirs
    /// (corpus:"Probe Random Seeded"/RJ_Randomize_Seed7_InOneTest, corpus:"Probe Random Seeded"/RJ_Randomize_Seed7_RandomInTheNextTest).
    pub fn carried_random_draws(&self) -> u64 {
        self.carried_draws
    }

    /// A test method of codeunit `codeunit` begins, before the test runner's reset (ADR-061): with `random`, the
    /// session's `Random` starts from `al_host::seed::derive(run seed, codeunit, method)` (unless AL code of this session
    /// called `Randomize(n)`: that sequence goes on, corpus:"Probe Random Seeded"/RJ_Randomize_Seed7_InOneTest, corpus:"Probe Random Seeded"/RJ_Randomize_Seed7_RandomInTheNextTest) and `Randomize()`
    /// reseeds from it; with `guids`, the method's Guids and SystemIds come from its own key and counter. So a test's
    /// values depend on the run seed and its own name, not on the tests before it.
    pub fn seed_test_method(&mut self, codeunit: u32, method: &str, random: bool, guids: bool) {
        let run_seed = self.host.run_seed;
        if random {
            let seed = al_host::seed::derive(run_seed, codeunit, method);
            self.unseeded_base = seed;
            self.unseeded_randomizes = 0;
            if !self.randomized_with_seed {
                // The draws still count as inherited (`Session::inherited_random_draws`): an earlier test that did not
                // finish could have called `Randomize(n)`, and then this test would have gone on with that sequence.
                // They are not carried (`Session::carried_random_draws`).
                self.rng = al_host::random::NetRandom::new(seed);
                self.run_seeded_in_test = true;
            }
        }
        if guids {
            self.guid_key = al_host::seed::guid_key(run_seed, codeunit, method);
            self.next_guid = 0;
        }
        self.clock_key = al_host::seed::clock_key(run_seed, codeunit, method);
        self.clock_draws = 0;
    }

    /// A test method begins, before the test runner's reset: until something reseeds the `Random` sequence (the reset's
    /// `LibraryRandom.SetSeed(1)` included), what `Random` draws depends on the tests before (see
    /// [`Session::inherited_random_draws`]).
    pub fn start_random_scope(&mut self) {
        self.reseeded_in_test = false;
        self.run_seeded_in_test = false;
    }

    /// The instance a codeunit runs on when the session starts it: the session's single instance for a SingleInstance
    /// codeunit (the one its variables and event subscribers use), else a fresh one. A test codeunit with SingleInstance =
    /// true runs its test methods on it (corpus:"LT QI SI Manual Test"/QI_SI_1_OwnTypeVariableAndManualSubscriber, corpus:"LT QI SI Manual Test"/QI_SI_2_SecondTestSeesTheFirst).
    pub fn codeunit_instance(&mut self, object: usize) -> Rc<RefCell<Instance>> {
        let fresh = self.instance(object);
        self.shared_instance(fresh)
    }

    pub fn instance(&mut self, object: usize) -> Rc<RefCell<Instance>> {
        let engine = self.engine.clone();
        let globals = self.slot_defaults(&engine.program.objects[object].globals);
        if engine.program.objects[object].kind == ir::ObjKind::Codeunit {
            globals
                .iter()
                .for_each(|v| blob_transfer::new_variable(v, self.commits, &mut self.blob_sources));
        }
        al_builtins::instance_cycles::shared(Instance {
            object: object as u32,
            globals,
            initialized: true,
            rerun: false,
            base: None,
            exts: Vec::new(),
            xp_text: Vec::new(),
            born: Default::default(),
            single: false,
            unmeasured: None,
            live: Default::default(),
        })
    }

    /// A fresh instance of page or report extension `object` that is linked to `base`, the
    /// instance of the page or report it extends (ADR-023).
    pub(crate) fn extension_instance(&mut self, object: usize, base: &Rc<RefCell<Instance>>) -> Rc<RefCell<Instance>> {
        let ext = self.instance(object);
        ext.borrow_mut().base = Some(Rc::downgrade(base));
        ext
    }

    /// A fresh instance of a table or table extension for one record variable (ADR-021). Its `Rec`
    /// and `xRec` slots hold `Null` until a call fills them (`Session::enter_record`), so no
    /// record state is built for them.
    pub(crate) fn table_instance(&mut self, object: usize) -> Rc<RefCell<Instance>> {
        let (rs, xs) = {
            let o = &self.engine.program.objects[object];
            (o.rec_slot, o.xrec_slot)
        };
        let engine = self.engine.clone();
        let globals = engine.program.objects[object]
            .globals
            .iter()
            .enumerate()
            .map(|(i, s)| {
                if Some(i) == rs || Some(i) == xs {
                    Value::Null
                } else {
                    self.slot_default(s)
                }
            })
            .collect();
        al_builtins::instance_cycles::shared(Instance {
            object: object as u32,
            globals,
            initialized: true,
            rerun: false,
            base: None,
            exts: Vec::new(),
            xp_text: Vec::new(),
            born: Default::default(),
            single: false,
            unmeasured: None,
            live: Default::default(),
        })
    }

    /// A record type whose default value has no state of its own (no temporary table): a record of a stored table.
    fn record_without_state(&self, t: &RtType) -> bool {
        let RtType::Record(table, false) = t else { return false };
        !self.engine.object_facts[*table as usize].temporary()
    }

    pub(crate) fn ensure_initialized(&mut self, inst: &Rc<RefCell<Instance>>) {
        if inst.borrow().initialized {
            return;
        }
        let object = inst.borrow().object as usize;
        let fresh = self.instance(object);
        let globals = std::mem::take(&mut fresh.borrow_mut().globals);
        let mut i = inst.borrow_mut();
        i.globals = globals;
        i.initialized = true;
    }

    /// Calls routine `routine` of `object` on `instance`. Returns the return
    /// value and the final values of all parameters (for `var` write-back).
    pub fn call(
        &mut self,
        object: usize,
        routine: usize,
        instance: Rc<RefCell<Instance>>,
        args: Vec<Value>,
    ) -> Result<(Value, Vec<Value>), Signal> {
        let facts = self.engine.routine_facts(object, routine);
        // ADR-068 item 3: a call from outside starts with no read recorded and refuses on one left at its end (an `exit` of an
        // expression that read a text with half of a surrogate pair runs no further statement).
        let outer = self.depth == 0;
        if outer {
            al_builtins::text::take_unaudited_read();
        }
        let r = self.call_with_facts(object, routine, instance, args, facts);
        if outer && r.is_ok() {
            al_builtins::text::check_unaudited()?;
        }
        r
    }

    /// [`Session::call`] with the routine's facts already looked up by the caller (one lookup per call, not one per step).
    pub(crate) fn call_with_facts(
        &mut self,
        object: usize,
        routine: usize,
        instance: Rc<RefCell<Instance>>,
        args: Vec<Value>,
        facts: RoutineFacts,
    ) -> Result<(Value, Vec<Value>), Signal> {
        // ADR-062: a call is an Execute access; an unrestricted session pays one branch.
        if self.permissions.is_some() {
            self.permission_gate_call(object, routine, &instance)?;
        }
        if let Some(Some(reason)) = self.engine.blocked.get(object).and_then(|o| o.get(routine)) {
            return Err(Signal::unsupported(reason.clone()));
        }
        // A report procedure that names the request page's `Rec`, called while OnInitReport runs: in OnInitReport itself a read
        // of Rec raises ReportRequestPageNotInitialized (corpus:"LT Y Request Page Tests"/RS_RequestPageRec_ReadInOnInitReport_Raises); through a procedure
        // it is not pinned.
        if self.report.report_init_depth.is_some()
            && self.engine.program.objects[object]
                .report
                .as_ref()
                .is_some_and(|r| r.request_rec_routines.contains(&routine))
        {
            return Err(Signal::Unsupported(
                "a report procedure that uses the request page's Rec, called while OnInitReport runs (not pinned)"
                    .into(),
            ));
        }
        if self.depth >= MAX_CALL_DEPTH {
            // With an event subscriber on the stack BC names event recursion: code `RecursiveEventCall:StackOverflow`, and a text that
            // names the innermost subscriber, the event and its publisher (codeunits/call-depth/CallDepthDirectAndEvent.al:
            // 101-137) for an integration event of a codeunit and OnAfterModifyEvent of a table; another event's text is not pinned.
            if let Some(top) = self.events.subscriber_stack.last() {
                let objects = &self.engine.program.objects;
                let text = top.map(|(publisher, so, sr)| -> Result<String, Signal> {
                    let p = &objects[publisher];
                    let (event, kind) = if p.kind == al_ir::ObjKind::Table {
                        ("OnAfterModifyEvent", "Table")
                    } else {
                        ("None", "CodeUnit")
                    };
                    Ok(format!(
                        "Excessive recursion has been detected in event subscriber function {} for event {event} that is raised in {kind} {}.",
                        objects[so].routines[sr].name,
                        crate::object_ids::declared_id(p.id)?
                    ))
                });
                let text = text.transpose()?;
                return Err(Signal::Error(Box::new(match text {
                    Some(message) => al_builtins::native::AlError {
                        message,
                        code: "RecursiveEventCall:StackOverflow".into(),
                        ..Default::default()
                    },
                    None => al_builtins::native::unpinned_text_error(
                        "RecursiveEventCall:StackOverflow",
                        "event-recursion-text-of-another-event",
                    ),
                })));
            }
            return Err(Signal::Error(Box::new(al_builtins::native::AlError {
                message: "There is insufficient memory to execute this function. This can be caused by recursive function calls. Contact your system administrator.".into(),
                code: "StackOverflow".into(),
                call_stack: String::new(), ..Default::default() })));
        }
        self.depth += 1;
        self.calls_made += 1;
        // The builtin being run (a record write that runs triggers and events) keeps its own
        // `ret_used`: the callee's builtins must not change it.
        let ret_used = self.ret_used;
        let r = if facts.publisher {
            // [CommitBehavior] on the event declaration governs the subscribers the raise runs: Ignore drops their Commit, Error
            // raises the commit error (corpus:"LT CU Commit Tests" SP_CommitBehaviorIgnore_OnIntegrationEvent_*,
            // SP_CommitBehaviorError_OnIntegrationEvent_*, SP_CommitBehavior{Ignore,Error}_OnBusinessEvent_*). Any other
            // attribute text on a publisher is refused.
            if facts.odd_attributes {
                self.depth -= 1;
                return Err(Signal::Unsupported(
                    "an event publisher with a CommitBehavior or ErrorBehavior attribute other than one CommitBehavior Ignore or Error"
                        .into(),
                ));
            }
            let saved = self.tx.commit_behavior;
            if let Some(b) = facts.commit_behavior {
                self.tx.commit_behavior = self.tx.commit_behavior.nested(b);
            }
            let r = self.publish(object, routine, instance, args);
            self.tx.commit_behavior = saved;
            r
        } else {
            self.call_inner(object, routine, instance, args, facts)
        };
        self.ret_used = ret_used;
        self.depth -= 1;
        // ADR-040: a look at the output of a report that was never produced, made where the builtin could not refuse it
        // (a parser or a hash reading a stream, `Format` of a Blob), ends the run when the outermost call returns:
        // the result, or the error the empty bytes caused, is replaced by the refusal. One branch per outermost call.
        if self.depth == 0 {
            if let Some(refusal) = al_builtins::stream::take_pending_observation() {
                if !matches!(r, Err(Signal::Unsupported(_))) {
                    self.fault_site_lost = true;
                    return Err(refusal);
                }
            }
        }
        r
    }

    /// The `[CommitBehavior]` a call of `r` nests and whether it collects errors: from `facts`, or, for a routine with an
    /// attribute the runtime does not understand, from the scan that reports it.
    fn enter_attributes(&mut self, r: &ir::Routine, facts: &RoutineFacts) -> Result<bool, Signal> {
        if !facts.odd_attributes {
            if let Some(b) = facts.commit_behavior {
                self.tx.commit_behavior = self.tx.commit_behavior.nested(b);
            }
            return Ok(facts.collects);
        }
        for a in r
            .attributes
            .iter()
            .filter(|a| a.name.eq_ignore_ascii_case("CommitBehavior"))
        {
            match transactions::CommitBehavior::from_attribute(&a.text) {
                Some(b) => self.tx.commit_behavior = self.tx.commit_behavior.nested(b),
                None => {
                    return Err(Signal::unsupported(format!(
                        "{} (only Ignore and Error are pinned)",
                        a.text
                    )));
                }
            }
        }
        errorcollect::declares_collect(&r.attributes)
    }

    fn call_inner(
        &mut self,
        object: usize,
        routine: usize,
        instance: Rc<RefCell<Instance>>,
        args: Vec<Value>,
        facts: RoutineFacts,
    ) -> Result<(Value, Vec<Value>), Signal> {
        let aliases = std::mem::take(&mut self.events.next_aliases);
        let subscriber = std::mem::take(&mut self.events.next_is_subscriber);
        let by_value = records::ByValueCall::new(
            (object, routine),
            &instance,
            subscriber,
            std::mem::take(&mut self.next_interface_call),
            std::mem::take(&mut self.events.next_event_args),
            std::mem::take(&mut self.next_call),
        );
        let measured_event = std::mem::take(&mut self.events.next_blob_event);
        self.note_routine(object, routine);
        if self.coverage.cells.is_some() {
            self.tap_cells(object, routine, &instance);
        }
        self.first_use(&instance, routine)?;
        self.note_caller_writes(&instance, object, routine)?;
        let engine = self.engine.clone();
        let r = &engine.program.objects[object].routines[routine];
        // The bytecode, if the mode asks for it. Whether a capture watches the routine is only known once its frame is
        // entered (`cap_enter_frame`); a capture watches the captured form of the bytecode.
        let carried_kept = std::mem::take(&mut self.events.next_carried_kept);
        let chunk = engine.exec.frame_chunk(&engine.program, object, routine, &carried_kept);
        let mut locals = self.spare_vec(r.locals.len() + chunk.map_or(0, |c| usize::from(c.temps)));
        let passed = args.len().min(r.params);
        for (i, s) in r.locals.iter().enumerate() {
            // The default of a parameter that is passed in is never seen: the argument replaces it. One with state of
            // its own (a record takes the number of a temporary table) is still made, as the values are made in order.
            if i < passed
                && (slot_default::plain_default(&s.ty)
                    || matches!(&s.ty, RtType::Array(_, el) if slot_default::plain_default(el)))
            {
                locals.push(Value::Null);
            } else if i < passed && self.record_without_state(&s.ty) {
                // A record of a stored table takes no temporary table: its fresh buffer would only be dropped (issue 6133).
                locals.push(Value::Null);
            } else {
                let v = self.slot_default(s);
                if blob_transfer::measured_local(engine.program.objects[object].kind, r, i) {
                    blob_transfer::new_variable(&v, self.commits, &mut self.blob_sources);
                }
                locals.push(v);
            }
        }
        let mut args = args;
        // The call whose by-value arguments `blob_transfer::Argument` measures.
        let measured_call =
            blob_transfer::Argument::measured_call(engine.program.objects[object].kind, r, measured_event);
        let mut entry = Ok(());
        for (i, a) in args.drain(..).enumerate().take(r.params) {
            // No arm below is for these pairs, and the last one hands them back unchanged.
            if passed_unchanged(&a, &r.locals[i].ty) {
                locals[i] = a;
                continue;
            }
            let by_var = r.by_var.get(i).copied().unwrap_or(false);
            entry = entry.and_then(|()| self.argument_connection_check(&a, &r.locals[i].ty, by_var));
            let argument =
                blob_transfer::Argument::of(&a, measured_call.filter(|_| !by_var), &r.locals[i].ty, self.commits);
            let bound = match (a, by_var) {
                // A temporary record handed to a Variant parameter keeps its table: the callee counts the
                // caller's rows through the Variant, though a by-value copy is an empty buffer
                // (corpus:"PW Record Misc Probe"/TempRecord_PassedToVariantParameter_ByValue, corpus:"Test Temp Table Contracts"/InsertIntoTempByValue).
                // Assigning the record to a Variant variable is a by-value copy
                // (:TempRecord_AssignedToVariantVariable).
                (Value::Record(rc), false) if matches!(r.locals[i].ty, RtType::Variant) && rc.borrow().temporary => {
                    let st = rc.borrow().copy_as_unmeasured_variable();
                    Value::Record(Rc::new(RefCell::new(st)))
                }
                // A temporary record handed by value to a parameter that is NOT declared temporary gives the callee a record of the
                // stored table, not a temporary one: IsTemporary is No, Count sees the stored rows, Insert, Modify and DeleteAll reach the
                // stored table and the caller's temporary rows do not change
                // (corpus:"LT TRV Tests"/TempRecord_ByValue_ToPersistentParameter, corpus:"LT TRV Tests"/TempRecord_ByValue_ModifyAndDeleteAll).
                // Its view: `records/by_value_view.rs`. A parameter declared `temporary` gets an independent empty buffer
                // (corpus:"Test Temp Table Contracts"/InsertIntoTempByValue). Base Application's To-do.InsertTask relies on it.
                (Value::Record(rc), false)
                    if rc.borrow().temporary
                        && matches!(r.locals[i].ty, RtType::Record(t, false) if !self.engine.object_facts[t as usize].temporary()) =>
                {
                    self.temporary_into_stored_param(&rc, &by_value, i)
                }
                // A record of the stored table handed by value to a parameter declared `temporary` gives the callee a temporary
                // record with the record's values over an empty table of its own (corpus:"LT CL Event Leads"/TableEvent_TemporaryRecord_SubscriberRecWithoutVar
                // `ins.temporary temp=Yes count=0 id=103`, an OnAfterInsertEvent subscriber; record/temporary/
                // QdStoredToTempParam.al:90-119 for a plain procedure: `callee.count = 0`, `callee.current = 2=two`), without the
                // caller's filters (`callee.filters` empty; the caller keeps `Id: 2..3`). It has the primary key, ascending, no marks
                // and MarkedOnly No, whatever the caller's key, sort order and marks (QdStoredToTempParam.al:149-240
                // QF_StoredRecord_KeyAndOrder_ToTemporaryParameter `callee.view = VERSION(1) SORTING(Field1)`, `callee.order = 1,2,3,`;
                // QF_StoredRecord_Marks_ToTemporaryParameter and _MarksNotMarkedOnly_: `callee.markedOnly = No`, `callee.marks =
                // 1=No,2=No,3=No,`; corpus bump 37).
                // A temporary record handed by value to a parameter declared `temporary`, or to one of a TableType = Temporary
                // table, is the same: an empty table of its own, the current values, no filters in any filter group, the primary
                // key ascending, no marks (corpus:"LT QD Stored To Temp Param"/RN_TempRecord_ToTemporaryParameter, corpus:"LT QD Stored To Temp Param"/RN_TempRecord_FilterGroups_ToTemporaryParameter
                // _FilterGroups_, corpus:"LT QD Stored To Temp Param"/RN_TempRecord_FilterGroups_ToTemporaryParameter, corpus:"LT QD Stored To Temp Param"/RN_TempRecord_KeyAndOrder_ToTemporaryParameter _KeyAndOrder_, corpus:"LT QD Stored To Temp Param"/RN_TempRecord_KeyAndOrder_ToTemporaryParameter, corpus:"LT QD Stored To Temp Param"/RN_TempRecord_Marks_ToTemporaryParameter _Marks_; corpus:"LT QD Stored To Temp Param"/RN_TableTypeTemporary_ByValueParameter for
                // the parameter with and without `temporary`; al-runner issue 5768).
                (Value::Record(rc), false)
                    if matches!(r.locals[i].ty, RtType::Record(_, true))
                        || (rc.borrow().temporary
                            && matches!(r.locals[i].ty, RtType::Record(t, false) if self.engine.object_facts[t as usize].temporary())) =>
                {
                    self.temporary_param_copy(&rc)
                }
                // Rec of a page an action opened through RunPageLink handed to a Variant parameter keeps the link filter: a
                // RecordRef.GetTable of the Variant carries it (corpus:page:"TP R7138 Order List"/FromVariant `rr[Project Code: P2]
                // n=2`); see `records::RUN_PAGE_LINK_VARIANT`.
                (Value::Record(rc), false)
                    if matches!(r.locals[i].ty, RtType::Variant) && rc.borrow().run_page_link.is_some() =>
                {
                    let mut st = rc.borrow().copy_as_unmeasured_variable();
                    st.run_page_link = None;
                    st.unpinned_buffer = Some(crate::records::RUN_PAGE_LINK_VARIANT);
                    Value::Record(Rc::new(RefCell::new(st)))
                }
                (Value::Record(rc), false) => self.record_param_copy(&rc, &r.locals[i].ty, &by_value, i),
                // A RecordRef handed by value to a RecordRef or Variant parameter, or bound to a `var` Variant parameter
                // (`VariantRefs::param_value`).
                (Value::Library(al_builtins::library_kind::LibraryKind::RecordRef, h), by_var)
                    if crate::recordref_variant::takes_param(&r.locals[i].ty, by_var) =>
                {
                    self.variant_refs.param_value(h, &r.locals[i].ty, by_var, subscriber)
                }
                // A Variant holding a RecordRef handed by value to a Record parameter: see `record_ref_into_record_param`.
                (Value::Library(name, h), false)
                    if name.eq_ignore_ascii_case("RecordRef") && matches!(r.locals[i].ty, RtType::Record(..)) =>
                {
                    let RtType::Record(table, _) = &r.locals[i].ty else {
                        unreachable!()
                    };
                    self.record_ref_into_record_param(&h, *table)?
                }
                // An array passed by value is a copy (`array_by_value`).
                (Value::Array(a), false) => self.array_by_value(&a, &r.locals[i].ty),
                // A Notification passed by value is the caller's own notification: the callee's SetData and Message reach the caller
                // (corpus:"LT NBV Tests"/ByValue_CalleeSetsDataAndMessage, ByValue_CalleeSetsData_CallerHadData,
                // ByValue_CalleeReads; an event argument: Event_ByValueArgument_SubscriberChanges). An assignment copies
                // (:Assignment_Copies, corpus:"LT EnT Notification"/Copy_Semantics). Microsoft's page "Check Credit Limit"
                // relies on it (CheckCreditLimit.Page.al:543).
                (a @ Value::Library(al_builtins::library_kind::LibraryKind::Notification, _), _) => a,
                // An HttpContent passed by reference is the caller's own object; only a by-value one is a copy (see `ops::convert`).
                (a @ Value::Library(..), true) if matches!(&a, Value::Library(n, _) if n == "HttpContent") => a,
                // An HttpRequestMessage passed by reference is not handed on (`ops::convert`, `http::request_handed_on`).
                (a @ Value::Library(..), true) if matches!(&a, Value::Library(n, _) if n == "HttpRequestMessage") => a,
                // A BigText passed by reference too; a by-value one is a copy (`ops::convert`, al-runner issue 5940).
                (a @ Value::Library(al_builtins::library_kind::LibraryKind::BigText, _), true) => a,
                // A Variant holding an Integer handed to a `var` Text parameter is passed as it is: no conversion, the callee's
                // assignment replaces it and the Variant then holds that text (types/variant/
                // corpus:"LT VarNum Var Param"/VarTextParam_VariantArgument, `integer ok = Yes`, `variant after = filled`). Another
                // number is not pinned and keeps the conversion.
                (a @ Value::Integer(_), true) if matches!(r.locals[i].ty, RtType::Text(_)) => a,
                // A Variant holding a number, a Boolean, a Date, an Enum or an Option handed to a by-value Text or Code parameter
                // raises TypeConversion (corpus:"LT VarNum Text Param"/TextParam_ByValue_VariantNumbers,
                // CodeParam_ByValue_VariantNumbers, TextParam_ByValue_VariantTextAndBoolean; reports/request-page/
                // corpus:"LT P147 Date To Text"/P147_DateVariant_DefaultLanguage for a Date; QO_TimeVariant_EachConversion and
                // QO_DateTimeVariant_EachConversion for a Time and a DateTime).
                (
                    Value::Integer(_)
                    | Value::BigInteger(_)
                    | Value::Decimal(_)
                    | Value::Boolean(_)
                    | Value::Date(..)
                    | Value::Time(_)
                    | Value::DateTime(_)
                    | Value::Enum(..)
                    | Value::Option(..),
                    false,
                ) if matches!(r.locals[i].ty, RtType::Text(_) | RtType::Code(_)) => {
                    return Err(self.variant_to_text_error(matches!(r.locals[i].ty, RtType::Code(_))));
                }
                // An event argument the platform leaves unknown (RequestPageXml of SubstituteReport for an Html SaveAs, reports.rs)
                // is passed on by value as it is: a routine that never reads it runs, a read is refused where it happens.
                (a @ Value::Unknown(_), false) => a,
                // An OutStream handed by value is a copy (`dotnet::unstamp_out_stream`).
                (a @ Value::Library(al_builtins::library_kind::LibraryKind::OutStream, _), false) => {
                    crate::dotnet::unstamp_out_stream(&a);
                    ops::convert_plain(a, &r.locals[i].ty)?
                }
                // A `var` Option parameter with another member list than the value (`var_option`).
                (a, true) if carried_kept.get(i) == Some(&true) => a,
                (a, true) if let Some(v) = crate::var_option::var_binding(&a, &r.locals[i].ty, subscriber) => v?,
                (a, _) => ops::convert_plain(a, &r.locals[i].ty)?,
            };
            self.by_value_session_company(&bound, &r.locals[i].ty, by_var || subscriber)?;
            locals[i] = self.bind_blobs(argument, bound)?;
        }
        self.return_vec(args);
        let (option_hops, hand_on_origins, option_carried) = self.take_option_marks(&facts);
        let mut frame = Frame {
            object,
            routine,
            instance,
            declared_reports: Self::declared_reports(chunk, &locals),
            locals,
            aliases,
            var_lens: self.take_var_lens(facts.var_lens),
            direct_dotnet: self.dotnet.take_direct_params((object, routine)),
            option_hops,
            hand_on_origins,
            option_carried,
            var_codeunits: self.take_var_codeunits(facts.var_codeunits),
            decimal_fields: self.take_decimal_fields(facts.var_decimals),
        };
        let is_try = facts.is_try;
        // [CommitBehavior] governs the whole dynamic extent of the procedure and ends when it
        // returns (corpus:"Test Commit Behavior Attr"/CommitBehavior_Ignore_ScopeIsPoppedOnReturn).
        let saved_commit_behavior = self.tx.commit_behavior;
        let collecting = self.enter_attributes(r, &facts)?;
        if collecting {
            self.error_scopes.open();
        }
        self.tx.try_depth += usize::from(is_try);
        // A [TryFunction] takes a platform scope of its own on top of its frame (session/
        // corpus:"PA Misc Contracts"/CallDepth_1000 stops at 988 frames below test, TryDepth and TryDepthF, while
        // corpus:"Test Codeunit Recursion Depth"/RecursionDepth_JustInsideTheCeiling_Completes runs 991 frames under a test).
        self.depth += usize::from(is_try);
        let test_scope = if self.coverage.code_coverage {
            self.coverage_enter(object, routine)
        } else {
            None
        };
        self.frames.push(object);
        engine.events.apps.mark_called(object, routine, r);
        self.call_stack.push(CallFrame {
            event: false,
            subscriber,
            routine,
            pos: ir::NO_POS,
            instance: Rc::as_ptr(&frame.instance),
            serial: self.calls_made,
        });
        self.profile_enter(object, routine, false);
        if self.capture.is_some() {
            self.cap_enter_frame(object, routine, r, &frame.locals);
        }
        // A capture watches a tracked routine through its captured form (ADR-030).
        // A debugger runs every routine in its debug form (ADR-048).
        let chunk = match self.form {
            Form::Plain => chunk,
            Form::Captured => engine.exec.captured_chunk(&engine.program, object, routine),
            Form::Debug => engine.exec.debug_chunk(&engine.program, object, routine),
        };
        let mut outcome = if entry.is_err() {
            entry
        } else if let Some(chunk) = chunk {
            if exec::counting() {
                exec::STATS
                    .bytecode_calls
                    .fetch_add(1, std::sync::atomic::Ordering::Relaxed);
            }
            frame
                .locals
                .resize_with(r.locals.len() + usize::from(chunk.temps), || Value::Null);
            self.run_chunk(chunk, &mut frame)
        } else {
            Err(too_many_registers(&r.name))
        };
        outcome = self.exit_connection_check(r, outcome);
        if self.capture.is_some() {
            self.cap_leave_frame(&outcome);
        }
        // A refusal is noted with tracing off too: it ends the test, and `run.rs` reads where (al-runner issue 5961).
        if matches!(outcome, Err(Signal::Unsupported(_)))
            || self.fault_trace && outcome.as_ref().is_err_and(|e| e.raised().is_some())
        {
            self.note_fault();
        }
        // An error that leaves the routine takes the routine's frame into its call stack.
        if let (Err(Signal::Error(e) | Signal::Uncatchable(e)), Some(&top)) = (&mut outcome, self.call_stack.last()) {
            if e.call_stack.is_empty() {
                self.raised_before = self.error_raised_in.replace(object);
            }
            self.add_leaving_frame(e, object, top);
        }
        self.profile_leave();
        self.call_stack.pop();
        if let Some(scope) = test_scope {
            self.coverage_leave(scope);
        }
        self.frames.pop();
        if collecting {
            outcome = self.close_error_scope(outcome);
        }
        self.tx.try_depth -= usize::from(is_try);
        self.depth -= usize::from(is_try);
        self.tx.commit_behavior = saved_commit_behavior;
        self.end_trap_scope(&frame, r.params, &r.by_var);
        if let Some(why) = self.end_unpinned_page_scope(&frame, r.params, &r.by_var) {
            self.fault_site_lost = true;
            outcome = Err(Signal::unsupported(why));
        }
        outcome =
            al_builtins::placeholder_output::refuse_unanswered(self.close_test_pages_at_test_end(&frame, r, outcome));
        let ret = match outcome {
            Ok(()) => None,
            // A report flow call (Skip, Break, Quit) leaves every procedure between the report trigger and the call.
            Err(Signal::Exit(_)) if self.report.flow_unwind.is_some_and(|d| self.depth > d) => {
                return Err(Signal::Exit(None));
            }
            Err(Signal::Exit(v)) => v,
            Err(Signal::Break | Signal::Continue) => None,
            Err(e) => {
                // Variables set before the error stay set for the caller that catches it
                // (corpus:"Test TryFunction Contracts", corpus:"Test Scope Isolation Contracts").
                if matches!(e, Signal::Error(_)) {
                    self.error_finals = Some(frame.locals[..r.params].to_vec());
                }
                return Err(e);
            }
        };
        self.exited_with_value = ret.is_some();
        let value = match (&r.ret, ret, r.ret_local) {
            (Some(t), Some(v), _) => ops::convert_plain(v, t)?,
            (Some(_), None, Some(l)) => frame.locals[l].clone(),
            // A Record left by a bare `exit;` or by the end of the body is a fresh record of its table, with the InitValue
            // values (codeunits/procedures/P69ProcResultField.al:424-480 RN_BareExit_ReturnsRecord, RnNoExit; al-runner
            // issue 5757).
            (Some(t @ RtType::Record(..)), None, None) => self.default_value(t),
            (Some(t), None, None) => Value::default_for(t),
            (None, _, _) => Value::Null,
        };
        let value = Self::returned_record(&r.ret, value);
        // An OutStream a procedure returns is a copy (`dotnet::unstamp_out_stream`).
        crate::dotnet::unstamp_out_stream(&value);
        frame.locals.truncate(r.params);
        Ok((value, frame.locals))
    }

    /// The TypeConversion a Variant raises when it holds something that is no text and meets a Text or Code. The text follows
    /// the session language: English, and German for Text (corpus:"LT P147 Date To Text":
    /// P147_DateVariant_German, `Der Ausdruck ... kann nicht in einen ...NavText-Wert typkonvertiert werden.`); another language and the
    /// German text for Code are not pinned and are refused.
    pub(crate) fn variant_to_text_error(&self, code: bool) -> Signal {
        let kind = if code { "NavCode" } else { "NavText" };
        match (self.global_language(), code) {
            (1033, _) => crate::transactions::al_error_code(
                &format!(
                    "The expression Microsoft.Dynamics.Nav.Runtime.NavIndirectValue cannot be type-converted to a Microsoft.Dynamics.Nav.Runtime.{kind} value."
                ),
                "TypeConversion",
            ),
            (1031, false) => crate::transactions::al_error_code(
                "Der Ausdruck Microsoft.Dynamics.Nav.Runtime.NavIndirectValue kann nicht in einen Microsoft.Dynamics.Nav.Runtime.NavText-Wert typkonvertiert werden.",
                "TypeConversion",
            ),
            (lang, _) => Signal::unsupported(format!(
                "the TypeConversion text of a Variant into {kind} in language {lang} (not pinned)"
            )),
        }
    }

    /// The flag that stops this session's AL code (see `stop`). Setting it from another thread
    /// ends the running test at its next loop iteration or routine call; `clear_stop` rearms it.
    pub fn stop_flag(&self) -> Arc<std::sync::atomic::AtomicBool> {
        self.stop.clone()
    }

    /// Starts counting how often each statement runs (`al-runner test --coverage`).
    pub fn enable_coverage(&mut self) {
        self.coverage.coverage_counts = Some((Vec::new(), Vec::new()));
    }

    /// The statements that ran since the last call, as (position id, runs); counting starts again.
    pub fn take_coverage(&mut self) -> Vec<(u32, u32)> {
        let Some((counts, touched)) = &mut self.coverage.coverage_counts else {
            return Vec::new();
        };
        let mut out: Vec<(u32, u32)> = touched
            .drain(..)
            .map(|id| (id, std::mem::take(&mut counts[id as usize])))
            .collect();
        out.sort_unstable();
        out
    }

    /// Starts the count of the time `Sleep` asks for in one test (al-runner issue 5605): `Sleep` does not wait, but when
    /// the sum of what it asked for in the test goes past `limit`, the test is stopped as the CPU limit stops it. `None`:
    /// no limit; the count still runs, for [`Session::slept_in_test_ms`].
    pub fn start_sleep_budget(&mut self, limit: Option<std::time::Duration>) {
        self.sleep_budget = limit.map(|l| i64::try_from(l.as_millis()).unwrap_or(i64::MAX));
        self.slept_in_test = 0;
    }

    /// The time `Sleep` has asked for since [`Session::start_sleep_budget`], in milliseconds.
    pub fn slept_in_test_ms(&self) -> i64 {
        self.slept_in_test
    }

    /// Whether the `Sleep` calls of the test went past its limit (the test was stopped for it).
    pub fn sleep_budget_passed(&self) -> bool {
        self.sleep_budget.is_some_and(|l| self.slept_in_test > l)
    }

    /// Ends the count of [`Session::start_sleep_budget`]: `Sleep` outside a test counts toward no limit.
    pub fn end_sleep_budget(&mut self) {
        self.sleep_budget = None;
    }

    /// Rearms the stop flag for the next test.
    pub fn clear_stop(&self) {
        self.stop.store(false, std::sync::atomic::Ordering::Relaxed);
    }

    #[inline]
    fn check_stop(&self) -> Result<(), Signal> {
        if self.stop.load(std::sync::atomic::Ordering::Relaxed) {
            return Err(Signal::Unsupported(STOPPED.into()));
        }
        Ok(())
    }
}

/// Tables with an extra ad-hoc key, by (table object, key fields).
pub(crate) type AdhocTables = std::collections::HashMap<(u32, Vec<usize>), Arc<al_data::TableDef>>;

/// The shared storage of an array value.
type Cells = Rc<RefCell<Vec<Value>>>;

/// The executable form a routine runs in (`Session::form`).
#[derive(Clone, Copy, PartialEq, Eq, Debug)]
pub(crate) enum Form {
    Plain,
    /// Value capture and loop tracking (ADR-030).
    Captured,
    /// A debugger is attached (ADR-048): one `Op::DbgHit` per statement.
    Debug,
}

/// A routine on the call stack and the position of the statement it is running.
#[derive(Clone, Copy)]
pub(crate) struct CallFrame {
    /// An event publisher's frame (`dispatch::publish`): shown as `(Event)` at the line of the
    /// routine's `end`, whatever `pos` says.
    pub(crate) event: bool,
    /// An event runs the routine as its subscriber (not a plain call of the procedure).
    pub(crate) subscriber: bool,
    pub(crate) routine: usize,
    /// `Program::positions` id of the current statement; `NO_POS` before the first one.
    pub(crate) pos: u32,
    /// The instance the routine runs on, compared by address only (the frame keeps the instance alive while it runs);
    /// null for an event publisher's frame and a frame of an error's stack text.
    pub(crate) instance: *const RefCell<Instance>,
    /// The call's serial (`Session::calls_made` when it began): tells two calls of one routine at one depth apart; 0 for a
    /// frame of an error's stack text.
    pub(crate) serial: u64,
}

/// A global passed by `var` to a running procedure call (`Session::var_alias_watch`).
pub(crate) struct AliasWatch {
    pub(crate) instance: Rc<RefCell<Instance>>,
    pub(crate) global: usize,
    /// `None`: the callee is of another instance, and reaching the global by its name is refused. `Some(true)`: the
    /// callee's parameter aliases it and holds the value; `Some(false)`: a call the callee made runs, and the global holds it.
    pub(crate) live: Option<bool>,
    /// The assumption a read or write of the global by its name runs under while the call runs: a MockGraphQuery parameter
    /// (`dotnet/mock_param.rs`). `None` for the pinned scalars.
    pub(crate) assumed: Option<al_builtins::assumptions::Assumption>,
}

struct Frame {
    object: usize,
    routine: usize,
    instance: Rc<RefCell<Instance>>,
    locals: Vec<Value>,
    /// `var` parameters of an event subscriber that are the publisher's global variables, or of a procedure that got a global
    /// of its own instance by `var`: (parameter slot, instance, global slot). Kept in step with the global around every call the frame makes (`finish_call`), so a change the sender makes to
    /// the global shows in the parameter and the other way round (corpus events/binding-senders).
    aliases: Vec<(usize, Rc<RefCell<Instance>>, usize)>,
    /// Per parameter: what `MaxStrLen` of a `var` Text or Code parameter answers, the declared length of the variable or
    /// field the caller passed (set by `finish_call`; `None`: not known, and `MaxStrLen` refuses).
    var_lens: Vec<Option<i32>>,
    /// Per parameter: how a DotNet parameter passed by reference is bound (set by `finish_call`,
    /// `dotnet/mock_param.rs`). Empty for a frame no procedure call made.
    direct_dotnet: Vec<dotnet::mock_param::Bound>,
    /// Per parameter: the caller handed this `var` Option parameter with members a variable the probes measure handing on
    /// to an event publisher with a memberless subscriber (set by `finish_call`, `var_option::option_hops_of`).
    option_hops: Vec<bool>,
    /// Per parameter: bound to a value the probe measures handing on to a memberless one (`carried::hand_on_origins_of`).
    hand_on_origins: Vec<bool>,
    /// Per parameter: a memberless `var` Option parameter's origin (`var_option::option_carried_of`, `raise_to_subscribers`).
    option_carried: Vec<crate::var_option::Carried>,
    /// Per parameter: what a `var` Codeunit parameter got from its caller (set by `finish_call`, `clear_shared_codeunit`).
    var_codeunits: Vec<Option<clear_shared_codeunit::VarCodeunit>>,
    /// The `var` Decimal parameters bound to a record field, with the field's value (`var_decimal_field::Bound`).
    decimal_fields: Option<Box<var_decimal_field::Bound>>,
    /// The report variables the routine declares (not its parameters), by slot, with the instance the declaration made
    /// (`reports/save_trigger_error.rs` `report_variable_fresh`). Empty for a routine that declares none.
    declared_reports: Vec<(usize, std::rc::Weak<RefCell<Instance>>)>,
}

/// The kind of a value for a refusal reason: the variant name, never its contents.
pub(crate) fn value_kind(v: &Value) -> String {
    let d = v.describe();
    d.split(|c: char| !c.is_alphanumeric()).next().unwrap_or("").to_string()
}
