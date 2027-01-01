//! `DotNet` calls (ADR-014). The router: registry of runtime-provided types, then the host
//! provider, then refusal. Marshalling between AL values and the host's wire values lives here
//! too.
//!
//! `DotNetConfig::renderer` is the run's report renderer (`NoRenderer` by default; ADR-040 amendment
//! 2026-11-15); `require_renderer` is `--require-report-renderer`). Entry points: `DotNetConfig`,
//! `DotNetState`, `fit`.

mod blob_stream;
mod blob_stream_position;
pub mod compression;
mod drawing;
mod exception_frames;
mod generic_dictionary;
mod generic_dictionary_more;
mod gettype;
mod graph_mock;
mod graph_query;
mod gzip_inflate;
mod gzip_read;
pub(crate) mod instream_arg;
mod invoke_exception;
mod last_error;
pub(crate) mod mock_param;
mod not_created;
mod null_value_type;
mod one_accessor;
mod pinned_exceptions;
pub mod policy;
mod pure;
mod region_text;
mod time_text;
use al_builtins::stream_borrowed::{Route, to_mains_place, write_routed};
use pure::CONSTRUCT;
mod business_chart_data;
mod image_handler;
mod key_vault;
mod permission_set_relations;
mod query_metadata;
pub mod registry;
mod rendered;
pub mod server_classes;
mod server_helpers;
mod staged_dir;
mod system_environment;
mod xml_errors;
mod zip_blob_writes;
pub(crate) use zip_blob_writes::{note_element_stream, unstamp_out_stream};
mod zip_entry_streams;
mod zone_rules;

use crate::{Frame, Session};
use al_builtins::describe::Describe;
use al_builtins::native::{Signal, unsupported};
use al_builtins::ops;
use al_builtins::stream::BlobRef;

/// A file path and the stream it names, when a call opened or saved one.
type PathBlob = Option<(String, BlobRef)>;
use al_builtins::value::{DotNetKind, DotNetObject, LibraryValue, RtType, Value};
use al_host::dotnet::{
    DotNetArg, DotNetFailure, DotNetHandle, DotNetHost, DotNetReply, DotNetSession, DotNetSessionConfig, DotNetTarget,
    DotNetType, DotNetValue,
};
use al_ir as ir;
use policy::{Access, Policy};
use registry::{MemberKind, Pin, Registry, RegistryMember};
use rust_decimal::Decimal;
use std::cell::RefCell;
use std::collections::HashMap;
use std::rc::Rc;
use std::sync::Arc;

/// Marks a refusal that comes from the machine, not from the code under test: no .NET host, no
/// runtime, wrong major version, sidecar not built. The runner counts a baseline case refused
/// this way as skipped, not as a regression (ADR-014 section 11).
pub const UNAVAILABLE: &str = "dotnet-unavailable";

/// What the engine needs to serve `DotNet` calls. Shared by every session.
#[derive(Clone)]
pub struct DotNetConfig {
    pub host: Arc<dyn DotNetHost>,
    pub registry: Arc<Registry>,
    pub policy: Arc<Policy>,
    /// BC's own Word merger and document converter (ADR-040 amendments 2026-11-13b and 2026-11-15), run by a front end;
    /// `NoRenderer` when the run has none. Which saves ask it is `crate::report_render`'s gate.
    pub renderer: Arc<dyn al_host::render::ReportRenderer>,
    /// `--require-report-renderer`: a save whose real output needs `renderer` refuses when it is unavailable, instead of
    /// keeping the output it has without one.
    pub require_renderer: bool,
}

impl Default for DotNetConfig {
    fn default() -> Self {
        DotNetConfig {
            host: Arc::new(al_host::dotnet::NoDotNet),
            registry: Arc::new(Registry::builtin()),
            policy: Arc::new(Policy::builtin()),
            renderer: Arc::new(al_host::render::NoRenderer),
            require_renderer: false,
        }
    }
}

// The registry holds fn pointers and strings, the policy strings, the host is `Send + Sync`.
const _: fn() = || {
    fn assert_send_sync<T: Send + Sync>() {}
    assert_send_sync::<DotNetConfig>();
};

/// The AL stream behind a host write bridge, and its Blob's [`al_builtins::stream::BlobBuf::content_edits`] when the bridge was made
/// or a reply last wrote into it: an AL write, `Clear`, `CreateOutStream` or `Import` of the Blob since then changes the count.
/// `fresh`: the bridge started with the bytes of a Blob `CreateOutStream` made the stream on (`zip_blob_writes`);
/// `origin_empty`: the Blob held no bytes when the bridge was made; `temp_record`: `CreateOutStream` opened the stream on a
/// Blob field of a temporary record (`zip_blob_writes::opened_on_temp_record`); `of_no_row`: no read or Insert gave the
/// record the Blob, when the bridge was made (`zip_blob_writes::of_no_row`; a later Clear in place resets those flags);
/// `update4_utf8`: the bridge is argument 0 of `ZipArchive(OutStream, Update, false, Encoding.UTF8)`
/// (`zip_blob_writes::fresh_update_ctor`); `opened_at`: the stamp of the AL OutStream it was made from (which
/// `Blob.CreateOutStream` made it, `LibraryValue::OutStream`), and `cell` that stream, whose stamp a copy made later drops
/// (`zip_blob_writes::still_stamped`). Weak: the bridge must not count as a holder of the stream.
struct Bridge {
    blob: BlobRef,
    edits: u32,
    fresh: bool,
    origin_empty: bool,
    temp_record: bool,
    of_no_row: bool,
    update4_utf8: bool,
    opened_at: Option<u32>,
    cell: std::rc::Weak<RefCell<LibraryValue>>,
}

impl Bridge {
    fn new(out: &BookOut, fresh: bool, update4_utf8: bool) -> Self {
        let BookOut {
            blob,
            temp_record,
            opened_at,
            cell,
            ..
        } = out;
        Bridge {
            blob: blob.clone(),
            edits: blob.borrow().content_edits,
            fresh,
            origin_empty: blob.borrow().bytes.is_empty(),
            temp_record: *temp_record,
            of_no_row: zip_blob_writes::of_no_row(&blob.borrow()),
            update4_utf8,
            opened_at: *opened_at,
            cell: Rc::downgrade(cell),
        }
    }

    /// Bytes .NET appended through the bridge, written into the Blob. The stamp follows them only when AL did not change the
    /// Blob since the bridge took it: else a later rewrite would see the AL change as the bridge's own (al-runner issue 9291).
    fn append(&mut self, bytes: &[u8]) -> Result<(), Signal> {
        let unchanged = self.blob.borrow().content_edits == self.edits;
        al_builtins::stream_copy_cut::used(&self.blob, self.opened_at);
        write_routed(&self.blob, bytes, Route::Unmeasured)?;
        if unchanged {
            self.edits = self.blob.borrow().content_edits;
        }
        Ok(())
    }

    /// The whole content .NET rewrote, as the Blob's bytes; the caller checked that the Blob still held the bridge's bytes.
    fn replace(&mut self, bytes: &[u8]) {
        al_builtins::stream_copy_cut::used(&self.blob, self.opened_at);
        al_builtins::stream_line_breaks::replace_bytes(&self.blob, bytes);
        self.edits = self.blob.borrow().content_edits;
    }
}

/// A session's .NET side: the host session (opened at the first call that reaches the host),
/// the queue of dropped handles, and the AL streams behind the host's write bridges.
#[derive(Default)]
pub struct DotNetState {
    session: Option<Box<dyn DotNetSession>>,
    release: Rc<RefCell<Vec<DotNetHandle>>>,
    /// `availability()` of the host, asked once per session.
    available: Option<Result<(), String>>,
    bridges: HashMap<u64, Bridge>,
    /// The newest .NET write through a bridge, per Blob (`zip_blob_writes`, keyed by `zip_blob_writes::blob_key`).
    net_writes: HashMap<usize, zip_blob_writes::NetWrite>,
    /// The OutStreams read from an array element (`zip_blob_writes::note_element_stream`).
    element_streams: zip_blob_writes::ElementStreams,
    /// ADR-056: the workbook writers `WorkbookWriter.Create(fileName)` made, by handle: the file and the AL stream the writer
    /// writes into instead. `Close` makes the bytes the file.
    open_workbooks: HashMap<DotNetHandle, (String, BlobRef)>,
    /// The workbook writers of `open_workbooks` whose `Close` or `Dispose` ran, and the worksheet writers each handed out while
    /// open (worksheet -> workbook): a `Clear` of either then only unassigns the variable (`clear_is_inert`).
    closed_workbooks: std::collections::HashSet<DotNetHandle>,
    worksheets: HashMap<DotNetHandle, DotNetHandle>,
    /// The workbook readers `WorkbookReader.Open` made, and the worksheet readers they handed out (worksheet -> workbook):
    /// a `Clear` of either only unassigns the variable (`clear_is_inert`).
    workbook_readers: std::collections::HashSet<DotNetHandle>,
    worksheet_readers: HashMap<DotNetHandle, DotNetHandle>,
    /// Objects a `Clear` unassigned under those assumptions: another variable may still hold one, and whether the Clear
    /// disposed it is not pinned, so a later member call on it is refused.
    cleared: std::collections::HashSet<DotNetHandle>,
    /// The streams `ZipArchiveEntry.Open()` returned that are still open (`zip_entry_streams`).
    entry_streams: std::collections::HashSet<DotNetHandle>,
    /// `DotNetSite::result_ty` of the call `dotnet_apply` is about to make (taken at its start).
    pub(crate) result_ty: Option<usize>,
    /// Bit `i` set: argument `i` of the call `dotnet_apply` is about to make is a DateTime parameter (`zone_rules.rs`
    /// `al_datetime_args`; taken at its start).
    pub(crate) al_datetime_args: u64,
    /// Set by `finish_call` just before a call, taken by the callee's frame (`mock_param.rs`, `Frame::direct_dotnet`).
    pub(crate) next_direct_params: mock_param::DirectParams,
    /// How many assignments to a by-value `MockGraphQuery` parameter ran. Only two readings around one call are compared
    /// (`mock_param.rs`, `mock_assigned_then_failed`).
    pub(crate) mock_param_assigns: u64,
    /// How many MockGraphQuery objects the session built. While it is 0 the watch of a mock parameter's global does nothing
    /// (`interp.rs` `alias_access`): every such variable is empty, as on main, which builds none.
    pub(crate) mocks_made: u64,
    /// How many running event raises were handed a shared mock parameter (`mock_param.rs`, `refuse_shared`).
    pub(crate) shared_in_event: u32,
    /// The last .NET result was a null `string` (ADR-024). Set by the reply of a host call and
    /// cleared at the start of every `DotNet` member, so a settle step that runs right after
    /// the member reads the declared type of the null it got.
    null_string: bool,
    /// What the last `DotNet` member read of the in-memory Graph's SkuInfo, for the step right after it
    /// (`graph_mock::SkuRead`); cleared at the start of every `DotNet` member and `foreach` step and by
    /// `clear_null_string`, which clears `checked_store` (the settled value goes into a slot that checks its length) too.
    pub(crate) sku_read: Option<graph_mock::SkuRead>,
    pub(crate) checked_store: bool,
    /// The generator behind `PasswordGenerator.GeneratePassword` (`server_helpers`), with the clock key of the test method
    /// it was seeded for: each test method starts its own sequence, apart from AL's `Random`.
    pub(crate) password_rng: Option<(u64, al_host::random::NetRandom)>,
    /// The calls of AL code that reached the host, other than the members that touch no lasting resource
    /// ([`member_kept_at_stop`], ADR-079 amendment 1): what such a call did to the host's own
    /// state, its statics included, is not seen. Counted at the one member path (`dotnet_apply`). The other host paths
    /// are not counted, each because it acts on an instance that dies with the code that made it, or only reads: the
    /// runner's own fixed-member calls (GetType, Convert, MemoryStream, `Regex.Split`, formatting), `foreach`
    /// enumeration (`host_call`: GetEnumerator, MoveNext, Current on the enumerated instance), CopyStream to and from a
    /// .NET stream (`copy_stream_with_dotnet`: write into and read from the stream instance), `GZipStream.Read` and
    /// `CopyTo(MemoryStream)` (`gzip_read.rs`: write into the array or stream instance), the Dispose of a temporary
    /// entry stream (`zip_entry_streams.rs` `close_entry_stream`), `host_static_call` (a registry member that builds a
    /// value, such as `NavTenantSettingsHelper.GetPlatformVersion`), and `DateTimeOffset.Now|UtcNow` (a constructor
    /// from the host clock). A new host path is decided here.
    host_calls: u64,
    /// The region whose culture the host was last told to use (`Session::dotnet_ready`).
    host_region: Option<&'static str>,
}

impl DotNetState {
    /// Holds what a new session holds (`install_left.rs`): no host session started and nothing noted. Every field is
    /// named: a new one does not compile here until it is decided.
    pub(crate) fn as_new(&self) -> bool {
        let DotNetState {
            session,
            release,
            available,
            bridges,
            net_writes,
            element_streams,
            open_workbooks,
            closed_workbooks,
            worksheets,
            workbook_readers,
            worksheet_readers,
            cleared,
            entry_streams,
            result_ty,
            al_datetime_args,
            next_direct_params,
            mock_param_assigns: _,
            mocks_made: _,
            shared_in_event: _,
            null_string,
            // Read only right after the `DotNet` member that set it, which clears it first.
            sku_read: _,
            checked_store: _,
            password_rng,
            host_calls,
            host_region,
        } = self;
        session.is_none()
            && release.borrow().is_empty()
            && available.is_none()
            && bridges.is_empty()
            && net_writes.is_empty()
            // A list of gone cells answers as an empty one.
            && element_streams.all_gone()
            && open_workbooks.is_empty()
            && closed_workbooks.is_empty()
            && worksheets.is_empty()
            && workbook_readers.is_empty()
            && worksheet_readers.is_empty()
            && cleared.is_empty()
            && entry_streams.is_empty()
            && result_ty.is_none()
            && *al_datetime_args == 0
            && next_direct_params.is_none()
            && !null_string
            && password_rng.is_none()
            && *host_calls == 0
            && host_region.is_none()
    }

