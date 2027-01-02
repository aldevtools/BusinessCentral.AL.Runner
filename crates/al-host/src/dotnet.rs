//! The `DotNet` provider seam (ADR-014 section 2).
//!
//! Plain data and two traits. Nothing here touches the OS: a front end that can start a
//! process (`al-test-cli`) implements [`DotNetHost`]; the VM only sees the trait.
//!
//! Entry points: `DotNetType`, `DotNetHandle`, `DotNetValue`, `DotNetArg`.

use std::fmt;

/// What a `dotnet { }` block declares for one alias.
#[derive(Debug, Clone, PartialEq, Eq, Hash, Default)]
pub struct DotNetType {
    pub assembly: String,
    pub version: Option<String>,
    pub culture: Option<String>,
    pub public_key_token: Option<String>,
    /// The CLR type name. Generic names keep the CLR spelling (``List`1[System.String]``).
    pub name: String,
}

impl fmt::Display for DotNetType {
    fn fmt(&self, f: &mut fmt::Formatter<'_>) -> fmt::Result {
        write!(f, "{} ({})", self.name, self.assembly)
    }
}

/// A reference to an object that lives in the host. Unique per session, never reused.
pub type DotNetHandle = u64;

/// A value on the wire between the VM and the host (ADR-014 section 4).
#[derive(Debug, Clone, PartialEq)]
pub enum DotNetValue {
    Null,
    /// A null whose declared CLR type is `string` (ADR-024). BC reads it as an empty text in an
    /// expression and as an empty Variant when assigned; a null of any other type is `Null`.
    /// Only the host sends it, never the VM.
    NullString,
    Bool(bool),
    Byte(u8),
    Char(u16),
    Int32(i32),
    Int64(i64),
    /// Decimal as its exact text, so no float round trip.
    Decimal(String),
    /// Text and Code.
    Str(String),
    /// `System.DateTime` as ticks of 100 ns since 0001-01-01, kind unspecified.
    DateTime(i64),
    /// `System.DateTime` as ticks, kind `Utc`. Only the VM sends it, for the calls `al-vm` `dotnet/zone_rules.rs` names.
    DateTimeUtc(i64),
    /// `System.TimeSpan` in ticks of 100 ns.
    TimeSpan(i64),
    Guid([u8; 16]),
    /// A .NET enum value: CLR type name, member name, underlying ordinal.
    Enum {
        ty: String,
        name: String,
        ordinal: i64,
    },
    /// An object held by the host; `ty` is its CLR type name.
    Handle {
        handle: DotNetHandle,
        ty: String,
    },
    /// An AL `InStream` handed to .NET: the unread bytes (section 4, streams).
    InStream(Vec<u8>),
    /// An AL `InStream` that stands after its first byte, handed to .NET: all its bytes and its read position. BC hands .NET the
    /// Blob's own seekable stream (corpus:"LT SG DotNet Streams"/SG_OutStreamToStream_Describe), so .NET code can seek back before the position (Excel Buffer's
    /// SelectSheetsNameStream then OpenBookStream on one InStream, al-runner issue 7134). The host's stream starts at `at`; what
    /// the host reports as consumed for it is its position in `bytes`.
    InStreamAt {
        bytes: Vec<u8>,
        at: usize,
    },
    /// An AL `OutStream` handed to .NET: the host creates a writable bridge stream.
    OutStream,
    /// An AL `OutStream` whose Blob already holds the bytes, written up to their end: the host's bridge starts with them and
    /// stands at their end, so .NET can seek back and read them (BC hands .NET the Blob's own read, write and seek stream;
    /// al-runner issue 6317). Writing over them is refused by the host.
    OutStreamWith(Vec<u8>),
    /// `OutStreamWith` for the stream of a fresh `CreateOutStream` handed to a ZipArchive in Update mode (al-vm `zip_blob_writes`,
    /// assumption `zip-blob-writes`): the host may then let the two- and three-argument archive rewrite the bytes.
    OutStreamFresh(Vec<u8>),
}

