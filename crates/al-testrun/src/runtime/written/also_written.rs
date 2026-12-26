//! The tables a reach can change with what the runtime writes itself: a Rename rewrites the rows that relate to the renamed
//! one, the delete of a User row takes its User Property row (al-vm `also_written.rs`). Entry point: `ReachIndex::changed_tables`.

use super::{AlsoWritten, BTreeSet, Lowered, ObjKind, ReachFacts, ReachIndex, Rec, Step, ops};
use al_builtins::record_op::RecordOp;

impl ReachIndex {
    /// The tables reach `f` can change as far as it names them: those it writes, and those the runtime writes itself along
    /// with it (corpus:"LT TR Arms"/Seed Rename_FollowsOnlyTheArmsThatApply for a Rename). What `f` does not name is
    /// `writes_any` and `unknown`.
    pub(crate) fn changed_tables(&self, lowered: &Lowered, f: &ReachFacts) -> BTreeSet<u32> {
        let mut out = f.writes.clone();
        for also in &f.also_written {
            match *also {
                AlsoWritten::RelatedTo(t) => {
                    let t = t as usize;
                    out.extend(self.rewritten[t].get_or_init(|| al_vm::tables_a_rename_rewrites(&lowered.program, t)));
                }
                AlsoWritten::Platform(id) => out.extend(self.by_id.get(&(ObjKind::Table, id)).map(|&t| t as u32)),
                AlsoWritten::CompanyData => {
                    let heads = lowered.program.objects.heads().iter().enumerate();
                    out.extend(
                        heads
                            .filter(|(_, o)| o.table.as_ref().is_some_and(|t| t.per_company))
                            .map(|(t, _)| t as u32),
                    );
                }
            }
        }
        out
    }
}

impl Rec<'_> {
    /// What the runtime writes itself along with the row operations `op` (bits of [`ops`]) on stored rows of table `t`.
    pub(super) fn also_written_by_row(&mut self, t: u32, op: u8) {
        let head = &self.lowered.program.objects.heads()[t as usize];
        for (bit, row_op) in [
            (ops::INSERT, RecordOp::Insert),
            (ops::MODIFY, RecordOp::Modify),
            (ops::DELETE, RecordOp::Delete),
            (ops::RENAME, RecordOp::Rename),
        ] {
            if op & bit != 0 {
                for a in al_vm::also_written_by_row(head, t, row_op) {
                    self.step(Step::Also(a));
                }
            }
        }
    }
}
