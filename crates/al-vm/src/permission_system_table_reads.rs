//! `IsEmpty` and `FindFirst` of a system table that the session's permission sets do not grant (ADR-062, al-runner issue 7854),
//! in the one shape measured, for the 20 tables that deny such a read: an outside reporter's sweep on Business Central 28.4
//! and open corpus PR 1762 at 77ebd393c (codeunit 75453 "LT SR System Reads",
//! tests/al-language/metadata/SystemTableReadsNarrowSet.al:210-544, and codeunit 98003 "LT SR System Reads OnPrem",
//! tests/al-language-onprem/permissions/SystemTableReadsNarrowSetOnPrem.al:135-303; assumption
//! `system-table-read-narrow-set`), measured on a local Business Central 29.0 and by the corpus CI on 27, 28 and 29. Every one
//! of the 20 held a row (SR_Rows, :169-208 and :96-133), so a table of the 20 with no row in the store is not measured. The
//! other 55 tables of the probe let the read through, but the probe does not compare the value the read answers with a
//! granted read: they keep the refusal of `Session::write_denied`, as does every other read.
//!
//! The measured denied reads of system tables, read by `write_denied`. Entry points:
//! `Session::system_table_read_answer`.

use crate::Session;
use crate::permission_bulk_no_match::RecordCaller;
use crate::permissions::{Access, Op};
use crate::records::Rec;
use al_builtins::assumptions::{Assumption, assume};
use al_builtins::native::Signal;
use al_builtins::record_op::RecordOp;

/// Object ids from here on are the platform's own tables.
const SYSTEM_TABLES: u32 = 2_000_000_000;

/// The 20 tables whose measured read BC denies with its Read error (code DB:ClientReadDenied), sorted
/// (SystemTableReadsNarrowSet.al:210-544 and SystemTableReadsNarrowSetOnPrem.al:135-303 of corpus PR 1762; the same in
/// IsEmpty and FindFirst).
const DENIED: [u32; 20] = [
    2_000_000_073, // User Personalization
    2_000_000_076, // Web Service
    2_000_000_080, // Page Data Personalization
    2_000_000_083, // Tenant Profile Setting
    2_000_000_110, // Active Session
    2_000_000_112, // Server Instance
    2_000_000_120, // User
    2_000_000_121, // User Property
    2_000_000_153, // NAV App Installed App
    2_000_000_159, // Data Sensitivity
    2_000_000_168, // Tenant Web Service
    2_000_000_175, // Scheduled Task
    2_000_000_179, // OData Edm Type
    2_000_000_182, // Media Resources
    2_000_000_184, // Tenant Media
    2_000_000_206, // Published Application
    2_000_000_212, // Installed Application
    2_000_000_233, // Tenant Report Layout Selection
    2_000_000_292, // MCP Configuration
    2_000_000_297, // Agent Creation Control
];

impl Session {
    /// BC's answer to the denied `access` that the record method `method` makes on `rec`, when it is the measured read:
    /// `Some(Err(..))` is BC's Read denial, `None` keeps the caller's refusal. Every fact is required by equality, each as the
    /// probe's `RunCase` and `Op` have it (corpus PR 1762 at 77ebd393c, SystemTableReadsNarrowSet.al:888-895 and :1061-1374,
    /// `Result := Format(R<n>.IsEmpty())` or `Format(R<n>.FindFirst())`; SystemTableReadsNarrowSetOnPrem.al:481-487 and
    /// :576-731, with `SFP Mock Switch.SetOnly`, which is `Permissions Mock.Set`):
    /// - the access is a Read of table data of one of the 20 tables in [`DENIED`];
    /// - the method is `IsEmpty` or `FindFirst`, called by AL code on a Record variable, its value used;
    /// - the record is not temporary and holds a fresh variable's view ([`fresh_view`]);
    /// - the session's levels on the table are blank for Read, Insert, Modify and Delete (`LT SR Own Only` names the own
    ///   table only), and the reading object grants nothing (`indirect` false);
    /// - the code is the test codeunit's own (`Session::test_codeunit_code`), of the app under test, with no Permissions
    ///   property, and the codeunit has `TestPermissions = Disabled` (`Session::test_permissions_disabled`);
    /// - the session's sets are those of `Permissions Mock.Set(X)` (`Session::mock_set_one`): 'All Objects' and one set X
    ///   of the reading codeunit's app, which names no system table and no extension extends
    ///   (`Session::own_set_without_system_tables`; `LT SR Own Only`);
    /// - the store holds a row of the table (SR_Rows: every denying table held one);
    /// - last, the target is a measured major, or inherits one (`al_version::system_table_reads_measured`,
    ///   `al_builtins::assumptions::measured_in`, which marks an inherited answer).
    #[allow(clippy::too_many_arguments)]
    pub(crate) fn system_table_read_answer(
        &mut self,
        method: RecordOp,
        rec: &Rec,
        access: Access,
        indirect: bool,
        by: usize,
        caller: RecordCaller,
    ) -> Option<Result<(), Signal>> {
        let measured = DENIED.binary_search(&access.id).is_ok()
            && access.op == Op::Read
            && access.kind == 0
            && matches!(method, RecordOp::IsEmpty | RecordOp::FindFirst)
            && caller == RecordCaller::Record
            && self.is_al_record_call(method, rec)
            && self.ret_used
            && fresh_view(rec)
            && !indirect
            && self.table_levels(access.id) == Some([0, 0, 0, 0])
            && self.own_test_codeunit_without_permissions(by)
            && self.test_permissions_disabled()
            && self
                .mock_set_one()
                .is_some_and(|set| self.own_set_without_system_tables(set, by))
            && self.store_rows(rec) == Some(true);
        let target = self.engine.target.as_ref();
        if !(measured && al_builtins::assumptions::measured_in(target, al_version::system_table_reads_measured(target)))
        {
            return None;
        }
        assume(Assumption::SystemTableReadNarrowSet);
        Some(Err(self.denial_error(access, "Read", "Read", by)))
    }