/// An argument: a value plus whether the AL caller passed a variable that .NET may write back.
#[derive(Debug, Clone, PartialEq)]
pub struct DotNetArg {
    pub value: DotNetValue,
    pub by_ref: bool,
}

/// What a call is made on.
#[derive(Debug, Clone, PartialEq)]
pub enum DotNetTarget {
    Static(DotNetType),
    Instance(DotNetHandle),
    /// A primitive an AL `DotNet` variable holds (ADR-024): the host boxes it for the call.
    Value(DotNetValue),
}

/// What the host did with AL streams during one call (ADR-014 section 4, "Streams").
#[derive(Debug, Clone, PartialEq, Default)]
pub struct StreamEffects {
    /// Per `InStream` argument position: how many bytes .NET consumed.
    pub consumed: Vec<(usize, usize)>,
    /// `OutStream` arguments of this call, as (argument position, bridge id). The bridge lives
    /// until the session ends; the VM keeps the AL stream that belongs to the id.
    pub bridges: Vec<(usize, u64)>,
    /// Bytes written into any live bridge since the last reply, by bridge id.
    pub written: Vec<(u64, Vec<u8>)>,
    /// The bridges a .NET write went over bytes they had handed back, or set below them, since the last reply: the VM marks
    /// their Blobs (`al_builtins::stream::DOTNET_BRIDGE_OVERWRITTEN`).
    pub overwritten: Vec<u64>,
    /// The bridges whose whole content a writer the helper allows rewrote, as (bridge id, bytes the Blob held before the call,
    /// the whole new content, which writer, `None` for a tag the VM does not know): the VM replaces the Blob's bytes when its
    /// gate for that writer holds.
    pub replaced: Vec<(u64, usize, Vec<u8>, Option<Rewrite>)>,
    /// The helper bound an AL Text argument to a `System.Guid` parameter (assumption `dotnet-text-argument-as-guid`); the VM marks it.
    pub text_converted_to_guid: bool,
    /// The helper used the accessor of a base declaration of a property the runtime type overrides with the other accessor only;
    /// the VM gates it (`al-vm` `dotnet/one_accessor.rs`).
    pub walked: Option<Accessor>,
}

/// A property accessor the helper took from the declaration a one-accessor override overrides (`StreamEffects::walked`,
/// `DotNetException::walked`).
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum Accessor {
    Get,
    Set,
}

impl Accessor {
    /// The helper's tag: "get" or "set"; any other tag is none.
    pub fn from_tag(tag: &str) -> Option<Accessor> {
        [Accessor::Get, Accessor::Set].into_iter().find(|a| a.tag() == tag)
    }

    /// The helper's tag (`from_tag`).
    pub fn tag(self) -> &'static str {
        match self {
            Accessor::Get => "get",
            Accessor::Set => "set",
        }
    }
}

/// Which writer rewrote a bridge's handed-back bytes (`StreamEffects::replaced`).
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum Rewrite {
    /// The Dispose of a ZipArchive made in Update mode by the four-argument constructor (al-runner issue 8360).
    ZipUpdate4,
    /// The Dispose of a ZipArchive made in Update mode by the two- or three-argument constructor.
    ZipUpdate,
    /// A StreamWriter made with the stream alone, after AL set the stream's Position to 0 or called its SetLength.
    Overwrite,
}

impl Rewrite {
    /// The helper's tag: "update4", "update" or "overwrite"; another tag is none of them.
    pub fn from_tag(tag: &str) -> Option<Rewrite> {
        match tag {
            "update4" => Some(Rewrite::ZipUpdate4),
            "update" => Some(Rewrite::ZipUpdate),
            "overwrite" => Some(Rewrite::Overwrite),
            _ => None,
        }
    }
}

#[derive(Debug, Clone, PartialEq)]
pub struct DotNetReply {
    pub value: DotNetValue,
    /// New values of by-reference arguments, by argument position.
    pub by_ref: Vec<(usize, DotNetValue)>,
    pub streams: StreamEffects,
}

