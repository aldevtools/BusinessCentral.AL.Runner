//! Temporary rows whose SystemRowVersion AL code reads as 0: the row versions that mark them, and the one owner of the
//! reads that show the field.
//!
//! BC: a temporary Record reads SystemRowVersion 0 before and after Insert(), after Modify() and after Get
//! (corpus:"REC RPU Probe"/Temporary_SystemRowVersion), and a temporary RecordRef reads field 0 as 0 after Insert() and
//! FindFirst(), as Code, Text and BigInteger (corpus:"LT FTS Timestamp Tests"/Field0_NotInsertedAndTemporary). This
//! runtime gives a temporary row a row version as it gives a database row one: the page client reads it as the row's
//! write identity (`Session::same_values`, `Session::write_mark`). The versions the two measured writes hand out are
//! noted in [`ZeroStamps`] (`note_zero_stamp`) and AL code reads them as 0 ([`Session::shown_row_version`]).
//!
//! The measured writes, each fact of the pins read by equality: a temporary record, no argument (RecordPathsUnpinned.al:506,
//! :509; FvcTimestampField.al:280), the statement form, and
//! - Insert through a Record or a RecordRef of a buffer whose SystemRowVersion is 0;
//! - Modify through a Record of a buffer whose SystemRowVersion is a noted version.
//!
//! Every other write keeps main's row version, which reads as it is (Rename, ModifyAll, an Insert or Modify with an
//! argument, RecordRef.Modify, the Boolean form, an Insert of a buffer that holds another version).
//!
//! The reads: `shown_row_version` answers the Record field read (`interp.rs` `read_record_field`) and `FieldRef.Value`
//! (`refs.rs`) of a temporary buffer, the reads the pins measure. A database buffer that holds a noted version (a copy
//! by `:=`, TransferFields or RecordRef.SetTable) is refused there. Every other read that shows the field refuses
//! through `refuse_zero_shown` (TestField and FieldError, an XMLport export, a page control, a DataCaptionFields
//! caption, Format of a FieldRef), and a find, CalcSums, DeleteAll, ModifyAll or page view that filters, sorts or sums on it through
//! `zero_stamp_find` and `zero_stamp_page_view`.

use super::*;
use crate::records::RecordOp;
use al_data::AccessContext;

/// The field id of SystemRowVersion.
const ROW_VERSION: u32 = 2_000_000_005;

/// The row versions of temporary rows AL code reads as 0 (see the module comment), as ranges of consecutive versions in
/// ascending order: the session hands out row versions in ascending order, so a new one goes at the end.
#[derive(Clone, Debug, Default, PartialEq)]
pub(crate) struct ZeroStamps(Vec<(i64, i64)>);

impl ZeroStamps {
    fn note(&mut self, v: i64) {
        match self.0.last_mut() {
            Some((_, end)) if *end + 1 == v => *end = v,
            _ => self.0.push((v, v)),
        }
    }

    fn holds(&self, v: i64) -> bool {
        let at = self.0.partition_point(|&(_, end)| end < v);
        self.0.get(at).is_some_and(|&(start, _)| start <= v)
    }

    /// Forgets the versions above `v`: the session's row versions start again after `v` (`Session::restore_baseline`).
    pub(crate) fn forget_above(&mut self, v: i64) {
        self.0.retain(|&(start, _)| start <= v);
        if let Some((_, end)) = self.0.last_mut() {
            *end = (*end).min(v);
        }
    }
}

/// The write that gave a temporary row its row version (`Session::note_zero_stamp`).
#[derive(Clone, Copy, PartialEq)]
pub(crate) enum StampWrite {
    Insert,
    Modify,
}

impl Session {
    /// Notes the row version `bump_row_version` just gave the buffer `rec` when the write is one the pins measure (see the
    /// module comment). `args`: the write's arguments, none in the measured statements (`Insert()`, `Modify()`; ModifyAll
    /// writes each row as `Modify(RunTrigger)`). `old`: what `bump_row_version` returned (the position and the buffer's
    /// version before the write).
    pub(super) fn note_zero_stamp(
        &mut self,
        rec: &Rec,
        write: StampWrite,
        args: &[Value],
        old: &Option<(usize, Value)>,
    ) {
        let Some((i, Value::BigInteger(before))) = old else {
            return;
        };
        let measured_before = match write {
            StampWrite::Insert => *before == 0,
            StampWrite::Modify => !self.through_recordref && !self.bulk_modify && self.zero_stamps.holds(*before),
        };
        let r = rec.borrow();
        if let (true, true, false, true, Value::BigInteger(v)) = (
            r.temporary,
            args.is_empty(),
            self.ret_used,
            measured_before,
            &r.fields[*i],
        ) {
            let v = *v;
            drop(r);
            self.zero_stamps.note(v);
        }
    }

    /// Whether field `pos` of the buffer `r` is SystemRowVersion and holds a noted version.
    fn holds_zero_stamp(&self, r: &RecordState, pos: usize) -> bool {
        if self.zero_stamps.0.is_empty() {
            return false;
        }
        let Some(&Value::BigInteger(v)) = r.fields.get(pos) else {
            return false;
        };
        self.engine
            .tables
            .get(r.table as usize)
            .and_then(|t| t.as_deref())
            .is_some_and(|t| t.fields.get(pos).is_some_and(|f| f.id == ROW_VERSION))
            && self.zero_stamps.holds(v)
    }

