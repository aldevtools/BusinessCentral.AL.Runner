//! The cookies of an `HttpRequestMessage`: `SetCookie(Name, Value)`, `SetCookie(Cookie)`, `GetCookie`, `GetCookieNames` and
//! `RemoveCookie` (corpus:"LT P97 Req Cookie", corpus:"LT P97 Req CookieObj"; BC 29, with and without a uri).
//!
//! They live in the request's `Cookie` header, one `name=value` value per cookie: the header is there after a SetCookie
//! (corpus:"LT P97 Req Cookie"/Cookie_And_HeaderInteraction `header_cookie` Yes, `keys` 1), and a `Cookie` value added through the headers is one more cookie
//! (`names_after_manual` = `a;manual`). What the header's values read as, and every other change of the header, is not pinned:
//! once SetCookie wrote it, those are refused ([`cookie_header_guard`]), as is a request sent with cookies.

use super::*;

const COOKIE: &str = "Cookie";

/// Refuses a read or change of the `Cookie` header (or of every header: `name` None) of a request whose cookies SetCookie
/// wrote: what it holds then is not pinned.
pub(super) fn cookie_header_guard(b: &HeaderBag, name: Option<&str>) -> Result<(), Signal> {
    if b.set_cookies && name.is_none_or(|n| n.eq_ignore_ascii_case(COOKIE)) {
        return unsupported(
            "the Cookie header of a request whose cookies SetCookie wrote (what it holds is not pinned)",
        );
    }
    Ok(())
}

/// A header value that is a single `name=value` pair.
fn pair(v: &str) -> Option<(&str, &str)> {
    let (n, value) = v.split_once('=')?;
    (!v.contains(';') && !n.trim().is_empty()).then(|| (n.trim(), value))
}

/// The cookies of a Cookie header that holds a SecretText, whether SetCookie wrote it or not: every piece between `;` and
/// `,` of every value, trimmed; a piece without `=` is a name with an empty value. A name in any case is listed once, where
/// it first stands, with the name and value of its last piece (http-secret-header-names).
fn secret_cookies(values: &[String]) -> Vec<(String, String)> {
    let mut out: Vec<(String, String)> = Vec::new();
    for piece in values.iter().flat_map(|v| v.split([';', ','])) {
        let (n, v) = piece.split_once('=').unwrap_or((piece, ""));
        if !n.trim().is_empty() {
            put(&mut out, n.trim(), v.trim());
        }
    }
    out
}

/// A cookie of that name in another case is replaced where it stands, name and value; a new one goes last.
fn put(cookies: &mut Vec<(String, String)>, name: &str, value: &str) {
    let cookie = (name.to_string(), value.to_string());
    match cookies.iter_mut().find(|(n, _)| n.eq_ignore_ascii_case(name)) {
        Some(c) => *c = cookie,
        None => cookies.push(cookie),
    }
}

/// SetCookie and a RemoveCookie that found its cookie write a SecretText Cookie header as one value `a=1; b=2`, listed
/// after the other headers. With no cookie left it has no value: `Keys` lists it no longer and it stays a SecretText name
/// (http-secret-header-names).
fn rewrite(b: &mut HeaderBag, cookies: &[(String, String)]) {
    let mut header = b.items.remove(cookie_entry(b));
    let pairs: Vec<String> = cookies.iter().map(|(n, v)| format!("{n}={v}")).collect();
    header.values = if pairs.is_empty() {
        Vec::new()
    } else {
        vec![pairs.join("; ")]
    };
    b.items.push(header);
}

/// The request's cookies in order: (name, value). Of a header without a SecretText, a value that is no single `name=value`
/// pair (several pairs, or one without `=`) is not pinned.
fn cookies(b: &HeaderBag) -> Result<Vec<(String, String)>, Signal> {
    let Some(Header { values, secret, .. }) = find(&b.items, COOKIE) else {
        return Ok(Vec::new());
    };
    if *secret {
        assume(crate::assumptions::Assumption::HttpSecretHeaderNames);
        return Ok(secret_cookies(values));
    }
    if !b.set_cookies {
        return unsupported("the cookies of a request whose Cookie header was added without SetCookie (not pinned)");
    }
    values
        .iter()
        .map(|v| match pair(v) {
            Some((n, val)) => Ok((n.to_string(), val.to_string())),
            None => unsupported(format!(
                "a Cookie header value `{v}` that is no single name=value pair (not pinned)"
            )),
        })
        .collect()
}

