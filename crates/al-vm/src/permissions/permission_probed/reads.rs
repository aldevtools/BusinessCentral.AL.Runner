//! Denied reads that the pinned corpus measures: a filter that matches no row of a table that holds rows (al-runner issue 7854),
//! and the text of a read denied to code whose Permissions property grants it (al-runner issue 8066).
//!
//! FindFirst is pinned for a dependency table (corpus:"LT AE Dependency Reads" `Customer_filter_no_match`, in `permissions.rs`).
//! The other reads: corpus:"LT PC Probes"/PC_C_NoMatchReadsAndDelete pins one shape, and corpus PR 2294 (open) measures that the shape does
//! not matter, as corpus PR 2329 (open) does for SecurityFiltering, inherent rights, another company and a RecordRef. So every
//! other one runs through the assumption `read-no-match-without-grant` or refuses by name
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
const GRANT_WITHOUT_CELL: &str = "a read granted by an object, letters or a way to the read that no cell has (a codeunit with rm, RM or RIMD, \
     or r, R or rimd for FindSet and IsEmpty; a procedure of a Card page with r, R, rm or RM whose source table is another one; through a Record)";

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
        // In another company only FindSet through a Record has a cell (corpus-pr2329:"REC DnRd Tests", OC_findset_none). The other
        // denied reads there keep main's answer: the own company's text in the shape of corpus:"LT PC Probes"/Op, below the test
        // method, and a refusal elsewhere (review of PR 10879, round 3).
        if denied && self.reads_other_company(rec) && (method != RecordOp::FindSet || caller != RecordCaller::Record) {
            let below_test_method = self.frames.len() > self.test_frame_base() + 1;
            return if caller == RecordCaller::Record
                && below_test_method
                && self.pinned_shape(rec, access, indirect, by, rows)?
            {
                Err(self.denial_error(access, "Read", "Read", by))
            } else {
                refuse("a read other than FindFirst that finds no row on a table that has rows")
            };
        }
        let shape = caller == RecordCaller::Record && self.pinned_shape(rec, access, indirect, by, rows)?;
        if let Some(why) = self.read_without_cell(rec, access, indirect, shape) {
            return refuse(why);
        }
        if indirect && !self.grant_measured(rec, access, by, caller, method) {
            return refuse(GRANT_WITHOUT_CELL);
        }
        // With a matching row IsEmpty is denied, and the other reads have no cell when `indirect`. Without `indirect` they are
        // denied with `Read` either way. When the store does not hold every row of the table in this company, the read keeps
        // main's answer: in main's shape (a Record below the test method in the pinned shape) IsEmpty answers true under the
        // assumption, and elsewhere it refuses (review of PR 10879, round 3).
        if (!denied || indirect) && self.demo_rows(rec) != crate::testdata::RowsCoverage::Known {
            let below_test_method = self.frames.len() > self.test_frame_base() + 1;
            if !(shape && below_test_method) {
                return refuse(
                    "a read of a table of a dependency app: BC's database may hold a demo row that matches (its test data is not loaded, or is no whole database)",
                );
            }
            assume(Assumption::ReadNoMatchWithoutGrant);
        }
        if !shape || !self.pinned_route(rec, by) || !self.only_filtered(rec, access) {
            assume(Assumption::ReadNoMatchWithoutGrant);
        }
        if !denied {
            return Ok(());
        }
        if self.reads_other_company(rec) {
            return Err(self.read_denial_other_company(rec, access, by));
        }
        if indirect {
            return Err(self.granted_read_denial(access, by));
        }
        Err(self.denial_error(access, "Read", "Read", by))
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
        if let Some(why) = self.read_without_cell(rec, access, true, false) {
            return Signal::unsupported(unpinned_denial(access, why));
        }
        if !self.grant_measured(rec, access, by, caller, RecordOp::IsEmpty) {
            return Signal::unsupported(unpinned_denial(access, GRANT_WITHOUT_CELL));
        }
        assume(Assumption::ReadNoMatchWithoutGrant);
        self.granted_read_denial(access, by)
    }

    /// BC's error for a denied read that the Permissions property of object `by` grants, with `IndirectRead`. When `by` is a page,
    /// the error is marked (`AlError::code_read_hit`): an action's Invoke wraps that denial alone as `TestWrapped:Permission`
    /// (`permission_triggers::wraps_granted_read`), and a reader of its code marks the assumption.
    fn granted_read_denial(&self, access: Access, by: usize) -> Signal {
        let mut denial = self.denial_error(access, "IndirectRead", "Read", by);
        if let Signal::Error(e) = &mut denial
            && self.engine.program.objects[by].kind == al_ir::ObjKind::Page
        {
            e.code_read_hit = Some(Assumption::ReadNoMatchWithoutGrant);
        }
        denial
    }

    /// Whether the read through `rec`, which the Permissions property of object `by` grants, is in a shape with a cell, all read
    /// alike (corpus-pr2329:"REC DnRt Tests", the header): a Record, and either a codeunit whose grant on the table is `r`, `R`, `rm`,
    /// `RM`, `rimd` or `RIMD` (corpus PR 2294, cells G to UK; corpus PR 2318, cells LR, UR, RM and RIMD; corpus PR 2329, cells CM,
    /// CU and CA), or a procedure, not a trigger, of a Card page whose grant is `r`, `R`, `rm` or `RM` and whose source table is
    /// none or another table (corpus PR 2318, cell PG; corpus PR 2329, cells LC to NA). A page whose source table is the read one
    /// reads otherwise (cells SO and SA), and the grant is one explicit entry, without wildcards. On a codeunit, `r`, `R` and `rimd`
    /// are measured for FindSet and IsEmpty only (corpus PR 2318): their FindLast, Find('-') and Count refuse. Every other shape
    /// refuses (review of PR 10879, round 3).
    fn grant_measured(
        &self,
        rec: &crate::records::Rec,
        access: Access,
        by: usize,
        caller: RecordCaller,
        method: RecordOp,
    ) -> bool {
        // r, R, rm, RM, rimd and RIMD, the order the cells give them.
        const CODEUNIT: [[u8; 5]; 6] = [
            [2, 0, 0, 0, 0],
            [1, 0, 0, 0, 0],
            [2, 0, 2, 0, 0],
            [1, 0, 1, 0, 0],
            [2, 2, 2, 2, 0],
            [1, 1, 1, 1, 0],
        ];
        // rm, RM and RIMD: a codeunit's grants measured for every read (corpus PR 2329, cells CM, CU and CA).
        const CODEUNIT_EVERY_READ: [[u8; 5]; 3] = [[2, 0, 2, 0, 0], [1, 0, 1, 0, 0], [1, 1, 1, 1, 0]];
        let findset_or_isempty = matches!(method, RecordOp::FindSet | RecordOp::IsEmpty);
        let o = &self.engine.program.objects[by];
        let letters = |measured: &[[u8; 5]]| match &*SetModel::of(&self.engine).object_grants(&self.engine, by) {
            Ok(c) => {
                c.wild == crate::permissions::Wildcards::default()
                    && c.cut.is_empty()
                    && c.explicit
                        .binary_search_by_key(&(access.kind, access.id), |&(k, id, _)| (k, id))
                        .is_ok_and(|i| measured.contains(&c.explicit[i].2))
            }
            Err(_) => false,
        };
        caller == RecordCaller::Record
            && match o.kind {
                al_ir::ObjKind::Codeunit => letters(if findset_or_isempty {
                    &CODEUNIT
                } else {
                    &CODEUNIT_EVERY_READ
                }),
                al_ir::ObjKind::Page => {
                    let table = rec.borrow().table;
                    let source_other = o.rec_slot.is_none_or(
                        |s| !matches!(o.globals.get(s).map(|g| &g.ty), Some(RtType::Record(t, _)) if *t == table),
                    );
                    self.engine.object_facts[by].page_type == Some(al_ir::PageType::Card)
                        && source_other
                        && (self.call_stack.last())
                            .and_then(|f| o.routines.get(f.routine))
                            .is_some_and(|r| !r.is_trigger)
                        && letters(&CODEUNIT[..4])
                }
                _ => false,
            }
    }

    /// Whether `rec` reads the rows of another company than the session's.
    pub(crate) fn reads_other_company(&self, rec: &crate::records::Rec) -> bool {
        rec.borrow().company.as_deref().is_some_and(|c| c != &*self.cx.company)
    }

    /// Whether `method` of `rec` with `args`, which finds a row of another company, has a cell there: IsEmpty, Get, FindFirst, FindSet and
    /// Count (corpus-pr2329:"REC DnRd Tests", OC_isempty_match to OC_count_match), in the cells' shape: a Record, no grant of the reading
    /// object's Permissions property, no Read of any level in the assigned sets, and for a Get a primary key of one field ("REC DnRd Row",
    /// key Id), `key_fields` its number of fields. `args` is empty for a Get, whose key the caller has read. Every other read of another
    /// company keeps the own company's text, as before this rule (review of PR 10879, round 3).
    #[allow(clippy::too_many_arguments)]
    pub(crate) fn match_denied_by_company(
        &self,
        method: RecordOp,
        rec: &crate::records::Rec,
        args: &[Value],
        access: Access,
        indirect: bool,
        caller: RecordCaller,
        key_fields: usize,
    ) -> bool {
        use RecordOp as R;
        !indirect
            && caller == RecordCaller::Record
            && args.is_empty()
            && matches!(method, R::IsEmpty | R::Get | R::FindFirst | R::FindSet | R::Count)
            && (method != R::Get || key_fields == 1)
            && self.session_read_level(access) == 0
            && self.reads_other_company(rec)
    }

    /// BC's error for a denied read of another company's rows: FindSet with no match (corpus-pr2329:"REC DnRd Tests", OC_findset_none)
    /// and the reads of [`Session::match_denied_by_company`]. It names the company and the session, not the app that reads.
    pub(crate) fn read_denial_other_company(&self, rec: &crate::records::Rec, access: Access, by: usize) -> Signal {
        assume(Assumption::ReadNoMatchWithoutGrant);
        let denial = self.denial_error(access, "Read", "Read", by);
        if !matches!(denial, Signal::Error(_)) {
            return denial;
        }
        let r = rec.borrow();
        let name = &self.engine.program.objects.heads()[r.table as usize].name;
        let company = r.company.as_deref().unwrap_or(&self.cx.company);
        crate::transactions::al_error_code(
            &format!(
                "You do not have the following permissions on TableData {} {name}: Read for company {company}.\\\\To view details about your permissions, see the Effective Permissions page. To report a problem, refer to the following server session ID: '{}'.",
                access.id,
                self.session_id()
            ),
            "DB:ClientReadDenied",
        )
    }

    /// Why a denied read of `rec` is in no shape that corpus PRs 2294, 2318 and 2329 measure, whatever its method and filter; `None`
    /// when it is in one. `shape`: the read is in [`Session::pinned_shape`], which the runner answers whatever inherent right there is.
    fn read_without_cell(
        &self,
        rec: &crate::records::Rec,
        access: Access,
        indirect: bool,
        shape: bool,
    ) -> Option<&'static str> {
        if indirect && self.reads_other_company(rec) {
            return Some("a read of another company's rows that the Permissions property of the reading object grants");
        }
        if self.engine.license_caps_read(access.id) {
            return Some("a read of a table whose Read a license limits");
        }
        if self.session_read_level(access) != 0 {
            return Some("a read with an indirect Read in the assigned sets");
        }
        let table = rec.borrow().table as usize;
        if !shape && self.inherent_right(access, table, |l| l[0] != 0) {
            return Some("a read with an inherent Read on the table, or an inherent permission that is not known");
        }
        // Only an inherent Insert has cells (corpus-pr2329:"REC DnRd Tests", cells TI and PI); Modify and Delete are not read from it
        // (review of PR 10879, round 3).
        (!shape && self.inherent_right(access, table, |l| l[2] != 0 || l[3] != 0))
            .then_some("a read with an inherent Modify or Delete on the table, which no cell has")
    }

    /// Whether the InherentPermissions property of table object `table`, or an attribute of a routine on the stack, gives levels on
    /// the table for which `is` holds, or is not read. The levels are those of Read, Insert, Modify, Delete and Execute.
    fn inherent_right(&self, access: Access, table: usize, is: fn(&[u8; 5]) -> bool) -> bool {
        let engine = &self.engine;
        let model = SetModel::of(engine);
        crate::platform::table_inherent(engine, table).is_some_and(|p| p.map_or(true, |l| is(&l)))
            || self.frames.iter().zip(&self.call_stack).any(|(&object, frame)| {
                model
                    .inherent_of(engine, object, frame.routine)
                    .iter()
                    .any(|g| match g {
                        Ok(Some((kind, id, l))) => *kind == access.kind && *id == access.id && is(l),
                        Ok(None) => false,
                        Err(_) => true,
                    })
            })
    }

    /// Whether the read through a Record variable has the table, the filter, the sets and the code of
    /// corpus:"LT PC Probes"/PC_C_NoMatchReadsAndDelete (ops 42-46): code of the test codeunit, whose object grants nothing on the table (there
    /// the procedure Op, :561; which of its procedures reads changes neither the record nor a right); the sets give nothing on it
    /// (`LT PC Only B`, :230, assigned by `Mock.Set`, :522-523).
    fn pinned_shape(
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
            && self.test_codeunit_code(by))
    }

    /// Whether the read is made where the pinned one is: in a procedure that the test method calls, not in the test method
    /// (corpus:"LT PC Probes"/Op, :561), through a local record variable of that procedure (`T`, :563). The procedure declares
    /// a local record of the table, takes none as a parameter, and its object has no global record of the table, through which
    /// the read may be ([`Session::global_of_table`]). A read in the test method itself and one through a parameter are corpus
    /// PR 2329's direct and forwarding cells, and a global has no cell: they keep main's answer under the assumption (review
    /// of PR 10879, round 3).
    fn pinned_route(&self, rec: &crate::records::Rec, by: usize) -> bool {
        let table = rec.borrow().table;
        let below_test_method = self.frames.len() > self.test_frame_base() + 1;
        let Some(frame) = self.call_stack.last() else {
            return false;
        };
        let Some(routine) = self.engine.program.objects[by].routines.get(frame.routine) else {
            return false;
        };
        let (params, locals) = routine.locals.split_at(routine.params.min(routine.locals.len()));
        below_test_method
            && locals
                .iter()
                .any(|s| matches!(s.ty, RtType::Record(t, false) if t == table))
            && !params.iter().any(|s| holds_table(&s.ty, table))
            && !self.global_of_table(rec, by)
    }

    /// Whether object `by`, whose code reads, declares a global variable that holds a record of `rec`'s table: the read may
    /// then be through it, and no cell reads through a global.
    fn global_of_table(&self, rec: &crate::records::Rec, by: usize) -> bool {
        let table = rec.borrow().table;
        self.engine.program.objects[by]
            .globals
            .iter()
            .any(|s| holds_table(&s.ty, table))
    }

    /// Whether a read in [`Session::pinned_shape`] needs no assumption: a filter is all that the code gave the record variable, as in
    /// the measured reads (`T` of corpus:"LT PC Probes"/Op, a local variable), so it read no row, and no field, key, mark, company,
    /// SecurityFiltering or load setting of it was set; and its table has no inherent permission on its data.
    fn only_filtered(&self, rec: &crate::records::Rec, access: Access) -> bool {
        let r = rec.borrow();
        !r.temporary
            // Not `position`, which a filter set after the read forgets.
            && r.load.buffer.is_none()
            && !(r.touched || r.assigned || r.inserted || r.fields_from_other || r.change_company_called)
            // 0 is Validated, the value of a variable that sets none.
            && r.security_filtering == 0
            && !r.security_filtering_unpinned
            && r.key == 0
            && r.ascending
            && r.field_descending == 0
            && r.marks.is_empty()
            && r.auto_calc.is_empty()
            && r.load.list.request().is_none()
            // The fifth level is Execute, which is no right on the data.
            && !self.inherent_right(access, r.table as usize, |l| l[..4].iter().any(|&l| l != 0))
    }
}

/// Whether a variable of type `ty` holds a record of table object `table`, also as an array.
fn holds_table(ty: &RtType, table: u32) -> bool {
    match ty {
        RtType::Record(t, _) => *t == table,
        RtType::Array(_, inner) => holds_table(inner, table),
        _ => false,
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
