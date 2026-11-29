//! `GetUrl` with a company, an object, a record and its filters, for `ClientType::Web`. Only what the corpus pins is built;
//! every other form is refused (ADR-042). The host part is the server address of the host: for Web the user's own input,
//! with no assumption mark (owner, 2026-11-04, al-runner issue 6924); the other client types mark what is not pinned
//! (`geturl-client-host-port` for Phone, Tablet and Desktop, `geturl-current-is-web` for Current with a company or a record). Under
//! `--no-client` Current follows the web-service session's client type, ODataV4 (`get_url_current_no_client`,
//! `geturl-current-no-client`). The query after it is pinned by:
//! - metadata/platform-tables/GetUrlCompany.al:67-77 and session-system/session/GetUrlShape.al:121-130 (company),
//! - GetUrlObjects.al:62-91 and GetUrlShape.al:152-163 (object type and id),
//! - GetUrlBookmarkFilter.al (bookmark of the key, filter text, UseFilters), GetUrlRecord.al, GetUrlRecordLayout.al.
//!
//! `GetUrl` for `ClientType::Web`, Default, Windows, Phone, Tablet, Desktop, Background, Management,
//! NAS, SOAP, OData, ODataV4 and Api with a company, an object, a record bookmark or filters
//! (ADR-042).

use crate::Session;
use crate::records::Rec;
use al_builtins::describe::Describe;
use al_builtins::native::{Signal, unsupported};
use al_builtins::value::{LibraryValue, RtType, Value};