    /// The value AL code reads for field `pos` of the buffer `r`, when it is not the buffer's own: 0 for SystemRowVersion
    /// of a temporary buffer that holds a noted version. The one owner of that read: the Record field read (`interp.rs`)
    /// and `FieldRef.Value` (`refs.rs`) ask it. A database buffer that holds one is refused (a copy of a temporary row;
    /// what BC gives it is not measured).
    pub(crate) fn shown_row_version(&self, r: &RecordState, pos: usize) -> Result<Option<Value>, Signal> {
        if !self.holds_zero_stamp(r, pos) {
            return Ok(None);
        }
        if r.temporary {
            return Ok(Some(Value::BigInteger(0)));
        }
        unsupported("SystemRowVersion of a database record that holds a copy of a temporary row (not measured)")
    }

    /// Refuses `what`, a read of field `pos` of the buffer `r` that shows its value other than the two reads
    /// `shown_row_version` answers, when the field is SystemRowVersion and holds a noted version (not measured).
    pub(crate) fn refuse_zero_shown(&self, r: &RecordState, pos: usize, what: &str) -> Result<(), Signal> {
        if self.holds_zero_stamp(r, pos) {
            return unsupported(format!(
                "{what} of SystemRowVersion of a temporary row, which AL code reads as 0 (only the field read and FieldRef.Value are measured)"
            ));
        }
        Ok(())
    }

    /// A find or CalcSums of the temporary buffer `r` of table `t` (with the record's ad hoc key), read through `cx`, that
    /// filters, sorts or sums on SystemRowVersion while a row of the table holds a noted version: refused, the rows it
    /// finds, their order and the sum are not measured. Get, GetBySystemId and CalcFields do not read the record's filters
    /// or key. `sums`: the fields a CalcSums adds up.
    pub(crate) fn zero_stamp_find(
        &mut self,
        cx: &AccessContext,
        t: &TableDef,
        rec: &Rec,
        method: RecordOp,
        sums: &[usize],
    ) -> Result<(), Signal> {
        if matches!(method, RecordOp::Get | RecordOp::GetBySystemId | RecordOp::CalcFields) {
            return Ok(());
        }
        self.zero_stamp_rows_read(cx, t, rec, |version| sums.contains(&version))
    }

    /// A page whose view (its record's filters and key) or a TestFilter.SetFilter on field `filter` reads SystemRowVersion
    /// of the temporary page record `rec` while a row of the table holds a noted version: refused as `zero_stamp_find`.
    pub(crate) fn zero_stamp_page_view(&mut self, rec: &Rec, filter: Option<usize>) -> Result<(), Signal> {
        if !rec.borrow().temporary || self.zero_stamps.0.is_empty() {
            return Ok(());
        }
        let t = self.table(rec)?;
        let cx = self.cx_for(rec, &t)?;
        self.zero_stamp_rows_read(&cx, &t, rec, |version| filter == Some(version))
    }

    /// Refuses a read of the rows of the temporary table `t` through the record `rec` and `cx` whose filters or key, or
    /// `more`, name SystemRowVersion while a row of the table (in `rec`'s own store) holds a noted version.
    fn zero_stamp_rows_read(
        &mut self,
        cx: &AccessContext,
        t: &TableDef,
        rec: &Rec,
        more: impl Fn(usize) -> bool,
    ) -> Result<(), Signal> {
        if !rec.borrow().temporary || self.zero_stamps.0.is_empty() {
            return Ok(());
        }
        let Some(version) = t.fields.iter().position(|f| f.id == ROW_VERSION) else {
            return Ok(());
        };
        let reads = {
            let r = rec.borrow();
            r.filters.iter().any(|f| f.field == version)
                || t.keys.get(r.key).is_some_and(|k| k.contains(&version))
                || more(version)
        };
        if !reads {
            return Ok(());
        }
        let mut held = false;
        let stamps = self.zero_stamps.clone();
        self.each_row_of(Some(rec), cx, t, &[], |row| {
            held |= matches!(row.get(version), Some(Value::BigInteger(v)) if stamps.holds(*v));
            Ok(())
        })?;
        if held {
            return unsupported(format!(
                "a read that filters, sorts or sums on SystemRowVersion of a temporary table ({}) whose rows AL code reads as 0 (not measured)",
                t.name
            ));
        }
        Ok(())
    }
}

#[cfg(test)]
mod tests {
    use super::ZeroStamps;

    #[test]
    fn noted_versions_are_held_and_forgotten_above_a_version() {
        let mut z = ZeroStamps::default();
        for v in [3, 4, 5, 9, 12, 13] {
            z.note(v);
        }
        assert_eq!(z.0, vec![(3, 5), (9, 9), (12, 13)]);
        assert!([3, 4, 5, 9, 12, 13].iter().all(|&v| z.holds(v)));
        assert!([1, 2, 6, 8, 10, 11, 14].iter().all(|&v| !z.holds(v)));
        z.forget_above(12);
        assert_eq!(z.0, vec![(3, 5), (9, 9), (12, 12)]);
        z.forget_above(7);
        assert_eq!(z.0, vec![(3, 5)]);
    }
}
