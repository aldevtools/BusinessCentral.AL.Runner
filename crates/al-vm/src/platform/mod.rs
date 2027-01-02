//! Row providers for the platform's system tables (ADR-013 decision 7, ADR-019).
//!
//! The schema of a platform table is the real declaration in the platform `System` app, compiled
//! like any other table. Its rows are not AL: the platform computes them. A [`Providers`] is
//! handed to the session's store, which asks it for every table it `serves`. Which tables those
//! are is the registry `al_builtins::platform::REGISTRY`; a table with no entry is refused at
//! compile time, so nothing here is ever asked for an unregistered table.
//!
//! A provider reads the compiled program, never the OS (ADR-006). Every observable rule carries
//! the corpus line that pins it; a column or a shape nothing pins is refused, not guessed.
//!
//! A build's declaration of a platform table may lack a column a provider knows (al-runner issue 11924). The rule for every
//! provider: the column is left out only where AL cannot see the difference (`set!`, `column`, `cell`). Everything else
//! refuses with the table and the field number (`pos`, or an unknown value or a poisoned row that says the same). A
//! function whose `None` means "no row" does not use `None` for "column missing": it returns a `Result`.
//!
//! Entry points: `Ident`, `Providers`, `pos`, `blank`.

mod api_web_service;
mod application_row;
mod apps;
pub(crate) mod assumed_value;
mod company_row;

/// The platform table Media Resources (`al_builtins::platform::REGISTRY`).
pub(crate) const MEDIA_RESOURCES: u32 = 2_000_000_182;
// Table "Tenant Report Layout" (`tenant_layouts`), whose rows are the user-defined rows of Report Layout List.
use crate::tenant_layouts::TENANT_REPORT_LAYOUT;
const TENANT_REPORT_LAYOUT_OVERRIDE: u32 = 2_000_000_248;
pub(crate) mod coverage;
mod date;
mod ext_event_row;
mod feature_key;
mod feature_key_texts;
mod field_key_lookup;
mod field_relation;
pub(crate) mod relation_field_no_readers;
pub(crate) mod value_read;
pub(crate) use field_key_lookup::{unmeasured_find, unmeasured_key_read};
mod fields;
pub(crate) use fields::user_name_system_field;
mod host_tables;
pub(crate) use host_tables::{culture_name, language_names};
mod identity;
mod ids;
mod installed_rows;
mod integer;
mod links;
pub use links::RECORD_LINK;
pub(crate) mod mat;
mod metadata;
pub(crate) mod object_names;
pub(crate) mod objects;
mod page_action_promoted;
mod page_temporary;
mod pages;
pub(crate) mod permission_set_rel;
mod permissions;
pub(crate) mod profile_settings;
pub(crate) mod profiles;
pub(crate) mod ranges;
mod reports;
pub(crate) mod seed;
mod table_marks;
mod tenant_compose;
mod tenant_media_row;
mod unsourced_reads;
mod whole_type_grants;
mod windows_language_rows;
pub(crate) use company_row::CompanyRow;
pub(crate) use permissions::{
    RawSet, first_inherent_property, inherent_attribute, inherent_text, object_grants, parse_guard, raw_sets,
    system_entry_level, table_inherent,
};
pub(crate) use seed::SESSION_USER_FULL_NAME;

/// The platform tables Tenant Permission Set, Tenant Permission and Tenant Permission Set Rel.
pub(crate) const TENANT_PERMISSION_SET: u32 = 2_000_000_165;
pub(crate) const TENANT_PERMISSION: u32 = 2_000_000_166;
pub(crate) const TENANT_PERMISSION_SET_REL: u32 = 2_000_000_253;

use crate::Engine;
use al_builtins::describe::Describe;
use al_builtins::filter::FieldFilter;
use al_builtins::platform::Virtual;
use al_builtins::value::Value;
use al_data::memory::MemStore;
use al_data::{AccessContext, Row, Scan, StoreError, TableDef, VirtualTables};
use std::cell::RefCell;
use std::collections::HashMap;
use std::rc::Rc;
use std::sync::{Arc, LazyLock, Mutex, OnceLock};

/// (subscriber codeunit id, lower-case function) to (object, routine), filled per key as rows are read: the codeunits
/// with the id are found from the heads, so only they are made (ADR-054). `None`: no routine of that name.
type EventIndex = HashMap<(u32, String), Option<(usize, usize)>>;

/// What the Event Subscription table reports about the running session: how many events each
/// subscriber handled and how many instances of a manual subscriber are bound (record/
/// corpus:"Probe ES Columns Layouts"). The session writes it, the provider reads it.
#[derive(Default)]
pub(crate) struct EventStats {
    /// (subscriber object, subscriber routine) to the events it handled.
    pub calls: RefCell<HashMap<(usize, usize), i64>>,
    /// Subscriber object to the number of bound instances.
    pub active: RefCell<HashMap<usize, i64>>,
    /// The session's `GlobalLanguage` (0: 1033), written only by `Session::set_language`. The Report Layout List's Description follows it.
    pub language: std::cell::Cell<i32>,
    /// What the install of an app lets the "NAV App Installed App" list show ([`InstallView`]).
    pub install_view: RefCell<InstallView>,
    /// The value of `Session::no_client_test_session` (the test session under `--no-client`, not install code, not a page
    /// background task worker); its one writer is `Session::sync_no_client_test_session`. A read of the Session or Active
    /// Session table is refused while it holds ([`Providers::no_client_session_read`]).
    pub no_client_test_session: std::cell::Cell<bool>,
    /// The session runner 130450 runs its codeunits in after the held login (`Session::set_own_login`, its one writer).
    pub own_login: std::cell::Cell<Option<crate::OwnLogin>>,
    /// The marks a read of the session's identity adds (`Session::mark_identity_reads`, its one writer; held_login.rs).
    pub identity_marks: std::cell::Cell<al_builtins::assumptions::HitBits>,
    /// The marks a read of the manual event bindings adds (`Session::mark_binding_reads`, its one writer; held_login.rs).
    pub binding_marks: std::cell::Cell<al_builtins::assumptions::HitBits>,
    /// Whether install code runs (`Session::set_install_scope`, its one writer).
    pub install_scope: std::cell::Cell<bool>,
    /// The session id of the dependency install that runs (`Session::set_dependency_install_session`, its one writer).
    pub dependency_install: std::cell::Cell<Option<i32>>,
    pub login_touched: crate::login_touched::LoginTouched,
}

/// The apps an install has not reached, and the app whose install runs: the "NAV App Installed App" list leaves them out
/// (corpus:"LT R7169 Dep Published As": during XApp A's install `install_own` is `no row`, the
/// fixture app installed before it is listed, B and the main app are not yet).
#[derive(Default, Clone, PartialEq)]
pub(crate) struct InstallView {
    /// Apps (indexes in `Program::apps`) not installed yet.
    pub not_installed: std::collections::BTreeSet<u32>,
    /// The app whose install code runs; its own row does not exist yet.
    pub installing: Option<u32>,
}

impl InstallView {
    pub(crate) fn active(&self) -> bool {
        !self.not_installed.is_empty() || self.installing.is_some()
    }
}

/// What the host says about the session, read once when the session starts.
#[derive(Clone)]
pub(crate) struct Ident {
    pub user_id: String,
    pub user_sid: [u8; 16],
    pub company: String,
    pub company_id: [u8; 16],
    /// `TenantId()` of the session.
    pub tenant_id: String,
    pub session_id: i32,
    pub instance_id: i32,
    pub host_name: String,
    pub client_type: al_host::ClientType,
    /// When the session started: milliseconds since the Unix epoch.
    pub login_millis: i64,
    /// The host's time zones, in `No.` order.
    pub time_zones: Vec<al_host::TimeZoneInfo>,
    /// The Windows name of the session's time zone.
    pub time_zone: String,
    /// The companies the run declared (ADR-046 decision 2, `--companies`), the session company first; empty for the
    /// default of one company. `Companies::All` is resolved against the test data in [`Ident::resolve_companies`].
    pub companies: Vec<String>,
    /// The kind of server the session runs on (`--environment`).
    pub environment: al_host::Environment,
}

impl Ident {
    pub(crate) fn of(host: &al_host::Host) -> Ident {
        let id = &host.identity;
        Ident {
            user_id: id.user_id(),
            user_sid: id.user_security_id(),
            company: id.company_name(),
            company_id: id.company_id(),
            tenant_id: id.tenant_id(),
            time_zone: id.time_zone(),
            session_id: id.session_id(),
            instance_id: id.service_instance_id(),
            host_name: id.host_name(),
            client_type: id.current_client_type(),
            login_millis: host.clock.now_utc_millis(),
            time_zones: id.time_zones(),
            companies: Vec::new(),
            environment: id.environment(),
        }
    }

    /// Resolves the host's company list (ADR-046 decision 2): a list is taken as given; `all` is every company of the
    /// restored database (`restored`), the session company first, then the others in the order given; without test data
    /// the database is empty and `all` is the session company alone, the same as the default (an empty list).
    pub(crate) fn resolve_companies(&mut self, declared: al_host::Companies, restored: Option<Vec<String>>) {
        self.companies = match declared {
            al_host::Companies::One => Vec::new(),
            al_host::Companies::List(names) => names,
            al_host::Companies::All => {
                let mut v = vec![self.company.clone()];
                for c in restored.unwrap_or_default() {
                    if !v.contains(&c) {
                        v.push(c);
                    }
                }
                if v.len() == 1 { Vec::new() } else { v }
            }
        };
    }
}

