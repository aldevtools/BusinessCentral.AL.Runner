//! `HttpResponseMessage`, `TestHttpRequestMessage`, `TestHttpResponseMessage` and `FileUpload`.

use super::*;
use crate::assumptions::{Assumption, HitBits, assume};
use crate::native::AlError;

// ------------------------------------------------------------------------------------------------ response

pub(super) fn response_status(_: &mut dyn Ctx, r: Option<&mut Value>, _: &mut [Value]) -> Out {
    with_response(r, |s| Value::Integer(s.status))
}

pub(super) fn response_reason(_: &mut dyn Ctx, r: Option<&mut Value>, _: &mut [Value]) -> Out {
    match with_response(r, |s| {
        (!s.reason_unpinned).then(|| Value::Text(s.reason.clone().into()))
    })? {
        Some(v) => Ok(v),
        None => unsupported(
            "ReasonPhrase of a response whose [HttpClientHandler] set a status and no ReasonPhrase: the phrase BC gives this status is not pinned (docs/probes-needed.md)",
        ),
    }
}

pub(super) fn response_blocked(_: &mut dyn Ctx, r: Option<&mut Value>, _: &mut [Value]) -> Out {
    with_response(r, |s| Value::Boolean(s.blocked))
}

pub(super) fn response_success(_: &mut dyn Ctx, r: Option<&mut Value>, _: &mut [Value]) -> Out {
    with_response(r, |s| Value::Boolean((200..300).contains(&s.status)))
}

pub(super) fn response_content(_: &mut dyn Ctx, r: Option<&mut Value>, _: &mut [Value]) -> Out {
    with_response(r, |s| s.content.clone())
}

pub(super) fn response_headers(_: &mut dyn Ctx, r: Option<&mut Value>, _: &mut [Value]) -> Out {
    with_response(r, |s| headers_value(&s.headers))
}

// ------------------------------------------------------------------------------------------------ test messages

pub(super) fn test_request_type(_: &mut dyn Ctx, r: Option<&mut Value>, _: &mut [Value]) -> Out {
    match with_test_request(r, |s| s.request_type.clone())? {
        Value::Null => unsupported("TestHttpRequestMessage.RequestType of a request no client call made: not measured"),
        v => Ok(v),
    }
}

pub(super) fn test_request_path(_: &mut dyn Ctx, r: Option<&mut Value>, _: &mut [Value]) -> Out {
    with_test_request(r, |s| Value::Text(s.path.clone().into()))
}

pub(super) fn test_request_query(_: &mut dyn Ctx, r: Option<&mut Value>, _: &mut [Value]) -> Out {
    with_test_request(r, |s| s.query.clone())
}

pub(super) fn test_request_secret(_: &mut dyn Ctx, r: Option<&mut Value>, _: &mut [Value]) -> Out {
    with_test_request(r, |s| Value::Boolean(s.has_secret_uri))
}

/// The error of a mocked status that is not one of the codes BC accepts, or `None` for an accepted one. A code from 300 to 399 is
/// a redirect, also one that no standard defines; every other code is not valid. The error comes before the write, so the
/// response keeps its status.
///
/// The raise and the code are pinned (no assumption) for 299, 418, 599, 0, 999, 1000 and -1 (corpus:"LT AY Http Handler"/PY_ReasonPhrase_2,
/// corpus:"LT AY Http Handler"/PY_ReasonPhrase_3) and for 301, 302 and 304 (corpus:"LT AY Http Handler"/PY_ReasonPhrase_1; the header of
/// that file: Windows BC 27.5 and 28.5 give the values of BC 29), and on the newest major for 99 and 600
/// (corpus:"LT DA Http Handler Odd"/Handler_StatusCodes, in English). The English text is pinned for the first seven, and by the last test on
/// the newest major for 99, 600, 301 and 304. The rest runs through the entry `http-mocked-status-refused`: a pinned raise with an
/// unpinned text marks only the readers of the text.
///
/// The text follows the `GlobalLanguage(n)` of the calls that still run (`Ctx::platform_text_language`), also inside a report that
/// sets `CurrReport.Language`, so `Ctx::language` is not asked.
fn status_refusal(c: &dyn Ctx, n: i32) -> Option<AlError> {
    if matches!(
        n,
        100..=103 | 200..=208 | 226 | 400..=417 | 421..=424 | 426 | 428 | 429 | 431 | 451 | 500..=508 | 510 | 511
    ) {
        return None;
    }
    let language = c.platform_text_language();
    // The pins of the newest major ran in English throughout.
    let english_session = language == Some(1033) && c.session_locale().is_none_or(|(global, ..)| global == 1033);
    let on_every_major = matches!(n, 299 | 418 | 599 | 0 | 999 | 1000 | -1);
    let newest_major = c.http_handler_response_measured();
    // In a session StartSession started the language is not measured: the first seven keep the answer they had.
    let language = language.or(on_every_major.then_some(1033));
    // Under any other id with the English texts the first seven keep the answer they had, unmarked: it is the same text.
    let text_pinned = language.is_some_and(status_texts::is_english)
        && (on_every_major || english_session && newest_major && matches!(n, 99 | 600 | 301 | 304));
    let raise_pinned =
        on_every_major || matches!(n, 301 | 302 | 304) || newest_major && english_session && matches!(n, 99 | 600);
    let mut text_hits = HitBits::EMPTY;
    if !raise_pinned {
        assume(Assumption::HttpMockedStatusRefused);
    } else if !text_pinned {
        text_hits = text_hits.with(Assumption::HttpMockedStatusRefused);
    }
    let refused = match language {
        Some(language) => AlError {
            message: status_texts::text(language, n),
            code: "InvalidValue".into(),
            ..Default::default()
        },
        None => crate::native::unpinned_text_error(
            "InvalidValue",
            "the text of a refused mocked HTTP status code in a session of StartSession",
        ),
    };
    Some(AlError { text_hits, ..refused })
}