    /// Its form for the stop of install code (`stop_left.rs`): what a later call can still reach. A call that reached
    /// the host counts, so a stop that made one differs. Left out: the host session and its availability (opened and
    /// asked once, by the first call; nothing AL reads), the handles dropped since the last call (`release`: their
    /// variables are gone), bridges whose stream every holder dropped, and the three fields one call sets and the next
    /// takes (`result_ty`, `al_datetime_args`, `null_string`).
    pub(crate) fn stop_form(&self) -> String {
        let DotNetState {
            session: _,
            release,
            available: _,
            bridges,
            net_writes,
            element_streams,
            open_workbooks,
            closed_workbooks,
            worksheets,
            workbook_readers,
            worksheet_readers,
            cleared,
            entry_streams,
            result_ty: _,
            al_datetime_args: _,
            next_direct_params: _,
            mock_param_assigns: _,
            mocks_made: _,
            shared_in_event: _,
            null_string: _,
            sku_read: _,
            checked_store: _,
            password_rng,
            host_calls,
            // Told again before the next call that needs another one.
            host_region: _,
        } = self;
        let released = release.borrow();
        let kept = |handles: &mut dyn Iterator<Item = (DotNetHandle, Option<DotNetHandle>)>| {
            let mut kept: Vec<_> = handles.filter(|(h, _)| !released.contains(h)).collect();
            kept.sort_unstable();
            kept
        };
        // Bridge ids are not handles: only the bridge's stream decides whether code still reaches it.
        let mut live_bridges: Vec<_> = (bridges.iter().filter(|(_, b)| b.cell.strong_count() > 0))
            .map(|(id, _)| id)
            .collect();
        live_bridges.sort_unstable();
        let mut written: Vec<_> = net_writes.keys().collect();
        written.sort_unstable();
        let sets = [
            kept(&mut open_workbooks.keys().map(|h| (*h, None))),
            kept(&mut closed_workbooks.iter().map(|h| (*h, None))),
            kept(&mut worksheets.iter().map(|(h, w)| (*h, Some(*w)))),
            kept(&mut workbook_readers.iter().map(|h| (*h, None))),
            kept(&mut worksheet_readers.iter().map(|(h, w)| (*h, Some(*w)))),
            kept(&mut cleared.iter().map(|h| (*h, None))),
            kept(&mut entry_streams.iter().map(|h| (*h, None))),
        ];
        let content = crate::state_render::content;
        format!(
            "{host_calls} {} {} {} {} {}",
            content(&live_bridges),
            content(&written),
            element_streams.all_gone(),
            content(&sets),
            content(password_rng)
        )
    }

    pub(crate) fn clear_null_string(&mut self) {
        self.null_string = false;
        self.sku_read = None;
        self.checked_store = false;
    }

    /// Hands dropped handles to the host. Called before every call and when the session closes.
    fn flush(&mut self) {
        let dropped: Vec<DotNetHandle> = std::mem::take(&mut *self.release.borrow_mut());
        if !dropped.is_empty() {
            if let Some(s) = &mut self.session {
                s.release(&dropped);
            }
        }
    }
}

impl Drop for DotNetState {
    fn drop(&mut self) {
        self.flush();
        if let Some(s) = self.session.take() {
            s.close();
        }
    }
}

/// What a call is made on, after looking at the receiver value.
enum Target {
    /// A static member (or a constructor) of the declared type.
    Static(DotNetType),
    /// An object the host holds.
    Host(DotNetHandle, String),
    /// An object the registry created.
    Internal(Rc<DotNetObject>, String),
    /// A primitive the variable holds, with the CLR type its kind boxes to (ADR-024).
    Boxed(DotNetValue, String),
}

/// Streams passed in one call, kept so the reply's effects can be applied.
#[derive(Default)]
struct StreamBook {
    /// The InStream arguments: argument position, the stream, and where the bytes sent start in it (what .NET reports as
    /// consumed counts from there).
    ins: Vec<(usize, Rc<RefCell<LibraryValue>>, usize)>,
    outs: Vec<BookOut>,
    /// The call may seed a bridge from a fresh `CreateOutStream` (`zip_blob_writes::fresh_update_ctor`), and the arguments it did.
    fresh_ok: bool,
    fresh: Vec<usize>,
    /// The call is `ZipArchive(OutStream, Update, false, Encoding.UTF8)` (`fresh_ok` with four arguments).
    update4_utf8: bool,
}

/// An OutStream argument of a call: its position, its Blob, whether the stream was opened on a temporary record, its stamp
/// and its cell.
struct BookOut {
    arg: usize,
    blob: BlobRef,
    temp_record: bool,
    opened_at: Option<u32>,
    cell: Rc<RefCell<LibraryValue>>,
}

impl StreamBook {
    /// The empty book of one call, with `fresh_ok` and `update4_utf8` read from the call (`zip_blob_writes::fresh_update_ctor`).
    fn for_call(clr_type: &str, construct: bool, values: &[Value]) -> Self {
        let fresh_ok = zip_blob_writes::fresh_update_ctor(clr_type, construct, values);
        StreamBook {
            fresh_ok,
            update4_utf8: fresh_ok && values.len() == 4,
            ..StreamBook::default()
        }
    }
}

/// What a `var` parameter gets in place of a `[RunOnClient]` variable (`ir::DotNetOp::ClientNull`).
fn run_on_client_null() -> Value {
    Value::DotNet(Rc::new(DotNetObject::new(DotNetKind::Internal {
        type_name: al_builtins::dotnet_sigs::RUN_ON_CLIENT_NULL.into(),
        state: RefCell::new(Vec::new()),
    })))
}

fn is_run_on_client_null(v: &Value) -> bool {
    matches!(v, Value::DotNet(o) if matches!(&o.kind, DotNetKind::Internal { type_name, .. }
        if type_name == al_builtins::dotnet_sigs::RUN_ON_CLIENT_NULL))
}

/// A member of a `var` parameter that stands for a `[RunOnClient]` variable: the call runs on the client, and a test session
/// has none. The lowering answers the same members of the variable itself (al-sema lower/dotnet.rs `dotnet_member`), and also
/// `Tour.IsAvailable()` for the declarations of `run-on-client-tour-is-available`, which through a `var` parameter is not measured.
fn run_on_client_call(kind: MemberKind, member: &str, clr_type: Option<&str>, args: &[Value]) -> Result<Value, Signal> {
    if kind == MemberKind::Call
        && args.is_empty()
        && member.eq_ignore_ascii_case("IsAvailable")
        && clr_type.is_some_and(al_builtins::dotnet_sigs::is_client_capability)
    {
        // onprem-dotnet/lt-bg-runonclient/BgRunOnClient.al:99-120 (the seven types) and :244-280 (the Camera page's provider).
        return Ok(Value::Boolean(false));
    }
    if kind == MemberKind::Call && al_builtins::dotnet_sigs::run_on_client_fails(member) {
        // Create() through the `var` parameter (corpus master 92fdde19, BgRunOnClient.al:282-302,
        // Y16_RunOnClient_CreateThroughVarParameter).
        return al_builtins::native::raise(
            al_builtins::dotnet_sigs::DOTNET_FROM_AL_NOT_SUPPORTED_TEXT,
            al_builtins::dotnet_sigs::DOTNET_FROM_AL_NOT_SUPPORTED_CODE,
        );
    }
    unsupported(format!(
        "DotNet member '{member}' of a [RunOnClient] variable passed by var (not pinned)"
    ))
}

impl Session {
    /// `Target := recv` where the target may be a `[RunOnClient]` variable (`ir::DotNetOp::ClientAssign`): `args` is empty when
    /// the target is one, else it holds the target's value. A service-tier object cannot go to the client: the error names
    /// the object's assembly with the .NET runtime of the BC major (corpus master 92fdde19,
    /// onprem-dotnet/lt-bg-runonclient/BgRunOnClient.al:393-452, Y16_RunOnClient_AssignBetweenClientAndServerVariables). Only
    /// System.Text.StringBuilder is pinned; any other value is refused.
    fn run_on_client_assign(&mut self, recv: Value, args: &[Value]) -> Result<Value, Signal> {
        if args.first().is_some_and(|t| !is_run_on_client_null(t)) {
            return Ok(recv);
        }
        if let Value::DotNet(o) = &recv
            && let DotNetKind::Host { clr_type, .. } = &o.kind
            && clr_type == "System.Text.StringBuilder"
        {
            let version = if self.has(al_version::Gate::DotNetRuntime10From29) {
                "10.0.0.0"
            } else {
                "8.0.0.0"
            };
            return al_builtins::native::raise(
                format!(
                    "Cannot serialize an instance of the following .NET Framework object: assembly System.Private.CoreLib, \
                     Version={version}, Culture=neutral, PublicKeyToken=7cec85d7bea7798e, type {clr_type}."
                ),
                "DotNetCreate",
            );
        }
        unsupported(format!(
            "an assignment of {} to a [RunOnClient] variable (not pinned)",
            recv.describe()
        ))
    }
}

const TICKS_PER_MS: i64 = 10_000;
const TICKS_PER_DAY: i64 = 864_000_000_000;

impl Session {
    /// A DotNet operation on evaluated operands (the bytecode's `DotNet` instruction).
    /// What a DotNet member `member` of kind `kind` is called on: the declared type for a constructor and a static member, else
    /// the object or the boxed primitive `recv` holds (see `dotnet_apply`).
    fn dotnet_target(
        &mut self,
        kind: MemberKind,
        recv: &Value,
        decl: Option<&DotNetType>,
        member: &str,
    ) -> Result<Target, Signal> {
        Ok(match (kind, recv) {
            (MemberKind::Construct, _) => match decl {
                Some(d) => Target::Static(d.clone()),
                None => return unsupported("DotNet constructor without a declared type"),
            },
            (_, Value::DotNet(o)) => match &o.kind {
                DotNetKind::Host { handle, clr_type } => Target::Host(*handle, clr_type.clone()),
                DotNetKind::Internal { type_name, .. } => Target::Internal(o.clone(), type_name.clone()),
                // An enum value is boxed for the call, as a primitive is: its members (`Equals`, `ToString`,
                // the static members of its type) are .NET's
                // (corpus:"LT XmlNodeType Equals", corpus:"LT XmlNodeType Format").
                DotNetKind::Enum {
                    clr_type,
                    name,
                    ordinal,
                } => Target::Boxed(
                    DotNetValue::Enum {
                        ty: clr_type.clone(),
                        name: name.clone(),
                        ordinal: *ordinal,
                    },
                    clr_type.clone(),
                ),
            },
            (_, Value::Null) => match decl {
                Some(d) => Target::Static(d.clone()),
                None => {
                    return unsupported(format!(
                        "DotNet member '{member}' on an unassigned DotNet value (the error BC raises is not pinned)"
                    ));
                }
            },
            // A primitive the variable holds (a `DotNet DateTime` that got a `DateTime`): the host boxes
            // it for the call (ADR-024).
            (_, other) => match boxed_clr_type(other) {
                Some(t) => {
                    let wire = self
                        .value_to_wire(other, 0, &mut StreamBook::default())
                        .map_err(|e| prefix(e, t))?;
                    Target::Boxed(wire, t.to_string())
                }
                None => return unsupported(format!("DotNet member '{member}' on {}", other.describe())),
            },
        })
    }

