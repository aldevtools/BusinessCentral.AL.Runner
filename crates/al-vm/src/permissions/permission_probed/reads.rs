//! Denied reads that the pinned corpus measures: a filter that matches no row of a table that holds rows (al-runner issue 7854),
//! and the text of a read denied to code whose Permissions property grants it (al-runner issue 8066).
//!
//! FindFirst is pinned for a dependency table (corpus:"LT AE Dependency Reads" `Customer_filter_no_match`, in `permissions.rs`).
//! The other no-match reads: corpus:"LT PC Probes"/PC_C_NoMatchReadsAndDelete pins one shape, which main's predicate
//! (`Session::read_no_match`, `Session::missing_facts`) answers clean. A read one fact away from it, with the value a cell of the open
//! corpus PRs 2294 or 2329 measures ([`OneAway`]), answers as that cell under the assumption `read-no-match-without-grant`,
//! in the cells' context (`Session::in_cell_context`). Every other read keeps main's answer. Entry points: `Session::read_denial`,
//! `Session::read_no_match`.
use crate::Session;
use crate::permission_bulk_no_match::{RecordCaller, Target};
use crate::permissions::{Access, SetModel, unpinned_denial};
use al_builtins::assumptions::{Assumption, assume};
use al_builtins::native::Signal;
use al_builtins::record_op::RecordOp;
use al_builtins::value::{RtType, Value};

/// Main's reason for a no-match read outside the shape of corpus:"LT PC Probes"/PC_C_NoMatchReadsAndDelete.
const NO_CELL: &str = "a read other than FindFirst that finds no row on a table that has rows";

/// A fact of the read corpus:"LT PC Probes"/PC_C_NoMatchReadsAndDelete pins (ops 42-46), as main's predicate asks it.
#[derive(Clone, Copy, PartialEq, Eq, Debug)]
enum Fact {
    /// A Record variable reads.
    Record,
    /// Code of the test codeunit reads, whose object grants nothing on the table.
    Reader,
    /// The table, its rows and the filter of [`probed_read_target`].
    Target,
    /// No level on the table in the sets, and the sets of [`Session::probed_sets`].
    Sets,
    /// A procedure below the test method reads.
    BelowTestMethod,
}

/// The one fact of main's read that a flagged read has another value of, the value a cell measures; every other fact is
/// main's, and outside the `Target` arm the read is also on the primary key, ascending, under ReadIsolation Default, as every
/// cell reads ([`cells_read_order`]). The read answers as that cell: IsEmpty true, FindSet, FindLast, Find('-') and Count denied.
/// A count of rows or of sets is not a fact with values here: cell B's three rows and cell SA's two sets keep main's answer
/// (review of PR 10879, round 6, HIGH 1). Corpus PR 2376 (NoMatchReadCounts.al) reads 1, 4 and 20 rows and three to five sets.
///
/// | fact | measured value | denied right | cells |
/// |---|---|---|---|
/// | `Record` | a RecordRef, by Open or by GetTable, for FindSet and IsEmpty | Read | corpus PR 2329, DeniedReadOtherShapes.al:325, :340 (RO, RG; the reads, :30) |
/// | `Reader` | a codeunit of the app of the test codeunit and the table, with one explicit grant on the table, the letters of [`Session::codeunit_grant_measured`] | IndirectRead | corpus PR 2329, DeniedReadGrantRoutes.al:474-536 (CM, CU, CA) |
/// | `Target` | one of the four tuples of [`TARGET_CELLS`] | Read | corpus PR 2294, NoMatchReads.al:237, :289, :315, :393 (C, E, F, GI) |
/// | `BelowTestMethod` | the test method itself reads | Read | corpus PR 2294, NoMatchReads.al:420 (TA); corpus PR 2329, DeniedReadOtherShapes.al:386-496 (DF, DP, DW) |
/// | (company) | another company: FindSet only, with the company's text | Read | corpus PR 2329, DeniedReadOtherShapes.al:239 (OC_findset_none) |
#[derive(Clone, Copy, PartialEq, Eq, Debug)]
enum OneAway {
    RecordRef,
    CodeunitGrant,
    Target,
    TestMethod,
    OtherCompany,
}