/// Listings that sessions of engines of one program share. A listed table's rows depend on the
/// program and the target (`Engine::tables` is made from the program; Feature Key and Language
/// Selection follow the target), and for a few tables on the host's identity (see
/// [`Providers::shares`]), never on a session's data or on what a run sets on its engine, so a
/// session that needs a table another session listed takes that listing. The Field table alone
/// is 37,000 rows, listed in 0.2 s; a corpus run's test codeunits each have a session of their
/// own and several of them read it, and the install baseline's engine and the tests' engine of a
/// run are two engines of one program.
///
/// Shared by all threads: the first thread that needs a table builds it, the others wait for it
/// instead of building it again (a builder reads the program and the host, never another listing,
/// so two builders cannot wait for each other). The two programs used last keep their listings,
/// which bounds the memory. A program is held by a `Weak`: it does not keep the program alive,
/// and while it exists `Arc::make_mut` on the program moves a changed program to another address,
/// so a program changed in place is never taken for the one listed. The engine is not held: a
/// held `Arc` or `Weak` would stop `Arc::get_mut` on the engine, which the runner uses.
#[derive(Default)]
struct SharedListings {
    programs: Mutex<Vec<ProgramListings>>,
}

struct ProgramListings {
    program: std::sync::Weak<al_ir::Program>,
    target: Option<al_version::Target>,
    /// Event Subscription takes a publisher's id from them.
    unsourced: Arc<al_ir::UnsourcedObjects>,
    tables: HashMap<Virtual, Arc<OnceLock<Option<Arc<mat::SharedMat>>>>>,
}

impl ProgramListings {
    fn of(&self, engine: &Engine) -> bool {
        std::ptr::eq(self.program.as_ptr(), Arc::as_ptr(&engine.program))
            && self.target == engine.target
            && self.unsourced == engine.unsourced_objects
    }
}

/// The most programs whose listings are kept.
const PROGRAMS_KEPT: usize = 2;

static SHARED: LazyLock<SharedListings> = LazyLock::new(SharedListings::default);

impl SharedListings {
    /// The listing of `kind` for the program and target of `engine`, built by `build` if no thread
    /// has built it yet. `None` when the listing holds a handle and cannot be shared: each session
    /// then lists it itself.
    fn listing(&self, engine: &Engine, kind: Virtual, build: impl FnOnce() -> mat::Mat) -> Option<Arc<mat::SharedMat>> {
        let slot = {
            let mut programs = self.programs.lock().unwrap_or_else(|e| e.into_inner());
            // A dropped program's listings can never be asked for again.
            programs.retain(|p| p.program.strong_count() > 0);
            let at = match programs.iter().position(|p| p.of(engine)) {
                Some(at) => at,
                None => {
                    if programs.len() == PROGRAMS_KEPT {
                        programs.remove(0);
                    }
                    programs.push(ProgramListings {
                        program: Arc::downgrade(&engine.program),
                        target: engine.target.clone(),
                        unsourced: engine.unsourced_objects.clone(),
                        tables: HashMap::new(),
                    });
                    programs.len() - 1
                }
            };
            // The program asked for last is the last to go.
            let last = programs.len() - 1;
            programs.swap(at, last);
            programs[last].tables.entry(kind).or_default().clone()
        };
        slot.get_or_init(|| mat::SharedMat::try_new(build()).ok().map(Arc::new))
            .clone()
    }
}

/// A listing a session reads: shared with the other threads, or its own when it cannot be shared.
#[derive(Clone)]
pub(crate) enum Listed {
    Shared(Arc<mat::SharedMat>),
    Own(Rc<mat::Mat>),
}

impl std::ops::Deref for Listed {
    type Target = mat::Mat;
    fn deref(&self) -> &mat::Mat {
        match self {
            Listed::Shared(m) => m,
            Listed::Own(m) => m,
        }
    }
}

/// The rows of every virtual platform table, computed on read.
pub(crate) struct Providers {
    /// Weak: the engine owns nothing of the session, and a baseline snapshot of the store (which
    /// holds this provider) must not keep the engine shared.
    engine: std::sync::Weak<Engine>,
    ident: Ident,
    /// Per object index: the provider of that table, if it is a virtual platform table ([`served_tables`], once per
    /// engine).
    served: Arc<[Option<Virtual>]>,
    /// Tables listed in full, once (they depend on the program and the host only).
    listed: RefCell<HashMap<Virtual, Listed>>,
    /// The Aggregate Permission Set rows with the tenant's own sets in them, and the stamp of the
    /// stored Tenant Permission Set table they were composed at.
    aggregate: permissions::Cache,
    grants: permissions::Grants,
    /// The tenant permission sets composed so far (`tenant_compose.rs`).
    tenant_composed: tenant_compose::Composed,
    events: Rc<EventStats>,
    /// The session's media: the rows of `Tenant Media`.
    media: al_builtins::media::MediaStore,
    /// (subscriber codeunit id, lower-case function) to (object, routine); built on first use.
    event_index: RefCell<Option<EventIndex>>,
    /// Per table listed without the rows of the apps an install session has not installed: that listing (`installed_rows.rs`).
    installed_listed: RefCell<HashMap<Virtual, installed_rows::InstalledListing>>,
}

/// Per object index of the engine's program: the provider of that table, if it is a virtual platform table. It depends on
/// the program only, so it is worked out once per engine (`Engine::served_tables`), not for every session.
fn served_tables(engine: &Engine) -> Arc<[Option<Virtual>]> {
    engine
        .program
        .objects
        .heads()
        .iter()
        .map(|o| {
            if !o.is_kind(al_ir::ObjKind::Table) {
                return None;
            }
            let id = o.id?;
            match al_builtins::platform::provider(id) {
                Some(_) => al_builtins::platform::virtual_table(id),
                // A table of the platform app that nothing provides: its rows are refused.
                None if engine
                    .program
                    .apps
                    .get(o.app as usize)
                    .is_some_and(|a| a.id.eq_ignore_ascii_case(objects::al_sema_platform_app_id())) =>
                {
                    Some(Virtual::Unprovided)
                }
                None => None,
            }
        })
        .collect()
}

impl Providers {
    pub(crate) fn new(
        engine: &Arc<Engine>,
        ident: Ident,
        events: Rc<EventStats>,
        media: al_builtins::media::MediaStore,
    ) -> Providers {
        let served = engine.served_tables.get_or_init(|| served_tables(engine)).clone();
        Providers {
            engine: Arc::downgrade(engine),
            ident,
            served,
            listed: RefCell::default(),
            aggregate: RefCell::default(),
            grants: Default::default(),
            tenant_composed: Default::default(),
            events,
            media,
            event_index: RefCell::new(None),
            installed_listed: RefCell::default(),
        }
    }

    /// What the install in progress lets the list of installed apps show.
    pub(super) fn install_view(&self) -> InstallView {
        self.events.install_view.borrow().clone()
    }

    /// The session's `GlobalLanguage`.
    pub(super) fn language(&self) -> i32 {
        match self.events.language.get() {
            0 => 1033,
            n => n,
        }
    }

    /// An Event Subscription row with "Number of Calls" (8) and "Active Manual Instances" (13) as
    /// the session has them now. A column the listing leaves unknown stays unknown, but for "Active Manual Instances",
    /// which the listing leaves unknown only on a row whose 0 is measured with no instance of the subscriber codeunit bound
    /// (`metadata::subscription_row`): it reads 0 while none is bound.
    fn with_event_stats(&self, t: &TableDef, row: Option<Row>) -> Option<Row> {
        let mut row = row?;
        let unbound_only = cell(t, &row, 13).is_some_and(|v| v.unknown().is_some());
        if self.events.calls.borrow().is_empty() && self.events.active.borrow().is_empty() {
            if unbound_only {
                set!(row, t, 13, Value::Integer(0));
            }
            return Some(row);
        }
        // Without the columns that name the subscriber, what ran cannot be found: the stored 0 is not its number.
        if let Err(missing) = pos(t, 1).and(pos(t, 2)) {
            let why: Arc<str> = String::from(missing).into();
            for id in [8, 13] {
                set!(row, t, id, Value::Unknown(why.clone()));
            }
            return Some(row);
        }
        let (Some(Value::Integer(cu)), Some(Value::Text(f))) = (cell(t, &row, 1), cell(t, &row, 2)) else {
            return Some(row);
        };
        let key = (*cu as u32, f.to_ascii_lowercase());
        let mut index = self.event_index.borrow_mut();
        let index = index.get_or_insert_with(HashMap::new);
        let found = *index.entry(key.clone()).or_insert_with(|| {
            // The last routine of that name of the last compiled codeunit with the id that has one (what a map filled
            // over all objects and routines in order holds).
            let engine = self.engine();
            let objects = &engine.program.objects;
            objects
                .heads()
                .iter()
                .enumerate()
                .rev()
                .filter(|(_, h)| h.id == Some(key.0) && h.is_kind(al_ir::ObjKind::Codeunit))
                .find_map(|(oi, _)| {
                    let ri = objects[oi]
                        .routines
                        .iter()
                        .rposition(|r| r.name.to_ascii_lowercase() == key.1)?;
                    Some((oi, ri))
                })
        });
        if let Some((oi, ri)) = found {
            if cell(t, &row, 8).is_some_and(|v| v.unknown().is_none()) {
                set!(
                    row,
                    t,
                    8,
                    Value::BigInteger(self.events.calls.borrow().get(&(oi, ri)).copied().unwrap_or(0))
                );
            }
            let bound = self.events.active.borrow().get(&oi).copied().unwrap_or(0);
            if !unbound_only || bound == 0 {
                set!(row, t, 13, Value::Integer(bound as i32));
            }
        }
        Some(row)
    }