    pub(crate) fn dotnet_apply(
        &mut self,
        ty: Option<usize>,
        recv: Value,
        mut values: Vec<Value>,
        places: Vec<Option<ir::Place>>,
        op: &ir::DotNetOp,
        f: &mut Frame,
    ) -> Result<Value, Signal> {
        // Both are set for this call only (`exec/run.rs`): taken before any early return, so no later call reads them.
        let result_ty = self.dotnet.result_ty.take();
        let al_datetime_args = std::mem::take(&mut self.dotnet.al_datetime_args);
        // `[RunOnClient]` bookkeeping, not a .NET call: it leaves the null-string flag of the value it passes on.
        match op {
            ir::DotNetOp::ClientNull => return Ok(run_on_client_null()),
            ir::DotNetOp::ClientAssign | ir::DotNetOp::MockParamAssign => {
                return self.assign_reference(op, recv, &values, &places, f);
            }
            ir::DotNetOp::ClientCall(why) => return unsupported(why.clone()),
            _ => {}
        }
        self.note_dotnet();
        self.dotnet.null_string = false;
        let null_units = self.dotnet.sku_read.take() == Some(graph_mock::SkuRead::NullUnits);
        let declared = |i: usize| {
            let d = &self.engine.program.dotnet_types[i];
            DotNetType {
                assembly: d.assembly.clone(),
                version: d.version.clone(),
                culture: d.culture.clone(),
                public_key_token: d.public_key_token.clone(),
                name: d.type_name.clone(),
            }
        };
        let decl = ty.map(declared);
        let result_decl = result_ty.map(declared);
        let (kind, member) = match op {
            ir::DotNetOp::ClientNull
            | ir::DotNetOp::ClientAssign
            | ir::DotNetOp::MockParamAssign
            | ir::DotNetOp::ClientCall(_) => {
                unreachable!("answered above")
            }
            ir::DotNetOp::Construct => (
                MemberKind::Construct,
                decl.as_ref().map_or(String::new(), |d| d.name.clone()),
            ),
            ir::DotNetOp::Call(n) => (MemberKind::Call, n.clone()),
            ir::DotNetOp::Get(n) => (MemberKind::Get, n.clone()),
            ir::DotNetOp::Set(n) => (MemberKind::Set, n.clone()),
        };
        if is_run_on_client_null(&recv) {
            return run_on_client_call(kind, &member, decl.as_ref().map(|d| d.name.as_str()), &values);
        }
        if let Value::DotNet(o) = &recv
            && let DotNetKind::Host { handle, .. } = &o.kind
            && self.dotnet.cleared.contains(handle)
        {
            return unsupported(format!(
                "DotNet {member}: the object was cleared through another variable; whether that Clear disposed it is not pinned"
            ));
        }
        // A null LicenseUnitsInfo is pinned only as the chain `Sku.PrepaidUnits().Enabled()`, which has no declared
        // receiver type; a variable that holds the null stays refused.
        let null_ty = match &decl {
            Some(d) => Some(d.name.as_str()).filter(|n| *n != al_builtins::dotnet_sigs::LICENSE_UNITS_INFO),
            None => null_units.then_some(al_builtins::dotnet_sigs::LICENSE_UNITS_INFO),
        };
        if let (Value::Null, Some(ty)) = (&recv, null_ty)
            && let Some(r) = self.not_created(kind, &member, values.is_empty(), ty, f)
        {
            return r;
        }
        let target = self.dotnet_target(kind, &recv, decl.as_ref(), &member)?;
        let clr_type = match &target {
            Target::Static(d) => d.name.clone(),
            Target::Host(_, t) | Target::Internal(_, t) | Target::Boxed(_, t) => t.clone(),
        };
        let shown = if kind == MemberKind::Construct {
            format!("new {clr_type}")
        } else {
            format!("{clr_type}.{member}")
        };
        let stop_member = (kind != MemberKind::Construct).then_some(member.as_str());
        self.null_value_type_args(kind, &clr_type, &member, &mut values, &places, f)?;

        // 1. The registry: a registered type is served here for all its members.
        let engine = self.engine.clone();
        if let Some(rt) = engine.dotnet.registry.get(&clr_type) {
            let served =
                |m: &&RegistryMember| !matches!(m.pin, Pin::MeasuredServer(_)) || self.measured_server().is_some();
            let Some(m) = rt.member(&member, kind).filter(served) else {
                return unsupported(format!(
                    "DotNet {shown}: a member the runtime does not implement for a registry type (never forwarded to .NET, ADR-014 section 1)"
                ));
            };
            let this = match &target {
                Target::Internal(o, _) => Some(o),
                _ => None,
            };
            if let Some(call_ref) = m.call_ref {
                let result = call_ref(self, this, &mut values)?;
                self.write_back_registry_args(&places, &values, &shown, f)?;
                return Ok(result);
            }
            return (m.call)(self, this, &values);
        }

        // 1b. The clock members of DateTime and DateTimeOffset read the host clock, the one
        // `CurrentDateTime` reads, so a run is deterministic under a fixed clock (owner decision
        // 2026-10-14, docs/owner-review.md). Not a registry type: no .NET needed for DateTime.
        if let (Target::Static(d), true) = (&target, matches!(kind, MemberKind::Get | MemberKind::Call)) {
            if values.is_empty() {
                if let Some(r) = self.host_clock_member(d, &member, &shown, f) {
                    return r;
                }
            }
        }
        // The DateTime conversions whose answer no kind changes while the zone is UTC (`zone_rules.rs`).
        if let Some(v) = Self::datetime_utc_zone_member(&target, kind, &member, &values) {
            return Ok(v);
        }

        // 1c. A folder AL Runner staged itself for the company build (the DemoTool's resources): Create Getting Started
        // Data lists `TemporaryPath() + '..\WalkMeTour'` through File Management.GetServerDirectoryFilesList. Which
        // files the folder holds is a detail of the host's set-up that no test sees, so the listing is answered from the
        // staged folder, as Windows BC answers it (windows-check-results 2026-10-22 QX item 14: the files, without case,
        // in name order). Every other folder stays refused by the policy below.
        if let (Target::Static(d), MemberKind::Call, [Value::Text(p) | Value::Code(p)]) =
            (&target, kind, values.as_slice())
            && d.name.eq_ignore_ascii_case("System.IO.Directory")
            && member.eq_ignore_ascii_case("GetFiles")
            && let Some(files) = self.host.files.staged_folder_files(p)
        {
            return self.staged_file_array(files, &shown);
        }
        // A folder AL code created in the company build's temporary folder: Config. XML Exchange.UpdateConfigPackageMediaSet
        // (ConfigXMLExchange.Codeunit.al:1505-1522) lists the Media folder MediaSet.ExportFile wrote into. Windows BC 29.0
        // lists those files, full path with no extension (windows-check-results 2026-10-23 RJ item B; corpus
        // tests/al-language-onprem/streams/media/MediaFiles.al:776, RJ_MediaSet_ExportFile_ConfigPackageShape, cu 61286); the Linux
        // image listed none (bc-linux issue 181). Windows BC 29.0 lists in name order without case, never in creation order
        // (windows-check-results 2026-10-23 listing order, cu 61287 LO_ListingOrder), pinned on every major since corpus bump 62
        // (corpus:"LT S Media Files" RJ_GetServerDirectoryFilesList_ListingOrder). The join with `/` differs
        // from BC's backslash (see the assumption), so the listing still marks it. An empty folder is refused (not measured).
        if let (Target::Static(d), MemberKind::Call, [Value::Text(p) | Value::Code(p)]) =
            (&target, kind, values.as_slice())
            && d.name.eq_ignore_ascii_case("System.IO.Directory")
            && member.eq_ignore_ascii_case("GetFiles")
            && let Some(listed) = self.host.files.temp_folder_files(p)
        {
            if listed.is_empty() {
                return unsupported(format!(
                    "DotNet {shown}: an empty folder of the company build's temporary folder (not measured on real BC)"
                ));
            }
            al_builtins::assumptions::assume(al_builtins::assumptions::Assumption::CompanyBuildFolderListingNameOrder);
            return self.staged_file_array(listed, &shown);
        }

        // 1d. The company build's temporary folder (owner rule 2026-10-22: folder access only inside the company build).
        // Microsoft's DemoTool exports its RapidStart packages there through File Management (ServerDirectoryExists,
        // ServerCreateDirectory, ServerRemoveDirectory, DeleteServerFile): static System.IO.Directory and System.IO.File
        // calls, answered by the company build's file system as real BC answers them (tests/al-language-onprem-dotnet/
        // dotnet/dotnet/QxDotNetDemoShapes.al:265-346). Only that file system serves any path; elsewhere the policy below
        // refuses them.
        if let (Target::Static(d), MemberKind::Call) = (&target, kind)
            && let Some(r) = self.temp_folder_call(&d.name, &member, &values, &shown)
        {
            return r;
        }
        // XmlDocument.Save of a file there: .NET saves into an AL stream, and the bytes become the file
        // (corpus:"LT QX DotNet Demo Shapes"/RD_ServerTempFileName_XmlSave_Compress: what Save writes; Config. XML Exchange.ExportPackageXML).
        let mut save_to = None;
        let mut open_workbook = None;
        if let (Target::Host(..), MemberKind::Call, [Value::Text(p) | Value::Code(p)]) =
            (&target, kind, values.as_slice())
            && clr_type.eq_ignore_ascii_case("System.Xml.XmlDocument")
            && member.eq_ignore_ascii_case("Save")
            && self.host.files.serves_path(p)
        {
            let blob = al_builtins::stream::new_blob();
            save_to = Some((p.to_string(), blob.clone()));
            let out = LibraryValue::out_stream(blob, al_builtins::stream::Encoding::default());
            let out = std::rc::Rc::new(std::cell::RefCell::new(out));
            values[0] = Value::Library(al_builtins::library_kind::LibraryKind::OutStream, out);
        }

        // ADR-056: outside the company build, .NET reads and writes files only in the session's in-memory file system.
        // XmlDocument.Save and Load of a file there go through an AL stream; any other member that opens a file by its
        // path would reach the real disk through the helper and is refused.
        if !self.company_build
            && save_to.is_none()
            && let [Value::Text(p) | Value::Code(p), ..] = values.as_slice()
            && opens_file_by_path(&clr_type, &member, kind)
        {
            let p = p.to_string();
            let saved = (&mut save_to, &mut open_workbook);
            if let Err(why) = self.in_memory_file_argument(&clr_type, &member, &p, &mut values, saved) {
                return unsupported(format!("DotNet {shown}: {why} (ADR-056)"));
            }
        }

        // 2. The host provider, after the policy (ADR-014 section 8).
        if let Err(why) = self.policy_check(&engine.dotnet.policy, &target, &clr_type, &member, kind, &values) {
            return unsupported(format!("DotNet {shown}: {why}"));
        }
        if matches!(target, Target::Internal(..)) {
            return unsupported(format!(
                "DotNet {shown}: a runtime object whose type is no longer registered"
            ));
        }

        // Marshal before the session is borrowed.
        let mut book = StreamBook::for_call(&clr_type, kind == MemberKind::Construct, &values);
        let mut wire = Vec::with_capacity(values.len());
        for (i, v) in values.iter().enumerate() {
            wire.push(DotNetArg {
                value: self.value_to_wire(v, i, &mut book).map_err(|e| prefix(e, &shown))?,
                by_ref: places[i].is_some(),
            });
        }
        if let Err(why) = Self::datetime_kind_member(&target, &member, &values)
            .and_then(|()| self.zone_datetime_kind(&target, &clr_type, &member, &values, al_datetime_args, &mut wire))
        {
            return unsupported(format!("DotNet {shown}: {why}"));
        }
        self.dotnet_ready(
            &clr_type,
            if kind == MemberKind::Construct {
                CONSTRUCT
            } else {
                &member
            },
        )?;
        if !member_kept_at_stop(&clr_type, stop_member, values.len()) {
            self.dotnet.host_calls += 1;
        }
        let walk = one_accessor::permitted(&clr_type, decl.as_ref().map(|d| d.name.as_str()), &member);
        let dn = &mut self.dotnet;
        let session = dn.session.as_mut().expect("opened by dotnet_ready");
        session.permit_walk(walk);
        let reply = match (kind, &target) {
            (MemberKind::Construct, Target::Static(d)) => session.construct(d, wire),
            (MemberKind::Set, _) => {
                let value = wire.into_iter().next().map(|a| a.value).unwrap_or(DotNetValue::Null);
                session.set_property(host_target(&target), &member, value)
            }
            (MemberKind::Get, _) => session.get_property(host_target(&target), &member),
            (_, _) => {
                let again = result_decl.as_ref().map(|_| wire.clone());
                let first = session.invoke(host_target(&target), &member, wire);
                match (first, again) {
                    // A method that is generic only, whose one type parameter is its return type (OpenXml's
                    // `T WorkbookReader.GetWorksheetByName<T>(string)`, Excel Buffer.OpenBookStream): closed over the declared
                    // type of the DotNet variable the result is stored into. The method converts its result to T, so on real BC
                    // only that type works (assumption dotnet-generic-result-type).
                    (Err(DotNetFailure::Refused(why)), Some(wire)) if why.contains("is generic only") => {
                        al_builtins::assumptions::assume(al_builtins::assumptions::Assumption::DotNetGenericResultType);
                        let g = result_decl.as_ref().expect("cloned only with a result type");
                        session.invoke_generic(host_target(&target), &member, g, wire)
                    }
                    (other, _) => other,
                }
            }
        };
        match reply {
            Ok(r) => {
                one_accessor::gate(r.streams.walked, walk, &shown)?;
                let v = self.apply_reply(r, &book, &places, &shown, f)?;
                gzip_read::note_stream_reader(&clr_type, &member, &recv, &values, &v);
                self.assume_time_text(&clr_type, &values, &v);
                self.assume_region_text(&clr_type, &member, &values, Some(&v));
                if let Err(why) = self.workbook_effects(&target, &member, open_workbook, &v) {
                    return unsupported(format!("DotNet {shown}: {why} (ADR-056)"));
                }
                if let Some((path, blob)) = save_to {
                    self.write_saved_document(&path, &blob)
                        .or_else(|why| unsupported(format!("DotNet {shown}: {why}")))?;
                }
                Ok(v)
            }
            Err(DotNetFailure::Refused(why)) => unsupported(format!("DotNet {shown}: {why}")),
            Err(DotNetFailure::Exception(e)) => {
                if let Some(error) = self.region_exception(kind, &clr_type, &member, &values, &e) {
                    return Err(error);
                }
                one_accessor::gate(e.walked, walk, &shown)?;
                pinned_exceptions::signal(
                    kind,
                    matches!(target, Target::Static(_)),
                    &clr_type,
                    &member,
                    &values,
                    &e,
                )?;
                let streams = book.ins.len() + book.outs.len();
                if let Some(error) = invoke_exception::signal(kind, &target, &clr_type, &member, streams, &e) {
                    return Err(error);
                }
                let inner: String = e.inner.iter().map(|(t, m)| format!(" <- {t}: {m}")).collect();
                unsupported(format!(
                    "DotNet {shown} raised the .NET exception {}: {}{inner}; the text AL would see is not pinned (ADR-014 section 7)",
                    e.clr_type, e.message
                ))
            }
        }
    }

    /// Step 1d of the router: a static System.IO.Directory or System.IO.File call on a path the session's file system
    /// serves (only the company build's), or `None` to go on.
    fn temp_folder_call(
        &mut self,
        ty: &str,
        member: &str,
        values: &[Value],
        shown: &str,
    ) -> Option<Result<Value, Signal>> {
        let path = match values.first() {
            Some(Value::Text(p) | Value::Code(p)) => p.to_string(),
            _ => return None,
        };
        let ty = ty.to_ascii_lowercase();
        let member = member.to_ascii_lowercase();
        if !self.host.files.serves_path(&path) {
            if self.host.files.in_memory() && matches!(ty.as_str(), "system.io.file" | "system.io.directory") {
                return Some(self.in_memory_call(&ty, &member, &path, &values[1..], shown));
            }
            return None;
        }
        let fs = &mut self.host.files;
        let refused = |why: String| Some(unsupported(format!("DotNet {shown}: {why}")));
        match (ty.as_str(), member.as_str(), &values[1..]) {
            ("system.io.directory", "exists", []) => Some(Ok(Value::Boolean(fs.dir_exists(&path)))),
            // The DirectoryInfo it returns is not served: a use of it is refused where it is read (a null value).
            ("system.io.directory", "createdirectory", []) => match fs.create_dir(&path) {
                Ok(()) => Some(Ok(Value::Null)),
                Err(why) => refused(why),
            },
            ("system.io.directory", "delete", rest) => {
                let recursive = match rest {
                    [] => false,
                    [Value::Boolean(b)] => *b,
                    _ => return None,
                };
                match fs.remove_dir(&path, recursive) {
                    Ok(()) => {
                        self.placeholder_files.removed_dir(&path);
                        Some(Ok(Value::Null))
                    }
                    Err(why) => refused(why),
                }
            }
            ("system.io.file", "exists", []) => Some(Ok(Value::Boolean(fs.exists(&path)))),
            // Deleting a file that is not there is not pinned.
            ("system.io.file", "delete", []) => {
                if fs.remove(&path) {
                    self.placeholder_files.written(&path);
                    Some(Ok(Value::Null))
                } else {
                    refused("the file does not exist (what .NET does then is not pinned)".into())
                }
            }
            _ => None,
        }
    }

