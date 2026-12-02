//! What AL code reached of the table data between two points of a test codeunit's run, as the cells of corpus PRs 1465,
//! 1468, 1572 and 1573 reach it: [`Reached`] and its kinds by role, [`Interval`]. Read by al-testrun
//! `isolation/failed_test.rs` and by the rollback of an asserterror (`tx_changes.rs`). Entry points: `Reached::of`,
//! `Interval::of`.

use super::{DataAccess, RefLoads};

/// What a body reached of the table data. A table call is a Record method or a RecordRef, FieldRef or KeyRef method al-vm
/// `measured_ref_method` names, on a RecordRef that is not temporary and of the session's company ([`DataAccess`]).
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum Reached {
    /// No table was read or written, no table call ran, and no other RecordRef, FieldRef, KeyRef or Query method or
    /// session builtin other than NumberSequence was called.
    Nothing,
    /// As `Nothing`, except that RecordRef.Open and RecordRef.Close ran, and no other table call.
    RefOpenOnly,
    /// Tables were read and none was written, every read inside a Record method call, and nothing else was called.
    RecordReads,
    /// As `RecordReads`, and a Record method call wrote a table.
    RecordWrites,
    /// Tables were read and none was written, every read inside a RecordRef table call, Record calls that read no table
    /// and CompanyName calls aside, and nothing else was called.
    RefReads,
    /// Every table read and write ran inside a table call, a RecordRef one among them read or wrote a table, one wrote, and
    /// nothing else was called but CompanyName.
    RefWrites,
    /// Anything else.
    Other,
}

impl Reached {
    /// What AL code reached between `from` and `to`.
    pub fn of(from: &DataAccess, to: &DataAccess) -> Reached {
        // Page calls are read only by `measured_leaves`.
        let pages = |a: &DataAccess| DataAccess { page_calls: 0, ..*a };
        if pages(from) == pages(to) {
            return Reached::Nothing;
        }
        let delta = |count: fn(&DataAccess) -> u64| count(to).saturating_sub(count(from));
        let store = delta(|a| a.store);
        let refs = delta(|a| a.ref_calls) > 0;
        let writes = delta(|a| a.table_writes) > 0;
        // CompanyName counts only in a body that read through a RecordRef, as GetNewLineNo does (SqRecordRefFail.al:80).
        let company_name = delta(|a| a.company_name_calls) > 0;
        if delta(|a| a.other_calls) > 0 || (company_name && !(refs && store > 0)) {
            return Reached::Other;
        }
        if store == 0 {
            let open_close = delta(|a| a.ref_open_close_calls) == delta(|a| a.ref_calls);
            return match refs && open_close && delta(|a| a.record_calls) == 0 {
                true => Reached::RefOpenOnly,
                false => Reached::Other,
            };
        }
        match (delta(|a| a.table_store) == store, refs, writes) {
            (true, false, false) => Reached::RecordReads,
            (true, false, true) => Reached::RecordWrites,
            (true, true, false) if delta(|a| a.ref_store) == store => Reached::RefReads,
            (true, true, true) if delta(|a| a.ref_store) > 0 => Reached::RefWrites,
            _ => Reached::Other,
        }
    }
}

/// The Record calls of cells R14R and R2R of corpus PR 1468 (LastLineByRecord, SqRecordRefFail.al:118) between `from` and
/// `to`: Record.SetRange and exactly one Record.FindLast, which did not fail, and every table read inside that FindLast.
/// Any other Record call (SetAutoCalcFields, LockTable, SetLoadFields, FilterGroup, a second FindLast) or no SetRange is
/// not measured.
fn reads_by_find_last(from: &DataAccess, to: &DataAccess) -> bool {
    let delta = |count: fn(&DataAccess) -> u64| count(to).saturating_sub(count(from));
    let (find_last, set_range) = (delta(|a| a.find_last_calls), delta(|a| a.set_range_calls));
    find_last == 1
        && set_range > 0
        && delta(|a| a.record_calls) == find_last + set_range
        && delta(|a| a.find_last_failures) == 0
        && delta(|a| a.find_last_store) == delta(|a| a.store)
}