    /// A filter on a column the session changes cannot be answered from the shared listing: the rows
    /// are read with the session's counts first (record/ProbePlatformTables.al: `EventSubscription_FilterOnNumberOfCalls`).
    fn event_filtered_listing(&self, t: &TableDef, filters: &[FieldFilter]) -> Result<Option<mat::Mat>, StoreError> {
        if !filters.iter().any(|f| matches!(t.fields[f.field].id, 8 | 13)) {
            return Ok(None);
        }
        let listed = self.listed(t, Virtual::EventSubscription)?;
        Ok(Some(listed.mapped(|row| {
            self.with_event_stats(t, Some(row.clone()))
                .unwrap_or_else(|| row.clone())
        })))
    }

    /// What License Permission answers from (ADR-060).
    fn license_cx<'e>(&self, e: &'e Engine) -> host_tables::LicenseCx<'e> {
        host_tables::LicenseCx {
            license: e.license.as_deref(),
            target: e.target.as_ref(),
        }
    }

    pub(super) fn engine(&self) -> Arc<Engine> {
        self.engine.upgrade().expect("a session outlives its provider's reads")
    }

    /// The Aggregate Permission Set rows as of now: composed again when the stored tenant sets changed.
    fn aggregate(&self, store: &MemStore, cx: &AccessContext, t: &TableDef) -> Result<Rc<mat::Mat>, StoreError> {
        let stamp = self
            .tenant_permission_set_def()
            .map_or(0, |tenant| store.table_stamp(cx, &tenant));
        if let Some((at, m)) = &*self.aggregate.borrow() {
            if *at == stamp {
                return Ok(m.clone());
            }
        }
        let m = Rc::new(self.mat(t, permissions::aggregate_rows(self, store, cx, t)?));
        *self.aggregate.borrow_mut() = Some((stamp, m.clone()));
        Ok(m)
    }

    /// Whether the listing of `kind` is the same for every session of the engine. Session, Active
    /// Session and Time Zone list the host's identity of this session, and Published Application its tenant id and the
    /// engine's setting for dependency apps (kept per engine by those, `apps::published_application_listing`).
    fn shares(kind: Virtual) -> bool {
        !matches!(
            kind,
            Virtual::Session
                | Virtual::ActiveSession
                | Virtual::ServerInstance
                | Virtual::TimeZone
                | Virtual::TenantMedia
                | Virtual::PublishedApplication
        )
    }

    /// The whole Windows Language table when the corpus pins it for the target's major (`host_tables::pinned_windows_languages`),
    /// built once and shared as the other listings are.
    fn pinned_languages(&self, t: &TableDef) -> Option<Listed> {
        let kind = Virtual::WindowsLanguage;
        if let Some(m) = self.listed.borrow().get(&kind) {
            return Some(m.clone());
        }
        let engine = self.engine();
        let target = engine.target.as_ref();
        if !host_tables::windows_languages_are_pinned(target) {
            return None;
        }
        let build = || host_tables::pinned_windows_languages(t, target);
        let m = match SHARED.listing(&engine, kind, build) {
            Some(m) => Listed::Shared(m),
            None => Listed::Own(Rc::new(build())),
        };
        self.listed.borrow_mut().insert(kind, m.clone());
        Some(m)
    }

    fn kind(&self, t: &TableDef) -> Virtual {
        let kind = self.served[t.object as usize].expect("serves() was true");
        self.events.login_touched.note_table(kind);
        api_web_service::as_served(kind, self.events.install_scope.get())
    }

    /// One `Tenant Media` row per imported media object, in id order: ID, Description, Content, Mime
    /// Type, Height, Width and File Name, as the importing methods leave them (corpus
    /// corpus:"PX Media Probe", corpus:"Test MediaSet Persistence"/MediaSet_ImportStream_Content_RoundTripsThroughTenantMedia; `tenant_media_row::columns`).
    fn tenant_media_rows(&self, t: &TableDef) -> Vec<mat::Entry> {
        let objects = self.media.objects.borrow();
        let mut ids: Vec<_> = objects.keys().copied().collect();
        ids.sort();
        ids.into_iter()
            .map(|id| {
                let o = &objects[&id];
                let mut row = blank(t);
                set!(row, t, 1, Value::Guid(id));
                let (description, mime, file_name) = match tenant_media_row::columns(o) {
                    Ok(c) => c,
                    Err(why) => return mat::Entry::poisoned(row, why),
                };
                if self.media.outside_tenant.borrow().contains(&id) {
                    return mat::Entry::poisoned(
                        row,
                        "the Tenant Media row of a media of a Media Resources row: BC keeps none after the Insert \
                         (PtCloudTables.al:352), before it is not pinned"
                            .into(),
                    );
                }
                // ADR-044: the picture was never produced; its content, MIME type and size are unknown. A placeholder report
                // output (ADR-040 amendment 2026-11-11) has its bytes, and its Content carries the mark.
                let placeholder = o
                    .pending
                    .as_ref()
                    .filter(|m| al_builtins::placeholder_output::is_placeholder(m));
                if let Some(what) = o.pending.as_ref().filter(|_| placeholder.is_none()) {
                    let al_builtins::native::Signal::Unsupported(why) = al_builtins::stream::render_pending_error(what)
                    else {
                        unreachable!("render_pending_error is a refusal")
                    };
                    return mat::Entry::poisoned(row, why.into_reason());
                }
                set!(row, t, 2, Value::Text(description.into()));
                let blob = al_builtins::stream::new_blob();
                al_builtins::stream::write_bytes(&blob, &o.bytes);
                if let Some(mark) = placeholder {
                    blob.borrow_mut().put_mark(mark.clone());
                } else if al_builtins::media::jpg_holding_png(o) {
                    blob.borrow_mut()
                        .put_mark(al_builtins::stream::MEDIA_JPG_HOLDING_PNG.into());
                } else if al_builtins::media::png_size(&o.bytes).is_some() {
                    // BC stores an imported PNG re-encoded (onprem the file header of corpus:"LT US App Logo", the Icon of an app's logo; corpus:"W7 Media Probes"/ExportStream_OfAnImportedPicture):
                    // a look at the bytes is refused.
                    blob.borrow_mut()
                        .put_mark(al_builtins::stream::MEDIA_PNG_STORED_REENCODED.into());
                }
                set!(row, t, 3, Value::Blob(blob));
                set!(row, t, 4, Value::Text(mime.into()));
                set!(row, t, 5, Value::Integer(o.height));
                set!(row, t, 6, Value::Integer(o.width));
                if let (Some(file), Some(p)) = (
                    &o.file_column,
                    t.fields.iter().position(|f| f.name.eq_ignore_ascii_case("File Name")),
                ) {
                    row[p] = match file {
                        al_builtins::media::FileColumn::Path(name) | al_builtins::media::FileColumn::Bare(name) => {
                            Value::Text(name.clone().into())
                        }
                    };
                }
                if let Some(p) = t.fields.iter().position(|f| f.name.eq_ignore_ascii_case("File Name"))
                    && !file_name.is_empty()
                {
                    row[p] = Value::Text(file_name.into());
                }
                // The row names the session company (corpus:"W6 Tenant Media Probe"/TenantMedia_RowAfterImportStream).
                if let Some(p) = t
                    .fields
                    .iter()
                    .position(|f| f.name.eq_ignore_ascii_case("Company Name"))
                {
                    row[p] = Value::Text(self.ident.company.clone().into());
                }
                // The icon of a logo: its Content, Mime Type, Height and Width (`MediaObject::logo_icon`).
                match o.logo_icon {
                    Some(assumed) => mat::Entry::ok(row).assuming(assumed),
                    None => mat::Entry::ok(row),
                }
            })
            .collect()
    }

    /// The Tenant Media rows a read by key finds: the media store's, with the rows an AL Insert stored
    /// (corpus:"LT Y48 Tenant Media Rows"/Record_Insert_TenantMediaDescriptionOnly_ReadsBack, a Get of the stored row).
    fn tenant_media_listing(&self, store: &MemStore, cx: &AccessContext, t: &TableDef) -> Result<Listed, StoreError> {
        let mut entries = self.tenant_media_rows(t);
        entries.extend(store.stored_rows(cx, t).into_iter().map(mat::Entry::ok));
        Ok(Listed::Own(Rc::new(self.mat(t, entries))))
    }

    /// The Tenant Media rows a scan or count reads: the media store's. A scan or count while a row an AL Insert stored is
    /// there is not pinned (corpus:"LT Y48 Tenant Media Rows"/Record_Insert_TenantMediaDescriptionOnly_ReadsBack reads that row only by key).
    fn tenant_media_scan(&self, store: &MemStore, cx: &AccessContext, t: &TableDef) -> Result<Listed, StoreError> {
        if !store.stored_rows(cx, t).is_empty() {
            return Err(refused(
                "a read of Tenant Media other than a Get while a row an AL Insert stored is there (not pinned)",
            ));
        }
        self.listed(t, Virtual::TenantMedia)
    }

    /// The rows of Tenant Media Set a scan or count reads: none, for a read filtered on exactly the ID (field 1) of a set no
    /// MediaSet of the session holds (corpus PR 2085 TenantMediaInsertAndSetReads.al:740 TMS_UnusedId_Reads: FindSet,
    /// FindFirst, FindLast, Find, IsEmpty, Count and Next on `SetRange(ID, CreateGuid())` find nothing and raise nothing;
    /// assumption `media-text-guid-and-tenant-media`). Every other read is refused: the rows of a held set, an unfiltered read, a
    /// filter on another field or on more than the ID, and the null ID are not measured.
    fn tenant_media_set_rows(&self, t: &TableDef, filters: &[FieldFilter]) -> Result<mat::Mat, StoreError> {
        let unused = match (filters, media_id_filter(t, filters)) {
            ([_], Some(Value::Guid(id))) => id != [0; 16] && !self.media.sets.borrow().contains_key(&id),
            _ => false,
        };
        if !unused {
            return Err(refused(
                "Tenant Media Set: only a read filtered on the ID of a set no MediaSet holds is measured",
            ));
        }
        al_builtins::assumptions::assume(al_builtins::assumptions::Assumption::MediaTextGuidAndTenantMedia);
        Ok(self.mat(t, Vec::new()))
    }

    /// The Feature Key rows: the served ones, with the rows a Modify stored (`Enabled`) over them.
    /// The session's own Active Session row and the rows an Insert added: a Get, Count and Count with a filter find them
    /// (RvActiveSessionWrites.al:42-70, :90-130, :173-204).
    fn active_session_listing(&self, store: &MemStore, cx: &AccessContext, t: &TableDef) -> Result<Listed, StoreError> {
        self.session_table_read(Virtual::ActiveSession)?;
        let stored = store.stored_rows(cx, t);
        if stored.is_empty() {
            return self.listed(t, Virtual::ActiveSession);
        }
        let mut entries = self.list_rows(t, Virtual::ActiveSession);
        entries.extend(stored.into_iter().map(mat::Entry::ok));
        Ok(Listed::Own(Rc::new(self.mat(t, entries))))
    }

    /// Report Layout List: the layouts the program declares, and a user-defined row per stored Tenant Report Layout row
    /// ([`reports::user_layout_rows`]).
    fn report_layout_listing(&self, store: &MemStore, cx: &AccessContext, t: &TableDef) -> Result<Listed, StoreError> {
        let rows_of = |id: u32| {
            self.compiled_platform_def(id)
                .map(|def| (store.stored_rows(cx, &def), def))
                .filter(|(rows, _)| !rows.is_empty())
        };
        let stored = rows_of(TENANT_REPORT_LAYOUT);
        let overrides = rows_of(TENANT_REPORT_LAYOUT_OVERRIDE);
        if stored.is_none() && overrides.is_none() {
            return self.listed(t, Virtual::ReportLayoutList);
        }
        let mut entries = reports::layout_list_rows(self, t);
        if let Some((rows, over)) = &overrides {
            reports::apply_layout_overrides(t, over, rows, &cx.company, &mut entries)?;
        }
        if let Some((rows, tenant)) = &stored {
            entries.extend(reports::user_layout_rows(self, t, tenant, rows));
        }
        mark_unpinned(t, &mut entries);
        Ok(Listed::Own(Rc::new(self.mat(t, entries))))
    }

    /// The schema of the stored platform table `id` (Tenant Report Layout, Tenant Report Layout Override), if the program
    /// compiled it.
    fn compiled_platform_def(&self, id: u32) -> Option<Arc<TableDef>> {
        let engine = self.engine();
        engine.tables[engine.program.objects.table(id)?].clone()
    }

    /// The Feature Key rows for one read (a Get, a scan or a count: every read of the table comes here), with the
    /// Enabled values a Modify stored. A read of a list that rests on an assumption marks it before it reads, also when
    /// it finds no row ([`host_tables::feature_key_assumption`]).
    fn feature_key_listing(&self, store: &MemStore, cx: &AccessContext, t: &TableDef) -> Result<Listed, StoreError> {
        if let Some(a) = host_tables::feature_key_assumption(&self.engine()) {
            al_builtins::assumptions::assume(a);
        }
        let stored = store.stored_rows(cx, t);
        if stored.is_empty() {
            return self.listed(t, Virtual::FeatureKey);
        }
        let mut entries = self.list_rows(t, Virtual::FeatureKey);
        for e in &mut entries {
            let key = t.primary_key(&e.row);
            let same_key = |r: &&Row| {
                t.primary_key(r)
                    .iter()
                    .zip(&key)
                    .all(|(a, b)| al_builtins::ops::compare(a, b).is_ok_and(|o| o == std::cmp::Ordering::Equal))
            };
            if let Some(over) = stored.iter().find(same_key) {
                e.row = over.clone();
            }
        }
        Ok(Listed::Own(Rc::new(self.mat(t, entries))))
    }

    /// A read of a table of `kind` (every read of the Session and Active Session tables comes here): of those two, a read
    /// of the session's identity (`EventStats::identity_read`), refused under `--no-client` ([`Self::no_client_session_read`]).
    fn session_table_read(&self, kind: Virtual) -> Result<(), StoreError> {
        if matches!(kind, Virtual::Session | Virtual::ActiveSession) {
            self.events.identity_read();
        }
        self.no_client_session_read(kind)
    }

    /// A read of the Session or Active Session table in the test session under `--no-client` (`EventStats::no_client_test_session`).
    /// BC fails every read of the Session table in a web-service session, with a text the corpus does not measure (al-runner
    /// issue 8158, the reporter's measurement on BC 28.4: IsEmpty and FindFirst, with and without the Read grant). What a read
    /// of the Active Session table does there is not measured (BC's error on the Session read says "The Active Session does not
    /// exist"). Both are refused; install code and a page background task worker keep their own answers, and with a client the
    /// session's own row is listed.
    fn no_client_session_read(&self, kind: Virtual) -> Result<(), StoreError> {
        if !self.events.no_client_test_session.get() {
            return Ok(());
        }
        match kind {
            Virtual::Session => Err(refused(
                "a read of the Session table in a session without a client (--no-client): BC fails it there (al-runner issue 8158), and its error is not measured",
            )),
            Virtual::ActiveSession => Err(refused(
                "a read of the Active Session table in a session without a client (--no-client): what BC does there is not measured (probe wanted, docs/probes-needed.md `no-client-session`)",
            )),
            _ => Ok(()),
        }
    }

    /// The rows of a table that is listed in full, as the session sees them: without the rows of the apps it has not
    /// installed (`installed_rows.rs`).
    fn listed(&self, t: &TableDef, kind: Virtual) -> Result<Listed, StoreError> {
        let all = self.listed_all(t, kind)?;
        self.of_installed_apps(t, kind, all)
    }

    /// The id the session's own Session and Active Session rows show (`install_session.rs`).
    fn session_id(&self) -> i32 {
        self.events.dependency_install.get().unwrap_or(self.ident.session_id)
    }

    /// The rows of a table that is listed in full, as the test session sees them.
    fn listed_all(&self, t: &TableDef, kind: Virtual) -> Result<Listed, StoreError> {
        self.session_table_read(kind)?;
        // Also a read that finds no row rests on it.
        if kind == Virtual::ApiWebService {
            al_builtins::assumptions::assume(al_builtins::assumptions::Assumption::ApiWebServiceRows);
        }
        // In another language than 1033 the layouts' descriptions are that language's: listed per read, not kept.
        if kind == Virtual::ReportLayoutList && self.language() != 1033 {
            return Ok(Listed::Own(Rc::new(self.mat(t, reports::layout_list_rows(self, t)))));
        }
        // The rows are pinned in session language 1033 (corpus:"LT AD Plat Rows Language" runs in it), and are the same rows,
        // Names included, in 1031, 1036 and 1030 (corpus:"LT LSO Language Selection Lang"/LanguageSelection_AfterGlobalLanguage1031, corpus:"LT LSO Language Selection Lang"/LanguageSelection_AfterGlobalLanguage1036, corpus:"LT LSO Language Selection Lang"/LanguageSelection_AfterGlobalLanguage1030). Another
        // session language is not pinned.
        if kind == Virtual::LanguageSelection && ![1033, 1031, 1036, 1030].contains(&self.language()) {
            return Err(refused(format!(
                "Language Selection: the rows in session language {} are not pinned (only those in 1033, 1031, 1036 and 1030 are)",
                self.language()
            )));
        }
        // The list of installed apps follows the install in progress and the run's setting for dependency apps: listed per read.
        // Published Application follows that setting too, but the setting does not change while a session lives (it is
        // set on the engine before its sessions start, `Engine::dependencies_published_global`), so the session keeps its
        // listing as for every other table.
        // The session's own row carries the id of the dependency install that runs: listed per read too.
        let own_id = matches!(kind, Virtual::Session | Virtual::ActiveSession);
        if kind == Virtual::NavAppInstalledApp
            && (self.events.install_view.borrow().active() || self.engine().dependencies_published_global)
            || own_id && self.events.dependency_install.get().is_some()
        {
            return Ok(Listed::Own(Rc::new(self.mat(t, self.list_rows(t, kind)))));
        }
        if let Some(m) = self.listed.borrow().get(&kind) {
            m.replay_build_marks();
            return Ok(m.clone());
        }
        // Refused before anything is built.
        match kind {
            Virtual::ApiWebhookEntity => {
                return Err(refused(
                    "API Webhook Entity: the entities of the API pages are listed by the platform and no corpus test pins them",
                ));
            }
            // A listing of every row, or a read by key: only the read of one unused set ID is measured (`tenant_media_set_rows`).
            Virtual::TenantMediaSet => {
                return Err(refused(
                    "Tenant Media Set: only a read filtered on the ID of a set no MediaSet holds is measured",
                ));
            }
            Virtual::Unprovided => {
                return Err(refused(format!(
                    "platform table '{}' ({}) has no provider",
                    t.name,
                    self.engine().program.objects[t.object as usize].id.unwrap_or(0)
                )));
            }
            // "No rows" is pinned for the Cloud suite only (corpus:"LT Y21 Env Columns"/Y21_Printer_NoRows); an OnPrem
            // server can list real printers and no OnPrem corpus test pins the table.
            Virtual::Printer if self.ident.environment == al_host::Environment::OnPrem => {
                return Err(refused(
                    "Printer (2000000039): the rows of an OnPrem server's printers are not pinned (only the Cloud suite pins no rows)",
                ));
            }
            // The media the session imported, read fresh each time (they change between reads).
            Virtual::TenantMedia => {
                self.media.note_table_read();
                return Ok(Listed::Own(Rc::new(self.mat(t, self.tenant_media_rows(t)))));
            }
            _ => {}
        }
        let build = || mat::Mat::listed(|| self.mat(t, self.list_rows(t, kind)));
        // A listing that holds a handle is the session's own; it is built once (Published Application's descriptions are
        // Blobs).
        let m = if Self::shares(kind) {
            match SHARED.listing(&self.engine(), kind, build) {
                Some(m) => Listed::Shared(m),
                None => Listed::Own(Rc::new(build())),
            }
        } else if kind == Virtual::PublishedApplication {
            match apps::published_application_listing(self, build) {
                Ok(m) => Listed::Shared(m),
                Err(m) => Listed::Own(Rc::new(*m)),
            }
        } else {
            match mat::SharedMat::try_new(build()) {
                Ok(m) => Listed::Shared(Arc::new(m)),
                Err(m) => Listed::Own(Rc::new(*m)),
            }
        };
        m.replay_build_marks();
        self.listed.borrow_mut().insert(kind, m.clone());
        Ok(m)
    }

    /// A `Get` of a Field row: from the listing when this session has it, else from the rows of that one key, built by the
    /// listing's code ([`fields::field_key_rows`]), so that one lookup (a FieldCaption) does not list every field of every
    /// table. The answer is the listing's (`field_get_by_key_matches_the_listing` in al-test-cli tests/platform_tables.rs).
    fn field_get_by_key(&self, t: &TableDef, pk: &[Value]) -> Result<Option<Row>, StoreError> {
        let listed = self.listed.borrow().get(&Virtual::Field).cloned();
        if let Some(m) = listed {
            return m.get(t, pk);
        }
        match fields::field_key_rows(self, t, pk) {
            Some(rows) => self.mat(t, rows).get(t, pk),
            None => self.listed(t, Virtual::Field)?.get(t, pk),
        }
    }

    /// The rows of the table of `kind`, worked out from the program and the host, with the
    /// columns nothing pins left unknown ([`mark_unpinned`]).
    fn list_rows(&self, t: &TableDef, kind: Virtual) -> Vec<mat::Entry> {
        let mut rows = self.provided_rows(t, kind);
        mark_unpinned(t, &mut rows);
        rows
    }

    /// The rows a provider fills for the table of `kind`.
    fn provided_rows(&self, t: &TableDef, kind: Virtual) -> Vec<mat::Entry> {
        match kind {
            Virtual::ApiWebhookEntity
            | Virtual::TenantMedia
            | Virtual::TenantMediaSet
            | Virtual::Media
            | Virtual::Unprovided => {
                unreachable!("refused or listed before")
            }
            // No rows (corpus:"LT Y21 Env Columns"/Y21_Printer_NoRows).
            Virtual::Printer => Vec::new(),
            // No rows for any table, at install and at test time (al-language-onprem corpus:"MD TableSync Tests"/TableSynchSetup_RowsAtTestTime,
            // corpus:"MD TableSync Tests"/TableSynchSetup_AtInstallPerDatabase, corpus:"MD TableSync Tests"/TableSynchSetup_AtInstallPerCompany). The rows are a fact of the server, not of the reading app: the corpus publishes its Cloud and OnPrem apps
            // to the same container, so Cloud code (Base Application's "Data Upgrade Mgt." called from a Cloud app, AL Runner
            // issue 7582) reads the same empty table.
            Virtual::TableSynchSetup => Vec::new(),
            Virtual::XmlPortMetadata => metadata::xmlport_metadata_rows(self, t),
            Virtual::EventSubscription => metadata::event_subscription_rows(self, t),
            Virtual::PageAction => metadata::page_action_rows(self, t),
            Virtual::TableRelations => metadata::table_relations_rows(self, t),
            Virtual::ApplicationObjectMetadata => objects::application_object_metadata_rows(self, t),
            Virtual::QueryMetadata => metadata::query_metadata_rows(self, t),
            Virtual::ApiWebService => api_web_service::rows(self, t),
            Virtual::ReportLayoutList => reports::layout_list_rows(self, t),
            Virtual::ReportMetadata => reports::report_metadata_rows(self, t),
            Virtual::ReportDataItems => reports::report_data_item_rows(self, t),
            Virtual::MetadataPermissionSet => permissions::metadata_permission_set_rows(self, t),
            Virtual::MetadataPermissionSetRel => permission_set_rel::metadata_permission_set_rel_rows(self, t),
            Virtual::PermissionSet => permissions::permission_set_rows(self, t, false),
            Virtual::PermissionSetAssignable => permissions::permission_set_rows(self, t, true),
            Virtual::AggregatePermissionSet => unreachable!("composed per read"),
            Virtual::MetadataPermission | Virtual::ExpandedPermission | Virtual::Permission => {
                unreachable!("composed per read")
            }
            Virtual::NavAppInstalledApp => apps::nav_app_installed_app_rows(self, t),
            Virtual::NavAppExtra => apps::nav_app_extra_rows(self, t),
            Virtual::InstalledApplication => apps::installed_application_rows(self, t),
            Virtual::PublishedApplication => apps::published_application_rows(self, t),
            Virtual::TimeZone => host_tables::time_zone_rows(t, &self.ident),
            Virtual::Session => vec![mat::Entry::ok(identity::session_row(t, &self.ident, self.session_id()))],
            Virtual::ActiveSession => {
                vec![mat::Entry::ok(identity::active_session_row(
                    t,
                    &self.ident,
                    self.session_id(),
                ))]
            }
            Virtual::ServerInstance => vec![mat::Entry::ok(identity::server_instance_row(t, &self.ident))],
            Virtual::AllObj => objects::all_obj_rows(self, t),
            Virtual::AllObjWithCaption => objects::all_obj_with_caption_rows(self, t),
            Virtual::CodeunitMetadata => objects::codeunit_metadata_rows(self, t),
            Virtual::TableMetadata => objects::table_metadata_rows(self, t),
            Virtual::PageMetadata => pages::page_metadata_rows(self, t),
            Virtual::PageControlField => pages::page_control_field_rows(self, t),
            Virtual::Field => fields::field_rows(self, t),
            Virtual::FeatureKey => host_tables::feature_key_rows(t, &self.engine()),
            Virtual::LanguageSelection => host_tables::language_selection_rows(t),
            Virtual::Key => fields::key_rows(self, t),
            Virtual::Integer | Virtual::Date | Virtual::WindowsLanguage | Virtual::LicensePermission => {
                unreachable!("generated, never listed")
            }
        }
    }
}

