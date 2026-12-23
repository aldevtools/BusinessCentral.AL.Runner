//! `HttpContent`: writing and reading the body.

use super::secret_read::Call;
use super::*;

// ------------------------------------------------------------------------------------------------ content

pub(super) fn write_from(_: &mut dyn Ctx, r: Option<&mut Value>, a: &mut [Value]) -> Out {
    let t = text(a, 0)?;
    with_content(r, |s| {
        s.note(Call::WriteText);
        // Only the first text write on the request's own uninitialized content is the shape corpus PR 1424 measured
        // (assumption http-contains-empty-name); a write on any other content leaves headers that probe did not see.
        if s.written || !s.uninitialized {
            s.headers.borrow_mut().edited = true;
        }
        s.write_body(t.into_bytes(), false)
    })
    .map(|()| Value::Null)
}

/// `WriteFrom(SecretText)`: the body is the secret's text and the content is secret: `IsSecretContent` is true, `ReadAs(SecretText)`
/// gives it back, `ReadAs(Text)` answers false, and `Contains('Content-Type')` answers false while the headers list one
/// name: the Content-Type is a SecretText entry now (`headers::set_default_content_type`)
/// (corpus:"LT P97 Content Secret"/Secret_Content_Basics, corpus:"LT P97 Content Secret"/Plain_Content_Basics, corpus:"LT P97 Content Secret"/Secret_Overwrite_Order, corpus:"LT P97 Content Secret"/Secret_EmptyValue, corpus:"LT P97 Content Secret"/Secret_WriteFromInStream; al-runner issue 6161). A later
/// WriteFrom of text or a stream, and Clear, make it plain again (corpus:"LT P97 Content Secret"/Secret_Overwrite_Order, corpus:"LT P97 Content Secret"/Secret_EmptyValue, corpus:"LT P97 Content Secret"/Secret_WriteFromInStream, corpus:"LT P97 Content Secret"/Secret_Content_Headers).
pub(super) fn write_from_secret(_: &mut dyn Ctx, r: Option<&mut Value>, a: &mut [Value]) -> Out {
    let (t, _) = text_or_secret(a, 0)?;
    with_content(r, |s| {
        s.note(if t.is_empty() { Call::Other } else { Call::WriteSecret });
        s.write_body(t.into_bytes(), true);
        s.secret = true;
        let mut bag = s.headers.borrow_mut();
        set_default_content_type(&mut bag.items, true);
        bag.edited = true;
    })
    .map(|()| Value::Null)
}

/// `IsSecretContent()`: the last WriteFrom took a SecretText (corpus:"LT P97 Content Secret"; corpus:"LT UF Http Clear"/ClearContent_AfterFilling
/// after a Clear and a WriteFrom of text).
pub(super) fn is_secret_content(_: &mut dyn Ctx, r: Option<&mut Value>, _: &mut [Value]) -> Out {
    with_content(r, |s| {
        s.note(Call::IsSecretContent);
        Value::Boolean(s.secret)
    })
}

/// `ReadAs(var SecretText)` with its result used answers true and gives the body as a secret, of a secret or a plain content, a
/// new one included (corpus:"LT P97 Content Secret"/TryReadSecret with corpus:"LT P97 Content Secret", corpus:"LT P97 Content Secret"/Secret_Content_OnRequest, corpus:"LT P97 Content Secret"/Secret_Content_Unicode_Long).
///
/// The statement form gives the body the same way after the call sequences `SecretReadShape::statement_gives_body` lists
/// (corpus:"N4 ReadAs Secret Statement"; corpus:"LT CZ Http No Network"/DescribeContent with corpus:"LT CZ Http No Network"/HttpContentCodeunit_CreateFromSecretText and
/// corpus:"LT HTTP ReadAs Secret Cleared", `SecretReadShape::statement_gives_body`). On the content of a request that has none,
/// after the sequences `SecretReadShape::without_content_measured` lists, the statement raises NotInitialized and the
/// result-used form answers false, and both leave the secret (N4:188-223). Every other statement, and every other read of
/// the content of a request that has none, is refused.
pub(super) fn read_as_secret(c: &mut dyn Ctx, r: Option<&mut Value>, a: &mut [Value]) -> Out {
    let used = c.ret_used();
    let (data, uninit, shape) = with_content(r, |s| {
        s.read_since_write = true;
        // `Contains('')` after a read is not measured (`HeaderBag::edited`).
        s.headers.borrow_mut().edited = true;
        let shape = s.secret_read;
        s.note(if used { Call::SecretUsed } else { Call::SecretStatement });
        (s.data.clone(), s.uninitialized, shape)
    })?;
    if uninit {
        if !shape.without_content_measured(used) {
            return unsupported(if used {
                "HttpContent.ReadAs(SecretText) on the content of a request that has none (not pinned)"
            } else {
                "HttpContent.ReadAs(SecretText) as a statement (not pinned)"
            });
        }
        return if used {
            Ok(Value::Boolean(false))
        } else {
            content_not_initialized()
        };
    }
    if !used && !shape.statement_gives_body() {
        return unsupported("HttpContent.ReadAs(SecretText) as a statement (not pinned)");
    }
    let Ok(t) = String::from_utf8(data) else {
        return unsupported("HttpContent.ReadAs(SecretText) of a body that is not UTF-8 (not pinned)");
    };
    a[0] = lib("SecretText", LibraryValue::Text(t.into()));
    Ok(if used { Value::Boolean(true) } else { Value::Null })
}

