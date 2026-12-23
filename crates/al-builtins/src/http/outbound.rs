//! What a request no `[HttpClientHandler]` answers does when it fails before any connection is made, and when the
//! outbound-request approval prompt is answered. The one owner of those errors, the prompt's texts and the
//! response such a request leaves. Entry points: `failure_without_connection`, `failed_connection`, `allowed_failure`,
//! `blocked`, `prompt_instruction`; `answer_failed` writes the response.
//!
//! The prompt cells are unpinned (corpus PR 1958, merged, not in the pinned corpus; its tests are compiled only where the
//! prompt is asked): assumption `http-outbound-prompt`.

use super::*;
use crate::assumptions::Assumption;
use crate::native::{AlError, ErrorOrigin};
use crate::value::FailedRequest;

const SECURITY: &str = "There was an error while executing the HTTP request, the connecting endpoint violates security requirements. Make sure you are connecting to a valid endpoint.";
const SOCKET: &str =
    "There was an error while executing the HTTP request. Make sure you are connecting to a valid endpoint.";
/// corpus PR 1958: HttpSendFailurePrompt.al `Send_*_BlockOnce`.
const BLOCKED: &str = "The request was blocked by the runtime to prevent accidental use of production services.";
/// The reporter's Windows run (al-runner issue 10323, BC 29.0.54011.56057): `https://127.0.0.1:1`, Allow Once.
const CONNECTION: &str = "There was an error while executing the HTTP request, error request: ConnectionError. Make sure you are connecting to a valid endpoint.";

/// The options of the outbound-request approval prompt, in BC's order (corpus PR 1958, `Send_Loopback_AllowOnce`).
pub const PROMPT_OPTIONS: &str = "Allow Always,Allow Once,Block Always,Block Once";

/// The instruction of the prompt, naming the extension whose code sends the request (corpus PR 1958,
/// `Send_Loopback_AllowOnce`).
pub fn prompt_instruction(name: &str, publisher: &str) -> String {
    format!(
        "The extension '{name} by {publisher}' is making a request to an external service. Do you want to allow this request?"
    )
}

/// The host (lower case) and port as written of an absolute http or https uri without user information.
fn host_and_port(url: &str) -> Option<(String, Option<&str>)> {
    let (scheme, rest) = url.split_once("://")?;
    if !scheme.eq_ignore_ascii_case("http") && !scheme.eq_ignore_ascii_case("https") {
        return None;
    }
    let authority = rest.split(['/', '?', '#']).next().unwrap_or("");
    if authority.contains('@') {
        return None;
    }
    let (host, port) = if authority.starts_with('[') {
        let (host, after) = authority.split_at(authority.find(']')? + 1);
        (host, after.strip_prefix(':'))
    } else {
        match authority.split_once(':') {
            Some((host, port)) => (host, Some(port)),
            None => (authority, None),
        }
    };
    Some((host.to_ascii_lowercase(), port))
}

fn never_resolves(host: &str) -> bool {
    host.len() > ".invalid".len() && host.ends_with(".invalid")
}

/// How a real request to `url` fails before any connection is made, as (error text, error code), or None when its outcome
/// needs the network (the runtime never opens a connection, ADR-027). Two cases are pinned:
/// - an internal address is refused: 127.x, localhost, [::1], 10.x, 192.168.x, 172.16.x and 169.254.169.254
///   (corpus:"LT CZ Http Outbound"/InternalAddresses, BC 27, 28, 29; `http://localhost:1` also in
///   corpus:"LT PY Http Default Policy"/NoHandler_ConnectionRefused and corpus:"LT AY Http Handler"/Handler_FallThrough_ConnectionRefused);
/// - a host under the `.invalid` top-level domain, which never resolves (RFC 6761), fails with HttpRequest:Socket
///   (corpus:"LT DA Send Failure"/Get_UnresolvableHost_ReturnsFalse `lt-da.invalid`, corpus:"LT PY Http Default Policy"/Handler_AnswersFalse_Mocked `example.invalid`).
///
/// 0.0.0.0 raises HttpRequest:Argument with a text no test pins: None.
pub fn failure_without_connection(url: &str) -> Option<(&'static str, &'static str)> {
    let (host, _) = host_and_port(url)?;
    let octets: Option<Vec<u8>> = host.split('.').map(|p| p.parse::<u8>().ok()).collect();
    let internal = match octets.as_deref() {
        Some([127, _, _, _] | [10, _, _, _] | [192, 168, _, _] | [172, 16, _, _] | [169, 254, 169, 254]) => true,
        Some(_) => false,
        None => host == "localhost" || host == "[::1]",
    };
    if internal {
        return Some((SECURITY, "HttpRequest:Security"));
    }
    never_resolves(&host).then_some((SOCKET, "HttpRequest:Socket"))
}