    /// Whether permission set object `set` belongs to the app of object `by` and names no system table: no included or
    /// excluded set, no wildcard, every object it grants has an id below the system range (`LT SR Own Only` grants the own
    /// table only), and no permission set extension of any app extends it (the session's sets take an extension's grants and
    /// included sets; `LT SR Own Only` has none).
    fn own_set_without_system_tables(&self, set: usize, by: usize) -> bool {
        let program = &self.engine.program;
        let o = &program.objects[set];
        let included = o.properties.iter().any(|(k, _)| {
            k.eq_ignore_ascii_case("IncludedPermissionSets") || k.eq_ignore_ascii_case("ExcludedPermissionSets")
        });
        let Ok(content) = crate::platform::object_grants(&self.engine, set) else {
            return false;
        };
        let extended = program
            .objects
            .heads()
            .iter()
            .any(|e| e.kind == al_ir::ObjKind::PermissionSetExtension && e.extends_id == o.id);
        o.app == program.objects[by].app
            && !included
            && !extended
            && content.wild == crate::permissions::Wildcards::default()
            && content.unread_system.is_empty()
            && content.cut.is_empty()
            && content.explicit.iter().all(|&(_, id, _)| id < SYSTEM_TABLES)
    }

    /// The session's levels of Read, Insert, Modify and Delete on table `id` (0 blank, 1 Yes, 2 Indirect).
    fn table_levels(&self, id: u32) -> Option<[u8; 4]> {
        let eff = self.permissions.as_ref()?;
        let level = |op| eff.level(Access { kind: 0, id, op });
        Some([level(Op::Read), level(Op::Insert), level(Op::Modify), level(Op::Delete)])
    }

    /// Whether the code that reads is the test codeunit's own (the test method, or procedures without attributes of that
    /// codeunit it calls), the codeunit belongs to the app under test and has no Permissions property.
    fn own_test_codeunit_without_permissions(&self, by: usize) -> bool {
        let program = &self.engine.program;
        let o = &program.objects[by];
        self.test_codeunit_code(by)
            && program.apps.get(o.app as usize).is_some_and(|a| !a.dependency)
            && o.properties.iter().all(|(k, _)| !k.eq_ignore_ascii_case("Permissions"))
    }

    /// Whether the store holds a row of `rec`'s table in its company; `None` when the store cannot tell.
    fn store_rows(&mut self, rec: &Rec) -> Option<bool> {
        let t = self.table(rec).ok()?;
        let cx = self.cx_for(rec, &t).ok()?;
        let rows = al_data::Store::count(&*self.store_for(rec).ok()?, &cx, &t, &[]).ok()?;
        Some(rows > 0)
    }
}

/// A fresh Record variable's view, as the probe's local `R<n>` holds it: no filter in any filter group, MarkedOnly off, no
/// marks, the primary key ascending, no SetLoadFields or SetAutoCalcFields, the first option of SecurityFiltering and
/// ReadIsolation, filter group 0, the session's company.
fn fresh_view(rec: &Rec) -> bool {
    let r = rec.borrow();
    !r.temporary
        && r.filters.is_empty()
        && !r.marked_only
        && r.marks.is_empty()
        && r.key == 0
        && r.adhoc.is_none()
        && r.ascending
        && r.field_descending == 0
        && r.load.list.request().is_none()
        && r.auto_calc.is_empty()
        && r.security_filtering == 0
        && r.read_isolation.assigned() == 0
        && r.filter_group == 0
        && r.company.is_none()
        && !r.change_company_called
        && !r.crm
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn the_denied_list_is_sorted_and_in_the_system_range() {
        assert!(DENIED.windows(2).all(|w| w[0] < w[1]));
        assert!(DENIED.iter().all(|&id| id >= SYSTEM_TABLES));
    }
}
