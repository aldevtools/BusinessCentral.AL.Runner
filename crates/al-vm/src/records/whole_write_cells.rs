//! The writes of a whole record into a record variable that corpus PR 1949 measures before an `Insert(true)` or
//! `Delete(true)` (open, not yet pinned; table-objects/extensions/xrec-insert-delete/XRecInitFromOtherTests.al, codeunit
//! "LT XIF Tests", 42 cells, with XifXaObjects.al and XifXbExts.al; al-runner issue 6924). In the table extension's
//! `OnInsert` and `OnDelete`, xRec read there and handed by value to a codeunit holds Rec at the call: the earlier write
//! leaves no trace, after an `Init`, a `Clear` or no reset, with or without a `Modify(true)` between.
//!
//! One allowlist predicate ([`Session::whole_write_measured`]), every fact of a cell by equality. A write outside it sets
//! `RecordState::whole_write_unmeasured` (`nested_validate.rs` `Session::note_fields_from_other_record`, until a `Clear`),
//! and the call of such a record keeps main's xRec ([`fields_as_measured`], read by `write_call_xrec.rs`
//! `Session::write_call_miss` alone). The other readers of `RecordState::fields_from_other` keep main's answer.
//!
//! Entry points: `Session::whole_write_measured`, `fields_as_measured`.

use super::insert_delete_xrec::CallKind;
use super::nested_validate::WholeWriter;
use crate::Session;
use crate::records::{Rec, ValidateSite};
use al_builtins::value::RecordState;

/// A write of a whole record into a record variable, with the facts its writer knows
/// (`Session::note_fields_from_other_record`).
#[derive(Clone, Copy, PartialEq, Eq, Debug)]
pub(crate) enum WholeWrite {
    /// The statement `Target := Source` (`interp.rs` `write_as_general`). `from_variant`: the right side is a Variant that
    /// holds the record (`Op::StoreRecordOfVariant`).
    Assign {
        same_table: bool,
        source_temporary: bool,
        from_variant: bool,
    },
    /// A write-back of a `var` argument (`interp.rs` `write_as_general`).
    WriteBack,
    /// `Target.TransferFields(Source[, InitPrimaryKeyFields[, SkipFieldsNotMatchingType]])` (`recmeta.rs`) with `args`
    /// arguments.
    TransferFields {
        same_table: bool,
        args: usize,
        source_temporary: bool,
    },
    /// `RecordRef.SetTable(Target[, ShareTable])` (`refs.rs`) with `args` arguments.
    SetTable { args: usize, source_temporary: bool },
    /// `Page.GetRecord` (`page_get_record.rs`) and `Page.SetSelectionFilter` (`pageops.rs`).
    Page,
}

impl WholeWrite {
    /// The writer, as the running Validates of the record note it (`ValidateRun::own_level`).
    pub(crate) fn writer(self) -> WholeWriter {
        match self {
            Self::Assign { .. } | Self::WriteBack => WholeWriter::Assignment,
            Self::TransferFields { .. } => WholeWriter::TransferFields,
            Self::SetTable { .. } => WholeWriter::SetTable,
            Self::Page => WholeWriter::Page,
        }
    }
}

/// The Validates of the target that run at the write.
#[derive(Clone, Copy, PartialEq, Eq, Debug)]
pub(crate) enum TargetValidate {
    /// None: the write stands in code no Validate of the record called.
    None,
    /// One, a `Record.Validate` of AL code (`ValidateSite::AlRecordValidate`).
    RecordValidate,
    /// Several, or one from another call site.
    Other,
}

/// The target of a measured write: a normal record whose variable inserted its row since its last `Init` or `Clear`
/// (`R.Insert(true)` of row 1, XRecInitFromOtherTests.al:74-78), on which no `Insert`, `Delete`, `Modify(true)` or `Rename`
/// runs (the probe skips a write inside the extension's own trigger, :22-24).
#[derive(Clone, Copy, PartialEq, Eq, Debug)]
pub(crate) struct WholeWriteTarget {
    pub(crate) temporary: bool,
    pub(crate) inserted: bool,
    pub(crate) calls_running: usize,
    pub(crate) validate: TargetValidate,
}

