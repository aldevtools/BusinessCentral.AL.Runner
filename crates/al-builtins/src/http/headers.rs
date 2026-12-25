//! The `HttpHeaders` methods: Add, Remove, Contains, Keys, GetValues, TryAddWithoutValidation.

use super::*;

// ------------------------------------------------------------------------------------------------ headers

pub(super) const INVALID_HEADER: &str = "Invalid HTTP header. Please, make sure the format of the header is correct.";
pub(super) const GET_VALUES_MISSING: &str =
    "Exception of type 'Microsoft.Dynamics.Nav.Types.Exceptions.NavNclInvalidHeaderException' was thrown.";
pub(super) const INVALID_OPERATION: &str = "The requested operation cannot be performed in this context.";

pub(super) fn is_token_char(c: char) -> bool {
    c.is_ascii_alphanumeric() || "!#$%&'*+-.^_`|~".contains(c)
}

/// A name the collection of `kind` refuses: the content headers on request, response or client headers, and on the headers of a content
/// every known name that is no content header (corpus:"LT Hdr198 Name Content": all 39 known names;
/// corpus:"LT P87 Header Matrix" for the first eleven).
pub(super) fn not_here(kind: HeaderKind, name: &str) -> bool {
    if kind != HeaderKind::Content {
        return is_content_header(name);
    }
    canonical_name(name).is_some() && !is_content_header(name)
}

/// The headers `HttpContentHeaders` owns: a request, response or client header collection refuses them.
pub(super) fn is_content_header(name: &str) -> bool {
    [
        "allow",
        "content-disposition",
        "content-encoding",
        "content-language",
        "content-length",
        "content-location",
        "content-md5",
        "content-range",
        "content-type",
        "expires",
        "last-modified",
    ]
    .iter()
    .any(|h| name.eq_ignore_ascii_case(h))
}

pub(super) fn header_error<T>(code: &str) -> Result<T, Signal> {
    raise(INVALID_HEADER, &format!("InvalidHeader:{code}"))
}

/// Whether `v` is `type/subtype` with optional `;name=value` parameters.
pub(super) fn is_media_type(v: &str) -> bool {
    let mut parts = v.split(';');
    let main = parts.next().unwrap_or("").trim();
    let Some((t, st)) = main.split_once('/') else {
        return false;
    };
    let token = |s: &str| !s.is_empty() && s.chars().all(is_token_char);
    token(t)
        && token(st)
        && parts.all(|p| matches!(p.split_once('='), Some((n, v)) if token(n.trim()) && param_value(v.trim())))
}

/// A parameter value: not empty, and a value that opens a quote closes it (corpus:"LT AY Header Add Result"/Add_AsExpression_BadTypedValues_2 refuses
/// `a/b; q="`).
pub(super) fn param_value(v: &str) -> bool {
    !v.is_empty() && (!v.starts_with('"') || (v.len() >= 2 && v.ends_with('"')))
}

/// Where the header of `name` stands. A name has one entry.
fn position(items: &[Header], name: &str) -> Option<usize> {
    items.iter().position(|h| h.name.eq_ignore_ascii_case(name))
}

/// The header of `name`, plain or secret.
pub(super) fn find<'a>(items: &'a [Header], name: &str) -> Option<&'a Header> {
    position(items, name).map(|at| &items[at])
}

/// A read of a header, as far as http-secret-header-names tells them apart.
#[derive(Clone, Copy)]
enum Read {
    Contains,
    ContainsSecret,
    Values,
}

/// A read that meets a name holding both text and SecretText values, or an entry a content write left unpinned, runs
/// under http-secret-header-names.
fn assume_read(items: &[Header], name: &str, read: Read) {
    let Some(h) = find(items, name) else { return };
    let mixed = h.secret && h.plain && !matches!(read, Read::ContainsSecret);
    let written = match h.unpinned {
        UnpinnedReads::None => false,
        UnpinnedReads::Values => !matches!(read, Read::Contains),
        UnpinnedReads::All => true,
    };
    if mixed || written {
        assume(crate::assumptions::Assumption::HttpSecretHeaderNames);
    }
}

