//! The object part of a `GetUrl` address for `ClientType::Default`, Windows, Phone, Tablet and Desktop: one rule from the
//! client family x object type x record argument, shared by `get_url_default` and `get_url_mobile`.
//!
//! The rule (what each family writes for each object type):
//! - `Page`, `Report`, `Query`, `Table` without a record: the object and its id (`runpage?page=21` for Default and Windows,
//!   `?company=C&page=21` after the `ms-dynamicsnav` address for Phone, Tablet and Desktop); a `Codeunit` has the object
//!   `runcodeunit?codeunit=80` for Default and Windows and no address (the empty text) for Phone, Tablet and Desktop.
//! - A `Page` with a record (five arguments, or six with UseFilters): the page and `&bookmark=` of the record's key, or with
//!   UseFilters true `&$filter=` (Default and Windows) or `&filter=` (Phone, Tablet, Desktop) and the filter text; nothing
//!   for UseFilters true without a filter.
//! - A `Report`, `Query`, `Table` or `Codeunit` with a record, UseFilters absent, false or true: the empty text.
//!
//! Pinned by corpus:"LT T GetUrl Tests"/GetUrl_ClientDefault, corpus:"LT P95 GetUrl Objects" and
//! corpus:"R7002 GetUrl Default Company" (Default and Windows: a page and a report, a page with a record and UseFilters false or true, a Windows report
//! with a record) and metadata/session-system/TGetUrl.al:248-285 (Phone, Tablet and Desktop: a page and a report, a page
//! with a record and UseFilters false). Every other cell of the rule is assumption `geturl-client-forms` (corpus PR 2323,
//! the case "GU7586 Desktop Clients": Default, Windows, Phone, Tablet and Desktop x codeunit, query, table, page, report, with and
//! without a company, with a Record, UseFilters absent, false and true, and for a codeunit, query and table without a record an id no object has)
//! and the case "GU7586 Record Cells" (corpus branch p1219-geturl-useFilters, not yet a pull request: a Record of the tables Customer, Sales Line
//! (key: enum, Code, Integer), Item Ledger Entry (key: Integer) and a table of the case, against every object type with an id the
//! program has, an id no object has, a page over another table and a page of every type, with a temporary source table, a source table view,
//! a page extension, no source table, an API page, UseFilters absent, false and true). The facts: the page is never read (the record alone
//! decides the bookmark or filter), an object type other than a page with a Record writes the empty text for every id and every table.
//! Entry: `Session::object_form`.

use super::{encode, member, record_arg, stored_record_var};
use crate::Session;
use al_builtins::assumptions::{Assumption, assume};
use al_builtins::native::{Signal, unsupported};
use al_builtins::value::Value;

/// The client family of an address.
#[derive(Clone, Copy, PartialEq)]
pub(super) enum Family {
    /// Default and Windows: `dynamicsnav://host/instance/Company/run<object>?...` (`windows`: the client type is Windows).
    Default { windows: bool },
    /// Phone, Tablet and Desktop: `ms-dynamicsnav://host/instance?company=Company&<object>=id...`.
    Mobile,
}

/// What a cell of the rule writes.
enum Cell {
    /// The object and its id.
    Address,
    /// The empty text.
    NoAddress,
    /// A page with a record: the bookmark, or with `use_filters` the filter.
    PageRecord { use_filters: bool },
}

/// The cell for an object type, the call's argument count and its UseFilters; the second value tells whether the corpus
/// pins it (otherwise it is assumption `geturl-client-forms`). `None`: no cell (an object type no probe names, three or
/// seven arguments).
fn cell(family: Family, kind: &str, args: usize, use_filters: Option<bool>) -> Option<(Cell, bool)> {
    let default = matches!(family, Family::Default { .. });
    let windows = matches!(family, Family::Default { windows: true });
    Some(match (kind, args) {
        ("Page" | "Report", 4) => (Cell::Address, true),
        ("Query" | "Table", 4) => (Cell::Address, false),
        ("Codeunit", 4) if default => (Cell::Address, false),
        ("Codeunit", 4) => (Cell::NoAddress, false),
        ("Page", 5 | 6) => {
            let use_filters = use_filters.unwrap_or(false);
            (Cell::PageRecord { use_filters }, args == 6 && (default || !use_filters))
        }
        ("Report", 5 | 6) => (Cell::NoAddress, windows && args == 6),
        ("Codeunit" | "Query" | "Table", 5 | 6) => (Cell::NoAddress, false),
        _ => return None,
    })
}

impl Session {
    /// The address of a call with an object (`args.len() > 2`, `id` positive) for `family`. `company` is the encoded
    /// company (empty for none), `host` the web address without its scheme. Refuses a cell no probe measured.
    pub(super) fn object_form(
        &mut self,
        family: Family,
        args: &[Value],
        id: i32,
        company: &str,
        host: &str,
    ) -> Result<Value, Signal> {
        let kind = member(args.get(2));
        let use_filters = match args.get(5) {
            Some(Value::Boolean(b)) => Some(*b),
            _ => None,
        };
        let known = kind.as_deref().and_then(|k| cell(family, k, args.len(), use_filters));
        let Some((cell, pinned)) = known else {
            return unsupported(format!(
                "GetUrl(ClientType::Default, Windows, Phone, Tablet or Desktop) of object type {} with {} arguments (not pinned)",
                kind.as_deref().unwrap_or("?"),
                args.len()
            ));
        };
        let kind = kind.unwrap_or_default();
        let record = if args.len() > 4 {
            // A cell that only the probe measures took a Record variable of a stored table, not a RecordRef.
            if !pinned && !stored_record_var(args.get(4)) {
                return unsupported(format!(
                    "GetUrl(ClientType::Default, Windows, Phone, Tablet or Desktop) of a {kind} with a RecordRef or a temporary record (only a Record variable of a stored table is measured)"
                ));
            }
            Some(record_arg(self, args.get(4))?)
        } else {
            None
        };
        // The record part comes first, so a refusal of the record comes before the mark.
        let part = match (&cell, &record) {
            (Cell::PageRecord { use_filters }, Some(rec)) => self.url_record_part(rec, *use_filters)?,
            _ => None,
        };
        if !pinned {
            assume(Assumption::GetUrlClientForms);
        }
        if matches!(cell, Cell::NoAddress) {
            return Ok(Value::Text("".into()));
        }
        let key = kind.to_ascii_lowercase();
        let mut url = match family {
            Family::Default { .. } => format!("dynamicsnav://{host}/{company}/run{key}?{key}={id}"),
            Family::Mobile if company.is_empty() => format!("ms-dynamicsnav://{host}?{key}={id}"),
            Family::Mobile => format!("ms-dynamicsnav://{host}?company={company}&{key}={id}"),
        };
        if let Some(part) = part {
            let part = match (family, part.strip_prefix("filter=")) {
                (Family::Default { .. }, Some(filter)) => format!("$filter={filter}"),
                _ => part,
            };
            url.push('&');
            url.push_str(&part);
        }
        Ok(Value::Text(url.into()))
    }

    /// The company of a Phone, Tablet or Desktop address, encoded as the Web form's `company=` is.
    pub(super) fn mobile_company_text(args: &[Value]) -> Result<String, Signal> {
        match args.get(1) {
            Some(Value::Text(t)) | Some(Value::Code(t)) => encode(t.as_str()),
            _ => Ok(String::new()),
        }
    }
}