/// The error of a read of the content a request has when none was set (corpus:"LT PnE Http Content"/RequestWithoutContent, corpus:"LT HtT Request"
/// FreshRequestContent).
fn content_not_initialized() -> Out {
    raise(
        "Microsoft.Dynamics.Nav.Runtime.NavHttpContent variable not initialized.",
        "NotInitialized",
    )
}

/// `WriteFrom(InStream)` takes the bytes the stream has left. The source then is not at its end
/// (corpus:"LT DB Http Content Leads"/WriteFromStream_ReadAsTwice); any other use of it is not pinned and refused (`stream::hand_to_content`).
pub(super) fn write_from_stream(c: &mut dyn Ctx, r: Option<&mut Value>, a: &mut [Value]) -> Out {
    let mut r = r;
    let kept = with_content(r.as_deref_mut(), |s| keep_stream_content_type(c, s, a.first()))??;
    let bytes = crate::stream::hand_to_content(&mut a[0])?;
    if matches!(kept, StreamType::Assumed) {
        assume(crate::assumptions::Assumption::HttpStreamWriteKeepsRemovedContentType);
    }
    with_content(r, |s| {
        s.note(Call::Other);
        s.write_body(bytes, !matches!(kept, StreamType::Default));
        match kept {
            StreamType::Secret => keep_secret_content_type(&mut s.headers.borrow_mut().items),
            // Main set the default here.
            StreamType::Left => assume(crate::assumptions::Assumption::HttpSecretHeaderNames),
            StreamType::Default | StreamType::Assumed => {}
        }
        s.headers.borrow_mut().edited = true;
        s.from_stream = true;
    })
    .map(|()| Value::Null)
}

/// What `WriteFrom(InStream)` does to the Content-Type.
enum StreamType {
    /// Sets the default.
    Default,
    /// Leaves a SecretText entry as it is (http-secret-header-names).
    Secret,
    /// A secret content without a SecretText entry keeps what its headers hold, also no Content-Type
    /// (http-secret-header-names).
    Left,
    /// Leaves it as it is (assumption http-stream-write-keeps-removed-content-type).
    Assumed,
}