/// The default Content-Type a content write sets, where the header stands, put first when it was removed. A text or stream
/// write makes it plain also over a SecretText entry; `WriteFrom(SecretText)` makes it secret. With a SecretText on either
/// side the default is listed first (corpus PR 2528 and its follow-up, http-secret-header-names; the plain cases are pinned at `HttpContentState::replace_body`).
pub(super) fn set_default_content_type(items: &mut Vec<Header>, secret: bool) {
    let mut new = Header::default_content_type();
    if secret {
        new.secret = true;
        new.plain = false;
        new.unpinned = UnpinnedReads::Values;
    }
    let Some(at) = position(items, "Content-Type") else {
        items.insert(0, new);
        return;
    };
    // Over an entry `WriteFrom(SecretText)` made, the text default is pinned (corpus:"LT P97 Content Secret").
    if !secret && items[at].secret && items[at].unpinned != UnpinnedReads::Values {
        assume(crate::assumptions::Assumption::HttpSecretHeaderNames);
    }
    new.name = items[at].name.clone();
    if secret || items[at].secret {
        items.remove(at);
        items.insert(0, new);
    } else {
        items[at] = new;
    }
}

/// A stream write left the SecretText Content-Type standing: what its reads answer then is not pinned.
pub(super) fn keep_secret_content_type(items: &mut [Header]) {
    if let Some(at) = position(items, "Content-Type") {
        items[at].unpinned = UnpinnedReads::All;
    }
}

/// An entry with no values is a SecretText name and no header: an emptied Cookie (`http::request_cookies`) or a SecretText
/// `Add` of a Cache-Control value without a directive. `Keys` does not list it; a value makes it a header, listed last.
fn list_where_added(items: &mut Vec<Header>, name: &str) {
    if let Some(at) = position(items, name).filter(|at| items[*at].values.is_empty()) {
        let entry = items.remove(at);
        items.push(entry);
    }
}

pub(super) fn push_value(items: &mut Vec<Header>, name: &str, value: String, secret: bool) {
    list_where_added(items, name);
    match position(items, name) {
        Some(at) => {
            let h = &mut items[at];
            h.values.push(value);
            h.secret |= secret;
            h.plain |= !secret;
        }
        None => items.push(Header::new(name.to_string(), vec![value], secret)),
    }
}

/// The one value a typed header holds now (Cache-Control), where the header stands
/// (corpus:"LT Hdr198 Cache Triples"/P198_InterleavedAndRemoved `keys`; `TryAddWithoutValidation` the same,
/// assumption http-secret-header-names). No values means a Cache-Control without a directive was added: no header, and a SecretText still makes the name secret.
fn replace_values(items: &mut Vec<Header>, stored: String, values: Vec<String>, secret: bool) {
    if !values.is_empty() {
        list_where_added(items, &stored);
    }
    // A value kept without a directive beside the merged ones.
    if values.len() > 1 {
        assume(crate::assumptions::Assumption::HttpSecretHeaderNames);
    }
    match position(items, &stored) {
        Some(at) => {
            let h = &mut items[at];
            if !values.is_empty() {
                h.values = values;
            }
            h.secret |= secret;
            h.plain |= !secret;
        }
        None if values.is_empty() && !secret => {}
        None => items.push(Header::new(stored, values, secret)),
    }
}

/// A call that changed a header collection, as the tests of `Contains('')` after it tell them apart. A call that changed
/// nothing (a refused Add, a Remove of a name the collection cannot hold) is no step.
#[derive(Clone, Copy)]
pub(super) enum Step {
    /// `Add` of a text value.
    Add,
    /// `Add` of a SecretText.
    AddSecret,
    /// `TryAddWithoutValidation` of a text value.
    TryAdd,
    /// `TryAddWithoutValidation` of a SecretText.
    TryAddSecret,
    Remove,
    Clear,
    /// `HttpRequestMessage.SetCookie(Name, Value)`.
    SetCookie,
    /// `HttpRequestMessage.SetCookie(Cookie)`.
    SetCookieObject,
    RemoveCookie,
    /// The new default headers of a client `UseResponseCookies(true)` rebuilt.
    CookiesRebuild,
}

impl Step {
    /// Whether a test measures `Contains('')` after this step on a collection of `kind`.
    fn measured_on(self, kind: HeaderKind) -> bool {
        use HeaderKind as K;
        match self {
            // corpus:"LT HtT Contains Empty Shapes"/A1_PlainAdd_FourReceivers, corpus:"LT HtT Contains Empty Shapes"/A1_PlainAdd_ContentOwnHeader.
            Step::Add => true,
            // corpus:"LT HtT Headers Errors"/HttpHeaders_ContainsEmpty_SecretError.
            Step::AddSecret => kind == K::Request,
            // corpus:"LT HtT Contains Empty Shapes"/A2_TryAddWithoutValidation_Receivers.
            Step::TryAdd => matches!(kind, K::Request | K::Response | K::Default),
            // corpus:"LT HtT Contains Empty Shapes"/Cell1_RequestAddThenRemove, corpus:"LT HtT Contains Empty Shapes"/Cell3_ContentTypeRemovedAndReadded.
            Step::Remove => matches!(kind, K::Request | K::Content),
            // corpus:"LT HtT Contains Empty Shapes"/Cell2_ClientAddThenClear.
            Step::Clear => kind == K::Default,
            // corpus:"LT HtT Contains Empty Shapes"/A3_SetCookie_RequestHeaders.
            Step::SetCookie => kind == K::Request,
            Step::TryAddSecret | Step::SetCookieObject | Step::RemoveCookie | Step::CookiesRebuild => false,
        }
    }
}

