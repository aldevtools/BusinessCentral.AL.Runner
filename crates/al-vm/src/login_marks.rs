//! The login slice of ADR-086 (stage 1): the values the test session's login leaves keep the assumption ids of the
//! marked reads they come from, and a test carries those ids only where its code uses one of the values, not because
//! the login ran. al-testrun runtime/run.rs `open_company` runs the login inside a value scope
//! (`al_builtins::assumptions::value_scope`) and hands its marks here ([`Session::mark_login_values`]), on every path a
//! session gets its login by (its own, a replayed login start, the held login's image). The values: WorkDate
//! ([`LoginMarks::work_date`], read by `Session::work_date_day`), the globals of the SingleInstance codeunits the session
//! holds after the login ([`LoginMarks::singles`], read by interp.rs `global_value_as`), and the Global Triggers setups
//! it holds (globaltriggers.rs `GlobalSetup::marks`). A row the login writes carries them itself (al-data row marks,
//! `assumptions::carried`).

use crate::Session;
use al_builtins::assumptions::{HitBits, marks_reach};
use std::collections::BTreeMap;

/// The marks of the values the login left (see the module comment). Each session starts without.
#[derive(Debug, Default, Clone)]
pub(crate) struct LoginMarks {
    /// The marks WorkDate carries; `WorkDate(d)` drops them (the new date's own reads reached the test when they ran).
    pub(crate) work_date: HitBits,
    /// Per SingleInstance codeunit (object index) whose instance the session held after the login: the marks its globals
    /// carry. Dropped with the session's instances (`Session::reset_single_instances`).
    pub(crate) singles: BTreeMap<usize, HitBits>,
}

impl Session {
    /// The login of this session left its values (see the module comment) after reading values that carry `marks`:
    /// WorkDate, when the login set it, the globals of every SingleInstance codeunit the session holds, and every Global
    /// Triggers setup it holds carry them.
    pub fn mark_login_values(&mut self, marks: HitBits) {
        if marks == HitBits::EMPTY {
            return;
        }
        if self.work_date.is_some() {
            self.login_marks.work_date = self.login_marks.work_date | marks;
        }
        for &o in self.singletons.keys() {
            let m = self.login_marks.singles.entry(o).or_insert(HitBits::EMPTY);
            *m = *m | marks;
        }
        for s in self.events.global_setups.values_mut() {
            s.marks = s.marks | marks;
        }
    }

    /// The marks of every Global Triggers setup the session holds: al-testrun keeps them with a login start, whose
    /// replay hands them back through [`Session::mark_login_values`].
    pub fn setup_marks(&self) -> HitBits {
        (self.events.global_setups.values()).fold(HitBits::EMPTY, |m, s| m | s.marks)
    }

    /// A global of the instance of codeunit `object` is read by its name (interp.rs `global_value_as`).
    #[inline]
    pub(crate) fn single_login_read(&self, object: usize) {
        if let Some(&m) = self.login_marks.singles.get(&object) {
            marks_reach(m);
        }
    }
}