pub(super) fn test_response_status(c: &mut dyn Ctx, r: Option<&mut Value>, a: &mut [Value]) -> Out {
    match a.first() {
        None => with_test_response(c, r, |s| Value::Integer(s.status)),
        Some(Value::Integer(n)) => {
            let n = *n;
            if let Some(error) = status_refusal(c, n) {
                return Err(Signal::Error(Box::new(error)));
            }
            with_test_response(c, r, |s| s.status = n).map(|()| Value::Null)
        }
        Some(other) => unsupported(format!("HttpStatusCode set from {}", other.describe())),
    }
}

pub(super) fn test_response_reason(c: &mut dyn Ctx, r: Option<&mut Value>, a: &mut [Value]) -> Out {
    if a.is_empty() {
        return with_test_response(c, r, |s| Value::Text(s.reason.clone().into()));
    }
    let t = text(a, 0)?;
    with_test_response(c, r, |s| {
        s.reason = t;
        s.reason_set = true;
    })
    .map(|()| Value::Null)
}

pub(super) fn test_response_blocked(c: &mut dyn Ctx, r: Option<&mut Value>, a: &mut [Value]) -> Out {
    match a.first() {
        None => with_test_response(c, r, |s| Value::Boolean(s.blocked)),
        Some(Value::Boolean(b)) => {
            let b = *b;
            with_test_response(c, r, |s| s.blocked = b).map(|()| Value::Null)
        }
        Some(other) => unsupported(format!("IsBlockedByEnvironment set from {}", other.describe())),
    }
}

pub(super) fn test_response_success(c: &mut dyn Ctx, r: Option<&mut Value>, a: &mut [Value]) -> Out {
    match a.first() {
        None => with_test_response(c, r, |s| Value::Boolean(s.success)),
        Some(Value::Boolean(b)) => {
            let b = *b;
            with_test_response(c, r, |s| s.success = b).map(|()| Value::Null)
        }
        Some(other) => unsupported(format!("IsSuccessfulRequest set from {}", other.describe())),
    }
}

pub(super) fn test_response_content(c: &mut dyn Ctx, r: Option<&mut Value>, _: &mut [Value]) -> Out {
    with_test_response(c, r, |s| s.content.clone())
}

pub(super) fn test_response_headers(c: &mut dyn Ctx, r: Option<&mut Value>, _: &mut [Value]) -> Out {
    with_test_response(c, r, |s| headers_value(&s.headers))
}

// ------------------------------------------------------------------------------------------------ misc

/// A `FileUpload` no client filled: `FileName()` is a null string (assigned to a Text it is empty) and
/// `CreateInStream` opens an empty stream without an error
/// (corpus:"Probe Http FileUpload FE"/FileUpload_NoClientFilled_OpensAnEmptyStream).
/// A filled FileUpload cannot exist here: there is no client.
pub(super) fn file_upload_name(_: &mut dyn Ctx, _: Option<&mut Value>, _: &mut [Value]) -> Out {
    Ok(Value::Null)
}

pub(super) fn file_upload_create_in(_: &mut dyn Ctx, _: Option<&mut Value>, a: &mut [Value]) -> Out {
    crate::stream::create_empty_in_stream(a)?;
    Ok(Value::Null)
}