/// Marks a collection a step no test measures changed ([`Step`], `HeaderBag::contains_empty_unmeasured`).
pub(super) fn note_step(b: &mut HeaderBag, step: Step) {
    b.contains_empty_unmeasured |= !step.measured_on(b.kind);
}

/// `Add` and `TryAddWithoutValidation` run the rules of a text value for a SecretText too (assumption
/// http-secret-header-names). A SecretText whose rules are not implemented is stored as written; a call that stores or
/// raises something else than storing it as written would, runs under the assumption.
fn add_value(
    bag: &mut HeaderBag,
    name: &str,
    value: &str,
    secret: bool,
    add: impl FnOnce(&mut HeaderBag) -> Result<(), Signal>,
) -> Result<(), Signal> {
    let before = find(&bag.items, name);
    let was_secret = before.is_some_and(|h| h.secret);
    let count = before.map_or(0, |h| h.values.len());
    let added = add(bag);
    match &added {
        Err(Signal::Unsupported(_)) if secret => {
            let stored = stored_name(&bag.items, name, bag.kind)?;
            push_value(&mut bag.items, &stored, value.to_string(), true);
            return Ok(());
        }
        Err(Signal::Error(_)) if secret || was_secret => assume(crate::assumptions::Assumption::HttpSecretHeaderNames),
        Ok(()) if secret => {
            let as_written = find(&bag.items, name)
                .and_then(|h| h.values.get(count..))
                .is_some_and(|added| added == [value]);
            if !as_written {
                assume(crate::assumptions::Assumption::HttpSecretHeaderNames);
            }
        }
        _ => {}
    }
    added
}

/// `HttpHeaders.Add` (corpus:"LT HtT Headers Basic", corpus:"LT HtT Headers Errors", corpus:"LT HtT Headers Secret",
/// corpus:"LT HtT Client", corpus:"LT HtT Content Text", corpus:"LT HtT Response").
pub(super) fn add_header(bag: &mut HeaderBag, name: &str, value: &str, secret: bool) -> Result<(), Signal> {
    if name.is_empty() {
        return header_error("Argument");
    }
    if name.chars().any(|c| !is_token_char(c)) {
        return header_error("Format");
    }
    if not_here(bag.kind, name) {
        return raise(INVALID_OPERATION, "InvalidOperation");
    }
    if value.contains(['\r', '\n']) {
        return header_error("Format");
    }
    add_value(bag, name, value, secret, |bag| add_known(bag, name, value, secret))
}

/// `add_header` after the checks every value meets.
fn add_known(bag: &mut HeaderBag, name: &str, value: &str, secret: bool) -> Result<(), Signal> {
    let stored = stored_name(&bag.items, name, bag.kind)?;
    let lower = name.to_ascii_lowercase();
    // A name of the other kind of message is stored as written (corpus:"LT SE Header Values"/SE_RequestHeaders_OnResponse,
    // SE_ResponseHeaders_OnRequest). Measured for every response-only
    // name on request headers, nine request-only names on response headers and ETag and Age on the client's headers.
    if of_the_other_message(bag.kind, &lower) {
        let measured = match bag.kind {
            HeaderKind::Response => REQUEST_ONLY_MEASURED_ON_RESPONSE.contains(&lower.as_str()),
            HeaderKind::Default => MEASURED_ON_CLIENT.contains(&lower.as_str()),
            _ => true,
        };
        if !measured && !secret {
            assume(crate::assumptions::Assumption::HttpTypedHeaderValueShapes);
        }
        push_value(&mut bag.items, &stored, value.to_string(), secret);
        return Ok(());
    }
    // A second From is refused when either value is a SecretText (http-secret-header-names). Text twice keeps its rule.
    if lower == "from" && find(&bag.items, name).is_some_and(|h| secret || h.secret) {
        return header_error("Format");
    }
    let se = typed_add_se(bag, &lower, value)?;
    let typed = match se {
        Some(t) => {
            // Measured by corpus:"LT SE Header Values" (corpus bump 72-78).
            Some(t)
        }
        None => match typed_add(bag, name, value)? {
            Some(t) => Some(t),
            None => typed_add_more(bag, name, value)?,
        },
    };
    // The client's default headers check like request headers (corpus:"LT SE Header Values"/SE_ClientHeaders, corpus bump PR 737); names that
    // file did not add to them follow that rule too.
    if !secret && bag.kind == HeaderKind::Default && !MEASURED_ON_CLIENT.contains(&lower.as_str()) {
        assume(crate::assumptions::Assumption::HttpTypedHeaderValueShapes);
    }
    // The value rules of a typed header other than Cache-Control (pinned by network/lt-http-header-names-cache-control/CacheControl*.al)
    // were measured for a few values each (corpus:"LT AY Header Add Result", the P87 files, corpus:"LT SE Header Values"); a value of a shape they did not
    // measure follows the same rule (assumption http-typed-header-value-shapes).
    if !secret && typed.is_some() && lower != "cache-control" {
        assume(crate::assumptions::Assumption::HttpTypedHeaderValueShapes);
    }
    match typed {
        Some(t) if t.replace => replace_values(&mut bag.items, stored, t.values, secret),
        Some(t) => {
            for v in t.values {
                push_value(&mut bag.items, &stored, v, secret);
            }
        }
        None => push_value(&mut bag.items, &stored, value.to_string(), secret),
    }
    Ok(())
}

