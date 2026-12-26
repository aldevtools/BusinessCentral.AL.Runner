//! `GetUrl` with a company, an object, a record and its filters, for `ClientType::Web`. Only what the corpus pins is built;
//! every other form is refused (ADR-042). The host part is the server address of the host: for Web the user's own input,
//! with no assumption mark (owner, 2026-11-04, al-runner issue 6924); the other client types mark what is not pinned
//! (`geturl-client-host-port` for Phone, Tablet and Desktop, `geturl-current-is-web` for Current with a company or a record). Under
//! `--no-client` Current follows the web-service session's client type, ODataV4 (`geturl/no_client.rs`). The query after it is pinned by:
//! - corpus:"LT P95 GetUrl Company"/GetUrl_Company_Variants and corpus:"LT GetUrl Shape"/GetUrl_Web_CurrentCompanyShape (company),
//! - corpus:"LT P95 GetUrl Objects"/GetUrl_Object_Types_Web, corpus:"LT P95 GetUrl Objects"/GetUrl_Object_Ids_Web and corpus:"LT GetUrl Shape"/GetUrl_Web_ObjectTypesAndIds, corpus:"LT GetUrl Shape"/GetUrl_Web_WithRecord (object type and id),
//! - corpus:"LT GUB GetUrl Bookmark Filter" (bookmark of the key, filter text, UseFilters), corpus:"LT P95 GetUrl Record", corpus:"LT P95 GetUrl Layout".
//!
//! The Default, Phone, Tablet and Desktop object forms the corpus does not pin yet are the arms of `get_url_default` and
//! `get_url_mobile` that mark assumption `geturl-client-forms`; the SOAP, OData, ODataV4 and Api cells are `service_forms.rs`.
//!
//! `GetUrl` for `ClientType::Web`, Default, Windows, Phone, Tablet, Desktop, Background, Management,
//! NAS, SOAP, OData, ODataV4 and Api with a company, an object, a record bookmark or filters
//! (ADR-042).

use crate::Session;
use crate::records::Rec;
use al_builtins::describe::Describe;
use al_builtins::native::{Signal, unsupported};
use al_builtins::value::{LibraryValue, RtType, Value};

mod address;
mod api_company;
mod base;
mod no_client;
mod object;
mod published;
mod record_part;
mod service_forms;

use al_builtins::assumptions::{Assumption, assume};
use base::{Base, Client};
use object::{Family, ObjectPart, assume_page_record_five_arguments, is_open_recordref, object_part};

impl Session {
    /// Whether the program declares an object of `kind` with id `id`.
    fn object_declared(&self, kind: al_ir::ObjKind, id: i32) -> bool {
        (self.engine.program.objects.heads().iter()).any(|o| o.kind == kind && o.id == Some(id as u32))
    }

    /// The object index of the object of `kind` with id `id` that the program compiled.
    fn compiled_object(&self, kind: al_ir::ObjKind, id: i32) -> Option<usize> {
        let program = &self.engine.program;
        (program.objects.heads().iter())
            .position(|o| o.kind == kind && o.id == Some(id as u32))
            .filter(|&p| !program.objects[p].uncompiled)
    }

    /// Whether the source table of page `page` (an object index) is the table of object index `table`.
    fn page_source_table_is(&self, page: usize, table: usize) -> bool {
        let o = &self.engine.program.objects[page];
        o.rec_slot.is_some_and(
            |s| matches!(o.globals.get(s).map(|g| &g.ty), Some(RtType::Record(t, _)) if *t as usize == table),
        )
    }
}

