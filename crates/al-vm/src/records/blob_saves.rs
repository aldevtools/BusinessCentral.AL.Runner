//! What an Insert or a Modify stores from a record's Blobs, and the Blob bookkeeping after an Insert: the one owner of
//! the rule that a Blob the record never loaded is not written (issue 9286).
//!
//! A Blob whose stored content the record never loaded (a read without CalcFields, or a copy of such a record) shows
//! HasValue true and empty text in BC (corpus:"LT BC3 Record Moves"/ByValue_Get by value, corpus:"LT BC3 Record Moves"/Copy_Get Copy, the file header of corpus:"LT BC3 FieldRef Into" a temporary row;
//! corpus:"LT PnA Blob AssignRename"/Assign_Stored an assignment). The corpus probe of pull request 1631 (merged, not pinned yet:
//! record/lt-blob-field-assign/BlobInsertUnloaded.al, 31 tests, measured on a local Business Central and on every
//! supported major by the corpus CI) measured that Insert and Modify never write such a Blob. Until it is pinned the
//! rule runs through the assumption `blob-never-loaded-not-stored`, marked only where it changes what is stored or
//! read.

use super::*;

/// What [`Session`] keeps for this rule.
#[derive(Debug, Default)]
pub(crate) struct BlobSaves {
    /// The test codeunit runs under TestIsolation = Codeunit (al-testrun `enter_test_codeunit`), the isolation of test
    /// runner 130450 under which codeunit 73783 S3 is measured.
    isolation_codeunit: bool,
}

impl BlobSaves {
    /// Whether nothing is set: no isolation noted.
    pub(crate) fn is_default(&self) -> bool {
        !self.isolation_codeunit
    }
}

impl Session {
    /// Sets whether the test codeunit runs under TestIsolation = Codeunit.
    pub fn set_isolation_codeunit(&mut self, on: bool) {
        self.blob_saves.isolation_codeunit = on;
    }

    /// The test codeunit runs under TestIsolation = Codeunit.
    pub(crate) fn isolation_codeunit(&self) -> bool {
        self.blob_saves.isolation_codeunit
    }

    /// The temporary read a load runs is Get, GetBySystemId, any form of Find, or Next. Measured for the AL record methods
    /// before the T12 form (a new key and Insert, no Rename) and before a copy and its Insert (BlobInsertUnloaded.al T12,
    /// T13, I2; BlobInsertUnloadedTemp.al:286 of corpus pull request 1670, merged at 06dc758f, not pinned yet;
    /// BlobInsertUnloadedTempForms.al of corpus pull request 2436, merged, not pinned yet: T12_FindSet to T12_RecordRefGet, C_FindSet to
    /// C_FindMinus, H_Copy to H_SourceCleared), and for the platform, which runs the same methods: a report's dataitem loop
    /// and a page's opening and navigation (BlobReadByPlatform.al of corpus pull request 2451, merged, not pinned yet: Report_*, Page_*).
    /// Its Blobs carry `BlobBuf::temp_read`. An XMLport pass loads its rows itself ([`Session::mark_pass_read`]).
    pub(crate) fn measured_temp_read(&self) -> bool {
        self.get_load || self.sysid_load || self.find_load.is_some()
    }

    /// `rec` holds the row an XMLport export's pass just loaded: its unloaded temporary Blobs count as a measured read's, in the
    /// row's trigger and after the pass (BlobReadByPlatform.al XmlPort_First_Copy to XmlPort_After_Rekey).
    pub(crate) fn mark_pass_read(rec: &Rec) {
        for v in rec.borrow().fields.iter() {
            if let Value::Blob(b) = v
                && b.borrow().temp_row
            {
                b.borrow_mut().temp_read = true;
            }
        }
    }

    /// A Blob that holds stored content the record never loaded, and that no stream wrote since. A temporary row's Blob
    /// counts only when a measured read handed it out (`BlobBuf::temp_read`, [`Session::measured_temp_read`]).
    fn never_loaded(v: &Value) -> bool {
        Self::unloaded_content(v) && matches!(v, Value::Blob(b) if { let b = b.borrow(); !b.temp_row || b.temp_read })
    }

    /// A Blob that holds stored content it never loaded, and that no stream wrote since, whatever read handed it out.
    fn unloaded_content(v: &Value) -> bool {
        matches!(v, Value::Blob(b) if { let b = b.borrow(); !b.loaded && !b.written && !b.bytes.is_empty() })
    }