pub(super) fn with_bag<R>(r: Option<&Value>, f: impl FnOnce(&mut HeaderBag) -> R) -> Result<R, Signal> {
    let Some(Value::Library(_, cell)) = r else {
        return unsupported("HttpHeaders method without a receiver");
    };
    // A variable no GetHeaders or Headers call filled is an empty collection (corpus:"LT HtT Request":
    // FreshRequestContent reads `Keys().Count()` 0 after a GetHeaders that raised).
    if matches!(&*cell.borrow(), LibraryValue::Empty) {
        let list = new_header_list(HeaderKind::Request);
        list.borrow_mut().unfilled = true;
        *cell.borrow_mut() = LibraryValue::HttpHeaders(list);
    }
    match &*cell.borrow() {
        LibraryValue::HttpHeaders(h) => Ok(f(&mut h.borrow_mut())),
        other => unsupported(format!("HttpHeaders method on {}", other.describe())),
    }
}

pub(super) fn headers_add(c: &mut dyn Ctx, r: Option<&mut Value>, a: &mut [Value]) -> Out {
    let name = text(a, 0)?;
    let (value, secret) = text_or_secret(a, 1)?;
    let ret_used = c.ret_used();
    // A name of blanks is a format error from BC 29 and an argument error on BC 28 (corpus:"LT HtT Headers Errors"/InvalidNames);
    // BC 27 is not probed.
    if !name.is_empty()
        && name.chars().all(char::is_whitespace)
        && !c.gate(al_version::Gate::HttpBlankHeaderNameIsFormatFrom29)
    {
        if !c.gate(al_version::Gate::HttpHeaderNameRulesProbedFrom28) {
            return unsupported("HttpHeaders.Add with a name of blanks on a major older than the probed ones");
        }
        return header_error("Argument");
    }
    let added = with_bag(r.as_deref(), |b| {
        add_header(b, &name, &value, secret)?;
        note_step(b, if secret { Step::AddSecret } else { Step::Add });
        Ok(())
    })?;
    match added {
        Ok(()) => Ok(Value::Boolean(true)),
        // A statement raises the invalid header; an Add whose result is used answers false instead, for a refused value
        // (corpus:"LT AY Header Add Result"/Add_AsExpression_BadTypedValues_1, corpus:"LT AY Header Add Result"/Add_AsExpression_BadTypedValues_3, corpus:"LT AY Header Add Result"/Add_AsExpression_BadTypedValues_4 and the typed headers below them), a name that is no
        // token (corpus:"LT AY Header Add Result"/Add_AsExpression_BadNames_1, corpus:"LT AY Header Add Result"/Add_AsExpression_BadNames_2, corpus:"LT AY Header Add Result"/Add_AsExpression_BadNames_3), an empty name (corpus:"LT AY Header Add Result"/Add_AsExpression_BadNames_1, InvalidHeader:Argument) and a name the collection refuses (corpus:"LT AY Header Add Result"/Add_AsExpression_BadNames_3,
        // corpus:"LT AY Header Add Result"/Add_TypedResponseHeaders_ValidAndInvalid_4, InvalidOperation). lt-http-header-rules/P87Twice.al raises it for the statement. The false sets the last error to the
        // header error, text and code (:499-543 PY_AddFalse_LastError_*, on request, content and response headers); an Add that
        // answers true leaves it (`ok_after_prior`). For an empty name, on client headers and in the `if not H.Add(..)` form the pin
        // is :552-620 (SE_AddFalse_*).
        Err(Signal::Error(e))
            if ret_used
                && matches!(
                    e.code.as_str(),
                    "InvalidHeader:Format" | "InvalidHeader:Argument" | "InvalidOperation"
                ) =>
        {
            c.set_last_error(*e);
            Ok(Value::Boolean(false))
        }
        // A User-Agent product that is not `name` or `name/version`: false, nothing stored (corpus:"LT Y7 User Agent Forms"/Y7_UserAgent_RequestHeaders); the
        // last error it leaves is not pinned, so reading it refuses.
        Err(Signal::Error(e)) if ret_used && e.message.ends_with(UA_BAD_PRODUCT_PROBE) => {
            c.set_last_error(*e);
            Ok(Value::Boolean(false))
        }
        Err(e) => Err(e),
    }
}