    /// ADR-056: `XmlDocument.Save(path)` saves into an AL stream whose bytes become the file (`save_to`), `XmlDocument.Load(path)`
    /// reads the file's bytes as a stream, both in the in-memory file system. `WorkbookWriter.Create(path)` and
    /// `WorkbookReader.Open(path)` take the stream forms of the same classes the same way; the writer's bytes become the file
    /// when it is closed (`open_workbook`, `workbook_effects`). Anything else that opens a file by its path is refused. The
    /// folder of a saved file must exist, and a loaded file must exist: the .NET exceptions are not pinned.
    fn in_memory_file_argument(
        &mut self,
        clr_type: &str,
        member: &str,
        path: &str,
        values: &mut [Value],
        (save_to, open_workbook): (&mut PathBlob, &mut PathBlob),
    ) -> Result<(), String> {
        let one = values.len() == 1;
        let xml = clr_type.eq_ignore_ascii_case("System.Xml.XmlDocument") && one;
        let create_book =
            one && clr_type.eq_ignore_ascii_case(WORKBOOK_WRITER) && member.eq_ignore_ascii_case("Create");
        let read_book = one && clr_type.eq_ignore_ascii_case(WORKBOOK_READER) && member.eq_ignore_ascii_case("Open");
        let save = xml && member.eq_ignore_ascii_case("Save") || create_book;
        let load = xml && member.eq_ignore_ascii_case("Load") || read_book;
        if !self.host.files.in_memory() || !(save || load) {
            return Err("a .NET member that opens a file by its path (it would reach the real disk)".into());
        }
        if let Some(other) = self.host.files.near_match(path) {
            return Err(format!(
                "the path names '{other}' only ignoring case or `/` against `\\`; whether BC finds it is not pinned"
            ));
        }
        let lib = |v: LibraryValue, k| Value::Library(k, std::rc::Rc::new(std::cell::RefCell::new(v)));
        if save {
            let folder = path.rfind(['/', '\\']).map(|i| &path[..i]);
            if !folder.is_some_and(|d| self.host.files.dir_exists(d)) {
                return Err("the folder of the file does not exist in the in-memory file system".into());
            }
            let blob = al_builtins::stream::new_blob();
            *(if create_book { open_workbook } else { save_to }) = Some((path.to_string(), blob.clone()));
            values[0] = lib(
                LibraryValue::out_stream(blob, al_builtins::stream::Encoding::default()),
                al_builtins::library_kind::LibraryKind::OutStream,
            );
            return Ok(());
        }
        let bytes = match al_builtins::native::Ctx::fs_read(self, path) {
            Ok(Some(b)) => b,
            Ok(None) => return Err("the file does not exist in the in-memory file system".into()),
            Err(Signal::Unsupported(why)) => return Err(why.into_reason()),
            Err(_) => return Err("the file cannot be read".into()),
        };
        values[0] = lib(
            LibraryValue::InStream(al_builtins::stream::InState::snapshot(
                bytes,
                al_builtins::stream::Encoding::default(),
            )),
            al_builtins::library_kind::LibraryKind::InStream,
        );
        Ok(())
    }

    /// ADR-056: what a workbook writer does to the in-memory file system. `Create(path)` (`created`: the file and the stream it
    /// writes into) creates the file, whose content is refused until the writer is closed: .NET has created the file then, and
    /// what it holds before `Close` is not pinned. `Close` or `Dispose` of the writer makes the bytes written into the stream
    /// the file, as the stream form of the class writes the package on `Close` (Excel Buffer.CloseBook, then SaveToStream
    /// reads the file through File Management.BLOBImportFromServerFile).
    fn workbook_effects(
        &mut self,
        target: &Target,
        member: &str,
        created: Option<(String, al_builtins::stream::BlobRef)>,
        result: &Value,
    ) -> Result<(), String> {
        if let Some((path, blob)) = created {
            let Value::DotNet(o) = result else {
                return Err("WorkbookWriter.Create returned no writer".into());
            };
            let DotNetKind::Host { handle, .. } = &o.kind else {
                return Err("WorkbookWriter.Create returned no writer of the host".into());
            };
            al_builtins::native::Ctx::fs_write_unproduced(self, &path, al_builtins::stream::WORKBOOK_OPEN)?;
            self.dotnet.open_workbooks.insert(*handle, (path, blob));
            return Ok(());
        }
        // A workbook reader `WorkbookReader.Open` made, and a worksheet reader it hands out (GetWorksheetByName).
        if let Value::DotNet(o) = result
            && let DotNetKind::Host { handle, clr_type } = &o.kind
        {
            if clr_type.eq_ignore_ascii_case(WORKBOOK_READER) && matches!(target, Target::Static(_)) {
                self.dotnet.workbook_readers.insert(*handle);
            } else if clr_type.eq_ignore_ascii_case(WORKSHEET_READER)
                && let Target::Host(h, _) = target
                && self.dotnet.workbook_readers.contains(h)
            {
                self.dotnet.worksheet_readers.insert(*handle, *h);
            }
        }
        if self.dotnet.open_workbooks.is_empty() {
            return Ok(());
        }
        // A worksheet writer an open workbook writer hands out (FirstWorksheet, AddWorksheet, GetWorksheetByName).
        if let (Target::Host(h, _), Value::DotNet(o)) = (target, result)
            && self.dotnet.open_workbooks.contains_key(h)
            && let DotNetKind::Host { handle, clr_type } = &o.kind
            && clr_type.eq_ignore_ascii_case(WORKSHEET_WRITER)
        {
            self.dotnet.worksheets.insert(*handle, *h);
        }
        if let Target::Host(h, _) = target
            && (member.eq_ignore_ascii_case("Close") || member.eq_ignore_ascii_case("Dispose"))
            && let Some((path, blob)) = self.dotnet.open_workbooks.remove(h)
        {
            let bytes = blob.borrow().bytes.clone();
            // .NET wrote the bytes, not AL code: the file is not the session's own (`placeholder_files.rs`).
            al_builtins::native::Ctx::fs_write_moved(self, None, &path, &bytes)?;
            self.dotnet.closed_workbooks.insert(*h);
        }
        Ok(())
    }

    /// Whether `Clear` of a DotNet variable holding `handle` only unassigns it: an object of a type in [`CLEAR_ONLY_UNASSIGNS`], a workbook writer `WorkbookWriter.Create(fileName)`
    /// made, after its `Close` or `Dispose`, or a worksheet writer it handed out while open (Excel Buffer.CloseBook; assumption
    /// clear-closed-workbook-writer). Before the Close a Dispose could change what Close writes, which is not pinned.
    /// A workbook reader `WorkbookReader.Open` made, or a worksheet reader it handed out (Excel Buffer.CloseBook after ReadSheet;
    /// assumption clear-workbook-reader): a reader has nothing to write, and the AL stream it was opened over was read to its
    /// end when it was handed to .NET. Another variable may still hold the object: a later call on it is refused (`cleared`).
    pub(crate) fn dotnet_clear_is_inert(&mut self, handle: DotNetHandle, clr_type: &str) -> bool {
        use al_builtins::assumptions::{Assumption, assume};
        if CLEAR_ONLY_UNASSIGNS.iter().any(|t| clr_type.eq_ignore_ascii_case(t)) {
            return true;
        }
        let dn = &self.dotnet;
        let (inert, why) = if clr_type.eq_ignore_ascii_case(WORKBOOK_WRITER) {
            (
                dn.closed_workbooks.contains(&handle),
                Assumption::ClearClosedWorkbookWriter,
            )
        } else if clr_type.eq_ignore_ascii_case(WORKSHEET_WRITER) {
            let closed = dn
                .worksheets
                .get(&handle)
                .is_some_and(|book| dn.closed_workbooks.contains(book));
            (closed, Assumption::ClearClosedWorkbookWriter)
        } else if clr_type.eq_ignore_ascii_case(WORKBOOK_READER) {
            (dn.workbook_readers.contains(&handle), Assumption::ClearWorkbookReader)
        } else if clr_type.eq_ignore_ascii_case(WORKSHEET_READER) {
            (
                dn.worksheet_readers.contains_key(&handle),
                Assumption::ClearWorkbookReader,
            )
        } else {
            return false;
        };
        if inert {
            assume(why);
            self.dotnet.cleared.insert(handle);
        }
        inert
    }

    /// ADR-056: a static System.IO.File or System.IO.Directory call (`ty` and `member` in lower case) answered by the
    /// session's in-memory file system. Only the members the corpus pins on real BC (corpus:"LT QX DotNet Demo Shapes"/RD_DirectoryExists_Static, corpus:"LT QX DotNet Demo Shapes"/RD_FileManagement_ServerFolderOperations) are
    /// served; every other member is refused and never reaches .NET, which would touch the real disk.
    fn in_memory_call(
        &mut self,
        ty: &str,
        member: &str,
        path: &str,
        rest: &[Value],
        shown: &str,
    ) -> Result<Value, Signal> {
        let refused = |why: &str| unsupported(format!("DotNet {shown}: {why} (ADR-056)"));
        if let Some(other) = self.host.files.near_match(path) {
            return refused(&format!(
                "the path names '{other}' only ignoring case or `/` against `\\`; whether BC finds it is not pinned"
            ));
        }
        match (ty, member, rest) {
            // A path never written does not exist (owner decision 2026-10-29); after a delete No (corpus:"LT QX DotNet Demo Shapes"/RD_FileManagement_ServerFolderOperations,
            // corpus:"LT QX DotNet Demo Shapes"/RD_FileManagement_ServerFolderOperations). Yes for a file the run wrote is the assumption.
            ("system.io.file", "exists", []) => {
                let found = al_builtins::native::Ctx::fs_exists(self, path)?;
                if found {
                    al_builtins::assumptions::assume(
                        al_builtins::assumptions::Assumption::DotNetFileExistsSeesRunFiles,
                    );
                }
                Ok(Value::Boolean(found))
            }
            // File Management.DeleteServerFile deletes a file it found (corpus:"LT QX DotNet Demo Shapes"/RD_FileManagement_ServerFolderOperations). Deleting a file that
            // is not there is not pinned. A file that holds a placeholder report output: `dotnet_delete_placeholder_file`
            // (the server file round trip of corpus:"LT HSF Round Trip"/DeleteFacts with corpus:"LT HSF Round Trip"/HSF_Html_TempBlobToServerFile_RoundTrip).
            ("system.io.file", "delete", []) => {
                if !self.dotnet_delete_placeholder_file(path)? {
                    self.refuse_pending_file(path)?;
                }
                if self.host.files.remove(path) {
                    self.placeholder_files.written(path);
                    Ok(Value::Null)
                } else {
                    refused("the file does not exist (what .NET does then is not pinned)")
                }
            }
            ("system.io.directory", "exists", []) => Ok(Value::Boolean(self.host.files.dir_exists(path))),
            // The DirectoryInfo it returns is not served: a use of it is refused where it is read (a null value).
            ("system.io.directory", "createdirectory", []) => match self.host.files.create_dir(path) {
                Ok(()) => Ok(Value::Null),
                Err(why) => refused(&why),
            },
            ("system.io.directory", "delete", [] | [Value::Boolean(_)]) => {
                let recursive = matches!(rest, [Value::Boolean(true)]);
                match self.host.files.remove_dir(path, recursive) {
                    Ok(()) => {
                        self.placeholder_files.removed_dir(path);
                        Ok(Value::Null)
                    }
                    Err(why) => refused(&why),
                }
            }
            _ => refused("a member the in-memory file system does not serve"),
        }
    }

    /// `GetEnumerator` of a .NET collection (the value `foreach_dotnet_next` steps), or the error of a variable that was
    /// never instantiated (`collection` is the loop's collection expression, a variable for that text).
    pub(crate) fn foreach_dotnet_start(
        &mut self,
        coll: Value,
        collection: Option<&ir::Expr>,
        f: &mut Frame,
    ) -> Result<Value, Signal> {
        let engine = self.engine.clone();
        let (handle, clr_type) = match &coll {
            Value::DotNet(o) => match &o.kind {
                DotNetKind::Host { handle, clr_type } => (*handle, clr_type.clone()),
                DotNetKind::Enum { clr_type, .. } => {
                    return unsupported(format!("foreach over a .NET enum value of {clr_type} (not pinned)"));
                }
                DotNetKind::Internal { type_name, .. } => {
                    if let Some(en) = generic_dictionary::foreach_start(o) {
                        return Ok(en);
                    }
                    if let Some(en) = graph_mock::foreach_start(o) {
                        return en;
                    }
                    return unsupported(format!("foreach over a runtime-provided {type_name} (not pinned)"));
                }
            },
            _ => {
                // Null: the variable was never instantiated. The text names the variable's CLR
                // type, the object and the procedure.
                let Some(ir::Expr::Load(place)) = collection else {
                    return unsupported("foreach over a null DotNet value that is not a variable");
                };
                let RtType::DotNet(i) = self.place_type(place, f) else {
                    return unsupported("foreach over a null that is not a DotNet variable");
                };
                let o = &engine.program.objects[f.object];
                let kind = match o.kind {
                    al_ir::ObjKind::Codeunit if !o.uncompiled => "CodeUnit",
                    _ => {
                        let other = o.kind;
                        return unsupported(format!(
                            "foreach over an uninstantiated DotNet variable in a {other} (the object kind's spelling in the error is not pinned)"
                        ));
                    }
                };
                let message = format!(
                    "A DotNet variable has not been instantiated. Attempting to call {}.GetEnumerator in {kind} {}: {}",
                    engine.program.dotnet_types[i as usize].type_name, o.name, o.routines[f.routine].name
                );
                return al_builtins::native::raise(message, "DotNetVariableNotCreated");
            }
        };
        if let Err(why) = engine
            .dotnet
            .policy
            .check(None, &clr_type, Access::Member("GetEnumerator"))
        {
            return unsupported(format!("DotNet {clr_type}.GetEnumerator: {why}"));
        }
        let enumerator = self
            .host_call(DotNetTarget::Instance(handle), "GetEnumerator", &clr_type, f)
            .map_err(|e| e.signal(&clr_type, "GetEnumerator"))?;
        let Value::DotNet(en) = &enumerator else {
            return unsupported(format!("{clr_type}.GetEnumerator did not return an object"));
        };
        if !matches!(&en.kind, DotNetKind::Host { .. }) {
            return unsupported(format!("{clr_type}.GetEnumerator did not return a host object"));
        }
        Ok(enumerator)
    }

