use super::*;
use crate::assumptions::{Assumption, assume};
use crate::library_kind::LibraryKind;
use crate::value::TextConstFrom;

pub(super) fn abs(_: &mut dyn Ctx, _: Option<&mut Value>, args: &mut [Value]) -> Result<Value, Signal> {
    Ok(match &args[0] {
        Value::Decimal(d) => Value::Decimal(d.abs()),
        // Abs keeps the type of its argument: `V := Abs(I)` holds an Integer and `Abs(Bi)` a BigInteger
        // (corpus:"LT P89 Is Misc"/NearTypes_TextVsCode_IntegerVsBigInteger `abs_int`, `abs_bigint`).
        Value::Integer(i) => match i.checked_abs() {
            Some(n) => Value::Integer(n),
            // corpus:"LT ScT Int Arith"/Integer_Overflow `abs_min`.
            None => {
                return raise(
                    "Negating the minimum value of a twos complement number is invalid.",
                    "AL:Overflow",
                );
            }
        },
        Value::BigInteger(i) => match i.checked_abs() {
            Some(n) => Value::BigInteger(n),
            None => return unsupported("Abs of the smallest BigInteger (the overflow error is not pinned)"),
        },
        // A Duration takes the BigInteger overload: its milliseconds (corpus:"LT P146 Abs Duration",
        // corpus:"LT P146 Abs Dur BigInt").
        other => return abs_other(other),
    })
}

/// `Abs(FR.Value())` (the lowering's id when the argument is written as a `FieldRef.Value()` call): a Date, Time or
/// DateTime raises as its conversion into a Decimal does
/// (recordref-fieldref/fieldref-value-convert/FvcTemporalIntoNumberPlaces.al:322-354 `abs`, corpus PR 1629;
/// `fieldref_value_temporal::temporal_into_number`); any other value as [`abs`]. Into a Decimal the gate of the major
/// split is not read (it splits only a DateTime into an Option), but the run's gate is passed all the same.
pub(super) fn abs_field_value(c: &mut dyn Ctx, r: Option<&mut Value>, args: &mut [Value]) -> Result<Value, Signal> {
    let from28 = c.gate(al_version::Gate::FieldRefTextNumberEvaluateErrorFrom28);
    let ctx: &dyn crate::format::FormatCtx = &*c;
    let unmeasured = crate::fieldref_value_temporal::unmeasured(true, c.supported_major(), ctx);
    let decimal = crate::value::RtType::Decimal;
    match crate::fieldref_value_temporal::temporal_into_number(&args[0], &decimal, from28, ctx, unmeasured) {
        Some(r) => r,
        None => abs(c, r, args),
    }
}

/// `Abs` of a Duration is the BigInteger of its milliseconds: `Format(Abs(D))` is `1500`, assigned to a Decimal it is `1,500`
/// (corpus:"LT P146 Abs Duration"/P146_Abs_Duration_ResultFormats, corpus:"LT P146 Abs Dur BigInt").
#[cold]
#[inline(never)]
pub(super) fn abs_other(v: &Value) -> Result<Value, Signal> {
    match v {
        Value::Duration(ms) => Ok(Value::BigInteger(ms.abs())),
        other => unsupported(format!("Abs of {}", other.describe())),
    }
}

/// `Variant2Date(Variant)`: the Date a Variant holds (corpus:"Test Final Coverage"/Variant2Date_WithValidDateVariant_ReturnsDate).
/// A DateTime gives its date part and every other content raises InvalidType, through the assumption
/// `variant-to-date-time-contents` (datatypes/system/data-type/Variant2DateTimeSources.al, corpus PR 2963).
pub(super) fn variant_2_date(c: &mut dyn Ctx, _: Option<&mut Value>, args: &mut [Value]) -> Result<Value, Signal> {
    match args.first() {
        Some(d @ Value::Date(..)) => Ok(d.clone()),
        Some(Value::DateTime(_)) => {
            assume(Assumption::VariantToDateTimeContents);
            crate::datefns::dt2date(c, None, args)
        }
        other => not_of_variant_type(c, "Variant2Date", "NavDate", other),
    }
}

