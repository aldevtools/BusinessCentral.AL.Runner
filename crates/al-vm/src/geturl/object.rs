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
pub(super) fn no_address_type(kind: Option<&str>) -> bool {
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
pub(super) fn empty_text_form(s: &Session, args: &[Value], id: i32) -> bool {
    // A closed RecordRef is not measured on the http tier: it keeps main's answer.
    record_form(args)
        && (matches!(args.get(4), Some(Value::Record(_))) || is_open_recordref(args.get(4)))
        && match member(args.get(2)).as_deref() {
            Some("Page") => id == 0 || id == -1,
            Some(k) if no_address_type(Some(k)) => id == 0 || id == -1 || declared_object(s, k, id),
            _ => false,
        }
}

/// [`empty_text_form`] for a call that has not read its record argument yet: reads it first, as the older arms do, and marks
/// the assumption.
pub(super) fn empty_text_with_record(s: &Session, args: &[Value], id: i32) -> Result<bool, Signal> {
    if !empty_text_form(s, args, id) {
        return Ok(false);
    }
    super::record_arg(s, args.get(4))?;
    assume_page_record_five_arguments();
    Ok(true)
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