fn is_loopback(host: &str) -> bool {
    let octets: Option<Vec<u8>> = host.split('.').map(|p| p.parse::<u8>().ok()).collect();
    host == "localhost" || host == "[::1]" || matches!(octets.as_deref(), Some([127, _, _, _]))
}

/// The failure of a request to `url` that goes out with no prompt and reaches nothing; None when its outcome needs the network.
pub fn failed_connection(url: &str) -> Option<FailedRequest> {
    let (message, code) = failure_without_connection(url)?;
    Some(FailedRequest {
        blocked: false,
        message: message.into(),
        code: code.into(),
        measured_text: false,
    })
}

/// The failure of a request to `url` that the prompt, or a stored setting, allowed; None where it is not measured, and the
/// caller keeps main's answer without asking. `127.x`, `localhost` and `[::1]` have one measured cell: `https://127.0.0.1:1`
/// where `connection_error` says the target's version was measured (the reporter's Windows run, al-runner issue 10323,
/// answered "Allow Once"; "Allow Always" and a stored row allow the same request). The BC on Linux cells give the security
/// error there, so the two tiers disagree on every other loopback shape. Every other target fails as with no prompt
/// (corpus PR 1958).
pub fn allowed_failure(url: &str, connection_error: impl FnOnce() -> bool) -> Option<FailedRequest> {
    let (host, port) = host_and_port(url)?;
    let (message, code) = if is_loopback(&host) {
        let https = url.get(..6).is_some_and(|s| s.eq_ignore_ascii_case("https:"));
        (https && host == "127.0.0.1" && port == Some("1") && connection_error())
            .then_some((CONNECTION, "HttpRequest:HttpRequest"))?
    } else {
        failure_without_connection(url)?
    };
    Some(FailedRequest {
        blocked: false,
        message: message.into(),
        code: code.into(),
        measured_text: true,
    })
}

/// A request the prompt blocked (corpus PR 1958, `Send_*_BlockOnce` and `Send_*_BlockOnce_Statement`).
pub fn blocked() -> FailedRequest {
    FailedRequest {
        blocked: true,
        message: BLOCKED.into(),
        code: "HttpRequest".into(),
        measured_text: true,
    }
}

/// Writes the response a failed or blocked request leaves into `cell`, and raises or keeps its error.
///
/// A request that failed before any connection leaves a response with status 0 and the reason `NavHttpClient Request
/// Failed`, not successful, not blocked, an empty body and no headers, also over a response a handler filled before
/// (corpus:"LT DA Send Failure"/Get_UnresolvableHost_ReturnsFalse, corpus:"LT DA Send Failure"/Send_UnresolvableHost_ReturnsFalse; al-language-onprem/http/
/// corpus:"LT AY Http Handler"/PY_FailedCall_IntoFilledResponse). With its result used the call answers false and the
/// error is the last error; as a statement it raises the error (corpus:"LT DA Send Failure"/Get_UnusedReturnValue_RaisesError, corpus:"LT DA Send Failure"/Send_UnusedReturnValue_RaisesError).
///
/// A blocked request leaves status 400 and `IsBlockedByEnvironment`; with its result used there is no last error
/// (corpus PR 1958).
pub(super) fn answer_failed(c: &mut dyn Ctx, cell: &RefCell<LibraryValue>, failed: FailedRequest) -> Out {
    let mut response = fresh_response();
    response.blocked = failed.blocked;
    (response.status, response.reason) = if failed.blocked {
        (400, failed.message.clone())
    } else {
        (0, "NavHttpClient Request Failed".into())
    };
    *cell.borrow_mut() = LibraryValue::HttpResponse(response);
    let answered = c.ret_used().then_some(Value::Boolean(false));
    if failed.blocked
        && let Some(answer) = answered
    {
        return Ok(answer);
    }
    // After an answered prompt `GetLastErrorText(true)` gives the same text (corpus PR 1958); only that reader marks the
    // assumption.
    let error = AlError {
        message: failed.message,
        code: failed.code,
        origin: if failed.measured_text {
            ErrorOrigin::SameText
        } else {
            ErrorOrigin::Unknown
        },
        text_read_hit: failed.measured_text.then_some(Assumption::HttpOutboundPrompt),
        ..Default::default()
    };
    match answered {
        Some(answer) => {
            c.set_last_error(error);
            Ok(answer)
        }
        None => Err(Signal::Error(Box::new(error))),
    }
}
