//! The tables a reach can change with what the runtime writes itself: a Rename rewrites the rows that relate to the renamed
//! one, the delete of a User row takes its User Property row (al-vm `also_written.rs`). Entry point: `ReachIndex::changed_tables`.

use super::{AlsoWritten, BTreeSet, Lowered, ObjKind, ReachFacts, ReachIndex, Rec, Step, Walk, ops};
use al_builtins::record_op::RecordOp;

impl Walk<'_> {
    /// [`Step::Also`]: notes what the runtime writes itself, and enters the subscribers it runs with that. A Rename in
    /// another company raises each rewritten related row's after-event (al-vm `rename.rs` `follow_rows`, assumption
    /// `rename-raises-related-row-events`). The walk does not know the company, so it enters them for every Rename. No
    /// other such write raises an event.
    pub(super) fn also(&mut self, a: AlsoWritten) {
        if !self.facts || !self.out.also_written.insert(a) || self.calls_only {
            return;
        }
        let AlsoWritten::RelatedTo(t) = a else { return };
        let (index, events) = (self.index, self.events);
        for &related in index.rewritten_by(self.lowered, t) {
            for event in ["onafterrenameevent", "onaftermodifyevent"] {
                let subs = events.subscribers.get(&(related as usize, event.to_string()));
                self.stack
                    .extend(subs.into_iter().flatten().map(|s| (s.object, s.routine)));
            }
        }
    }
}

impl ReachIndex {
    /// The tables a Rename of a row of table `t` rewrites.
    fn rewritten_by(&self, lowered: &Lowered, t: u32) -> &BTreeSet<u32> {
        let t = t as usize;
        self.rewritten[t].get_or_init(|| al_vm::tables_a_rename_rewrites(&lowered.program, t))
    }

    /// The tables reach `f` can change as far as it names them: those it writes, and those the runtime writes itself along
    /// with it (corpus:"LT TR Arms"/Seed Rename_FollowsOnlyTheArmsThatApply for a Rename). What `f` does not name is
    /// `writes_any` and `unknown`.
    pub(crate) fn changed_tables(&self, lowered: &Lowered, f: &ReachFacts) -> BTreeSet<u32> {
        let mut out = f.writes.clone();
        for also in &f.also_written {
            match *also {
                AlsoWritten::RelatedTo(t) => out.extend(self.rewritten_by(lowered, t)),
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