    /// The next element of an enumerator, converted to the loop variable's type; `None` when the collection is used up.
    pub(crate) fn foreach_dotnet_next(
        &mut self,
        var: &ir::Place,
        enumerator: &Value,
        f: &mut Frame,
    ) -> Result<Option<Value>, Signal> {
        let var_ty = self.place_type(var, f);
        let Value::DotNet(en) = enumerator else {
            return unsupported("a foreach loop over a .NET collection that is not set up");
        };
        // No element below is a SkuInfo read, so an earlier one does not give a Guid its text form.
        self.dotnet.sku_read = None;
        let walk = match generic_dictionary::foreach_next(en) {
            Some(next) => Some(next),
            None => graph_mock::foreach_next(en).transpose()?,
        };
        if let Some(next) = walk {
            let Some(pair) = next else { return Ok(None) };
            return match self.dotnet_coerce(pair, &var_ty) {
                Ok(v) => Ok(Some(v)),
                Err(_) => unsupported(format!(
                    "foreach over a runtime-made {} into a variable of another type (not pinned)",
                    match &en.kind {
                        DotNetKind::Internal { type_name, .. } => type_name,
                        _ => "collection",
                    }
                )),
            };
        }
        let DotNetKind::Host {
            handle: en_handle,
            clr_type: en_type,
        } = &en.kind
        else {
            return unsupported("a foreach loop over a .NET collection that is not set up");
        };
        let (en_handle, en_type) = (*en_handle, en_type.clone());
        let more = self.host_call(DotNetTarget::Instance(en_handle), "MoveNext", &en_type, f);
        let more = match more {
            Ok(v) => v,
            Err(MoveNextFailure::Exception(e)) if e.clr_type == "System.InvalidOperationException" => {
                return al_builtins::native::raise(
                    format!("A call to {en_type}.MoveNext failed with this message: {}", e.message),
                    "DotNetInvoke:InvalidOperation",
                );
            }
            Err(other) => return Err(other.signal(&en_type, "MoveNext")),
        };
        if !matches!(more, Value::Boolean(true)) {
            return Ok(None);
        }
        let current = self
            .host_get(en_handle, "Current", &en_type, f)
            .map_err(|e| e.signal(&en_type, "Current"))?;
        // corpus:"Test DotNet Value Kinds"/Foreach_Failures_HaveTheirTextsAndCodes (Foreach_Failures_HaveTheirTextsAndCodes): BC 28 and later read the element
        // by Evaluate; a Date over a text there has a text the corpus pins only by its start, and is refused.
        let bc28 = self.engine.target.as_ref().map_or(29, |t| t.bc.major) >= 28;
        let item = match self.dotnet_coerce(current.clone(), &var_ty) {
            Ok(v) => v,
            Err(unfit) => {
                return Err(match (&current, &var_ty) {
                    (Value::Integer(n), RtType::Text(_)) if bc28 => {
                        match al_builtins::native::raise::<()>(
                            format!("The value \"{n}\" can't be evaluated into type Text."),
                            "Evaluate:Argument",
                        ) {
                            Err(e) => e,
                            Ok(()) => unreachable!(),
                        }
                    }
                    (Value::Text(_), RtType::Date) if bc28 => Signal::Unsupported(
                        "foreach of a Date over a .NET text: on this major the corpus pins only the start of the error text"
                            .into(),
                    ),
                    (Value::Integer(_), RtType::Text(_) | RtType::Code(_)) if !bc28 => {
                        match al_builtins::native::raise::<()>(
                            "Invalid Conversion. Source: Int32, Destination: NavText.",
                            "Argument",
                        ) {
                            Err(e) => e,
                            Ok(()) => unreachable!(),
                        }
                    }
                    (Value::Text(_), RtType::Date) if !bc28 => {
                        match al_builtins::native::raise::<()>(
                            "Unable to convert from Microsoft.Dynamics.Nav.Runtime.NavText to System.DateTime.",
                            "Conversion",
                        ) {
                            Err(e) => e,
                            Ok(()) => unreachable!(),
                        }
                    }
                    _ => prefix(unfit, "foreach element"),
                });
            }
        };
        Ok(Some(item))
    }

    /// One host call for `foreach`: `member` with no arguments on `target`.
    fn host_call(
        &mut self,
        target: DotNetTarget,
        member: &str,
        clr_type: &str,
        f: &mut Frame,
    ) -> Result<Value, MoveNextFailure> {
        self.dotnet_ready(clr_type, member).map_err(MoveNextFailure::Refused)?;
        let session = self.dotnet.session.as_mut().expect("opened by dotnet_ready");
        match session.invoke(target, member, Vec::new()) {
            Ok(r) => self
                .apply_reply(r, &StreamBook::default(), &[], member, f)
                .map_err(MoveNextFailure::Refused),
            Err(DotNetFailure::Refused(why)) => Err(MoveNextFailure::Refused(Signal::unsupported(why))),
            Err(DotNetFailure::Exception(e)) => Err(MoveNextFailure::Exception(e)),
        }
    }

    /// A static `member` of the .NET type `ty` called from the runtime itself, after the policy, with text arguments
    /// (a registry member that builds a real .NET value, such as `NavTenantSettingsHelper.GetPlatformVersion`).
    pub(crate) fn host_static_call(&mut self, ty: DotNetType, member: &str, args: &[&str]) -> Result<Value, Signal> {
        let shown = format!("{}.{member}", ty.name);
        let engine = self.engine.clone();
        if let Err(why) =
            engine
                .dotnet
                .policy
                .check(Some(ty.assembly.as_str()), &ty.name, Access::MemberWithText(member))
        {
            return unsupported(format!("DotNet {shown}: {why}"));
        }
        self.dotnet_ready(&ty.name, member)?;
        let wire = args
            .iter()
            .map(|a| DotNetArg {
                value: DotNetValue::Str((*a).to_string()),
                by_ref: false,
            })
            .collect();
        let session = self.dotnet.session.as_mut().expect("opened by dotnet_ready");
        match session.invoke(DotNetTarget::Static(ty.clone()), member, wire) {
            Ok(r) => self.wire_to_value(r.value).map_err(|e| prefix(e, &shown)),
            Err(e) => Err(match e {
                DotNetFailure::Refused(why) => MoveNextFailure::Refused(Signal::unsupported(why)),
                DotNetFailure::Exception(e) => MoveNextFailure::Exception(e),
            }
            .signal(&ty.name, member)),
        }
    }

    fn host_get(
        &mut self,
        handle: DotNetHandle,
        member: &str,
        clr_type: &str,
        f: &mut Frame,
    ) -> Result<Value, MoveNextFailure> {
        self.dotnet_ready(clr_type, member).map_err(MoveNextFailure::Refused)?;
        let session = self.dotnet.session.as_mut().expect("opened by dotnet_ready");
        match session.get_property(DotNetTarget::Instance(handle), member) {
            Ok(r) => self
                .apply_reply(r, &StreamBook::default(), &[], member, f)
                .map_err(MoveNextFailure::Refused),
            Err(DotNetFailure::Refused(why)) => Err(MoveNextFailure::Refused(Signal::unsupported(why))),
            Err(DotNetFailure::Exception(e)) => Err(MoveNextFailure::Exception(e)),
        }
    }

    /// `CopyStream` where the target or the source is a `DotNet` stream (ADR-024 section 3). The
    /// bytes go through the host: the sidecar cannot see Rust memory.
    ///
    /// - AL `InStream` into a .NET stream: all the unread bytes; the AL position goes to the end
    ///   (corpus:"Test DotNet Value Kinds", codeunit 61400,
    ///   `CopyStream_WithAMemoryStream`, with the same codeunit pinning the .NET position at the end
    ///   and a stream read by one byte copying the remaining 10). A byte count is not pinned for
    ///   this direction.
    /// - .NET `MemoryStream` into an AL `OutStream`: the whole stream whatever its position, position 0
    ///   afterwards; with a count, from the position, which follows the count (same test).
    pub(crate) fn copy_stream_with_dotnet(
        &mut self,
        out: &Value,
        src: &Value,
        count: Option<i64>,
    ) -> Result<(), Signal> {
        let engine = self.engine.clone();
        if let Some(r) = compression::write_into(out, src, count, self.company_build) {
            return r;
        }
        let host_stream = |v: &Value| -> Result<Option<(DotNetHandle, String)>, Signal> {
            match v {
                Value::DotNet(o) => match &o.kind {
                    DotNetKind::Host { handle, clr_type } => Ok(Some((*handle, clr_type.clone()))),
                    _ => unsupported("CopyStream with a .NET value that is not a stream the host holds"),
                },
                _ => Ok(None),
            }
        };
        match (host_stream(out)?, host_stream(src)?) {
            (Some(_), Some(_)) => unsupported("CopyStream between two DotNet streams (not pinned)"),
            (Some((handle, clr_type)), None) => {
                let Value::Library(_, h) = src else {
                    return unsupported(format!("CopyStream from {} into a DotNet stream", src.describe()));
                };
                if count.is_some() {
                    return unsupported("CopyStream with a byte count into a DotNet stream (not pinned)");
                }
                if let Err(why) = engine.dotnet.policy.check(None, &clr_type, Access::Member("Write")) {
                    return unsupported(format!("DotNet {clr_type}: {why}"));
                }
                let bytes = match &mut *h.borrow_mut() {
                    LibraryValue::InStream(st) => {
                        al_builtins::stream_live_view::follow_for_read(st)?;
                        st.rest()
                    }
                    other => return unsupported(format!("CopyStream from {} into a DotNet stream", other.describe())),
                };
                self.dotnet_ready(&clr_type, "Write")?;
                let session = self.dotnet.session.as_mut().expect("opened by dotnet_ready");
                stream_failure(&clr_type, session.stream_write(handle, &bytes))?;
                if let LibraryValue::InStream(st) = &mut *h.borrow_mut() {
                    let end = st.len();
                    al_builtins::stream_borrowed::move_to(st, end);
                }
                self.close_temporary_entry_stream(out)
            }
            (None, Some((handle, clr_type))) => {
                let Value::Library(_, h) = out else {
                    return unsupported(format!("CopyStream from a DotNet stream into {}", out.describe()));
                };
                if let Err(why) = engine.dotnet.policy.check(None, &clr_type, Access::Member("Read")) {
                    return unsupported(format!("DotNet {clr_type}: {why}"));
                }
                al_builtins::stream_copy_cut::used_by_platform(&h.borrow())?;
                let blob = match &*h.borrow() {
                    LibraryValue::OutStream(blob, ..) => blob.clone(),
                    other => {
                        return unsupported(format!("CopyStream from a DotNet stream into {}", other.describe()));
                    }
                };
                self.entry_stream_read_allowed(src, &clr_type, count)?;
                self.dotnet_ready(&clr_type, "Read")?;
                let session = self.dotnet.session.as_mut().expect("opened by dotnet_ready");
                let max = count.map(|n| n as usize);
                let bytes = stream_failure(&clr_type, session.stream_read(handle, max))?;
                if count.is_some() {
                    write_routed(&blob, &bytes, Route::Unmeasured)?;
                } else {
                    to_mains_place(&blob)?;
                    let end = al_builtins::stream_copy_cut::end_from_dotnet(&blob, &clr_type);
                    al_builtins::stream::write_bytes(&blob, &bytes);
                    al_builtins::stream_copy_cut::cut(&blob, out, end);
                }
                self.close_temporary_entry_stream(src)
            }
            (None, None) => unsupported("CopyStream without a DotNet stream reached the DotNet path"),
        }
    }

    /// `Format` of a `DotNet` object: its `ToString()`; of an enum, its member name.
    pub(crate) fn format_dotnet_value(&mut self, v: &Value) -> Option<Result<String, Signal>> {
        let Value::DotNet(o) = v else { return None };
        Some(match &o.kind {
            DotNetKind::Enum { name, .. } => Ok(name.clone()),
            DotNetKind::Internal { type_name, .. } if type_name == al_builtins::dotnet_sigs::NULL_EXCEPTION => {
                Ok("null".into())
            }
            // A last-error exception: Format is ToString (corpus:"LT LEO Tests"/Describe).
            DotNetKind::Internal { type_name, .. } if last_error::is_exception(type_name) => {
                last_error::exception_text(self, o)
            }
            DotNetKind::Internal { type_name, .. } if type_name == al_builtins::dotnet_sigs::SYSTEM_ENVIRONMENT => {
                Ok(type_name.clone())
            }
            DotNetKind::Internal { type_name, .. } => unsupported(format!("Format of a runtime-provided {type_name}")),
            DotNetKind::Host { handle, clr_type } => {
                let shown = format!("{clr_type}.ToString");
                let engine = self.engine.clone();
                if let Err(why) = engine.dotnet.policy.check(None, clr_type, Access::Member("ToString")) {
                    return Some(unsupported(format!("DotNet {shown}: {why}")));
                }
                if let Err(e) = self.dotnet_ready(clr_type, "ToString") {
                    return Some(Err(e));
                }
                let session = self.dotnet.session.as_mut().expect("opened by dotnet_ready");
                match session.invoke(DotNetTarget::Instance(*handle), "ToString", Vec::new()) {
                    Ok(DotNetReply {
                        value: DotNetValue::Str(s),
                        ..
                    }) => {
                        self.assume_region_text(clr_type, "ToString", &[], Some(&Value::Text(s.as_str().into())));
                        Ok(s)
                    }
                    Ok(_) => unsupported(format!("DotNet {shown} did not return a string")),
                    Err(DotNetFailure::Refused(why)) => unsupported(format!("DotNet {shown}: {why}")),
                    Err(DotNetFailure::Exception(e)) => unsupported(format!(
                        "DotNet {shown} raised the .NET exception {}: {}",
                        e.clr_type, e.message
                    )),
                }
            }
        })
    }

