//! `IsEmpty` and `FindFirst` of a system table that the session's permission sets do not grant (ADR-062, al-runner issue 7854),
//! in the one shape measured: an outside reporter's sweep on Business Central 28.4 and open corpus PR 1762 at cdaa7a32 on Business Central 29.0 (codeunit 75453
//! "LT SR System Reads", tests/al-language/metadata/SystemTableReadsNarrowSet.al:210-544, and codeunit 98003 "LT SR System
//! Reads OnPrem", tests/al-language-onprem/permissions/SystemTableReadsNarrowSetOnPrem.al:135-303; assumption
//! `system-table-read-narrow-set`). Of the 75 tables measured, 55 let the read through and 20 raise BC's Read denial; every
//! one of the 20 held a row (SR_Rows, :169-208 and :96-133), so a table of the 20 with no row in the store is not measured.
//! Every other read keeps the refusal of `Session::write_denied`.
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

/// What BC does with the measured read of a system table under sets that do not grant it.
#[derive(Clone, Copy, PartialEq, Eq, Debug)]
enum Answer {
    /// The read goes on and answers as under a granted set.
    Through,
    /// BC raises its Read denial (code DB:ClientReadDenied).
    Denied,
}

use Answer::{Denied, Through};

/// The 75 measured tables by id, sorted, with BC's answer (SystemTableReadsNarrowSet.al:210-544 and
/// SystemTableReadsNarrowSetOnPrem.al:135-303 of corpus PR 1762; the same in IsEmpty and FindFirst).
const MEASURED: [(u32, Answer); 75] = [
    (2_000_000_004, Through), // Permission Set
    (2_000_000_005, Through), // Permission
    (2_000_000_026, Through), // Integer
    (2_000_000_039, Through), // Printer
    (2_000_000_049, Through), // Code Coverage
    (2_000_000_050, Through), // Language Selection
    (2_000_000_053, Through), // Access Control
    (2_000_000_058, Through), // AllObjWithCaption
    (2_000_000_063, Through), // Key
    (2_000_000_068, Through), // Record Link
    (2_000_000_073, Denied),  // User Personalization
    (2_000_000_076, Denied),  // Web Service
    (2_000_000_078, Through), // Chart
    (2_000_000_080, Denied),  // Page Data Personalization
    (2_000_000_083, Denied),  // Tenant Profile Setting
    (2_000_000_095, Through), // API Webhook Subscription
    (2_000_000_096, Through), // API Webhook Notification
    (2_000_000_098, Through), // API Webhook Notification Aggr
    (2_000_000_110, Denied),  // Active Session
    (2_000_000_112, Denied),  // Server Instance
    (2_000_000_114, Through), // Document Service
    (2_000_000_115, Through), // Document Service Scenario
    (2_000_000_120, Denied),  // User
    (2_000_000_121, Denied),  // User Property
    (2_000_000_130, Through), // Device
    (2_000_000_132, Through), // Entity Text
    (2_000_000_135, Through), // Table Synch. Setup
    (2_000_000_136, Through), // Table Metadata
    (2_000_000_137, Through), // CodeUnit Metadata
    (2_000_000_138, Through), // Page Metadata
    (2_000_000_139, Through), // Report Metadata
    (2_000_000_140, Through), // Event Subscription
    (2_000_000_141, Through), // Table Relations Metadata
    (2_000_000_142, Through), // Query Metadata
    (2_000_000_146, Through), // Intelligent Cloud
    (2_000_000_153, Denied),  // NAV App Installed App
    (2_000_000_157, Through), // NAV App Extra
    (2_000_000_159, Denied),  // Data Sensitivity
    (2_000_000_165, Through), // Tenant Permission Set
    (2_000_000_166, Through), // Tenant Permission
    (2_000_000_167, Through), // Aggregate Permission Set
    (2_000_000_168, Denied),  // Tenant Web Service
    (2_000_000_170, Through), // Configuration Package File
    (2_000_000_175, Denied),  // Scheduled Task
    (2_000_000_178, Through), // All Profile
    (2_000_000_179, Denied),  // OData Edm Type
    (2_000_000_182, Denied),  // Media Resources
    (2_000_000_184, Denied),  // Tenant Media
    (2_000_000_187, Through), // Tenant Profile Page Metadata
    (2_000_000_189, Through), // Tenant License State
    (2_000_000_194, Through), // Webhook Notification
    (2_000_000_196, Through), // Object Options
    (2_000_000_199, Through), // Webhook Subscription
    (2_000_000_201, Through), // NAV App Setting
    (2_000_000_203, Through), // Report Data Items
    (2_000_000_205, Through), // Object Access Intent Override
    (2_000_000_206, Denied),  // Published Application
    (2_000_000_211, Through), // Feature Key
    (2_000_000_212, Denied),  // Installed Application
    (2_000_000_228, Through), // Report Settings Override
    (2_000_000_232, Through), // Tenant Report Layout
    (2_000_000_233, Denied),  // Tenant Report Layout Selection
    (2_000_000_234, Through), // Report Layout List
    (2_000_000_237, Through), // Privacy Notice
    (2_000_000_238, Through), // Privacy Notice Approval
    (2_000_000_250, Through), // Metadata Permission Set
    (2_000_000_252, Through), // Metadata Permission Set Rel.
    (2_000_000_253, Through), // Tenant Permission Set Rel.
    (2_000_000_255, Through), // Signup Context
    (2_000_000_280, Through), // XmlPort Metadata
    (2_000_000_288, Through), // Code Coverage Test Lookup
    (2_000_000_289, Through), // Code Coverage Tests Run
    (2_000_000_292, Denied),  // MCP Configuration
    (2_000_000_293, Through), // MCP Configuration Tool
    (2_000_000_297, Denied),  // Agent Creation Control
];

