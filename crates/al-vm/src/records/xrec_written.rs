//! Where the mark of a served xRec goes when an extension's trigger only writes what it read of it into a SingleInstance
//! codeunit (assumption `xrec-insert-delete-call`; corpus PR 1794 XRecInsDelObjects.al:103-137 `LogTrigger`, XsmXbExts.al
//! `LogTrigger` into "XA XSM Log"). A test sees the xRec of the call only through what its trigger wrote, so a trigger whose
//! run left nothing but SingleInstance globals changed hands the mark to those instances (`Session::mark_singles_held`): a
//! test that never reads one runs clean, and a read of one flags, as a read of the xRec itself would. Every other run keeps
//! the mark at once: a trigger that changed rows, Rec, the session language, WorkDate, a number sequence, isolated storage or
//! `Random`, that ran with a UI handler bound (a handler can keep what the dialog showed in a global of the test), that
//! failed, or whose instance already carries another mark. Entry point: `Session::follow_xrec_marks`.

use super::Rec;
use super::insert_delete_xrec::fields_identical;
use crate::Session;
use crate::single_unmeasured::HeldSource;
use al_builtins::assumptions::{Assumption, HitBits, add_hit_bits, take_hit_bits};
use al_builtins::native::Signal;
use std::collections::BTreeSet;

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
        let ran = run(self);
        let made = take_hit_bits();
        add_hit_bits(earlier);
        if !made.has(Assumption::XRecInsertDeleteCall) {
            add_hit_bits(made);
            return ran;
        }
        let change = stamp.changed(&self.left_stamp());
        let only_singles = ran.is_ok()
            && !change.singles.is_empty()
            && change.session.is_none()
            && !change.number_sequences
            && !change.isolated_storage
            && !change.random
            && self.store_mut().tables_changed_since(counter).is_empty()
            && fields_identical(&rec.borrow().fields, &fields)
            && !self.has_any_ui_handler();
        let kept = if only_singles {
            let written: BTreeSet<usize> = change.singles.keys().copied().collect();
            self.mark_singles_held(&[HeldSource(mark, Some(&written), Some(&change.singles))])
        } else {
            mark
        };
        add_hit_bits(made.without(mark) | kept);
        ran
    }
}