/// Leaves every column of a table of `PINNED_COLUMNS` that the list does not name, outside the
/// primary key, the FlowFields and the system fields, `Value::Unknown` in every row: a read of it is refused
/// (ADR-013 decision 7; hard rule 3), a copy keeps the marker. There are no exceptions: a
/// column a corpus test reads but does not assert is not pinned either.
pub(crate) fn mark_unpinned(t: &TableDef, rows: &mut [mat::Entry]) {
    let Some(id) = al_builtins::platform::REGISTRY
        .iter()
        .chain(al_builtins::platform::LATER_MAJORS)
        .find(|(_, n, _)| n.eq_ignore_ascii_case(&t.name))
        .map(|(i, _, _)| *i)
    else {
        return;
    };
    let Some((_, pinned)) = al_builtins::platform::PINNED_COLUMNS.iter().find(|(i, _)| *i == id) else {
        return;
    };
    for (pos, f) in t.fields.iter().enumerate() {
        if f.id >= al_builtins::platform::SYSTEM_OBJECT_BASE
            || !f.stored
            || pinned.contains(&f.id)
            || al_builtins::platform::assumption_of_column(id, f.id).is_some()
            || t.keys[0].contains(&pos)
        {
            continue;
        }
        let why = Value::Unknown(unknown_why(t, f.id, "any row"));
        for e in rows.iter_mut() {
            if !matches!(e.row[pos], Value::Unknown(_)) {
                e.row[pos] = why.clone();
            }
        }
    }
}