/// `Variant2Time(Variant)`: the Time a Variant holds (corpus:"Test Final Coverage"/Variant2Time_WithValidTimeVariant_ReturnsTime).
/// The other contents follow [`variant_2_date`].
pub(super) fn variant_2_time(c: &mut dyn Ctx, _: Option<&mut Value>, args: &mut [Value]) -> Result<Value, Signal> {
    match args.first() {
        Some(t @ Value::Time(_)) => Ok(t.clone()),
        Some(Value::DateTime(_)) => {
            assume(Assumption::VariantToDateTimeContents);
            crate::datefns::dt2time(c, None, args)
        }
        other => not_of_variant_type(c, "Variant2Time", "NavTime", other),
    }
}

/// `Variant2Date` and `Variant2Time` of a content they do not take: InvalidType for the measured contents
/// (Variant2DateTimeSources.al, Variant2DateTimeObjects.al and Variant2DateTimeKinds.al, corpus PR 2963), a refusal for every
/// other: among them a report or XmlPort, which BC does not store in a Variant, a page, a DotNet object and a test action.
#[cold]
#[inline(never)]
fn not_of_variant_type(c: &dyn Ctx, function: &str, class: &str, content: Option<&Value>) -> Result<Value, Signal> {
    use LibraryKind as K;
    use Value::*;
    let measured = match content {
        // A codeunit variable and an interface variable hold one; a report and an XmlPort variable do too.
        Some(Codeunit(instance)) => c.is_codeunit_instance(instance.borrow().object),
        // A TableFilter field's value.
        Some(Library(K::Other(name), _)) if name == "TableFilter" => true,
        // Measured for Variant2Date only.
        Some(Library(K::WebServiceActionContext, _)) => class == "NavDate",
        content => matches!(
            content,
            Some(
                Null | Date(..)
                    | Time(_)
                    | Integer(_)
                    | BigInteger(_)
                    | Decimal(_)
                    | Duration(_)
                    | Text(_)
                    | Code(_)
                    | TextConst(_, TextConstFrom::Label)
                    | Boolean(_)
                    | Guid(_)
                    | DateFormula(_)
                    | Option(..)
                    | CaptionedOption(_)
                    | Enum(..)
                    | Char(_)
                    | Byte(_)
                    | Record(_)
                    | List(_)
                    | Dictionary(_)
                    | Blob(_)
                    | Library(
                        K::RecordId
                            | K::RecordRef
                            | K::FieldRef
                            | K::KeyRef
                            | K::JsonObject
                            | K::JsonArray
                            | K::JsonToken
                            | K::JsonValue
                            | K::InStream
                            | K::OutStream
                            | K::File
                            | K::BigText
                            | K::TextBuilder
                            | K::Notification
                            | K::ErrorInfo
                            | K::FilterPageBuilder
                            | K::Version
                            | K::ModuleInfo
                            | K::ModuleDependencyInfo
                            | K::SessionSettings
                            | K::HttpHeaders
                            | K::Cookie
                            | K::XmlDocument
                            | K::XmlElement
                            | K::XmlNode
                            | K::XmlAttribute
                            | K::XmlAttributeCollection
                            | K::XmlCData
                            | K::XmlComment
                            | K::XmlDeclaration
                            | K::XmlDocumentType
                            | K::XmlNameTable
                            | K::XmlNamespaceManager
                            | K::XmlNodeList
                            | K::XmlProcessingInstruction
                            | K::XmlText
                            | K::Media
                            | K::MediaSet
                            | K::Blob,
                        _
                    )
            )
        ),
    };
    if !measured {
        return unsupported(format!(
            "{function} of {other} (the conversion error is not pinned)",
            other = content.describe()
        ));
    }
    assume(Assumption::VariantToDateTimeContents);
    raise(
        format!("The supplied object is not of type Microsoft.Dynamics.Nav.Runtime.{class}."),
        "InvalidType",
    )
}

/// `Clear(var X)` of a global `[WithEvents]` System.Timers.Timer with an Elapsed trigger (al-sema `lower/with_events.rs` picks
/// it): the variable becomes null (onprem-dotnet corpus:"N4 WE Elapsed Only"/ClearIt, corpus:"N4 WE With Disposed"/N4_WithEvents_ElapsedOnly_Helper).
pub(super) fn clear_with_events_timer(
    _: &mut dyn Ctx,
    _: Option<&mut Value>,
    args: &mut [Value],
) -> Result<Value, Signal> {
    match &args[0] {
        Value::Null => {}
        Value::DotNet(o) if matches!(&o.kind, crate::value::DotNetKind::Host { clr_type, .. } if clr_type == "System.Timers.Timer") =>
            {}
        other => {
            return unsupported(format!(
                "Clear of a WithEvents Timer variable that holds {}",
                other.describe()
            ));
        }
    }
    args[0] = Value::Null;
    Ok(Value::Null)
}