    /// `System.DateTime.Now|UtcNow|Today` and `System.DateTimeOffset.Now|UtcNow` from the host
    /// clock, and `System.Guid.NewGuid` from the host's Guids. The session time zone is UTC (al-host), so `Now` and `UtcNow` agree and the offset is
    /// zero. A `DateTime` comes back by value, as the marshalling table has it; a `DateTimeOffset`
    /// is an object, so the host builds it from the clock's ticks. `None`: not a clock member.
    fn host_clock_member(
        &mut self,
        d: &DotNetType,
        member: &str,
        shown: &str,
        f: &mut Frame,
    ) -> Option<Result<Value, Signal>> {
        let is = |m: &str| member.eq_ignore_ascii_case(m);
        // A read of the .NET clock moves the one session clock on, as `CurrentDateTime` does (ADR-045).
        let reads_clock = matches!(d.name.as_str(), "System.DateTime" | "System.DateTimeOffset")
            && (is("Now") || is("UtcNow") || is("Today"));
        let at = if reads_clock {
            self.read_clock_millis()
        } else {
            self.now_millis()
        };
        let ticks = || -> i64 {
            let Value::DateTime(v) = crate::hostvalues::datetime_of_unix_millis(at) else {
                unreachable!("datetime_of_unix_millis builds a DateTime")
            };
            (v - 1) * TICKS_PER_MS
        };
        match d.name.as_str() {
            "System.DateTime" if is("Now") || is("UtcNow") => Some(Ok(Value::DateTime(ticks() / TICKS_PER_MS + 1))),
            // `Guid.NewGuid()` is the host's fresh Guid, the one `CreateGuid` gives, so a run stays repeatable. The corpus pins
            // that the result is a System.Guid (corpus:"LT DotNetType OfDotNet":`TryGuid`),
            // not that it differs from the next one; a version 4 Guid does.
            "System.Guid" if is("NewGuid") => Some(Ok(Value::Guid(self.fresh_guid()))),
            "System.DateTime" if is("Today") => {
                let midnight = ticks().div_euclid(TICKS_PER_DAY) * TICKS_PER_DAY;
                Some(Ok(Value::DateTime(midnight / TICKS_PER_MS + 1)))
            }
            "System.DateTimeOffset" if is("Now") || is("UtcNow") => {
                let wire = vec![
                    DotNetArg {
                        value: DotNetValue::Int64(ticks()),
                        by_ref: false,
                    },
                    DotNetArg {
                        value: DotNetValue::TimeSpan(0),
                        by_ref: false,
                    },
                ];
                if let Err(e) = self.dotnet_ready(&d.name, CONSTRUCT) {
                    return Some(Err(e));
                }
                let session = self.dotnet.session.as_mut().expect("opened by dotnet_ready");
                Some(match session.construct(d, wire) {
                    Ok(r) => self.apply_reply(r, &StreamBook::default(), &[], shown, f),
                    Err(DotNetFailure::Refused(why)) => unsupported(format!("DotNet {shown}: {why}")),
                    Err(DotNetFailure::Exception(e)) => unsupported(format!(
                        "DotNet {shown} raised the .NET exception {}: {}",
                        e.clr_type, e.message
                    )),
                })
            }
            _ => None,
        }
    }

    /// Makes the host ready for a call: asks `availability()` once, opens the session at the
    /// first call, and flushes the release queue (ADR-014 sections 2 and 6).
    /// The `string[]` .NET returns from `Directory.GetFiles` for `files`, made by .NET itself (`Regex.Split` of the
    /// paths joined with a line feed), so its members are .NET's.
    fn staged_file_array(&mut self, files: Vec<String>, shown: &str) -> Result<Value, Signal> {
        if files.is_empty() || files.iter().any(|f| f.contains('\n')) {
            return unsupported(format!(
                "DotNet {shown}: a staged folder that is empty or holds a name with a line feed"
            ));
        }
        self.dotnet_ready("System.Text.RegularExpressions.Regex", "Split")?;
        let decl = DotNetType {
            assembly: "System.Text.RegularExpressions".into(),
            version: None,
            culture: None,
            public_key_token: None,
            name: "System.Text.RegularExpressions.Regex".into(),
        };
        let args = [files.join("\n"), "\n".to_string()]
            .into_iter()
            .map(|s| DotNetArg {
                value: DotNetValue::Str(s),
                by_ref: false,
            })
            .collect();
        let session = self.dotnet.session.as_mut().expect("opened by dotnet_ready");
        let reply = session.invoke(DotNetTarget::Static(decl), "Split", args);
        self.type_reply(reply, shown)
    }

    fn dotnet_ready(&mut self, clr_type: &str, member: &str) -> Result<(), Signal> {
        let engine = self.engine.clone();
        let avail = self
            .dotnet
            .available
            .get_or_insert_with(|| engine.dotnet.host.availability().map_err(|e| e.0));
        if let Err(reason) = avail {
            return unsupported(format!("{UNAVAILABLE}: DotNet '{clr_type}' {reason}"));
        }
        if !pure::answers_from_arguments(clr_type, member) {
            engine.dotnet_called.store(true, std::sync::atomic::Ordering::Relaxed);
        }
        if self.dotnet.session.is_none() {
            self.dotnet.session = Some(engine.dotnet.host.open_session(&DotNetSessionConfig::default()));
        }
        self.dotnet.flush();
        let region = self.dotnet_region();
        if region != self.dotnet.host_region {
            let session = self.dotnet.session.as_mut().expect("opened above");
            session
                .set_region_culture(region)
                .or_else(|why| unsupported(format!("DotNet {clr_type}: {why}")))?;
            self.dotnet.host_region = region;
        }
        Ok(())
    }

    /// What a reply says .NET did to the AL streams behind its bridges, applied to their Blobs: the bytes it wrote come back
    /// (the bridges of al-runner issue 6317), and a Blob whose handed-back bytes it wrote over is marked
    /// (`DOTNET_BRIDGE_OVERWRITTEN`). Every call that can write through a bridge applies its reply here.
    fn apply_stream_effects(&mut self, streams: &al_host::dotnet::StreamEffects, shown: &str) -> Result<(), Signal> {
        for (id, bytes) in &streams.written {
            let Some(bridge) = self.dotnet.bridges.get_mut(id) else {
                return unsupported(format!("DotNet {shown}: bytes for an unknown stream bridge {id}"));
            };
            let write = zip_blob_writes::NetWrite::before(bridge, false);
            bridge.append(bytes)?;
            self.note_net_write(write);
        }
        // Which rewrite the Blob takes, and which keeps main's answer: `zip_blob_writes`.
        for (id, before, bytes, kind) in &streams.replaced {
            let Some(bridge) = self.dotnet.bridges.get(id) else {
                return unsupported(format!("DotNet {shown}: an unknown stream bridge {id}"));
            };
            let blob = bridge.blob.clone();
            match self.rewrite_verdict(bridge, *before, *kind) {
                verdict @ (zip_blob_writes::Verdict::Replace | zip_blob_writes::Verdict::ReplaceAssumed) => {
                    let write = zip_blob_writes::NetWrite::before(bridge, true);
                    if let Some(bridge) = self.dotnet.bridges.get_mut(id) {
                        bridge.replace(bytes);
                    }
                    blob.borrow_mut().dotnet_rewritten = verdict == zip_blob_writes::Verdict::ReplaceAssumed;
                    self.note_net_write(write);
                }
                zip_blob_writes::Verdict::Mark => mark_overwritten(&blob),
                zip_blob_writes::Verdict::Refuse => {
                    return unsupported(format!(
                        "DotNet {shown}: a .NET rewrite of an OutStream AL wrote into since the call before (not pinned)"
                    ));
                }
            }
        }
        for id in &streams.overwritten {
            match self.dotnet.bridges.get(id) {
                Some(bridge) => mark_overwritten(&bridge.blob),
                None => return unsupported(format!("DotNet {shown}: an unknown stream bridge {id}")),
            }
        }
        Ok(())
    }

    fn apply_reply(
        &mut self,
        reply: DotNetReply,
        book: &StreamBook,
        places: &[Option<ir::Place>],
        shown: &str,
        f: &mut Frame,
    ) -> Result<Value, Signal> {
        if reply.streams.text_converted_to_guid {
            al_builtins::assumptions::assume(al_builtins::assumptions::Assumption::DotNetTextArgumentAsGuid);
        }
        // Streams first: the bytes .NET read, the new bridges, the bytes written into any bridge.
        for (idx, n) in &reply.streams.consumed {
            if let Some((_, h, base)) = book.ins.iter().find(|(i, _, _)| i == idx) {
                if let LibraryValue::InStream(st) = &mut *h.borrow_mut() {
                    let at = (base + n).min(st.len());
                    al_builtins::stream_borrowed::move_to(st, at);
                }
            }
        }
        for (idx, id) in &reply.streams.bridges {
            if let Some(out) = book.outs.iter().find(|o| o.arg == *idx) {
                self.dotnet.bridges.insert(
                    *id,
                    Bridge::new(out, book.fresh.contains(idx), book.update4_utf8 && *idx == 0),
                );
            }
        }
        self.apply_stream_effects(&reply.streams, shown)?;
        self.dotnet.null_string = matches!(reply.value, DotNetValue::NullString);
        let value = self.wire_to_value(reply.value).map_err(|e| prefix(e, shown))?;
        for (idx, v) in reply.by_ref {
            let Some(Some(place)) = places.get(idx) else { continue };
            let v = self.wire_to_value(v).map_err(|e| prefix(e, shown))?;
            let ty = self.place_type(place, f);
            let v = fit(v, &ty).map_err(|e| prefix(e, shown))?;
            self.note_by_ref_write(place, f)?;
            self.write(place, v, f)?;
        }
        Ok(value)
    }

    /// The file at `path` gets what a .NET call wrote into `blob` instead of it (`in_memory_file_argument`).
    fn write_saved_document(&mut self, path: &str, blob: &BlobRef) -> Result<(), String> {
        let bytes = blob.borrow().bytes.clone();
        self.placeholder_files.written(path);
        // A document holding content carried unread (owner decision 2026-10-23 "Carry bytes unread": the
        // DemoTool's RapidStart package with a re-encoded or re-zipped media) is saved as a marked file.
        if self.company_build && holds_carried_text(&bytes) {
            al_builtins::native::Ctx::fs_write_unproduced(self, path, al_builtins::stream::PACKAGE_CARRIED)
        } else {
            self.render_pending_files.remove(&crate::ctx::pending_key(path));
            self.host.files.write(path, &bytes)
        }
    }

    /// Writes the `var` arguments of a registry member back to their places, after noting each
    /// write for the xRec routes gate (`note_by_ref_write`, issue 9161).
    fn write_back_registry_args(
        &mut self,
        places: &[Option<ir::Place>],
        values: &[Value],
        shown: &str,
        f: &mut Frame,
    ) -> Result<(), Signal> {
        for (i, place) in places.iter().enumerate() {
            let Some(place) = place else { continue };
            let ty = self.place_type(place, f);
            let v = fit(values[i].clone(), &ty).map_err(|e| prefix(e, shown))?;
            self.note_by_ref_write(place, f)?;
            self.write(place, v, f)?;
        }
        Ok(())
    }