/// `Remove(Name)` drops every value of the name and answers true, whether or not it was there.
pub(super) fn headers_remove(_: &mut dyn Ctx, r: Option<&mut Value>, a: &mut [Value]) -> Out {
    let name = text(a, 0)?;
    let removed = with_bag(r.as_deref(), |b| {
        // A content header on request, response or client headers is no header there: Remove answers false and raises nothing
        // (corpus:"LT P87 Header Matrix" `rm=No` for every content header name of those collections).
        if not_here(b.kind, &name) {
            return Ok(false);
        }
        cookie_header_guard(b, Some(&name))?;
        note_step(b, Step::Remove);
        b.items.retain(|h| !h.name.eq_ignore_ascii_case(&name));
        Ok(true)
    })??;
    Ok(Value::Boolean(removed))
}

/// Asking a request, response or client header collection for a content header raises
/// `InvalidHeader:InvalidOperation` (corpus:"LT HtT Headers Errors"/TryAddWithoutValidationBasics, corpus:"LT HtT Response").
pub(super) fn restricted_lookup(b: &HeaderBag, name: &str) -> Result<(), Signal> {
    if not_here(b.kind, name) {
        return header_error("InvalidOperation");
    }
    if name.chars().any(|c| !is_token_char(c)) {
        return header_error("Format");
    }
    Ok(())
}

/// `Contains(Name)`. An empty name raises InvalidHeader:Argument on every collection a test asked, whatever it holds: an
/// HttpHeaders variable nothing filled, new request, response, client and content headers
/// (corpus:"LT HtT Headers Errors"/HttpHeaders_ContainsEmpty_ReceiversError), the steps of [`Step`], and content headers after a
/// WriteFrom of a text, a stream or a SecretText, a second write, `HttpContent.Clear`, a copy, `Request.Content := C` and each
/// ReadAs (corpus:"LT HtT Contains Empty Shapes", its cells 4 to 8, B, A5, A6 and A7), a client rebuilt by
/// UseServerCertificateValidation (corpus:"LT HtT Contains Empty Shapes"/A4_ClientSettings_OldAndNewHandle), the response and
/// the request of a failed call (corpus:"LT HtT Contains Empty Shapes"/CellE_FailedCallResponse,
/// corpus:"LT HtT Contains Empty Shapes"/CellE_FailedSend_RequestHeadersAndContent) and the response a test handler filled
/// (corpus:"LT HtT Handler Response Shapes"). After any other step it is refused.
pub(super) fn headers_contains(_: &mut dyn Ctx, r: Option<&mut Value>, a: &mut [Value]) -> Out {
    let name = text(a, 0)?;
    with_bag(r.as_deref(), |b| {
        restricted_lookup(b, &name)?;
        if name.is_empty() {
            if b.contains_empty_unmeasured {
                return unsupported(
                    "HttpHeaders.Contains with an empty name after a change of the headers no test measured",
                );
            }
            return header_error("Argument");
        }
        assume_read(&b.items, &name, Read::Contains);
        Ok(Value::Boolean(find(&b.items, &name).is_some_and(|h| !h.secret)))
    })?
}

pub(super) fn headers_contains_secret(_: &mut dyn Ctx, r: Option<&mut Value>, a: &mut [Value]) -> Out {
    let name = text(a, 0)?;
    with_bag(r.as_deref(), |b| {
        assume_read(&b.items, &name, Read::ContainsSecret);
        Value::Boolean(find(&b.items, &name).is_some_and(|h| h.secret))
    })
}

pub(super) fn headers_clear(_: &mut dyn Ctx, r: Option<&mut Value>, _: &mut [Value]) -> Out {
    with_bag(r.as_deref(), |b| {
        cookie_header_guard(b, None)?;
        note_step(b, Step::Clear);
        b.items.clear();
        Ok::<_, Signal>(())
    })??;
    Ok(Value::Null)
}

