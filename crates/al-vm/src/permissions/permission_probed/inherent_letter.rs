//! Lower-case (indirect) letters of `[InherentPermissions]` and the `IndirectRead` text of a read under one (al-runner issue
//! 8066). Entry points: `Session::lower_case_level`, `Session::flag_indirect_read`.
//!
//! The rule, measured by corpus PR 2452 (open; assumption `inherent-permissions-lower-case-letters`): a lower-case letter gives
//! the indirect level for that letter, on any routine of the call stack of the access, and only the `Permissions` property of
//! the object whose code makes the access completes it (the level and the grant are computed in `permissions.rs`, as for
//! every indirect level). The part corpus:"LT IA Inherent Lower Case"/IA_LowerCaseAttribute already pins stays unflagged, in
//! its own shape (kind of object, frames, properties); the predicates here only decide that flag, not what runs.
//!
//! Upper-case letters are pinned (corpus:"LT CP Permission Leads"/Inherent_PlainMethod, corpus:"LT CP Permission Leads"/Inherent_PlainMethod_EmptyTable, corpus:"LT CP Permission Leads"/Inherent_AttributeMethod, corpus:"LT CP Permission Leads"/Inherent_AttributeThenPlain, corpus:"LT CP Permission Leads"/Inherent_NestedSameCodeunit, corpus:"LT CP Permission Leads"/Inherent_NestedOtherCodeunit, in `permissions.rs`).
use crate::Session;
use crate::permissions::{Access, Levels, Op, SetModel};
use al_builtins::assumptions::{Assumption, assume};
use al_builtins::record_op::RecordOp;