impl DotNetReply {
    pub fn value(value: DotNetValue) -> Self {
        DotNetReply {
            value,
            by_ref: Vec::new(),
            streams: StreamEffects::default(),
        }
    }
}

/// Which formats of a region's culture .NET code read (`DotNetSession::set_region_culture`).
#[derive(Debug, Clone, Copy, PartialEq, Eq, Default)]
pub struct RegionUse {
    pub dates: bool,
    /// The number formats, or anything else of the culture but its name.
    pub numbers: bool,
}

/// A .NET exception, with its inner exceptions (outermost first).
#[derive(Debug, Clone, PartialEq, Default)]
pub struct DotNetException {
    pub clr_type: String,
    pub message: String,
    pub inner: Vec<(String, String)>,
    /// What the request called when the code threw: `constructor`, `method` (a method called as one) or `property` (a
    /// property read by a get). Empty for any other binding (an indexer, a setter, a property reached through a call, a member
    /// with a ref or out parameter).
    pub bound: String,
    /// The member was written in another letter case than its .NET name.
    pub folded: bool,
    /// The accessor that threw came from a base declaration (`StreamEffects::walked`).
    pub walked: Option<Accessor>,
}

impl fmt::Display for DotNetException {
    fn fmt(&self, f: &mut fmt::Formatter<'_>) -> fmt::Result {
        write!(f, "{}: {}", self.clr_type, self.message)
    }
}

#[derive(Debug, Clone, PartialEq)]
pub enum DotNetFailure {
    /// The call cannot be served here: no .NET, type or member not found, sidecar died, ...
    Refused(String),
    /// The called .NET code threw.
    Exception(DotNetException),
}

impl fmt::Display for DotNetFailure {
    fn fmt(&self, f: &mut fmt::Formatter<'_>) -> fmt::Result {
        match self {
            DotNetFailure::Refused(why) => f.write_str(why),
            DotNetFailure::Exception(e) => e.fmt(f),
        }
    }
}

/// Why the host cannot serve any call in this run. The text finishes the sentence
/// `DotNet 'T' ...` (ADR-014 section 11): `needs a .NET host; none is configured`.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct DotNetUnavailable(pub String);

impl fmt::Display for DotNetUnavailable {
    fn fmt(&self, f: &mut fmt::Formatter<'_>) -> fmt::Result {
        f.write_str(&self.0)
    }
}

/// Per-session settings. Additive: new fields get defaults.
#[derive(Debug, Clone, Default)]
pub struct DotNetSessionConfig {}

