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

/// The request's cookies in order: (index of the header value, name, value). A value that is no single `name=value`
/// pair (several pairs, or one without `=`) is not pinned.
///
/// In a Cookie header that holds a SecretText every pair is a cookie, whether SetCookie wrote it or not; a name is listed
/// once, where it first stands, with its last value (http-secret-header-names). Another value of it is no cookie.
fn cookies(b: &HeaderBag) -> Result<Vec<(usize, String, String)>, Signal> {
    let Some(Header { values, secret, .. }) = find(&b.items, COOKIE) else {
        return Ok(Vec::new());
    };
    if *secret {
        assume(crate::assumptions::Assumption::HttpSecretHeaderNames);
    } else if !b.set_cookies {
        return unsupported("the cookies of a request whose Cookie header was added without SetCookie (not pinned)");
    }
    let mut out: Vec<(usize, String, String)> = Vec::new();
    for (i, v) in values.iter().enumerate() {
        let Some((n, val)) = pair(v) else {
            if *secret {
                continue;
            }
            return unsupported(format!(
                "a Cookie header value `{v}` that is no single name=value pair (not pinned)"
            ));
        };
        match out.iter_mut().find(|(_, seen, _)| *secret && seen == n) {
            Some(cookie) => cookie.2 = val.to_string(),
            None => out.push((i, n.to_string(), val.to_string())),
        }
    }
    Ok(out)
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
    let value_pair = format!("{name}={value}");
    match cookies(b)?.into_iter().find(|(_, n, _)| n.eq_ignore_ascii_case(name)) {
        Some((i, _, _)) => {
            let at = cookie_entry(b);
            let h = &mut b.items[at];
            h.values[i] = value_pair;
            // Of a SecretText header every other value of the name goes (http-secret-header-names).
            if h.secret {
                let mut at = 0;
                h.values.retain(|v| {
                    at += 1;
                    at <= i + 1 || !pair(v).is_some_and(|(n, _)| n.eq_ignore_ascii_case(name))
                });
            }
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
    set(&mut headers.borrow_mut(), &name, &value)?;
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
        .find(|(_, n, _)| *n == name && !name.is_empty());
    match found {
        Some((_, n, v)) => {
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
        .map(|(_, n, _)| Value::Text(n.into()))
        .collect();
    Ok(Value::List(Rc::new(RefCell::new(names.into()))))
}

/// `RemoveCookie(Name)`: Yes when a cookie of exactly that name was there; No for one already removed, a missing or empty
/// name and a name in another case (corpus:"LT P97 Req Cookie"/RemoveCookie_Results).
pub(super) fn request_remove_cookie(c: &mut dyn Ctx, r: Option<&mut Value>, a: &mut [Value]) -> Out {
    let name = text(a, 0)?;
    let headers = request_headers(r)?;
    let mut b = headers.borrow_mut();
    let found = cookies(&b)?
        .into_iter()
        .find(|(_, n, _)| *n == name && !name.is_empty());
    let removed = match found {
        Some((i, _, _)) => {
            let at = cookie_entry(&b);
            if b.items[at].secret {
                // Every value of the name goes, also the last cookie: the header is then listed no longer and still holds a
                // SecretText, and what its values read as is refused like after SetCookie (http-secret-header-names).
                b.items[at].values.retain(|v| !pair(v).is_some_and(|(n, _)| n == name));
                b.set_cookies = true;
            } else {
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