/// Whether `WriteFrom(InStream)` keeps the content's Content-Type as it is (assumption
/// http-stream-write-keeps-removed-content-type) instead of setting the default (`write_body`). The content of a response
/// a test handler filled is in no measured state, whatever its headers hold: it refuses, also after a `Clear`. A SecretText
/// Content-Type stays, and a secret content keeps whatever its headers hold. A
/// Content-Type of exactly `text/plain; charset=utf-8` takes the default as main did (corpus:"LT P97 Content Secret"/Secret_WriteFromInStream;
/// corpus:"LT P87 Content Stream"/BlobStream_HeaderBeforeWrite). Every other header state runs only in the states corpus PR 1424 measured
/// (tests/al-language/http/content/HttpContent.al:717-793), on the minors it measured, else it refuses before the stream is
/// read:
/// - the headers hold nothing, or, after a WriteFrom, exactly `Content-Type: application/json`;
/// - the content is initialized, no WriteFrom(InStream) and no ReadAs since the last WriteFrom or Clear, its body was not
///   handed out as a stream, and it has no secret header;
/// - the stream is an InStream of a Blob field, at its start, never read, assigned or handed to a content before.
fn keep_stream_content_type(c: &dyn Ctx, s: &HttpContentState, stream: Option<&Value>) -> Result<StreamType, Signal> {
    if s.handler_filled {
        return unmeasured_stream_write();
    }
    let headers = s.headers.borrow();
    let entry = find(&headers.items, "Content-Type");
    if entry.is_some_and(|h| h.secret) {
        return Ok(StreamType::Secret);
    }
    let content_type = entry.map(|h| &h.values[..]);
    if content_type.is_some_and(|v| v == ["text/plain; charset=utf-8"]) {
        return Ok(StreamType::Default);
    }
    if s.secret {
        return Ok(StreamType::Left);
    }
    let measured_type = headers.items.is_empty()
        || (s.written && headers.items.len() == 1 && content_type.is_some_and(|v| v == ["application/json"]));
    let measured_content = !s.uninitialized
        && !s.from_stream
        && !s.stream_taken
        && !s.read_since_write
        && headers.items.iter().all(|h| !h.secret);
    let measured_stream = matches!(stream, Some(Value::Library(_, cell)) if matches!(&*cell.borrow(),
        LibraryValue::InStream(s) if s.on_blob_field && s.pos == 0 && s.uses == 0 && !s.shared_by_assign
            && !s.handed_to_content && !s.owner_gone && !s.not_initialized));
    if measured_type && measured_content && measured_stream && c.http_probe_1424_measured() {
        return Ok(StreamType::Assumed);
    }
    unmeasured_stream_write()
}

fn unmeasured_stream_write() -> Result<StreamType, Signal> {
    unsupported(
        "HttpContent.WriteFrom(InStream) with a changed Content-Type in an unmeasured version, header or stream state",
    )
}

/// The charset of the first value of the Content-Type, a SecretText one too (http-secret-header-names).
fn content_charset(items: &[Header]) -> Option<String> {
    let entry = find(items, "Content-Type")?;
    let charset = entry.values.first()?.split(';').skip(1).find_map(|p| {
        let (k, v) = p.split_once('=')?;
        k.trim()
            .eq_ignore_ascii_case("charset")
            .then(|| v.trim().trim_matches('"').to_ascii_lowercase())
    });
    // Without a text value and with UTF-8 the body reads as it did before the header was read at all.
    if entry.secret && (entry.plain || charset.as_deref().is_some_and(|c| c != "utf-8")) {
        assume(crate::assumptions::Assumption::HttpSecretHeaderNames);
    }
    charset
}