/// Whether `write` into `target` is a write of a cell of corpus PR 1949 (XifXaObjects.al, XRecInitFromOtherTests.al):
/// - `Rec := TmpT`, a temporary record of the same table, in the field's OnValidate (`AssignTemp`, XifXaObjects.al:29-35);
/// - `Rec := TmpN`, a normal one, there (`AssignNormal`, :47-52) and `R := Other` in the test method (`AssignDirect`,
///   XRecInitFromOtherTests.al `XIF_AssignDirect_*`);
/// - `Rec := V`, a Variant holding a normal record, in a procedure the OnValidate called (`AssignVariant`, :73-83);
/// - `Rec.TransferFields(TmpN)` with one argument, from a normal record of the same table, in the OnValidate
///   (`TransferInto`, :38-44);
/// - `RecRef.SetTable(Rec)` with one argument, of a RecordRef on a normal record, in an OnAfterValidateEvent subscriber
///   (`SetTableSub`, :109-121).
///
/// Every other write is not measured: a temporary source in other code or in a Variant, a Variant in other code,
/// TransferFields or SetTable outside a Validate of the record, with a second argument, from another table or a temporary
/// source, a write-back, the page writers, and every write into a temporary target, into one that did not insert its row,
/// or into one an `Insert`, `Delete`, `Modify(true)` or `Rename` runs on.
pub(crate) fn write_measured(write: WholeWrite, target: WholeWriteTarget) -> bool {
    use TargetValidate::{None, RecordValidate};
    let target_measured = matches!(
        target,
        WholeWriteTarget {
            temporary: false,
            inserted: true,
            calls_running: 0,
            validate: None | RecordValidate,
        }
    );
    let write_measured = match write {
        WholeWrite::Assign {
            same_table: true,
            source_temporary,
            from_variant,
        } => matches!(
            (from_variant, source_temporary, target.validate),
            (false, true, RecordValidate)
                | (false, false, RecordValidate)
                | (false, false, None)
                | (true, false, RecordValidate)
        ),
        WholeWrite::TransferFields {
            same_table: true,
            args: 1,
            source_temporary: false,
        }
        | WholeWrite::SetTable {
            args: 1,
            source_temporary: false,
        } => target.validate == RecordValidate,
        _ => false,
    };
    target_measured && write_measured
}

/// The fact "the record's fields are as in a measured call" of `insert_delete_xrec.rs` `record_miss`, from the record's
/// `RecordState::fields_from_other` and `RecordState::whole_write_unmeasured`, for statement `kind`
/// with RunTrigger `run_trigger`, `delete_all` for a row of a `DeleteAll`: no whole write since the last `Clear`, or only
/// measured ones ([`write_measured`]) before a single `Insert(true)` or `Delete(true)` statement, the statements the cells
/// run (XRecInitFromOtherTests.al:84, :86). `Insert(false)`, `Delete(false)`, `Modify(true)`, `Rename` and a row of a
/// `DeleteAll` after a whole write keep main's answer.
pub(crate) fn fields_as_measured(
    (fields_from_other, whole_write_unmeasured): (bool, bool),
    kind: CallKind,
    run_trigger: bool,
    delete_all: bool,
) -> bool {
    match (fields_from_other, whole_write_unmeasured) {
        (false, false) => true,
        (true, false) => matches!(
            (kind, run_trigger, delete_all),
            (CallKind::Insert | CallKind::Delete, true, false)
        ),
        _ => false,
    }
}

