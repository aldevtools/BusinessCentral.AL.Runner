//! `GetUrl` on a service tier that sets the four public base addresses (PublicWebBaseUrl, PublicWinBaseUrl, PublicSOAPBaseUrl and
//! PublicODataBaseUrl; `Host::public_base_urls`). The addresses are the ones the settings give (`address.rs`), never the `--server-url`
//! address of the http forms of `geturl.rs`. Measured by the probe apps `tests/al-language-https-geturl-hosts-a` to `-f` (corpus
//! probe PROBE_PR_PENDING: six settings sets, BC 27.5, 28.5 and 29.0, equal on all three) and corpus PR 2113 (`tests/al-language-https-geturl`);
//! served through the assumption `geturl-public-base-urls`; every other setting, client type, company, object, record and argument
//! list is refused.
//!
//! What the text is made of, with `<inst>` the first path segment of the setting (`BC` when the path is `/`; the Web setting has no
//! default) and `<c>` the company, percent-encoded:
//! - Default and Windows: `<win origin>/<inst>/<c>/`, with an object `runpage?page=<id>` (`run<type>?<type>=<id>`) after it.
//! - Web and Current: `<web origin>/` or `/<inst>` and, with a query (`company=<c>`, `<type>=<id>`, bookmark or filter), `?` or
//!   `/?` before it. Tablet, Phone and Desktop: the same with the origin `ms-dynamicsnav://<host>:<port>` and no `/` before the `?`.
//! - SOAP `<soap origin>/<inst>/WS/Services` or `/WS/<c>/Services`; OData and ODataV4 `<odata origin>/<inst>/ODataV4` or
//!   `/ODataV4/Company('<c>')`; Api `<odata origin>/<inst>/api/` or `/api//companies(<id>)`, `<id>` the SystemId of the Company row
//!   as lower case text without braces. A company that no row names, or names in another case, gives the empty text for Api.
//! - SOAP, OData, ODataV4 and Api with an object or a record: the empty text. Web, Current, Tablet, Phone and Desktop with a codeunit
//!   or an xmlport: the empty text.
//!
//! The company and the object cells that are measured are listed in [`measured_cell`]; the bookmark and filter text is the one the http
//! forms build (`url_record_part`), which the cells show equal.

mod address;

use self::address::Address;
use super::{encode, member, record_arg, service_row_type};
use crate::Session;
use crate::platform::CompanyRow;
use al_builtins::assumptions::{Assumption, assume};
use al_builtins::native::{Signal, unsupported};
use al_builtins::value::Value;
use al_host::PublicBaseUrls;

/// The four settings, read.
struct Bases {
    web: Address,
    win: Address,
    soap: Address,
    odata: Address,
}

impl Bases {
    /// The settings read, `None` when one is not a measured shape. Schemes measured per setting: Web and SOAP http and https, Win and
    /// OData https.
    fn read(urls: &PublicBaseUrls) -> Option<Bases> {
        Some(Bases {
            web: Address::parse(&urls.web, &["http", "https"])?,
            win: Address::parse(&urls.win, &["https"])?,
            soap: Address::parse(&urls.soap, &["http", "https"])?,
            odata: Address::parse(&urls.odata, &["https"])?,
        })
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
    /// Another company that a row of the Company table names (the probe's `Zed Probe Co`).
    Other,
}

/// The object of a call: type name and id.
type Object<'a> = Option<(&'a str, i32)>;

const WEBISH: [&str; 7] = ["Default", "Windows", "Web", "Current", "Tablet", "Phone", "Desktop"];
const SERVICE: [&str; 4] = ["SOAP", "OData", "ODataV4", "Api"];

/// Whether the cell (client type, company, object, argument count) is one of the measured ones.
fn measured_cell(client: &str, company: Option<Company>, object: Object<'_>, args: usize) -> bool {
    use Company::*;
    let any = WEBISH.contains(&client) || SERVICE.contains(&client);
    let is = |names: &[&str]| names.contains(&client);
    match (company, object, args) {
        (None, None, 1) | (Some(Mine), None, 2) => any,
        (Some(Empty), None, 2) => is(&["Default", "Windows", "Web"]) || SERVICE.contains(&client),
        (Some(Session), None, 2) => is(&["Default", "Web", "ODataV4", "Api"]),
        (Some(Other), None, 2) => is(&["Web", "ODataV4", "Api"]),
        (Some(Mine | Empty), Some(("Page", 21)), 4) | (Some(Mine), Some(("Report" | "Codeunit", 6 | 1)), 4) => any,
        (Some(Mine), Some(("Table", 18)), 4) => WEBISH.contains(&client),
        (Some(Mine), Some(("Query", 9150)), 4) => is(&["Default", "Web", "OData"]),
        (Some(Mine), Some(("XmlPort", 1)), 4) => is(&["Default", "Web", "SOAP"]),
        (Some(Session), Some(("Page", 21)), 4) => is(&["ODataV4", "Api"]),
        (Some(Mine), Some(("Page", 21)), 5 | 6) => any,
        (Some(Empty), Some(("Page", 21)), 5 | 6) => is(&["Default", "Web"]),
        _ => false,
    }
}

