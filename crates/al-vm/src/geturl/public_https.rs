//! `GetUrl` on a service tier whose four public base addresses are https. Only the cells of corpus PR 2113 (the job "BC HttpsUrls":
//! `tests/al-language-https-geturl/HttpsGetUrl.al`, codeunit "LT HGU Https GetUrl Tests", BC 27.5, 28.5 and 29.0, equal on all three)
//! are served, through the assumption `geturl-https-public-base`; every other setting value, client type, company, object, record and
//! argument list is refused. A host that carries the settings (`Host::public_base_urls`) never reaches the http forms of `geturl.rs`:
//! their `--server-url` address is another input.
//!
//! The settings are matched by equality with the four measured values ([`measured`]); the addresses a cell shows are the measured
//! ones ([`WEB`], [`WIN`], [`SOAP`], [`ODATA`], [`MOBILE`]), not derived from other values. The query after the address (the
//! bookmark and the filter text) is the one the http forms build (`url_record_part`), which the cells show equal.

use super::{encode, member, record_arg, service_row_type};
use crate::Session;
use al_builtins::assumptions::{Assumption, assume};
use al_builtins::native::{Signal, unsupported};
use al_builtins::value::Value;
use al_host::PublicBaseUrls;

/// PublicWebBaseUrl `https://web.example.com/BC/` gives Web and Current this address: the port 443 added, no trailing slash.
const WEB: &str = "https://web.example.com:443/BC";
/// PublicWinBaseUrl `https://win.example.com:8443/BC/`, for Default and Windows (`<WIN>/<company>/`).
const WIN: &str = "https://win.example.com:8443/BC";
/// PublicSOAPBaseUrl `https://soap.example.com:7047/BC/WS/`.
const SOAP: &str = "https://soap.example.com:7047/BC/WS";
/// PublicODataBaseUrl `https://odata.example.com:7048/BC/OData/`: OData and ODataV4 add `/ODataV4`, Api `/api/`.
const ODATA: &str = "https://odata.example.com:7048/BC";
/// Tablet, Phone and Desktop: the host of the Web address with the scheme `ms-dynamicsnav`.
const MOBILE: &str = "ms-dynamicsnav://web.example.com:443/BC";

/// The four settings of the job "BC HttpsUrls".
fn measured() -> PublicBaseUrls {
    PublicBaseUrls {
        web: "https://web.example.com/BC/".into(),
        win: "https://win.example.com:8443/BC/".into(),
        soap: "https://soap.example.com:7047/BC/WS/".into(),
        odata: "https://odata.example.com:7048/BC/OData/".into(),
    }
}

/// The company of a call, as the cells name it.
#[derive(Clone, Copy, PartialEq, Eq)]
enum Company {
    /// `My Company`, the second company of the corpus database.
    Mine,
    /// The empty text.
    Empty,
    /// The session company (`CompanyName()`), shown as `<Company>` by the probe.
    Session,
}

/// The object of a call: type name and id.
type Object<'a> = Option<(&'a str, i32)>;

/// Whether the cell (client type, company, object, argument count) is one of the measured ones; the record forms are in
/// [`Session::get_url_public`] (only Default, Windows and Web with page 21 of `My Company`).
fn measured_cell(client: &str, company: Option<Company>, object: Object<'_>, args: usize) -> bool {
    use Company::*;
    let service = matches!(client, "SOAP" | "OData" | "ODataV4" | "Api");
    match (company, object, args) {
        (None, None, 1) => {
            matches!(
                client,
                "Default" | "Windows" | "Web" | "Current" | "Tablet" | "Phone" | "Desktop"
            ) || service
        }
        (Some(Mine | Empty), None, 2) => matches!(client, "Default" | "Windows" | "Web") || service,
        (Some(Session), None, 2) => matches!(client, "Default" | "Web" | "ODataV4" | "Api"),
        (Some(Mine), Some(("Page", 21)), 4) => matches!(client, "Default" | "Windows" | "Web") || service,
        (Some(Mine), Some(("Report", 6)), 4) => matches!(client, "Default" | "Web"),
        (Some(Mine), Some(("Codeunit", 1)), 4) => service,
        (Some(Session), Some(("Page", 21)), 4) => matches!(client, "ODataV4" | "Api"),
        (Some(Mine), Some(("Page", 21)), 5 | 6) => matches!(client, "Default" | "Windows" | "Web"),
        _ => false,
    }
}