/// `ReadAs(var Text)` gives the body back, UTF-8 decoded; a content nobody wrote to reads as an empty text and
/// answers true (corpus:"W4 Http Content Tests"/ReadAs_FreshContent). On the content a request has when none was set, four shapes are
/// pinned:
/// - `Req.Content.ReadAs(Txt)` with its result used answers false and leaves the text (corpus:"LT HtT Request"/FreshRequestContent,
///   FreshRequestContent);
/// - `Req.Content.ReadAs(Txt)` as a statement raises `NotInitialized` (corpus:"LT PnE Http Content"/RequestWithoutContent,
///   RequestWithoutContent, under asserterror);
/// - a copy of it in a variable (`Content := Req.Content`), called as a statement, raises `NotInitialized`
///   (corpus:"W4 Http Content Tests"/RequestWithoutContent_ReadAs, RequestWithoutContent_ReadAs, through a TryFunction);
/// - a copy with the result used answers false and leaves the text (corpus:"LT PnE Http Content"/PwTryCopyReadAsText with corpus:"LT PnE Http Content"/PW_RequestWithoutContent_CopyAndStream,
///   PW_RequestWithoutContent_CopyAndStream `copyTextUsed`: `Yes answer=No text=kept`, no error).
pub(super) fn read_as(c: &mut dyn Ctx, r: Option<&mut Value>, a: &mut [Value]) -> Out {
    let mut r = r;
    // A secret content does not read as text: with the result used the call answers false and leaves the text
    // (corpus:"LT P97 Content Secret"/TryReadText with corpus:"LT P97 Content Secret"/Secret_Content_Basics, corpus:"LT P97 Content Secret"/Secret_Overwrite_Order, corpus:"LT P97 Content Secret"/Secret_EmptyValue, corpus:"LT P97 Content Secret"/Secret_WriteFromInStream). The statement form is not pinned.
    if with_content(r.as_deref_mut(), |s| {
        s.note(Call::Other);
        s.read_since_write = true;
        // `Contains('')` after a read is not measured (`HeaderBag::edited`).
        s.headers.borrow_mut().edited = true;
        s.secret
    })? {
        if c.ret_used() {
            return Ok(Value::Boolean(false));
        }
        return unsupported(
            "HttpContent.ReadAs(Text) as a statement on a content written from a SecretText (not pinned)",
        );
    }
    let (data, uninit, charset, taken) = with_content(r, |s| {
        let charset = content_charset(&s.headers.borrow().items);
        // Reading the body makes the content buffer it, and its headers then list a Content-Length of the body's length when they
        // hold none (corpus:"LT PnE Http Content"/WriteFromText_ThenReadAndHeaders reads `5` after WriteFrom('hello')
        // and ReadAs; corpus:"LT AY Content Length" ContentLength_* and PY_*: none after ReadAs(InStream), an empty body reads
        // `0`). A Content-Length the headers already hold stays as it is: one an earlier read put there (PY_ContentLength_LongerBodyAfterRead
        // `second_read` Yes[5]) and one added by hand (corpus:"LT AY Content Length"/SE_ContentLength_AddedByHandBeforeRead `Yes[3]`).
        if !s.uninitialized {
            let mut bag = s.headers.borrow_mut();
            if find(&bag.items, "Content-Length").is_none() {
                push_value(&mut bag.items, "Content-Length", s.data.len().to_string(), false);
            }
        }
        let taken = s.stream_taken && (s.copied || s.from_stream);
        (s.data.clone(), s.uninitialized, charset, taken)
    })?;
    if uninit {
        return if c.ret_used() {
            Ok(Value::Boolean(false))
        } else {
            content_not_initialized()
        };
    }
    // Once the body was handed out as a stream, whether that stream was read to its end, in part or not at all: a copy of a
    // content (corpus:"LT DB Http Content Leads"/ResponseContent_ReadAsStreamTwice_Assigned, corpus:"LT DB Http Content Leads"/QG_RespContentCopy_StreamPartlyRead_ThenText, corpus:"LT DB Http Content Leads"/QG_RespContentCopy_StreamNotRead_ThenText QG_RespContentCopy_*) and a content written from a
    // stream (corpus:"LT DB Http Content Leads"/WriteFromStream_ReadAsStreamTwice, corpus:"LT DB Http Content Leads"/QG_StreamContent_StreamPartlyRead_ThenText, corpus:"LT DB Http Content Leads"/QG_StreamContent_StreamNotRead_ThenText QG_StreamContent_*) read an empty text; the response's own content (corpus:"LT DB Http Content Leads"/ResponseContent_ReadAsStreamTwice_Chained, corpus:"LT DB Http Content Leads"/QG_RespContent_StreamPartlyRead_ThenText, corpus:"LT DB Http Content Leads"/QG_RespContent_StreamNotRead_ThenText QG_RespContent_*)
    // and a variable written from a text (corpus:"LT P97 Content Read"/WriteFrom_Text_Repeated, corpus:"LT DB Http Content Leads"/QG_TextContent_StreamPartlyRead_ThenText, corpus:"LT DB Http Content Leads"/QG_TextContent_StreamNotRead_ThenText
    // QG_TextContent_*) still read the body.
    if taken {
        a[0] = Value::Text(String::new().into());
        return Ok(Value::Boolean(true));
    }
    // The body is read with the charset of the Content-Type header (corpus:"LT P87 Content Type"/ReadAsIgnoresCharsetHeader,
    // whatever its name says: iso-8859-1 reads each byte as a character, utf-16 reads little-endian units, a lone last byte is U+FFFD;
    // no charset, or another type, is UTF-8). A charset not measured stays refused.
    let decoded = match charset.as_deref() {
        None | Some("utf-8") => String::from_utf8_lossy(&data).into_owned(),
        Some("iso-8859-1" | "latin1") => data.iter().map(|b| char::from(*b)).collect(),
        Some("utf-16" | "utf-16le") => {
            let mut units: Vec<u16> = data.chunks_exact(2).map(|c| u16::from_le_bytes([c[0], c[1]])).collect();
            let mut text = String::from_utf16_lossy(&units);
            if data.len() % 2 == 1 {
                text.push('\u{FFFD}');
            }
            units.clear();
            text
        }
        Some(other) => {
            return unsupported(format!(
                "HttpContent.ReadAs(Text) with the charset {other}: not measured"
            ));
        }
    };
    a[0] = Value::Text(decoded.into());
    Ok(Value::Boolean(true))
}

