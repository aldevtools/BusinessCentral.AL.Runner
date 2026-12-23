//! `GetUrl` for `ClientType::SOAP`, OData, ODataV4 and Api of an object that a Web Service or Tenant Web Service row names.
//! Server-address tiers only. Assumption `geturl-published-service` (corpus PR 2593, "OC Ws Url Tests"): a published Tenant
//! Web Service row of an object of the program, and a fresh tenant's Web Service row of a page or codeunit. A fresh tenant's
//! query rows stay under `geturl-client-forms` (corpus PR 2540, "GU7586 Seeded Queries"). The record forms of a published
//! page are pinned (session-system/session/GetUrlServiceClientRecord.al:297-327).
//!
//! Entry: `Session::published_service_form`.

use super::base::Base;
use super::{encode, member, odata_root, stored_record_var};
use crate::Session;
use crate::platform::CompanyRow;
use crate::platform::objects::{api_versions, prop, string_lit};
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
    /// The published Tenant Web Service row that answers, and no Web Service row. `true` when the object has other rows
    /// too.
    Tenant(String, bool),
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
    /// The Api route of the page or query `id` (GetUrlPublishedShapes `ApiPages_PublishedAddress`,
    /// `Queries_PublishedAddress`): PageType or QueryType
    /// API; no APIVersion reads `beta`, of several versions the one [`api_version`] picks answers. The declared case of
    /// publisher, group and EntitySetName stays.
    fn api_route(&self, kind: ObjKind, id: i32) -> ApiRoute {
        let Some(index) = self.compiled_object(kind, id) else {
            return ApiRoute::Unmeasured;
        };
        let o = &self.engine.program.objects.heads()[index];
        let kind_property = if kind == ObjKind::Page { "PageType" } else { "QueryType" };
        if !prop(o, kind_property).is_some_and(|v| v.eq_ignore_ascii_case("API")) {
            return ApiRoute::NotApi;
        }
        let lit = |name: &str| prop(o, name).map(string_lit);
        let prefix = match (lit("APIPublisher"), lit("APIGroup")) {
            (Some(Some(publisher)), Some(Some(group))) => format!("/api/{publisher}/{group}"),
            (None, None) => "/api".to_string(),
            _ => return ApiRoute::Unmeasured,
        };
        let (Some(Some(entity_set)), Some(versions)) = (lit("EntitySetName"), api_versions(o)) else {
            return ApiRoute::Unmeasured;
        };
        match api_version(&versions) {
            Some(version) => ApiRoute::Route(format!("{prefix}/{version}"), entity_set),
            None => ApiRoute::Unmeasured,
        }
    }

    /// The answer for the object `id` of Object Type `ty` that a row names, or `None` (refused: a row with another column
    /// set, a Web Service row a fresh tenant does not have, several rows of a query, and every unmeasured company or
    /// argument).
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
            4 => self.published_no_record(base, kind, company, ty, id, service),
            5 | 6 => self.published_record(base, kind, args, company, ty, id, service),
            _ => Ok(None),
        }
    }

    /// The one rule that picks the service of an object from its rows.
    fn named_service(&self, ty: i32, id: i32) -> Result<Option<Service>, Signal> {
        let web = self.service_rows(ServiceTable::WebService, ty, id)?;
        let tenant = self.service_rows(ServiceTable::TenantWebService, ty, id)?;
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
        // Several rows are measured for a codeunit and a page (GetUrlPublishedOwnObject `SeveralServices_OfOneCodeunit`,
        // `SeveralServices_OfOnePage`), not for a query.
        if ty == QUERY && tenant.len() > 1 {
            return Ok(None);
        }
        // The rows come in primary key order: the first published Service Name answers, whatever was inserted or
        // published first.
        Ok(match tenant.iter().find(|r| r.published) {
            Some(row) => url_name(&row.name).map(|n| Service::Tenant(n, tenant.len() > 1)),
            None => (ty == CODEUNIT).then_some(Service::Unpublished),
        })
    }

    /// The four-argument forms.
    fn published_no_record(
        &mut self,
        base: &Base,
        kind: &str,
        (company, name): (Company, &str),
        ty: i32,
        id: i32,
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
        let api = match (&service, kind, ty) {
            (Service::Tenant(..), "Api", PAGE) => self.api_route(al_ir::ObjKind::Page, id),
            (Service::Tenant(..), "Api", QUERY) => self.api_route(al_ir::ObjKind::Query, id),
            _ => ApiRoute::NotApi,
        };
        let answer = match (&service, kind, ty) {
            (Service::Unpublished, _, _) => String::new(),
            (_, "Api", _) => match api {
                ApiRoute::NotApi => String::new(),
                ApiRoute::Route(root, entity_set) => match self.company_system_id(name)? {
                    CompanyRow::Found(id) => format!(
                        "{root}/companies({})/{entity_set}",
                        al_builtins::pagefmt::guid_text(&id).trim_matches(['{', '}'])
                    ),
                    CompanyRow::Missing | CompanyRow::NotLoaded => return Ok(None),
                },
                ApiRoute::Unmeasured => return Ok(None),
            },
            (Service::Seeded(svc) | Service::Tenant(svc, _), "SOAP", CODEUNIT | PAGE) => {
                let object = if ty == CODEUNIT { "Codeunit" } else { "Page" };
                let co = match company {
                    Company::Empty => String::new(),
                    _ => format!("/{}", encode(name)?),
                };
                format!("/WS{co}/{object}/{svc}")
            }
            (Service::Seeded(svc) | Service::Tenant(svc, _), "OData" | "ODataV4", PAGE | QUERY) => {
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
            Service::Tenant(svc, several) if ty == PAGE => {
                // The record forms are pinned with one row and a name of letters (GetUrlServiceClientRecord.al:299,
                // `SSUrlSvcList`); several rows and a name the address rewrites or that holds a digit are assumed.
                if several || !svc.chars().all(|c| c.is_ascii_alphabetic()) {
                    assume(Assumption::GetUrlPublishedService);
                }
                svc
            }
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

/// The version of the address from the declared versions: the only one, or of several the highest `v<major>.<minor>`,
/// both compared as numbers, `beta` below every one of them (GetUrlPublishedShapes `ApiPages_PublishedAddress`,
/// `ApiPages_VersionLists`). `None` for two spellings of the highest version, which is not measured.
fn api_version(versions: &[String]) -> Option<&str> {
    if let [only] = versions {
        return Some(only);
    }
    let mut numbered = Vec::new();
    for version in versions.iter().filter(|v| *v != "beta") {
        let (major, minor) = version.strip_prefix('v')?.split_once('.')?;
        let number = (major.parse::<u32>().ok()?, minor.parse::<u32>().ok()?);
        numbered.push((number, version.as_str()));
    }
    let top = numbered.iter().map(|n| n.0).max()?;
    let mut at_top = numbered.iter().filter(|n| n.0 == top);
    match (at_top.next(), at_top.next()) {
        (Some(only), None) => Some(only.1),
        _ => None,
    }
}

/// What `ClientType::Api` reads of a published page or query.
enum ApiRoute {
    /// The object declares no API type: the empty text.
    NotApi,
    /// `/api/<publisher>/<group>/<version>` (without publisher and group when neither is declared) and the EntitySetName.
    Route(String, String),
    /// An API object of a shape that is not measured.
    Unmeasured,
}

/// The OData address of a service, without the company part for none.
fn odata_path((company, name): (Company, &str), service: &str) -> Result<String, Signal> {
    let company = match company {
        Company::Empty => String::new(),
        _ => encode(&name.replace('\'', "''"))?,
    };
    Ok(format!("{}/{service}", odata_root(&company)))
}

#[cfg(test)]
mod tests {
    use super::api_version;

    fn picked(versions: &[&str]) -> Option<String> {
        let versions: Vec<String> = versions.iter().map(|v| v.to_string()).collect();
        api_version(&versions).map(str::to_string)
    }

    #[test]
    fn two_spellings_of_the_highest_version_are_not_picked() {
        assert_eq!(picked(&["v1.1", "v1.01"]), None);
        assert_eq!(picked(&["v1.10", "v1.2", "beta"]), Some("v1.10".into()));
    }
}
