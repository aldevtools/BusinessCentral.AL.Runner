//! Denied reads that the pinned corpus measures: a filter that matches no row of a table that holds rows (al-runner issue 7854),
//! and the text of a read denied to code whose Permissions property grants it (al-runner issue 8066).
//!
//! FindFirst is pinned for a dependency table (corpus:"LT AE Dependency Reads" `Customer_filter_no_match`, in `permissions.rs`).
//! The other reads: corpus:"LT PC Probes"/PC_C_NoMatchReadsAndDelete pins one shape, and corpus PR 2294 (open) measures that the shape does
//! not matter, so every other one runs through the assumption `read-no-match-without-grant` or refuses by name
//! (`Session::read_without_cell`). Entry points: `Session::read_denial`, `Session::read_no_match`,
//! `Session::is_empty_denied_with_grant`.
use crate::Session;
use crate::permission_bulk_no_match::{RecordCaller, Target};
use crate::permissions::{Access, SetModel, unpinned_denial};
use al_builtins::assumptions::{Assumption, assume};
use al_builtins::native::Signal;
use al_builtins::record_op::RecordOp;
use al_builtins::value::{RtType, Value};

/// The reason for a read by code of a kind that has no cell.
const GRANT_WITHOUT_CELL: &str =
    "a read granted by another object than a codeunit or a page, or made in a page's trigger";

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
    /// row (tests/al-language/permissions/testpermissions/Y19InherentAttrIndirect.al:59-76, :153-185) in the shapes of [`Session::indirect_read_measured`];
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

    /// Denied read `method` of `rec`, whose filter matches no row while the table holds `rows` rows: IsEmpty raises nothing and
    /// answers true, FindSet, FindLast, Find('-') and Count raise the denial (corpus-pr2294:"LT NMR No Match Reads", cells B to SF,
    /// P, U and X), with `IndirectRead` when `indirect`, the Permissions property of `by`, the object whose code reads,
    /// grants it (cells G and GR).
    #[allow(clippy::too_many_arguments)]
    pub(crate) fn read_no_match(
        &mut self,
        method: RecordOp,
        rec: &crate::records::Rec,
        args: &[Value],
        access: Access,
        indirect: bool,
        by: usize,
        caller: RecordCaller,
        rows: usize,
    ) -> Result<(), Signal> {
        let refuse = |why: &str| Err(Signal::unsupported(unpinned_denial(access, why)));
        let denied = match (method, args) {
            (RecordOp::FindSet | RecordOp::FindLast | RecordOp::Count, []) => true,
            (RecordOp::Find, [Value::Text(s)]) if s.as_str() == "-" => true,
            (RecordOp::IsEmpty, []) => false,
            _ => return refuse("this method or these arguments, in a read that finds no row on a table that has rows"),
        };
        if let Some(why) = self.read_without_cell(rec, access, caller) {
            return refuse(why);
        }
        if indirect && !self.grant_measured(by) {
            return refuse(GRANT_WITHOUT_CELL);
        }
        // With a matching row IsEmpty is denied, and the other reads have no cell when `indirect`. Without `indirect` they are
        // denied with `Read` either way.
        if (!denied || indirect) && self.demo_row_may_match(rec) {
            return refuse(
                "a read of a table of a dependency app: BC's database may hold a demo row that matches (its test data is not loaded, or is no whole database)",
            );
        }
        if !self.no_match_pinned(rec, access, indirect, by, rows)? {
            assume(Assumption::ReadNoMatchWithoutGrant);
        }
        if !denied {
            return Ok(());
        }
        let right = if indirect { "IndirectRead" } else { "Read" };
        Err(self.denial_error(access, right, "Read", by))
    }

    /// BC's error for an IsEmpty that finds a row, in the code of object `by` whose Permissions property grants the read: denied
    /// with `IndirectRead` (corpus-pr2294:"LT NMR No Match Reads", cells KR and UK).
    pub(crate) fn is_empty_denied_with_grant(
        &self,
        rec: &crate::records::Rec,
        access: Access,
        by: usize,
        caller: RecordCaller,
    ) -> Signal {
        if let Some(why) = self.read_without_cell(rec, access, caller) {
            return Signal::unsupported(unpinned_denial(access, why));
        }
        if !self.grant_measured(by) {
            return Signal::unsupported(unpinned_denial(access, GRANT_WITHOUT_CELL));
        }
        assume(Assumption::ReadNoMatchWithoutGrant);
        self.denial_error(access, "IndirectRead", "Read", by)
    }

    /// Whether the code of object `by`, which the object's Permissions property grants the read, is of a kind with a cell: a
    /// codeunit (corpus PR 2294, cells G, GR, KR, U and UK) or a procedure of a page (corpus PR 2318, cell PG). The letters of the
    /// grant do not matter: `r` and `R` read the same (cells LR and UR), and so do `r`, `rm` and `rimd` (LR, RM and RIMD). Inferred
    /// from the two: a capital `R` beside other letters.
    fn grant_measured(&self, by: usize) -> bool {
        let o = &self.engine.program.objects[by];
        match o.kind {
            al_ir::ObjKind::Codeunit => true,
            al_ir::ObjKind::Page => (self.call_stack.last())
                .and_then(|f| o.routines.get(f.routine))
                .is_some_and(|r| !r.is_trigger),
            _ => false,
        }
    }

    /// Why a denied read of `rec` is in no shape corpus PR 2294 measures, whatever its method and filter; `None` when it is in one.
    fn read_without_cell(
        &self,
        rec: &crate::records::Rec,
        access: Access,
        caller: RecordCaller,
    ) -> Option<&'static str> {
        if caller != RecordCaller::Record {
            return Some("a read through a RecordRef");
        }
        let r = rec.borrow();
        if r.company.as_deref().is_some_and(|c| c != &*self.cx.company) {
            return Some("a read of another company's rows");
        }
        // 0 is Validated, the value of a variable that sets none.
        if r.security_filtering != 0 || r.security_filtering_unpinned {
            return Some("a read with another SecurityFiltering than Validated");
        }
        if self.engine.license_caps_table(access.id) {
            return Some("a read of a table that a license limits");
        }
        if self.session_read_level(access) != 0 {
            return Some("a read with an indirect Read in the assigned sets");
        }
        self.inherent_data_right(access, r.table as usize)
            .then_some("a read with an inherent permission on the table")
    }

    /// Whether the InherentPermissions property of table object `table`, or an attribute of a routine on the stack, gives a right
    /// on the table's data, or is not read.
    fn inherent_data_right(&self, access: Access, table: usize) -> bool {
        // The fifth level is Execute, which is no right on the data.
        let gives = |levels: &[u8; 5]| levels[..4].iter().any(|&l| l != 0);
        let engine = &self.engine;
        let model = SetModel::of(engine);
        crate::platform::table_inherent(engine, table).is_some_and(|p| p.map_or(true, |l| gives(&l)))
            || self.frames.iter().zip(&self.call_stack).any(|(&object, frame)| {
                model
                    .inherent_of(engine, object, frame.routine)
                    .iter()
                    .any(|g| match g {
                        Ok(Some((kind, id, l))) => *kind == access.kind && *id == access.id && gives(l),
                        Ok(None) => false,
                        Err(_) => true,
                    })
            })
    }

    /// Whether the read, which [`Session::read_without_cell`] let through, is in the shape corpus:"LT PC Probes"/PC_C_NoMatchReadsAndDelete (ops 42-46) pins, which needs no
    /// assumption: a Record variable with nothing but the filter ([`only_filtered`]) in code of the test codeunit, whose object grants
    /// nothing on the table (there the procedure Op, :561; which of its procedures reads changes neither the record nor a right); the sets give nothing on it (`LT PC Only B`, :230, assigned by `Mock.Set`, :522-523).
    fn no_match_pinned(
        &mut self,
        rec: &crate::records::Rec,
        access: Access,
        indirect: bool,
        by: usize,
        rows: usize,
    ) -> Result<bool, Signal> {
        let table = rec.borrow().table as usize;
        let target = self.no_match_target(rec, rows)?;
        Ok(!indirect
            && probed_read_target(&target)
            && self.levels_are(access, &[[0, 0, 0, 0]])
            && self.probed_sets(table)
            && self.test_codeunit_code(by)
            && only_filtered(&rec.borrow()))
    }
}

/// Whether a filter is all that the code gave the record variable, as in the measured reads (`T` of corpus:"LT PC Probes"/Op, a
/// local variable): it read no row, and no field, key, mark, company or load setting of it was set.
fn only_filtered(r: &al_builtins::value::RecordState) -> bool {
    !r.temporary
        && r.position.is_none()
        && !(r.touched || r.assigned || r.inserted || r.fields_from_other || r.change_company_called)
        && r.key == 0
        && r.ascending
        && r.field_descending == 0
        && r.marks.is_empty()
        && r.auto_calc.is_empty()
        && r.load.list.request().is_none()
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