impl Session {
    /// BC's answer to the denied `access` that the record method `method` makes on `rec`, when it is the measured read:
    /// `Some(Ok(()))` lets it through, `Some(Err(..))` is BC's Read denial, `None` keeps the caller's refusal. Every fact is
    /// required by equality, each as the probe's `RunCase` and `Op` have it (corpus PR 1762 at cdaa7a32,
    /// SystemTableReadsNarrowSet.al:888-895 and :1061-1374, `Result := Format(R<n>.IsEmpty())` or `Format(R<n>.FindFirst())`;
    /// SystemTableReadsNarrowSetOnPrem.al:481-487 and :576-731). The probe tells only through from denied: a read let
    /// through answers from the store as under a granted set (SR_Granted_IsEmpty, SR_Granted_FindFirst):
    /// - the target is Business Central 28 or 29 (`al_version::system_table_reads_measured`);
    /// - the access is a Read of table data of one of the 75 measured tables;
    /// - the method is `IsEmpty` or `FindFirst`, called by AL code on a Record variable, its value used;
    /// - the record is not temporary and holds a fresh variable's view ([`fresh_view`]);
    /// - the session's levels on the table are blank for Read, Insert, Modify and Delete (`LT SR Own Only` names the own
    ///   table only), and the reading object grants nothing (`indirect` false);
    /// - the code is the test codeunit's own (`Session::test_codeunit_code`), of the app under test, with no Permissions
    ///   property;
    /// - for a table that denies: the store holds a row of it (SR_Rows: every denying table held one).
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
        let answer = MEASURED
            .binary_search_by_key(&access.id, |&(id, _)| id)
            .ok()
            .map(|i| MEASURED[i].1)?;
        let measured = al_version::system_table_reads_measured(self.engine.target.as_ref())
            && access.op == Op::Read
            && access.kind == 0
            && matches!(method, RecordOp::IsEmpty | RecordOp::FindFirst)
            && caller == RecordCaller::Record
            && self.is_al_record_call(method, rec)
            && self.ret_used
            && fresh_view(rec)
            && !indirect
            && self.table_levels(access.id) == Some([0, 0, 0, 0])
            && self.own_test_codeunit_without_permissions(by);
        if !measured {
            return None;
        }
        match answer {
            Through => {
                assume(Assumption::SystemTableReadNarrowSet);
                Some(Ok(()))
            }
            Denied if self.store_rows(rec) == Some(true) => {
                assume(Assumption::SystemTableReadNarrowSet);
                Some(Err(self.denial_error(access, "Read", "Read", by)))
            }
            Denied => None,
        }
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
        && r.load.request.is_none()
        && r.auto_calc.is_empty()
        && r.security_filtering == 0
        && r.read_isolation == 0
        && r.filter_group == 0
        && r.company.is_none()
        && !r.change_company_called
        && !r.crm
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn the_measured_list_is_sorted_and_holds_55_through_and_20_denied() {
        assert!(MEASURED.windows(2).all(|w| w[0].0 < w[1].0));
        assert_eq!(MEASURED.iter().filter(|(_, a)| *a == Through).count(), 55);
        assert_eq!(MEASURED.iter().filter(|(_, a)| *a == Denied).count(), 20);
    }
}
