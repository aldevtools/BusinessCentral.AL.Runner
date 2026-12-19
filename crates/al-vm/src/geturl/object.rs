//! Step O of `GetUrl`: the object part. A record given with a Report, Table, Codeunit, Query or XMLport of any id, or with a Page of id 0 or less, has
//! no address: the empty text, in every record state and form, for a Record and an open RecordRef, on every client type of
//! Web, Default and Windows (corpus PR 2365, `GetUrlRecordStates.al`; corpus PR 2098, `GetUrlPageRecordClients.al`, assumption
//! `geturl-page-record-five-arguments`). BC does not look the object up: a Page with any positive id gives the address, whether
//! a page of that id exists or not (`GUPGetUrlPageRecord.Codeunit.al:506`, `:519`, `:532`, corpus PR 2098), and the ids 99999,
//! 2147483647 and -5 of every object type answer as an id that exists (probe cells M1, `GetUrlMissingIdsAndStates.al` of the
//! probe branch on corpus PR 2365, local corpus commit d65e697d0, not pushed while corpus pushes are on hold).

use super::member;
use crate::Session;
use al_builtins::native::{Signal, unsupported};
use al_builtins::value::{LibraryValue, Value};

/// Marks a run through assumption `geturl-page-record-five-arguments` (corpus PR 2098, GetUrlPageRecordClients.al).
pub(super) fn assume_page_record_five_arguments() {
    al_builtins::assumptions::assume(al_builtins::assumptions::Assumption::GetUrlPageRecordFiveArguments);
}

/// The object types whose address with a record is the empty text, in every record state and form.
fn no_address_type(kind: Option<&str>) -> bool {
    matches!(
        kind,
        Some("Report" | "Table" | "Codeunit" | "Query" | "XmlPort" | "XMLport")
    )
}

/// The forms corpus PR 2365 measured with a record: 5 arguments, or UseFilters (6 arguments).
fn record_form(args: &[Value]) -> bool {
    args.len() == 5 || (args.len() == 6 && matches!(args.get(5), Some(Value::Boolean(_))))
}

/// Whether the call is one whose answer is the empty text for every record state: a Page of id 0 or less, or an object of
/// [`no_address_type`] of any id, with a record and 5 arguments or UseFilters.
fn empty_text_form(args: &[Value], id: i32) -> bool {
    // A closed RecordRef is not measured on the http tier: it keeps main's answer.
    record_form(args)
        && (matches!(args.get(4), Some(Value::Record(_))) || is_open_recordref(args.get(4)))
        && match member(args.get(2)).as_deref() {
            Some("Page") => id <= 0,
            Some(k) if no_address_type(Some(k)) => true,
            _ => false,
        }
}

/// The client families whose object part [`object_part`] decides. Each has its own pins of main (below); the measured
/// forms of corpus PR 2365 are the same for the three of them.
#[derive(Clone, Copy)]
pub(super) enum Family {
    /// `ClientType::Web`, and Phone, Tablet and Desktop and Current through it.
    Web,
    /// `ClientType::Default` and `Windows`.
    Default { windows: bool },
    /// `ClientType::Tablet`, before its web path.
    Tablet,
}

/// What step O gives the caller.
#[derive(PartialEq, Eq)]
pub(super) enum ObjectPart {
    /// The call has no address: the empty text.
    NoAddress,
    /// The caller composes the address of the page or report.
    Address,
}