    /// Before an Insert stores `stored`, the row of `rec`: a Blob the record never loaded ([`Session::never_loaded`])
    /// is not stored. A database row gets no Blob content (BlobInsertUnloaded.al codeunit 73781 C01 to C10: :=, the
    /// same variable under a new key, Delete and Insert, Copy, a by-value parameter, a Variant, a RecordRef, FindFirst,
    /// FindSet, SetLoadFields; codeunit 73782 I2 a temporary row copied into a database record, G1 another company's
    /// source and the reverse, R3 another company's source copied with := without switching back, which lands in the
    /// session's company; codeunit 73783 of BlobInsertUnloadedOrigin.al, corpus pull request 1654, O1 to O6 the reads
    /// FindLast, Find('-'), Find('='), Find('+'), Next, a RecordRef FindFirst with RecordRef.Insert, O6b, and a record
    /// RecordRef.SetTable filled, O7). The stored Blob
    /// carries `BlobBuf::never_loaded_insert`, so a later read of the row is flagged. A temporary row keeps the buffer,
    /// which answers HasValue Yes until CalcFields loads it empty (T12, T13; I1 a database row copied into a temporary
    /// record). Then the Blobs are marked as an Insert's ([`Session::mark_blobs_inserted`]). Answers the positions of
    /// those Blobs, which [`Session::blobs_after_insert`] marks once the Insert stored the row.
    pub(crate) fn blobs_to_insert(&self, rec: &Rec, stored: &mut [Value]) -> Vec<usize> {
        if !rec.borrow().fields.iter().any(Self::never_loaded) {
            Self::mark_blobs_inserted(rec, stored, true);
            return Vec::new();
        }
        let positions: Vec<usize> = (rec.borrow().fields.iter().enumerate())
            .filter(|(_, v)| Self::never_loaded(v))
            .map(|(i, _)| i)
            .collect();
        if !rec.borrow().temporary {
            for &i in &positions {
                let empty = al_builtins::stream::new_blob();
                empty.borrow_mut().never_loaded_insert = true;
                stored[i] = Value::Blob(empty);
            }
        }
        Self::mark_blobs_inserted(rec, stored, true);
        positions
    }

    /// The record's own Blob an Insert did not store (`never_loaded_insert`) keeps answering HasValue Yes and reading
    /// empty at its CalcFields (I4), also after a Modify or a second Insert (codeunit 73783 S1, S6), while the row's
    /// Blob is still empty: another variable's write reloads that Blob (S2, S2b), and after Delete (no row, S4) or Get
    /// (a new buffer, S5) CalcFields reads the row. A Commit since the Insert does not end it (S3), as measured under
    /// TestIsolation = Codeunit (test runner 130450) inside a test method; under another isolation, in the runner's own
    /// code (OnBeforeTestRun, OnAfterTestRun), or with no row version to tell, a
    /// Commit since the Insert is not measured, and CalcFields reads the row, which the Insert left without a Blob.
    pub(crate) fn unloaded_view_kept(&self, rec: &Rec, row_blob: Option<&Value>) -> bool {
        matches!(row_blob, Some(Value::Blob(b)) if b.borrow().bytes.is_empty())
            && ((self.blob_saves.isolation_codeunit && self.in_test_codeunit)
                || rec.borrow().row_origin.is_some_and(|o| o.commits == self.commits))
    }