/// The text of a company the cells may name: letters, digits, space and `.`.
fn plain_company(v: &Value) -> Option<&str> {
    match v {
        Value::Text(t) | Value::Code(t) if !t.has_marker() => {
            let s = t.as_str();
            s.chars()
                .all(|c| c.is_ascii_alphanumeric() || c == ' ' || c == '.')
                .then_some(s)
        }
        _ => None,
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
        let Some(bases) = Bases::read(urls) else {
            return refuse("a public base address of a shape no probe measured");
        };
        if self.no_client_test_session() {
            return refuse("a web-service session is not measured");
        }
        let Some(client) = member(args.first()) else {
            return refuse("no client type");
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
        let name = match args.get(1) {
            None => None,
            Some(v) => match plain_company(v) {
                Some(n) => Some(n),
                None => return refuse("a company that is no plain text"),
            },
        };
        // Api with a company and no object: the company's id, or the empty text when no row has the name.
        if let ("Api", Some(name), None, 2) = (client.as_str(), name, object, args.len()) {
            return self.api_company(&bases, name).or_else(|why| refuse(&why));
        }
        let company = match name {
            None => None,
            Some("") => Some(Company::Empty),
            Some("My Company") => Some(Company::Mine),
            Some(n) if n == self.host.identity.company_name() => Some(Company::Session),
            Some(n) => match self.company_system_id(n)? {
                CompanyRow::Found(_) => Some(Company::Other),
                _ => {
                    return refuse(
                        "a company that is not `My Company`, the empty text, the session company or a Company row",
                    );
                }
            },
        };
        if !measured_cell(&client, company, object, args.len()) {
            return refuse("this client type, company, object or argument list is not measured");
        }
        let service = SERVICE.contains(&client.as_str());
        // A published object has an address with its service name, which is not measured here (`get_url_service`).
        if let (true, Some((kind, id))) = (service, object)
            && let Some(ty) = service_row_type(Some(kind))
            && self.web_service_row_names(ty, id)?
        {
            return refuse("an object published as a web service");
        }
        let record_part = |s: &mut Session, default: bool| match args.len() {
            5 | 6 => s.public_record_part(args, default),
            _ => Ok(None),
        };
        let c = encode(name.unwrap_or(""))?;
        let text = match client.as_str() {
            _ if service => {
                // The record argument is read as the web forms read it, so that its refusals are the same.
                record_part(self, false)?;
                if object.is_some() {
                    String::new()
                } else {
                    service_text(&bases, &client, &c)
                }
            }
            "Default" | "Windows" => {
                let win = &bases.win;
                let mut url = format!("{}/{}/{c}/", win.origin(), win.instance_or_default());
                if let Some((kind, id)) = object {
                    let kind = kind.to_lowercase();
                    url.push_str(&format!("run{kind}?{kind}={id}"));
                    if let Some(part) = record_part(self, true)? {
                        url.push('&');
                        url.push_str(&part);
                    }
                }
                url
            }
            _ => {
                let mobile = matches!(client.as_str(), "Tablet" | "Phone" | "Desktop");
                let kind = object.map(|(k, _)| k);
                // The web form has no run address for a codeunit or an xmlport.
                if matches!(kind, Some("Codeunit" | "XmlPort")) {
                    String::new()
                } else {
                    let mut query = Vec::new();
                    if !c.is_empty() {
                        query.push(format!("company={c}"));
                    }
                    if let Some((kind, id)) = object {
                        query.push(format!("{}={id}", kind.to_lowercase()));
                        query.extend(record_part(self, false)?);
                    }
                    web_text(&bases.web, mobile, &query)
                }
            }
        };
        assume(Assumption::GetUrlPublicBaseUrls);
        Ok(Value::Text(text.into()))
    }

    /// `GetUrl(ClientType::Api, <company>)`: the address with `companies(<id>)`, `<id>` the SystemId of the Company row named `name`
    /// (one trailing blank of the name is ignored). Another spelling of a name, or a name no row has, gives the empty text; the empty
    /// name gives the address of the one-argument form. `Err` is the reason for a refusal.
    fn api_company(&self, bases: &Bases, name: &str) -> Result<Value, String> {
        let base = format!("{}/{}/api/", bases.odata.origin(), bases.odata.instance_or_default());
        let key = name.strip_suffix(' ').unwrap_or(name);
        let text = if name.is_empty() {
            base
        } else {
            match self
                .company_system_id(key)
                .map_err(|_| "the Company table".to_string())?
            {
                CompanyRow::Found(id) => format!(
                    "{base}/companies({})",
                    al_builtins::pagefmt::guid_text(&id).trim_matches(['{', '}'])
                ),
                CompanyRow::Missing if name != "My Company" => String::new(),
                CompanyRow::Missing => {
                    return Err("the company `My Company` has no row here, so its id is unknown".into());
                }
                CompanyRow::NotLoaded => return Err("a company id: the program has no Company table".into()),
            }
        };
        assume(Assumption::GetUrlPublicBaseUrls);
        Ok(Value::Text(text.into()))
    }

    /// The bookmark or filter part of a five- or six-argument call of the record forms. `default`: the `$filter=` of Default and
    /// Windows instead of the `filter=` of Web. Refused: UseFilters true without a filter and a RecordRef with UseFilters (the cells
    /// have a Record there).
    fn public_record_part(&mut self, args: &[Value], default: bool) -> Result<Option<String>, Signal> {
        let use_filters = match (args.len(), args.get(5)) {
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
            _ => bookmark_leading_raw(part)?,
        }))
    }
}