impl Session {
    /// The level the lower-case letters `letters` (the levels of an attribute that names `access`, and the index into
    /// `frames` of its routine) add to a level neither the sets nor the table's property give: indirect. `caller` is the
    /// object whose code makes the access. `Err` for an object that is no table data, which no cell measures.
    pub(crate) fn lower_case_level(
        &self,
        access: Access,
        letters: &[(Levels, usize)],
        caller: usize,
        table: Option<usize>,
        grant: bool,
        sums: bool,
    ) -> Result<u8, &'static str> {
        use al_ir::ObjKind as K;
        let last = self.frames.len().wrapping_sub(1);
        // Corpus PR 2487 measures the letter on the accessing procedure for pages, reports and extensions; a letter on a
        // caller is measured for codeunits, their triggers-in-tables and queries only. An xmlport is not measured.
        match self.engine.program.objects.heads()[caller].kind {
            K::Codeunit | K::Table | K::Query => {}
            K::Page | K::Report | K::TableExtension | K::PageExtension if letters.iter().any(|&(_, i)| i == last) => {}
            _ => return Err("a lower-case [InherentPermissions] letter in a shape no probe measures"),
        }
        if access.kind != 0 {
            return Err("a lower-case [InherentPermissions] letter for an object that is not table data");
        }
        let pinned = letters
            .iter()
            .all(|&(l, i)| self.pinned_letter(access, l, i, caller, table, grant));
        if sums || !pinned {
            assume(Assumption::InherentPermissionsLowerCaseLetters);
        }
        // A CalcSums under a letter needs no grant (corpus PR 2487): the level is Yes.
        Ok(if sums { 1 } else { 2 })
    }

    /// Whether the letter is in the shape corpus:"LT IA Inherent Lower Case" pins.
    fn pinned_letter(
        &self,
        access: Access,
        l: Levels,
        frame: usize,
        caller: usize,
        table: Option<usize>,
        grant: bool,
    ) -> bool {
        // The letter and the access it covers: `'i'` on an Insert (corpus:"LT IA With Perms"/InsertOnCaller, corpus:"LT IA With Perms"/ModifyOnCaller, corpus:"LT IA With Perms"/InsertI, ops 1 and 5, allowed with
        // the Permissions property; corpus:"LT IA No Perms"/InsertOnCaller, corpus:"LT IA No Perms"/InsertI, ops 11 and 13, denied without it) and `'r'` on a Read with the Permissions
        // property (corpus:"LT IA With Perms"/ReadR, op 4). `'r'` without it is not measured.
        let letter = match access.op {
            Op::Insert => l == [0, 2, 0, 0, 0],
            Op::Read => l == [2, 0, 0, 0, 0] && grant,
            _ => false,
        };
        letter && table.is_some_and(|t| self.inherent_letter_shape(t, frame, caller, access))
    }

    /// Flags the `IndirectRead` text of the denied read `method` of table object `table`, by the code of object `by` whose
    /// Permissions property grants it, outside the pinned cells. The text itself depends on the property only: PR 2452's
    /// cells c207, c213, c219, c306 and c602 read before any attributed routine is called.
    pub(crate) fn flag_indirect_read(&self, method: RecordOp, access: Access, table: usize, by: usize) {
        if !(matches!(method, RecordOp::Get | RecordOp::FindFirst) && self.pinned_indirect_read(access, table, by)) {
            assume(Assumption::InherentPermissionsLowerCaseLetters);
        }
    }

    /// Whether a denied Read of table object `table` by codeunit `by`, whose Permissions property grants it, is in the shape
    /// corpus:"LT IA Inherent Lower Case" measures with an attribute on the stack whose letter does not cover the read: `'m'` on the writer
    /// (`ModifyM`, Y19InherentAttrIndirect.al:59-66, op 2) or on its caller (`ModifyOnCaller`, :47-48, op 6) and `'d'` on the
    /// writer (`DeleteD`, :68-76, op 3), each denied as `IndirectRead` (:168-177); otherwise
    /// [`Session::inherent_letter_shape`].
    fn pinned_indirect_read(&self, access: Access, table: usize, by: usize) -> bool {
        let n = self.frames.len();
        if access.kind != 0 || access.op != Op::Read || n < 2 || self.call_stack.len() != n {
            return false;
        }
        let engine = self.engine.clone();
        let model = SetModel::of(&engine);
        let letter = |i: usize| -> bool {
            let g = model.inherent_of(&engine, self.frames[i], self.call_stack[i].routine);
            matches!(g.as_slice(), [Ok(Some((0, id, l)))] if *id == access.id && (*l == [0, 0, 2, 0, 0] || *l == [0, 0, 0, 2, 0]))
        };
        let frame = match (letter(n - 2), letter(n - 1)) {
            (true, false) => n - 2,
            (false, true) => n - 1,
            _ => return false,
        };
        let permissions_only = matches!(engine.program.objects[by].properties.as_slice(), [(k, _)] if k.eq_ignore_ascii_case("Permissions"));
        permissions_only && self.inherent_letter_shape(table, frame, by, access)
    }

    /// The measured shape. The sets give nothing on the table (`LT IA None`, :28-32, by `Mock.Set`, :198), which runs no
    /// trigger (`LT IA Row`, :14-23), and no record call is running. The frames are the test method, RunCase and Op of the test codeunit (:150-230), then exactly two procedures of
    /// codeunit `caller`, the attribute on one of them and none on the other: the public procedure calls the local one that
    /// writes (`InsertOnWriter` / `InsertI`, `ReadOnWriter` / `ReadR`, the attribute on the writer) or the public procedure
    /// with the attribute calls a local one without (`InsertOnCaller` / `InsertPlain`). The codeunit has no property or only
    /// `Permissions = tabledata <the table> = rimd` (:35-37, :106).
    fn inherent_letter_shape(&self, table: usize, frame: usize, caller: usize, access: Access) -> bool {
        let n = self.frames.len();
        if n < 2 || self.call_stack.len() != n || (frame != n - 1 && frame != n - 2) {
            return false;
        }
        let engine = self.engine.clone();
        let o = &engine.program.objects[caller];
        let own = (n - 2..n).all(|i| {
            let f = &self.call_stack[i];
            let attrs = o
                .routines
                .get(f.routine)
                .map(|r| (r.is_trigger, r.attributes.as_slice()));
            let attributes_ok = match attrs {
                Some((false, [a])) if i == frame => a.name.eq_ignore_ascii_case("InherentPermissions"),
                Some((false, [])) => i != frame,
                _ => false,
            };
            self.frames[i] == caller && !f.event && attributes_ok
        });
        let properties_ok = match o.properties.as_slice() {
            [] => true,
            [(k, _)] if k.eq_ignore_ascii_case("Permissions") => {
                match &*SetModel::of(&engine).object_grants(&engine, caller) {
                    Ok(c) => {
                        matches!(c.explicit.as_slice(), [(0, id, [2, 2, 2, 2, 0])] if *id == access.id)
                            && c.wild == crate::permissions::Wildcards::default()
                    }
                    Err(_) => false,
                }
            }
            _ => false,
        };
        o.kind == al_ir::ObjKind::Codeunit
            && own
            && properties_ok
            && self.levels_are(access, &[[0, 0, 0, 0]])
            && self.table_runs_no_trigger(table)
            && self.record_calls.is_empty()
            && self.probed_sets(table)
            && self.only_test_codeunit_frames(caller, 2)
    }
}