impl Session {
    /// Whether the program declares an object of `kind` with id `id`.
    fn object_declared(&self, kind: al_ir::ObjKind, id: i32) -> bool {
        (self.engine.program.objects.heads().iter()).any(|o| o.kind == kind && o.id == Some(id as u32))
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

/// The option member name of a system option value.
fn member(v: Option<&Value>) -> Option<String> {
    match v {
        Some(Value::Option(o, members)) => members.get(*o as usize).cloned(),
        _ => None,
    }
}

/// Percent-encodes `s` for a query value. Letters, digits, `-`, `.`, `_` and `~` stay; every other printable ASCII
/// character but the backtick, and non-ASCII characters (UTF-8), are encoded with capital hex digits
/// (GetUrlCompany.al:67-77, GetUrlBookmarkFilter.al: filter_*, metadata/session-system/TGetUrl.al:310-329
/// GetUrl_Web_CompanyCharacters and TGetUrl.al:356-364 GetUrl_Web_FilterCharacters). The backtick and control characters
/// are not pinned and are refused.
fn encode(s: &str) -> Result<String, Signal> {
    let mut out = String::new();
    for c in s.chars() {
        if c.is_ascii_alphanumeric() || "-._~".contains(c) {
            out.push(c);
        } else if c == '`' || c.is_ascii_control() {
            return unsupported(format!(
                "GetUrl with the character `{}` in a company or filter text: only letters, digits, . - and the characters of the pinned probes are built",
                c.escape_default()
            ));
        } else {
            let mut b = [0u8; 4];
            for byte in c.encode_utf8(&mut b).bytes() {
                out.push_str(&format!("%{byte:02X}"));
            }
        }
    }
    Ok(out)
}

fn base64(bytes: &[u8]) -> String {
    const T: &[u8; 64] = b"ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/";
    let mut out = String::new();
    for chunk in bytes.chunks(3) {
        let n = (u32::from(chunk[0]) << 16)
            | (u32::from(*chunk.get(1).unwrap_or(&0)) << 8)
            | u32::from(*chunk.get(2).unwrap_or(&0));
        for i in 0..=chunk.len() {
            out.push(T[((n >> (18 - 6 * i)) & 63) as usize] as char);
        }
        for _ in chunk.len()..3 {
            out.push('=');
        }
    }
    out
}

/// The record argument of `GetUrl`: a Record or an open RecordRef.
fn record_arg(v: Option<&Value>) -> Result<Rec, Signal> {
    match v {
        Some(Value::Record(r)) => Ok(r.clone()),
        Some(Value::Library(_, l)) => match &*l.borrow() {
            LibraryValue::RecordRef(r) => {
                crate::Session::by_value_view_handed(r, || "GetUrl with a RecordRef".into())?;
                Ok(r.clone())
            }
            // PGetUrl.al:P109_GetUrl_Overload3_ClosedRecordRef
            _ => Err(crate::unopened_refs::record_not_open()),
        },
        other => unsupported(format!("GetUrl with record {}", other.describe())),
    }
}

/// The company of a Phone, Tablet, Desktop, Background, Management or NAS address: letters, digits, space and `.` are
/// pinned (`My Company`, `LTP109CO` and the corpus company `CRONUS International Ltd.`, see `get_url_mobile`).
fn mobile_company(v: &Value) -> Result<(), Signal> {
    match v {
        Value::Text(t) | Value::Code(t)
            if !t.has_marker()
                && t.as_str()
                    .chars()
                    .all(|c| c.is_ascii_alphanumeric() || c == ' ' || c == '.') =>
        {
            Ok(())
        }
        other => unsupported(format!(
            "GetUrl of this client type with company {} (only letters, digits, space and . are pinned)",
            other.describe()
        )),
    }
}

impl Session {
    /// `GetUrl(ClientType::Default, ...)`: the web address with the scheme `dynamicsnav`, then `/<company>/` and for an
    /// object `runpage?page=N` or `runreport?report=N`, for a page with a record `&bookmark=...`. Pinned for an http address
    /// by session-system/session/GetUrlShape.al:270 (`default alone`) and metadata/session-system/TGetUrl.al:203-210
    /// (GetUrl_ClientDefault: a company with a space, the empty company, page 21, report 69367, a page with a record and
    /// UseFilters false). Any company the probes cover and a page with a record and UseFilters true are pinned for Default by
    /// session-system/session/R7002GetUrlDefaultCompany.al (corpus branch al-runtime-rs-staging-r6985). Every other form is refused.
    fn get_url_default(&mut self, args: &[Value], windows: bool) -> Result<Value, Signal> {
        let base = self.host.identity.server_base_url();
        if !base.starts_with("http://") {
            return unsupported(format!(
                "GetUrl(ClientType::Default) with the server address {base}: only an http address is pinned"
            ));
        }
        // The Web host name with port 7085, for Default and Windows, alone and with a page
        // (session-system/session/GetUrlShape.al:465-468, GU6924_DefaultAndWindows_PortNumber; :379 `default`).
        let with_client_port = with_port(base.trim_end_matches('/'), 7085);
        let rest = &with_client_port["http://".len()..];
        let company = match args.get(1) {
            None => String::new(),
            Some(Value::Text(t)) | Some(Value::Code(t)) if !t.has_marker() => {
                let t = t.as_str();
                // Default percent-encodes the company as the Web form's `?company=` does: letters, digits, `.`, `-` and `_`
                // stay, a space and every other character probed is `%XX`, a non-ASCII letter its UTF-8 bytes (corpus branch
                // al-runtime-rs-staging-r6985, session-system/session/R7002GetUrlDefaultCompany.al:
                // Default_CompanyNames_Punctuation, `cronus` 'CRONUS%20International%20Ltd./'). Windows is not probed beyond
                // letters, digits and space.
                // Windows: the corpus company `CRONUS International Ltd.` too (GetUrlObjects.al
                // GetUrl_DefaultClientTypeFunction_PageRecord_*, CompanyName(); al-runner issue 7370).
                let probed = |c: char| {
                    c.is_ascii_alphanumeric()
                        || c == ' '
                        || (windows && c == '.')
                        || (!windows && (" .-_,&'/()+#%?=:".contains(c) || (!c.is_ascii() && c.is_alphabetic())))
                };
                if !t.chars().all(probed) {
                    return unsupported(format!(
                        "GetUrl(ClientType::{}) with a company name of characters the probes do not cover (not pinned)",
                        if windows { "Windows" } else { "Default" }
                    ));
                }
                encode(t)?
            }
            other => return unsupported(format!("GetUrl with company {}", other.describe())),
        };
        let mut url = format!("dynamicsnav://{}/{company}/", rest.trim_end_matches('/'));
        if args.len() > 2 {
            let id = match args.get(3) {
                Some(Value::Integer(n)) if *n > 0 => *n,
                // Page 0 with a record and UseFilters true has no address (GetUrlObjects.al GetUrl_ObjectIdZero_Record_2
                // `default_page0_true`, `windows_page0_true`).
                Some(Value::Integer(n))
                    if *n <= 0
                        && args.len() == 6
                        && member(args.get(2)).as_deref() == Some("Page")
                        && matches!(args.get(5), Some(Value::Boolean(true))) =>
                {
                    record_arg(args.get(4))?;
                    return Ok(Value::Text("".into()));
                }
                other => {
                    return unsupported(format!(
                        "GetUrl(ClientType::Default) with object id {} (only a positive id is pinned)",
                        other.describe()
                    ));
                }
            };
            match (member(args.get(2)).as_deref(), args.len()) {
                (Some("Page"), 4) => url.push_str(&format!("runpage?page={id}")),
                (Some("Report"), 4) => url.push_str(&format!("runreport?report={id}")),
                (Some("Page"), 6) if matches!(args.get(5), Some(Value::Boolean(false))) => {
                    let rec = record_arg(args.get(4))?;
                    url.push_str(&format!("runpage?page={id}"));
                    if let Some(part) = self.url_record_part(&rec, false)? {
                        url.push('&');
                        url.push_str(&part);
                    }
                }
                // UseFilters true: nothing without a filter, else `&$filter=` and the encoded filter text of the Web form
                // (R7002GetUrlDefaultCompany.al: Default_Cronus_PageRecord_UseFilters `record true no filter`, `record true
                // filter`, `empty company true filter`, `recordref true`). Windows the same, with a filter (GetUrlObjects.al
                // GetUrl_DefaultClientTypeFunction_PageRecord_1, _2: a Record and a RecordRef, DefaultClientType() and
                // ClientType::Windows).
                (Some("Page"), 6) if matches!(args.get(5), Some(Value::Boolean(true))) => {
                    let rec = record_arg(args.get(4))?;
                    url.push_str(&format!("runpage?page={id}"));
                    if let Some(part) = self.url_record_part(&rec, true)? {
                        let Some(filter) = part.strip_prefix("filter=") else {
                            return unsupported("GetUrl(ClientType::Default) record part that is not a filter");
                        };
                        url.push_str("&$filter=");
                        url.push_str(filter);
                    }
                }
                // A report with a record has no address for Windows, UseFilters true and false (GetUrlObjects.al
                // GetUrl_DefaultClientTypeFunction_PageRecord_3 `fn_report_recref_true`, `_false`); not probed for Default.
                (Some("Report"), 6) if windows && matches!(args.get(5), Some(Value::Boolean(_))) => {
                    record_arg(args.get(4))?;
                    return Ok(Value::Text("".into()));
                }
                (kind, n) => {
                    return unsupported(format!(
                        "GetUrl(ClientType::Default or Windows) of object type {} with {n} arguments (only a page or a report, and a page with a record and UseFilters false, or true for Default, are pinned)",
                        kind.unwrap_or("?")
                    ));
                }
            }
        }
        Ok(Value::Text(url.into()))
    }
    /// `GetUrl(ClientType, Company, ObjectType, ObjectId, Record|RecordRef, UseFilters, Layout)`: `args` is the call's arguments.
    pub(crate) fn get_url(&mut self, args: &[Value]) -> Result<Value, Signal> {
        match member(args.first()).as_deref() {
            // Windows gives the same text as Default for every form TGetUrl.al pins (GetUrl_ClientWindows,
            // TGetUrl.al:233-240, against GetUrl_ClientDefault, TGetUrl.al:203-210; also
            // session-system/server-system-functions/PGetUrl.al:71,75).
            Some(kind @ ("Default" | "Windows")) => {
                let windows = kind == "Windows";
                return self.get_url_default(args, windows);
            }
            Some("Phone") | Some("Tablet") | Some("Desktop") => return self.get_url_mobile(args),
            // Background, Management and NAS have no address: the empty text, alone and with a company
            // (GetUrlCtBackground.al:69-73, GetUrlCtManagement.al:69-73, GetUrlCtNAS.al:69-73, all with
            // CompanyName() or the empty company). With an object the value is not pinned (PGetUrl.al:102-103 pins
            // only that there is no error).
            Some("Background") | Some("Management") | Some("NAS") if args.len() <= 2 => {
                if let Some(company) = args.get(1) {
                    mobile_company(company)?;
                }
                return Ok(Value::Text("".into()));
            }
            Some("Web") => {}
            // Under `--no-client` the test session is a web-service session: Current follows its client type.
            Some("Current") if self.no_client_test_session() => return self.get_url_current_no_client(args),
            // In a test session Current answers as Web, alone and with a page (session-system/session/GetUrlShape.al:424,
            // 429, GU6924_Current_EqualsWhichForm). The other forms (a company, a record) are assumption `geturl-current-is-web`.
            Some("Current") => {
                let pinned = args.len() == 1 || (args.len() == 4 && member(args.get(2)).as_deref() == Some("Page"));
                if !pinned {
                    al_builtins::assumptions::assume(al_builtins::assumptions::Assumption::GetUrlCurrentIsWeb);
                }
            }
            Some(kind @ ("SOAP" | "OData" | "ODataV4" | "Api")) => {
                let kind = kind.to_string();
                return self.get_url_service(&kind, args);
            }
            _ => {
                return unsupported(format!(
                    "GetUrl({}; the call had {} arguments): only ClientType::Web, Current, Default, Windows, Phone, Tablet, Desktop, SOAP, OData, ODataV4 and Api are built, and Background, Management and NAS without an object (the other forms are not pinned)",
                    args.first().describe(),
                    args.len()
                ));
            }
        }
        self.get_url_web(args)
    }

    /// `GetUrl(ClientType::Current, ...)` in the test session under `--no-client`. ClientType::Current is the client type of the
    /// session (session-system/session/GetUrlShape.al:414-415); the client type of that web-service session has one owner,
    /// `Session::no_client_client_type` (ODataV4 in a test method on the measured major, else refused). Measured in a
    /// web-service session, Current gives what ODataV4 gives: al-runner issue 9707 (the reporter on BC 28.4: alone,
    /// CompanyName(), and CompanyName() with a page, report, query, table or codeunit) and the probe app
    /// tests/al-language-webservice-geturl/src/WsGetUrlCurrent.al on 28.5 (assumption `geturl-current-no-client`). Served:
    /// - alone, or the empty company: the ODataV4 base address (cells plain, company_empty);
    /// - a company of letters, digits and the characters ` .&/'é`: `/ODataV4/Company('<company>')`, each `'` doubled, then
    ///   percent-encoded as a query value (cells company_current, company_mycompany, company_chars);
    /// - CompanyName() or the empty company with a page, report, query, table, codeunit or xmlport id, a page id of zero, or a
    ///   page without an id: the empty text (cells page to page_no_id, empty_company_page), for an object the app declares
    ///   that no Web Service or Tenant Web Service row names.
    /// Every other argument list is refused: another company with an object, an object id the app does not declare, a
    /// published object, a record (the probe measured a filtered record on a Card page only), and every other character.
    fn get_url_current_no_client(&mut self, args: &[Value]) -> Result<Value, Signal> {
        let kind = self.no_client_client_type("GetUrl(ClientType::Current)")?;
        let refuse = |why: &str| {
            unsupported(format!(
                "GetUrl(ClientType::Current; the call had {} arguments) in a session without a client (--no-client): {why} is not measured",
                args.len()
            ))
        };
        let company = match args.get(1) {
            None => String::new(),
            Some(Value::Text(t)) | Some(Value::Code(t)) if !t.has_marker() => t.as_str().to_string(),
            Some(_) => return refuse("a company of this type"),
        };
        let answer = match (kind, args.len()) {
            ("ODataV4", 1 | 2) => {
                if !company
                    .chars()
                    .all(|c| c.is_ascii_alphanumeric() || " .&/'é".contains(c))
                {
                    return refuse("a company of other characters than letters, digits and .&/'é and space");
                }
                let encoded = encode(&company.replace('\'', "''"))?;
                self.service_address(kind, &encoded, args.len())?
            }
            ("ODataV4", 3 | 4) => {
                let session_company = company == *self.cx.company;
                match (company.is_empty(), session_company) {
                    (true, _) | (_, true) => {}
                    (false, false) => {
                        return refuse("a company other than CompanyName() or the empty text with an object");
                    }
                }
                let object = member(args.get(2));
                let id = match args.get(3) {
                    Some(Value::Integer(n)) => Some(*n),
                    None => None,
                    Some(_) => return refuse("an object id that is no Integer"),
                };
                // The measured objects: the probe app's own objects of each type and Microsoft's page 21, all of them in the app.
                let obj_kind = match object.as_deref() {
                    Some("Page") => Some(al_ir::ObjKind::Page),
                    Some("Report") => Some(al_ir::ObjKind::Report),
                    Some("Query") => Some(al_ir::ObjKind::Query),
                    Some("Table") => Some(al_ir::ObjKind::Table),
                    Some("Codeunit") => Some(al_ir::ObjKind::Codeunit),
                    Some("XmlPort") => Some(al_ir::ObjKind::XmlPort),
                    _ => None,
                };
                let measured = match (obj_kind, id) {
                    (Some(al_ir::ObjKind::Page), None | Some(0)) => true,
                    (Some(k), Some(n)) => n > 0 && self.object_declared(k, n),
                    _ => false,
                };
                if !measured {
                    return refuse("this object type or id");
                }
                // A Web Service or Tenant Web Service row gives the address with its service name in a session with a
                // client (GetUrlServiceClientRecord.al:311-317); in the web-service session only a codeunit's Tenant Web
                // Service row is measured (cell codeunit_published), so a published object is refused.
                let row_type = match obj_kind {
                    Some(al_ir::ObjKind::Codeunit) => Some(5),
                    Some(al_ir::ObjKind::Page) => Some(8),
                    Some(al_ir::ObjKind::Query) => Some(9),
                    _ => None,
                };
                if let (Some(ty), Some(n)) = (row_type, id)
                    && n > 0
                    && self.web_service_row_names(ty, n)?
                {
                    return refuse("an object published as a web service");
                }
                Value::Text("".into())
            }
            _ => return refuse("this argument list"),
        };
        al_builtins::assumptions::assume(al_builtins::assumptions::Assumption::GetUrlCurrentNoClient);
        Ok(answer)
    }

    /// `GetUrl(ClientType::SOAP | OData | ODataV4 | Api, ...)`: the web address with the service port, then `/WS/Services`, `/ODataV4` or
    /// `/api/`; with a company `/WS/<company>/Services` or `/ODataV4/Company('<company>')`, the empty company as none;
    /// with an object or a record the empty text. Pinned by metadata/session-system/TGetUrl.al:481-559 on corpus master
    /// (TV_GetUrl_ClientSOAP, _ClientOData, _ClientODataV4, _ClientApi): the company `My Company`, page 21, report 69367,
    /// a page with a record and UseFilters false, a codeunit (SOAP, ODataV4) and a query (ODataV4). Refused: Api with a
    /// company (the id in `companies(...)` is not pinned), other company characters (`.` only with an object) and every other
    /// form.
    fn get_url_service(&mut self, kind: &str, args: &[Value]) -> Result<Value, Signal> {
        let refuse = |why: &str| {
            unsupported(format!(
                "GetUrl(ClientType::{kind}; the call had {} arguments): {why} (not pinned)",
                args.len()
            ))
        };
        let company = match args.get(1) {
            None => String::new(),
            // `.` too with an object, whose answer is the empty text whatever the company: the corpus company
            // `CRONUS International Ltd.` is accepted for these client types (GetUrlCtService.al, CompanyName()).
            Some(Value::Text(t)) | Some(Value::Code(t))
                if !t.has_marker()
                    && t.as_str()
                        .chars()
                        .all(|c| c.is_ascii_alphanumeric() || c == ' ' || (c == '.' && args.len() > 2)) =>
            {
                t.as_str().to_string()
            }
            Some(_) => return refuse("a company of other characters than letters, digits and space"),
        };
        if args.len() > 2 {
            let object = member(args.get(2));
            let id = match args.get(3) {
                Some(Value::Integer(n)) => Some(*n),
                None => None,
                Some(_) => return refuse("an object id that is no Integer"),
            };
            // A page id of zero or less, with a record and UseFilters true or false, has no address for every service type
            // (GetUrlObjects.al GetUrl_ObjectIdZero_Record_1); so has a page with a record and UseFilters true, a page without an
            // id (CY_GetUrl_ServiceClients_UseFilters_And_TypeWithoutId) and an OData table (GetUrl_Object_Types_OtherClients
            // `odata_table`).
            // A Web Service or Tenant Web Service row for the object gives an address with the service name
            // (GetUrlServiceClientRecord.al:311-317, ODataV4 and OData of a tenant web service page); that is not built.
            let row_type = match object.as_deref() {
                Some("Codeunit") => Some(5),
                Some("Page") => Some(8),
                Some("Query") => Some(9),
                _ => None,
            };
            if let (Some(ty), Some(n)) = (row_type, id)
                && n > 0
                && self.web_service_row_names(ty, n)?
            {
                return unsupported(format!(
                    "GetUrl(ClientType::{kind}) of an object published as a web service: the address with its service name is not built"
                ));
            }
            let pinned = match (object.as_deref(), id, args.len()) {
                (Some("Page"), Some(n), 6) if n <= 0 => true,
                (_, Some(n), _) if n <= 0 => return refuse("an object id that is not positive"),
                // A page over the record's table or a codeunit, with a record or a RecordRef that is not temporary, and no
                // UseFilters: the empty text for every service type and company (GetUrlServiceClientRecord.al:166-171,
                // :176, :186-204 and the three other client types).
                (Some("Page") | Some("Codeunit"), _, 5) => {
                    self.service_record_pinned(object.as_deref(), id, args.get(4))?
                }
                (Some("Page") | Some("Report"), _, 4) => true,
                (Some("Page"), None, 3) => kind == "SOAP",
                (Some("Codeunit"), _, 4) => kind == "SOAP" || kind == "ODataV4",
                (Some("Query"), _, 4) => kind == "ODataV4",
                (Some("Table"), _, 4) => kind == "OData",
                (Some("Page"), _, 6) => matches!(args.get(5), Some(Value::Boolean(_))),
                _ => false,
            };
            if !pinned {
                return refuse("this object type or argument list");
            }
            if args.len() > 4 {
                record_arg(args.get(4))?;
            }
            return Ok(Value::Text("".into()));
        }
        self.service_address(kind, &company.replace(' ', "%20"), args.len())
    }

    /// The address of service type `kind` with no object: the web address with the service port, then `/WS/Services`,
    /// `/ODataV4` or `/api/`; with `company` (already encoded; empty for none) `/WS/<company>/Services` or
    /// `/ODataV4/Company('<company>')` (the pins of `get_url_service`). `arg_count` is the call's, for a refusal.
    fn service_address(&self, kind: &str, company: &str, arg_count: usize) -> Result<Value, Signal> {
        let refuse = |why: &str| {
            unsupported(format!(
                "GetUrl(ClientType::{kind}; the call had {arg_count} arguments): {why} (not pinned)"
            ))
        };
        let base = self.host.identity.server_base_url();
        if !base.starts_with("http://") {
            return refuse("a server address other than http");
        }
        // The service address has the scheme, host name and instance of the web address, with port 7047 for SOAP and 7048
        // for OData, ODataV4 and Api (session-system/session/GetUrlShape.al:374-379, GU6924_ServiceForms_ShareWebHost;
        // with a company :404-405).
        let base = with_port(base.trim_end_matches('/'), if kind == "SOAP" { 7047 } else { 7048 });
        let url = match (kind, company.is_empty()) {
            ("SOAP", true) => format!("{base}/WS/Services"),
            ("SOAP", false) => format!("{base}/WS/{company}/Services"),
            ("Api", true) => format!("{base}/api/"),
            ("Api", false) => return refuse("a company (the id in companies(...) is not pinned)"),
            (_, true) => format!("{base}/ODataV4"),
            (_, false) => format!("{base}/ODataV4/Company('{company}')"),
        };
        Ok(Value::Text(url.into()))
    }

    /// `GetUrl(ClientType::Phone | Tablet | Desktop, ...)`: the scheme `ms-dynamicsnav`, the web address after `http://`
    /// without a trailing slash, then the query of the web form directly after it (no `/` before the `?`). Pinned by
    /// metadata/session-system/TGetUrl.al:248-255, 263-270, 278-285 (alone, a company, the empty company, page 21, report
    /// 69367, a page with a record and UseFilters false), lt-system-database-members/GetUrlCtMain.al:111-115, 153-157,
    /// 195-199 (CompanyName()) and session-system/server-system-functions/PGetUrl.al:68-73 (a company and page 99999). Every other form
    /// is refused.
    fn get_url_mobile(&mut self, args: &[Value]) -> Result<Value, Signal> {
        // Tablet, page 0 with a record and UseFilters true: no address (GetUrlObjects.al GetUrl_ObjectIdZero_Record_2
        // `tablet_page0_true`, corpus PR 1248). Phone and Desktop are not probed with it.
        if member(args.first()).as_deref() == Some("Tablet")
            && args.len() == 6
            && member(args.get(2)).as_deref() == Some("Page")
            && matches!(args.get(3), Some(Value::Integer(n)) if *n <= 0)
            && matches!(args.get(5), Some(Value::Boolean(true)))
        {
            record_arg(args.get(4))?;
            return Ok(Value::Text("".into()));
        }
        al_builtins::assumptions::assume(al_builtins::assumptions::Assumption::GetUrlClientHostPort);
        if let Some(company) = args.get(1) {
            mobile_company(company)?;
        }
        let pinned_form = match args.len() {
            1 | 2 => true,
            4 => {
                matches!(member(args.get(2)).as_deref(), Some("Page") | Some("Report"))
                    && matches!(args.get(3), Some(Value::Integer(n)) if *n > 0)
            }
            6 => {
                member(args.get(2)).as_deref() == Some("Page")
                    && matches!(args.get(3), Some(Value::Integer(n)) if *n > 0)
                    && matches!(args.get(5), Some(Value::Boolean(false)))
            }
            _ => false,
        };
        if !pinned_form {
            return unsupported(format!(
                "GetUrl({}; the call had {} arguments): for Phone, Tablet and Desktop only a company, a page or report with a positive id, and a page with a record and UseFilters false are pinned",
                args.first().describe(),
                args.len()
            ));
        }
        let base = self.host.identity.server_base_url();
        let Some(rest) = base.strip_prefix("http://") else {
            return unsupported(format!(
                "GetUrl(ClientType::Phone, Tablet or Desktop) with the server address {base}: only an http address is pinned"
            ));
        };
        let rest = rest.trim_end_matches('/').to_string();
        let web = match self.get_url_web(args)? {
            Value::Text(t) => t.as_str().to_string(),
            other => return unsupported(format!("GetUrl result {}", other.describe())),
        };
        let query = match web.find("/?") {
            Some(at) => web[at + 1..].to_string(),
            None => String::new(),
        };
        Ok(Value::Text(format!("ms-dynamicsnav://{rest}{query}").into()))
    }

    /// The `ClientType::Web` form.
    fn get_url_web(&mut self, args: &[Value]) -> Result<Value, Signal> {
        let base = self.host.identity.server_base_url();
        let company = match args.get(1) {
            None => String::new(),
            Some(Value::Text(t)) | Some(Value::Code(t)) if !t.has_marker() => t.as_str().to_string(),
            other => return unsupported(format!("GetUrl with company {}", other.describe())),
        };
        let mut query: Vec<String> = Vec::new();
        if !company.is_empty() {
            query.push(format!("company={}", encode(&company)?));
        }
        if args.len() > 2 {
            let kind = member(args.get(2));
            let id = match args.get(3) {
                Some(Value::Integer(n)) => *n,
                // An object type without an id has no address (GetUrlObjects.al CY_GetUrl_ServiceClients_UseFilters_And_TypeWithoutId
                // `web_page_no_id`, `web_report_no_id`).
                None if args.len() == 3 && matches!(kind.as_deref(), Some("Page" | "Report")) => {
                    return Ok(Value::Text("".into()));
                }
                other => return unsupported(format!("GetUrl with object id {}", other.describe())),
            };
            let key = match kind.as_deref() {
                Some("Page") => "page",
                Some("Report") => "report",
                Some("Table") => "table",
                Some("Query") => "query",
                // codeunits and XMLports have no web client address (GetUrlObjects.al:64,67); a codeunit with a record
                // and UseFilters false neither (TGetUrl.al:385,388,397).
                Some("Codeunit") | Some("XMLport") | Some("XmlPort") if args.len() == 4 => {
                    return Ok(Value::Text("".into()));
                }
                Some("Codeunit") if args.len() == 6 && matches!(args.get(5), Some(Value::Boolean(false))) => {
                    record_arg(args.get(4))?;
                    return Ok(Value::Text("".into()));
                }
                other => {
                    return unsupported(format!(
                        "GetUrl of object type {} with a record (only Page and Table are pinned; Report and Query pin only \"no query part\")",
                        other.unwrap_or("?")
                    ));
                }
            };
            // An id of zero or less has no address (GetUrlObjects.al:84-85,89-90).
            if id <= 0 && args.len() == 4 {
                return Ok(Value::Text("".into()));
            }
            if args.len() > 4 {
                // A record of another object kind than a page: no address (GetUrlShape.al:152-163 `table_record`;
                // the report and query forms are pinned only to have no '?', GetUrlBookmarkFilter.al:`report`, `query`).
                let rec = record_arg(args.get(4))?;
                if key == "report" || key == "query" {
                    // A report or a query with a record has no address: the empty text (TGetUrl.al:383-384,386-387,
                    // 389-394 GetUrl_Web_ReportQueryCodeunitWithRecord: a report with UseFilters false and true, with
                    // and without filters on the record; a query with UseFilters false). Other forms are not pinned.
                    let pinned = matches!(
                        (key, args.len(), args.get(5)),
                        ("report", 6, Some(Value::Boolean(_))) | ("query", 6, Some(Value::Boolean(false)))
                    );
                    if !pinned {
                        return unsupported(format!(
                            "GetUrl of a {key} with a record: only \"no query part\" is pinned, not the value"
                        ));
                    }
                    return Ok(Value::Text("".into()));
                }
                if key != "page" {
                    return Ok(Value::Text("".into()));
                }
                // Page 0 or a negative page with a record has no address, with UseFilters true and false
                // (GetUrlObjects.al GetUrl_ObjectIdZero_Record_2 `web_page0_true`, `web_page0_false`, `web_pageneg1_true`).
                if id <= 0 {
                    return Ok(Value::Text("".into()));
                }
                let use_filters = match args.get(5) {
                    None => false,
                    Some(Value::Boolean(b)) => *b,
                    other => return unsupported(format!("GetUrl with UseFilters {}", other.describe())),
                };
                // The layout name changes nothing, for a name that does not exist and for the empty text
                // (GetUrlRecordLayout.al:GetUrl_Record_Layout).
                match args.get(6) {
                    None | Some(Value::Text(_)) => {}
                    other => return unsupported(format!("GetUrl with layout {}", other.describe())),
                }
                query.push(format!("page={id}"));
                if let Some(part) = self.url_record_part(&rec, use_filters)? {
                    query.push(part);
                }
            } else {
                if id <= 0 {
                    return Ok(Value::Text("".into()));
                }
                query.push(format!("{key}={id}"));
            }
        }
        if query.is_empty() {
            return Ok(Value::Text(base.into()));
        }
        Ok(Value::Text(
            format!("{}/?{}", base.trim_end_matches('/'), query.join("&")).into(),
        ))
    }

    /// Whether the record argument `v` of a five-argument service form is a pinned shape (GetUrlServiceClientRecord.al:
    /// 166-182): a stored Record with a codeunit the app compiled (:177), or a stored Record or open RecordRef with a
    /// List page whose source table is the record's table (page "SS UrlSvc List", :36-38, :172-176, :181-183). A
    /// codeunit with a RecordRef is not measured and refuses. A RecordRef that is not open is
    /// refused: its error is pinned for ClientType::Web only (PGetUrl.al:198-209).
    fn service_record_pinned(
        &mut self,
        object: Option<&str>,
        id: Option<i32>,
        v: Option<&Value>,
    ) -> Result<bool, Signal> {
        let ref_not_open =
            matches!(v, Some(Value::Library(_, l)) if !matches!(&*l.borrow(), LibraryValue::RecordRef(_)));
        if ref_not_open {
            return unsupported(
                "GetUrl of a service client type with a RecordRef that is not open (its error is pinned for ClientType::Web only)",
            );
        }
        let rec = record_arg(v)?;
        let stored = !rec.borrow().temporary;
        let table = self.table(&rec)?.object as usize;
        let program = &self.engine.program;
        let compiled = |kind: al_ir::ObjKind| {
            (program.objects.heads().iter())
                .position(|o| o.kind == kind && id.is_some_and(|n| o.id == Some(n as u32)))
                .filter(|&p| !program.objects[p].uncompiled)
        };
        if object == Some("Codeunit") {
            // The codeunit is measured with a Record only (GetUrlServiceClientRecord.al:177); a RecordRef refuses.
            let is_record = matches!(v, Some(Value::Record(..)));
            return Ok(is_record && stored && compiled(al_ir::ObjKind::Codeunit).is_some());
        }
        let list_page = compiled(al_ir::ObjKind::Page)
            .filter(|&p| self.engine.object_facts[p].page_type == Some(al_ir::PageType::List));
        Ok(stored
            && list_page.is_some_and(|p| {
                let o = &program.objects[p];
                o.rec_slot.is_some_and(
                    |s| matches!(o.globals.get(s).map(|g| &g.ty), Some(RtType::Record(t, _)) if *t as usize == table),
                )
            }))
    }

    /// The `bookmark=` or `filter=` part for a record: the filters when `use_filters` and there are some, nothing when
    /// `use_filters` and there are none, else the bookmark of the key (GetUrlBookmarkFilter.al:GetUrl_Filter_Text,
    /// GetUrl_Bookmark_TwoFieldKey `usefilters_true_not_inserted`).
    fn url_record_part(&mut self, rec: &Rec, use_filters: bool) -> Result<Option<String>, Signal> {
        let t = self.table(rec)?;
        {
            let r = rec.borrow();
            if r.temporary {
                return unsupported("GetUrl with a temporary record (not pinned)");
            }
            if r.marked_only || !r.marks.is_empty() && use_filters {
                return unsupported("GetUrl with marked records (not pinned)");
            }
        }
        if use_filters {
            let (groups_ok, mut fields) = {
                let r = rec.borrow();
                (
                    r.filter_group == 0 && r.filters.iter().all(|f| f.group == 0),
                    r.filters.iter().map(|f| f.field).collect::<Vec<_>>(),
                )
            };
            if !groups_ok {
                return unsupported("GetUrl with filters in a filter group other than 0 (not pinned)");
            }
            if fields.is_empty() {
                return Ok(None);
            }
            fields.sort_unstable();
            fields.dedup();
            let mut parts = Vec::new();
            for pos in fields {
                let f = &t.fields[pos];
                if !f.stored || !matches!(f.ty, RtType::Code(_) | RtType::Text(_) | RtType::Integer) {
                    return unsupported(format!(
                        "GetUrl filter on field {} (only Code, Text and Integer fields of the table are pinned)",
                        f.name
                    ));
                }
                if self.field_caption(&t, pos) != f.name {
                    return unsupported("GetUrl filter on a field whose caption differs from its name (not pinned)");
                }
                let text = self.field_filter_text(rec, pos)?;
                parts.push(format!("'{}' IS '{}'", f.name, text.replace('\'', "''")));
            }
            return Ok(Some(format!("filter={}", encode(&parts.join(" AND "))?)));
        }
        // The bookmark: the table number, then the primary key fields (al_builtins::bookmark, which names the pinned keys).
        let table_id = match self.engine.program.objects[t.object as usize].id {
            Some(id) => id,
            None => return unsupported("GetUrl bookmark of a table without an id"),
        };
        let r = rec.borrow();
        let key = &t.keys[0];
        let shape: Vec<&RtType> = key.iter().map(|&p| &t.fields[p].ty).collect();
        if !al_builtins::bookmark::url_shape_pinned(&shape) {
            return unsupported(
                "GetUrl bookmark of a primary key other than Code[10], Code[20], Code[50], Integer, Code[20] and Integer, or two Code[20] (not pinned)",
            );
        }
        let values: Vec<&Value> = key.iter().map(|&p| &r.fields[p]).collect();
        let (size, data) = al_builtins::bookmark::encode(table_id, &shape, &values).map_err(Signal::unsupported)?;
        let b64 = base64(&data)
            .replace('+', "%2b")
            .replace('/', "%2f")
            .replace('=', "%3d");
        Ok(Some(format!("bookmark={size}%3b{b64}")))
    }
}