impl Session {
    /// BC's error for a denied read `method` that finds a row, by the code of object `by`; `indirect` when its Permissions
    /// property grants the read. See [`Session::read_denial_of`].
    pub(crate) fn read_denial(
        &self,
        method: RecordOp,
        args: &[Value],
        access: Access,
        indirect: bool,
        by: usize,
    ) -> Signal {
        self.read_denial_of(method, measured_read(method, args), access, indirect, by)
    }

    /// BC's error for a denied FindFirst whose filter matches no row of a table that holds rows (corpus:"LT AE Dependency Reads"
    /// `Customer_filter_no_match`), as [`Session::read_denial`].
    pub(crate) fn read_denial_no_match(&self, access: Access, indirect: bool, by: usize) -> Signal {
        // With the grant, the cells of corpus PR 2487.
        if indirect {
            assume(Assumption::InherentPermissionsLowerCaseLetters);
        }
        self.read_denial_of(RecordOp::FindFirst, true, access, indirect, by)
    }

    /// The read that finds no row, where no cell of [`OneAway`] answers, as corpus PR 2487 measures it for a Record variable
    /// reading in the cells' order: FindSet, FindLast and Count are denied as a FindFirst is; IsEmpty, Next and Find('<') raise
    /// nothing. Under ReadUncommitted the same holds for IsEmpty, FindSet, FindLast and Count (corpus PR 2294, NoMatchReads.al: cells
    /// GI, a plain reader; G, a codeunit with the grant and two filters; U, IsEmpty in Microsoft's own code on its own table).
    /// `None` for every other read.
    #[allow(clippy::too_many_arguments)]
    pub(crate) fn probed_no_row_read(
        &self,
        method: RecordOp,
        rec: &crate::records::Rec,
        args: &[Value],
        access: Access,
        indirect: bool,
        by: usize,
        caller: RecordCaller,
    ) -> Option<Result<(), Signal>> {
        // No cell has a license that limits the table: main's refusal there.
        if caller != RecordCaller::Record || !self.engine.license_leaves_read(access.id) {
            return None;
        }
        let uncommitted = !cells_read_order(rec);
        if uncommitted && !primary_key_order(rec, crate::recmeta::ISOLATION_READ_UNCOMMITTED) {
            return None;
        }
        let denied = match (method, args) {
            (RecordOp::FindSet | RecordOp::FindLast | RecordOp::Count, []) => true,
            (RecordOp::IsEmpty, []) => false,
            (RecordOp::Next, []) if !uncommitted => false,
            (RecordOp::Find, [Value::Text(s)]) if s.as_str() == "<" && !uncommitted => false,
            _ => return None,
        };
        if uncommitted {
            assume(Assumption::ReadNoMatchWithoutGrant);
        }
        assume(Assumption::InherentPermissionsLowerCaseLetters);
        Some(if denied {
            Err(self.read_denial_no_match(access, indirect, by))
        } else {
            Ok(())
        })
    }

    /// The result `denied` of a denied access of `rec`: on another company than the session's, BC's text names the company and
    /// the session, not the app, for every read and write (corpus PR 2487). A refusal passes through.
    pub(crate) fn in_other_company(
        &self,
        rec: &crate::records::Rec,
        access: Access,
        indirect: bool,
        denied: Result<(), Signal>,
    ) -> Result<(), Signal> {
        let short = matches!(&denied, Err(Signal::Error(e)) if e.message.starts_with("Sorry, "));
        if !short || !self.reads_other_company(rec) {
            return denied;
        }
        assume(Assumption::InherentPermissionsLowerCaseLetters);
        Err(self.other_company_text(rec, access, indirect))
    }

    /// BC's error for denied read `method`. Without the grant of the Permissions property the text names `Read`
    /// (corpus:"LT Y24 Perm Reads" Y24_P14_ReadShapesWithRows; corpus:"LT AE Dependency Reads" for GetBySystemId,
    /// Find('='), Next and a FindFirst that finds no row). With it, `IndirectRead` when `measured` (the read is one whose
    /// text a cell measures, [`Session::flag_indirect_read`]); every other read with the grant is refused.
    fn read_denial_of(&self, method: RecordOp, measured: bool, access: Access, indirect: bool, by: usize) -> Signal {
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
        if measured && let Some(t) = table {
            self.flag_indirect_read(method, access, t, by);
            return self.denial_error(access, "IndirectRead", "Read", by);
        }
        Signal::unsupported(format!(
            "a denied read ({}) by code whose Permissions property grants it: `IndirectRead` is not measured for this read",
            access.describe()
        ))
    }

