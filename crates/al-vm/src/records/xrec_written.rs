//! Where the mark of a served xRec goes when an extension's trigger only writes what it read of it into a SingleInstance
//! codeunit (assumption `xrec-insert-delete-call`; corpus PR 1794 XRecInsDelObjects.al:103-137 `LogTrigger`, XsmXbExts.al
//! `LogTrigger` into "XA XSM Log"). A test sees the xRec of the call only through what its trigger wrote, so a trigger whose
//! run wrote nothing but SingleInstance globals hands the mark to the globals it wrote (`Session::mark_singles_held`): a
//! test that never reads one of them runs clean, and a read of one flags, as a read of the xRec itself would. The globals
//! it wrote are the ones a write reached while it ran (`Session::note_global_written`: an assignment, also of the value the
//! global held, and the write-back of a builtin that is no known read of its receiver, `Session::note_builtin_back`), and
//! those whose value differs between the stamps before and after the run. Anything not proven harmless keeps the mark at
//! the trigger (`MarkedUses::wrote_other`, deny by default): a global of a table extension, of another codeunit instance
//! or of a page, a builtin that is no known read of a handle (`Session::note_builtin_call`, for every receiver form), a
//! write into a temporary record or one of its fields, a .NET member, a bound subscription:
//! that place may hold the xRec for a test to read. The marks of later runs and
//! operations add to the ones the instance carries; none narrows them. Every other run keeps
//! the mark at once: a trigger that changed rows, Rec, the session language, WorkDate, a number sequence, isolated storage or
//! `Random`, that ran with a UI handler bound (a handler can keep what the dialog showed in a global of the test), that
//! failed, or whose instance already carries another mark. Entry point: `Session::follow_xrec_marks`.

use super::Rec;
use super::insert_delete_xrec::fields_identical;
use crate::Session;
use crate::single_unmeasured::HeldSource;
use al_builtins::assumptions::{Assumption, HitBits, add_hit_bits, take_hit_bits};
use al_builtins::native::Signal;
use std::collections::{BTreeMap, BTreeSet};

impl Session {
    /// Runs `run`, one extension trigger of a measured call on `rec`, and keeps the mark of a served xRec read in it
    /// (`served_xrec_read`) with what it wrote where that is only SingleInstance globals (see the module comment).
    pub(super) fn follow_xrec_marks(
        &mut self,
        rec: &Rec,
        run: impl FnOnce(&mut Self) -> Result<(), Signal>,
    ) -> Result<(), Signal> {
        let mark = HitBits::EMPTY.with(Assumption::XRecInsertDeleteCall);
        let earlier = take_hit_bits();
        let stamp = self.left_stamp();
        let counter = self.store_mut().change_counter();
        let fields = rec.borrow().fields.to_vec();
        let (ran, uses) = self.marked_uses_in(run);
        let made = take_hit_bits();
        add_hit_bits(earlier);
        if !made.has(Assumption::XRecInsertDeleteCall) {
            add_hit_bits(made);
            return ran;
        }
        let change = stamp.changed(&self.left_stamp());
        let written = self.singles_written(&uses, change.singles);
        let only_singles = ran.is_ok()
            && !written.is_empty()
            && !uses.wrote_other
            && change.session.is_none()
            && !change.number_sequences
            && !change.isolated_storage
            && !change.random
            && self.store_mut().tables_changed_since(counter).is_empty()
            && fields_identical(&rec.borrow().fields, &fields)
            && !self.has_any_ui_handler();
        let kept = if only_singles {
            let which: BTreeSet<usize> = written.keys().copied().collect();
            self.mark_singles_held(&[HeldSource(mark, Some(&which), Some(&written))])
        } else {
            mark
        };
        add_hit_bits(made.without(mark) | kept);
        ran
    }

    /// The globals of each SingleInstance codeunit's instance the run wrote: every global a write reached (also with the
    /// value it held, [`Session::note_global_written`]; a write that names no global, as `ClearAll`, reaches every one),
    /// and every global whose value differs between the two stamps (`changed`), which a write this scope did not see
    /// (a path no funnel notes) would have changed.
    fn singles_written(
        &self,
        uses: &crate::MarkedUses,
        changed: BTreeMap<usize, BTreeSet<usize>>,
    ) -> BTreeMap<usize, BTreeSet<usize>> {
        let mut out = changed;
        for (&o, globals) in &uses.written {
            let Some(inst) = self.singletons.get(&o) else { continue };
            let set = out.entry(o).or_default();
            match globals {
                Some(g) => set.extend(g),
                None => set.extend(0..inst.borrow().globals.len()),
            }
        }
        out
    }
}
