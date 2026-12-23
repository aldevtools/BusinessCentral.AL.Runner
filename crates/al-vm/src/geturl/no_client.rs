//! `GetUrl(ClientType::Current, ...)` in the test session under `--no-client` (al-runner issue 9707). ClientType::Current is the
//! client type of the session (corpus:"LT GetUrl Shape"/GU6924_Current_EqualsWhichForm); that session is a web-service session whose
//! client type has one owner, `Session::no_client_client_type` (ODataV4, `clientless.rs`). Measured in a web-service action
//! and in a test method, Current gives what ODataV4 gives, the same on each of the three majors: the probe app
//! tests/al-language-webservice-geturl of corpus PR 1718 (WsGetUrlCurrentTests.al, one assert per cell) and the reporter of the
//! issue. Assumption `no-client-current-is-odata`: its text names every served shape with its cell; each other shape is refused.
//! A published object decides the answer: the gate reads the apps' WebServices.xml rows (`AppInfo::web_services`, read at load
//! by `al_deps::load::web_services_xml`) and the Web Service and Tenant Web Service rows of the store (`platform/seed.rs`).
//! Entry point: `Session::get_url_current_no_client`.

use super::{encode, member, record_arg, service_row_type};
use crate::Session;
use crate::platform::seed::{ServiceRow, ServiceTable};
use al_builtins::describe::Describe;
use al_builtins::native::{Signal, unsupported};
use al_builtins::value::{LibraryValue, Value};
use al_ir::ObjKind;
use al_ir::WebServicesXml;

/// Whether `company` is of the measured characters: ASCII letters and digits, space and `.&/'é%` (cells company_current
/// `CRONUS International Ltd.`, company_mycompany `My Company`, company_chars `A&B/C''D é`, company_2 `Company 2`,
/// company_percent `A%B`).
fn company_measured(company: &str) -> bool {
    company
        .chars()
        .all(|c| c.is_ascii_alphanumeric() || " .&/'é%".contains(c))
}

/// What the call gives: the ODataV4 address, the empty text, the address of a published service (its name after it), or, for
/// a published object in a form no cell measured, what it gives without the option (`Session::get_url`, `None`).
enum Answer {
    Address,
    Empty,
    Service(String),
    Main,
}

/// What the apps' WebServices.xml say about one object: no row names it, one row of the measured form names it (its Service
/// Name), or anything else (more rows, another form, a file the runner cannot read).
enum Xml {
    None,
    Measured(String),
    Other,
}

/// Whether a service name is of the measured characters: ASCII letters and digits (cells page_published `LTWSUPublishedCard`,
/// ms_query `TopCustomerOverview`).
fn service_name_measured(name: &str) -> bool {
    !name.is_empty() && name.chars().all(|c| c.is_ascii_alphanumeric())
}

/// The object kind of an `ObjectType` member the probe measured with CompanyName(): page, report, query, table, codeunit and
/// xmlport (cells page to xmlport).
pub(super) fn object_kind(object: Option<&str>) -> Option<ObjKind> {
    match object {
        Some("Page") => Some(ObjKind::Page),
        Some("Report") => Some(ObjKind::Report),
        Some("Query") => Some(ObjKind::Query),
        Some("Table") => Some(ObjKind::Table),
        Some("Codeunit") => Some(ObjKind::Codeunit),
        Some("XmlPort") => Some(ObjKind::XmlPort),
        _ => None,
    }
}

