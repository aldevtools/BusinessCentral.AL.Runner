//! `GetUrl(ClientType::Current, ...)` in the test session under `--no-client` (al-runner issue 9707). ClientType::Current is the
//! client type of the session (session-system/session/GetUrlShape.al:414-415); that session is a web-service session whose
//! client type has one owner, `Session::no_client_client_type` (ODataV4, `clientless.rs`). Measured in a web-service action,
//! Current gives what ODataV4 gives, the same on each of the three majors: the probe app
//! tests/al-language-webservice-geturl/src/WsGetUrlCurrent.al (corpus branch probe-geturl-current-noclient-9707, local commit
//! 506785a2f) and the reporter of the issue (alone, CompanyName(), and CompanyName() with a page, report, query, table or
//! codeunit). Assumption `no-client-current-is-odata-v4`. Only the probe's cells are served; every other shape is refused.
//! Entry point: `Session::get_url_current_no_client`.

use super::{encode, member, record_arg, service_row_type};
use crate::Session;
use crate::platform::seed::ServiceTable;
use crate::records::Rec;
use al_builtins::filter::FilterExpr;
use al_builtins::native::{Signal, unsupported};
use al_builtins::value::{LibraryValue, RtType, Value};
use al_ir::{ObjKind, PageType};

/// Whether `company` is of the measured characters: ASCII letters, space and `.&/'é` (cells company_current
/// `CRONUS International Ltd.`, company_mycompany `My Company`, company_chars `A&B/C''D é`). No measured company has a digit.
fn company_measured(company: &str) -> bool {
    company
        .chars()
        .all(|c| c.is_ascii_alphabetic() || " .&/'é".contains(c))
}