    /// Denied read `method` of `rec`, whose filter matches no row while the table holds `rows` rows. `by` is the object whose code
    /// reads; `indirect` whether its Permissions property grants the read. In main's shape main's answer; one fact away from it
    /// ([`OneAway`]) and in the cells' context the cell's answer, flagged; else main's refusal.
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
        // corpus:"LT PC Probes"/Op (ops 42-46): `T.FindSet()`, `T.FindLast()`, `T.Find('-')`, `T.Count()` denied,
        // `T.IsEmpty()` allowed and true.
        let denied = match (method, args) {
            (RecordOp::FindSet | RecordOp::FindLast | RecordOp::Count, []) => true,
            (RecordOp::Find, [Value::Text(s)]) if s.as_str() == "-" => true,
            (RecordOp::IsEmpty, []) => false,
            _ => return Err(Signal::unsupported(unpinned_denial(access, NO_CELL))),
        };
        let target = self.no_match_target(rec, rows)?;
        let missing = self.missing_facts(rec, &target, access, indirect, by, caller);
        let other_company = self.reads_other_company(rec);
        let away = match missing.as_slice() {
            [] if other_company && method == RecordOp::FindSet && cells_read_order(rec) => Some(OneAway::OtherCompany),
            [] => return self.mains_answer(denied, access, by),
            [fact] if !other_company => {
                self.measured_fact_value(*fact, rec, &target, access, indirect, by, caller, method)
            }
            _ => None,
        };
        match away {
            Some(away) if self.in_cell_context(rec, access) => {
                assume(Assumption::ReadNoMatchWithoutGrant);
                self.cells_answer(away, denied, rec, access, by)
            }
            _ if missing.is_empty() => self.mains_answer(denied, access, by),
            _ => Err(Signal::unsupported(unpinned_denial(access, NO_CELL))),
        }
    }

    /// The facts of main's read (corpus:"LT PC Probes"/PC_C_NoMatchReadsAndDelete) that the read of `rec` does not have: none in
    /// main's shape. A Record variable of the test codeunit's procedure Op (:561), not the test method, whose object grants nothing
    /// on the table; the sets give nothing on it (`LT PC Only B`, :230, assigned by `Mock.Set`, :522-523). `target` is the read's
    /// table, rows and filter.
    fn missing_facts(
        &self,
        rec: &crate::records::Rec,
        target: &Target,
        access: Access,
        indirect: bool,
        by: usize,
        caller: RecordCaller,
    ) -> Vec<Fact> {
        let table = rec.borrow().table as usize;
        let holds = [
            (Fact::Record, caller == RecordCaller::Record),
            (Fact::Reader, !indirect && self.test_codeunit_code(by)),
            (Fact::Target, probed_read_target(target)),
            (
                Fact::Sets,
                self.levels_are(access, &[[0, 0, 0, 0]]) && self.probed_sets(table),
            ),
            (Fact::BelowTestMethod, self.frames.len() > self.test_frame_base() + 1),
        ];
        holds.iter().filter(|(_, h)| !h).map(|(f, _)| *f).collect()
    }

    /// Main's answer in main's shape: corpus:"LT PC Probes"/Op (ops 42-46).
    fn mains_answer(&self, denied: bool, access: Access, by: usize) -> Result<(), Signal> {
        if denied {
            return Err(self.denial_error(access, "Read", "Read", by));
        }
        Ok(())
    }

    /// The value of `fact`, the one fact of main's read that the read `method` of `rec` (its table, rows and filter `target`) does
    /// not have, when a cell measures it. Through a RecordRef the cells read FindSet and IsEmpty only (corpus PR 2329,
    /// DeniedReadOtherShapes.al:30).
    #[allow(clippy::too_many_arguments)]
    fn measured_fact_value(
        &self,
        fact: Fact,
        rec: &crate::records::Rec,
        target: &Target,
        access: Access,
        indirect: bool,
        by: usize,
        caller: RecordCaller,
        method: RecordOp,
    ) -> Option<OneAway> {
        let table = rec.borrow().table as usize;
        // The arms beside the target read as every cell reads (review of PR 10879, round 6, HIGH 2).
        if fact != Fact::Target && !cells_read_order(rec) {
            return None;
        }
        match fact {
            Fact::Record => (caller == RecordCaller::RecordRef
                && matches!(method, RecordOp::FindSet | RecordOp::IsEmpty))
            .then_some(OneAway::RecordRef),
            Fact::Reader => {
                (indirect && self.granted_codeunit_reads(by, table) && self.codeunit_grant_measured(access, by))
                    .then_some(OneAway::CodeunitGrant)
            }
            Fact::Target => target_cell_measured(target, rec).then_some(OneAway::Target),
            Fact::Sets => None,
            Fact::BelowTestMethod => (self.frames.len() == self.test_frame_base() + 1).then_some(OneAway::TestMethod),
        }
    }

    /// The answer of the cell of `away`: IsEmpty true; the other reads denied with `IndirectRead` under a codeunit's grant, with
    /// the company's text in another company, else with `Read`.
    fn cells_answer(
        &self,
        away: OneAway,
        denied: bool,
        rec: &crate::records::Rec,
        access: Access,
        by: usize,
    ) -> Result<(), Signal> {
        if !denied {
            return Ok(());
        }
        Err(match away {
            OneAway::CodeunitGrant => self.denial_error(access, "IndirectRead", "Read", by),
            OneAway::OtherCompany => self.read_denial_other_company(rec, access, by),
            OneAway::RecordRef | OneAway::Target | OneAway::TestMethod => self.denial_error(access, "Read", "Read", by),
        })
    }

    /// Whether the facts main's predicate does not ask for have the value every cell has: the license, if any, gives Read on the
    /// table (no cell has a license that limits it, corpus PR 2329, DeniedReadOtherShapes.al:38); the record's SecurityFiltering
    /// is Validated, the value of a variable that sets none (index 0); the table is of the app under test; no InherentPermissions
    /// property or attribute gives any level on the table, and none is unknown. Outside it a read one fact away keeps main's
    /// answer.
    fn in_cell_context(&self, rec: &crate::records::Rec, access: Access) -> bool {
        let (table, filtering) = {
            let r = rec.borrow();
            (
                r.table as usize,
                r.security_filtering == 0 && !r.security_filtering_unpinned,
            )
        };
        let app = self.engine.program.objects.heads()[table].app as usize;
        self.engine.license_leaves_read(access.id)
            && filtering
            && self.engine.program.apps.get(app).is_some_and(|a| !a.dependency)
            && !self.inherent_right(access, table, |l| l.iter().any(|&l| l != 0))
    }

    /// Whether codeunit `by`, which is no test codeunit, reads in its own procedures, which a procedure of the test codeunit calls
    /// as main's read is called (`only_test_codeunit_frames`): no trigger, no event, no attribute, and no record method runs. The
    /// cells call a procedure of the granted codeunit from the test codeunit, and the granted codeunit, the test codeunit and the
    /// table, object `table`, are of one app (corpus PR 2329, DeniedReadGrantRoutes.al: the table :44, the codeunits :59-145 and the
    /// test codeunit :461, cells CM, CU and CA :474-536).
    fn granted_codeunit_reads(&self, by: usize, table: usize) -> bool {
        let heads = self.engine.program.objects.heads();
        let app = heads[table].app;
        let test_codeunit = self.frames.get(self.test_frame_base());
        let one_app = heads[by].app == app && test_codeunit.is_some_and(|&t| heads[t].app == app);
        let o = &self.engine.program.objects[by];
        let own = self.frames.iter().rev().take_while(|&&f| f == by).count();
        let plain = |i: usize| {
            let f = &self.call_stack[i];
            !f.event
                && o.routines
                    .get(f.routine)
                    .is_some_and(|r| !r.is_trigger && r.attributes.is_empty())
        };
        one_app
            && o.kind == al_ir::ObjKind::Codeunit
            && own > 0
            && self.record_calls.is_empty()
            && self.only_test_codeunit_frames(by, own)
            && (self.frames.len() - own..self.frames.len()).all(plain)
    }

    /// Whether the Permissions property of codeunit `by` has one explicit entry on the table of `access`, without wildcards or
    /// exclusions, whose letters a cell measures on main's target: `rm`, `RM` and `RIMD` (corpus PR 2329,
    /// DeniedReadGrantRoutes.al:474-536, cells CM, CU and CA). Corpus PR 2318 measures `r`, `R` and `rimd` only with a Code key,
    /// two facts away.
    fn codeunit_grant_measured(&self, access: Access, by: usize) -> bool {
        // rm, RM and RIMD.
        const MEASURED: [[u8; 5]; 3] = [[2, 0, 2, 0, 0], [1, 0, 1, 0, 0], [1, 1, 1, 1, 0]];
        match &*SetModel::of(&self.engine).object_grants(&self.engine, by) {
            Ok(c) => {
                c.wild == crate::permissions::Wildcards::default()
                    && c.cut.is_empty()
                    && c.explicit
                        .binary_search_by_key(&(access.kind, access.id), |&(k, id, _)| (k, id))
                        .is_ok_and(|i| MEASURED.contains(&c.explicit[i].2))
            }
            Err(_) => false,
        }
    }

    /// Whether `rec` reads the rows of another company than the session's: its table is per company and
    /// `ChangeCompany` moved it. On a `DataPerCompany = false` table BC's denial names the app as in the session
    /// company; of a FlowField the record's table decides, not the source's (corpus PR 2487).
    pub(crate) fn reads_other_company(&self, rec: &crate::records::Rec) -> bool {
        let r = rec.borrow();
        let table = self.engine.tables.get(r.table as usize).and_then(Option::as_ref);
        table.is_some_and(|t| t.per_company) && r.company.as_deref().is_some_and(|c| c != &*self.cx.company)
    }

    /// BC's error for FindSet with no match in another company (corpus-pr2329:"REC DnRd Tests", OC_findset_none,
    /// DeniedReadOtherShapes.al:239). It names the company and the session, not the app that reads.
    fn read_denial_other_company(&self, rec: &crate::records::Rec, access: Access, by: usize) -> Signal {
        match self.denial_error(access, "Read", "Read", by) {
            Signal::Error(_) => self.other_company_text(rec, access, false),
            refusal => refusal,
        }
    }

    fn other_company_text(&self, rec: &crate::records::Rec, access: Access, indirect: bool) -> Signal {
        let r = rec.borrow();
        // The denied table: of a FlowField, its source, not the record's.
        let name = self.table_name_of_id(access.id);
        let company = r.company.as_deref().unwrap_or(&self.cx.company);
        let word = access.op.word();
        let prefix = if indirect { "Indirect" } else { "" };
        crate::transactions::al_error_code(
            &format!(
                "You do not have the following permissions on TableData {} {name}: {prefix}{word} for company {company}.\\\\To view details about your permissions, see the Effective Permissions page. To report a problem, refer to the following server session ID: '{}'.",
                access.id,
                self.session_id()
            ),
            &format!("DB:Client{word}Denied"),
        )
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
}

