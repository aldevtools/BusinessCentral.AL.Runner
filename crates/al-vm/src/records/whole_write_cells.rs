//! The writes of a whole record into a record variable that corpus PR 1949 measures before an `Insert(true)` or
//! `Delete(true)` (open, not yet pinned; table-objects/extensions/xrec-insert-delete/XRecInitFromOtherTests.al, codeunit
//! "LT XIF Tests", 42 cells, with XifXaObjects.al and XifXbExts.al; al-runner issue 6924). In the table extension's
//! `OnInsert` and `OnDelete`, xRec read there and handed by value to a codeunit holds Rec at the call: the earlier write
//! leaves no trace, after an `Init`, a `Clear` or no reset, with or without a `Modify(true)` between.
//! Corpus PR 2047 (open; XRecWholeWriteReadersTests.al, codeunit "LT XWR Tests", 140 cells) measures the same for the
//! other readers of such a call (all six extension triggers, a table procedure and a Validate in the extension's OnInsert and
//! OnDelete, xRec's filters there, a Modify(true) of the extension's OnDelete after the write) and for a copy of the written
//! record (by value, and `R2 := R`, the one write it adds here, with or without `R2.Init()` before it).
//! XRecWholeWriteTriggersTests.al (codeunit "LT XWT Tests", 224 cells) runs the table procedure, the Validate and xRec's
//! filters in each of the other four extension triggers (OnBeforeInsert, OnAfterInsert, OnBeforeDelete, OnAfterDelete): the
//! same answer as in OnInsert and OnDelete, so the gate reads no trigger.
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
        source: AssignSource,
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
    /// The whole write of a record store in `interp.rs` `write_as_general` from `src` into `dst`: an assignment when `assign`
    /// is set (`Some(from_variant)`), else the write-back of a `var` argument.
    pub(crate) fn of_store(assign: Option<bool>, dst: &RecordState, src: &RecordState) -> Self {
        match assign {
            Some(from_variant) => Self::Assign {
                same_table: dst.table == src.table,
                source: AssignSource::of(src),
                from_variant,
            },
            None => Self::WriteBack,
        }
    }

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

/// The source record of an assignment, at the write.
#[derive(Clone, Copy, PartialEq, Eq, Debug)]
pub(crate) struct AssignSource {
    pub(crate) temporary: bool,
    /// `RecordState::inserted` of the source.
    pub(crate) inserted: bool,
    /// `RecordState::whole_write_unmeasured` of the source.
    pub(crate) whole_write_unmeasured: bool,
}

impl AssignSource {
    /// The facts of the source record with state `s`.
    pub(crate) fn of(s: &RecordState) -> Self {
        Self {
            temporary: s.temporary,
            inserted: s.inserted,
            whole_write_unmeasured: s.whole_write_unmeasured,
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
    /// The variable is as declared ([`unused`]).
    pub(crate) unused: bool,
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
/// And the copy of the probe of al-runner PR 10478 review round 1 (corpus PR 2047, open; XRecWholeWriteReadersTests.al,
/// codeunit "LT XWR Tests", `XWR_CopyAssigned_*`): `R2 := R` in the test method, R2 a normal variable as declared, R a
/// normal record whose variable inserted its row, after one of the writes above or none. `Insert(true)` and `Delete(true)`
/// on R2 then run as on R.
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
            unused: _,
            calls_running: 0,
            validate: None | RecordValidate,
        }
    );
    // `R2 := R` in the test method (XRecWholeWriteReadersTests.al `XWR_CopyAssigned_*`): R2 a normal variable nothing ran on (an `R2.Init()` before the copy leaves it as declared, `XWR_CopyAssignedInitFirst_*`),
    // R a normal record whose variable inserted its row and that got no whole write or measured ones only.
    let copy_measured = (write, target)
        == (
            WholeWrite::Assign {
                same_table: true,
                source: AssignSource {
                    temporary: false,
                    inserted: true,
                    whole_write_unmeasured: false,
                },
                from_variant: false,
            },
            WholeWriteTarget {
                temporary: false,
                inserted: false,
                unused: true,
                calls_running: 0,
                validate: None,
            },
        );
    let write_measured = match write {
        WholeWrite::Assign {
            same_table: true,
            source: AssignSource {
                temporary: source_temporary,
                ..
            },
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
    (target_measured && write_measured) || copy_measured
}

/// Whether the record variable with state `d` is as declared: no field written or assigned, no row inserted or read, no
/// whole write or `Copy` into it, no filter (the `R2` of XRecWholeWriteReadersTests.al `XWR_CopyAssigned_*`).
fn unused(d: &RecordState) -> bool {
    (d.touched, d.assigned, d.inserted, d.fields_from_other, d.copied_in) == (false, false, false, false, false)
        && matches!(d.is_dirty_base, al_builtins::value::DirtyBase::Fresh)
        && d.version_entry.0.is_none()
        && d.filters.is_empty()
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
            unused: unused(d),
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
        unused: false,
        calls_running: 0,
        validate: TargetValidate::RecordValidate,
    };
    const IN_TEST: WholeWriteTarget = WholeWriteTarget {
        validate: TargetValidate::None,
        ..TARGET
    };

    const SOURCE: AssignSource = AssignSource {
        temporary: false,
        inserted: true,
        whole_write_unmeasured: false,
    };

    fn assign(source_temporary: bool, from_variant: bool) -> WholeWrite {
        WholeWrite::Assign {
            same_table: true,
            source: AssignSource {
                temporary: source_temporary,
                ..SOURCE
            },
            from_variant,
        }
    }

    /// `R2`, a variable nothing ran on, at `R2 := R` in the test method.
    const UNUSED: WholeWriteTarget = WholeWriteTarget {
        inserted: false,
        unused: true,
        ..IN_TEST
    };

    #[test]
    fn the_copy_of_a_record_that_inserted_its_row_into_an_unused_variable_is_measured() {
        assert!(write_measured(assign(false, false), UNUSED));
        let source = |source| WholeWrite::Assign {
            same_table: true,
            source,
            from_variant: false,
        };
        for (write, target) in [
            (
                source(AssignSource {
                    inserted: false,
                    ..SOURCE
                }),
                UNUSED,
            ),
            (
                source(AssignSource {
                    whole_write_unmeasured: true,
                    ..SOURCE
                }),
                UNUSED,
            ),
            (assign(true, false), UNUSED),
            (assign(false, true), UNUSED),
            (
                assign(false, false),
                WholeWriteTarget {
                    unused: false,
                    ..UNUSED
                },
            ),
            (
                assign(false, false),
                WholeWriteTarget {
                    temporary: true,
                    ..UNUSED
                },
            ),
            (
                assign(false, false),
                WholeWriteTarget {
                    calls_running: 1,
                    ..UNUSED
                },
            ),
            (
                assign(false, false),
                WholeWriteTarget {
                    validate: TargetValidate::RecordValidate,
                    ..UNUSED
                },
            ),
            (TRANSFER, UNUSED),
            (SET_TABLE, UNUSED),
            (WholeWrite::WriteBack, UNUSED),
        ] {
            assert!(!write_measured(write, target), "{write:?} into {target:?}");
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
                    source: SOURCE,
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