/// The object kind of an `ObjectType` member the probe measured with CompanyName(): page, report, query, table, codeunit and
/// xmlport (cells page to xmlport).
fn object_kind(object: Option<&str>) -> Option<ObjKind> {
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
    /// `GetUrl(ClientType::Current, ...)` in the test session under `--no-client`. Served, each cell of the probe:
    /// - alone, or with a company of the measured characters (`company_measured`), the empty company as none: the ODataV4
    ///   address, `/ODataV4/Company('<company>')` with each `'` doubled, then percent-encoded as a query value (cells plain,
    ///   company_current, company_empty, company_mycompany, company_chars);
    /// - CompanyName() with an object (`current_object_cell`) or a record (`current_record_cell`), and the empty company with a
    ///   page the app declares: the empty text.
    ///
    /// The checks come first, so a refused call is not marked; the owner of the client type marks a served one.
    pub(super) fn get_url_current_no_client(&mut self, args: &[Value]) -> Result<Value, Signal> {
        let refuse = |why: &str| -> Result<Value, Signal> {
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
        let why = match args.len() {
            1 | 2 if company_measured(&company) => None,
            1 | 2 => Some("a company of other characters than letters, space and .&/'é"),
            3 | 4 => self.current_object_cell(&company, args)?,
            5 | 6 => self.current_record_cell(&company, args)?,
            _ => Some("this argument list"),
        };
        if let Some(why) = why {
            return refuse(why);
        }
        let kind = self.no_client_client_type("GetUrl(ClientType::Current)")?;
        match args.len() {
            1 | 2 => self.service_address(kind, &encode(&company.replace('\'', "''"))?, args.len()),
            _ => Ok(Value::Text("".into())),
        }
    }

    /// Why the object of a three- or four-argument call is not a measured cell, or `None` when it is: a page, report, query,
    /// table, codeunit or xmlport id the app declares, a page id of zero or a page without an id (cells page to page_no_id), with
    /// CompanyName(); the empty company only with a declared page id (cell empty_company_page). A Web Service or Tenant Web
    /// Service row gives the address with its service name in a session with a client (GetUrlServiceClientRecord.al:311-317);
    /// here only a codeunit that a Tenant Web Service row names, and no Web Service row, is measured (cell codeunit_published).
    fn current_object_cell(&self, company: &str, args: &[Value]) -> Result<Option<&'static str>, Signal> {
        let object = member(args.get(2));
        let kind = object_kind(object.as_deref());
        let id = match args.get(3) {
            Some(Value::Integer(n)) => Some(*n),
            None => None,
            Some(_) => return Ok(Some("an object id that is no Integer")),
        };
        let declared_id = |n: i32| n > 0 && kind.is_some_and(|k| self.object_declared(k, n));
        let object_measured = match (kind, id) {
            (Some(ObjKind::Page), None | Some(0)) => true,
            (Some(_), Some(n)) => declared_id(n),
            _ => false,
        };
        if !object_measured {
            return Ok(Some("this object type or id"));
        }
        if company.is_empty() {
            if !matches!((kind, id), (Some(ObjKind::Page), Some(n)) if n > 0) {
                return Ok(Some("the empty company with this object"));
            }
        } else if company != &*self.cx.company {
            return Ok(Some("a company other than CompanyName() or the empty text with an object"));
        }
        if let (Some(ty), Some(n)) = (service_row_type(object.as_deref()), id)
            && self.web_service_row_names(ty, n)?
        {
            let tenant_codeunit = kind == Some(ObjKind::Codeunit)
                && self.service_table_row_names(ServiceTable::TenantWebService, ty, n)?
                && !self.service_table_row_names(ServiceTable::WebService, ty, n)?;
            if !tenant_codeunit {
                return Ok(Some("an object published as a web service"));
            }
        }
        Ok(None)
    }

    /// Why the record of a five- or six-argument call is not a measured cell, or `None` when it is (cells page_record,
    /// page_record_usefilters_false, page_record_usefilters_true, page_recordref): CompanyName(); a page the app compiled, of
    /// PageType Card, whose source table is the record's and that no Web Service or Tenant Web Service row names; a Record
    /// (UseFilters absent, false or true) or an open RecordRef (no UseFilters), not temporary, of the session company, with no
    /// marks, whose row is stored, filtered by exactly one SetRange on its key of one Code[20] field, to the key's own value.
    fn current_record_cell(&mut self, company: &str, args: &[Value]) -> Result<Option<&'static str>, Signal> {
        let session_company = !company.is_empty() && company == &*self.cx.company;
        if !session_company {
            return Ok(Some("this company with a record"));
        }
        let rec = match (args.get(4), args.get(5)) {
            (Some(Value::Record(r)), None | Some(Value::Boolean(_))) => r.clone(),
            (v @ Some(Value::Library(_, l)), None) if matches!(&*l.borrow(), LibraryValue::RecordRef(_)) => record_arg(v)?,
            _ => return Ok(Some("this argument list")),
        };
        let table = self.table(&rec)?;
        let page = match (member(args.get(2)).as_deref(), args.get(3)) {
            (Some("Page"), Some(Value::Integer(n))) if *n > 0 => self.compiled_object(ObjKind::Page, *n).map(|p| (p, *n)),
            _ => None,
        };
        let card_over_table = page.filter(|&(p, _)| {
            self.engine.object_facts[p].page_type == Some(PageType::Card)
                && self.page_source_table_is(p, table.object as usize)
        });
        // 8: the Object Type ordinal of a page in the Web Service tables (`service_row_type`).
        let Some((_, page_id)) = card_over_table else {
            return Ok(Some("this page with a record"));
        };
        if self.web_service_row_names(8, page_id)? {
            return Ok(Some("this page with a record"));
        }
        if !self.record_filtered_on_its_stored_key(&rec, &table)? {
            return Ok(Some("this record"));
        }
        Ok(None)
    }

    /// Whether `rec` is the probe's record: not temporary, of the session company, no marks, its row stored, and its one filter
    /// a SetRange in filter group 0 on its key of one Code[20] field, to the value the key holds.
    fn record_filtered_on_its_stored_key(&mut self, rec: &Rec, table: &al_data::TableDef) -> Result<bool, Signal> {
        let shape = {
            let r = rec.borrow();
            let key = &table.keys[0];
            let plain = !r.temporary
                && r.company.is_none()
                && r.marks.is_empty()
                && !r.marked_only
                && r.filter_group == 0
                && r.decimal_cut_filters.is_empty();
            plain
                && key.len() == 1
                && matches!(table.fields[key[0]].ty, RtType::Code(Some(20)))
                && matches!(r.filters.as_slice(), [f] if f.field == key[0] && f.group == 0
                    && matches!((&f.expr, &r.fields[key[0]]),
                        (FilterExpr::Range(Some(Value::Code(a)), Some(Value::Code(b))), Value::Code(k))
                            if a.as_str() == k.as_str() && b.as_str() == k.as_str()))
        };
        Ok(shape && self.row_exists(rec)?)
    }
}