    /// An AL value as a wire value (ADR-014 section 4).
    fn value_to_wire(&self, v: &Value, arg: usize, book: &mut StreamBook) -> Result<DotNetValue, Signal> {
        al_builtins::stream_borrowed::handed_to_dotnet(v);
        Ok(match v {
            Value::Null => DotNetValue::Null,
            Value::Boolean(b) => DotNetValue::Bool(*b),
            Value::Integer(i) => DotNetValue::Int32(*i),
            Value::BigInteger(i) => DotNetValue::Int64(*i),
            Value::Byte(b) => DotNetValue::Byte(*b),
            Value::Char(c) => DotNetValue::Char(*c),
            Value::Decimal(d) => DotNetValue::Decimal(d.to_string()),
            Value::Text(s) | Value::Code(s) => DotNetValue::Str(s.to_string()),
            // A Date or DateTime is a .NET DateTime of unspecified kind, with no time zone shift;
            // the kind and zone rule is a probe (docs/probes-needed.md). `zone_rules.rs` `zone_datetime_kind` gives the
            // TimeZoneInfo members that read the kind their own rule.
            Value::Date(0, _) | Value::DateTime(0) => {
                return unsupported("an undefined Date or DateTime passed to .NET (what BC sends is not pinned)");
            }
            Value::Date(_, true) => return unsupported("a closing date passed to .NET (not pinned)"),
            Value::Date(d, false) => DotNetValue::DateTime((i64::from(*d) - 1) * TICKS_PER_DAY),
            Value::DateTime(ms) => DotNetValue::DateTime((ms - 1) * TICKS_PER_MS),
            Value::Time(_) => return unsupported("a Time passed to .NET (how BC maps it to DateTime is not pinned)"),
            Value::Duration(ms) => DotNetValue::TimeSpan(ms * TICKS_PER_MS),
            Value::Guid(g) => DotNetValue::Guid(*g),
            // A .NET enum parameter takes the ordinal; the host converts to the parameter's enum.
            Value::Option(o, _) => DotNetValue::Int32(*o),
            // A Variant holding a captioned Option field goes as main's Option (al-builtins `conv::option_field_variant`).
            Value::CaptionedOption(_) => {
                let held = al_builtins::conv::option_field_variant::read(v.clone(), false);
                return self.value_to_wire(&held, arg, book);
            }
            Value::Enum(_, o) => DotNetValue::Int32(*o),
            Value::DotNet(o) => match &o.kind {
                DotNetKind::Host { handle, clr_type } => DotNetValue::Handle {
                    handle: *handle,
                    ty: clr_type.clone(),
                },
                DotNetKind::Enum {
                    clr_type,
                    name,
                    ordinal,
                } => DotNetValue::Enum {
                    ty: clr_type.clone(),
                    name: name.clone(),
                    ordinal: *ordinal,
                },
                DotNetKind::Internal { type_name, .. } => {
                    return unsupported(format!("a runtime-provided {type_name} object passed to .NET code"));
                }
            },
            Value::Library(_, h) => match &*h.borrow() {
                // A stream at its start sends its bytes; one that stands further on sends all its bytes and its position, since
                // .NET may seek back before it (DotNetValue::InStreamAt, al-runner issue 7134).
                LibraryValue::InStream(st) if st.pos.get() == 0 => {
                    book.ins.push((arg, h.clone(), 0));
                    DotNetValue::InStream(st.rest())
                }
                LibraryValue::InStream(st) => {
                    al_builtins::assumptions::assume(al_builtins::assumptions::Assumption::InstreamDotnetSeekBack);
                    book.ins.push((arg, h.clone(), 0));
                    DotNetValue::InStreamAt {
                        bytes: st.with_data(<[u8]>::to_vec),
                        at: st.pos.get().min(st.len()),
                    }
                }
                LibraryValue::OutStream(blob, _, open, opened_at, _) => {
                    // A Blob whose handed-back bytes .NET wrote over holds bytes that are not known (al-runner issue 7947),
                    // and BC hands .NET that Blob's own stream: refused. So is one whose bytes a served .NET rewrite made:
                    // the AL position after it is not measured (`BlobBuf::dotnet_rewritten`). So is one a `GZipStream.CopyTo` left
                    // in front of its bytes (`BlobBuf::dotnet_ahead`).
                    al_builtins::stream_after_stop::before_other_writer(blob);
                    to_mains_place(blob)?;
                    let buf = blob.borrow();
                    if buf.render_pending.as_deref() == Some(al_builtins::stream::DOTNET_BRIDGE_OVERWRITTEN)
                        || buf.dotnet_rewritten
                        || buf.dotnet_ahead
                    {
                        return unsupported(
                            "an OutStream of a Blob whose bytes a DotNet call wrote over, handed to .NET",
                        );
                    }
                    let opened_at = zip_blob_writes::stamp_of(&self.dotnet, h, *opened_at);
                    book.outs.push(BookOut {
                        arg,
                        blob: blob.clone(),
                        temp_record: zip_blob_writes::opened_on_temp_record(open.as_deref()),
                        opened_at,
                        cell: h.clone(),
                    });
                    // BC hands .NET the Blob's own stream: a ZipArchive in Read mode over an OutStream AL copied a zip into reads
                    // that zip (corpus:"LT WD Zip Over OutStream"/WD_Zip_ReadThroughAnOutStream
                    // WD_Zip_ReadThroughAnOutStream, al-runner issue 6317). The bridge starts with the bytes when the stream
                    // stands at their end; a write over them is refused by the host. A stream standing elsewhere keeps the
                    // empty bridge whose bytes land at the AL position (the earlier behavior), except the stream of the
                    // newest CreateOutStream handed to a ZipArchive in Update mode (`zip_blob_writes`).
                    let at_end = buf.loaded
                        && !buf.first_write_truncates
                        && buf.render_pending.is_none()
                        && buf.dotnet_view == 0
                        && !buf.bytes.is_empty()
                        && buf.write_pos == buf.bytes.len();
                    if at_end {
                        DotNetValue::OutStreamWith(buf.bytes.clone())
                    } else if book.fresh_ok && arg == 0 && zip_blob_writes::fresh_update_seed(&buf, opened_at) {
                        al_builtins::assumptions::assume(al_builtins::assumptions::Assumption::ZipBlobWrites);
                        book.fresh.push(arg);
                        DotNetValue::OutStreamFresh(buf.bytes.clone())
                    } else {
                        DotNetValue::OutStream
                    }
                }
                other => return unsupported(format!("an AL library value ({}) passed to .NET", other.describe())),
            },
            other => {
                return unsupported(format!(
                    "{other} passed to .NET: the type has no marshalling row (ADR-014 section 4)",
                    other = other.describe()
                ));
            }
        })
    }

    /// A wire value as an AL value.
    fn wire_to_value(&self, v: DotNetValue) -> Result<Value, Signal> {
        Ok(match v {
            DotNetValue::Null | DotNetValue::NullString => Value::Null,
            DotNetValue::Bool(b) => Value::Boolean(b),
            DotNetValue::Byte(b) => Value::Byte(b),
            DotNetValue::Char(c) => Value::Char(c),
            DotNetValue::Int32(i) => Value::Integer(i),
            DotNetValue::Int64(i) => Value::BigInteger(i),
            DotNetValue::Decimal(s) => match s.parse::<Decimal>() {
                Ok(d) => Value::Decimal(d),
                Err(_) => return unsupported(format!("a .NET decimal '{s}' does not fit an AL Decimal")),
            },
            DotNetValue::Str(s) => Value::Text(s.into()),
            DotNetValue::DateTime(ticks) => Value::DateTime(ticks.div_euclid(TICKS_PER_MS) + 1),
            DotNetValue::DateTimeUtc(_) => return unsupported("the host returned a DateTime of kind Utc"),
            DotNetValue::TimeSpan(ticks) => Value::Duration(ticks.div_euclid(TICKS_PER_MS)),
            DotNetValue::Guid(g) => Value::Guid(g),
            DotNetValue::Enum { ty, name, ordinal } => Value::DotNet(Rc::new(DotNetObject::new(DotNetKind::Enum {
                clr_type: ty,
                name,
                ordinal,
            }))),
            DotNetValue::Handle { handle, ty } => {
                Value::DotNet(Rc::new(DotNetObject::host(handle, ty, self.dotnet.release.clone())))
            }
            DotNetValue::InStream(_)
            | DotNetValue::InStreamAt { .. }
            | DotNetValue::OutStream
            | DotNetValue::OutStreamWith(_)
            | DotNetValue::OutStreamFresh(_) => {
                return unsupported("the host returned an AL stream value");
            }
        })
    }

    /// `Expr::DotNetCoerce`: a .NET result stored into a slot of type `t`.
    pub(crate) fn dotnet_coerce(&mut self, v: Value, t: &RtType) -> Result<Value, Signal> {
        // `Sku.SkuId` into a Text or Code is the braced, upper-case Guid, 38 characters (assumption
        // mock-graph-query-sku-members: corpus PR 3041, MockGraph_SkuInfo_SkuId_AssignedGuid_ReadsBackAsGuid). A slot
        // without a length takes it (a Text, a `List` or `Dictionary` element), and a by-value parameter or a table
        // field with a length checks it (corpus PR 3056, codeunit "LT Y58 Sku Id Destinations"). Another slot with a
        // length is not served: a local variable, a local array element and a return value hold all 38 characters in BC
        // at any length (same codeunit), and the rest is not measured. Nor is another Guid result into a Text measured.
        // All of those keep the refusal of `fit`.
        // Taken, not read: a store inside the right side must not answer for the outer destination.
        let checked = std::mem::take(&mut self.dotnet.checked_store);
        if let Value::Guid(g) = &v
            && self.dotnet.sku_read == Some(graph_mock::SkuRead::Id)
            && (matches!(t, RtType::Text(None) | RtType::Code(None))
                || (matches!(t, RtType::Text(_) | RtType::Code(_)) && checked))
        {
            return fit(Value::Text(al_builtins::format::format_guid(g).into()), t);
        }
        // A null `string` assigned to a Text reads as the empty text, to a Variant as the empty
        // Variant (corpus:"Test DotNet Value Kinds", codeunit
        // 61400, `NullStringResult_IsEmptyInExpressions`: `Text := <null string>` has length 0 and
        // `Value := <null string>` is neither Text nor DotNet).
        // A String stored into a SecretText is its content, a null string an empty SecretText
        // (corpus:"Test DotNet Value Kinds"/QA_StringResult_IntoSecretText, QA_StringResult_IntoSecretText). Another kind is not pinned (`fit`).
        if matches!(t, RtType::Library(k) if k.as_str() == "SecretText") {
            let content = match &v {
                Value::Null if self.dotnet.null_string => Some(String::new()),
                Value::Text(s) => Some(s.to_string()),
                _ => None,
            };
            if let Some(content) = content {
                return Ok(Value::Library(
                    "SecretText".into(),
                    std::rc::Rc::new(std::cell::RefCell::new(al_builtins::value::LibraryValue::Text(
                        content.into(),
                    ))),
                ));
            }
        }
        if matches!(v, Value::Null) && self.dotnet.null_string {
            return match t {
                RtType::Text(_) | RtType::Code(_) => Ok(Value::Text(String::new().into())),
                _ => fit(v, t),
            };
        }
        fit(v, t)
    }

    /// `Expr::DotNetOperand`: the run-time kind of a `DotNet` value says what it is (ADR-024).
    /// The kinds the host returns by value are the AL values of the marshalling table
    /// (corpus:"Test DotNet Value Kinds", codeunit 61400,
    /// `ClrResults_ReadAsTheirAlKind`). An object is refused naming its CLR type; a null object is
    /// refused too, because `StrLen` and `Format` of one raise an error `asserterror` cannot catch
    /// and the other uses are not pinned.
    pub(crate) fn settle_operand(&mut self, v: Value, how: ir::OperandUse) -> Result<Value, Signal> {
        use ir::OperandUse as U;
        // Where the value of a coercion goes: the value itself is `dotnet_coerce`'s to check.
        if how == U::StoreChecked {
            self.dotnet.checked_store = true;
            return Ok(v);
        }
        if how == U::CodeKeyOrValue {
            // corpus PR 3056, codeunit "LT Y58 Sku Id Destinations": the upper-case `Code` key or value.
            al_builtins::assumptions::assume(al_builtins::assumptions::Assumption::MockGraphQuerySkuMembers);
        }
        match v {
            Value::Boolean(_)
            | Value::Integer(_)
            | Value::BigInteger(_)
            | Value::Decimal(_)
            | Value::Byte(_)
            | Value::Char(_)
            | Value::Date(..)
            | Value::Time(_)
            | Value::DateTime(_)
            | Value::Duration(_)
            | Value::Guid(_) => Ok(v),
            Value::Text(_) | Value::Code(_) => Ok(v),
            Value::Null if self.dotnet.null_string => match how {
                U::Variant => Ok(Value::Null),
                U::Strict | U::CodeKeyOrValue => unsupported(
                    "a null .NET string passed to a builtin: BC raises an error that asserterror cannot catch (not modeled)",
                ),
                _ => Ok(Value::Text(String::new().into())),
            },
            Value::Null => unsupported(
                "a null .NET object used as an operand: BC raises an error that asserterror cannot catch for Format and StrLen, and the other uses are not pinned",
            ),
            Value::DotNet(o) => match (&o.kind, how) {
                (_, U::Variant) => Ok(Value::DotNet(o)),
                // Order operators keep an enum an enum: `dotnet_order` compares members of one enum by number
                // (corpus:"LT XmlNodeType Order").
                (DotNetKind::Enum { .. }, U::Order) => Ok(Value::DotNet(o)),
                (DotNetKind::Enum { ordinal, .. }, U::Enum) => Ok(match i32::try_from(*ordinal) {
                    Ok(i) => Value::Integer(i),
                    Err(_) => Value::BigInteger(*ordinal),
                }),
                (DotNetKind::Enum { clr_type, .. }, _) => unsupported(format!(
                    "a .NET enum of CLR type {clr_type} used with an operator other than +, = and <> (not pinned)"
                )),
                (DotNetKind::Host { clr_type, .. }, _) => unsupported(format!(
                    "a DotNet object of CLR type {clr_type} used as an operand: only primitives and enums are operands (ADR-024)"
                )),
                (DotNetKind::Internal { type_name, .. }, _) => unsupported(format!(
                    "a DotNet object of CLR type {type_name} used as an operand: only primitives and enums are operands (ADR-024)"
                )),
            },
            other => unsupported(format!("{} used as a DotNet operand", other.describe())),
        }
    }
}

/// `=` with a settled `DotNet` operand: two texts compare as CLR strings, so by case
/// (corpus:"Test DotNet Value Kinds", codeunit 61400,
/// `IntegerProperties_TakePartInIntegerExpressions_AndStringCompareIsCaseSensitive`); any other
/// pair compares as AL does.
/// `<`, `<=`, `>`, `>=` with a settled `DotNet` operand. Two members of one .NET enum order by number
/// (corpus:"LT XmlNodeType Order": `Element < Attribute`,
/// `Attribute > Element`, `Element <= Element` are Yes). Two texts order as .NET orders them only when
/// that is certain: the corpus pins lower case ASCII words (DotNetOperandStringLess.al, 61407), where an ordinal
/// and a culture order agree, so any text with another character, or where the ordinal order and AL's
/// case-insensitive order differ, is refused. Everything else orders as AL does.
pub(crate) fn dotnet_order(l: &Value, r: &Value) -> Result<std::cmp::Ordering, Signal> {
    match (l, r) {
        (Value::DotNet(a), Value::DotNet(b)) => match (&a.kind, &b.kind) {
            (
                DotNetKind::Enum {
                    clr_type: ta,
                    ordinal: oa,
                    ..
                },
                DotNetKind::Enum {
                    clr_type: tb,
                    ordinal: ob,
                    ..
                },
            ) if ta == tb => Ok(oa.cmp(ob)),
            _ => unsupported("ordering two .NET values that are not members of one enum (not pinned)"),
        },
        (Value::DotNet(_), _) | (_, Value::DotNet(_)) => {
            unsupported("ordering a .NET enum against a value that is not a member of it (not pinned)")
        }
        (Value::Text(a) | Value::Code(a), Value::Text(b) | Value::Code(b)) => {
            let plain = |s: &str| s.bytes().all(|c| c.is_ascii_alphanumeric());
            let ordinal = a.as_str().cmp(b.as_str());
            if plain(a.as_str()) && plain(b.as_str()) && ordinal == a.to_ascii_lowercase().cmp(&b.to_ascii_lowercase())
            {
                Ok(ordinal)
            } else {
                unsupported("ordering .NET strings whose order is not the same under every reading (not pinned)")
            }
        }
        _ => ops::compare_operator(l, r, true),
    }
}

