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

/// The languages whose texts of a refused mocked status are served.
#[derive(Clone, Copy)]
enum StatusTexts {
    English,
    German,
    Danish,
    French,
}

/// The texts BC shows under the session language `language`. It has translations under 44 of the 248 ids of table Windows
/// Language and shows the English texts under all others. `None`: a translation that is not served. Measured by
/// corpus-pr2818:"LT HtT Test Messages"/TestResponse_SetStatus_RefusedCodes_EveryWindowsLanguage (which ids are translated, and which
/// share their texts) and corpus-pr2818:"LT HtT Test Messages"/TestResponse_SetStatus_RefusedCodes_OtherLanguages (the texts).
fn status_texts(language: i32) -> Option<StatusTexts> {
    match language {
        1031 | 3079 => Some(StatusTexts::German),
        1030 => Some(StatusTexts::Danish),
        1036 | 2060 | 4108 => Some(StatusTexts::French),
        1026
        | 1028
        | 1029
        | 1032
        | 1034
        | 1035
        | 1038..=1046
        | 1048..=1051
        | 1053..=1055
        | 1058
        | 1060..=1063
        | 1066
        | 2052
        | 2055
        | 2058
        | 2064
        | 2067
        | 2070
        | 3076
        | 3082
        | 3084
        | 9242 => None,
        _ => Some(StatusTexts::English),
    }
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
    let texts = match language {
        Some(language) => status_texts(language),
        // A session StartSession started: the first seven keep the answer they had.
        None => on_every_major.then_some(StatusTexts::English),
    };
    // Under any other id with the English texts the first seven keep the answer they had, unmarked: it is the same text.
    let text_pinned = matches!(texts, Some(StatusTexts::English))
        && (on_every_major || english_session && newest_major && matches!(n, 99 | 600 | 301 | 304));
    let raise_pinned =
        on_every_major || matches!(n, 301 | 302 | 304) || newest_major && english_session && matches!(n, 99 | 600);
    let mut text_hits = HitBits::EMPTY;
    if !raise_pinned {
        assume(Assumption::HttpMockedStatusRefused);
    } else if !text_pinned {
        text_hits = text_hits.with(Assumption::HttpMockedStatusRefused);
    }
    let redirect = (300..=399).contains(&n);
    let Some(texts) = texts else {
        return Some(AlError {
            text_hits,
            ..crate::native::unpinned_text_error(
                "InvalidValue",
                "the text of a refused mocked HTTP status code in this language",
            )
        });
    };
    let message = match (texts, redirect) {
        (StatusTexts::English, true) => format!(
            "The value '{n}' is outside the allowed range for mocked HTTP status codes. Redirect (3**) status codes are not permitted."
        ),
        (StatusTexts::English, false) => format!("The value '{n}' is not a valid HTTP status code."),
        (StatusTexts::German, true) => format!(
            "Der Wert \u{201e}{n}\u{201c} liegt au\u{df}erhalb des zul\u{e4}ssigen Bereichs f\u{fc}r simulierte HTTP-Statuscodes. Weiterleitungs-Statuscodes (3**) sind nicht zul\u{e4}ssig."
        ),
        (StatusTexts::German, false) => {
            format!("Der Wert \u{201e}{n}\u{201c} ist kein zul\u{e4}ssiger HTTP-Statuscode.")
        }
        (StatusTexts::Danish, true) => format!(
            "V\u{e6}rdien \"{n}\" er uden for det tilladte interval for simulerede HTTP-statuskoder. Omdirigeringsstatuskoder (3**) er ikke tilladt."
        ),
        (StatusTexts::Danish, false) => format!("V\u{e6}rdien \"{n}\" er ikke en gyldig HTTP-statuskode."),
        (StatusTexts::French, true) => format!(
            "La valeur \u{ab}\u{a0}{n}\u{a0}\u{bb} est en dehors de la plage autoris\u{e9}e pour les codes de statut HTTP simul\u{e9}s. Les codes de statut de redirection (3**) ne sont pas autoris\u{e9}s."
        ),
        (StatusTexts::French, false) => {
            format!("La valeur \u{ab}\u{a0}{n}\u{a0}\u{bb} n\u{2019}est pas un code statut HTTP valide.")
        }
    };
    Some(AlError {
        message,
        code: "InvalidValue".into(),
        text_hits,
        ..Default::default()
    })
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
