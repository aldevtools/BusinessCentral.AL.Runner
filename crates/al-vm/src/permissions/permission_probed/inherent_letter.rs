//! Lower-case (indirect) letters of `[InherentPermissions]` and the `IndirectRead` text of a read under one (al-runner issue
//! 8066). Entry points: `Session::lower_case_level`, `Session::flag_indirect_read`.
//!
//! The rule, measured by corpus PR 2452 (open; assumption `inherent-permissions-lower-case-letters`): a lower-case letter gives
//! the indirect level for that letter, on any routine of the call stack of the access, and only the `Permissions` property of
//! the object whose code makes the access completes it (the level and the grant are computed in `permissions.rs`, as for
//! every indirect level). The part corpus:"LT IA Inherent Lower Case"/IA_LowerCaseAttribute already pins stays unflagged; the
//! predicates here only decide that flag, not what runs.
//!
//! Upper-case letters are pinned (corpus:"LT CP Permission Leads"/Inherent_PlainMethod, corpus:"LT CP Permission Leads"/Inherent_PlainMethod_EmptyTable, corpus:"LT CP Permission Leads"/Inherent_AttributeMethod, corpus:"LT CP Permission Leads"/Inherent_AttributeThenPlain, corpus:"LT CP Permission Leads"/Inherent_NestedSameCodeunit, corpus:"LT CP Permission Leads"/Inherent_NestedOtherCodeunit, in `permissions.rs`).
use crate::Session;
use crate::permissions::{Access, Levels, Op};
use al_builtins::assumptions::{Assumption, assume};
use al_builtins::record_op::RecordOp;

impl Session {
    /// The level the lower-case letters `letters` (of the attributes on the stack that name `access`, whose level neither the
    /// sets nor the table's property give) add: indirect. `Err` for an object that is no table data, which no cell measures.
    pub(crate) fn lower_case_level(
        &self,
        access: Access,
        letters: &[Levels],
        table: Option<usize>,
        grant: bool,
    ) -> Result<u8, &'static str> {
        if access.kind != 0 {
            return Err("a lower-case [InherentPermissions] letter for an object that is not table data");
        }
        // Pinned: `'i'` on an Insert, allowed with the Permissions property and denied without it (Y19InherentAttrIndirect.al
        // ops 1, 5, 11, 13), and `'r'` on a Read with the property (op 4). `'r'` without it is not pinned.
        let mask = match access.op {
            Op::Insert => Some([0, 2, 0, 0, 0]),
            Op::Read if grant => Some([2, 0, 0, 0, 0]),
            _ => None,
        };
        let pinned = mask.is_some_and(|m| letters.contains(&m)) && table.is_some_and(|t| self.pinned_state(access, t));
        if !pinned {
            assume(Assumption::InherentPermissionsLowerCaseLetters);
        }
        Ok(2)
    }

    /// Flags the `IndirectRead` text of the denied read `method` (Get, Find('=') or FindFirst of an existing row of table object
    /// `table`, by code whose Permissions property grants it) outside the pinned cells: a Get and a FindFirst while `'m'` or
    /// `'d'` alone is on the stack (Y19InherentAttrIndirect.al:59-76, :153-185, ops 2, 3, 6). The text itself depends on the
    /// property only: PR 2452's cells c207, c213, c219, c306 and c602 read before any attributed routine is called.
    pub(crate) fn flag_indirect_read(&self, method: RecordOp, access: Access, table: usize) {
        let pinned = matches!(method, RecordOp::Get | RecordOp::FindFirst)
            && crate::platform::table_inherent(&self.engine, table).is_none()
            && self.inherent_right(access, table, |l| matches!(l, [0, 0, 2, 0, 0] | [0, 0, 0, 2, 0]))
            && self.pinned_state(access, table);
        if !pinned {
            assume(Assumption::InherentPermissionsLowerCaseLetters);
        }
    }

    /// The state of the pinned cells: the sets give nothing on the table (`LT IA None`, Y19InherentAttrIndirect.al:28-32),
    /// which runs no trigger (`LT IA Row`, :14-23), and no record operation's trigger is running.
    fn pinned_state(&self, access: Access, table: usize) -> bool {
        self.levels_are(access, &[[0, 0, 0, 0]])
            && self.table_runs_no_trigger(table)
            && self.record_calls.is_empty()
            && self.probed_sets(table)
    }
}