impl Session {
    /// Whether `write` into the record `rec` (its state `d`, borrowed) is a measured write ([`write_measured`]).
    pub(super) fn whole_write_measured(&self, rec: &Rec, d: &RecordState, write: WholeWrite) -> bool {
        let handle = std::rc::Rc::as_ptr(rec) as usize;
        let mut validates = self.validate_sites.iter().filter(|v| v.handle == handle);
        let validate = match (validates.next(), validates.next()) {
            (None, _) => TargetValidate::None,
            (Some(v), None) if v.site == Some(ValidateSite::AlRecordValidate) => TargetValidate::RecordValidate,
            _ => TargetValidate::Other,
        };
        let target = WholeWriteTarget {
            temporary: d.temporary,
            inserted: d.inserted,
            calls_running: self.write_calls_on(rec),
            validate,
        };
        write_measured(write, target)
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    const TARGET: WholeWriteTarget = WholeWriteTarget {
        temporary: false,
        inserted: true,
        calls_running: 0,
        validate: TargetValidate::RecordValidate,
    };
    const IN_TEST: WholeWriteTarget = WholeWriteTarget {
        validate: TargetValidate::None,
        ..TARGET
    };

    fn assign(source_temporary: bool, from_variant: bool) -> WholeWrite {
        WholeWrite::Assign {
            same_table: true,
            source_temporary,
            from_variant,
        }
    }

    const TRANSFER: WholeWrite = WholeWrite::TransferFields {
        same_table: true,
        args: 1,
        source_temporary: false,
    };
    const SET_TABLE: WholeWrite = WholeWrite::SetTable {
        args: 1,
        source_temporary: false,
    };

    #[test]
    fn the_six_writers_of_the_cells_are_measured() {
        for (write, target) in [
            (assign(true, false), TARGET),
            (assign(false, false), TARGET),
            (assign(false, false), IN_TEST),
            (assign(false, true), TARGET),
            (TRANSFER, TARGET),
            (SET_TABLE, TARGET),
        ] {
            assert!(write_measured(write, target), "{write:?} into {target:?}");
        }
    }

    #[test]
    fn one_fact_off_a_cell_is_not_measured() {
        let other = WholeWriteTarget {
            validate: TargetValidate::Other,
            ..TARGET
        };
        for (write, target) in [
            (assign(true, false), IN_TEST),
            (assign(true, true), TARGET),
            (assign(false, true), IN_TEST),
            (assign(true, true), IN_TEST),
            (
                WholeWrite::Assign {
                    same_table: false,
                    source_temporary: false,
                    from_variant: false,
                },
                TARGET,
            ),
            (WholeWrite::WriteBack, TARGET),
            (WholeWrite::WriteBack, IN_TEST),
            (WholeWrite::Page, TARGET),
            (WholeWrite::Page, IN_TEST),
            (TRANSFER, IN_TEST),
            (
                WholeWrite::TransferFields {
                    same_table: true,
                    args: 2,
                    source_temporary: false,
                },
                TARGET,
            ),
            (
                WholeWrite::TransferFields {
                    same_table: false,
                    args: 1,
                    source_temporary: false,
                },
                TARGET,
            ),
            (
                WholeWrite::TransferFields {
                    same_table: true,
                    args: 1,
                    source_temporary: true,
                },
                TARGET,
            ),
            (SET_TABLE, IN_TEST),
            (
                WholeWrite::SetTable {
                    args: 2,
                    source_temporary: false,
                },
                TARGET,
            ),
            (
                WholeWrite::SetTable {
                    args: 1,
                    source_temporary: true,
                },
                TARGET,
            ),
            (assign(false, false), other),
            (TRANSFER, other),
            (SET_TABLE, other),
            (
                assign(false, false),
                WholeWriteTarget {
                    temporary: true,
                    ..TARGET
                },
            ),
            (
                assign(false, false),
                WholeWriteTarget {
                    inserted: false,
                    ..TARGET
                },
            ),
            (
                assign(false, false),
                WholeWriteTarget {
                    calls_running: 1,
                    ..TARGET
                },
            ),
        ] {
            assert!(!write_measured(write, target), "{write:?} into {target:?}");
        }
    }

    #[test]
    fn a_whole_write_admits_only_a_single_insert_or_delete_with_triggers() {
        let calls = [
            (CallKind::Insert, true, false),
            (CallKind::Delete, true, false),
            (CallKind::Insert, false, false),
            (CallKind::Delete, false, false),
            (CallKind::Delete, true, true),
            (CallKind::Modify, true, false),
            (CallKind::Rename, true, false),
        ];
        let admitted = |flags| calls.map(|(kind, run, all)| fields_as_measured(flags, kind, run, all));
        assert_eq!(admitted((false, false)), [true; 7]);
        assert_eq!(admitted((true, false)), [true, true, false, false, false, false, false]);
        assert_eq!(admitted((true, true)), [false; 7]);
        // No writer sets the second flag alone; it admits nothing.
        assert_eq!(admitted((false, true)), [false; 7]);
    }
}