pub(crate) fn dotnet_equal(l: &Value, r: &Value) -> Result<bool, Signal> {
    match (l, r) {
        (Value::Text(a) | Value::Code(a), Value::Text(b) | Value::Code(b)) => Ok(a == b),
        _ => Ok(ops::compare(l, r)? == std::cmp::Ordering::Equal),
    }
}

/// Why a host call of a `foreach` failed: the host refused it, or the .NET code threw.
enum MoveNextFailure {
    Refused(Signal),
    Exception(al_host::dotnet::DotNetException),
}

impl MoveNextFailure {
    fn signal(self, clr_type: &str, member: &str) -> Signal {
        match self {
            MoveNextFailure::Refused(s) => s,
            MoveNextFailure::Exception(e) => Signal::unsupported(format!(
                "DotNet {clr_type}.{member} raised the .NET exception {}: {}; the text AL would see is not pinned (ADR-014 section 7)",
                e.clr_type, e.message
            )),
        }
    }
}

fn stream_failure<T>(clr_type: &str, r: Result<T, DotNetFailure>) -> Result<T, Signal> {
    match r {
        Ok(v) => Ok(v),
        Err(DotNetFailure::Refused(why)) => unsupported(format!("DotNet CopyStream on {clr_type}: {why}")),
        Err(DotNetFailure::Exception(e)) => unsupported(format!(
            "DotNet CopyStream on {clr_type} raised the .NET exception {}: {}; the text AL would see is not pinned (ADR-014 section 7)",
            e.clr_type, e.message
        )),
    }
}

/// The CLR type an AL primitive boxes to when a `DotNet` variable holds it.
fn boxed_clr_type(v: &Value) -> Option<&'static str> {
    Some(match v {
        Value::Boolean(_) => "System.Boolean",
        Value::Integer(_) => "System.Int32",
        Value::BigInteger(_) => "System.Int64",
        Value::Decimal(_) => "System.Decimal",
        Value::Byte(_) => "System.Byte",
        Value::Char(_) => "System.Char",
        Value::Text(_) | Value::Code(_) => "System.String",
        Value::DateTime(_) => "System.DateTime",
        Value::Duration(_) => "System.TimeSpan",
        Value::Guid(_) => "System.Guid",
        _ => return None,
    })
}

impl Session {
    /// Step 2 of the router: the policy (ADR-014 section 8), then the zone checks that also need the arguments
    /// (`zone_rules.rs`). `Err` is the refusal reason.
    fn policy_check(
        &self,
        policy: &Policy,
        target: &Target,
        clr_type: &str,
        member: &str,
        kind: MemberKind,
        values: &[Value],
    ) -> Result<(), String> {
        let assembly = match target {
            Target::Static(d) => Some(d.assembly.as_str()),
            _ => None,
        };
        let access = if kind == MemberKind::Construct {
            Access::Construct(values.len())
        } else if values.iter().any(|v| matches!(v, Value::Text(_) | Value::Code(_))) {
            Access::MemberWithText(member)
        } else {
            Access::Member(member)
        };
        policy.check(assembly, clr_type, access)?;
        self.zone_rules_check(policy, clr_type, member, target, values)
    }
}

fn host_target(t: &Target) -> DotNetTarget {
    match t {
        Target::Static(d) => DotNetTarget::Static(d.clone()),
        Target::Host(h, _) => DotNetTarget::Instance(*h),
        Target::Boxed(v, _) => DotNetTarget::Value(v.clone()),
        Target::Internal(..) => unreachable!("registry objects never reach the host"),
    }
}

fn prefix(e: Signal, shown: &str) -> Signal {
    match e {
        Signal::Unsupported(s) => Signal::Unsupported(s.map_reason(|s| format!("DotNet {shown}: {s}"))),
        other => other,
    }
}

/// The kind of a value, for messages.
fn kind_of(v: &Value) -> &'static str {
    match v {
        Value::Null => "null",
        Value::Boolean(_) => "Boolean",
        Value::Integer(_) => "Integer",
        Value::BigInteger(_) => "BigInteger",
        Value::Decimal(_) => "Decimal",
        Value::Byte(_) => "Byte",
        Value::Char(_) => "Char",
        Value::Text(_) => "Text",
        Value::Code(_) => "Code",
        Value::Date(..) => "Date",
        Value::Time(_) => "Time",
        Value::DateTime(_) => "DateTime",
        Value::Duration(_) => "Duration",
        Value::Guid(_) => "Guid",
        Value::DotNet(_) => "DotNet object",
        _ => "value",
    }
}

/// Stores a .NET result into a slot of type `t`. The kinds must fit exactly (Text and Code,
/// numbers widening); BC's conversion of a .NET result to a differently typed AL variable is not
/// pinned, so anything else is Unsupported (ADR-014 section 4).
pub(crate) fn fit(v: Value, t: &RtType) -> Result<Value, Signal> {
    use RtType as T;
    // A .NET Int64 into an Integer: the number when it fits, else an overflow error and the slot keeps its value
    // (corpus:"LT Y51 DotNet Int64"/DnInt64_IntoInteger_InRange, corpus:"LT Y51 DotNet Int64"/TryAssign, corpus:"LT Y51 DotNet Int64"/Assign, corpus:"LT Y51 DotNet Int64"/DnInt64_IntoInteger_OutOfRange, corpus:"LT Y51 DotNet Int64"/GetLen, corpus:"LT Y51 DotNet Int64"/DnZipEntryLength_IntoIntegerVarParam, also through a var parameter).
    if let (Value::BigInteger(n), T::Integer) = (&v, t) {
        return match i32::try_from(*n) {
            Ok(i) => Ok(Value::Integer(i)),
            Err(_) => al_builtins::native::raise(
                format!("Overflow under conversion of System.Int64 value {n} to System.Int32."),
                "ConversionCast",
            ),
        };
    }
    let ok = matches!(
        (&v, t),
        (_, T::Variant)
            | (Value::DotNet(_) | Value::Null, T::DotNet(_))
            | (Value::Text(_) | Value::Code(_), T::Text(_) | T::Code(_))
            | (Value::Boolean(_), T::Boolean)
            | (Value::Integer(_) | Value::Byte(_), T::Integer)
            | (Value::Integer(_) | Value::BigInteger(_) | Value::Byte(_), T::BigInteger)
            | (
                Value::Integer(_) | Value::BigInteger(_) | Value::Byte(_) | Value::Decimal(_),
                T::Decimal
            )
            | (Value::Byte(_), T::Byte)
            | (Value::Char(_), T::Char)
            | (Value::Date(..), T::Date)
            | (Value::DateTime(_), T::DateTime)
            | (Value::Time(_), T::Time)
            | (Value::Duration(_), T::Duration)
            | (Value::Guid(_), T::Guid)
    ) || (matches!(t, T::DotNet(_)) && boxed_clr_type(&v).is_some())
        // A .NET enum into an Integer or a BigInteger: its number (`ops::convert`, corpus:"LT SG DotNet Enum Integer"/SG_DotNetEnum_IntoInteger, corpus:"LT SG DotNet Enum Integer"/TryParse, corpus:"LT SG DotNet Enum Integer"/SG_DotNetEnum_JTokenTypeIntoInteger).
        || (matches!(t, T::Integer | T::BigInteger)
            && matches!(&v, Value::DotNet(o) if matches!(o.kind, DotNetKind::Enum { .. })));
    if !ok {
        return unsupported(format!(
            "a .NET result of kind {} stored into {t}: BC's conversion is not pinned (ADR-014 section 4)",
            kind_of(&v),
            t = t.describe()
        ));
    }
    match (&v, t) {
        // A DotNet variable holds the primitive a member returned (ADR-024).
        (_, T::DotNet(_)) => Ok(v),
        _ => ops::convert(v, t),
    }
}

/// Marks `blob` as holding bytes a .NET call wrote over after its bridge had handed them back: reading it is refused, as what it
/// holds then is not pinned (al-runner issue 7947).
fn mark_overwritten(blob: &BlobRef) {
    blob.borrow_mut()
        .put_mark(al_builtins::stream::DOTNET_BRIDGE_OVERWRITTEN.into());
}

/// Whether saved bytes hold `CARRIED_TEXT_MARK` (U+FDD1) in UTF-8, UTF-16 little endian or UTF-16 big endian.
fn holds_carried_text(bytes: &[u8]) -> bool {
    let mut utf8 = [0u8; 3];
    let utf8 = al_builtins::native::CARRIED_TEXT_MARK
        .encode_utf8(&mut utf8)
        .as_bytes()
        .to_vec();
    let unit = al_builtins::native::CARRIED_TEXT_MARK as u32 as u16;
    let (le, be) = (unit.to_le_bytes(), unit.to_be_bytes());
    bytes.windows(3).any(|w| w == utf8.as_slice()) || bytes.windows(2).any(|w| w == le || w == be)
}

/// Whether this .NET member opens a file by a path given as its first argument (ADR-056): XmlDocument.Load and Save, the
/// path constructors of the stream and XML reader and writer classes, the static XmlReader/XmlWriter.Create, XDocument and
/// XElement Load and Save, XslCompiledTransform.Load and Transform, and the OpenXml WorkbookWriter.Create and Open and
/// WorkbookReader.Open (their stream forms take no text and are not matched: the first argument is no path). System.IO.File, Directory, FileInfo,
/// DirectoryInfo and FileStream are refused by the policy as a whole.
const WORKBOOK_WRITER: &str = "Microsoft.Dynamics.Nav.OpenXml.Spreadsheet.WorkbookWriter";
const WORKBOOK_READER: &str = "Microsoft.Dynamics.Nav.OpenXml.Spreadsheet.WorkbookReader";
const WORKSHEET_WRITER: &str = "Microsoft.Dynamics.Nav.OpenXml.Spreadsheet.WorksheetWriter";
const WORKSHEET_READER: &str = "Microsoft.Dynamics.Nav.OpenXml.Spreadsheet.WorksheetReader";

/// The types whose `Clear` only unassigns the variable: the object is not disposed, and another variable or an object that holds
/// it keeps using it. A Reference after Clear: IsNull, still counted in the SignedXml it was added to, a second variable reads its
/// Uri and transforms, Clear twice is fine (al-language-onprem-dotnet corpus:"LT CSR Clear Xml Reference"/Clear_ReferenceAddedToSignedXml_SignatureStillComputes, corpus:"LT CSR Clear Xml Reference"/Clear_Reference_OtherHolders, corpus:"LT CSR Clear Xml Reference"/Clear_Reference_NeverAdded_NeverAssigned_Twice, steps 1, 2,
/// 3 and 7, AL Runner issue 7394; System Application's "SignedXml Impl." clears its Reference after AddReference). A SignedXml
/// after Clear: a second variable still computes the signature (corpus:"LT CSR Clear Xml Reference"/Clear_Reference_OtherHolders, step 5). Clear of the RSA key disposes it (corpus:"LT CSR Clear Xml Reference"/Clear_ReferenceAddedToSignedXml_SignatureStillComputes, step
/// 6), so key types are not listed.
const CLEAR_ONLY_UNASSIGNS: &[&str] = &[
    "System.Security.Cryptography.Xml.Reference",
    "System.Security.Cryptography.Xml.SignedXml",
];

fn opens_file_by_path(clr_type: &str, member: &str, kind: MemberKind) -> bool {
    let t = clr_type.to_ascii_lowercase();
    let m = member.to_ascii_lowercase();
    match kind {
        MemberKind::Construct => matches!(
            t.as_str(),
            "system.io.streamreader"
                | "system.io.streamwriter"
                | "system.xml.xmltextreader"
                | "system.xml.xmltextwriter"
        ),
        MemberKind::Call => matches!(
            (t.as_str(), m.as_str()),
            ("system.xml.xmldocument", "load" | "save")
                | ("system.xml.xmlreader" | "system.xml.xmlwriter", "create")
                | (
                    "system.xml.linq.xdocument" | "system.xml.linq.xelement",
                    "load" | "save"
                )
                | ("system.xml.xsl.xslcompiledtransform", "load" | "transform")
                | (
                    "microsoft.dynamics.nav.openxml.spreadsheet.workbookwriter",
                    "create" | "open"
                )
                | ("microsoft.dynamics.nav.openxml.spreadsheet.workbookreader", "open")
        ),
        _ => false,
    }
}

/// Whether .NET member `member` of type `clr_type` (`None`: a constructor), called with `args` arguments, is a call the
/// stop of install code does not count as a host call (`DotNetState::host_calls`, ADR-079 amendment 1): a pure framework
/// member listed in al-host `inproc.txt` (ADR-038 section 1), which reads and writes only .NET objects of the session, or
/// a server class member whose implementation here keeps nothing (`server_classes::keeps_nothing`).
fn member_kept_at_stop(clr_type: &str, member: Option<&str>, args: usize) -> bool {
    al_host::inproc::lists(clr_type, member, args) || member.is_some_and(|m| server_classes::keeps_nothing(clr_type, m))
}