/// Position in `t.fields` of the field with id `id`; `None` when the build's declaration has no such column. A provider
/// fills only the columns the table declares (`set!`): AL code cannot read a column that is not declared.
pub(crate) fn column(t: &TableDef, id: u32) -> Option<usize> {
    t.fields.iter().position(|f| f.id == id)
}

/// [`column`] for every id of `ids` the table declares.
pub(crate) fn columns(t: &TableDef, ids: &[u32]) -> Vec<usize> {
    ids.iter().filter_map(|id| column(t, *id)).collect()
}

/// [`column`] for a column the provider cannot work without. A declaration without it is refused.
pub(crate) fn pos(t: &TableDef, id: u32) -> Result<usize, MissingColumn> {
    column(t, id).ok_or_else(|| MissingColumn(t.name.to_string(), id))
}

/// The refusal of [`pos`], in each error type of the readers.
pub(crate) struct MissingColumn(String, u32);

impl From<MissingColumn> for String {
    fn from(m: MissingColumn) -> String {
        let MissingColumn(table, id) = m;
        format!("platform table '{table}' of this build declares no field {id}, which AL Runner needs")
    }
}

impl From<MissingColumn> for al_builtins::native::Signal {
    fn from(m: MissingColumn) -> al_builtins::native::Signal {
        al_builtins::native::Signal::Unsupported(String::from(m).into())
    }
}