pub(super) fn headers_keys(_: &mut dyn Ctx, r: Option<&mut Value>, _: &mut [Value]) -> Out {
    let keys = with_bag(r.as_deref(), |b| {
        if b.items.iter().any(|h| h.secret) {
            assume(crate::assumptions::Assumption::HttpSecretHeaderNames);
        }
        // A SecretText Cookie header `RemoveCookie` emptied is listed no longer (`http::request_cookies`).
        Ok::<_, Signal>(
            b.items
                .iter()
                .filter(|h| !(h.secret && h.values.is_empty()))
                .map(|h| Value::Text(h.name.clone().into()))
                .collect::<Vec<_>>(),
        )
    })??;
    Ok(Value::List(Rc::new(RefCell::new(keys.into()))))
}

/// `GetValues(Name, var Values)` fills an array or a list with the values in order and answers true. For a name that is not
/// there it answers false, leaves the target as it was and puts the error in GetLastErrorText when its result is used, and raises
/// that error as a statement (corpus:"LT HtT Content Text"/OldHeadersHandle_AfterWriteFrom, corpus:"LT HtT Content Text"/TryOldGetValues with corpus:"LT HtT Content Text"/OldHeadersHandle_AfterWriteFrom with
/// corpus:"LT HtT Content Text"/OldHeadersHandle_AfterWriteFrom, on content headers; corpus:"LT HtT Headers Basic"/GetValuesOnMissingLeavesArray for the result).
pub(super) fn headers_get_values(c: &mut dyn Ctx, r: Option<&mut Value>, a: &mut [Value]) -> Out {
    let name = text(a, 0)?;
    // A content header name asked of request, response or client headers is no header there: GetValues answers false
    // (corpus:"LT P87 Header Matrix" `get=No/n=0`), where Contains raises.
    let (values, kind, restricted, kept) = with_bag(r.as_deref(), |b| {
        cookie_header_guard(b, Some(&name))?;
        if restricted_lookup(b, &name).is_err() {
            return Ok::<_, Signal>((None, b.kind, true, b.unfilled));
        }
        assume_read(&b.items, &name, Read::Values);
        let found = find(&b.items, &name);
        // A header that exists keeps the earlier answer, and so does a variable no call filled.
        let kept = b.unfilled || found.is_some_and(|h| h.secret);
        let values = found.filter(|h| !h.secret).map(|h| h.values.clone());
        Ok((values, b.kind, false, kept))
    })??;
    let Some(values) = values else {
        let used = c.ret_used();
        // The earlier answer: content headers answer as for a missing name. The others leave the last error as it was on a
        // used result; a statement raises the missing-name error on request and client headers, and elsewhere an error
        // whose text and code are not pinned.
        if kept && kind != HeaderKind::Content {
            if used {
                return Ok(Value::Boolean(false));
            }
            if restricted || kind == HeaderKind::Response {
                return Err(Signal::Error(Box::new(crate::native::unpinned_error_for(
                    "http-get-values-missing-error",
                ))));
            }
        }
        let mut error = crate::native::AlError {
            message: GET_VALUES_MISSING.into(),
            code: "InvalidHeader".into(),
            ..Default::default()
        };
        // The empty name: a reader of the last error is pinned on content headers only, and so is what a statement on
        // response headers raises; both run through the assumption (corpus PR 2770 HttpGetValuesNamesLastError.al
        // EMPTY_NAME_*). A statement on request and client headers raises as for any missing name (pinned_missing;
        // corpus:"LT AY Header Add Result"/Add_AsExpression_BadNames_1 reads it on request headers).
        if name.is_empty() && kind != HeaderKind::Content && !kept {
            if used {
                error.read_hits =
                    crate::assumptions::HitBits::EMPTY.with(crate::assumptions::Assumption::HttpGetValuesTarget);
            } else if kind == HeaderKind::Response {
                assume(crate::assumptions::Assumption::HttpGetValuesTarget);
            }
        }
        // A name that is not there raises this error as a statement, and leaves it as the last error when the result is used,
        // for every kind of headers, also a name that is no token or a content header (corpus:"LT AY Header Add Result"/PY_GetValues_Statement_ClientHeaders,
        // corpus:"LT AY Header Add Result"/PY_GetValues_Statement_RequestHeaders, corpus:"LT AY Header Add Result"/PY_GetValues_Statement_ResponseHeaders).
        if used {
            c.set_last_error(error);
            return Ok(Value::Boolean(false));
        }
        return Err(Signal::Error(Box::new(error)));
    };
    let statement = !c.ret_used();
    match a.get(1) {
        // An array takes the values from its first element and is blank after them. More values than it holds answer false
        // and leave it (a blank array: corpus:"LT P97 Hdr GetValues"/GetValues_Array_Limits `three_into_two`); a statement
        // raises the CopyArray length error.
        Some(Value::Array(arr)) => {
            let mut arr = arr.borrow_mut();
            let blank = |v: &Value| matches!(v, Value::Text(t) if t.is_empty());
            if values.len() > arr.len() {
                if statement || !arr.iter().all(blank) {
                    assume(crate::assumptions::Assumption::HttpGetValuesTarget);
                }
                let done = crate::array_builtins::raise_length_mismatch(values.len() as i64, arr.len());
                if statement {
                    return done;
                }
                // The call answers false and leaves the CopyArray length error as the last error, also over an earlier one
                // (corpus PR 2770 HttpHeadersGetValuesShort.al ShortArray_*_LastError). A blank array answering false is
                // pinned, so only a reader of the last error runs through the assumption.
                if let Err(Signal::Error(mut error)) = done {
                    error.read_hits =
                        crate::assumptions::HitBits::EMPTY.with(crate::assumptions::Assumption::HttpGetValuesTarget);
                    c.set_last_error(*error);
                }
                return Ok(Value::Boolean(false));
            }
            if !arr[values.len()..].iter().all(blank) {
                assume(crate::assumptions::Assumption::HttpGetValuesTarget);
            }
            let blanks = std::iter::repeat(String::new());
            for (slot, v) in arr.iter_mut().zip(values.into_iter().chain(blanks)) {
                *slot = Value::Text(v.into());
            }
        }
        // A list keeps what it held and gets the values at its end (a call whose result is used:
        // corpus:"LT P97 Hdr GetValues"/GetValues_List_Overload `prefilled_hit`).
        Some(Value::List(list)) => {
            let mut list = list.borrow_mut();
            // The read-only list of `Enum.Names()` stays: a used result answers false, a statement raises
            // (corpus PR 2770 HttpHeadersGetValuesShort.al EnumNames_*).
            if list.read_only {
                assume(crate::assumptions::Assumption::HttpGetValuesTarget);
                // A used result answers false and leaves that error as the last error, also over an earlier one.
                let done = crate::collections::read_only_error();
                return match done {
                    Err(Signal::Error(error)) if !statement => {
                        c.set_last_error(*error);
                        Ok(Value::Boolean(false))
                    }
                    other => other,
                };
            }
            if statement && !list.is_empty() {
                assume(crate::assumptions::Assumption::HttpGetValuesTarget);
            }
            list.extend(values.into_iter().map(|v| Value::Text(v.into())));
        }
        other => return unsupported(format!("HttpHeaders.GetValues into {}", other.describe())),
    }
    Ok(Value::Boolean(true))
}