/// Whether the cells of corpus PR 2487 measure the denial of read `method`: Get, FindFirst, FindSet, FindLast, Next, Count,
/// IsEmpty, GetBySystemId, and Find with `=`, `-` or `<`.
fn measured_read(method: RecordOp, args: &[Value]) -> bool {
    use RecordOp as R;
    match method {
        R::Get | R::FindFirst | R::FindSet | R::FindLast | R::Next | R::Count | R::IsEmpty | R::GetBySystemId => true,
        R::Find => match args.first() {
            None => true,
            Some(Value::Text(s)) => matches!(s.as_str(), "=" | "-" | "<"),
            _ => false,
        },
        _ => false,
    }
}

/// The value of the one filter of a target cell.
#[derive(Clone, Copy, Debug)]
enum CellValue {
    Integer(i32),
    Code(&'static str),
    Boolean(bool),
}

impl CellValue {
    /// Whether the filter's value `v` is this one. A Code cell compares the text, whichever of Code or Text holds it; the field's
    /// type is the cell's key type.
    fn is(self, v: &Value) -> bool {
        match (self, v) {
            (CellValue::Integer(a), Value::Integer(b)) => a == *b,
            (CellValue::Code(a), Value::Code(b) | Value::Text(b)) => b.as_str() == a,
            (CellValue::Boolean(a), Value::Boolean(b)) => a == *b,
            _ => false,
        }
    }
}

/// The field of the one filter of a target cell.
#[derive(Clone, Copy, Debug)]
enum CellFilterOn {
    /// The one key field.
    Key,
    /// A Normal Boolean field, which is outside the key as the key field is Integer or Code.
    Boolean,
}

/// A cell of corpus PR 2294 that differs from main's read in the target only, as all its facts that vary between the cells.
struct TargetCell {
    /// The type of the one key field.
    key: RtType,
    rows: usize,
    filter_on: CellFilterOn,
    value: CellValue,
    /// ReadIsolation: 0 is Default.
    isolation: i32,
}

/// The four target cells of corpus PR 2294 that differ from main's read in a value, not a count: table "LT NMR Int"
/// (NoMatchReads.al:48, key Id Integer) or "LT NMR Code" (:63, key "Code" Code[10], Booleans Blocked and "On Posting"), two rows
/// (Seed, :872-883). Cell B (:211, three rows) is not here: a row count of the cells is not served as a limit until corpus
/// PR 2376 measures more counts (review of PR 10879, round 6, HIGH 1).
const TARGET_CELLS: [TargetCell; 4] = [
    // C, NoMatchReads.al:237: `IntRow.SetRange(Id, 99)` (:909).
    TargetCell {
        key: RtType::Integer,
        rows: 2,
        filter_on: CellFilterOn::Key,
        value: CellValue::Integer(99),
        isolation: 0,
    },
    // E, NoMatchReads.al:289: `CodeRow.SetRange("Code", 'NONE')` (:921).
    TargetCell {
        key: RtType::Code(Some(10)),
        rows: 2,
        filter_on: CellFilterOn::Key,
        value: CellValue::Code("NONE"),
        isolation: 0,
    },
    // F, NoMatchReads.al:315: `CodeRow.SetRange("On Posting", true)` (:926).
    TargetCell {
        key: RtType::Code(Some(10)),
        rows: 2,
        filter_on: CellFilterOn::Boolean,
        value: CellValue::Boolean(true),
        isolation: 0,
    },
    // GI, NoMatchReads.al:393: as F under ReadIsolation ReadUncommitted (:931-932).
    TargetCell {
        key: RtType::Code(Some(10)),
        rows: 2,
        filter_on: CellFilterOn::Boolean,
        value: CellValue::Boolean(true),
        isolation: crate::recmeta::ISOLATION_READ_UNCOMMITTED,
    },
];

/// Whether the read of `rec`, its table, rows and filter `t`, is a cell of [`TARGET_CELLS`]. Every cell has a per-company table
/// with one key, a primary key of its first field, of FieldClass Normal, read on that key ascending, and one filter, a range of
/// one value in filter group 0 (`Target::filter`).
fn target_cell_measured(t: &Target, rec: &crate::records::Rec) -> bool {
    let Some((field, value)) = &t.filter else {
        return false;
    };
    let r = rec.borrow();
    let shape = t.per_company
        && t.keys.len() == 1
        && t.key() == [0]
        && t.classes.first() == Some(&al_ir::FieldClass::Normal)
        && r.key == 0
        && r.ascending;
    shape
        && TARGET_CELLS.iter().any(|c| {
            t.types.first() == Some(&c.key)
                && t.rows == c.rows
                && r.read_isolation.assigned() == c.isolation
                && c.value.is(value)
                && match c.filter_on {
                    CellFilterOn::Key => *field == 0,
                    CellFilterOn::Boolean => {
                        t.types.get(*field) == Some(&RtType::Boolean)
                            && t.classes.get(*field) == Some(&al_ir::FieldClass::Normal)
                    }
                }
        })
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

/// Whether `rec` reads as every cell of corpus PRs 2294 and 2329 reads: on its primary key, ascending, under ReadIsolation Default
/// (review of PR 10879, round 6, HIGH 2). The `Target` arm checks the same facts per cell (`target_cell_measured`).
fn cells_read_order(rec: &crate::records::Rec) -> bool {
    primary_key_order(rec, 0)
}

/// Whether `rec` reads on its primary key, ascending, under ReadIsolation `isolation` (0 is Default).
fn primary_key_order(rec: &crate::records::Rec, isolation: i32) -> bool {
    let r = rec.borrow();
    r.key == 0 && r.ascending && r.read_isolation.assigned() == isolation
}
