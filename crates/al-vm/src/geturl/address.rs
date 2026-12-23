//! One of the settings PublicWebBaseUrl, PublicWinBaseUrl, PublicSOAPBaseUrl and PublicODataBaseUrl, read into the parts `GetUrl`
//! builds its text from (assumption `geturl-public-base-urls`; corpus probe PR 2176, `tests/al-language-https-geturl-hosts-a`
//! to `-f`, BC 27.5, 28.5 and 29.0, equal on all three). A setting that does not match what [`Address::parse`] reads is `Setting::NotMeasured`
//! and the call is refused: only the shapes below were measured.
//!
//! - Scheme `http` or `https`, in any case; lower-cased in the answer. Allowed per setting: the one the sets used (Web and SOAP http
//!   and https, Win and OData https).
//! - Host letters, digits, `-`, `_` and `.`, up to 4000 characters: the host rule of .NET 8's `Uri` ([`host_shape`]), measured as a
//!   generated table of .NET's own answers (`address_hosts/`) and confirmed on the settings of a BC 28.5 service tier (runner
//!   PR 10703; corpus PR 2402 tests/al-language-https-geturl-bounds and -shapes; corpus PR 2499).
//!   No user, no IPv6 host, no other character.
//! - Port `:` and 1 to 5 digits, no leading zero, at most 65535: kept. No port: 443 for https, 80 for http. The cells measured the
//!   ports 1, 9, 43 and 79 (corpus PR 2402, tests/al-language-https-geturl-shapes-a, BC 27.5, 28.5 and 29.0) and 80 to 65535 (corpus PR 2176).
//! - Path: `/` alone (no instance), or `/` and a first segment of letters and digits (the instance) and then letters, digits and `/`.
//!   Only the instance is kept, in its case. A segment that is `bc` in a mixed case (`Bc`, `bC`) is not measured. A segment after an
//!   empty segment (`/BC//x`) is not measured; a trailing `/` (`/BC/`, `/x/y/`, `/bc//`) is (corpus PR 2176 sets A to F).
//! - No query, no fragment, no path-less setting (`https://host`), no empty first segment (`//x`).

/// What the host of a setting is.
#[derive(PartialEq, Eq, Debug)]
enum Host {
    /// The address gets this text: what .NET's `Uri.Host` is for the host.
    Address(String),
    /// .NET's `Uri` rejects the host: every form of the client types of the setting is the empty text.
    NoAddress,
    /// An empty host or one above 4000 characters: not measured.
    NotMeasured,
}

/// The dotted quad of an IPv4 form of one to four parts: decimal, octal (a leading 0) or hex (`0x`, `0X`), the parts before
/// the last up to 255, the last filling the rest of the 32 bits. `None`: not an IPv4 address.
fn ipv4(host: &str) -> Option<String> {
    let parts: Vec<&str> = host.split('.').collect();
    let number = |part: &str| {
        let (digits, radix) = match part.as_bytes() {
            [b'0', b'x' | b'X', ..] => (&part[2..], 16),
            [b'0', _, ..] => (&part[1..], 8),
            _ => (part, 10),
        };
        let plain = !digits.is_empty() && digits.chars().all(|c| c.is_digit(radix));
        plain.then(|| u32::from_str_radix(digits, radix).ok()).flatten()
    };
    let (last, first) = parts.split_last()?;
    if first.len() > 3 {
        return None;
    }
    let mut value = 0;
    for (i, part) in first.iter().enumerate() {
        value |= number(part).filter(|n| *n <= 0xFF)? << (24 - 8 * i);
    }
    let last = number(last).filter(|n| *n <= u32::MAX >> (8 * first.len()))?;
    let [a, b, c, d] = (value | last).to_be_bytes();
    Some(format!("{a}.{b}.{c}.{d}"))
}

/// A DNS name: labels of 1 to 63 characters that start with a letter or digit, one trailing dot allowed, no length limit.
fn dns_name(host: &str) -> bool {
    host.strip_suffix('.')
        .unwrap_or(host)
        .split('.')
        .all(|l| (1..=63).contains(&l.len()) && l.starts_with(|c: char| c.is_ascii_alphanumeric()))
}

/// A UNC server name, up to 256 characters: the first label is not only digits, the second is any non-empty label, each later
/// one starts with a letter or digit, one trailing dot allowed.
fn unc_name(host: &str) -> bool {
    let (first, rest) = host.split_once('.').unwrap_or((host, ""));
    let mut later = rest.strip_suffix('.').unwrap_or(rest).split('.');
    host.len() <= 256
        && first.bytes().any(|b| !b.is_ascii_digit())
        && (rest.is_empty()
            || (later.next().is_some_and(|l| !l.is_empty())
                && later.all(|l| l.starts_with(|c: char| c.is_ascii_alphanumeric()))))
}

/// The host rule of .NET 8's `Uri` for letters, digits, `-`, `_` and `.`: an IPv4 form (only when it starts with a digit), else
/// a DNS name, else a UNC name, lower-cased (`localhost` and `loopback`, written in lower case, are `localhost`), else no
/// address. Every host of `address_hosts/hosts.tsv` (written by .NET itself, see `address_hosts/UriHosts.cs`) gives the same.
fn host_shape(host: &str) -> Host {
    if host.is_empty() || host.len() > 4000 {
        return Host::NotMeasured;
    }
    if host.starts_with(|c: char| c.is_ascii_digit())
        && let Some(quad) = ipv4(host)
    {
        return Host::Address(quad);
    }
    if !dns_name(host) && !unc_name(host) {
        return Host::NoAddress;
    }
    Host::Address(match host {
        "loopback" => "localhost".into(),
        _ => host.to_ascii_lowercase(),
    })
}

/// One setting, read.
pub(super) enum Setting {
    Address(Address),
    /// .NET's `Uri` rejects the host: every form of the client types of this setting is the empty text.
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
        let name = |c: char| c.is_ascii_alphanumeric() || matches!(c, '-' | '_' | '.');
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

#[cfg(test)]
mod tests {
    use super::{Host, host_shape};

    /// `{c*n}` in the table is the character c, n times.
    fn expand(text: &str) -> String {
        let mut out = String::new();
        let mut rest = text;
        while let Some(at) = rest.find('{') {
            let end = at + rest[at..].find('}').expect("a closed run");
            let (c, n) = rest[at + 1..end].split_once('*').expect("c*n");
            out.push_str(&rest[..at]);
            out.push_str(&c.repeat(n.parse().expect("a count")));
            rest = &rest[end + 1..];
        }
        out + rest
    }

    #[test]
    fn host_shape_is_dotnet_uri_host() {
        let mut rows = 0;
        let mut differences = Vec::new();
        for line in include_str!("address_hosts/hosts.tsv").lines() {
            let (host, dotnet) = line.split_once('\t').expect("host and answer");
            let (name, dotnet) = (expand(host), expand(dotnet));
            let expected = if name.len() > 4000 {
                Host::NotMeasured
            } else if dotnet == "!" {
                Host::NoAddress
            } else {
                Host::Address(dotnet)
            };
            rows += 1;
            if host_shape(&name) != expected {
                differences.push(host.to_string());
            }
        }
        assert!(rows > 5000, "{rows} rows");
        assert_eq!(differences, Vec::<String>::new());
    }
}