impl Session {
    /// `GetUrl(ClientType::Current, ...)` in the test session under `--no-client`: what ODataV4 gives in a web-service session,
    /// cell by cell of the probe (the comments name each served cell), or `None` to keep the path without the option. The
    /// checks come first, so a refused or kept call is not marked; the owner of the client type marks a served one.
    pub(super) fn get_url_current_no_client(&mut self, args: &[Value]) -> Result<Option<Value>, Signal> {
        let refuse = |why: &str| -> Result<Option<Value>, Signal> {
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
        let answer = match args.len() {
            1 | 2 if company_measured(&company) => Answer::Address,
            1 | 2 => return refuse("a company of other characters than letters, digits, space and .&/'é%"),
            3 | 4 => match self.current_object_cell(&company, args)? {
                Ok(answer) => answer,
                Err(why) => return refuse(why),
            },
            5 | 6 => match self.current_record_cell(&company, args)? {
                Ok(()) => Answer::Empty,
                Err(why) => return refuse(why),
            },
            _ => return refuse("this argument list"),
        };
        // A served call reads (and so marks) the client type; a kept one returns unmarked.
        let address = |session: &Self| {
            let kind = session.no_client_client_type();
            let client = if kind == "SOAP" {
                super::Client::Soap
            } else {
                super::Client::OData
            };
            let base = session.url_base(client, kind)?;
            super::service_address(&base, kind, &encode(&company.replace('\'', "''"))?, args.len())
        };
        Ok(Some(match answer {
            Answer::Main => return Ok(None),
            Answer::Address => address(self)?,
            Answer::Empty => {
                self.no_client_client_type();
                Value::Text("".into())
            }
            Answer::Service(name) => match address(self)? {
                Value::Text(base) => Value::Text(format!("{}/{name}", base.as_str()).into()),
                other => return unsupported(format!("GetUrl address {}", other.describe())),
            },
        }))
    }

    /// Which company of a three- or four-argument call is a measured one: the session's own (`CompanyName()`), the empty text,
    /// or the second company of the CRONUS database, `My Company` (cells other_company_*).
    fn company_class(&self, company: &str) -> bool {
        company.is_empty() || company == &*self.cx.company || company == "My Company"
    }

    /// The answer of a three- or four-argument call (an object, no record), or why it is not a measured cell.
    fn current_object_cell(&self, company: &str, args: &[Value]) -> Result<Result<Answer, &'static str>, Signal> {
        let object = member(args.get(2));
        let Some(kind) = object_kind(object.as_deref()) else {
            return Ok(Err("this object type"));
        };
        let id = match args.get(3) {
            Some(Value::Integer(n)) => Some(*n),
            None => None,
            Some(_) => return Ok(Err("an object id that is no Integer")),
        };
        if !self.company_class(company) {
            return Ok(Err(
                "a company other than CompanyName(), the empty text or My Company with an object",
            ));
        }
        // A page of any id (declared, undeclared, zero, below zero, or none) and any other kind with the id of an object the
        // program has (the app's own or a dependency's) give the empty text, except an object a service row publishes.
        let measured = match (kind, id) {
            (ObjKind::Page, _) => true,
            (_, Some(n)) => n > 0 && self.object_declared(kind, n),
            (_, None) => false,
        };
        if !measured {
            return Ok(Err("this object type or id"));
        }
        let (Some(ty), Some(n)) = (service_row_type(object.as_deref()), id) else {
            return Ok(Ok(Answer::Empty));
        };
        let xml = self.web_services_xml_row(kind, n);
        let web = self.service_table_row(ServiceTable::WebService, ty, n)?;
        let tenant = self.service_table_row(ServiceTable::TenantWebService, ty, n)?;
        let own = company == &*self.cx.company;
        use ServiceRow::{None as No, Plain};
        Ok(Ok(match (kind, xml, web, tenant) {
            (_, Xml::None, No, No) => Answer::Empty,
            // A page an app's WebServices.xml publishes as a Tenant Web Service (cell page_published, with CompanyName(), the
            // empty text and `My Company`): the service address.
            (ObjKind::Page, Xml::Measured(name), No, No) if service_name_measured(&name) => Answer::Service(name),
            // A codeunit the Web Service row of a fresh tenant names (cells codeunit_web_service_row with CompanyName(),
            // service_row_codeunit_1801_* with the empty text and `My Company`): the empty text.
            (ObjKind::Codeunit, Xml::None, Plain { seeded: true, .. }, No) => Answer::Empty,
            // With CompanyName(): a codeunit an app's WebServices.xml publishes (cell codeunit_published) or that a Tenant Web
            // Service row names (cell codeunit_row_inserted, a row a program inserted): the empty text.
            (ObjKind::Codeunit, Xml::Measured(_), No, No) | (ObjKind::Codeunit, Xml::None, No, Plain { .. }) if own => {
                Answer::Empty
            }
            // A page or query the Web Service row of a fresh tenant names (cells page_web_service_row and ms_query with
            // CompanyName(), service_row_page_1314_* and service_row_query_100_* with the empty text and `My Company`): the
            // service address.
            (ObjKind::Page | ObjKind::Query, Xml::None, Plain { name, seeded: true }, No)
                if service_name_measured(&name) =>
            {
                Answer::Service(name)
            }
            // With CompanyName(): a page a Tenant Web Service row names (cell page_row_inserted, a row a program inserted):
            // the service address.
            (ObjKind::Page, Xml::None, No, Plain { name, .. }) if own && service_name_measured(&name) => {
                Answer::Service(name)
            }
            // Any other published object (a form, row or company no cell measured): the path without the option.
            _ => Answer::Main,
        }))
    }