/// [`Interval::FindFirst`] or [`Interval::FilterOnly`] when the calls between `from` and `to` were Record.FindFirst,
/// Record.SetFilter and at most one Record.ReadIsolation(IsolationLevel::UpdLock), every table read inside a FindFirst, and
/// nothing else (page calls aside, read by `sequence_tx.rs` alone); else `None`.
fn find_firsts(from: &DataAccess, to: &DataAccess) -> Option<Interval> {
    let delta = |count: fn(&DataAccess) -> u64| count(to).saturating_sub(count(from));
    let (finds, set_filters, upd_lock) = (
        delta(|a| a.find_first_calls),
        delta(|a| a.set_filter_calls),
        delta(|a| a.upd_lock_calls),
    );
    let read = delta(|a| a.find_first_store);
    let without = DataAccess {
        store: to.store.saturating_sub(read),
        table_store: to.table_store.saturating_sub(read),
        find_first_store: from.find_first_store,
        find_first_calls: from.find_first_calls,
        set_filter_calls: from.set_filter_calls,
        upd_lock_calls: from.upd_lock_calls,
        record_calls: to.record_calls.saturating_sub(finds + set_filters + upd_lock),
        page_calls: from.page_calls,
        ..*to
    };
    if without != *from || upd_lock > 1 || finds + set_filters == 0 {
        return None;
    }
    Some(match (finds, set_filters, upd_lock) {
        (0, 1, 0) => Interval::FilterOnly,
        (0, _, _) => Interval::Unknown,
        _ => Interval::FindFirst {
            set_filters,
            finds,
            upd_lock: upd_lock == 1,
        },
    })
}

/// [`Interval::RefFindFirst`] when the calls between `from` and `to` were RecordRef.Open, one RecordRef.FindFirst and at
/// most one RecordRef.Close ([`DataAccess::ref_find_first_calls`]), every table read inside that FindFirst, and nothing
/// else (page calls aside); else `None`.
fn ref_find_first(from: &DataAccess, to: &DataAccess) -> Option<Interval> {
    let delta = |count: fn(&DataAccess) -> u64| count(to).saturating_sub(count(from));
    let (finds, open_close, close) = (
        delta(|a| a.ref_find_first_calls),
        delta(|a| a.ref_open_close_calls),
        delta(|a| a.ref_close_calls),
    );
    let read = delta(|a| a.ref_find_first_store);
    let without = DataAccess {
        store: to.store.saturating_sub(read),
        ref_find_first_store: from.ref_find_first_store,
        ref_find_first_calls: from.ref_find_first_calls,
        ref_open_close_calls: from.ref_open_close_calls,
        ref_close_calls: from.ref_close_calls,
        ref_calls: to.ref_calls.saturating_sub(open_close),
        other_calls: to.other_calls.saturating_sub(finds),
        page_calls: from.page_calls,
        ..*to
    };
    (without == *from && finds == 1 && open_close == close + 1 && close <= 1)
        .then_some(Interval::RefFindFirst { closed: close == 1 })
}

