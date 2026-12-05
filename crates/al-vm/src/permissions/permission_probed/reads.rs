//! Denied reads that the pinned corpus measures: a filter that matches no row of a table that holds rows (al-runner issue 7854),
//! and the text of a read denied to code whose Permissions property grants it (al-runner issue 8066).
//!
//! FindFirst is pinned for a dependency table (corpus:"LT AE Dependency Reads" `Customer_filter_no_match`, in `permissions.rs`).
//! corpus:"LT PC Probes"/PC_C_NoMatchReadsAndDelete (PC_C_NoMatchReadsAndDelete, ops 42-46)
//! pins FindSet, FindLast, Find('-') and Count denied with `Read`, and IsEmpty allowed. The measured shape is an allowlist of its facts here; every other no-match read
//! is refused.
//!
//! Denied reads the pinned corpus measures (corpus:"LT PC Probes",
//! corpus:"LT IA Inherent Lower Case"): the text of a read denied to code whose Permissions grants it
//! (`read_denial`), and no-match reads without a read grant. Entry points: `Session::read_denial`,
//! `Session::read_no_match_probed`.
use crate::Session;
use crate::permission_bulk_no_match::{RecordCaller, Target};
use crate::permissions::Access;
use al_builtins::native::Signal;
use al_builtins::record_op::RecordOp;
use al_builtins::value::{RtType, Value};

/// What BC does with a denied read that finds no row, in the measured shape.
#[derive(Clone, Copy, PartialEq, Eq, Debug)]
pub(crate) enum NoMatchRead {
    /// The read raises BC's `Read` denial.
    Denied,
    /// The read raises nothing and answers as usual.
    Allowed,
}

impl Session {
    /// BC's error for a denied read `method` that finds a row, by the code of object `by`; `indirect` when its Permissions
    /// property grants the read. See [`Session::read_denial_of`].
    pub(crate) fn read_denial(&self, method: RecordOp, access: Access, indirect: bool, by: usize) -> Signal {
        self.read_denial_of(method, true, access, indirect, by)
    }

    /// BC's error for a denied FindFirst whose filter matches no row of a table that holds rows (corpus:"LT AE Dependency Reads"
    /// `Customer_filter_no_match`), as [`Session::read_denial`].
    pub(crate) fn read_denial_no_match(&self, access: Access, indirect: bool, by: usize) -> Signal {
        self.read_denial_of(RecordOp::FindFirst, false, access, indirect, by)
    }

    /// BC's error for denied read `method`, which finds a row when `found`. Without the grant of the Permissions property the
    /// text names `Read` (corpus:"LT Y24 Perm Reads" Y24_P14_ReadShapesWithRows; corpus:"LT AE Dependency Reads" for GetBySystemId,
    /// Find('='), Next and a FindFirst that finds no row). With it, `IndirectRead` for a Get and a FindFirst that find a
    /// row (corpus:"LT IA With Perms"/ModifyM, corpus:"LT IA With Perms"/DeleteD, corpus:"LT IA Inherent Lower Case"/IA_LowerCaseAttribute) in the shapes of [`Session::indirect_read_measured`];
    /// every other read with the grant is refused.
    fn read_denial_of(&self, method: RecordOp, found: bool, access: Access, indirect: bool, by: usize) -> Signal {
        if !indirect {
            return self.denial_error(access, "Read", "Read", by);
        }
        let table = self
            .engine
            .program
            .objects
            .heads()
            .iter()
            .position(|o| o.kind == al_ir::ObjKind::Table && o.id == Some(access.id));
        let measured = found
            && matches!(method, RecordOp::Get | RecordOp::FindFirst)
            && table.is_some_and(|t| self.indirect_read_measured(access, t, by));
        if measured {
            return self.denial_error(access, "IndirectRead", "Read", by);
        }
        Signal::unsupported(format!(
            "a denied read ({}) by code whose Permissions property grants it: Y19InherentAttrIndirect.al measures `IndirectRead` for Get and FindFirst in one shape only",
            access.describe()
        ))
    }

    /// What BC does with read `method` of `rec`, whose filter matches no row while the table holds `rows` rows, in the
    /// shape corpus:"LT PC Probes"/PC_C_NoMatchReadsAndDelete measures; `None` (the caller refuses) in every other shape. `by` is the object whose code
    /// makes the access; `indirect` whether its Permissions property grants it.
    #[allow(clippy::too_many_arguments)]
    pub(crate) fn read_no_match_probed(
        &mut self,
        method: RecordOp,
        rec: &crate::records::Rec,
        args: &[Value],
        access: Access,
        indirect: bool,
        by: usize,
        caller: RecordCaller,
        rows: usize,
    ) -> Result<Option<NoMatchRead>, Signal> {
        // corpus:"LT PC Probes"/Op (ops 42-46): `T.FindSet()`, `T.FindLast()`, `T.Find('-')`, `T.Count()` denied
        // (corpus:"LT PC Probes"/PC_C_NoMatchReadsAndDelete), `T.IsEmpty()` allowed and true (corpus:"LT PC Probes"/PC_C_NoMatchReadsAndDelete).
        let answer = match (method, args) {
            (RecordOp::FindSet | RecordOp::FindLast | RecordOp::Count, []) => NoMatchRead::Denied,
            (RecordOp::Find, [Value::Text(s)]) if s.as_str() == "-" => NoMatchRead::Denied,
            (RecordOp::IsEmpty, []) => NoMatchRead::Allowed,
            _ => return Ok(None),
        };
        let table = rec.borrow().table as usize;
        let target = self.no_match_target(rec, rows)?;
        // A Record variable of the test codeunit's procedure Op (:561), not the test method, whose object grants nothing on
        // the table; the sets give nothing on it (`LT PC Only B`, :230, assigned by `Mock.Set`, :522-523).
        let below_test_method = self.frames.len() > self.test_frame_base() + 1;
        let measured = caller == RecordCaller::Record
            && !indirect
            && probed_read_target(&target)
            && self.levels_are(access, &[[0, 0, 0, 0]])
            && self.probed_sets(table)
            && self.test_codeunit_code(by)
            && below_test_method;
        if !measured {
            return Ok(None);
        }
        Ok(Some(answer))
    }
}

/// The table and filter of the measured reads: "LT PC T" (corpus:table:"LT PC T"), per company, one key, its
/// primary key one Integer field Id, its first, of FieldClass Normal; two rows (Seed, corpus:"LT PC Probes"/Seed); one filter, a range of one
/// value in filter group 0, the primary key to 100 (`T.SetRange(Id, 100)`, corpus:"LT PC Probes"/Op).
fn probed_read_target(t: &Target) -> bool {
    let Some((field, value)) = &t.filter else {
        return false;
    };
    t.keys.len() == 1
        && t.key() == [0]
        && t.types.first() == Some(&RtType::Integer)
        && t.classes.first() == Some(&al_ir::FieldClass::Normal)
        && *field == 0
        && matches!(value, Value::Integer(100))
        && t.per_company
        && t.rows == 2
}