pub trait DotNetSession {
    fn construct(&mut self, ty: &DotNetType, args: Vec<DotNetArg>) -> Result<DotNetReply, DotNetFailure>;
    fn invoke(
        &mut self,
        target: DotNetTarget,
        member: &str,
        args: Vec<DotNetArg>,
    ) -> Result<DotNetReply, DotNetFailure>;
    /// `invoke` of a generic method whose one type parameter is its return type, closed over `type_arg` (the declared type
    /// of the DotNet variable the result is stored into). The default refuses.
    fn invoke_generic(
        &mut self,
        _target: DotNetTarget,
        member: &str,
        _type_arg: &DotNetType,
        _args: Vec<DotNetArg>,
    ) -> Result<DotNetReply, DotNetFailure> {
        Err(DotNetFailure::Refused(format!(
            "this host cannot close the generic method '{member}'"
        )))
    }
    fn get_property(&mut self, target: DotNetTarget, name: &str) -> Result<DotNetReply, DotNetFailure>;
    /// The next request may take this accessor from the declaration a one-accessor override overrides (`StreamEffects::walked`);
    /// with `None`, and on every later request, it may not. The VM decides before the call (`al-vm` `dotnet/one_accessor.rs`),
    /// so an unmeasured accessor never runs. The default ignores it: such a host never walks.
    fn permit_walk(&mut self, _accessor: Option<Accessor>) {}
    fn set_property(
        &mut self,
        target: DotNetTarget,
        name: &str,
        value: DotNetValue,
    ) -> Result<DotNetReply, DotNetFailure>;
    /// Appends `bytes` to the .NET stream held under `handle` (ADR-024, `CopyStream` into a
    /// `DotNet` stream). The default refuses; a handle that is not a `System.IO.Stream` is
    /// refused with its CLR type.
    fn stream_write(&mut self, _handle: DotNetHandle, _bytes: &[u8]) -> Result<(), DotNetFailure> {
        Err(DotNetFailure::Refused("this host cannot copy a stream".into()))
    }
    /// Reads from the .NET stream held under `handle` (ADR-024, `CopyStream` out of a `DotNet`
    /// stream). A `MemoryStream` read without a count returns the whole stream whatever its position
    /// and leaves the position at 0; with a count it reads from the position and the position
    /// follows. The default refuses.
    fn stream_read(&mut self, _handle: DotNetHandle, _max: Option<usize>) -> Result<Vec<u8>, DotNetFailure> {
        Err(DotNetFailure::Refused("this host cannot copy a stream".into()))
    }
    /// Writes `bytes` into the `byte[]` held under `handle`, from index `at` on; the caller has checked that they fit. The
    /// default makes a second array from Base64 and copies it with `Array.Copy`.
    fn array_write(&mut self, handle: DotNetHandle, at: usize, bytes: &[u8]) -> Result<(), DotNetFailure> {
        let arg = |value| DotNetArg { value, by_ref: false };
        let array = |handle| {
            arg(DotNetValue::Handle {
                handle,
                ty: "System.Byte[]".into(),
            })
        };
        let int = |n: usize| match i32::try_from(n) {
            Ok(n) => Ok(arg(DotNetValue::Int32(n))),
            Err(_) => Err(DotNetFailure::Refused("a byte array index past Int32".into())),
        };
        let text = arg(DotNetValue::Str(crate::inproc::to_base64(bytes)));
        let made = self.invoke(
            DotNetTarget::Static(crate::inproc::net_type("System.Convert")),
            "FromBase64String",
            vec![text],
        )?;
        let DotNetValue::Handle { handle: from, .. } = made.value else {
            return Err(DotNetFailure::Refused("Convert.FromBase64String gave no array".into()));
        };
        let copied = self.invoke(
            DotNetTarget::Static(crate::inproc::net_type("System.Array")),
            "Copy",
            vec![array(from), int(0)?, array(handle), int(at)?, int(bytes.len())?],
        );
        self.release(&[from]);
        copied.map(|_| ())
    }
    /// Whether `handle` is a `TimeZoneInfo` this session made in process for the id `UTC` and still holds (ADR-038
    /// amendment 2026-10-27): its `GetUtcOffset(DateTime)` is 0 at any instant, from no host data. The default: no.
    fn is_in_process_utc_zone(&self, _handle: DotNetHandle) -> bool {
        false
    }
    /// The id `FindSystemTimeZoneById` was asked for the `TimeZoneInfo` behind `handle`, which this session still holds;
    /// `None` for any other object and for a zone got another way. The default: not known.
    fn zone_id(&self, _handle: DotNetHandle) -> Option<String> {
        None
    }
    /// Whether the host's current culture is still the object it started with (en-US, ADR-014 section 9) and every
    /// property of its date and time formats still has its start value: no AL code of this session or of an earlier one
    /// changed them, or it set them back. The default, and any host that cannot tell: no.
    fn formatting_at_start(&mut self) -> bool {
        false
    }
    /// Makes .NET's own culture of `region` the host's current culture, or with `None` puts the session's culture back
    /// (al-vm `reports/dotnet_culture.rs`). The default refuses: a host that cannot do it would answer in another culture.
    fn set_region_culture(&mut self, _region: Option<&str>) -> Result<(), DotNetFailure> {
        Err(DotNetFailure::Refused(
            "this host cannot switch the culture of a report".into(),
        ))
    }
    /// The formats of a region's culture that code read since the last call of this. The default: a host without regions.
    fn take_region_use(&mut self) -> RegionUse {
        RegionUse::default()
    }
    /// Drops host objects. Called before the next call and when the session closes.
    fn release(&mut self, handles: &[DotNetHandle]);
    /// Ends the host side for this session (the sidecar process).
    fn close(self: Box<Self>);
}