/// The Object Type ordinal of the Web Service and Tenant Web Service tables for an `ObjectType` member that a service can
/// publish: 5 Codeunit, 8 Page, 9 Query (`Session::web_service_row_names`).
fn service_row_type(object: Option<&str>) -> Option<i32> {
    match object {
        Some("Codeunit") => Some(5),
        Some("Page") => Some(8),
        Some("Query") => Some(9),
        _ => None,
    }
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
/// (corpus:"LT P95 GetUrl Company"/GetUrl_Company_Variants, corpus:"LT GUB GetUrl Bookmark Filter": filter_*, corpus:"LT T GetUrl Tests"/GetUrl_Web_CompanyCharacters
/// GetUrl_Web_CompanyCharacters and corpus:"LT T GetUrl Tests"/GetUrl_Web_FilterCharacters). The backtick and control characters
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

/// Whether a `GetUrl` record argument is a Record variable of a stored table (no RecordRef, not temporary): the state of the
/// probe's records for every cell of assumption `geturl-client-forms` that has a Record.
fn stored_record_var(v: Option<&Value>) -> bool {
    matches!(v, Some(Value::Record(r)) if !r.borrow().temporary)
}

/// The record argument of `GetUrl`: a Record or an open RecordRef.
fn record_arg(s: &crate::Session, v: Option<&Value>) -> Result<Rec, Signal> {
    match v {
        Some(Value::Record(r)) => {
            // The URL shows the copy's view: what gave a by-value copy that view counts here too.
            s.mark_view_assumptions(&r.borrow().view_assumptions);
            s.note_session_company_handed(r);
            // The URL holds the record's key.
            s.note_key_taken(r, false)?;
            Ok(r.clone())
        }
        Some(Value::Library(_, l)) => match &*l.borrow() {
            LibraryValue::RecordRef(r) => {
                s.by_value_view_handed(r, || "GetUrl with a RecordRef".into())?;
                Ok(r.clone())
            }
            // corpus:"LT P109 GetUrl"/P109_GetUrl_Overload3_ClosedRecordRef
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
    /// by corpus:"LT GetUrl Shape"/QA_GetUrl_Web_NoArgument_Whole (`default alone`) and corpus:"LT T GetUrl Tests"/GetUrl_ClientDefault
    /// (GetUrl_ClientDefault: a company with a space, the empty company, page 21, report 69367, a page with a record and
    /// UseFilters false). Any company the probes cover and a page with a record and UseFilters true are pinned for Default by
    /// corpus:"R7002 GetUrl Default Company" (corpus branch al-runtime-rs-staging-r6985). Every other form is refused.
    fn get_url_default(&mut self, base: &Base, args: &[Value], windows: bool) -> Result<Value, Signal> {
        let company = match args.get(1) {
            None => String::new(),
            Some(Value::Text(t)) | Some(Value::Code(t)) if !t.has_marker() => {
                let t = t.as_str();
                // Default percent-encodes the company as the Web form's `?company=` does: letters, digits, `.`, `-` and `_`
                // stay, a space and every other character probed is `%XX`, a non-ASCII letter its UTF-8 bytes (corpus branch
                // al-runtime-rs-staging-r6985, corpus:"R7002 GetUrl Default Company":
                // Default_CompanyNames_Punctuation, `cronus` 'CRONUS%20International%20Ltd./'). Windows is not probed beyond
                // letters, digits and space.
                // Windows: the corpus company `CRONUS International Ltd.` too (corpus:"LT P95 GetUrl Objects"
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
        // The empty company keeps both slashes (`BC//runreport?report=1`: cell `Report1_NoCompany` of
        // tests/al-language-https-geturl-shapes-a, corpus PR 2402; GetUrl_ClientDefault for http).
        let mut url = format!("/{company}/");
        if args.len() > 2 {
            // Step O: an object with a record that has no address (see `object::object_part` for the pins).
            if object_part(self, Family::Default { windows }, args)? == ObjectPart::NoAddress {
                return Ok(Value::Text("".into()));
            }
            let id = match args.get(3) {
                Some(Value::Integer(n)) if *n > 0 => *n,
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
                // With public base addresses: `runcodeunit?codeunit=<id>` and `runtable?table=<id>` for Default and Windows,
                // `runquery?query=<id>` and `runxmlport?xmlport=<id>` for Default (cell `Codeunit6_Default_To_Web` of
                // tests/al-language-https-geturl-shapes-a; corpus PR 2176 `Obj_*`).
                (Some(kind @ ("Codeunit" | "Table")), 4) if base.public() => {
                    let kind = kind.to_lowercase();
                    url.push_str(&format!("run{kind}?{kind}={id}"));
                }
                (Some(kind @ ("Query" | "XmlPort")), 4) if base.public() && !windows => {
                    let kind = kind.to_lowercase();
                    url.push_str(&format!("run{kind}?{kind}={id}"));
                }
                // 5 arguments (no UseFilters): the UseFilters false text, for a Record and a RecordRef (corpus PR 2098,
                // GetUrlPageRecordClients.al SixForms `record 5 args`, `recordref 5 args`, `record 5 = record false`).
                (Some("Page"), 6) | (Some("Page"), 5)
                    if match args.len() {
                        5 => matches!(args.get(4), Some(Value::Record(_))) || is_open_recordref(args.get(4)),
                        _ => matches!(args.get(5), Some(Value::Boolean(false))),
                    } =>
                {
                    let rec = record_arg(self, args.get(4))?;
                    url.push_str(&format!("runpage?page={id}"));
                    let part = self.url_record_part(&rec, false)?;
                    if args.len() == 5 {
                        assume_page_record_five_arguments();
                    }
                    if let Some(part) = part {
                        url.push('&');
                        url.push_str(&part);
                    }
                }
                // UseFilters true: nothing without a filter, else `&$filter=` and the encoded filter text of the Web form
                // (corpus:"R7002 GetUrl Default Company": Default_Cronus_PageRecord_UseFilters `record true no filter`, `record true
                // filter`, `empty company true filter`, `recordref true`). Windows the same, with a filter (corpus:"LT P95 GetUrl Objects"
                // GetUrl_DefaultClientTypeFunction_PageRecord_1, _2: a Record and a RecordRef, DefaultClientType() and
                // ClientType::Windows).
                (Some("Page"), 6) if matches!(args.get(5), Some(Value::Boolean(true))) => {
                    let rec = record_arg(self, args.get(4))?;
                    url.push_str(&format!("runpage?page={id}"));
                    if let Some(part) = self.url_record_part(&rec, true)? {
                        let Some(filter) = part.strip_prefix("filter=") else {
                            return unsupported("GetUrl(ClientType::Default) record part that is not a filter");
                        };
                        url.push_str("&$filter=");
                        url.push_str(filter);
                    }
                }
                // A query, a table and a codeunit on the http tier, also for an id no object has (assumption
                // `geturl-client-forms`, corpus PR 2323, "GU7586 Desktop Clients").
                (Some(kind @ ("Query" | "Codeunit" | "Table")), 4) if !base.public() => {
                    let kind = kind.to_lowercase();
                    url.push_str(&format!("run{kind}?{kind}={id}"));
                    assume(Assumption::GetUrlClientForms);
                }
                (kind, n) => return object::refuse_default_form(kind, n),
            }
        }
        Ok(base.with(&url))
    }
    /// `GetUrl(ClientType, Company, ObjectType, ObjectId, Record|RecordRef, UseFilters, Layout)`: `args` is the call's arguments.
    pub(crate) fn get_url(&mut self, args: &[Value]) -> Result<Value, Signal> {
        let public = self.host.public_base_urls.is_some();
        if public && self.no_client_test_session() {
            return unsupported(format!(
                "GetUrl with {} arguments on a service tier with public base addresses: a web-service session is not measured (not pinned)",
                args.len()
            ));
        }
        if let Some(empty) = self.closed_recordref_url(args) {
            return Ok(empty);
        }
        match member(args.first()).as_deref() {
            // Windows gives the same text as Default for every form corpus:"LT T GetUrl Tests" pins (GetUrl_ClientWindows,
            // corpus:"LT T GetUrl Tests"/GetUrl_ClientWindows, against GetUrl_ClientDefault, corpus:"LT T GetUrl Tests"/GetUrl_ClientDefault; also
            // corpus:"LT P109 GetUrl"/P109_GetUrl_Overload1_ClientTypes).
            Some(kind @ ("Default" | "Windows")) => {
                let windows = kind == "Windows";
                let base = self.url_base(Client::Win, kind)?;
                return self.get_url_default(&base, args, windows);
            }
            Some("Phone") | Some("Tablet") | Some("Desktop") => return self.get_url_mobile(args),
            // Background, Management and NAS have no address: the empty text, alone and with a company
            // (corpus:"LT P95 GetUrl CT Background"/GetUrl_Background, corpus:"LT P95 GetUrl CT Management"/GetUrl_Management, corpus:"LT P95 GetUrl CT NAS"/GetUrl_NAS, all with
            // CompanyName() or the empty company). With an object the value is not pinned (corpus:"LT P109 GetUrl"/P109_GetUrl_Overload1_ClientTypes_Errors pins
            // only that there is no error).
            Some("Background") | Some("Management") | Some("NAS") if public => {
                return unsupported(
                    "GetUrl(ClientType::Background, Management or NAS) on a service tier with public base addresses (not pinned)",
                );
            }
            Some("Background") | Some("Management") | Some("NAS") if args.len() <= 2 => {
                if let Some(company) = args.get(1) {
                    mobile_company(company)?;
                }
                return Ok(Value::Text("".into()));
            }
            Some("Web") => {}
            // In a test session Current answers as Web, alone and with a page (session-system/session/GetUrlShape.al:424,
            // 429, GU6924_Current_EqualsWhichForm). The other forms (a company, a record) are assumption `geturl-current-is-web`.
            // Under `--no-client` the test session is a web-service session: Current follows its client type; a published
            // object that `geturl/no_client.rs` does not serve keeps this path.
            Some("Current") => {
                if self.no_client_test_session()
                    && let Some(url) = self.get_url_current_no_client(args)?
                {
                    return Ok(url);
                }
                let pinned = args.len() == 1 || (args.len() == 4 && member(args.get(2)).as_deref() == Some("Page"));
                // With public base addresses Current is measured as Web for no address, a company, a page, report, codeunit or
                // table with or without a record (cells `Base_Current_To_Desktop`, `Company_Current_To_Desktop`, `Page21_`,
                // `Report1_`, `Codeunit6_Current_To_Desktop`, `Open_False_`, `Open_True_Current_To_Desktop` of
                // tests/al-language-https-geturl-shapes-a; corpus PR 2176 `Table18_Current_To_Desktop`). A query or an xmlport has no
                // Current cell and keeps the flag.
                let current_cells = public
                    && (args.len() <= 2
                        || matches!(
                            member(args.get(2)).as_deref(),
                            Some("Page" | "Report" | "Codeunit" | "Table")
                        ));
                if !pinned && !current_cells {
                    al_builtins::assumptions::assume(al_builtins::assumptions::Assumption::GetUrlCurrentIsWeb);
                }
            }
            Some(kind @ ("SOAP" | "OData" | "ODataV4" | "Api")) => {
                let kind = kind.to_string();
                let client = if kind == "SOAP" { Client::Soap } else { Client::OData };
                let base = self.url_base(client, &kind)?;
                return self.get_url_service(&base, &kind, args);
            }
            _ => {
                return unsupported(format!(
                    "GetUrl({}; the call had {} arguments): only ClientType::Web, Current, Default, Windows, Phone, Tablet, Desktop, SOAP, OData, ODataV4 and Api are built, and Background, Management and NAS without an object (the other forms are not pinned)",
                    args.first().describe(),
                    args.len()
                ));
            }
        }
        let base = self.url_base(Client::Web, "Web")?;
        Ok(match self.web_query(args)? {
            Some(query) => base.with_query(&query),
            None => base.none(),
        })
    }

    /// `GetUrl(ClientType::SOAP | OData | ODataV4 | Api, ...)`: the web address with the service port, then `/WS/Services`, `/ODataV4` or
    /// `/api/`; with a company `/WS/<company>/Services` or `/ODataV4/Company('<company>')`, the empty company as none;
    /// with an object or a record the empty text. Pinned by metadata/session-system/TGetUrl.al:481-559 on corpus master
    /// (TV_GetUrl_ClientSOAP, _ClientOData, _ClientODataV4, _ClientApi): the company `My Company`, page 21, report 69367,
    /// a page with a record and UseFilters false, a codeunit (SOAP, ODataV4) and a query (ODataV4). The other company and
    /// object cells are `service_forms.rs` (assumption `geturl-client-forms`). Refused: Api with a company that exists (the id
    /// in `companies(...)` is not pinned) and every cell neither file names.
    fn get_url_service(&mut self, base: &Base, kind: &str, args: &[Value]) -> Result<Value, Signal> {
        let public = base.public();
        let refuse = |why: &str| {
            unsupported(format!(
                "GetUrl(ClientType::{kind}; the call had {} arguments): {why} (not pinned)",
                args.len()
            ))
        };
        let company = match args.get(1) {
            None => String::new(),
            // `.` too with an object, whose answer is the empty text whatever the company: the corpus company
            // `CRONUS International Ltd.` is accepted for these client types (corpus:"LT P95 GetUrl CT Service", CompanyName()).
            Some(Value::Text(t)) | Some(Value::Code(t))
                if !t.has_marker()
                    && t.as_str()
                        .chars()
                        // With public base addresses `.` too without an object (the session company: corpus PR 2176
                        // `Co_Session_*`; cells `Session_Name_*_Trailing_Blanks` of tests/al-language-https-geturl-shapes-a).
                        .all(|c| match service_forms::company_char(c, args.len() > 2) {
                            Some(service_forms::CompanyChar::Pinned) => true,
                            Some(service_forms::CompanyChar::Assumed) => !public || c == '.',
                            None => false,
                        }) =>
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
            // (corpus:"LT P95 GetUrl Objects" GetUrl_ObjectIdZero_Record_1); so has a page with a record and UseFilters true, a page without an
            // id (CY_GetUrl_ServiceClients_UseFilters_And_TypeWithoutId) and an OData table (GetUrl_Object_Types_OtherClients
            // `odata_table`).
            // A Web Service or Tenant Web Service row for the object gives an address with the service name (`published.rs`).
            if let (Some(ty), Some(n)) = (service_row_type(object.as_deref()), id)
                && n > 0
                && self.web_service_row_names(ty, n)?
            {
                if let Some(answer) = self.published_service_form(base, kind, args, &company, ty, n)? {
                    return Ok(answer);
                }
                return unsupported(format!(
                    "GetUrl(ClientType::{kind}) of an object published as a web service: the address with its service name is not built"
                ));
            }
            let pinned = match (object.as_deref(), id, args.len()) {
                (Some("Page"), Some(n), 6) if n <= 0 => true,
                (_, Some(n), _) if n <= 0 => return refuse("an object id that is not positive"),
                // A page over the record's table or a codeunit, with a record or a RecordRef that is not temporary, and no
                // UseFilters: the empty text for every service type and company (corpus:"SS UrlSvc Record Tests"/ClientCases,
                // corpus:"SS UrlSvc Record Tests"/ClientCases, corpus:"SS UrlSvc Record Tests"/GetUrl_ODataV4_ObjectAndRecord and the three other client types).
                // With public base addresses a page with a Record or an open RecordRef (corpus PR 2176 `Rec_*`; cells
                // `SOAP recordref` of GetUrlShapesARecords.al and GetUrlShapesAPrefix.al, tests/al-language-https-geturl-shapes-a),
                // stored or temporary (a temporary Record, `RecordRef.Open(.., true)`: cells `Page21_*` and `Page22_*` of codeunit
                // 200108 in GetUrlShapesAServices.al, corpus PR 2402: the empty text as for a stored one).
                // A published page does not get here: the row check above answers it (geturl/published.rs) or refuses it.
                (Some("Page"), _, 5)
                    if public && (matches!(args.get(4), Some(Value::Record(_))) || is_open_recordref(args.get(4))) =>
                {
                    true
                }
                (Some("Page") | Some("Codeunit"), _, 5) => {
                    self.service_record_pinned(object.as_deref(), id, args.get(4))?
                }
                (Some("Page") | Some("Report"), _, 4) => true,
                (Some("Page"), None, 3) => kind == "SOAP",
                // With public base addresses: a codeunit for the four service types, a query for OData, an xmlport for SOAP
                // (corpus PR 2176 `Obj_*`; cells `Codeunit6_SOAP_To_Api` of tests/al-language-https-geturl-shapes-a).
                (Some("Codeunit"), _, 4) => kind == "SOAP" || kind == "ODataV4" || public,
                (Some("Query"), _, 4) => kind == "ODataV4" || (public && kind == "OData"),
                (Some("XmlPort"), _, 4) => public && kind == "SOAP",
                (Some("Table"), _, 4) => kind == "OData",
                (Some("Page"), _, 6) => matches!(args.get(5), Some(Value::Boolean(_))),
                _ => false,
            };
            if !pinned {
                // Not published here (the branch above returned), so only the unpublished cells apply.
                if let Some(answer) = self.service_object_form(base, args, &company)? {
                    return Ok(answer);
                }
                return refuse("this object type or argument list");
            }
            if args.len() > 4 {
                record_arg(self, args.get(4))?;
            }
            return Ok(base.none());
        }
        self.service_company_address(base, kind, &company, args.len())
    }
}

/// The address of service type `kind` with no object: `base`, then `/WS/Services`, `/ODataV4` or `/api/`; with `company`
/// (already encoded; empty for none) `/WS/<company>/Services` or `/ODataV4/Company('<company>')` (the pins of
/// `get_url_service`). `arg_count` is the call's, for a refusal.
fn service_address(base: &Base, kind: &str, company: &str, arg_count: usize) -> Result<Value, Signal> {
    let refuse = |why: &str| {
        unsupported(format!(
            "GetUrl(ClientType::{kind}; the call had {arg_count} arguments): {why} (not pinned)"
        ))
    };
    let url = match (kind, company.is_empty()) {
        ("SOAP", true) => "/WS/Services".to_string(),
        ("SOAP", false) => format!("/WS/{company}/Services"),
        ("Api", true) => "/api/".to_string(),
        ("Api", false) => return refuse("a company (the id in companies(...) is not pinned)"),
        _ => odata_root(company),
    };
    Ok(base.with(&url))
}

/// `/ODataV4/Company('<company>')` for a company as the address writes it, without the company part for none.
fn odata_root(company: &str) -> String {
    match company.is_empty() {
        true => "/ODataV4".to_string(),
        false => format!("/ODataV4/Company('{company}')"),
    }
}

impl Session {
    /// `GetUrl(ClientType::Phone | Tablet | Desktop, ...)`: the scheme `ms-dynamicsnav`, the web address after `http://`
    /// without a trailing slash, then the query of the web form directly after it (no `/` before the `?`). Pinned by
    /// metadata/session-system/TGetUrl.al:248-255, 263-270, 278-285 (alone, a company, the empty company, page 21, report
    /// 69367, a page with a record and UseFilters false), lt-system-database-members/GetUrlCtMain.al:111-115, 153-157,
    /// 195-199 (CompanyName()) and corpus:"LT P109 GetUrl"/P109_GetUrl_Overload1_ClientTypes (a company and page 99999). Every other form
    /// is refused.
    fn get_url_mobile(&mut self, args: &[Value]) -> Result<Value, Signal> {
        // Tablet, page 0 with a record and UseFilters true: no address (corpus:"LT P95 GetUrl Objects" GetUrl_ObjectIdZero_Record_2
        // `tablet_page0_true`, corpus PR 1248). Phone and Desktop are not probed with it.
        if member(args.first()).as_deref() == Some("Tablet")
            && object_part(self, Family::Tablet, args)? == ObjectPart::NoAddress
        {
            return Ok(Value::Text("".into()));
        }
        let client = member(args.first()).unwrap_or_default();
        let base = self.url_base(Client::Mobile, &client)?;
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
        // With public base addresses, every form the Web address is measured in there: a page, report, codeunit or table,
        // and a page with a record in the 5-argument form or with UseFilters (corpus PR 2176 `Obj_*`, `Rec_*`; cells
        // `Codeunit6_Current_To_Desktop` and the `Tablet` rows of GetUrlShapesARecords.al, tests/al-language-https-geturl-shapes-a).
        let positive_id = matches!(args.get(3), Some(Value::Integer(n)) if *n > 0);
        let kind = member(args.get(2));
        let public_form = base.public()
            && positive_id
            && match (kind.as_deref(), args.len()) {
                (Some("Page" | "Report" | "Codeunit" | "Table"), 4) | (Some("Page"), 5) => true,
                (Some("Page"), 6) => matches!(args.get(5), Some(Value::Boolean(_))),
                _ => false,
            };
        // The cells of assumption `geturl-client-forms` (corpus PR 2323, "GU7586 Desktop Clients"; corpus PR 2540,
        // "GU7586 Record Cells"), on the http tier only: a query, table or codeunit with a positive
        // id, and any of the five object types with a Record variable of a stored table. `web_query` writes them.
        let probed_form = !base.public()
            && positive_id
            && match (kind.as_deref(), args.len()) {
                (Some("Query" | "Table" | "Codeunit"), 4) => true,
                (Some("Page" | "Report" | "Query" | "Table" | "Codeunit"), 5 | 6) => {
                    stored_record_var(args.get(4)) && matches!(args.get(5), None | Some(Value::Boolean(_)))
                }
                _ => false,
            };
        if !pinned_form && !public_form && !probed_form {
            return unsupported(format!(
                "GetUrl({}; the call had {} arguments): for Phone, Tablet and Desktop only a company, a page or report with a positive id, and a page with a record and UseFilters false are pinned",
                args.first().describe(),
                args.len()
            ));
        }
        let query = self.web_query(args)?;
        if probed_form && !pinned_form {
            assume(Assumption::GetUrlClientForms);
        }
        Ok(match query {
            Some(query) => base.with_query(&query),
            None => base.none(),
        })
    }

    /// The query parts of the `ClientType::Web` form, which Tablet, Phone and Desktop share; `None`: the call has no address
    /// (the empty text).
    fn web_query(&mut self, args: &[Value]) -> Result<Option<Vec<String>>, Signal> {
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
                // An object type without an id has no address (corpus:"LT P95 GetUrl Objects" CY_GetUrl_ServiceClients_UseFilters_And_TypeWithoutId
                // `web_page_no_id`, `web_report_no_id`).
                None if args.len() == 3 && matches!(kind.as_deref(), Some("Page" | "Report")) => {
                    return Ok(None);
                }
                other => return unsupported(format!("GetUrl with object id {}", other.describe())),
            };
            // Step O: an object with a record that has no address (see `object::object_part` for the pins).
            if args.len() > 4 && object_part(self, Family::Web, args)? == ObjectPart::NoAddress {
                return Ok(None);
            }
            let key = match kind.as_deref() {
                Some("Page") => "page",
                Some("Report") => "report",
                Some("Table") => "table",
                Some("Query") => "query",
                // codeunits and XMLports have no web client address (corpus:"LT P95 GetUrl Objects"/GetUrl_Object_Types_Web); a codeunit with a record
                // and UseFilters false neither (corpus:"LT T GetUrl Tests"/GetUrl_Web_ReportQueryCodeunitWithRecord).
                Some("Codeunit") | Some("XMLport") | Some("XmlPort") if args.len() == 4 => {
                    return Ok(None);
                }
                other => {
                    return unsupported(format!(
                        "GetUrl of object type {} with a record (only Page and Table are pinned; Report and Query pin only \"no query part\")",
                        other.unwrap_or("?")
                    ));
                }
            };
            // An id of zero or less has no address (corpus:"LT P95 GetUrl Objects"/GetUrl_Object_Ids_Web).
            if id <= 0 && args.len() == 4 {
                return Ok(None);
            }
            if args.len() > 4 {
                // Here the object is a page with a positive id, or a report or a query whose form step O did not measure.
                let rec = record_arg(self, args.get(4))?;
                if key != "page" {
                    return unsupported(format!(
                        "GetUrl of a {key} with a record: only \"no query part\" is pinned, not the value"
                    ));
                }
                let use_filters = match args.get(5) {
                    None => false,
                    Some(Value::Boolean(b)) => *b,
                    other => return unsupported(format!("GetUrl with UseFilters {}", other.describe())),
                };
                // The layout name changes nothing, for a name that does not exist and for the empty text
                // (corpus:"LT P95 GetUrl Layout"/GetUrl_Record_Layout).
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
                    return Ok(None);
                }
                query.push(format!("{key}={id}"));
            }
        }
        Ok(Some(query))
    }

    /// Whether the record argument `v` of a five-argument service form is a pinned shape (corpus:"SS UrlSvc Record Tests":
    /// 166-182): a stored Record with a codeunit the app compiled (corpus:"SS UrlSvc Record Tests"/ClientCases), or a stored Record or open RecordRef with a
    /// List page whose source table is the record's table (page "SS UrlSvc List", corpus:page:"SS UrlSvc List", corpus:"SS UrlSvc Record Tests"/ClientCases). A
    /// codeunit with a RecordRef is not measured and refuses. A RecordRef that is not open is
    /// refused: its error is pinned for ClientType::Web only (corpus:"LT P109 GetUrl"/TryClosed, corpus:"LT P109 GetUrl"/P109_GetUrl_Overload3_ClosedRecordRef).
    fn service_record_pinned(
        &mut self,
        object: Option<&str>,
        id: Option<i32>,
        v: Option<&Value>,
    ) -> Result<bool, Signal> {
        let ref_not_open = matches!(v, Some(Value::Library(..))) && !is_open_recordref(v);
        if ref_not_open {
            return unsupported(
                "GetUrl of a service client type with a RecordRef that is not open (its error is pinned for ClientType::Web only)",
            );
        }
        let rec = record_arg(self, v)?;
        let stored = !rec.borrow().temporary;
        let table = self.table(&rec)?.object as usize;
        let compiled = |kind: al_ir::ObjKind| id.and_then(|n| self.compiled_object(kind, n));
        if object == Some("Codeunit") {
            // The codeunit is measured with a Record only (corpus:"SS UrlSvc Record Tests"/ClientCases); a RecordRef refuses.
            let is_record = matches!(v, Some(Value::Record(..)));
            return Ok(is_record && stored && compiled(al_ir::ObjKind::Codeunit).is_some());
        }
        let list_page = compiled(al_ir::ObjKind::Page)
            .filter(|&p| self.engine.object_facts[p].page_type == Some(al_ir::PageType::List));
        Ok(stored && list_page.is_some_and(|p| self.page_source_table_is(p, table)))
    }
}