/// `GetSecretValues(Name, var Values)` reads the secret values a name holds (corpus:"LT P97 Hdr SecretValues"):
/// - the name is matched without regard to case (corpus:"LT P97 Hdr SecretValues"/GetSecretValues_Array, corpus:"LT P97 Hdr SecretValues"/GetSecretValues_List); a name with only plain values, a missing name and an empty name
///   answer false (corpus:"LT P97 Hdr SecretValues"/GetSecretValues_Array), and so does a collection no GetHeaders filled (corpus:"LT P97 Hdr SecretValues"/GetSecretValues_UninitialisedHeaders);
/// - an array is filled from the first element; when the values do not fit, false and the array is left as it was
///   (corpus:"LT P97 Hdr SecretValues"/GetSecretValues_Array#'four_into_three' `four_into_three`);
/// - a list gets the values appended; on false it is left as it was (corpus:"LT P97 Hdr SecretValues"/GetSecretValues_ListIsClearedOrAppended);
/// - Remove and Clear drop the secret values (corpus:"LT P97 Hdr SecretValues"/GetSecretValues_AfterRemoveAndClear), TryAddWithoutValidation stores one (corpus:"LT P97 Hdr SecretValues"/GetSecretValues_AddedWithoutValidation).
///
/// The statement form (corpus:"LT Y71 Hdr SecretValues Stmt"/GetSecretValues_Statement_NotFound, corpus:"LT Y71 Hdr SecretValues Stmt"/GetSecretValues_Statement_ArrayTooSmall) fills the target the
/// same way for a name with secret values; where the used result answers false (a missing name, a name with only plain values,
/// the empty name) it raises `NavNclInvalidHeaderException` with code InvalidHeader, and more values than an array holds raise
/// the CopyArray length error (ArrayLengthMismatch). A name that is no token or a content header name is refused in both forms.
/// Whether a false answer sets the last error is not measured: it is left as it was, as GetValues does on request headers.
pub(super) fn headers_get_secret_values(c: &mut dyn Ctx, r: Option<&mut Value>, a: &mut [Value]) -> Out {
    let statement = !c.ret_used();
    if statement
        && matches!(r.as_deref(), Some(Value::Library(_, cell)) if matches!(&*cell.borrow(), LibraryValue::Empty))
    {
        return unsupported("HttpHeaders.GetSecretValues as a statement on headers no GetHeaders filled (not pinned)");
    }
    let name = text(a, 0)?;
    let values = with_bag(r.as_deref(), |b| {
        cookie_header_guard(b, Some(&name))?;
        if !name.is_empty() && restricted_lookup(b, &name).is_err() {
            return unsupported(format!(
                "HttpHeaders.GetSecretValues of `{name}`, a content header or no token (not pinned)"
            ));
        }
        assume_read(&b.items, &name, Read::Values);
        Ok(find(&b.items, &name)
            .filter(|h| h.secret && !h.values.is_empty())
            .map(|h| h.values.clone()))
    })??;
    let Some(values) = values.filter(|_| !name.is_empty()) else {
        if statement {
            return raise(
                "Exception of type 'Microsoft.Dynamics.Nav.Types.Exceptions.NavNclInvalidHeaderException' was thrown.",
                "InvalidHeader",
            );
        }
        return Ok(Value::Boolean(false));
    };
    let secret = |v: String| lib("SecretText", LibraryValue::Text(v.into()));
    match a.get(1) {
        Some(Value::Array(arr)) => {
            let mut arr = arr.borrow_mut();
            if values.len() > arr.len() {
                if statement {
                    return crate::array_builtins::raise_length_mismatch(values.len() as i64, arr.len());
                }
                return Ok(Value::Boolean(false));
            }
            for (i, v) in values.into_iter().enumerate() {
                arr[i] = secret(v);
            }
        }
        Some(Value::List(list)) => list.borrow_mut().extend(values.into_iter().map(secret)),
        other => return unsupported(format!("HttpHeaders.GetSecretValues into {}", other.describe())),
    }
    Ok(if statement { Value::Null } else { Value::Boolean(true) })
}

