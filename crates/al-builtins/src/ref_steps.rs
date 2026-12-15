//! What AL code did to a record through a RecordRef and its FieldRefs, where the names of the record methods
//! ([`crate::record_op::MethodTrail`], which holds this) do not tell it: the arguments and the outcome of a read, a write of a
//! field, the way to a FieldRef. Read only by al-vm `fieldref_value_into/key_states.rs`, for the cells of an Integer written into
//! a Date field of the primary key.
//!
//! Nothing takes a step back: a later read or `Init` does not make an earlier write undone here. So a record of a longer history
//! than a cell has is never taken for that cell.

/// See the module.
#[derive(Debug, Default, Clone, Copy, PartialEq, Eq)]
pub struct RefSteps {
    pub reads: RefReads,
    pub writes: RefWrites,
    /// The `FieldRef.Value` writes that raised.
    pub failed: FailedWrites,
    /// `RecordRef.FieldIndex` gave a FieldRef.
    pub field_index: bool,
    /// The fields a FieldRef was taken of, a bit for each position; the last bit stands for every position from 63 on, and for any
    /// field of a key (`RecordRef.KeyIndex`).
    taken: u64,
    /// Those of them taken before the record's last read or `Init`.
    early: u64,
}

/// The last bit of [`RefSteps::taken`].
const KEY: u64 = 1 << 63;

/// The `FindSet` and `Next` calls of a RecordRef.
#[derive(Debug, Default, Clone, Copy, PartialEq, Eq)]
pub enum RefReads {
    #[default]
    None,
    /// `FindSet()`, which found a row.
    FindSet,
    /// After it one `Next()`, which moved to another row.
    FindSetNext,
    /// Any other calls, arguments or outcome.
    Other,
}

/// The writes through a FieldRef that changed the buffer or could have.
#[derive(Debug, Default, Clone, Copy, PartialEq, Eq)]
pub enum RefWrites {
    #[default]
    None,
    /// One `Value` write that succeeded, into the field at this position.
    One(usize),
    /// More of them, or another method that writes.
    Other,
}

/// The `FieldRef.Value` writes that raised, which leave the buffer as it was.
#[derive(Debug, Default, Clone, Copy, PartialEq, Eq)]
pub enum FailedWrites {
    #[default]
    None,
    /// One, the first write of corpus PR 2276's cell with two: the Integer 1 by `:=` in a used TryFunction, into a Date field of the
    /// primary key (al-vm `fieldref_value_into.rs` tells it apart).
    MeasuredFirst,
    /// Any other, or more.
    Other,
}

impl RefSteps {
    /// Whether a FieldRef of the field at `pos`, or a KeyRef, was taken before the record's last read or `Init`: (the field, a key).
    pub fn taken_early(&self, pos: usize) -> (bool, bool) {
        (
            self.early & 1u64.checked_shl(pos as u32).unwrap_or(KEY) != 0,
            self.early & KEY != 0,
        )
    }

    /// A RecordRef ran `method` with `args` arguments; `moved`: it answered true, or a number of rows other than 0. `field`: the
    /// position of the field it gave a FieldRef of.
    pub fn recordref(&mut self, method: &str, args: usize, moved: bool, field: Option<usize>) {
        if let Some(pos) = field {
            self.taken |= 1u64.checked_shl(pos as u32).unwrap_or(KEY);
        }
        match method {
            "Field" | "FieldIndex" | "KeyIndex" if self.reads == RefReads::FindSet => self.reads = RefReads::Other,
            _ => {}
        }
        match method {
            "KeyIndex" => self.taken |= KEY,
            "Init" | "Find" | "FindFirst" | "FindLast" | "FindSet" | "Next" | "Get" | "GetBySystemId" => {
                self.early = self.taken
            }
            _ => {}
        }
        match method {
            "FindSet" | "Next" => {
                self.reads = match (self.reads, method, args, moved) {
                    (RefReads::None, "FindSet", 0, true) => RefReads::FindSet,
                    (RefReads::FindSet, "Next", 0, true) => RefReads::FindSetNext,
                    _ => RefReads::Other,
                }
            }
            "FieldIndex" => self.field_index = true,
            _ => {}
        }
    }

    /// A FieldRef on the field at `pos` ran `method` with `args` arguments; `ok`: it raised nothing; `measured_first`: it was the
    /// write of [`FailedWrites::MeasuredFirst`].
    pub fn fieldref(&mut self, method: &str, args: usize, pos: usize, ok: bool, measured_first: bool) {
        match method {
            "Value" if args > 0 && !ok => {
                self.failed = match self.failed {
                    FailedWrites::None if measured_first => FailedWrites::MeasuredFirst,
                    _ => FailedWrites::Other,
                }
            }
            "Value" if args > 0 && ok => {
                self.writes = match self.writes {
                    RefWrites::None => RefWrites::One(pos),
                    _ => RefWrites::Other,
                }
            }
            "Validate" | "CalcField" | "CalcSum" => self.writes = RefWrites::Other,
            _ => {}
        }
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn only_the_plain_steps_count_as_the_measured_read() {
        let reads = |calls: &[(&str, usize, bool)]| {
            let mut s = RefSteps::default();
            calls
                .iter()
                .for_each(|&(m, args, moved)| s.recordref(m, args, moved, None));
            s.reads
        };
        assert_eq!(reads(&[("FindSet", 0, true), ("Next", 0, true)]), RefReads::FindSetNext);
        for calls in [
            &[("FindSet", 1, true), ("Next", 0, true)][..],
            &[("FindSet", 0, true), ("Next", 1, true)],
            &[("FindSet", 0, true), ("Next", 0, false)],
            &[("FindSet", 0, true), ("Next", 0, true), ("Next", 0, true)],
            &[("FindSet", 0, true), ("Field", 1, true), ("Next", 0, true)],
        ] {
            assert_eq!(reads(calls), RefReads::Other, "{calls:?}");
        }
    }

    #[test]
    fn a_failed_value_write_is_no_write() {
        let mut s = RefSteps::default();
        s.fieldref("Value", 0, 1, true, false);
        s.fieldref("Value", 1, 1, false, true);
        assert_eq!((s.writes, s.failed), (RefWrites::None, FailedWrites::MeasuredFirst));
        s.fieldref("Value", 1, 1, true, false);
        assert_eq!(s.writes, RefWrites::One(1));
        s.fieldref("Value", 1, 1, true, false);
        s.fieldref("Value", 1, 1, false, true);
        assert_eq!((s.writes, s.failed), (RefWrites::Other, FailedWrites::Other));
        let mut v = RefSteps::default();
        v.fieldref("Validate", 1, 1, false, false);
        assert_eq!(v.writes, RefWrites::Other);
    }

    #[test]
    fn a_field_taken_before_the_read_is_early() {
        let mut s = RefSteps::default();
        s.recordref("Field", 1, true, Some(2));
        assert_eq!(s.taken_early(2), (false, false));
        s.recordref("FindFirst", 0, true, None);
        s.recordref("Field", 1, true, Some(3));
        s.recordref("KeyIndex", 1, true, None);
        assert_eq!((s.taken_early(2), s.taken_early(3)), ((true, false), (false, false)));
        s.recordref("Next", 0, true, None);
        assert_eq!(s.taken_early(3), (true, true));
        // A position with no bit of its own reads as taken with any key or any other such position.
        assert_eq!(s.taken_early(200), (true, true));
    }
}