/// Whether `Clear` of the Blob buffer `b` empties it in place (every holder of the buffer sees it empty) rather than giving
/// the variable a new buffer: see the Blob arm of [`clear`].
pub fn blob_clears_in_place(ctx: &dyn Ctx, b: &crate::stream::BlobRef) -> bool {
    !b.borrow().temp_inserted && !ctx.xrec_holds_blob(b)
}

/// `Clear(var X)`: the default of the value's own kind. Records go to the VM.
pub(super) fn clear(ctx: &mut dyn Ctx, _: Option<&mut Value>, args: &mut [Value]) -> Result<Value, Signal> {
    let v = &mut args[0];
    *v = match v {
        Value::Record(_) => return ctx.record(RecordOp::Clear, Some(v), &mut []),
        // Clearing a RecordRef or a KeyRef gives a new handle that holds nothing, kept apart from one never opened or assigned
        // (`recordref_closed::cleared`).
        Value::Library(name, h) if matches!(name.as_str(), "RecordRef" | "KeyRef") => {
            let emptied = crate::recordref_closed::cleared(name.as_str() == "RecordRef", &h.borrow());
            Value::Library(name.clone(), std::rc::Rc::new(std::cell::RefCell::new(emptied)))
        }
        // Clearing a FieldRef closes it: a new handle that holds no field, kept apart from one never assigned.
        Value::Library(name @ crate::library_kind::LibraryKind::FieldRef, _) => {
            let emptied = crate::value::LibraryValue::EmptiedRef(crate::value::EmptiedRef::FieldRef);
            Value::Library(name.clone(), std::rc::Rc::new(std::cell::RefCell::new(emptied)))
        }
        Value::Library(name, _)
            if matches!(
                name.as_str(),
                "RecordId"
                    | "WebServiceActionContext"
                    | "SessionSettings"
                    // A cleared XML document, document type or declaration is an unassigned one (xml/xml/
                    // corpus:"LT P83 DocType Errors" Uninitialised_*, corpus:"LT P83 DocType Read": `Clear(Doc)`).
                    | "XmlDocument"
                    | "XmlDocumentType"
                    | "XmlDeclaration"
                    // corpus:"Test Clear Contracts"/Clear_TextBuilder_ResetsToEmpty.
                    | "TextBuilder"
                    | "Cookie"
                    | "JsonObject"
                    | "JsonArray"
                    | "JsonValue"
                    | "JsonToken"
            ) =>
        {
            let cleared = Value::Library(name.clone(), Default::default());
            crate::xml::mark_cleared(&cleared);
            cleared
        }
        // Clear empties the controls and leaves an assigned page caption alone
        // (corpus:"Test Filter Page Builder"/FilterPageBuilder_Clear_KeepsTheAssignedCaption).
        Value::Library(crate::library_kind::LibraryKind::FilterPageBuilder, cell) => {
            let caption = match &*cell.borrow() {
                crate::value::LibraryValue::FilterPageBuilder(s) => s.caption.clone(),
                _ => None,
            };
            let state = crate::value::LibraryValue::FilterPageBuilder(crate::value::FilterPageState {
                controls: Vec::new(),
                caption,
            });
            Value::Library(
                crate::library_kind::LibraryKind::FilterPageBuilder,
                std::rc::Rc::new(std::cell::RefCell::new(state)),
            )
        }
        Value::Boolean(_) => Value::Boolean(false),
        Value::Integer(_) => Value::Integer(0),
        Value::BigInteger(_) => Value::BigInteger(0),
        Value::Decimal(_) => Value::Decimal(Default::default()),
        Value::Byte(_) => Value::Byte(0),
        Value::Char(_) => Value::Char(0),
        Value::Text(_) => Value::Text(String::new().into()),
        Value::Code(_) => Value::Code(String::new().into()),
        Value::Date(..) => Value::Date(0, false),
        Value::Time(_) => Value::Time(0),
        Value::DateTime(_) => Value::DateTime(0),
        Value::Duration(_) => Value::Duration(0),
        Value::Guid(_) => Value::Guid([0; 16]),
        // The empty formula (corpus:"Probe DateFormula Duration"/DateFormula_EvaluateEmptyText_Succeeds_PrintsEmpty_CalcDateReturnsTheDate).
        Value::DateFormula(_) => Value::DateFormula(String::new()),
        Value::Option(_, m) => Value::Option(0, m.clone()),
        // A cleared Enum is the enum's initial value, ordinal 0, as a variable that was never assigned (`default_for`;
        // corpus:"BEI Blank Enum Init Tests" for the blank member reading as ordinal 0).
        Value::Enum(id, _) => Value::Enum(*id, 0),
        // A cleared List or Dictionary is a new, empty one (corpus:"Test Clear Contracts"/Clear_List_ResetsToEmpty, corpus:"Test Clear Contracts"/Clear_Dictionary_ResetsToEmpty,
        // corpus:"Test List ByRef Contracts"/ClearViaVar through a `var` parameter).
        Value::List(_) => Value::List(Default::default()),
        Value::Dictionary(_) => Value::Dictionary(Default::default()),
        // A cleared Blob is an empty buffer (corpus:"Test Blob CalcFields Uncomm"), emptied in place: the row of a temporary
        // table that holds the same buffer sees what a stream writes after the Clear, also through a Get (corpus
        // streams/TestBlobCalcFieldsUncommittedWrite.al:183-222,
        // BlobRoundTrip_TemporaryVariable_Matrix and _TemporaryTable_Matrix, `clear+noget`, `clear+get`; al-runner issue 6791). A buffer an Insert stored while it held content (`BlobBuf::temp_inserted`) is
        // replaced as before: what a Clear of it leaves on the row is not pinned. So is a buffer a live xRec shares with Rec (a
        // Clear in OnModify or in a table event): nothing pins what xRec shows after the Clear, so Rec gets a new buffer and xRec
        // keeps its content, as before issue 6791 (crates/al-vm/tests/store/blob_clear_shared_xrec.rs).
        Value::Blob(b) if blob_clears_in_place(&*ctx, b) => {
            let mut fresh = crate::stream::new_blob().borrow().clone();
            fresh.content_edits = b.borrow().content_edits.wrapping_add(1);
            fresh.line_breaks = crate::stream_line_breaks::LineBreakHistory::cleared(fresh.content_edits);
            *b.borrow_mut() = fresh;
            Value::Blob(b.clone())
        }
        Value::Blob(_) => Value::Blob(crate::stream::new_blob()),
        // A cleared TestPage or Page variable is a fresh, closed one (corpus
        // corpus:"Test Page Editable Tests"/EditableBoundToPageVariable_FollowsTheRow). A page that is open or waits for
        // Trap() is closed and loses its trap first, which refuses a part of a host. The VM owns the page state and does
        // both (`Ctx::clear_test_page`, ADR-072 decision 3).
        Value::TestPage(page) => Value::TestPage(ctx.clear_test_page(page)?),
        // A cleared Query is a fresh one: no filters, no row cap, not open
        // (corpus:"Probe Query Contracts"/Query_GetFilters_ThreeFilters_OrderIsNotColumnOrder).
        Value::Query(q) => {
            let mut fresh = crate::value::QueryState::new(q.borrow().object);
            fresh.plain_variable = q.borrow().plain_variable;
            Value::Query(Rc::new(std::cell::RefCell::new(fresh)))
        }
        // A codeunit or report variable nothing has used yet has no instance to release, so
        // clearing it changes nothing (corpus:"Test Report Run RequestPage": `Clear(Probe)`
        // before `Probe.Run()`). Clearing one in use gives a fresh instance: after `Clear(TempBlob)` the
        // blob is empty again (corpus:"Probe Streams Contracts"/WriteText_ExplicitEncodings_Bytes).
        Value::Codeunit(rc) if !rc.borrow().initialized => return Ok(Value::Null),
        Value::Codeunit(rc) => {
            let object = rc.borrow().object;
            Value::Codeunit(crate::instance_cycles::shared(crate::value::Instance {
                object,
                ..Default::default()
            }))
        }
        // An array goes back to its initial value element by element, in place: a `var` parameter
        // that shares it sees the change (docs/probes-needed.md; the oracle runs
        // corpus:page:"ALT Page Update Facts"/SetHeader `Clear(Derived)` on an array of Decimal).
        Value::Array(a) => {
            let a = a.clone();
            // An array of JsonObject keeps every element as it was (corpus:"LT DB Json Leads"/ArrayOfJsonObject_ElementsAreSeparate). An array
            // of another JSON type is not pinned.
            match a.borrow().first() {
                Some(Value::Library(name, _)) if name.as_str() == "JsonObject" => return Ok(Value::Null),
                Some(Value::Library(name, _)) if matches!(name.as_str(), "JsonArray" | "JsonValue" | "JsonToken") => {
                    return unsupported(format!("Clear of an array of {} (not pinned)", name.as_str()));
                }
                _ => {}
            }
            for e in a.borrow_mut().iter_mut() {
                clear(ctx, None, std::slice::from_mut(e))?;
                crate::xml::note_collected(e);
            }
            return Ok(Value::Null);
        }
        // An unassigned DotNet variable holds nothing, so clearing it changes nothing. One that holds
        // an object is refused: whether BC calls Dispose on it, and so whether a stream the object
        // wraps is flushed, is not pinned (docs/probes-needed.md, "Clear of a DotNet variable").
        Value::Null => return Ok(Value::Null),
        // The App Key Vault provider holds nothing and wraps no stream, so a Dispose would show nothing: Clear of a
        // constructed one gives an unassigned variable (onprem-dotnet/lt-ty-dotnet/TyAkvProvider.al:95, :114, :134,
        // `Clear(Provider)` at the start of each test, after the one before assigned it).
        Value::DotNet(o)
            if matches!(&o.kind, crate::value::DotNetKind::Internal { type_name, .. }
                if type_name == crate::dotnet_sigs::AKV_PROVIDER) =>
        {
            Value::Null
        }
        // The Key Vault client and Microsoft's test provider hold names and values only: "Azure Key Vault Impl.".ClearSecrets
        // clears both and the next read builds a new client (corpus:"LT Y58 Azure Key Vault"/KeyVault_Cache
        // KeyVault_Cache, 'read after ClearSecrets' = not set up; corpus master 7330f181).
        Value::DotNet(o)
            if matches!(&o.kind, crate::value::DotNetKind::Internal { type_name, .. }
                if type_name == crate::dotnet_sigs::KEY_VAULT_HELPER || type_name == crate::dotnet_sigs::KEY_VAULT_MOCK_PROVIDER) =>
        {
            Value::Null
        }
        // Excel Buffer.CloseBook clears its worksheet and workbook writers after the workbook's Close, and its worksheet and
        // workbook readers: the variables become unassigned (assumptions clear-closed-workbook-writer and clear-workbook-reader,
        // from Microsoft's Tests-ERM; the context marks them). A later call on the object through another
        // variable is refused (the context remembers the handle).
        Value::DotNet(o)
            if matches!(&o.kind, crate::value::DotNetKind::Host { handle, clr_type }
                if ctx.dotnet_clear_is_inert(*handle, clr_type)) =>
        {
            Value::Null
        }
        Value::DotNet(o) => {
            let ty = match &o.kind {
                crate::value::DotNetKind::Host { clr_type, .. } => clr_type.as_str(),
                crate::value::DotNetKind::Enum { clr_type, .. } => clr_type.as_str(),
                crate::value::DotNetKind::Internal { type_name, .. } => type_name.as_str(),
            };
            return unsupported(format!(
                "Clear of a DotNet variable that holds a {ty}: whether BC disposes the object is not pinned"
            ));
        }
        // A cleared stream is one that was never created again (corpus:"PA Stream Contracts"/RecordAssign_CopiesBlobBytes).
        // A cleared SecretText is an empty one and a copy taken before keeps its content
        // (corpus:"LT SCL Clear"/Clear_SecretText, corpus:"LT EnT SecretText"/Default_IsEmpty).
        // A cleared ModuleInfo reads as one nobody filled (corpus:"LT PlT NavApp"/CurrentModuleInfo_RepeatableAndIndependent).
        // A cleared BigText is empty (corpus:"LT StT BigText"/ClearBigText `len-after-clear` 0, `len-after-add` 1).
        // A cleared DataTransfer is a new one: what was staged before is dropped, and a call before the next SetTables asks for
        // it (corpus:"LT AS DT Install Read"/Install_Clear_BetweenSetTables_CopyRows C1, corpus:"LT AS DT Install Read"/Install_Clear_ThenCopyRowsWithoutSetTables C3).
        // A cleared HttpClient is a new one: no base address, the default timeout, no default headers; the next call
        // starts it fresh (corpus:"LT P168 Http Relative Path"/NewClient clears, then sets the base address).
        // A cleared ErrorInfo is a fresh one, and so is every variable assigned from it, which shares it: `Error` of it raises ''
        // with code Dialog (corpus:"LT SyT Error Forms"/Error_ErrorInfo), its SystemId is the empty Guid
        // (corpus:"BC ErrorInfo SystemId"/SystemId_Method_DefaultsAndValues), TestField given it raises the plain text
        // (corpus:"LT R RTF A"/BigInteger_ErrorInfo), and `B := A; Clear(A)` empties B's Message too
        // (errorinfo Copy_Semantics, codeunit 73026).
        // Clear empties a Notification too, and every other holder of it sees that (corpus-pr2811:"COL ASO NT Tests"/Notification_VarElement_Clear_InCallee,
        // corpus-pr2811:"COL ASO NT Tests"/Notification_ValueElement_ClearAndAssign_InCallee).
        Value::Library(name, cell) if matches!(name.as_str(), "ErrorInfo" | "Notification") => {
            if name.as_str() == "Notification" && Rc::strong_count(cell) > 2 {
                crate::assumptions::assume(crate::assumptions::Assumption::ArrayElementsShareOneObject);
            }
            *cell.borrow_mut() = crate::value::LibraryValue::Empty;
            return Ok(Value::Null);
        }
        // A cleared HttpRequestMessage, HttpContent or HttpResponseMessage is a new one, and a value assigned from it before keeps
        // what it held: the request is GET with no URI, no headers and no content (NotInitialized on ReadAs); the content is empty,
        // with only the Content-Type text/plain; the response is 200 OK with an empty body (corpus:"LT UF Http Clear":
        // 14-62, corpus:"LT UF Http Clear"/ClearRequest_AfterFilling, corpus:"LT UF Http Clear"/ClearContent_AfterFilling, corpus:"LT UF Http Clear"/ClearResponse_AndClient; al-runner issues 6170, 6171).
        Value::Library(name, _)
            if matches!(
                name.as_str(),
                "HttpRequestMessage" | "HttpContent" | "HttpResponseMessage"
            ) =>
        {
            Value::Library(
                name.clone(),
                std::rc::Rc::new(std::cell::RefCell::new(crate::value::LibraryValue::Empty)),
            )
        }
        // A cleared TableFilter field is the empty filter, as on a fresh record; the other fields keep their values and the stored
        // row changes only with Modify (corpus:"LT WC Clear Table Filter"/WC_Clear_TableFilter_Empty, corpus:"LT WC Clear Table Filter"/WC_Clear_TableFilter_WithValue, corpus:"LT WC Clear Table Filter"/WC_Clear_TableFilter_ReadFromDatabase, al-runner issue 6318).
        Value::Library(name, _) if name.as_str() == "TableFilter" => Value::Library(
            name.clone(),
            std::rc::Rc::new(std::cell::RefCell::new(crate::value::LibraryValue::Empty)),
        ),
        Value::Library(name, _) if matches!(name.as_str(), "OutStream" | "InStream") => Value::Library(
            name.clone(),
            std::rc::Rc::new(std::cell::RefCell::new(crate::value::LibraryValue::ClearedStream)),
        ),
        Value::Library(name, _)
            if matches!(
                name.as_str(),
                "FileUpload" | "HttpClient" | "HttpHeaders" | "SecretText" | "ModuleInfo" | "BigText" | "DataTransfer"
            ) =>
        {
            Value::Library(
                name.clone(),
                std::rc::Rc::new(std::cell::RefCell::new(crate::value::LibraryValue::Empty)),
            )
        }
        // A cleared XmlElement or XmlAttribute is an unassigned one and a cleared XmlNode an empty one; another variable that
        // holds the same node keeps it, and the node stays in its document (corpus branch al-runtime-rs-staging-ul b753d3fb7a,
        // corpus:"LT UL Clear Xml Ref"/ClearXmlElement_SecondVariable, corpus:"LT UL Clear Xml Ref"/ClearXmlNode_SecondVariable).
        // An XmlAttribute that holds one reads as unassigned after the Clear
        // (corpus:"LT Y7 Xml Attr Get Missing"/Y7_AttrGet_EmptyNamespace_Expression); what its other holders keep is the
        // assumption. One never assigned (a failed Create) stays so (corpus:"LT TF Xml Ns Prefixes"/Decl_EmptyPrefixOrNamespace).
        Value::Library(name, h) if matches!(name.as_str(), "XmlElement" | "XmlNode" | "XmlAttribute") => {
            if name.as_str() == "XmlAttribute" && !matches!(&*h.borrow(), crate::value::LibraryValue::Empty) {
                crate::assumptions::assume(crate::assumptions::Assumption::ClearHeldXmlAttribute);
            }
            // The cell keeps the mark of a cleared variable, so a later read tells it from a never-assigned one
            // (`xml/emptied.rs`, `xml/attr_context.rs`).
            let cleared = Value::Library(name.clone(), Default::default());
            crate::xml::mark_cleared(&cleared);
            cleared
        }
        // A cleared XmlNameTable is a never-used one; a manager that shares the table keeps it (corpus PR 2676,
        // XmlNamespaceManager_NameTable_OwnTable_IsSharedAndKeepsRemovedNames `after_clear`).
        Value::Library(name, _) if name.as_str() == "XmlNameTable" => {
            crate::assumptions::assume(crate::assumptions::Assumption::XmlNameTableNames);
            Value::Library(name.clone(), crate::xml::cleared_name_table())
        }
        // A cleared XmlNamespaceManager is a never-used one: no declaration, no open scope, a table of its own. Every other
        // holder of the old manager or of its table keeps it (corpus PR 2438, "LT UL Clear Xml Ref",
        // ClearXmlNamespaceManager_*; the assumption says which holders). One that is or was an array element has the next arm.
        Value::Library(name, h) if name.as_str() == "XmlNamespaceManager" && crate::xml::is_clearable(h) => {
            crate::assumptions::assume(crate::assumptions::Assumption::ClearXmlNamespaceManager);
            Value::Library(name.clone(), crate::xml::cleared_manager())
        }
        // The manager of an array element: cleared it is a new one, and a variable that shares the old one keeps it (corpus-pr2103:"LRE XmlNamespaceManager Tests"/Scalar_Clear,
        // corpus-pr2811:"COL ASO NM Tests"/XmlNamespaceManager_ValueElement_ClearAndAssign_InCallee).
        Value::Library(name, _) if name.as_str() == "XmlNamespaceManager" => {
            crate::assumptions::assume(crate::assumptions::Assumption::ArrayElementsShareOneObject);
            Value::Library(name.clone(), Default::default())
        }
        // A cleared XmlNodeList is an empty one, a copy taken before keeps its nodes, and SelectNodes fills it again
        // (corpus:"LT XmT Nodes" TP_NodeList_Clear).
        Value::Library(name, _) if name.as_str() == "XmlNodeList" => Value::Library(
            name.clone(),
            std::rc::Rc::new(std::cell::RefCell::new(crate::value::LibraryValue::XmlList(
                Vec::new(),
                crate::xml::ListOrigin::OTHER,
            ))),
        ),
        Value::Library(name, _) if name.as_str() == "Dialog" => dialog::cleared(name),
        // A cleared Version reads 0.0.0.0 (corpus:"LT Y64 Clear Types"/Y64_Clear_Scalars).
        Value::Library(name, _) if name.as_str() == "Version" => Value::Library(
            name.clone(),
            std::rc::Rc::new(std::cell::RefCell::new(crate::value::LibraryValue::Version([0; 4]))),
        ),
        other => return unsupported(format!("Clear of a {} value", value_kind(other))),
    };
    Ok(Value::Null)
}

