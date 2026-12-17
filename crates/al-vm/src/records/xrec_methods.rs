//! The one table of the record methods an xRec of a served insert or delete runs ([`admit`]): the xRec marked
//! `XREC_OF_INSERT_DELETE_CALL` (`insert_delete_xrec.rs` `insert_delete_xrec_op`) and, on a stored record, the mirror of a view
//! write onto Rec (`insert_delete_xrec.rs` `xrec_view_write`) both ask it, so a method is served or refused in this one place.
//!
//! Rows (corpus PR 2109 XRecOwnWritesTests.al, rules in its header, and corpus PR 2356 XRecOpBufferTests.al by group, G1 to G8 (G3 :8465, G4 :13901, G6 :16905, G7 :19947),
//! assumption `xrec-one-per-operation`): the xRec of one operation is one buffer, handed to every site; what any code does to
//! it shows at every later site and never at an earlier one.
//! - read: the getters of the view and `Count`, as main serves them (`xrec-insert-delete-call`), and in a codeunit that got
//!   the xRec by var (the log of 2109).
//! - write (the buffer): `Init`, `Clear`, `TransferFields`, `Copy` and `Get` (a hit loads the row and it stays, a miss changes
//!   nothing). `Copy` with `ShareTable` is served only for a temporary xRec and a temporary source: it attaches to the
//!   source's table.
//! - write (the view), on a stored record only: `SetRange`, `SetFilter`, `SetCurrentKey`, `Reset`, `FilterGroup(n)`,
//!   `MarkedOnly(b)`, `Ascending(b)`, `SetView` and `CopyFilters`. They are Rec's too (`view: true`). On a temporary record
//!   the view stays in the variable's xRec for a later procedure's xRec (`InsertTmp_TI_Filter` `P.X ... f=FldA: FA`): this
//!   runner keeps no such view, so no row.
//!
//! Every other method keeps main's refusal: it is no row.

use al_builtins::assumptions::Assumption;
use al_builtins::record_op::RecordOp;
use al_builtins::value::Value;

/// Where a method runs: the code that calls it on xRec.
#[derive(Clone, Copy)]
pub(super) struct Site {
    /// A table extension's trigger (or a procedure it called on the extension's own).
    pub in_extension: bool,
    /// A codeunit that got the xRec by var.
    pub in_codeunit: bool,
    /// An extension's `OnBeforeInsert` or `OnBeforeDelete`.
    pub in_ext_before: bool,
    /// The xRec is a temporary record.
    pub temporary: bool,
}

/// What serving a method says.
pub(super) struct Admit {
    /// A write of the view: on a stored record it is Rec's too.
    pub view: bool,
    /// The assumption the run passes through.
    pub assume: Option<Assumption>,
}

/// The row of `method` with `args` at `at`, or `None` (main's refusal).
pub(super) fn admit(method: RecordOp, args: &[Value], at: Site) -> Option<Admit> {
    let one = Some(Assumption::XrecOnePerOperation);
    let row = |view: bool, assume| Some(Admit { view, assume });
    match method {
        RecordOp::GetFilters | RecordOp::MarkedOnly | RecordOp::CurrentKey | RecordOp::Count if args.is_empty() => {
            if at.in_extension {
                row(false, None)
            } else if at.in_codeunit {
                row(false, one)
            } else {
                None
            }
        }
        RecordOp::FilterGroup if args.is_empty() && at.in_extension && at.in_ext_before => {
            row(false, Some(Assumption::XrecCopyAtCall))
        }
        _ if !at.in_extension => None,
        RecordOp::Init | RecordOp::Clear | RecordOp::TransferFields | RecordOp::Get => row(false, one),
        RecordOp::Copy => match (args.first(), args.get(1)) {
            (Some(Value::Record(src)), Some(Value::Boolean(true))) if !(at.temporary && src.borrow().temporary) => None,
            _ => row(false, one),
        },
        RecordOp::SetRange | RecordOp::SetFilter | RecordOp::SetCurrentKey | RecordOp::Reset if !at.temporary => {
            row(true, one)
        }
        RecordOp::FilterGroup
        | RecordOp::MarkedOnly
        | RecordOp::Ascending
        | RecordOp::SetView
        | RecordOp::CopyFilters
            if args.len() == 1 && !at.temporary =>
        {
            row(true, one)
        }
        _ => None,
    }
}

/// Whether `method` with `args` writes the view of xRec (`write_call_xrec.rs` `writes_view`), the getters of the view (`FilterGroup()`,
/// `MarkedOnly()`, `Ascending()`) and the writes of the buffer (`Copy`, `Clear`) apart: a view write no [`admit`] row serves refuses
/// on the unmarked xRec of the table's own trigger too.
pub(super) fn writes_xrec_view(method: RecordOp, args: &[Value]) -> bool {
    let getter = args.is_empty()
        && matches!(
            method,
            RecordOp::FilterGroup | RecordOp::MarkedOnly | RecordOp::Ascending
        );
    super::write_call_xrec::writes_view(Some(method)) && !getter && !matches!(method, RecordOp::Copy | RecordOp::Clear)
}

#[cfg(test)]
mod tests {
    use super::{Site, admit, writes_xrec_view};
    use al_builtins::record_op::RecordOp;
    use al_builtins::value::Value;

    const EXT: Site = Site {
        in_extension: true,
        in_codeunit: false,
        in_ext_before: false,
        temporary: false,
    };

    /// The rows of the module header: a view write is served on a stored xRec and not on a temporary one; the getters of the
    /// view are reads; a method with no row refuses.
    #[test]
    fn rows_follow_the_measured_rules() {
        let t = Value::Boolean(true);
        assert!(admit(RecordOp::SetRange, &[], EXT).is_some_and(|a| a.view));
        assert!(admit(RecordOp::FilterGroup, std::slice::from_ref(&t), EXT).is_some_and(|a| a.view));
        assert!(admit(RecordOp::MarkedOnly, &[], EXT).is_some_and(|a| !a.view));
        assert!(admit(RecordOp::Init, &[], EXT).is_some_and(|a| !a.view));
        let temporary = Site { temporary: true, ..EXT };
        assert!(admit(RecordOp::SetRange, &[], temporary).is_none());
        assert!(admit(RecordOp::Init, &[], temporary).is_some());
        assert!(admit(RecordOp::Mark, std::slice::from_ref(&t), EXT).is_none());
        assert!(admit(RecordOp::SetRecFilter, &[], EXT).is_none());
        let codeunit = Site {
            in_extension: false,
            in_codeunit: true,
            ..EXT
        };
        assert!(admit(RecordOp::GetFilters, &[], codeunit).is_some());
        assert!(admit(RecordOp::Init, &[], codeunit).is_none());
    }

    /// A getter of the view writes nothing; the same method with an argument does.
    #[test]
    fn a_getter_is_no_view_write() {
        assert!(!writes_xrec_view(RecordOp::FilterGroup, &[]));
        assert!(writes_xrec_view(RecordOp::FilterGroup, &[Value::Boolean(true)]));
        assert!(writes_xrec_view(RecordOp::Reset, &[]));
        assert!(!writes_xrec_view(RecordOp::Init, &[]));
    }
}
