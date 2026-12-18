//! Denied reads that the pinned corpus measures: a filter that matches no row of a table that holds rows (al-runner issue 7854),
//! and the text of a read denied to code whose Permissions property grants it (al-runner issue 8066).
//!
//! FindFirst is pinned for a dependency table (corpus:"LT AE Dependency Reads" `Customer_filter_no_match`, in `permissions.rs`).
//! The other no-match reads: corpus:"LT PC Probes"/PC_C_NoMatchReadsAndDelete pins one shape, which main's predicate
//! (`Session::read_no_match`, `Session::missing_facts`) answers clean. A read one fact away from it, with the value a cell of the open
//! corpus PRs 2294, 2318 or 2329 measures ([`OneAway`]), answers as that cell under the assumption `read-no-match-without-grant`,
//! in the cells' context (`Session::in_cell_context`). Every other read keeps main's answer. Entry points: `Session::read_denial`,
//! `Session::read_no_match`.
use crate::Session;
use crate::permission_bulk_no_match::{RecordCaller, Target};
use crate::permissions::{Access, SetModel, unpinned_denial};
use al_builtins::assumptions::{Assumption, assume};
use al_builtins::filter::{FieldFilter, FilterExpr};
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
/// main's. The read answers as that cell: IsEmpty true, FindSet, FindLast, Find('-') and Count denied.
///
/// | fact | measured value | denied right | cells |
/// |---|---|---|---|
/// | `Record` | a RecordRef, by Open or by GetTable | Read | corpus PR 2329, DeniedReadOtherShapes.al:325, :340 (RO, RG) |
/// | `Reader` | a codeunit with one explicit grant on the table, the letters of [`Session::codeunit_grant_measured`] | IndirectRead | corpus PR 2294, NoMatchReads.al:341, :367 (G, GR); corpus PR 2318, DeniedReadGrantLevels.al:144-203; corpus PR 2329, DeniedReadGrantRoutes.al:474-536 (CM, CU, CA) |
/// | `Target` | the tables, rows, keys, filters and isolation of [`Session::target_measured`] | Read | corpus PR 2294, NoMatchReads.al:211-418 (B, C, E, F, GI) |
/// | `Sets` | two sets beside 'All Objects', neither with a level on the table | Read | corpus PR 2294, NoMatchReads.al:507 (SA) |
/// | `BelowTestMethod` | the test method itself reads | Read | corpus PR 2294, NoMatchReads.al:420 (TA); corpus PR 2329, DeniedReadOtherShapes.al:386-496 (DF, DP, DW) |
/// | (company) | another company: FindSet only, with the company's text | Read | corpus PR 2329, DeniedReadOtherShapes.al:239 (OC_findset_none) |
#[derive(Clone, Copy, PartialEq, Eq, Debug)]
enum OneAway {
    RecordRef,
    CodeunitGrant,
    Target,
    TwoSets,
    TestMethod,
    OtherCompany,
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
        let missing = self.missing_facts(rec, access, indirect, by, caller, rows)?;
        let other_company = self.reads_other_company(rec);
        let away = match missing.as_slice() {
            [] if other_company && method == RecordOp::FindSet => Some(OneAway::OtherCompany),
            [] => return self.mains_answer(denied, access, by),
            [fact] if !other_company => {
                self.measured_fact_value(*fact, rec, access, indirect, by, caller, method, rows)?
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
    /// on the table; the sets give nothing on it (`LT PC Only B`, :230, assigned by `Mock.Set`, :522-523).
    #[allow(clippy::too_many_arguments)]
    fn missing_facts(
        &mut self,
        rec: &crate::records::Rec,
        access: Access,
        indirect: bool,
        by: usize,
        caller: RecordCaller,
        rows: usize,
    ) -> Result<Vec<Fact>, Signal> {
        let table = rec.borrow().table as usize;
        let target = self.no_match_target(rec, rows)?;
        let holds = [
            (Fact::Record, caller == RecordCaller::Record),
            (Fact::Reader, !indirect && self.test_codeunit_code(by)),
            (Fact::Target, probed_read_target(&target)),
            (
                Fact::Sets,
                self.levels_are(access, &[[0, 0, 0, 0]]) && self.probed_sets(table),
            ),
            (Fact::BelowTestMethod, self.frames.len() > self.test_frame_base() + 1),
        ];
        Ok(holds.iter().filter(|(_, h)| !h).map(|(f, _)| *f).collect())
    }

    /// Main's answer in main's shape: corpus:"LT PC Probes"/Op (ops 42-46).
    fn mains_answer(&self, denied: bool, access: Access, by: usize) -> Result<(), Signal> {
        if denied {
            return Err(self.denial_error(access, "Read", "Read", by));
        }
        Ok(())
    }

    /// The value of `fact`, the one fact of main's read that the read of `rec` does not have, when a cell measures it.
    #[allow(clippy::too_many_arguments)]
    fn measured_fact_value(
        &self,
        fact: Fact,
        rec: &crate::records::Rec,
        access: Access,
        indirect: bool,
        by: usize,
        caller: RecordCaller,
        method: RecordOp,
        rows: usize,
    ) -> Result<Option<OneAway>, Signal> {
        let table = rec.borrow().table as usize;
        Ok(match fact {
            Fact::Record => (caller == RecordCaller::RecordRef).then_some(OneAway::RecordRef),
            Fact::Reader => {
                (indirect && self.granted_codeunit_reads(by) && self.codeunit_grant_measured(access, by, method))
                    .then_some(OneAway::CodeunitGrant)
            }
            Fact::Target => self.target_measured(rec, rows)?.then_some(OneAway::Target),
            Fact::Sets => self.two_sets_measured(access, table).then_some(OneAway::TwoSets),
            Fact::BelowTestMethod => (self.frames.len() == self.test_frame_base() + 1).then_some(OneAway::TestMethod),
        })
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
            OneAway::RecordRef | OneAway::Target | OneAway::TwoSets | OneAway::TestMethod => {
                self.denial_error(access, "Read", "Read", by)
            }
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
    /// cells call a procedure of the granted codeunit from the test codeunit (NoMatchReads.al:341, DeniedReadGrantRoutes.al:474).
    fn granted_codeunit_reads(&self, by: usize) -> bool {
        let o = &self.engine.program.objects[by];
        let own = self.frames.iter().rev().take_while(|&&f| f == by).count();
        let plain = |i: usize| {
            let f = &self.call_stack[i];
            !f.event
                && o.routines
                    .get(f.routine)
                    .is_some_and(|r| !r.is_trigger && r.attributes.is_empty())
        };
        o.kind == al_ir::ObjKind::Codeunit
            && own > 0
            && self.record_calls.is_empty()
            && self.only_test_codeunit_frames(by, own)
            && (self.frames.len() - own..self.frames.len()).all(plain)
    }

    /// Whether the Permissions property of codeunit `by` has one explicit entry on the table of `access`, without wildcards or
    /// exclusions, whose letters a cell measures for `method`: `rm`, `RM` and `RIMD` for every read (NoMatchReads.al:341, :367,
    /// cells G and GR; DeniedReadGrantLevels.al:144; DeniedReadGrantRoutes.al:474-536, cells CM, CU and CA); `r`, `R` and `rimd`
    /// for FindSet and IsEmpty only (DeniedReadGrantLevels.al:159-203).
    fn codeunit_grant_measured(&self, access: Access, by: usize, method: RecordOp) -> bool {
        // rm, RM and RIMD.
        const EVERY_READ: [[u8; 5]; 3] = [[2, 0, 2, 0, 0], [1, 0, 1, 0, 0], [1, 1, 1, 1, 0]];
        // r, R and rimd, besides.
        const FINDSET_ISEMPTY: [[u8; 5]; 3] = [[2, 0, 0, 0, 0], [1, 0, 0, 0, 0], [2, 2, 2, 2, 0]];
        let findset_or_isempty = matches!(method, RecordOp::FindSet | RecordOp::IsEmpty);
        let measured = |l: &[u8; 5]| EVERY_READ.contains(l) || (findset_or_isempty && FINDSET_ISEMPTY.contains(l));
        match &*SetModel::of(&self.engine).object_grants(&self.engine, by) {
            Ok(c) => {
                c.wild == crate::permissions::Wildcards::default()
                    && c.cut.is_empty()
                    && c.explicit
                        .binary_search_by_key(&(access.kind, access.id), |&(k, id, _)| (k, id))
                        .is_ok_and(|i| measured(&c.explicit[i].2))
            }
            Err(_) => false,
        }
    }

    /// Whether the table, rows, key, filters and isolation of `rec` are those of a cell of corpus PR 2294 that varies them
    /// (NoMatchReads.al:211-418): a table per company whose one key is a primary key of one Integer or Code field (cells B and E),
    /// with two or three rows (cell B), read on that key ascending; one filter, or two (cell G), each a range of one value in filter
    /// group 0 on a Normal field of type Integer, Code or Boolean (cells C, E and F); ReadIsolation Default or ReadUncommitted
    /// (cell GI).
    fn target_measured(&self, rec: &crate::records::Rec, rows: usize) -> Result<bool, Signal> {
        let t = self.table(rec)?;
        let classes = &self.engine.field_facts[t.object as usize];
        let one_value = |f: &FieldFilter| {
            f.group == 0
                && matches!(&f.expr, FilterExpr::Range(Some(a), Some(b))
                    if matches!(al_builtins::ops::compare_key_value(a, b), Ok(std::cmp::Ordering::Equal)))
                && classes
                    .get(f.field)
                    .is_some_and(|c| c.class == al_ir::FieldClass::Normal)
                && t.fields
                    .get(f.field)
                    .is_some_and(|d| matches!(d.ty, RtType::Integer | RtType::Code(_) | RtType::Boolean))
        };
        let key_typed = |i: usize| matches!(t.fields[i].ty, RtType::Integer | RtType::Code(_));
        let r = rec.borrow();
        Ok(t.per_company
            && matches!(rows, 2 | 3)
            && matches!(t.keys.as_slice(), [pk] if matches!(pk.as_slice(), [i] if key_typed(*i)))
            && r.key == 0
            && r.ascending
            && matches!(r.filters.len(), 1 | 2)
            && r.filters.iter().all(one_value)
            && matches!(r.read_isolation, 0 | crate::recmeta::ISOLATION_READ_UNCOMMITTED))
    }

    /// Whether the sets are 'All Objects' and two sets, each declared by one permission set object of the app of table object
    /// `table`, and give no level on the table, in a test codeunit with TestPermissions Disabled (NoMatchReads.al:507, cell SA).
    fn two_sets_measured(&self, access: Access, table: usize) -> bool {
        let heads = self.engine.program.objects.heads();
        let [all, a, b] = self.permission_roles.as_slice() else {
            return false;
        };
        let of_app = |set: &String| {
            self.declaring_set(set)
                .is_some_and(|i| heads[i].app == heads[table].app)
        };
        all == "ALL OBJECTS"
            && of_app(a)
            && of_app(b)
            && self.levels_are(access, &[[0, 0, 0, 0]])
            && self.test_permissions_disabled()
    }

    /// Whether `rec` reads the rows of another company than the session's.
    pub(crate) fn reads_other_company(&self, rec: &crate::records::Rec) -> bool {
        rec.borrow().company.as_deref().is_some_and(|c| c != &*self.cx.company)
    }

    /// BC's error for FindSet with no match in another company (corpus-pr2329:"REC DnRd Tests", OC_findset_none,
    /// DeniedReadOtherShapes.al:239). It names the company and the session, not the app that reads.
    fn read_denial_other_company(&self, rec: &crate::records::Rec, access: Access, by: usize) -> Signal {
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