/// `ReadAs(var InStream)` hands the body out once: a second read gets an empty stream
/// (corpus:"LT HtT Content Stream"/ReadAsInStreamTwice).
///
/// On the content a request has when none was set (corpus:"LT PnE Http Content"/PwTryReadAsStreamUsed, corpus:"LT PnE Http Content"/PwTryReadAsStreamStatement, corpus:"LT PnE Http Content"/PwTryCopyReadAsStreamUsed with corpus:"LT PnE Http Content"/PW_RequestWithoutContent_CopyAndStream,
/// PW_RequestWithoutContent_CopyAndStream): `Req.Content.ReadAs(InStream)` with its result used answers false and raises
/// nothing (`streamUsed`), and so does a copy of it in a variable (`copyStreamUsed`); `Req.Content.ReadAs(InStream)` as a
/// statement raises `NotInitialized` (`streamStatement`). The stream variable is not touched; one that already
/// holds a stream would stay readable, which no test pins, so that call refuses. A copy called as a statement is not
/// pinned and refuses.
pub(super) fn read_as_stream(c: &mut dyn Ctx, r: Option<&mut Value>, a: &mut [Value]) -> Out {
    let mut r = r;
    // On a secret content the stream is left not initialized (corpus:"LT P97 Content Secret"/TryReadStream: its EOS raises NotInitialized); what the
    // call answers is not pinned.
    if with_content(r.as_deref_mut(), |s| {
        s.note(Call::Other);
        s.read_since_write = true;
        // `Contains('')` after a read is not measured (`HeaderBag::edited`).
        s.headers.borrow_mut().edited = true;
        s.secret
    })? {
        return unsupported(
            "HttpContent.ReadAs(InStream) on a content written from a SecretText (its result is not pinned)",
        );
    }
    let (data, uninit, copied) = with_content(r, |s| {
        if s.uninitialized {
            return (Vec::new(), true, s.copied);
        }
        let out = if s.stream_taken { Vec::new() } else { s.data.clone() };
        s.stream_taken = true;
        (out, false, s.copied)
    })?;
    if uninit {
        let holds_stream = match a.first() {
            Some(Value::Library(_, h)) => !crate::stream_cleared::holds_no_stream(&h.borrow()),
            _ => true,
        };
        return match (c.ret_used(), copied) {
            (true, _) if holds_stream => unsupported(
                "HttpContent.ReadAs(InStream) on the content of a request that has none, into a stream variable that already holds a stream (not pinned)",
            ),
            (true, _) => Ok(Value::Boolean(false)),
            (false, false) => content_not_initialized(),
            (false, true) => unsupported(
                "HttpContent.ReadAs(InStream) as a statement, on a copy of the content of a request that has none (not pinned)",
            ),
        };
    }
    let stream =
        crate::stream::InState::snapshot(data, crate::stream::Encoding::Utf8).made_by(crate::stream::Made::HttpContent);
    crate::stream::set_stream(&a[0], LibraryValue::InStream(stream))?;
    Ok(Value::Boolean(true))
}

/// `GetHeaders(var Headers)` hands out the content's own header list (corpus:"Test HttpRequestMessage"/HttpRequestMessage_SetContentAndHeaders_DoesNotThrow); the
/// uninitialized content of a request raises `NotInitialized` (corpus:"LT HtT Request"/FreshRequestContent). With the
/// result used it answers false, raises nothing, leaves the headers variable as it was and the content uninitialized
/// (corpus:"LT Y62 Content Headers"/GetHeaders_ResultUsed_FreshRequest, corpus:"LT Y62 Content Headers"/GetHeaders_ResultUsed_ThenStatementAndReadAs); on a
/// copy of such a content that is not pinned.
pub(super) fn get_headers(c: &mut dyn Ctx, r: Option<&mut Value>, a: &mut [Value]) -> Out {
    let (list, uninit, copied) = with_content(r, |s| {
        s.note(Call::GetHeaders);
        (s.headers.clone(), s.uninitialized, s.copied)
    })?;
    if uninit && c.ret_used() {
        if copied {
            return unsupported(
                "HttpContent.GetHeaders with its result used, on a copy of the content of a request that has none (not pinned)",
            );
        }
        return Ok(Value::Boolean(false));
    }
    if uninit {
        return content_not_initialized();
    }
    hand_out_headers(a.first(), &list)?;
    Ok(Value::Boolean(true))
}

/// `Clear` empties the body and gives the content its own fresh headers, the Content-Type among them
/// (corpus:"LT HtT Content Text"/ClearContent).
pub(super) fn content_clear(_: &mut dyn Ctx, r: Option<&mut Value>, _: &mut [Value]) -> Out {
    with_content(r, |s| {
        s.note(Call::Clear);
        s.clear_body()
    })
    .map(|()| Value::Null)
}

