//! `GetUrl` for `ClientType::SOAP`, OData, ODataV4 and Api: the company and the object cells that metadata/session-system/
//! TGetUrl.al:481-559 and corpus:"SS UrlSvc Record Tests" do not pin. Assumption `geturl-client-forms` (corpus PR 2323,
//! the case "GU7586 Service Clients"):
//! - a company with no object is percent-encoded (`encode`; OData and ODataV4 double the apostrophe first) into `/WS/<company>/Services`
//!   or `/ODataV4/Company('<company>')`; measured characters: letters, digits, space and `. , & ' / + ( ) %` and `Ü`;
//! - Api with a company gives `/api//companies(<id>)` when the company exists (`Session::company_id_of`) and the empty text when it
//!   does not;
//! - an object (codeunit, query, table, page, report; a positive id) with the session company, or the empty company for a codeunit,
//!   with no record or a Record variable, UseFilters absent, false or true, gives the empty text; only OData and ODataV4 with the
//!   query of a fresh tenant's Web Service row (query 100) give the service address with the service name.
//!
//! Entries: `Session::service_company_address`, `Session::service_object_form`.

use super::{encode, member, service_row_type};
use crate::Session;
use crate::platform::seed::{ServiceRow, ServiceTable};
use al_builtins::assumptions::{Assumption, assume};
use al_builtins::native::{Signal, unsupported};
use al_builtins::value::Value;

/// Whether `c` is a measured character of a service company: letters, digits and space always; `.` with an object (pinned) and
/// `. , & ' / + ( ) %` and `Ü` without one (assumption `geturl-client-forms`).
pub(super) fn company_char_measured(c: char, with_object: bool) -> bool {
    c.is_ascii_alphanumeric()
        || c == ' '
        || if with_object {
            c == '.'
        } else {
            ".,&'/+()%Ü".contains(c)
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
        let beyond_pinned = company.chars().any(|c| !(c.is_ascii_alphanumeric() || c == ' '));
        if kind == "Api" && !company.is_empty() {
            let measured_missing = company.chars().any(|c| !c.is_ascii_alphanumeric());
            return self.api_company_address(company, arg_count, measured_missing);
        }
        if beyond_pinned {
            assume(Assumption::GetUrlClientForms);
        }
        let text = if kind == "SOAP" {
            company.to_string()
        } else {
            company.replace('\'', "''")
        };
        self.service_address(kind, &encode(&text)?, arg_count)
    }

    /// Api with a company: the company's id in `companies(...)`, the empty text for a company that does not exist
    /// (measured only with names that have a character beyond letters and digits, a space included; a plain-letter missing
    /// company keeps main's refusal until the probe cell of corpus PR 2323 measures it, it is not a measured rule that the
    /// result depends on the character class).
    fn api_company_address(
        &mut self,
        company: &str,
        arg_count: usize,
        measured_missing: bool,
    ) -> Result<Value, Signal> {
        match self.company_id_of(company)? {
            Some(id) => {
                let Value::Text(base) = self.service_address("Api", "", arg_count)? else {
                    return unsupported("GetUrl address of ClientType::Api");
                };
                assume(Assumption::GetUrlClientForms);
                let h: String = id.iter().map(|b| format!("{b:02x}")).collect();
                let guid = format!(
                    "{}-{}-{}-{}-{}",
                    &h[0..8],
                    &h[8..12],
                    &h[12..16],
                    &h[16..20],
                    &h[20..32]
                );
                Ok(Value::Text(format!("{}/companies({guid})", base.as_str()).into()))
            }
            None if measured_missing => {
                assume(Assumption::GetUrlClientForms);
                Ok(Value::Text("".into()))
            }
            None => unsupported(format!(
                "GetUrl(ClientType::Api; the call had {arg_count} arguments): a company that does not exist, of letters and digits only (not pinned)"
            )),
        }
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
        if !matches!(
            object.as_deref(),
            Some("Codeunit" | "Query" | "Table" | "Page" | "Report")
        ) {
            return Ok(None);
        }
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
            4 => Value::Text("".into()),
            5 | 6 => {
                let stored = matches!(args.get(4), Some(Value::Record(r)) if !r.borrow().temporary);
                let flag = matches!(args.get(5), None | Some(Value::Boolean(_)));
                if !stored || !flag {
                    return Ok(None);
                }
                // The probe measured a Card or List page over the record's table and the record's own table (Customer); another table
                // keeps main's refusal.
                let Some(Value::Record(rec)) = args.get(4) else {
                    return Ok(None);
                };
                let table = self.table(rec)?.object as usize;
                let related = match (object.as_deref(), id) {
                    (Some("Page"), id) => (self.engine.program.objects.heads().iter())
                        .position(|o| o.kind == al_ir::ObjKind::Page && o.id == Some(id as u32))
                        .is_some_and(|p| {
                            // Card and List pages are measured, an API page is not; the source table is read as the
                            // `SourceTable` property names it, for a page of the platform too.
                            let heads = self.engine.program.objects.heads();
                            let source = heads[p]
                                .properties
                                .iter()
                                .find(|(k, _)| k.eq_ignore_ascii_case("SourceTable"));
                            matches!(
                                self.engine.object_facts[p].page_type,
                                Some(al_ir::PageType::Card | al_ir::PageType::List)
                            ) && source.is_some_and(|(_, v)| {
                                v.trim().trim_matches('"').eq_ignore_ascii_case(&heads[table].name)
                            })
                        }),
                    (Some("Table"), id) => self.engine.program.objects.heads()[table].id == Some(id as u32),
                    (Some("Codeunit"), id) => self.object_declared(al_ir::ObjKind::Codeunit, id),
                    // A report or query of the platform is not a program object: its id is not checked (a record with a
                    // report or query id no object has is not measured).
                    (Some("Report" | "Query"), _) => true,
                    _ => false,
                };
                if !related {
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