pub trait DotNetHost: Send + Sync {
    /// Cheap and cached. `Err` means every `DotNet` call in this run is refused.
    fn availability(&self) -> Result<(), DotNetUnavailable>;
    /// One per VM session. Starts nothing until the first call.
    fn open_session(&self, cfg: &DotNetSessionConfig) -> Box<dyn DotNetSession>;
    /// What runs the calls, as text: the .NET runtime, the helper and where it finds assemblies. Two hosts with the
    /// same text answer a call that depends on its arguments alone the same (the key of the kept install baseline).
    /// `None`: the host cannot say.
    fn identity(&self) -> Option<String> {
        None
    }
}

/// The default host: no .NET. Core tests and a WASM build use it.
#[derive(Debug, Clone, Copy, Default)]
pub struct NoDotNet;

impl DotNetHost for NoDotNet {
    fn availability(&self) -> Result<(), DotNetUnavailable> {
        Err(DotNetUnavailable("needs a .NET host; none is configured".into()))
    }
    fn open_session(&self, _cfg: &DotNetSessionConfig) -> Box<dyn DotNetSession> {
        Box::new(NoDotNetSession)
    }
}

struct NoDotNetSession;

impl NoDotNetSession {
    fn refuse<T>() -> Result<T, DotNetFailure> {
        Err(DotNetFailure::Refused("needs a .NET host; none is configured".into()))
    }
}

impl DotNetSession for NoDotNetSession {
    fn construct(&mut self, _: &DotNetType, _: Vec<DotNetArg>) -> Result<DotNetReply, DotNetFailure> {
        Self::refuse()
    }
    fn invoke(&mut self, _: DotNetTarget, _: &str, _: Vec<DotNetArg>) -> Result<DotNetReply, DotNetFailure> {
        Self::refuse()
    }
    fn get_property(&mut self, _: DotNetTarget, _: &str) -> Result<DotNetReply, DotNetFailure> {
        Self::refuse()
    }
    fn set_property(&mut self, _: DotNetTarget, _: &str, _: DotNetValue) -> Result<DotNetReply, DotNetFailure> {
        Self::refuse()
    }
    /// Every call is refused, so none can answer in the wrong culture; the in-process stand-ins above this host depend on none.
    fn set_region_culture(&mut self, _: Option<&str>) -> Result<(), DotNetFailure> {
        Ok(())
    }
    fn release(&mut self, _: &[DotNetHandle]) {}
    fn close(self: Box<Self>) {}
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn the_default_host_is_unavailable_and_refuses_every_call() {
        let host = NoDotNet;
        assert_eq!(
            host.availability(),
            Err(DotNetUnavailable("needs a .NET host; none is configured".into()))
        );
        let mut s = host.open_session(&DotNetSessionConfig::default());
        let ty = DotNetType {
            assembly: "netstandard".into(),
            name: "System.Convert".into(),
            ..Default::default()
        };
        let want = Err(DotNetFailure::Refused("needs a .NET host; none is configured".into()));
        assert_eq!(
            s.invoke(DotNetTarget::Static(ty.clone()), "ToBase64String", vec![]),
            want
        );
        assert_eq!(s.construct(&ty, vec![]), want);
        assert_eq!(s.get_property(DotNetTarget::Instance(1), "Length"), want);
        assert_eq!(s.set_region_culture(Some("en-US")), Ok(()));
        s.release(&[1, 2]);
        s.close();
    }
}