impl HttpContentState {
    /// A content with its own data and its own headers. The content the copy is taken of is `Other` afterwards
    /// (`SecretReadShape::of_copy`).
    pub fn deep_copy(&mut self) -> HttpContentState {
        let secret_read = self.secret_read.of_copy();
        self.secret_read = SecretReadShape::Other;
        let bag = self.headers.borrow();
        let copy = new_header_list(bag.kind);
        {
            let mut c = copy.borrow_mut();
            c.items = bag.items.clone();
            // `Contains('')` on a copy is not measured (`HeaderBag::edited`).
            c.edited = true;
        }
        HttpContentState {
            data: self.data.clone(),
            headers: copy,
            uninitialized: self.uninitialized,
            stream_taken: self.stream_taken,
            written: self.written,
            copied: true,
            from_stream: self.from_stream,
            secret: self.secret,
            secret_read,
            untouched: false,
            read_since_write: self.read_since_write,
            handler_filled: self.handler_filled,
        }
    }

    /// Moves `secret_read` after a content method.
    fn note(&mut self, call: Call) {
        self.secret_read = self.secret_read.after(call);
    }

    /// `Clear`: the content gets no body and a header collection of its own that holds the Content-Type; a header
    /// collection handed out before keeps what it held (corpus:"LT HtT Content Text"/ClearContent,
    /// corpus:"LT P87 Content Headers"/ClearAfterAdd, ClearBeforeWrite, ClearFresh).
    fn clear_body(&mut self) {
        let headers = new_header_list(HeaderKind::Content);
        {
            let mut bag = headers.borrow_mut();
            bag.items.push(Header::default_content_type());
            bag.edited = true;
        }
        self.read_since_write = false;
        self.data = Vec::new();
        self.headers = headers;
        self.uninitialized = false;
        self.stream_taken = false;
        self.written = false;
        self.from_stream = false;
        self.secret = false;
    }

    /// `WriteFrom` of text or a stream replaces the body. The header collection stays the one every `HttpHeaders` handed out
    /// shows, with its other headers kept.
    ///
    /// Pinned: a text write, and a stream write on headers whose Content-Type is the default, set the Content-Type to
    /// `text/plain; charset=utf-8`, put first when it was removed (corpus:"LT P87 Content Headers"/AddThenWrite_Text, corpus:"LT P87 Content Headers"/WriteThenAdd_Text, corpus:"LT P87 Content Headers"/RewriteKeepsHeader;
    /// corpus:"LT P87 Content Type"/HeaderBeforeWrite, corpus:"LT P87 Content Type"/WriteAfterRemovedType; corpus:"LT P87 Content Stream"/BlobStream_HeaderBeforeWrite; corpus:"LT P100 Content Headers"/P100_Text_KnownHeaders).
    ///
    /// Assumed: with `keep_type` (a stream write in a state `keep_stream_content_type` admits) the Content-Type stays as it
    /// is, absent or `application/json` (assumption http-stream-write-keeps-removed-content-type).
    ///
    /// A Content-Length the headers already hold (see `read_as`) is not
    /// rewritten: it stays for an empty body (corpus:"LT AY Content Length"/ContentLength_SecondWriteFrom `empty`
    /// `Yes[13]`), for a body of the same length (P100_SecondWrite_ReplacesBody, 5 bytes twice) and for a longer, a shorter or a
    /// stream body (corpus:"LT AY Content Length"/PY_ContentLength_LongerBodyAfterRead, corpus:"LT AY Content Length"/PY_ContentLength_ShorterBodyAfterRead, corpus:"LT AY Content Length"/PY_ContentLength_InStreamAfterRead `Yes[5]`).
    /// Pinned for a value a read put there (corpus:"LT AY Content Length" PY_ContentLength_*) and for one added by hand, before or after a
    /// read, with or without a body before it (AyContentLength.al:366-460, Y2_ContentLength_AddedByHand*).
    fn write_body(&mut self, data: Vec<u8>, keep_type: bool) {
        self.read_since_write = false;
        if !keep_type {
            set_default_content_type(&mut self.headers.borrow_mut().items, false);
        }
        self.data = data;
        self.uninitialized = false;
        self.stream_taken = false;
        self.written = true;
        self.from_stream = false;
        self.secret = false;
    }
}
