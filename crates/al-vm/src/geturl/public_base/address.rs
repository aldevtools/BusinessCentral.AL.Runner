//! One of the settings PublicWebBaseUrl, PublicWinBaseUrl, PublicSOAPBaseUrl and PublicODataBaseUrl, read into the parts `GetUrl`
//! builds its text from (assumption `geturl-public-base-urls`; corpus probe PR 2176, `tests/al-language-https-geturl-hosts-a`
//! to `-f`, BC 27.5, 28.5 and 29.0, equal on all three). A setting that does not match what [`Address::parse`] reads is `None`
//! and the call is refused: only the shapes below were measured.
//!
//! - Scheme `http` or `https`, in any case; lower-cased in the answer. Allowed per setting: the one the sets used (Web and SOAP http
//!   and https, Win and OData https).
//! - Host letters, digits, `-` and `.` (host names and IPv4 addresses): lower-cased. No user, no IPv6 host.
//! - Port `:` and 1 to 5 digits, no leading zero, at most 65535: kept. No port: 443 for https, 80 for http.
//! - Path: `/` alone (no instance), or `/` and a first segment of letters and digits (the instance) and then letters, digits and `/`.
//!   Only the instance is kept, in its case. A segment that is `bc` in a mixed case (`Bc`, `bC`) is not measured.
//! - No query, no fragment, no path-less setting (`https://host`), no empty first segment (`//x`).

/// The measured parts of one setting.
pub(super) struct Address {
    scheme: String,
    host: String,
    port: u16,
    /// The first path segment; `None` for the path `/`.
    instance: Option<String>,
}

impl Address {
    /// The parts of `setting`, when its scheme is one of `schemes` (lower case) and every part is a measured shape.
    pub(super) fn parse(setting: &str, schemes: &[&str]) -> Option<Address> {
        let (scheme, rest) = setting.split_once("://")?;
        let scheme = scheme.to_ascii_lowercase();
        if !schemes.contains(&scheme.as_str()) {
            return None;
        }
        let (authority, path) = rest.split_at(rest.find('/')?);
        let (host, port) = match authority.split_once(':') {
            Some((h, p)) => (h, Some(p)),
            None => (authority, None),
        };
        let name = |c: char| c.is_ascii_alphanumeric() || c == '-' || c == '.';
        // Every dot-separated label is non-empty: the probes' hosts are names and one IPv4 address (`a..b` and `a.` are not measured).
        if host.is_empty()
            || !host.chars().all(name)
            || !host.starts_with(|c: char| c.is_ascii_alphanumeric())
            || host.split('.').any(str::is_empty)
        {
            return None;
        }
        let port = match port {
            None => {
                if scheme == "https" {
                    443
                } else {
                    80
                }
            }
            Some(p) => {
                if p.is_empty() || p.len() > 5 || p.starts_with('0') || !p.bytes().all(|b| b.is_ascii_digit()) {
                    return None;
                }
                p.parse::<u16>().ok()?
            }
        };
        if !path.chars().all(|c| c.is_ascii_alphanumeric() || c == '/') {
            return None;
        }
        let instance = match path {
            "/" => None,
            _ => {
                let segment = path[1..].split('/').next().unwrap_or("");
                if segment.is_empty() || (segment.eq_ignore_ascii_case("bc") && segment != "BC" && segment != "bc") {
                    return None;
                }
                Some(segment.to_string())
            }
        };
        Some(Address {
            scheme,
            host: host.to_ascii_lowercase(),
            port,
            instance,
        })
    }

    /// `<scheme>://<host>:<port>`.
    pub(super) fn origin(&self) -> String {
        format!("{}://{}:{}", self.scheme, self.host, self.port)
    }

    /// `ms-dynamicsnav://<host>:<port>`: the address of Tablet, Phone and Desktop (the scheme is no setting's).
    pub(super) fn mobile_origin(&self) -> String {
        format!("ms-dynamicsnav://{}:{}", self.host, self.port)
    }

    /// The instance of the setting, `None` for the path `/`.
    pub(super) fn instance(&self) -> Option<&str> {
        self.instance.as_deref()
    }

    /// The instance, or `BC` for the path `/`: the Win, SOAP and OData addresses have no address without one.
    pub(super) fn instance_or_default(&self) -> &str {
        self.instance.as_deref().unwrap_or("BC")
    }
}