pub(super) fn is(receiver: Option<&mut Value>, kind: &str) -> Result<Value, Signal> {
    Ok(Value::Boolean(receiver.is_some_and(|v| v.is(kind))))
}

/// The kind of a value for a refusal reason: the variant name, never its contents.
pub(super) fn value_kind(v: &Value) -> String {
    let d = v.describe();
    d.split(|c: char| !c.is_alphanumeric()).next().unwrap_or("").to_string()
}

/// `<Date or Boolean>.ToText()` as `Format(value)` (assumption `primitive-totext-is-format`).
/// Case mapping one character to one (types/lt-scalars/ScT70509.al:LowerUpperBasic `a9`, LowerUpperLengthsAndTargets `lenu`): an
/// upper-case `ß` stays `ß` and the dotted capital I is a plain `i`.
pub(crate) fn simple_upper(s: &str) -> String {
    s.chars()
        .map(|c| {
            let mut up = c.to_uppercase();
            match (up.next(), up.next()) {
                (Some(u), None) => u,
                _ => c,
            }
        })
        .collect()
}

/// `Text.ToUpper()` / `ToLower()`: one character to one, and a character the mapping would turn into several stays (`ß`, `ﬁ`, the dotted
/// capital `İ`), the dotless `ı` stays too (corpus:"LT TxA Case Trim 1"/ToLower_ToUpper_Unicode; unlike `UpperCase`/`LowerCase`).
pub(crate) fn method_upper(s: &str) -> String {
    s.chars()
        .map(|c| {
            if c == 'ı' {
                return c;
            }
            let mut up = c.to_uppercase();
            match (up.next(), up.next()) {
                (Some(u), None) => u,
                _ => c,
            }
        })
        .collect()
}