/// What AL code reached between two transaction ends, as the cells of corpus PRs 1465, 1468 and 1572 reach it.
#[derive(Debug, Clone, Copy, PartialEq, Eq, Default)]
pub enum Interval {
    /// Nothing: no table, no table call, no other call counted (NumberSequence calls are not).
    #[default]
    Untouched,
    /// RecordRef.Open and RecordRef.Close alone, which read no table (PR 1468 OpenOnly, SqRecordRefFail.al:141).
    OpenClose,
    /// Record calls that wrote a table ([`Reached::RecordWrites`]).
    RecordWrite,
    /// Record.SetRange and one Record.FindLast ([`reads_by_find_last`]).
    FindLast,
    /// `finds` Record.FindFirst calls (one at least), `set_filters` Record.SetFilter calls, after
    /// Record.ReadIsolation(IsolationLevel::UpdLock) (`upd_lock`) or not ([`find_firsts`]).
    FindFirst {
        set_filters: u64,
        finds: u64,
        upd_lock: bool,
    },
    /// One Record.SetFilter alone, which reads no table ([`find_firsts`]).
    FilterOnly,
    /// RecordRef.Open and one RecordRef.FindFirst, then RecordRef.Close (`closed`) or not ([`ref_find_first`]).
    RefFindFirst { closed: bool },
    /// RecordRef table calls that read or wrote a table, beside Record calls ([`Reached::RefReads`],
    /// [`Reached::RefWrites`]).
    Ref,
    /// As `Ref`, with exactly the RecordRef.ReadIsolation and SetLoadFields calls of the helper of PR 1572 for a sequence
    /// it does not find (GetLastEntryNoFromTable, SqFailedSeqFixture.al:189, called by :116 and :176); `writes`: a table
    /// was written.
    Helper { writes: bool },
    /// Record.Init and Record.Insert on a temporary Record alone (`Help.TempWrite`, RcFixture.al:126-133 of corpus PR 1827,
    /// cell RC6).
    TemporaryInsert,
    /// Anything else.
    Unknown,
}

/// [`Interval::TemporaryInsert`] when the calls between `from` and `to` were Record.Init and Record.Insert on a temporary
/// Record and nothing else (a Page or TestPage call neither), else [`Interval::Unknown`].
fn temporary_inserts(from: &DataAccess, to: &DataAccess) -> Interval {
    let inserts = to.temporary_insert_calls.saturating_sub(from.temporary_insert_calls);
    let without = DataAccess {
        record_calls: to.record_calls.saturating_sub(inserts),
        temporary_record_calls: to.temporary_record_calls.saturating_sub(inserts),
        temporary_insert_calls: from.temporary_insert_calls,
        ..*to
    };
    match without == *from {
        true => Interval::TemporaryInsert,
        false => Interval::Unknown,
    }
}

impl Interval {
    pub fn of(from: &DataAccess, to: &DataAccess) -> Interval {
        let delta = |count: fn(&DataAccess) -> u64| count(to).saturating_sub(count(from));
        if delta(|a| a.temporary_record_calls) > 0 {
            return temporary_inserts(from, to);
        }
        let loads = RefLoads {
            read_uncommitted: delta(|a| a.ref_loads.read_uncommitted),
            upd_lock: delta(|a| a.ref_loads.upd_lock),
            other_isolation: delta(|a| a.ref_loads.other_isolation),
            set_load_fields: delta(|a| a.ref_loads.set_load_fields),
        };
        if loads != RefLoads::default() {
            // Exactly the two GetLastEntryNoFromTable calls the helper makes for a sequence it does not find (ValidateSeqNo
            // with ReadUncommitted, then CreateNewTableSequence with UpdLock, each with one SetLoadFields), as in S1V, S1Z,
            // S1A and S2E; these calls are other calls, and what else ran must be what `Ref` names.
            let helper = RefLoads {
                read_uncommitted: 1,
                upd_lock: 1,
                other_isolation: 0,
                set_load_fields: 2,
            };
            if loads != helper {
                return Interval::Unknown;
            }
            let others = DataAccess {
                other_calls: to
                    .other_calls
                    .saturating_sub(helper.read_uncommitted + helper.upd_lock + helper.set_load_fields),
                ..*to
            };
            return match Reached::of(from, &others) {
                Reached::RefReads => Interval::Helper { writes: false },
                Reached::RefWrites => Interval::Helper { writes: true },
                _ => Interval::Unknown,
            };
        }
        if let Some(interval) = find_firsts(from, to).or_else(|| ref_find_first(from, to)) {
            return interval;
        }
        match Reached::of(from, to) {
            Reached::Nothing => Interval::Untouched,
            Reached::RefOpenOnly => Interval::OpenClose,
            Reached::RecordWrites => Interval::RecordWrite,
            Reached::RecordReads if reads_by_find_last(from, to) => Interval::FindLast,
            Reached::RefReads | Reached::RefWrites => Interval::Ref,
            _ => Interval::Unknown,
        }
    }