impl Session {
    /// `GetUrl(...)` on a host with public base addresses: the measured cell, else a refusal.
    pub(super) fn get_url_public(&mut self, urls: &PublicBaseUrls, args: &[Value]) -> Result<Value, Signal> {
        let refuse = |why: &str| {
            unsupported(format!(
                "GetUrl with {} arguments on a service tier with public base addresses: {why} (not pinned)",
                args.len()
            ))
        };
        if *urls != measured() {
            return refuse("only the four https addresses of corpus PR 2113 are measured");
        }
        if self.no_client_test_session() {
            return refuse("a web-service session is not measured");
        }
        let Some(client) = member(args.first()) else {
            return refuse("no client type");
        };
        let session = self.host.identity.company_name();
        let company = match args.get(1) {
            None => None,
            Some(Value::Text(t) | Value::Code(t)) if !t.has_marker() => match t.as_str() {
                "" => Some(Company::Empty),
                "My Company" => Some(Company::Mine),
                s if s == session && s.chars().all(|c| c.is_ascii_alphanumeric() || c == ' ' || c == '.') => {
                    Some(Company::Session)
                }
                _ => return refuse("a company other than `My Company`, the empty text and the session company"),
            },
            Some(_) => return refuse("a company that is no plain text"),
        };
        let object = match (args.get(2), args.get(3)) {
            (None, None) => None,
            (Some(_), Some(Value::Integer(id))) => match member(args.get(2)) {
                Some(kind) => Some((kind, *id)),
                None => return refuse("an object type that is no option"),
            },
            _ => return refuse("an object without an id"),
        };
        let object = object.as_ref().map(|(kind, id)| (kind.as_str(), *id));
        if !measured_cell(&client, company, object, args.len()) {
            return refuse("this client type, company, object or argument list is not measured");
        }
        let service = matches!(client.as_str(), "SOAP" | "OData" | "ODataV4" | "Api");
        // The Api form with a company and no object carries the id of the company, which the probe masks as <guid>.
        if client == "Api" && object.is_none() && matches!(company, Some(Company::Mine | Company::Session)) {
            return refuse("the company id of the Api form is masked by the probe");
        }
        // A published object has an address with its service name, which is not measured here (`get_url_service`).
        if let (true, Some((kind, id))) = (service, object)
            && let Some(ty) = service_row_type(Some(kind))
            && self.web_service_row_names(ty, id)?
        {
            return refuse("an object published as a web service");
        }
        assume(Assumption::GetUrlHttpsPublicBase);
        let name = match company {
            None | Some(Company::Empty) => String::new(),
            Some(Company::Mine) => "My Company".to_string(),
            Some(Company::Session) => session,
        };
        let c = encode(&name)?;
        let empty = || Ok(Value::Text("".into()));
        let text = match client.as_str() {
            "Tablet" | "Phone" | "Desktop" => MOBILE.to_string(),
            "SOAP" if object.is_some() => return empty(),
            "OData" | "ODataV4" | "Api" if object.is_some() => return empty(),
            "SOAP" if c.is_empty() => format!("{SOAP}/Services"),
            "SOAP" => format!("{SOAP}/{c}/Services"),
            "OData" | "ODataV4" if c.is_empty() => format!("{ODATA}/ODataV4"),
            "OData" | "ODataV4" => format!("{ODATA}/ODataV4/Company('{c}')"),
            "Api" => format!("{ODATA}/api/"),
            "Default" | "Windows" => {
                let mut url = format!("{WIN}/{c}/");
                if let Some((kind, id)) = object {
                    let page = kind == "Page";
                    url.push_str(&format!(
                        "{}={id}",
                        if page { "runpage?page" } else { "runreport?report" }
                    ));
                    if let Some(part) = self.public_record_part(args, true)? {
                        url.push('&');
                        url.push_str(&part);
                    }
                }
                url
            }
            // Web and Current (alone).
            _ => {
                let mut query = Vec::new();
                if !c.is_empty() {
                    query.push(format!("company={c}"));
                }
                if let Some((kind, id)) = object {
                    query.push(format!("{}={id}", kind.to_lowercase()));
                    query.extend(self.public_record_part(args, false)?);
                }
                if query.is_empty() {
                    WEB.to_string()
                } else {
                    format!("{WEB}/?{}", query.join("&"))
                }
            }
        };
        Ok(Value::Text(text.into()))
    }

    /// The bookmark or filter part of a five- or six-argument call of the record forms; `None` for the object forms. `default`:
    /// the `$filter=` of Default and Windows instead of the `filter=` of Web. Refused: UseFilters true without a filter and a
    /// RecordRef with UseFilters (the cells have a Record there).
    fn public_record_part(&mut self, args: &[Value], default: bool) -> Result<Option<String>, Signal> {
        let use_filters = match (args.len(), args.get(5)) {
            (4, _) => return Ok(None),
            (5, _) | (6, Some(Value::Boolean(false))) => false,
            (6, Some(Value::Boolean(true))) if matches!(args.get(4), Some(Value::Record(_))) => true,
            _ => {
                return unsupported(
                    "GetUrl with a RecordRef and UseFilters on a service tier with public base addresses (not pinned)",
                );
            }
        };
        let rec = record_arg(self, args.get(4))?;
        let Some(part) = self.url_record_part(&rec, use_filters)? else {
            return unsupported(
                "GetUrl with UseFilters true and no filter on a service tier with public base addresses (not pinned)",
            );
        };
        Ok(Some(match (use_filters && default, part.strip_prefix("filter=")) {
            (true, Some(filter)) => format!("$filter={filter}"),
            _ => part,
        }))
    }
}