    /// Before a Modify of a database record stores `stored` over the row `old`: a Blob the record never loaded
    /// ([`Session::never_loaded`]) leaves the row's Blob as it is (BlobInsertUnloaded.al C11 a copy under the key of
    /// another row; codeunit 73782 M1 the key it was read under, M2 a stale buffer whose row another variable changed,
    /// M3 Insert then Modify of the same variable, R1 a row another variable cleared; codeunit 73783 M4 Modify(true),
    /// M5 RecordRef.Modify, M6 a by-value copy modified in the callee; BlobInsertUnloadedTempForms.al of corpus pull request
    /// 2436 H_DatabaseModify_FindSet and H_DatabaseModify_Get, a copy of a temporary row). The row as it was read holds the same bytes
    /// (corpus:"LT BC3 Record Moves"/ByValue_Get#'bv get row' `bv get row`). A temporary record does the same, whatever its key, filters and
    /// source: a stale read (BlobReadByPlatform.al SharedTable_Get_StaleModify, SharedTable_FindSet_StaleModify; BlobModifyUnloadedTemp.al
    /// of corpus pull request 2465, open, Stale_*), another row's key (Stale_OtherRowsKey), and a copy of another record by := or Copy
    /// (Other_*, Shared_*, Database_Assign_*). A row an Insert or Rename left without content stays empty (LeftEmpty_*). A record that
    /// called ChangeCompany (M7) is not served and stores as before. A database row's Blob that the Modify leaves as it was keeps the row's
    /// `never_loaded_insert` ([`Session::keep_row_mark`]). Then the Blobs are marked as not an Insert's.
    pub(crate) fn blobs_to_modify(&self, rec: &Rec, stored: &mut [Value], old: Option<&[Value]>) {
        // Not served: a record that called ChangeCompany (M7, BC raises DB:RecordChanged, the runner modifies the row).
        let measured = !rec.borrow().change_company_called;
        // A database table's row holds its own copy of each Blob (`to_store`).
        if let (Some(old), true) = (old, rec.borrow().temp_id.is_none()) {
            Self::keep_row_mark(rec, stored, old);
        }
        if let (Some(old), true) = (old, measured) {
            for (i, v) in rec.borrow().fields.iter().enumerate() {
                let (Value::Blob(b), Value::Blob(o)) = (v, &old[i]) else {
                    continue;
                };
                // A temporary row left without content holds the bytes it was inserted with.
                let differs = b.borrow().bytes != o.borrow().bytes || o.borrow().never_loaded_insert;
                if Self::never_loaded(v) && differs {
                    al_builtins::assumptions::assume(al_builtins::assumptions::Assumption::BlobNeverLoadedNotStored);
                    let kept = al_builtins::stream::copy_blob(o, true);
                    // A row the assumption stored with no Blob keeps the mark that flags its reads.
                    kept.borrow_mut().never_loaded_insert = o.borrow().never_loaded_insert;
                    // A read of a temporary row gets its own copy, not the row's Blob (`load`).
                    kept.borrow_mut().persisted = rec.borrow().temp_id.is_some();
                    stored[i] = Value::Blob(kept);
                }
            }
        }
        Self::mark_blobs_inserted(rec, stored, false);
    }

    /// A row Blob the assumption stored with no content (`never_loaded_insert`) that the Modify stores again as it was:
    /// the record's Blob holds the row's bytes and no stream wrote it. Its copy in `stored` (`to_store` drops the mark)
    /// keeps the mark, so a read of the row in a later test is still flagged. An empty buffer counts, which
    /// [`Session::never_loaded`] skips.
    fn keep_row_mark(rec: &Rec, stored: &[Value], old: &[Value]) {
        for (i, v) in rec.borrow().fields.iter().enumerate() {
            let (Value::Blob(b), Value::Blob(o), Value::Blob(s)) = (v, &old[i], &stored[i]) else {
                continue;
            };
            let (b, o) = (b.borrow(), o.borrow());
            if o.never_loaded_insert && !b.written && b.bytes == o.bytes {
                s.borrow_mut().never_loaded_insert = true;
            }
        }
    }

    /// After an Insert stored the row of `rec`: its Blobs count as saved ([`Session::clear_blob_written`]), the table
    /// notes an empty one ([`Session::note_empty_blob_insert`]), and the content a temporary record stored is
    /// persisted, as one a Modify stored (see Rename). The Blobs at `never_loaded` ([`Session::blobs_to_insert`]) get
    /// `never_loaded_insert` only here, and the test is flagged only here: a failed Insert leaves no mark and no flag
    /// (codeunit 73783 F1 to F4).
    pub(crate) fn blobs_after_insert(rec: &Rec, t: &TableDef, empty_blob: bool, never_loaded: &[usize]) {
        for &i in never_loaded {
            al_builtins::assumptions::assume(al_builtins::assumptions::Assumption::BlobNeverLoadedNotStored);
            if let Value::Blob(b) = &rec.borrow().fields[i] {
                let mut b = b.borrow_mut();
                b.inserted = false;
                b.never_loaded_insert = true;
            }
        }
        Self::note_empty_blob_insert(rec, t, empty_blob);
        Self::clear_blob_written(rec);
        if rec.borrow().temp_id.is_some() {
            for v in &rec.borrow().fields {
                if let Value::Blob(b) = v {
                    b.borrow_mut().persisted = true;
                }
            }
        }
    }