/// The index of the `Cookie` header, of a request that has one.
fn cookie_entry(b: &HeaderBag) -> usize {
    b.items
        .iter()
        .position(|h| h.name.eq_ignore_ascii_case(COOKIE))
        .expect("the header holds it")
}

fn request_headers(r: Option<&mut Value>) -> Result<HttpHeaderList, Signal> {
    with_request(r, |s| s.headers.clone())
}

/// A name SetCookie takes: not empty, no `;`, `,` or `=`, no `$` first (corpus:"LT P97 Req Cookie"/SetCookie_InvalidNamesAndValues: No,
/// `a b` and `café` Yes). Blanks around it, a blank on one side or a control character are not pinned.
fn name_ok(n: &str) -> Result<bool, Signal> {
    if n.is_empty() || n.contains([';', ',', '=']) || n.starts_with('$') {
        return Ok(false);
    }
    if n.starts_with(char::is_whitespace) || n.ends_with(char::is_whitespace) || n.contains(char::is_control) {
        return unsupported(format!(
            "SetCookie with the name `{n}` (a blank on one side or a control character: not pinned)"
        ));
    }
    Ok(true)
}

/// A value SetCookie takes: no `;` (No); `=`, blanks, quotes and other letters are kept (Yes). A `,` or a control character
/// is not pinned.
fn value_ok(v: &str) -> Result<bool, Signal> {
    if v.contains(';') {
        return Ok(false);
    }
    if v.contains(',') || v.contains(char::is_control) {
        return unsupported(format!(
            "SetCookie with the value `{v}` (a comma or a control character: not pinned)"
        ));
    }
    Ok(true)
}

/// Sets cookie `name`: a cookie of that name in another case is replaced where it stands, name and value
/// (corpus:"LT P97 Req Cookie"/SetCookie_NoUri `names_after_case` = `A;b`); a new one goes last.
fn set(b: &mut HeaderBag, name: &str, value: &str) -> Result<(), Signal> {
    let mut list = cookies(b)?;
    // A SecretText header is written anew and takes no mark: it reads and is sent as before (http-secret-header-names).
    if find(&b.items, COOKIE).is_some_and(|h| h.secret) {
        put(&mut list, name, value);
        rewrite(b, &list);
        return Ok(());
    }
    let value_pair = format!("{name}={value}");
    match list.iter().position(|(n, _)| n.eq_ignore_ascii_case(name)) {
        // Every value of a text header is one cookie, so the cookie's place is the value's.
        Some(i) => {
            let at = cookie_entry(b);
            b.items[at].values[i] = value_pair;
        }
        None => push_value(&mut b.items, COOKIE, value_pair, false),
    }
    b.set_cookies = true;
    Ok(())
}

/// The answer of a check that failed: No when the result is used; as a statement it is not pinned.
fn no(c: &dyn Ctx, what: &str) -> Out {
    if c.ret_used() {
        Ok(Value::Boolean(false))
    } else {
        unsupported(format!(
            "{what} as a statement with an argument it refuses (not pinned)"
        ))
    }
}

