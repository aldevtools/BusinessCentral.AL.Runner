//! Step O of `GetUrl`: the object part. A record given with a Report, Table, Codeunit, Query or XMLport, or with Page 0 or -1, has no
//! address: the empty text, in every record state and form, for a Record and an open RecordRef, on every client type of
//! Web, Default and Windows (corpus PR 2365, `GetUrlRecordStates.al`; corpus PR 2098, `GetUrlPageRecordClients.al`, assumption
//! `geturl-page-record-five-arguments`). The page id is only a number in the text of a page with a positive id: BC does not look the
//! page up (`GUPGetUrlPageRecord.Codeunit.al` `page unknown`). A positive id of an object the program does not hold is not
//! measured and keeps main's answer.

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

/// The object of [`no_address_type`] `kind` with a positive `id` that the compiled program holds. An id of no object is not
/// measured (cell M1 of the probe hand-off): it keeps main's answer.
fn declared_object(s: &Session, kind: &str, id: i32) -> bool {
    let obj = match kind {
        "Report" => al_ir::ObjKind::Report,
        "Table" => al_ir::ObjKind::Table,
        "Codeunit" => al_ir::ObjKind::Codeunit,
        "Query" => al_ir::ObjKind::Query,
        _ => al_ir::ObjKind::XmlPort,
    };
    s.compiled_object(obj, id).is_some()
}

/// Whether the call is one whose answer is the empty text for every record state: Page 0 or -1, or an object of
/// [`no_address_type`] with id 0, -1 or an object that exists ([`declared_object`]), with a record and 5 arguments or UseFilters.
fn empty_text_form(s: &Session, args: &[Value], id: i32) -> bool {
    // A closed RecordRef is not measured on the http tier: it keeps main's answer.
    record_form(args)
        && (matches!(args.get(4), Some(Value::Record(_))) || is_open_recordref(args.get(4)))
        && match member(args.get(2)).as_deref() {
            Some("Page") => id == 0 || id == -1,
            Some(k) if no_address_type(Some(k)) => id == 0 || id == -1 || declared_object(s, k, id),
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
    let measured = !main_pin && !matches!(family, Family::Tablet) && empty_text_form(s, args, id);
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
