//! A Modify through a copy of a row of this company, after ChangeCompany onto the other company's row of the same key.
//!
//! BC raises DB:RecordChanged: the buffer holds the row version of this company's row, and the other company's row
//! carries a newer one (corpus:"LT BIU Probe", record/lt-blob-field-assign/BlobInsertUnloadedOrigin.al:273 M7_ChangeCompanyModify).
//! Measured for one shape only: a Modify of a database record that read by Get a row written in the open transaction (copied by assignment, no Modify of
//! its own), whose other-company row version is newer than the buffer's. Every other shape keeps `stale_verdict`'s answer.

use super::*;

impl Session {
    /// Whether the Modify `write` through `rec` (row version `mine`, the stored row of the other company `theirs`) is the
    /// measured shape above, which BC refuses. Entry points: `Session::stale_verdict`.
    pub(super) fn other_company_modify_refused(rec: &Rec, mine: i64, theirs: i64, write: StaleWrite) -> bool {
        let r = rec.borrow();
        matches!(write, StaleWrite::Modify { run_trigger: false })
            && r.change_company_called
            && r.company.is_some()
            && !r.temporary
            && theirs > mine
            && r.row_origin.is_some_and(|o| {
                o.version == mine
                    && o.own_write
                    && o.read_in_write_tx
                    && !o.own_modified
                    && !o.from_find
                    && !o.lock_only
                    && o.read_by == al_builtins::value::ReadBy::Get
            })
    }
}