    /// The row of the apps' WebServices.xml that names the object of `kind` and `id` ([`Xml`]).
    fn web_services_xml_row(&self, kind: ObjKind, id: i32) -> Xml {
        let mut found = Vec::new();
        for app in &self.engine.program.apps {
            match &app.web_services {
                WebServicesXml::None => {}
                WebServicesXml::Unread(_) => return Xml::Other,
                WebServicesXml::Rows(rows) => found.extend(rows.iter().filter(|r| {
                    let named = match r.object_type.to_ascii_lowercase().as_str() {
                        "page" => Some(ObjKind::Page),
                        "query" => Some(ObjKind::Query),
                        "codeunit" => Some(ObjKind::Codeunit),
                        _ => None,
                    };
                    named == Some(kind) && r.object_id.trim().parse() == Ok(id)
                })),
            }
        }
        match &found[..] {
            [] => Xml::None,
            // The rows the probe's WebServices.xml has (tests/al-language-webservice-geturl/WebServices.xml): a
            // TenantWebService element, ObjectType `Page` or `CodeUnit`, the id in digits, Published `true`.
            [r] if r.tenant
                && r.published == "true"
                && r.object_id == id.to_string()
                && matches!(
                    (kind, r.object_type.as_str()),
                    (ObjKind::Page, "Page") | (ObjKind::Codeunit, "CodeUnit")
                ) =>
            {
                Xml::Measured(r.service_name.clone())
            }
            _ => Xml::Other,
        }
    }

    /// Whether a WebServices.xml of an app, or a row of the Web Service or Tenant Web Service table, names page `id`.
    fn page_published(&self, id: i32) -> Result<bool, Signal> {
        let ty = service_row_type(Some("Page")).unwrap_or(8);
        Ok(!matches!(self.web_services_xml_row(ObjKind::Page, id), Xml::None) || self.web_service_row_names(ty, id)?)
    }

    /// Why the record of a five- or six-argument call is not a measured cell, or `Ok` when it is (cells page_record,
    /// page_record_usefilters_*, page_recordref, page_list_record, rec_*): CompanyName(); a page of id zero, or a compiled page
    /// over the record's table (Card or List) that no WebServices.xml row and no Web Service or Tenant Web Service row names
    /// (rec_published, a published page with a record, is measured but not built); a Record (UseFilters absent,
    /// false or true) or an open RecordRef (UseFilters absent, false or true), in any state of its row, filters and
    /// temporariness: the empty text.
    fn current_record_cell(&mut self, company: &str, args: &[Value]) -> Result<Result<(), &'static str>, Signal> {
        if company.is_empty() || company != &*self.cx.company {
            return Ok(Err("a company other than CompanyName() with a record"));
        }
        let rec = match (args.get(4), args.get(5)) {
            (Some(Value::Record(r)), None | Some(Value::Boolean(_))) => r.clone(),
            (v @ Some(Value::Library(_, l)), None | Some(Value::Boolean(_)))
                if matches!(&*l.borrow(), LibraryValue::RecordRef(_)) =>
            {
                record_arg(self, v)?
            }
            _ => return Ok(Err("this argument list")),
        };
        let table = self.table(&rec)?;
        let page_id = match (member(args.get(2)).as_deref(), args.get(3)) {
            (Some("Page"), Some(Value::Integer(n))) if *n >= 0 => *n,
            _ => return Ok(Err("this object with a record")),
        };
        if page_id == 0 {
            return Ok(Ok(()));
        }
        let over_table = self
            .compiled_object(ObjKind::Page, page_id)
            .is_some_and(|p| self.page_source_table_is(p, table.object as usize));
        if !over_table {
            return Ok(Err("this page with a record"));
        }
        if self.page_published(page_id)? {
            return Ok(Err("a page published as a web service with a record"));
        }
        Ok(Ok(()))
    }
}