/// Step O for every client family: whether the object with a record has no address. The record argument is read first, as
/// the older arms did. Main's pins come first and mark nothing; a form only corpus PR 2365 measures marks assumption
/// `geturl-page-record-five-arguments`.
pub(super) fn object_part(s: &Session, family: Family, args: &[Value]) -> Result<ObjectPart, Signal> {
    let Some(Value::Integer(id)) = args.get(3) else {
        return Ok(ObjectPart::Address);
    };
    let id = *id;
    let kind = member(args.get(2));
    let kind = kind.as_deref();
    let page = kind == Some("Page");
    let any_flag = matches!(args.get(5), Some(Value::Boolean(_)));
    let flag = |want: bool| matches!(args.get(5), Some(Value::Boolean(b)) if *b == want);
    let main_pin = args.len() > 4
        && match family {
            // A record of Page 0 or less, of a Table, of a Codeunit with UseFilters false, of a Report with either flag, of a
            // Query with UseFilters false (corpus:"LT P95 GetUrl Objects" GetUrl_ObjectIdZero_Record_2 `web_page0_true`;
            // GetUrlShape.al:152-163 `table_record`; corpus:"LT T GetUrl Tests"/GetUrl_Web_ReportQueryCodeunitWithRecord).
            Family::Web => {
                (page && id <= 0)
                    || kind == Some("Table")
                    || (args.len() == 6
                        && match kind {
                            Some("Codeunit") | Some("Query") => flag(false),
                            Some("Report") => any_flag,
                            _ => false,
                        })
            }
            // Page 0 or less with UseFilters true (corpus:"LT P95 GetUrl Objects" GetUrl_ObjectIdZero_Record_2
            // `default_page0_true`, `windows_page0_true`); a Windows report with a record (GetUrl_DefaultClientTypeFunction_PageRecord_3
            // `fn_report_recref_true`, `_false`).
            Family::Default { windows } => {
                args.len() == 6
                    && ((page && id <= 0 && flag(true)) || (windows && kind == Some("Report") && id > 0 && any_flag))
            }
            // Tablet, page 0 with UseFilters true (GetUrl_ObjectIdZero_Record_2 `tablet_page0_true`, corpus PR 1248).
            Family::Tablet => args.len() == 6 && page && id <= 0 && flag(true),
        };
    let measured = !main_pin && !matches!(family, Family::Tablet) && empty_text_form(args, id);
    if !main_pin && !measured {
        return Ok(ObjectPart::Address);
    }
    super::record_arg(s, args.get(4))?;
    if measured {
        assume_page_record_five_arguments();
    }
    Ok(ObjectPart::NoAddress)
}

/// Whether `v` is an open RecordRef (a closed one is another library value, see `record_arg`).
pub(super) fn is_open_recordref(v: Option<&Value>) -> bool {
    matches!(v, Some(Value::Library(_, l)) if matches!(&*l.borrow(), LibraryValue::RecordRef(_)))
}

/// The refusal text of a form of the Default and Windows address that no arm serves.
pub(super) fn refuse_default_form(kind: Option<&str>, n: usize) -> Result<Value, Signal> {
    unsupported(format!(
        "GetUrl(ClientType::Default or Windows) of object type {} with {n} arguments (only a page or a report, a page with a record, and a Report, Table, Codeunit, Query or XmlPort with a Record or RecordRef are pinned)",
        kind.unwrap_or("?")
    ))
}

impl Session {
    /// A RecordRef that is not open (never opened, or opened and closed) as the record of a Page, Report or Table with a
    /// positive id, in the 5-argument form or with UseFilters: the empty text for the 11 client types that have an address,
    /// no error raised, and the last error left as "The record is not open." with the code RecordNotOpened. Pinned for Web,
    /// a page and 5 arguments by corpus:"LT P109 GetUrl"/P109_GetUrl_Overload3_ClosedRecordRef; every other form is
    /// assumption `geturl-closed-recordref`. With public base addresses the empty text is measured and the last error is
    /// not (assumption `geturl-public-base-urls` too). The object may be published as a web service: a page 42, codeunit 1801 and
    /// query 100 with a closed RecordRef give the empty text for every client type and form too (rule R6, cells of codeunit
    /// 200109 in GetUrlShapesAServices.al and of 200184 in tests/al-language-geturl-service-objects, corpus branch
    /// p1219-geturl-public); only a page is published among the object types served here (`service_row_type`). `None`: another call, or a web-service session, which keeps main's path.
    pub(super) fn closed_recordref_url(&mut self, args: &[Value]) -> Option<Value> {
        use al_builtins::assumptions::{Assumption, assume};
        const CLIENTS: [&str; 11] = [
            "Web", "Default", "Windows", "Current", "SOAP", "OData", "ODataV4", "Api", "Phone", "Tablet", "Desktop",
        ];
        let client = member(args.first())?;
        let kind = member(args.get(2))?;
        let closed =
            matches!(args.get(4), Some(Value::Library(_, l)) if al_builtins::recordref_closed::not_open(&l.borrow()));
        let measured = closed
            && record_form(args)
            && CLIENTS.contains(&client.as_str())
            && matches!(kind.as_str(), "Page" | "Report" | "Table")
            && matches!(args.get(3), Some(Value::Integer(n)) if *n > 0);
        if !measured || self.no_client_test_session() {
            return None;
        }
        let public = self.host.public_base_urls.is_some();
        if public {
            assume(Assumption::GetUrlPublicBaseUrls);
        }
        let pinned = self.host.public_base_urls.is_none() && client == "Web" && kind == "Page" && args.len() == 5;
        if !pinned {
            assume(Assumption::GetUrlClosedRecordRef);
        }
        let crate::Signal::Error(e) = crate::unopened_refs::record_not_open() else {
            return None;
        };
        self.set_last_error_of_builtin(*e);
        Some(Value::Text("".into()))
    }
}