    /// The Blob the temporary record holds at position `i` after its Rename, from `old`, the fields before it: the
    /// field's default, as before; but a Blob any temporary read handed out unloaded (`BlobBuf::temp_row`) and that no
    /// stream wrote since stays an unloaded Blob with its bytes, marked `never_loaded_insert`. Right after the Rename
    /// it answers HasValue Yes, reads empty and gives its Length; CalcFields loads it empty (corpus pull request 1670,
    /// BlobInsertUnloadedTemp.al:110, :151). After a new key and Insert, or after a Modify, the row answers HasValue
    /// Yes before CalcFields and No and empty after it, and the record reads empty (1654 T1, T2; 1670 :174 FindFirst,
    /// :195 FindSet and Next, :362 FindLast, :383, :404, :425 Find, :264, :447 and :217 GetBySystemId, the last of the
    /// null Guid through assumption `temp-getbysystemid-null-first-row`; corpus pull request 1676, merged at 9347724e,
    /// not pinned yet, BlobInsertUnloadedTempReads.al T1_FindLess, T1_FindGreater, T1_NextWithoutFindSet,
    /// T1_RecordRefFindFirst, T1_RecordRefGet, T1_FindEqualsKeyNotSet, T1_FindSetNoNext, T1_RecordRefFindSet; the
    /// record's own Blob right after the Rename: R1_FindSetNext, R1_FindLast, R1_FindLess, R1_FindGreater,
    /// R1_NextWithoutFindSet, R1_GetBySystemIdGiven, R1_RecordRefFindFirst, R1_RecordRefGet). Measured: every temporary
    /// read in the T1 and R1d forms; the R1 form after Get and FindFirst (1670) and the eight reads above.
    pub(crate) fn renamed_blob(&mut self, old: &[Value], t: &TableDef, i: usize) -> Value {
        match &old[i] {
            Value::Blob(b) if Self::unloaded_content(&old[i]) && b.borrow().temp_row => {
                al_builtins::assumptions::assume(al_builtins::assumptions::Assumption::BlobNeverLoadedNotStored);
                let kept = al_builtins::stream::copy_blob_temp_row(b);
                {
                    let mut k = kept.borrow_mut();
                    k.never_loaded_insert = true;
                    k.temp_read = true;
                }
                Value::Blob(kept)
            }
            _ => self.default_value(&t.fields[i].ty),
        }
    }

    /// The Blob the renamed row of a temporary record stores, from the record's Blob `b` before the Rename: its copy,
    /// as before. A Blob a temporary read handed out unloaded is marked `never_loaded_insert`, so the renamed row
    /// answers HasValue Yes until CalcFields loads it empty (corpus pull request 1670, BlobInsertUnloadedTemp.al:478,
    /// after Get; corpus pull request 1676, merged at 9347724e, not pinned yet, BlobInsertUnloadedTempReads.al
    /// R1d_FindFirst, R1d_FindSetNext, R1d_FindLast, R1d_GetBySystemIdGiven, R1d_FindMinus, R1d_FindPlus,
    /// R1d_FindEquals, R1d_FindLess, R1d_FindGreater, R1d_NextWithoutFindSet, R1d_RecordRefFindFirst, R1d_RecordRefGet,
    /// R1d_FindEqualsKeyNotSet, R1d_FindSetNoNext and R1d_RecordRefFindSet, after the other reads;
    /// R1d_GetBySystemIdNull after GetBySystemId of the null Guid, which reads the first row through assumption
    /// `temp-getbysystemid-null-first-row`).
    pub(crate) fn renamed_row_blob(b: &al_builtins::stream::BlobRef) -> al_builtins::stream::BlobRef {
        let kept = al_builtins::stream::copy_blob(b, false);
        if b.borrow().temp_row && Self::unloaded_content(&Value::Blob(b.clone())) {
            al_builtins::assumptions::assume(al_builtins::assumptions::Assumption::BlobNeverLoadedNotStored);
            kept.borrow_mut().never_loaded_insert = true;
        }
        kept
    }

    /// The positions of the Blob fields of a database record's row `old` before a Rename (none for a temporary record):
    /// the variable shows no value in any of them after it (`record_op_inner`'s Rename arm cites the cells).
    pub(crate) fn renamed_database_blobs(rec: &Rec, old: &[Value]) -> Vec<usize> {
        if rec.borrow().temporary {
            return Vec::new();
        }
        (0..old.len()).filter(|&i| matches!(old[i], Value::Blob(_))).collect()
    }

    /// Marks the Blobs that hold content, in the stored row and in the record, as stored by an `Insert` (`inserted`) or
    /// not (a `Modify`).
    fn mark_blobs_inserted(rec: &Rec, stored: &[Value], inserted: bool) {
        for v in stored.iter().chain(rec.borrow().fields.iter()) {
            if let Value::Blob(b) = v {
                let mut b = b.borrow_mut();
                b.inserted = inserted && !b.bytes.is_empty();
            }
        }
    }
}
