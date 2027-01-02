//! The errors of Inserts that come out later (`OpenTx::deferred_insert`): BC keeps one per table, and a second error of the same
//! table is lost (assumption `stored-decimal-range`, cells `two tables *` and `one table *`). Entry point: [`DeferredInserts`];
//! `insert_buffer.rs` decides what is deferred and which access raises it.

use al_builtins::native::AlError;
use al_builtins::value::Value;

/// What the error of a deferred Insert is (`OpenTx::deferred_insert`).
#[derive(Clone, Copy, PartialEq, Eq, Debug)]
pub(crate) enum DeferredKind {
    /// A duplicate key (`record_op_inner`).
    DuplicateKey,
    /// A Date or DateTime of this kind that its SQL column cannot hold (`sql_range.rs` `insert_sql_range`).
    SqlRange(crate::sqltime::BadKind),
    /// A Decimal past the range of its field (`stored_decimal_range.rs`).
    DecimalRange,
}

/// The error of an Insert that comes out later: at the next access to the table, at a Commit or at the end of the test.
#[derive(Clone, Debug)]
pub(crate) struct DeferredInsert {
    /// The table (object index).
    pub(crate) table: usize,
    pub(crate) error: AlError,
    pub(crate) kind: DeferredKind,
    /// The host page (its address) whose save at a part call left the error (`pages/part_call_stores_pending.rs`).
    pub(crate) left_by_page: Option<usize>,
    /// How many calls ran when the Insert left it (`Session::call_stack`): the frame of the statement, which
    /// `Session::pending_at_assert_end` compares with the frame of an `asserterror`.
    pub(crate) frames: usize,
    /// Whether the error of another table was deferred already: main kept that one alone.
    pub(super) beside_another: bool,
    /// The rows AL code queued into the table after it, by company and primary key: the queue ends at the error, so they do not
    /// reach the database, and those before it do (cells `one table * caught`).
    pub(super) rows_after: Vec<(Option<String>, Vec<Value>)>,
}

/// The deferred errors of the open transaction, at most one per table, in the order they came.
#[derive(Clone, Debug, Default)]
pub(crate) struct DeferredInserts(Vec<DeferredInsert>);

impl DeferredInserts {
    pub(crate) fn is_empty(&self) -> bool {
        self.0.is_empty()
    }

    pub(crate) fn iter(&self) -> impl Iterator<Item = &DeferredInsert> {
        self.0.iter()
    }

    /// The error of table `table` (object index).
    pub(crate) fn of(&self, table: u32) -> Option<&DeferredInsert> {
        self.0.iter().find(|d| d.table == table as usize)
    }

    /// Whether an error of kind `kind` is deferred, of any table.
    pub(crate) fn has(&self, kind: DeferredKind) -> bool {
        self.0.iter().any(|d| d.kind == kind)
    }

    /// Adds the error of a table that has none.
    pub(super) fn push(&mut self, d: DeferredInsert) {
        debug_assert!(self.0.iter().all(|o| o.table != d.table));
        self.0.push(d);
    }

    /// Takes the oldest error `which` holds for.
    pub(crate) fn take_if(&mut self, which: impl Fn(&DeferredInsert) -> bool) -> Option<DeferredInsert> {
        let i = self.0.iter().position(which)?;
        Some(self.0.remove(i))
    }

    /// Takes the error of table `table` (object index).
    pub(super) fn take_of(&mut self, table: u32) -> Option<DeferredInsert> {
        self.take_if(|d| d.table == table as usize)
    }

    /// Whether an error other than the range error of a Decimal is deferred, of any table. Code that no cell has beside a range error
    /// (a page's save, its close and its actions, the body of an `asserterror`) asks this, and behaves as if that error were not there.
    pub(crate) fn has_other_than_range(&self) -> bool {
        self.0.iter().any(|d| d.kind != DeferredKind::DecimalRange)
    }

    /// Whether the error of a Date or DateTime is deferred, of any table.
    pub(super) fn has_date(&self) -> bool {
        self.0.iter().any(|d| matches!(d.kind, DeferredKind::SqlRange(_)))
    }

    /// Takes the error of the table that `order` puts first. Without a range error among them the order is not measured: the oldest.
    pub(super) fn take_first_by(&mut self, order: impl Fn(u32) -> usize) -> Option<DeferredInsert> {
        let by_queue = self.has(DeferredKind::DecimalRange);
        let i = (0..self.0.len()).min_by_key(|&i| if by_queue { order(self.0[i].table as u32) } else { i })?;
        Some(self.0.remove(i))
    }

    /// Notes that the row with the primary key `key` went into the queue of `table` in `company`.
    pub(super) fn row_queued(&mut self, table: u32, company: &Option<String>, key: &[Value]) {
        if let Some(d) = self.0.iter_mut().find(|d| d.table == table as usize) {
            d.rows_after.push((company.clone(), key.to_vec()));
        }
    }

    /// Notes that the save of page `host` at a part call left the errors after the first `before`.
    pub(crate) fn left_by_page_after(&mut self, before: usize, host: usize) {
        for d in self.0.iter_mut().skip(before) {
            d.left_by_page = Some(host);
        }
    }

    pub(crate) fn len(&self) -> usize {
        self.0.len()
    }
}