/// `TryAddWithoutValidation` adds without checking the value or the known headers: false for a name that is no
/// token, or for a content header on request, response or client headers; true otherwise
/// (corpus:"LT HtT Headers Errors"/TryAddWithoutValidationBasics, TryAddWithoutValidationRestricted).
pub(super) fn headers_try_add(_: &mut dyn Ctx, r: Option<&mut Value>, a: &mut [Value]) -> Out {
    let name = text(a, 0)?;
    let (value, secret) = text_or_secret(a, 1)?;
    with_bag(r.as_deref(), |b| {
        if name.is_empty() || name.chars().any(|c| !is_token_char(c)) {
            return Ok(Value::Boolean(false));
        }
        cookie_header_guard(b, Some(&name))?;
        if not_here(b.kind, &name) {
            return Ok(Value::Boolean(false));
        }
        // A known header is parsed here too, so its values read back as Add would have stored them; a value that does not parse is kept
        // as written (corpus:"LT P87 Header Values" KnownHeaderLists_*, `raw=Yes;get2=...`).
        let stored = match stored_name(&b.items, &name, b.kind) {
            Ok(n) => n,
            Err(e) => return Err(e),
        };
        add_value(b, &name, &value, secret, |b| {
            match typed_add(b, &name, &value) {
                Ok(Some(t)) if t.replace && !t.values.is_empty() => {
                    if position(&b.items, &name).is_some_and(|at| at + 1 < b.items.len()) {
                        assume(crate::assumptions::Assumption::HttpSecretHeaderNames);
                    }
                    replace_values(&mut b.items, stored, t.values, secret)
                }
                // A Cache-Control without a directive, where no header holds one, is kept as written.
                Ok(Some(t)) if t.replace => {
                    assume(crate::assumptions::Assumption::HttpSecretHeaderNames);
                    push_value(&mut b.items, &stored, value.clone(), secret)
                }
                Ok(Some(t)) => {
                    for v in t.values {
                        push_value(&mut b.items, &stored, v, secret);
                    }
                }
                Err(e @ Signal::Unsupported(_)) => return Err(e),
                _ => push_value(&mut b.items, &stored, value.clone(), secret),
            }
            Ok(())
        })?;
        note_step(b, if secret { Step::TryAddSecret } else { Step::TryAdd });
        Ok(Value::Boolean(true))
    })?
}