    /// What was reached over this interval and then `next`: two intervals that each reached something are not measured.
    pub fn then(self, next: Interval) -> Interval {
        match (self, next) {
            (Interval::Untouched, other) | (other, Interval::Untouched) => other,
            _ => Interval::Unknown,
        }
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    fn access(store: u64, table_store: u64, table_writes: u64, record_calls: u64, other_calls: u64) -> DataAccess {
        DataAccess {
            store,
            table_store,
            table_writes,
            record_calls,
            other_calls,
            ..DataAccess::default()
        }
    }

    fn by_ref(a: DataAccess, ref_store: u64, ref_calls: u64) -> DataAccess {
        DataAccess {
            ref_store,
            ref_calls,
            ..a
        }
    }

    #[test]
    fn temporary_init_and_insert_alone_are_the_temporary_insert_of_rc6() {
        let from = access(5, 3, 1, 2, 1);
        let temp = |calls: u64, inserts: u64, a: DataAccess| DataAccess {
            record_calls: a.record_calls + calls,
            temporary_record_calls: calls,
            temporary_insert_calls: inserts,
            ..a
        };
        assert_eq!(Interval::of(&from, &temp(2, 2, from)), Interval::TemporaryInsert);
        // Another temporary Record call, a table read beside them or a page call: not measured.
        assert_eq!(Interval::of(&from, &temp(3, 2, from)), Interval::Unknown);
        assert_eq!(
            Interval::of(&from, &temp(2, 2, access(6, 4, 1, 2, 1))),
            Interval::Unknown
        );
        let paged = DataAccess {
            page_calls: 1,
            ..temp(2, 2, from)
        };
        assert_eq!(Interval::of(&from, &paged), Interval::Unknown);
    }

    #[test]
    fn find_first_and_set_filter_alone_are_the_read_cells_of_pr_1833() {
        let from = access(5, 3, 1, 2, 1);
        let calls = |finds: u64, set_filters: u64, read: u64| DataAccess {
            store: from.store + read,
            table_store: from.table_store + read,
            find_first_store: read,
            find_first_calls: finds,
            set_filter_calls: set_filters,
            record_calls: from.record_calls + finds + set_filters,
            ..from
        };
        let find = |set_filters, finds| Interval::FindFirst {
            set_filters,
            finds,
            upd_lock: false,
        };
        // Found (RC4) or not (RC22: no read counted), with a filter or not (RC23), twice (RC24).
        assert_eq!(Interval::of(&from, &calls(1, 1, 2)), find(1, 1));
        assert_eq!(Interval::of(&from, &calls(1, 1, 0)), find(1, 1));
        assert_eq!(Interval::of(&from, &calls(1, 0, 1)), find(0, 1));
        assert_eq!(Interval::of(&from, &calls(2, 1, 2)), find(1, 2));
        assert_eq!(Interval::of(&from, &calls(0, 1, 0)), Interval::FilterOnly);
        // Another Record call, or a read outside the FindFirst.
        let other = DataAccess {
            record_calls: calls(1, 1, 2).record_calls + 1,
            ..calls(1, 1, 2)
        };
        assert_eq!(Interval::of(&from, &other), Interval::Unknown);
        let outside = DataAccess {
            store: calls(1, 0, 1).store + 1,
            ..calls(1, 0, 1)
        };
        assert_eq!(Interval::of(&from, &outside), Interval::Unknown);
    }

    #[test]
    fn recordref_open_and_find_first_are_the_ref_cells_of_pr_1833() {
        let from = access(5, 3, 1, 2, 1);
        let calls = |close: u64, read: u64| DataAccess {
            store: from.store + read,
            ref_calls: 1 + close,
            ref_open_close_calls: 1 + close,
            ref_close_calls: close,
            ref_find_first_calls: 1,
            ref_find_first_store: read,
            other_calls: from.other_calls + 1,
            ..from
        };
        assert_eq!(
            Interval::of(&from, &calls(1, 1)),
            Interval::RefFindFirst { closed: true }
        );
        assert_eq!(
            Interval::of(&from, &calls(0, 0)),
            Interval::RefFindFirst { closed: false }
        );
        // Another call beside them.
        let more = DataAccess {
            other_calls: calls(1, 1).other_calls + 1,
            ..calls(1, 1)
        };
        assert_eq!(Interval::of(&from, &more), Interval::Unknown);
    }

    #[test]
    fn only_table_access_inside_record_calls_is_record_access() {
        let from = access(5, 3, 1, 2, 1);
        assert_eq!(Reached::of(&from, &from), Reached::Nothing);
        assert_eq!(Reached::of(&from, &access(9, 7, 1, 4, 1)), Reached::RecordReads);
        assert_eq!(Reached::of(&from, &access(9, 7, 2, 4, 1)), Reached::RecordWrites);
        // A Record call that reached no table (a temporary record, Init).
        assert_eq!(Reached::of(&from, &access(5, 3, 1, 3, 1)), Reached::Other);
        // A table read outside a Record call (a page, a native).
        assert_eq!(Reached::of(&from, &access(9, 6, 2, 4, 1)), Reached::Other);
        // A RecordRef method no cell of corpus PR 1468 calls, a Query or session builtin call.
        assert_eq!(Reached::of(&from, &access(9, 7, 2, 4, 2)), Reached::Other);
    }

    #[test]
    fn recordref_table_calls_are_told_apart_from_record_calls() {
        let from = access(5, 3, 1, 2, 1);
        let open_close = |a: DataAccess, n: u64| DataAccess {
            ref_open_close_calls: n,
            ..a
        };
        // Open and Close only.
        assert_eq!(
            Reached::of(&from, &open_close(by_ref(from, 0, 2), 2)),
            Reached::RefOpenOnly
        );
        // Open, Close and RecordRef calls that read no table (KeyIndex, FieldRef.SetRange or Value, GetTable and Number).
        assert_eq!(Reached::of(&from, &open_close(by_ref(from, 0, 4), 2)), Reached::Other);
        assert_eq!(Reached::of(&from, &by_ref(from, 0, 2)), Reached::Other);
        // Open and Close, and a Record write: the RecordRef calls read and wrote no table.
        assert_eq!(
            Reached::of(&from, &open_close(by_ref(access(9, 7, 2, 3, 1), 0, 2), 2)),
            Reached::Other
        );
        // Open and Close, and a Record call that reached no table.
        assert_eq!(Reached::of(&from, &by_ref(access(5, 3, 1, 3, 1), 0, 2)), Reached::Other);
        // Every read through a RecordRef.
        assert_eq!(
            Reached::of(&from, &by_ref(access(9, 7, 1, 2, 1), 4, 3)),
            Reached::RefReads
        );
        // Reads through a RecordRef and through a Record.
        assert_eq!(Reached::of(&from, &by_ref(access(9, 7, 1, 3, 1), 2, 3)), Reached::Other);
        // A RecordRef read and a Record write (GetNewRecNo, then Insert).
        assert_eq!(
            Reached::of(&from, &by_ref(access(9, 7, 2, 3, 1), 2, 3)),
            Reached::RefWrites
        );
        // CompanyName counts only beside a RecordRef read (GetNewLineNo).
        let named = |a: DataAccess| DataAccess {
            company_name_calls: 1,
            ..a
        };
        assert_eq!(
            Reached::of(&from, &named(by_ref(access(9, 7, 2, 3, 1), 2, 3))),
            Reached::RefWrites
        );
        assert_eq!(Reached::of(&from, &named(access(9, 7, 2, 4, 1))), Reached::Other);
        assert_eq!(
            Reached::of(&from, &named(open_close(by_ref(from, 0, 2), 2))),
            Reached::Other
        );
    }
}