pub(super) fn request_set_cookie(c: &mut dyn Ctx, r: Option<&mut Value>, a: &mut [Value]) -> Out {
    let (name, value) = match a.first() {
        // SetCookie(Cookie): its name and value; an uninitialised cookie is refused with No, one with only a name is set
        // with an empty value (corpus:"LT P97 Req CookieObj"/SetCookie_Object_Uninitialised). The cookie is copied
        // (GetCookie_Cookie_IsCopy).
        Some(Value::Library(_, cell)) if a.len() == 1 => match &*cell.borrow() {
            LibraryValue::Empty => return no(c, "HttpRequestMessage.SetCookie"),
            LibraryValue::Cookie(k) => {
                if !k.domain.is_empty() || !k.path.is_empty() || k.secure || k.http_only || k.expires != 0 {
                    return unsupported(
                        "HttpRequestMessage.SetCookie of a cookie with a domain, path, Secure, HttpOnly or Expires (not pinned)",
                    );
                }
                (k.name.clone(), k.value.clone())
            }
            other => return unsupported(format!("HttpRequestMessage.SetCookie of {}", other.describe())),
        },
        _ => (text(a, 0)?, text(a, 1)?),
    };
    if name.is_empty() {
        return no(c, "HttpRequestMessage.SetCookie");
    }
    if !name_ok(&name)? || !value_ok(&value)? {
        return no(c, "HttpRequestMessage.SetCookie");
    }
    let headers = request_headers(r)?;
    let mut b = headers.borrow_mut();
    set(&mut b, &name, &value)?;
    note_step(
        &mut b,
        if a.len() == 1 {
            Step::SetCookieObject
        } else {
            Step::SetCookie
        },
    );
    Ok(if c.ret_used() {
        Value::Boolean(true)
    } else {
        Value::Null
    })
}

/// `GetCookie(Name, var Cookie)`: the cookie of exactly that name (`abc` does not find `Abc`), as a new Cookie with an empty
/// domain, path `/` and neither Secure nor HttpOnly (corpus:"LT P97 Req CookieObj" `Yes|obj|v1||/|No|No`); no cookie for a missing or
/// empty name (corpus:"LT P97 Req Cookie"/GetCookie_Missing_And_Case).
pub(super) fn request_get_cookie(c: &mut dyn Ctx, r: Option<&mut Value>, a: &mut [Value]) -> Out {
    let name = text(a, 0)?;
    let headers = request_headers(r)?;
    let found = cookies(&headers.borrow())?
        .into_iter()
        .find(|(n, _)| *n == name && !name.is_empty());
    match found {
        Some((n, v)) => {
            if a.len() > 1 {
                a[1] = lib(
                    "Cookie",
                    LibraryValue::Cookie(CookieState {
                        name: n,
                        value: v,
                        path: "/".into(),
                        ..CookieState::default()
                    }),
                );
            }
            Ok(Value::Boolean(true))
        }
        None if c.ret_used() => Ok(Value::Boolean(false)),
        None => unsupported("HttpRequestMessage.GetCookie of a missing cookie as a statement (not pinned)"),
    }
}

pub(super) fn request_cookie_names(_: &mut dyn Ctx, r: Option<&mut Value>, _: &mut [Value]) -> Out {
    let headers = request_headers(r)?;
    let names: Vec<Value> = cookies(&headers.borrow())?
        .into_iter()
        .map(|(n, _)| Value::Text(n.into()))
        .collect();
    Ok(Value::List(Rc::new(RefCell::new(names.into()))))
}

/// `RemoveCookie(Name)`: Yes when a cookie of exactly that name was there; No for one already removed, a missing or empty
/// name and a name in another case (corpus:"LT P97 Req Cookie"/RemoveCookie_Results).
pub(super) fn request_remove_cookie(c: &mut dyn Ctx, r: Option<&mut Value>, a: &mut [Value]) -> Out {
    let name = text(a, 0)?;
    let headers = request_headers(r)?;
    let mut b = headers.borrow_mut();
    let mut list = cookies(&b)?;
    let removed = match list.iter().position(|(n, _)| *n == name && !name.is_empty()) {
        Some(i) => {
            list.remove(i);
            note_step(&mut b, Step::RemoveCookie);
            if find(&b.items, COOKIE).is_some_and(|h| h.secret) {
                rewrite(&mut b, &list);
            } else {
                let at = cookie_entry(&b);
                b.items[at].values.remove(i);
                if b.items[at].values.is_empty() {
                    return unsupported(
                        "RemoveCookie of the last cookie of a request (what its Cookie header is then is not pinned)",
                    );
                }
            }
            true
        }
        None => false,
    };
    if c.ret_used() {
        Ok(Value::Boolean(removed))
    } else if removed {
        Ok(Value::Null)
    } else {
        unsupported("HttpRequestMessage.RemoveCookie of a missing cookie as a statement (not pinned)")
    }
}
