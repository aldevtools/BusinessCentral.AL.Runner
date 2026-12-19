//! `GetUrl` for `ClientType::SOAP`, OData, ODataV4 and Api: the company and the object cells that metadata/session-system/
//! TGetUrl.al:481-559 and corpus:"SS UrlSvc Record Tests" do not pin. Assumption `geturl-client-forms` (corpus PR 2323,
//! the case "GU7586 Service Clients"):
//! - a company with no object is percent-encoded (`encode`; OData and ODataV4 double the apostrophe first) into `/WS/<company>/Services`
//!   or `/ODataV4/Company('<company>')`; measured characters: letters, digits, space and `. , & ' / + ( ) %` and `Ü`;
//! - Api with a company that does not exist (`Session::company_exists`; a name of letters, digits, space or any measured character)
//!   gives the empty text; with a company that exists it keeps main's refusal (`service_address`): the probe masks the id in
//!   `companies(<id>)`, and corpus:TV_GetUrl_ClientApi says it is not the company's SystemId;
//! - an object (codeunit, query, table, page, report; a positive id) with the session company, or the empty company for a codeunit,
//!   with no record or a Record variable, UseFilters absent, false or true, gives the empty text; only OData and ODataV4 with the
//!   query of a fresh tenant's Web Service row (query 100) give the service address with the service name. The probe's ids are
//!   those of objects that exist: a codeunit, query or table without a record needs an id the program declares, and a record
//!   cell needs `Session::record_cell_object`.
//!
//! Entries: `Session::service_company_address`, `Session::service_object_form`.

use super::no_client::object_kind;
use super::{encode, member, service_row_type};
use crate::Session;
use crate::platform::seed::{ServiceRow, ServiceTable};
use al_builtins::assumptions::{Assumption, assume};
use al_builtins::native::Signal;
use al_builtins::value::Value;
use al_ir::ObjKind;

/// How a character of a service company is known.
#[derive(PartialEq)]
pub(super) enum CompanyChar {
    /// Letters, digits and space always, `.` with an object: pinned by the corpus.
    Pinned,
    /// `.` without an object, `, & ' / + ( ) %` and `Ü`: measured only by the probe (assumption `geturl-client-forms`).
    Assumed,
}

/// The class of `c` in a service company, `None` for a character no probe measured (the call is refused).
pub(super) fn company_char(c: char, with_object: bool) -> Option<CompanyChar> {
    if c.is_ascii_alphanumeric() || c == ' ' || (with_object && c == '.') {
        Some(CompanyChar::Pinned)
    } else if !with_object && ".,&'/+()%Ü".contains(c) {
        Some(CompanyChar::Assumed)
    } else {
        None
    }
}

impl Session {
    /// The address of service type `kind` for a company with no object (`company` raw, empty for none).
    pub(super) fn service_company_address(
        &mut self,
        kind: &str,
        company: &str,
        arg_count: usize,
    ) -> Result<Value, Signal> {
        // Api names a company that does not exist by the empty text, whatever its characters (the probe's missing companies of
        // letters, letters and digits, spaces, a space alone, and each measured character); one that exists keeps the refusal of
        // `service_address`.
        if kind == "Api" && !company.is_empty() && !self.company_exists(company)? {
            assume(Assumption::GetUrlClientForms);
            return Ok(Value::Text("".into()));
        }
        let text = if kind == "SOAP" {
            company.to_string()
        } else {
            company.replace('\'', "''")
        };
        let address = self.service_address(kind, &encode(&text)?, arg_count)?;
        if company
            .chars()
            .any(|c| company_char(c, false) == Some(CompanyChar::Assumed))
        {
            assume(Assumption::GetUrlClientForms);
        }
        Ok(address)
    }

    /// The answer of a call with an object that the pinned cells of `get_url_service` do not serve, or `None` (refused).
    /// `published`: a Web Service or Tenant Web Service row names the object; only the Web Service row of a fresh tenant for a query
    /// is measured (query 100: the empty text for SOAP and Api, the service address for OData and ODataV4, the empty text with a record).
    pub(super) fn service_object_form(
        &mut self,
        kind: &str,
        args: &[Value],
        company: &str,
        published: bool,
    ) -> Result<Option<Value>, Signal> {
        let object = member(args.get(2));
        let id = match args.get(3) {
            Some(Value::Integer(n)) if *n > 0 => *n,
            _ => return Ok(None),
        };
        let obj_kind = match object_kind(object.as_deref()) {
            Some(k @ (ObjKind::Codeunit | ObjKind::Query | ObjKind::Table | ObjKind::Page | ObjKind::Report)) => k,
            _ => return Ok(None),
        };
        let own = company == &*self.cx.company;
        let measured_company = own || (company.is_empty() && object.as_deref() == Some("Codeunit") && args.len() == 4);
        if !measured_company {
            return Ok(None);
        }
        let service_name = match (published, service_row_type(object.as_deref())) {
            (false, _) => None,
            (true, Some(ty @ 9)) => {
                let web = self.service_table_row(ServiceTable::WebService, ty, id)?;
                let tenant = self.service_table_row(ServiceTable::TenantWebService, ty, id)?;
                match (web, tenant) {
                    (ServiceRow::Plain { name, seeded: true }, ServiceRow::None)
                        if !name.is_empty() && name.chars().all(|c| c.is_ascii_alphanumeric()) =>
                    {
                        Some(name)
                    }
                    _ => return Ok(None),
                }
            }
            (true, _) => return Ok(None),
        };
        let odata = matches!(kind, "OData" | "ODataV4");
        let answer = match args.len() {
            4 if odata && object.as_deref() == Some("Query") => {
                // An unpublished query is not measured for OData (ODataV4 is pinned by the caller).
                let Some(name) = service_name else { return Ok(None) };
                let base = self.service_address(kind, &encode(&company.replace('\'', "''"))?, 4)?;
                let Value::Text(base) = base else { return Ok(None) };
                Value::Text(format!("{}/{name}", base.as_str()).into())
            }
            // The probe's codeunit, query and table exist; an id no object has is not measured (page and report of any id are
            // pinned by the caller).
            4 if self.object_declared(obj_kind, id) => Value::Text("".into()),
            5 | 6 => {
                let stored = matches!(args.get(4), Some(Value::Record(r)) if !r.borrow().temporary);
                let flag = matches!(args.get(5), None | Some(Value::Boolean(_)));
                let Some(Value::Record(rec)) = args.get(4) else {
                    return Ok(None);
                };
                if !stored || !flag || !self.record_cell_object(object.as_deref().unwrap_or_default(), id, rec)? {
                    return Ok(None);
                }
                Value::Text("".into())
            }
            _ => return Ok(None),
        };
        assume(Assumption::GetUrlClientForms);
        Ok(Some(answer))
    }
}