/// The bookmark part with its first Base64 character as BC writes it: a `+` or `/` there stays as it is, where every other `+`, `/` and
/// `=` is percent-encoded (the tables 81912 and 81916 of the probe apps `-d` and `-e`: `bookmark=15%3b+D8BAAJ7%2f0EAMQ%3d%3d`). A `+` or `/`
/// in the next three characters (the rest of the table number) is not measured and refused. A filter part passes unchanged.
fn bookmark_leading_raw(part: String) -> Result<String, Signal> {
    let Some((head, b64)) = part.split_once("%3b").filter(|_| part.starts_with("bookmark=")) else {
        return Ok(part);
    };
    let (first, rest) = match b64.get(..3) {
        Some(esc @ ("%2b" | "%2f")) => (if esc == "%2b" { "+" } else { "/" }, &b64[3..]),
        _ => (&b64[..b64.len().min(1)], &b64[b64.len().min(1)..]),
    };
    let table_number: String = rest.chars().take(3).collect();
    if table_number.contains('%') {
        return unsupported(
            "GetUrl with a bookmark whose table number has a + or / after its first character (not pinned)",
        );
    }
    Ok(format!("{head}%3b{first}{rest}"))
}

/// The address of SOAP, OData, ODataV4 or Api with no object; `c` the encoded company (empty for none). Api with a company is
/// [`Session::api_company`].
fn service_text(bases: &Bases, client: &str, c: &str) -> String {
    let (soap, odata) = (&bases.soap, &bases.odata);
    match (client, c.is_empty()) {
        ("SOAP", true) => format!("{}/{}/WS/Services", soap.origin(), soap.instance_or_default()),
        ("SOAP", false) => format!("{}/{}/WS/{c}/Services", soap.origin(), soap.instance_or_default()),
        ("Api", _) => format!("{}/{}/api/", odata.origin(), odata.instance_or_default()),
        (_, true) => format!("{}/{}/ODataV4", odata.origin(), odata.instance_or_default()),
        (_, false) => format!(
            "{}/{}/ODataV4/Company('{c}')",
            odata.origin(),
            odata.instance_or_default()
        ),
    }
}

/// The address of Web, Current (`mobile` false) or Tablet, Phone, Desktop (`mobile` true), with the query parts `query` (none: the
/// address alone).
fn web_text(web: &Address, mobile: bool, query: &[String]) -> String {
    let origin = if mobile { web.mobile_origin() } else { web.origin() };
    let base = match web.instance() {
        Some(i) => format!("{origin}/{i}"),
        None => format!("{origin}/"),
    };
    if query.is_empty() {
        return base;
    }
    // The Web address has a `/` between the instance and the `?`; the address of a tablet, phone or desktop has none.
    let slash = if !mobile && web.instance().is_some() { "/" } else { "" };
    format!("{base}{slash}?{}", query.join("&"))
}
