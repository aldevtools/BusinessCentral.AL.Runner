//! Step B of `GetUrl`: the base of the address, one per client family, from one of two sources.
//!
//! - The server address of the host (`Identity::server_base_url`), when the tier sets no public base address: the pins of
//!   the http forms (`geturl.rs`; ports 7085, 7047 and 7048: session-system/session/GetUrlShape.al:374-379, :465-468).
//! - The four settings PublicWebBaseUrl, PublicWinBaseUrl, PublicSOAPBaseUrl and PublicODataBaseUrl (`Host::public_base_urls`,
//!   read by `address.rs`), assumption `geturl-public-base-urls`: Default and Windows use the Win setting, Web and Current the
//!   Web setting, Tablet, Phone and Desktop `ms-dynamicsnav://` and the Web host, SOAP its own and OData, ODataV4 and Api the
//!   OData setting (corpus PR 2176; cells `Base_Default_To_Web`, `Base_SOAP_To_Api`, `Base_Current_To_Desktop` of
//!   tests/al-language-https-geturl-shapes-a, -b and -c, local corpus commit 7c0bdce02, no pull request open yet).
//!
//! The functions of `geturl.rs` write the rest of the address after a [`Base`]; no second composition exists.

use super::address::{Address, Setting};
use crate::Session;
use al_builtins::assumptions::{Assumption, assume};
use al_builtins::native::{Signal, unsupported};
use al_builtins::value::Value;

/// The client families that have a base of their own.
#[derive(Clone, Copy, PartialEq, Eq)]
pub(super) enum Client {
    /// Default and Windows.
    Win,
    /// Web and Current.
    Web,
    /// Tablet, Phone and Desktop.
    Mobile,
    Soap,
    /// OData, ODataV4 and Api.
    OData,
}

/// Where a base comes from.
#[derive(Clone, Copy, PartialEq, Eq)]
pub(super) enum Source {
    ServerAddress,
    PublicSettings,
}

/// The base of one address.
pub(super) struct Base {
    pub(super) source: Source,
    /// Origin and instance without a trailing `/`: what the Win and service forms write `/<rest>` after.
    prefix: String,
    /// Web and Mobile: the address with no query.
    alone: String,
    /// Web and Mobile: the text before the `?` of a query.
    before_query: String,
    /// The setting's host has no address (an empty label): every form is the empty text.
    no_address: bool,
}

impl Base {
    pub(super) fn public(&self) -> bool {
        self.source == Source::PublicSettings
    }

    /// `<prefix><rest>`; `rest` starts with `/`.
    pub(super) fn with(&self, rest: &str) -> Value {
        self.text(format!("{}{rest}", self.prefix))
    }

    /// The Web or Mobile address with the query parts `query` (none: the address alone).
    pub(super) fn with_query(&self, query: &[String]) -> Value {
        if query.is_empty() {
            return self.text(self.alone.clone());
        }
        self.text(format!("{}?{}", self.before_query, query.join("&")))
    }

    /// The empty text: a form with no address.
    pub(super) fn none(&self) -> Value {
        Value::Text("".into())
    }

    fn text(&self, url: String) -> Value {
        Value::Text(if self.no_address { String::new() } else { url }.into())
    }
}

/// `http://host[:port]/path` with the port set to `port`.
fn with_port(base: &str, port: u16) -> String {
    let rest = &base["http://".len()..];
    let (authority, path) = rest.split_at(rest.find('/').unwrap_or(rest.len()));
    let host = match authority.rsplit_once(':') {
        Some((h, p)) if !p.is_empty() && p.bytes().all(|b| b.is_ascii_digit()) => h,
        _ => authority,
    };
    format!("http://{host}:{port}{path}")
}

