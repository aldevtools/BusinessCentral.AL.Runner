//! One of the settings PublicWebBaseUrl, PublicWinBaseUrl, PublicSOAPBaseUrl and PublicODataBaseUrl, read into the parts `GetUrl`
//! builds its text from (assumption `geturl-public-base-urls`; corpus probe PR 2176, `tests/al-language-https-geturl-hosts-a`
//! to `-f`, BC 27.5, 28.5 and 29.0, equal on all three). A setting that does not match what [`Address::parse`] reads is `None`
//! and the call is refused: only the shapes below were measured.
//!
//! - Scheme `http` or `https`, in any case; lower-cased in the answer. Allowed per setting: the one the sets used (Web and SOAP http
//!   and https, Win and OData https).
//! - Host letters, digits, `-` and `.`: lower-cased. A host name of non-empty labels that neither start nor end with `-`, are not
//!   `0x` forms and are at most 63 characters (the host at most 253), or an IPv4 address of four decimal octets (0 to 255, no
//!   leading zero). A label of digits only anywhere else is not measured. No user, no IPv6 host.
//! - Port `:` and 1 to 5 digits, no leading zero, at most 65535: kept. No port: 443 for https, 80 for http. The cells measured the
//!   ports 1, 9, 43 and 79 (probe branch `probe-10703-geturl-https-shapes`, set A, BC 27.5, 28.5 and 29.0) and 80 to 65535 (corpus PR 2176).
//! - Path: `/` alone (no instance), or `/` and a first segment of letters and digits (the instance) and then letters, digits and `/`.
//!   Only the instance is kept, in its case. A segment that is `bc` in a mixed case (`Bc`, `bC`) is not measured. A segment after an
//!   empty segment (`/BC//x`) is not measured; a trailing `/` (`/BC/`, `/x/y/`, `/bc//`) is (corpus PR 2176 sets A to F).
//! - No query, no fragment, no path-less setting (`https://host`), no empty first segment (`//x`).

/// Whether `host` is a shape the probes measured: a DNS name (labels of letters, digits and `-`, not empty, not starting or
/// ending with `-`, not a `0x` form, a label of at most 63 and the host of at most 253 characters, no label of digits only) or an
/// IPv4 address of four decimal octets (corpus PR 2176: `a-web.test`, `C-Web.Test`, `10.1.2.3`). A host that reads as a short, hex,
/// octal or out-of-range IPv4 form is not measured.
fn host_measured(host: &str) -> bool {
    let labels: Vec<&str> = host.split('.').collect();
    if host.len() > 253 || !host.starts_with(|c: char| c.is_ascii_alphanumeric()) {
        return false;
    }
    let digits = |l: &str| !l.is_empty() && l.bytes().all(|b| b.is_ascii_digit());
    if labels.iter().any(|l| digits(l)) {
        // An IPv4 address: four decimal octets without a leading zero, none above 255; every label is digits.
        return labels.len() == 4
            && labels.iter().all(|l| {
                digits(l) && (l.len() == 1 || !l.starts_with('0')) && l.parse::<u16>().is_ok_and(|n| n <= 255)
            });
    }
    labels.iter().all(|l| {
        !l.is_empty()
            && l.len() <= 63
            && !l.starts_with('-')
            && !l.ends_with('-')
            && !l.get(..2).is_some_and(|p| p.eq_ignore_ascii_case("0x"))
    })
}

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
        if !host_measured(host) || !host.chars().all(name) {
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
                let segments: Vec<&str> = path[1..].split('/').collect();
                // No segment follows an empty one: `/bc//` is measured, `/BC//x` is not.
                if let Some(empty) = segments.iter().position(|s| s.is_empty())
                    && segments[empty..].iter().any(|s| !s.is_empty())
                {
                    return None;
                }
                let segment = segments[0];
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
