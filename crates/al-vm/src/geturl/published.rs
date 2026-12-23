//! `GetUrl` for `ClientType::SOAP`, OData, ODataV4 and Api of an object that a Web Service or Tenant Web Service row names.
//! Server-address tiers only. Assumption `geturl-published-service` (corpus PR 2593, "OC Ws Url Tests"): a published Tenant
//! Web Service row of an object of the program, and a fresh tenant's Web Service row of a page or codeunit. A fresh tenant's
//! query rows stay under `geturl-client-forms` (corpus PR 2540, "GU7586 Seeded Queries"). The record forms of a published
//! page are pinned (session-system/session/GetUrlServiceClientRecord.al:297-327).
//!
//! Entry: `Session::published_service_form`.

use super::base::Base;
use super::{encode, member, stored_record_var};
use crate::Session;
use crate::platform::seed::ServiceTable;
use al_builtins::assumptions::{Assumption, assume};
use al_builtins::native::Signal;
use al_builtins::value::RtType;
use al_builtins::value::Value;
use al_ir::ObjKind;

/// The Object Type ordinals of the two tables.
const CODEUNIT: i32 = 5;
const PAGE: i32 = 8;
const QUERY: i32 = 9;

/// What the rows that name an object make of it.
enum Service {
    /// A fresh tenant's Web Service row, and no Tenant Web Service row.
    Seeded(String),
    /// Exactly one published Tenant Web Service row, and no Web Service row.
    Tenant(String),
    /// Tenant Web Service rows, none published.
    Unpublished,
}

/// The company argument.
#[derive(Clone, Copy, PartialEq)]
enum Company {
    Own,
    Empty,
    /// A name no company has.
    Unknown,
}

/// The service name as the address writes it: blanks, `-` and `.` as `_`, `&` as `_x0026_` (GetUrlPublishedOwnObject
/// `ServiceName_Characters`, `OC a_b-c.d &e`). `None` for any other character and for a name that does not start with a letter.
fn url_name(name: &str) -> Option<String> {
    if !name.starts_with(|c: char| c.is_ascii_alphabetic()) {
        return None;
    }
    let mut out = String::new();
    for c in name.chars() {
        match c {
            ' ' | '-' | '.' | '_' => out.push('_'),
            '&' => out.push_str("_x0026_"),
            c if c.is_ascii_alphanumeric() => out.push(c),
            _ => return None,
        }
    }
    Some(out)
}

impl Session {
    /// The answer for the object `id` of Object Type `ty` that a row names, or `None` (refused: two published rows, a row
    /// with another column set, a Web Service row a fresh tenant does not have, and every unmeasured company or argument).
    pub(super) fn published_service_form(
        &mut self,
        base: &Base,
        kind: &str,
        args: &[Value],
        company: &str,
        ty: i32,
        id: i32,
    ) -> Result<Option<Value>, Signal> {
        if base.public() {
            return Ok(None);
        }
        let Some(service) = self.named_service(ty, id)? else {
            return Ok(None);
        };
        let company = if company == &*self.cx.company {
            (Company::Own, company)
        } else if company.is_empty() {
            (Company::Empty, company)
        } else if !self.company_exists(company)? {
            (Company::Unknown, company)
        } else {
            return Ok(None);
        };
        match args.len() {
            4 => self.published_no_record(base, kind, company, ty, service),
            5 | 6 => self.published_record(base, kind, args, company, ty, id, service),
            _ => Ok(None),
        }
    }

    /// The one rule that picks the service of an object from its rows.
    fn named_service(&self, ty: i32, id: i32) -> Result<Option<Service>, Signal> {
        let web = self.service_rows(ServiceTable::WebService, ty, id)?;
        let mut tenant = self.service_rows(ServiceTable::TenantWebService, ty, id)?;
        if web.iter().chain(&tenant).any(|r| !r.blank_else) {
            return Ok(None);
        }
        if !web.is_empty() {
            let seeded = tenant.is_empty()
                && web.len() == 1
                && web[0].published
                && web[0].seeded
                && !web[0].name.is_empty()
                && web[0].name.chars().all(|c| c.is_ascii_alphanumeric());
            return Ok(seeded.then(|| Service::Seeded(web[0].name.clone())));
        }
        let kind = match ty {
            CODEUNIT => ObjKind::Codeunit,
            PAGE => ObjKind::Page,
            _ => ObjKind::Query,
        };
        if self.compiled_object(kind, id).is_none() {
            return Ok(None);
        }
        let rows = tenant.len();
        tenant.retain(|r| r.published);
        Ok(match tenant.len() {
            // Unpublished rows are measured for a codeunit (GetUrlPublishedOwnObject `Codeunit_NotPublished_And_Deleted`,
            // `TwoServices_OfOneCodeunit`). Two published rows are not served: the one measured cell does not tell the
            // primary key order from the insert order.
            0 if ty == CODEUNIT => Some(Service::Unpublished),
            1 if rows == 1 || ty == CODEUNIT => url_name(&tenant[0].name).map(Service::Tenant),
            _ => None,
        })
    }

