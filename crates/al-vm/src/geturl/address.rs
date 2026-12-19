//! One of the settings PublicWebBaseUrl, PublicWinBaseUrl, PublicSOAPBaseUrl and PublicODataBaseUrl, read into the parts `GetUrl`
//! builds its text from (assumption `geturl-public-base-urls`; corpus probe PR 2176, `tests/al-language-https-geturl-hosts-a`
//! to `-f`, BC 27.5, 28.5 and 29.0, equal on all three). A setting that does not match what [`Address::parse`] reads is `Setting::NotMeasured`
//! and the call is refused: only the shapes below were measured.
//!
//! - Scheme `http` or `https`, in any case; lower-cased in the answer. Allowed per setting: the one the sets used (Web and SOAP http
//!   and https, Win and OData https).
//! - Host letters, digits, `-` and `.`: lower-cased. A host name of non-empty labels that neither start nor end with `-` and are
//!   not `0x` forms; a label up to 256 characters is written as it is, from 257 the setting has no address; the host has no limit up
//!   to the measured 4000 characters; empty labels decide first (no address). IPv4: four decimal labels (also above 255) and five as
//!   written, `0x<hex>.d.d.d` and the shorthands of one to three labels as the dotted quad (`1.2` as `1.0.0.2`); no leading zero.
//!   A label of digits only anywhere else is not measured. No user, no IPv6 host. Cells: corpus branch `p1219-geturl-public`, rules R1 to R3.
//! - Port `:` and 1 to 5 digits, no leading zero, at most 65535: kept. No port: 443 for https, 80 for http. The cells measured the
//!   ports 1, 9, 43 and 79 (probe branch `probe-10703-geturl-https-shapes`, set A, BC 27.5, 28.5 and 29.0) and 80 to 65535 (corpus PR 2176).
//! - Path: `/` alone (no instance), or `/` and a first segment of letters and digits (the instance) and then letters, digits and `/`.
//!   Only the instance is kept, in its case. A segment that is `bc` in a mixed case (`Bc`, `bC`) is not measured. A segment after an
//!   empty segment (`/BC//x`) is not measured; a trailing `/` (`/BC/`, `/x/y/`, `/bc//`) is (corpus PR 2176 sets A to F).
//! - No query, no fragment, no path-less setting (`https://host`), no empty first segment (`//x`).

/// What the host of a setting is.
#[derive(PartialEq, Eq)]
enum Host {
    /// A host that is written to the address as this text: a DNS name or four or five decimal labels as written (lower-cased;
    /// a label up to 256 characters, a host up to 4000; no octet bound), an IPv4 shorthand or a `0x` first label as the dotted
    /// quad, or such a name with one trailing dot, which is kept (`https://win.:443/BC/`: cells `Base_Default_To_Web` of
    /// tests/al-language-https-geturl-shapes-b and -c, local corpus commit 7c0bdce02; the bounds are the cells of corpus branch
    /// p1219-geturl-public, tests/al-language-https-geturl-bounds: rules R1 and R2).
    Address(String),
    /// An empty label (`b..web.test`, `.soap.test`, `soap.test..`) or a label of 257 or more characters: the tier has no
    /// address for the setting (cells `Base_Default_To_Web`, `Company_Default_To_Web` and `Base_SOAP_To_Api` of the same apps;
    /// rule R1 and R3 of the bounds app: the empty label decides before the other labels are read).
    NoAddress,
    /// Octal forms, hex forms but `0x<hex>.d.d.d`, shorthands out of range, a host above 4000 characters and any other
    /// shape: not measured.
    NotMeasured,
}

/// A decimal label of at most `max` digits without a leading zero (a leading zero reads as octal: not measured).
fn decimal(label: &str, max: usize) -> Option<u64> {
    let plain = label.len() <= max
        && label.bytes().all(|b| b.is_ascii_digit())
        && (label.len() == 1 || !label.starts_with('0'));
    plain.then(|| label.parse().ok()).flatten()
}