impl From<MissingColumn> for StoreError {
    fn from(m: MissingColumn) -> StoreError {
        StoreError::Refused(m.into())
    }
}

/// The value of field `id` in `row`, when the table declares it.
pub(crate) fn cell<'r>(t: &TableDef, row: &'r [Value], id: u32) -> Option<&'r Value> {
    column(t, id).map(|at| &row[at])
}

/// `row[column] = value` when the table declares field `id`; else nothing, and `value` is not evaluated.
macro_rules! set {
    ($row:expr, $t:expr, $id:expr, $value:expr) => {
        if let Some(at) = $crate::platform::column($t, $id) {
            let value = $value;
            $row[at] = value;
        }
    };
}
pub(crate) use set;

/// A row of default values; the providers set the columns they know.
pub(crate) fn blank(t: &TableDef) -> Row {
    t.fields.iter().map(|f| Value::default_for(&f.ty)).collect()
}

/// The value of column `id` of a row whose value there no corpus test pins: a read of it is refused, naming the table,
/// the field and `whose` (the row, or the kind of rows), while the other columns of the row read as usual
/// (`Value::Unknown`). Writing the field replaces it.
pub(crate) fn unknown(t: &TableDef, id: u32, whose: &str) -> Value {
    Value::Unknown(unknown_why(t, id, whose))
}

/// Sets every stored column of `row` that is no system field and not in `pinned` to [`unknown`] for `whose`.
pub(crate) fn unknown_unmeasured(t: &TableDef, row: &mut [Value], pinned: &[u32], whose: &str) {
    for f in &t.fields {
        if f.stored && f.id < al_builtins::platform::SYSTEM_OBJECT_BASE && !pinned.contains(&f.id) {
            set!(row, t, f.id, unknown(t, f.id, whose));
        }
    }
}

/// The reason [`unknown`] holds, for a provider that shares one among many rows.
pub(crate) fn unknown_why(t: &TableDef, id: u32, whose: &str) -> Arc<str> {
    format!(
        "the value of field '{}' of platform table '{}' is not known for {whose}: no corpus test pins it (docs/probes-needed.md)",
        column(t, id).map_or_else(|| id.to_string(), |at| t.fields[at].name.to_string()),
        t.name
    )
    .into()
}

/// A row of default values made once, for a listing that starts every row from one: copying it
/// shares the member lists of the option columns instead of building each again.
pub(crate) struct Blank {
    row: Row,
}

impl Blank {
    pub(crate) fn new(t: &TableDef) -> Blank {
        Blank { row: blank(t) }
    }

    pub(crate) fn row(&self) -> Row {
        self.row.clone()
    }

    /// An `Option` value of field `id` with ordinal `n`.
    pub(crate) fn option(&self, t: &TableDef, id: u32, n: i32) -> Value {
        match column(t, id).map(|at| &self.row[at]) {
            Some(Value::Option(_, m)) => Value::Option(n, m.clone()),
            // A column the row starts unknown in: its members come from the type. An undeclared one is never stored.
            None | Some(Value::Unknown(_)) => option(t, id, n),
            Some(other) => panic!("field {id} of '{}' is not an option: {}", t.name, other.describe()),
        }
    }
}

/// An `Option` value of field `id` with ordinal `n`.
pub(crate) fn option(t: &TableDef, id: u32, n: i32) -> Value {
    let Some(at) = column(t, id) else {
        return Value::Integer(n);
    };
    match Value::default_for(&t.fields[at].ty) {
        Value::Option(_, m) => Value::Option(n, m),
        other => panic!("field {id} of '{}' is not an option: {}", t.name, other.describe()),
    }
}

/// A read of a platform table through a filter whose matching is not pinned is refused once at its entry; the rows are then
/// checked with `FilterExpr::matches_checked`.
pub(crate) fn refuse_unpinned(filters: &[al_builtins::filter::FieldFilter]) -> Result<(), StoreError> {
    match al_builtins::filter::unpinned_match(filters) {
        Some(why) => Err(refused(why)),
        None => Ok(()),
    }
}

pub(crate) fn refused(why: impl Into<String>) -> StoreError {
    StoreError::Refused(why.into())
}

impl VirtualTables for Providers {
    fn serves(&self, t: &TableDef) -> bool {
        self.served.get(t.object as usize).is_some_and(Option::is_some)
    }