    /// The four-argument forms.
    fn published_no_record(
        &mut self,
        base: &Base,
        kind: &str,
        (company, name): (Company, &str),
        ty: i32,
        service: Service,
    ) -> Result<Option<Value>, Signal> {
        // A fresh tenant's row is measured with the session company; a row of the test's also without a company for
        // ODataV4, and without a company or with an unknown one for SOAP.
        let measured = company == Company::Own
            || (!matches!(service, Service::Seeded(_))
                && (kind == "SOAP" || (kind == "ODataV4" && company == Company::Empty)));
        if !measured {
            return Ok(None);
        }
        let answer = match (&service, kind, ty) {
            (Service::Unpublished, _, _) | (_, "Api", _) => String::new(),
            (Service::Seeded(svc) | Service::Tenant(svc), "SOAP", CODEUNIT | PAGE) => {
                let object = if ty == CODEUNIT { "Codeunit" } else { "Page" };
                let co = match company {
                    Company::Empty => String::new(),
                    _ => format!("/{}", encode(name)?),
                };
                format!("/WS{co}/{object}/{svc}")
            }
            (Service::Seeded(svc) | Service::Tenant(svc), "OData" | "ODataV4", PAGE | QUERY) => {
                odata_path((company, name), svc)?
            }
            _ => String::new(),
        };
        assume(match (&service, ty) {
            (Service::Seeded(_), QUERY) => Assumption::GetUrlClientForms,
            _ => Assumption::GetUrlPublishedService,
        });
        Ok(Some(match answer.is_empty() {
            true => base.none(),
            false => base.with(&answer),
        }))
    }

    /// The forms with a record: a fresh tenant's query answers the empty text (`geturl-client-forms`); a published page of
    /// the test's is pinned by `GetUrl_ServiceClients_PagePublishedAsTenantWebService`.
    #[allow(clippy::too_many_arguments)]
    fn published_record(
        &mut self,
        base: &Base,
        kind: &str,
        args: &[Value],
        (company, name): (Company, &str),
        ty: i32,
        id: i32,
        service: Service,
    ) -> Result<Option<Value>, Signal> {
        let use_filters = match args.get(5) {
            None => None,
            Some(Value::Boolean(b)) => Some(*b),
            Some(_) => return Ok(None),
        };
        let svc = match service {
            Service::Seeded(_) if ty == QUERY && company == Company::Own && stored_record_var(args.get(4)) => {
                assume(Assumption::GetUrlClientForms);
                return Ok(Some(base.none()));
            }
            Service::Tenant(svc) if ty == PAGE => svc,
            _ => return Ok(None),
        };
        // ODataV4: own company with five and six arguments, no company with five. SOAP, OData, Api: own company, five.
        let measured = match (kind, use_filters) {
            ("ODataV4", None) => company != Company::Unknown,
            ("ODataV4", Some(_)) | ("SOAP" | "OData" | "Api", None) => company == Company::Own,
            _ => false,
        };
        if !measured || !stored_record_var(args.get(4)) {
            return Ok(None);
        }
        if !self.service_record_pinned(member(args.get(2)).as_deref(), Some(id), args.get(4))? {
            return Ok(None);
        }
        // A row's key: one Integer field with a positive value; no filter and no mark.
        let Some(Value::Record(rec)) = args.get(4) else {
            return Ok(None);
        };
        let t = self.table(rec)?;
        let key = {
            let r = rec.borrow();
            let plain = r.filters.is_empty() && r.filter_group == 0 && r.marks.is_empty() && !r.marked_only;
            match t.keys[0].as_slice() {
                &[p] if plain && matches!(t.fields[p].ty, RtType::Integer) => match r.fields[p] {
                    Value::Integer(n) if n > 0 => n,
                    _ => return Ok(None),
                },
                _ => return Ok(None),
            }
        };
        if matches!(kind, "SOAP" | "Api") {
            return Ok(Some(base.none()));
        }
        let filter = if use_filters == Some(true) { "?$filter=" } else { "" };
        let path = odata_path((company, name), &svc)?;
        Ok(Some(base.with(&format!("{path}({key}){filter}"))))
    }
}

/// `/ODataV4/Company('<company>')/<service>`, without the company part for none.
fn odata_path((company, name): (Company, &str), service: &str) -> Result<String, Signal> {
    Ok(match company {
        Company::Empty => format!("/ODataV4/{service}"),
        _ => format!("/ODataV4/Company('{}')/{service}", encode(&name.replace('\'', "''"))?),
    })
}