/// The text the address gets for a host of decimal labels, or of `0x<hex>` and three decimal labels (R2 of the bounds app):
/// four labels and five labels as written (no octet bound: `1.2.3.256`), a first `0x` label of one or two lower-case hex digits as its
/// decimal value (`0x7f.0.0.1`), and the shorthands of one to three labels as the dotted quad, the last label filling the rest
/// of the 32 bits (`1.2.3` as `1.2.0.3`, `1.2` as `1.0.0.2`, `1` as `0.0.0.1`, `127.1`, `16909060` as `1.2.3.4`).
/// `None`: not measured.
fn ipv4_text(labels: &[&str]) -> Option<String> {
    let all = |max: usize| labels.iter().map(|l| decimal(l, max)).collect::<Option<Vec<u64>>>();
    let hex = |l: &str| {
        let digits = l
            .strip_prefix("0x")
            .filter(|d| (1..=2).contains(&d.len()) && !d.bytes().any(|b| b.is_ascii_uppercase()))?;
        u8::from_str_radix(digits, 16).ok()
    };
    if let [first, rest @ ..] = labels
        && rest.len() == 3
        && let Some(value) = hex(first)
    {
        return rest
            .iter()
            .all(|l| decimal(l, 3).is_some())
            .then(|| format!("{value}.{}", rest.join(".")));
    }
    if matches!(labels.len(), 4 | 5) {
        return all(3).map(|_| labels.join("."));
    }
    let number = match all(10)?.as_slice() {
        [a] => *a,
        [a, b] if *a <= 255 && *b <= 0xFF_FFFF => a << 24 | b,
        [a, b, c] if *a <= 255 && *b <= 255 && *c <= 0xFFFF => a << 24 | b << 16 | c,
        _ => return None,
    };
    let [a, b, c, d] = u32::try_from(number).ok()?.to_be_bytes();
    Some(format!("{a}.{b}.{c}.{d}"))
}

fn host_shape(host: &str) -> Host {
    if host.len() > 4000 {
        return Host::NotMeasured;
    }
    let name = host.strip_suffix('.').unwrap_or(host);
    if name.is_empty() {
        return Host::NotMeasured;
    }
    let labels: Vec<&str> = name.split('.').collect();
    if labels.iter().any(|l| l.is_empty()) {
        return Host::NoAddress;
    }
    let hex_label = |l: &str| l.get(..2).is_some_and(|p| p.eq_ignore_ascii_case("0x"));
    if labels
        .iter()
        .any(|l| l.bytes().all(|b| b.is_ascii_digit()) || hex_label(l))
    {
        // An IPv4 form: every label is decimal (or the first one is `0x`). With a trailing dot it is not measured.
        return match ipv4_text(&labels) {
            Some(text) if name == host => Host::Address(text),
            _ => Host::NotMeasured,
        };
    }
    if labels.iter().any(|l| l.starts_with('-') || l.ends_with('-')) {
        return Host::NotMeasured;
    }
    if labels.iter().any(|l| l.len() > 256) {
        return Host::NoAddress;
    }
    Host::Address(host.to_ascii_lowercase())
}

/// One setting, read.
pub(super) enum Setting {
    Address(Address),
    /// The host has an empty label: every form of the client types of this setting is the empty text.
    NoAddress(Address),
    NotMeasured,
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
    pub(super) fn parse(setting: &str, schemes: &[&str]) -> Setting {
        let Some((address, host)) = Self::parts(setting, schemes) else {
            return Setting::NotMeasured;
        };
        match host {
            Host::Address(_) => Setting::Address(address),
            Host::NoAddress => Setting::NoAddress(address),
            Host::NotMeasured => Setting::NotMeasured,
        }
    }

    fn parts(setting: &str, schemes: &[&str]) -> Option<(Address, Host)> {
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
        if !host.chars().all(name) {
            return None;
        }
        let shape = host_shape(host);
        let host = match &shape {
            Host::Address(text) => text.clone(),
            _ => host.to_ascii_lowercase(),
        };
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
        let address = Address {
            scheme,
            host,
            port,
            instance,
        };
        Some((address, shape))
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