    // Enabled is the only writable column of a Feature Key (corpus:"Test Feature Key Table":
    // Record_FeatureKey_ModifyingAReadOnlyColumn_RaisesNamingTheField); that a change stays for the rest of the run is
    // assumed (docs/probes-needed.md, Feature Key).
    fn writable_columns(&self, t: &TableDef) -> &'static [u32] {
        if self.served.get(t.object as usize) == Some(&Some(Virtual::FeatureKey)) {
            &[2]
        } else {
            &[]
        }
    }

    /// Active Session keeps the rows an Insert adds (corpus:"LT RV Active Session Writes", AL Runner issue 5807).
    /// Tenant Media keeps the row of the measured Insert(false) (corpus:"LT Y48 Tenant Media Rows"/Record_Insert_TenantMediaDescriptionOnly_ReadsBack; the Record call is
    /// checked in al-vm `records/tenant_media_rows.rs`).
    fn takes_inserts(&self, t: &TableDef) -> bool {
        matches!(self.kind(t), Virtual::ActiveSession | Virtual::TenantMedia)
    }

    /// A Modify of a stored Tenant Media row is not pinned (corpus:"LT Y48 Tenant Media Rows"/Record_Insert_TenantMediaDescriptionOnly_ReadsBack makes none): only Active Session.
    fn modifies_stored_rows(&self, t: &TableDef) -> bool {
        matches!(self.kind(t), Virtual::ActiveSession)
    }

    fn write_refusal(&self, t: &TableDef) -> Option<String> {
        (self.serves(t) && self.kind(t) == Virtual::Unprovided).then(|| {
            format!(
                "platform table '{}' ({}) has no provider",
                t.name,
                self.engine().program.objects[t.object as usize].id.unwrap_or(0)
            )
        })
    }

    fn get(&self, store: &MemStore, cx: &AccessContext, t: &TableDef, pk: &[Value]) -> Result<Option<Row>, StoreError> {
        self.refuse_unsourced_key(t, pk)?;
        match self.kind(t) {
            Virtual::AggregatePermissionSet => self.aggregate(store, cx, t)?.get(t, pk),
            Virtual::MetadataPermission | Virtual::ExpandedPermission | Virtual::Permission => {
                let which = permissions::grant_table(self.kind(t));
                // A read by key names one set; the rest of the key is matched by the table.
                let filters = permissions::key_filters(t, which, pk);
                permissions::grants_mat(self, store, cx, t, which, &filters)?.get(t, pk)
            }
            // From BC 29 a read by key under any App ID finds the null-App-ID row of SUPER and
            // SECURITY (corpus:"Test Metadata Perm. Set"/MetadataPermissionSet_AppIdIsPartOfThePrimaryKey).
            Virtual::MetadataPermissionSet
                if al_version::gate_on(
                    self.engine().target.as_ref(),
                    al_version::Gate::SuperPermissionSetIgnoresAppId,
                ) && matches!(pk.get(1), Some(Value::Code(r) | Value::Text(r)) if r.eq_ignore_ascii_case("SUPER") || r.eq_ignore_ascii_case("SECURITY")) =>
            {
                let mut key = pk.to_vec();
                key[0] = Value::Guid([0; 16]);
                self.listed(t, Virtual::MetadataPermissionSet)?.get(t, &key)
            }
            Virtual::Integer => integer::get(t, pk),
            Virtual::Date => date::get(t, pk),
            Virtual::WindowsLanguage => host_tables::windows_language_get(t, pk, self.pinned_languages(t).as_deref()),
            Virtual::LicensePermission => {
                let e = self.engine();
                host_tables::license_permission_get(t, pk, self.license_cx(&e))
            }
            Virtual::EventSubscription => {
                Ok(self.with_event_stats(t, self.listed(t, Virtual::EventSubscription)?.get(t, pk)?))
            }
            Virtual::FeatureKey => {
                let listing = self.feature_key_listing(store, cx, t)?;
                feature_key::get_ignoring_case(&listing, t, pk)
            }
            Virtual::ActiveSession => self.active_session_listing(store, cx, t)?.get(t, pk),
            Virtual::TenantMedia => {
                // A Get answers for one id, so only that media's mark counts.
                if let Some(Value::Guid(id)) = pk.first() {
                    self.media.note_read(*id);
                }
                self.tenant_media_listing(store, cx, t)?.get(t, pk)
            }
            Virtual::ReportLayoutList => self.report_layout_listing(store, cx, t)?.get(t, pk),
            Virtual::Field => Ok(self
                .field_get_by_key(t, pk)?
                .map(|r| field_key_lookup::key_lookup(self, t, r, false))),
            Virtual::Media => self.media_of_id(t, pk.first())?.get(t, pk),
            k => self.listed(t, k)?.get(t, pk),
        }
    }

    fn next(&self, store: &MemStore, cx: &AccessContext, t: &TableDef, scan: &Scan) -> Result<Option<Row>, StoreError> {
        self.refuse_unsourced(t, scan.filters)?;
        if self.kind(t) == Virtual::TimeZone
            && let Some(m) = host_tables::time_zone_by_id(t, &self.ident, scan.filters)?
        {
            return m.next(t, scan);
        }
        match self.kind(t) {
            Virtual::AggregatePermissionSet => self.aggregate(store, cx, t)?.next(t, scan),
            Virtual::MetadataPermission | Virtual::ExpandedPermission | Virtual::Permission => {
                let which = permissions::grant_table(self.kind(t));
                permissions::grants_mat(self, store, cx, t, which, scan.filters)?.next(t, scan)
            }
            // The legacy table lists only assignable sets when walked, all of them when the key is named.
            Virtual::PermissionSet if !permissions::pins_the_primary_key(t, scan.filters) => {
                self.listed(t, Virtual::PermissionSetAssignable)?.next(t, scan)
            }
            Virtual::Integer => integer::next(t, scan),
            Virtual::Date => date::next(t, scan),
            Virtual::WindowsLanguage => {
                host_tables::windows_language_next(t, scan, self.pinned_languages(t).as_deref())
            }
            Virtual::LicensePermission => {
                let e = self.engine();
                host_tables::license_permission_next(t, scan, self.license_cx(&e))
            }
            Virtual::EventSubscription => {
                if let Some(m) = self.event_filtered_listing(t, scan.filters)? {
                    return m.next(t, scan);
                }
                Ok(self.with_event_stats(t, self.listed(t, Virtual::EventSubscription)?.next(t, scan)?))
            }
            Virtual::FeatureKey => self.feature_key_listing(store, cx, t)?.next(t, scan),
            Virtual::ActiveSession => self.active_session_listing(store, cx, t)?.next(t, scan),
            Virtual::TenantMedia => self.tenant_media_scan(store, cx, t)?.next(t, scan),
            Virtual::TenantMediaSet => self.tenant_media_set_rows(t, scan.filters)?.next(t, scan),
            Virtual::ReportLayoutList => self.report_layout_listing(store, cx, t)?.next(t, scan),
            // A read in key order that chooses between two controls of a page: what the chosen row serves is decided by
            // `pages::page_control_field_chosen_in_key_order`. One read by Sequence is pinned
            // (corpus:"Probe Relations Sequence"/PageControlField_Sequence_FollowsDeclarationOrderFromZero) and is served in full.
            Virtual::PageControlField if scan.key == 0 => {
                let listed = self.listed(t, Virtual::PageControlField)?;
                let mut found = listed.next(t, scan)?;
                if let Some(row) = &mut found {
                    let at = al_data::position(t, 0, row);
                    let mut chose = false;
                    for ascending in [true, false] {
                        let around = Scan {
                            key: 0,
                            filters: scan.filters,
                            ascending,
                            after: Some(&at),
                        };
                        let id_col = pos(t, 1)?;
                        chose |= listed.next(t, &around)?.is_some_and(|other| {
                            al_builtins::ops::compare(&other[id_col], &row[id_col])
                                .is_ok_and(|o| o == std::cmp::Ordering::Equal)
                        });
                    }
                    if chose {
                        pages::page_control_field_chosen_in_key_order(self, t, row);
                    }
                }
                Ok(found)
            }
            Virtual::Media => self
                .media_of_id(t, media_id_filter(t, scan.filters).as_ref())?
                .next(t, scan),
            Virtual::Field if field_key_lookup::key_scan(t, scan.filters).is_some() => self.field_key_scan(t, scan),
            k => self.listed(t, k)?.next(t, scan),
        }
    }

    fn count(
        &self,
        store: &MemStore,
        cx: &AccessContext,
        t: &TableDef,
        filters: &[FieldFilter],
    ) -> Result<usize, StoreError> {
        self.refuse_unsourced(t, filters)?;
        if self.kind(t) == Virtual::TimeZone
            && let Some(m) = host_tables::time_zone_by_id(t, &self.ident, filters)?
        {
            return m.count(t, filters);
        }
        match self.kind(t) {
            Virtual::AggregatePermissionSet => self.aggregate(store, cx, t)?.count(t, filters),
            Virtual::MetadataPermission | Virtual::ExpandedPermission | Virtual::Permission => {
                let which = permissions::grant_table(self.kind(t));
                permissions::grants_mat(self, store, cx, t, which, filters)?.count(t, filters)
            }
            Virtual::PermissionSet if !permissions::pins_the_primary_key(t, filters) => {
                self.listed(t, Virtual::PermissionSetAssignable)?.count(t, filters)
            }
            Virtual::Integer => integer::count(t, filters),
            Virtual::Date => date::count(t, filters),
            Virtual::WindowsLanguage => {
                host_tables::windows_language_count(t, filters, self.pinned_languages(t).as_deref())
            }
            Virtual::LicensePermission => {
                let e = self.engine();
                host_tables::license_permission_count(t, filters, self.license_cx(&e))
            }
            Virtual::EventSubscription => {
                if let Some(m) = self.event_filtered_listing(t, filters)? {
                    return m.count(t, filters);
                }
                self.listed(t, Virtual::EventSubscription)?.count(t, filters)
            }
            Virtual::FeatureKey => self.feature_key_listing(store, cx, t)?.count(t, filters),
            Virtual::ActiveSession => self.active_session_listing(store, cx, t)?.count(t, filters),
            Virtual::TenantMedia => self.tenant_media_scan(store, cx, t)?.count(t, filters),
            Virtual::TenantMediaSet => self.tenant_media_set_rows(t, filters)?.count(t, filters),
            Virtual::ReportLayoutList => self.report_layout_listing(store, cx, t)?.count(t, filters),
            Virtual::Media => self
                .media_of_id(t, media_id_filter(t, filters).as_ref())?
                .count(t, filters),
            k => self.listed(t, k)?.count(t, filters),
        }
    }
}

impl Providers {
    /// Media (2000000181) read by one ID. No row has the null ID: Guided Experience Impl looks up the Logo of an app whose
    /// app.json declares none by its null MediaId and finds nothing (onprem corpus:"PZ Published App Columns"
    /// Logo_GuidedExperienceSequence_OfThisAppAndMicrosoftApps, `media row=none`). The id of an app's PNG logo finds its row
    /// ([`apps::logo_media_row`], onprem corpus:"LT US App Logo"). The other rows (media AL imports, other ids) are not
    /// pinned: any other read is refused.
    fn media_of_id(&self, t: &TableDef, id: Option<&Value>) -> Result<mat::Mat, StoreError> {
        match id {
            Some(Value::Guid(g)) if *g == [0; 16] => Ok(self.mat(t, Vec::new())),
            Some(Value::Guid(g)) => {
                let Some(row) = apps::logo_media_row(self, t, *g) else {
                    return Err(refused(format!(
                        "{}: a read of an ID that is no app's logo (the rows of other media are not pinned)",
                        t.name
                    )));
                };
                Ok(self.mat(t, vec![row]))
            }
            _ => Err(refused(format!(
                "{}: only a read of one ID is pinned (the null ID finds nothing, an app's logo its row); the rows of other media are not",
                t.name
            ))),
        }
    }
}