pub(crate) fn method_lower(s: &str) -> String {
    s.chars()
        .map(|c| {
            let mut low = c.to_lowercase();
            match (low.next(), low.next()) {
                (Some(l), None) => l,
                _ => c,
            }
        })
        .collect()
}

pub(crate) fn simple_lower(s: &str) -> String {
    s.chars().map(|c| c.to_lowercase().next().unwrap_or(c)).collect()
}

pub(super) fn guid_to_text(r: Option<&mut Value>) -> Result<Value, Signal> {
    match r.as_deref() {
        Some(Value::Guid(g)) => Ok(Value::Text(crate::format::format_guid(g).into())),
        other => Err(Signal::unsupported(format!("Guid.ToText on {}", other.describe()))),
    }
}

pub(super) fn byte_to_text(c: &mut dyn Ctx, r: Option<&mut Value>) -> Result<Value, Signal> {
    match r.as_deref() {
        Some(v @ Value::Byte(_)) => match crate::format::try_format(v, 0, 0, &*c) {
            Ok(t) => Ok(Value::Text(t.into())),
            Err(e) => Err(Signal::unsupported(e)),
        },
        other => Err(Signal::unsupported(format!("Byte.ToText on {}", other.describe()))),
    }
}

pub(super) fn primitive_to_text(
    c: &mut dyn Ctx,
    r: Option<&mut Value>,
    what: &str,
    a: &[Value],
) -> Result<Value, Signal> {
    match r.as_deref() {
        // `Date.ToText(true)` is the round-trip form `yyyy-mm-dd`, `ToText(false)` the default one; the first of January 1 has
        // no text (corpus:"LT P93 Date"/ToText_Normal, ToText_Closing).
        Some(v @ Value::Date(..)) => {
            let iso = matches!(a.first(), Some(Value::Boolean(true)));
            if matches!(v, Value::Date(1, _)) {
                return raise("The date is not valid.", "DateInvalid");
            }
            match crate::format::try_format(v, 0, if iso { 9 } else { 0 }, &*c) {
                Ok(t) => Ok(Value::Text(t.into())),
                Err(e) => Err(Signal::unsupported(e)),
            }
        }
        // The text of a Time, DateTime, Duration, Boolean and Decimal is `Format` with the default format, and with `true` the
        // round-trip form (Format standard 9): `13:45:01`, `2024-03-15T13:45:01Z`, `true`, `1234567.891`, and the Duration words
        // `1 hour 2 minutes 3 seconds` (corpus:"LT P142 ToText Lang"/P142_Boolean_Language, corpus:"LT P142 ToText Lang"/P142_TimeDateTimeDuration_Language,
        // 237-253).
        Some(
            v @ (Value::Time(_) | Value::DateTime(_) | Value::Duration(_) | Value::Boolean(_) | Value::Decimal(_)),
        ) => {
            let inv = matches!(a.first(), Some(Value::Boolean(true)));
            match crate::format::try_format(v, 0, if inv { 9 } else { 0 }, &*c) {
                Ok(t) => Ok(Value::Text(t.into())),
                Err(e) => Err(Signal::unsupported(e)),
            }
        }
        other => Err(Signal::unsupported(format!("{what}.ToText on {}", other.describe()))),
    }
}
