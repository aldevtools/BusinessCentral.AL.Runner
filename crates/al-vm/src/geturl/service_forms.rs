//! `GetUrl` for `ClientType::SOAP`, OData, ODataV4 and Api: the company and the object cells that metadata/session-system/
//! TGetUrl.al:481-559 and corpus:"SS UrlSvc Record Tests" do not pin. Assumption `geturl-client-forms` (corpus PR 2323,
//! the case "GU7586 Service Clients"):
//! - a company with no object is percent-encoded (`encode`; OData and ODataV4 double the apostrophe first) into `/WS/<company>/Services`
//!   or `/ODataV4/Company('<company>')`; measured characters: letters, digits, space and `. , & ' / + ( ) %` and `Ü`;
//! - Api with a company that does not exist (`Session::company_exists`; a name of letters, digits, space or any measured character)
//!   gives the empty text; with a company that exists it keeps main's refusal (`service_address`): the address ends in
//!   `companies(<id>)`, the id being the company's `Company.Id` (equal to its SystemId) in lower case without braces for the session
//!   company, `My Company` and a company the test inserts (corpus PR 2540, "GU7586 Api Company Ids"), and
//!   the runner has no such id for the session company or `My Company`;
//! - an object (codeunit, query, table, page, report; any positive id, whether or not an object has it) with the session
//!   company, or the empty company for a codeunit, with no record or a Record variable of a stored table (of any table, whatever
//!   the object), UseFilters absent, false or true, gives the empty text (corpus PR 2540, "GU7586 Record Cells"). An object a
//!   web service row names is `published.rs`.
//!
//! Entries: `Session::service_company_address`, `Session::service_object_form`.

use super::base::Base;
use super::no_client::object_kind;
use super::{encode, member, service_address, stored_record_var};
use crate::Session;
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
        base: &Base,
        kind: &str,
        company: &str,
        arg_count: usize,
    ) -> Result<Value, Signal> {
        // Api names a company that does not exist by the empty text, whatever its characters (the probe's missing companies of
        // letters, letters and digits, spaces, a space alone, and each measured character); one that exists keeps the refusal of
        // `service_address`.
        if kind == "Api" && base.public() && !company.is_empty() {
            return self.api_company(base, company);
        }
        if kind == "Api" && !company.is_empty() && !self.company_exists(company)? {
            assume(Assumption::GetUrlClientForms);
            return Ok(Value::Text("".into()));
        }
        let text = if kind == "SOAP" {
            company.to_string()
        } else {
            company.replace('\'', "''")
        };
        let address = service_address(base, kind, &encode(&text)?, arg_count)?;
        if !base.public()
            && company
                .chars()
                .any(|c| company_char(c, false) == Some(CompanyChar::Assumed))
        {
            assume(Assumption::GetUrlClientForms);
        }
        Ok(address)
    }

    /// The answer of a call with an object that the pinned cells of `get_url_service` do not serve and that no web service
    /// row names, or `None` (refused). A named object is `published.rs`.
    pub(super) fn service_object_form(
        &mut self,
        base: &Base,
        args: &[Value],
        company: &str,
    ) -> Result<Option<Value>, Signal> {
        // Every cell was measured on the http tier.
        if base.public() {
            return Ok(None);
        }
        let object = member(args.get(2));
        if !matches!(args.get(3), Some(Value::Integer(n)) if *n > 0) {
            return Ok(None);
        }
        if !matches!(
            object_kind(object.as_deref()),
            Some(ObjKind::Codeunit | ObjKind::Query | ObjKind::Table | ObjKind::Page | ObjKind::Report)
        ) {
            return Ok(None);
        }
        let own = company == &*self.cx.company;
        let measured_company = own || (company.is_empty() && object.as_deref() == Some("Codeunit"));
        if !measured_company {
            return Ok(None);
        }
        // Ids of the program's objects, 2147483647 and 59999 answer alike; zero and negative ids are not measured.
        let empty = match args.len() {
            4 => true,
            5 | 6 => stored_record_var(args.get(4)) && matches!(args.get(5), None | Some(Value::Boolean(_))),
            _ => false,
        };
        if !empty {
            return Ok(None);
        }
        assume(Assumption::GetUrlClientForms);
        Ok(Some(Value::Text("".into())))
    }
}