/// The one ID a scan of Media keeps: a filter on ID with a single value that is the null ID or the id of an app's logo.
/// `None` when no filter keeps a single ID.
fn media_id_filter(t: &TableDef, filters: &[FieldFilter]) -> Option<Value> {
    let id = column(t, 1)?;
    filters
        .iter()
        .filter(|f| f.field == id && mat::single_value(&f.expr))
        .find_map(|f| mat::single_value_of(&f.expr))
}

/// A key of the Field table with what a `Get` of it answers from the full listing and from the rows of that key alone.
pub type FieldGetByKey = (
    Vec<Value>,
    Result<Option<Row>, StoreError>,
    Result<Option<Row>, StoreError>,
);

/// For a test (al-test-cli tests/platform_tables.rs): for every key of the Field listing, then for `extra` (keys the
/// listing may lack), what a `Get` answers from the listing and from the rows of that key alone ([`FieldGetByKey`]).
/// `None` when the program has no Field table or the listing is refused.
#[doc(hidden)]
pub fn field_get_by_key_pairs(engine: &Arc<Engine>, extra: &[(i32, i32)]) -> Option<Vec<FieldGetByKey>> {
    let p = Providers::new(
        engine,
        Ident::of(&al_host::Host::default()),
        Rc::default(),
        al_builtins::media::MediaStore::default(),
    );
    let oi = p.served.iter().position(|k| *k == Some(Virtual::Field))?;
    let t = engine.tables[oi].clone()?;
    let listing = p.listed(&t, Virtual::Field).ok()?;
    let mut keys: Vec<Vec<Value>> = Vec::new();
    let mut i = 0;
    while let Some(row) = listing.row_at(i) {
        keys.push(t.primary_key(row));
        i += 1;
    }
    keys.extend(extra.iter().map(|(a, b)| vec![Value::Integer(*a), Value::Integer(*b)]));
    let field_get =
        |r: Result<Option<Row>, StoreError>| r.map(|r| r.map(|r| field_key_lookup::key_lookup(&p, &t, r, false)));
    keys.into_iter()
        .map(|pk| {
            let by_listing = field_get(listing.get(&t, &pk));
            let by_key = field_get(p.mat(&t, fields::field_key_rows(&p, &t, &pk)?).get(&t, &pk));
            Some((pk, by_listing, by_key))
        })
        .collect()
}

#[cfg(test)]
mod tests {
    use super::*;

    fn engine() -> Arc<Engine> {
        Engine::new(al_ir::Program::default(), Vec::new())
    }

    fn some_def() -> TableDef {
        TableDef {
            object: 0,
            name: "T".into(),
            fields: Vec::new(),
            keys: vec![Vec::new()],
            per_company: false,
        }
    }

    fn some_mat() -> mat::Mat {
        mat::Mat::new(&some_def(), Vec::new())
    }

    #[test]
    fn engines_have_their_own_uid() {
        assert_ne!(engine().uid, engine().uid);
    }

    #[test]
    fn sessions_of_one_engine_share_a_listing_and_other_programs_do_not() {
        let shared = SharedListings::default();
        let (one, two) = (engine(), engine());
        let a = shared.listing(&one, Virtual::Field, some_mat).unwrap();
        assert!(Arc::ptr_eq(
            &a,
            &shared.listing(&one, Virtual::Field, || panic!("built twice")).unwrap()
        ));
        let other_kind = shared.listing(&one, Virtual::AllObj, some_mat).unwrap();
        assert!(!Arc::ptr_eq(&a, &other_kind));
        let other_program = shared.listing(&two, Virtual::Field, some_mat).unwrap();
        assert!(!Arc::ptr_eq(&a, &other_program));
    }

    #[test]
    fn engines_of_one_program_share_a_listing() {
        // The install baseline's engine and the tests' engine of a run are built from one program.
        let shared = SharedListings::default();
        let program = Arc::new(al_ir::Program::default());
        let (baseline, tests) = (
            Engine::new(program.clone(), Vec::new()),
            Engine::new(program, Vec::new()),
        );
        let a = shared.listing(&baseline, Virtual::Field, some_mat).unwrap();
        let b = shared
            .listing(&tests, Virtual::Field, || panic!("built again"))
            .unwrap();
        assert!(Arc::ptr_eq(&a, &b));
    }

    #[test]
    fn engines_of_one_program_for_other_targets_do_not_share() {
        // Feature Key and Language Selection follow the target.
        let shared = SharedListings::default();
        let program = Arc::new(al_ir::Program::default());
        let newest = Engine::new(program.clone(), Vec::new());
        let older = Engine::with_target(
            program,
            Vec::new(),
            Some(al_version::Target::for_bc(al_version::BcVersion::new(27, 0))),
        );
        let a = shared.listing(&newest, Virtual::FeatureKey, some_mat).unwrap();
        let b = shared.listing(&older, Virtual::FeatureKey, some_mat).unwrap();
        assert!(!Arc::ptr_eq(&a, &b));
    }

    #[test]
    fn a_program_changed_in_place_is_listed_again() {
        // `Arc::make_mut` on a program nothing else holds: its listings must not be taken for the changed one.
        let shared = SharedListings::default();
        let mut program = Arc::new(al_ir::Program::default());
        let a = shared
            .listing(&Engine::new(program.clone(), Vec::new()), Virtual::Field, some_mat)
            .unwrap();
        Arc::make_mut(&mut program).apps.clear();
        let rebuilt = std::cell::Cell::new(false);
        let b = shared
            .listing(&Engine::new(program, Vec::new()), Virtual::Field, || {
                rebuilt.set(true);
                some_mat()
            })
            .unwrap();
        assert!(rebuilt.get());
        assert!(!Arc::ptr_eq(&a, &b));
    }

    #[test]
    fn only_the_two_programs_used_last_keep_their_listings() {
        let shared = SharedListings::default();
        let (one, two, three) = (engine(), engine(), engine());
        let first = shared.listing(&one, Virtual::Field, some_mat).unwrap();
        shared.listing(&two, Virtual::Field, some_mat);
        // Program one is asked for again before a third comes.
        assert!(Arc::ptr_eq(
            &first,
            &shared
                .listing(&one, Virtual::Field, || panic!("dropped too early"))
                .unwrap()
        ));
        shared.listing(&three, Virtual::Field, some_mat);
        // Program two was used before program one was asked again, so program two is the one that went.
        let rebuilt = std::cell::Cell::new(false);
        shared.listing(&two, Virtual::Field, || {
            rebuilt.set(true);
            some_mat()
        });
        assert!(rebuilt.get(), "program two was replaced");
    }

    #[test]
    fn threads_asking_for_one_listing_build_it_once() {
        let shared = SharedListings::default();
        let e = engine();
        let builds = std::sync::atomic::AtomicUsize::new(0);
        let barrier = std::sync::Barrier::new(8);
        let got: Vec<Arc<mat::SharedMat>> = std::thread::scope(|scope| {
            let handles: Vec<_> = (0..8)
                .map(|_| {
                    scope.spawn(|| {
                        barrier.wait();
                        shared.listing(&e, Virtual::Field, || {
                            builds.fetch_add(1, std::sync::atomic::Ordering::SeqCst);
                            std::thread::sleep(std::time::Duration::from_millis(20));
                            some_mat()
                        })
                    })
                })
                .collect();
            handles.into_iter().map(|h| h.join().unwrap().unwrap()).collect()
        });
        assert_eq!(builds.load(std::sync::atomic::Ordering::SeqCst), 1);
        assert!(got.iter().all(|m| Arc::ptr_eq(m, &got[0])));
    }

    #[test]
    fn a_listing_that_holds_a_handle_is_not_shared() {
        let shared = SharedListings::default();
        let mut t = some_def();
        t.fields.push(al_data::FieldDef {
            id: 1,
            name: "F".into(),
            ty: al_builtins::value::RtType::Variant,
            stored: true,
            code_storage: Default::default(),
        });
        let with_handle = || mat::Mat::new(&t, vec![mat::Entry::ok(vec![Value::List(Default::default())])]);
        assert!(shared.listing(&engine(), Virtual::Field, with_handle).is_none());
    }

    #[test]
    fn a_listing_does_not_stop_arc_get_mut_on_its_engine() {
        // The runner sets `unseeded` on the engine after the install baseline listed tables.
        let mut a = engine();
        SHARED.listing(&a, Virtual::Field, some_mat);
        assert!(Arc::get_mut(&mut a).is_some());
    }

    #[test]
    fn what_depends_on_the_host_is_not_shared() {
        for kind in [
            Virtual::Session,
            Virtual::ActiveSession,
            Virtual::ServerInstance,
            Virtual::TimeZone,
            // Its rows hold the session's tenant id.
            Virtual::PublishedApplication,
        ] {
            assert!(!Providers::shares(kind));
        }
        for kind in [
            Virtual::Field,
            Virtual::AllObj,
            Virtual::PermissionSet,
            Virtual::PageMetadata,
        ] {
            assert!(Providers::shares(kind));
        }
    }
}