impl Session {
    /// The base of `family`. `client` names the client type in a refusal.
    pub(super) fn url_base(&self, family: Client, client: &str) -> Result<Base, Signal> {
        match self.host.public_base_urls.clone() {
            Some(urls) => {
                let (setting, schemes): (&str, &[&str]) = match family {
                    Client::Win => (&urls.win, &["https"]),
                    Client::Web | Client::Mobile => (&urls.web, &["http", "https"]),
                    Client::Soap => (&urls.soap, &["http", "https"]),
                    Client::OData => (&urls.odata, &["https"]),
                };
                let base = match Address::parse(setting, schemes) {
                    Setting::Address(a) => public_base(family, &a, false),
                    Setting::NoAddress(a) => public_base(family, &a, true),
                    Setting::NotMeasured => {
                        return unsupported(format!(
                            "GetUrl(ClientType::{client}) on a service tier with public base addresses: a public base address of a shape no probe measured (not pinned)"
                        ));
                    }
                };
                assume(Assumption::GetUrlPublicBaseUrls);
                Ok(base)
            }
            None => self.server_address_base(family, client),
        }
    }

    /// The base from the server address: the pins of main.
    fn server_address_base(&self, family: Client, client: &str) -> Result<Base, Signal> {
        let base = self.host.identity.server_base_url();
        let trimmed = base.trim_end_matches('/');
        let (prefix, alone, before_query) = match family {
            // Web is the user's own input, as written, with any scheme (owner, 2026-11-04, al-runner issue 6924).
            Client::Web => (String::new(), base.to_string(), format!("{trimmed}/")),
            _ if !base.starts_with("http://") => {
                return unsupported(format!(
                    "GetUrl(ClientType::{client}) with the server address {base}: only an http address is pinned"
                ));
            }
            // The Web host name with port 7085, for Default and Windows, alone and with a page
            // (session-system/session/GetUrlShape.al:465-468, GU6924_DefaultAndWindows_PortNumber; :379 `default`).
            Client::Win => {
                let rest = &with_port(trimmed, 7085)["http://".len()..];
                (format!("dynamicsnav://{rest}"), String::new(), String::new())
            }
            Client::Mobile => {
                assume(Assumption::GetUrlClientHostPort);
                let m = format!("ms-dynamicsnav://{}", &trimmed["http://".len()..]);
                (String::new(), m.clone(), m)
            }
            // The service address has the scheme, host name and instance of the web address, with port 7047 for SOAP and
            // 7048 for OData, ODataV4 and Api (session-system/session/GetUrlShape.al:374-379,
            // GU6924_ServiceForms_ShareWebHost; with a company :404-405).
            Client::Soap => (with_port(trimmed, 7047), String::new(), String::new()),
            Client::OData => (with_port(trimmed, 7048), String::new(), String::new()),
        };
        Ok(Base {
            source: Source::ServerAddress,
            prefix,
            alone,
            before_query,
            no_address: false,
        })
    }
}

/// The base of `family` from its setting `a`. With `<inst>` the first path segment of the setting: Win, SOAP and OData
/// `<origin>/<inst>`, `BC` when the path is `/`; Web `<origin>/` alone and `<origin>/?` with a query, or `<origin>/<inst>` and
/// `<origin>/<inst>/?`; Mobile the same with the origin `ms-dynamicsnav://<host>:<port>` and, with an instance, no `/` before
/// the `?` (corpus PR 2176 sets A to F).
fn public_base(family: Client, a: &Address, no_address: bool) -> Base {
    let prefix = format!("{}/{}", a.origin(), a.instance_or_default());
    let web = |origin: String, slash: &str| match a.instance() {
        Some(i) => (format!("{origin}/{i}"), format!("{origin}/{i}{slash}")),
        None => (format!("{origin}/"), format!("{origin}/")),
    };
    let (alone, before_query) = match family {
        Client::Web => web(a.origin(), "/"),
        Client::Mobile => web(a.mobile_origin(), ""),
        _ => (String::new(), String::new()),
    };
    Base {
        source: Source::PublicSettings,
        prefix,
        alone,
        before_query,
        no_address,
    }
}
