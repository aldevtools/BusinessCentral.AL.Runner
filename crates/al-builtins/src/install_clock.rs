//! The clock of install code, which runs before the run clock (ADR-045 amendment 2026-12-23), as the values it left: an order
//! or a difference of two DateTimes or Times that is another one without the lead is a flagged pass (assumption
//! `install-row-created-at`), every other one is what it was. Entries: [`begin`] and [`end`] (al-vm `Session::move_install_clock`),
//! [`window`] and [`set_window`] (a baseline keeps it), then [`note_order`] and [`note_difference`] (`ops.rs`).

use crate::assumptions::{Assumption, assume};
use std::cell::Cell;

const MS_PER_DAY: i64 = 86_400_000;

/// The instants the install code of this run can have read from its clock or stamped rows with, as values of a DateTime, and
/// how far before the run clock they lie. `lead` 0: no install code ran on another clock.
#[derive(Clone, Copy, Default, Debug, PartialEq, Eq)]
pub struct InstallWindow {
    pub from: i64,
    pub to: i64,
    pub lead: i64,
    /// Install code runs now: its own values are not told apart.
    pub running: bool,
}

impl InstallWindow {
    /// Install code begins at `now`: a later scope of the same install widens the window, any other starts a new one.
    fn begun(self, now: i64, lead: i64) -> InstallWindow {
        let day = |v: i64| (v - 1).div_euclid(MS_PER_DAY);
        let same = self.lead == lead && now >= self.to && day(now) == day(self.from);
        InstallWindow {
            from: if same { self.from } else { now },
            to: now,
            lead,
            running: true,
        }
    }
    /// The same instants as values of a Time.
    fn times(self) -> InstallWindow {
        let time = |v: i64| (v - 1).rem_euclid(MS_PER_DAY) + 1;
        InstallWindow {
            from: time(self.from),
            to: time(self.to),
            ..self
        }
    }
    /// What `v` is when install code runs on the run clock.
    fn without_lead(self, v: i64) -> i64 {
        match (self.from..=self.to).contains(&v) {
            true => v + self.lead,
            false => v,
        }
    }
    fn orders_differ(self, a: i64, b: i64) -> bool {
        self.without_lead(a).cmp(&self.without_lead(b)) != a.cmp(&b)
    }
    fn differences_differ(self, a: i64, b: i64) -> bool {
        self.without_lead(a) - self.without_lead(b) != a - b
    }
}

thread_local! {
    static WINDOW: Cell<InstallWindow> = const { Cell::new(InstallWindow { from: 0, to: 0, lead: 0, running: false }) };
}

/// Install code begins to run at `now` (a DateTime value), `lead` milliseconds before the run clock.
pub fn begin(now: i64, lead: i64) {
    set_window(window().begun(now, lead));
}

/// Install code has run up to `now`.
pub fn end(now: i64) {
    let w = window();
    set_window(InstallWindow {
        to: now.max(w.to),
        running: false,
        ..w
    });
}

/// The window of the session that runs on this thread now.
pub fn window() -> InstallWindow {
    WINDOW.with(Cell::get)
}

pub fn set_window(w: InstallWindow) {
    WINDOW.with(|c| c.set(w));
}

/// Whether a value is a DateTime or a Time.
#[derive(Clone, Copy, PartialEq, Eq)]
pub(crate) enum Kind {
    DateTime,
    Time,
}

fn note(kind: Kind, depends: impl FnOnce(InstallWindow) -> bool) {
    let w = window();
    if w.lead == 0 || w.running {
        return;
    }
    let w = if kind == Kind::Time { w.times() } else { w };
    if depends(w) {
        assume(Assumption::InstallRowCreatedAt);
    }
}

/// Two values are ordered (`<`, `=`, a filter, a sort).
#[inline]
pub(crate) fn note_order(kind: Kind, a: i64, b: i64) {
    note(kind, |w| w.orders_differ(a, b));
}

/// One value is subtracted from the other.
#[inline]
pub(crate) fn note_difference(kind: Kind, a: i64, b: i64) {
    note(kind, |w| w.differences_differ(a, b));
}

#[cfg(test)]
mod tests {
    use super::*;

    const LEAD: i64 = 43_200_000;
    /// 00:34:56.789 to 00:35:00.000 of day 10; the run clock is 12 hours later.
    const DAY: i64 = 10 * MS_PER_DAY;
    const FROM: i64 = DAY + 2_096_789 + 1;
    const TO: i64 = DAY + 2_100_000 + 1;
    const W: InstallWindow = InstallWindow {
        from: FROM,
        to: TO,
        lead: LEAD,
        running: false,
    };

    #[test]
    fn an_order_depends_on_the_lead_only_when_it_is_another_one_without_it() {
        let login = FROM + LEAD;
        assert!(W.orders_differ(FROM + 5, login), "install code before the login");
        assert!(!W.orders_differ(FROM + 5, login + 60_000), "older than now either way");
        assert!(!W.orders_differ(FROM, TO), "two instants of install code");
        assert!(!W.orders_differ(FROM, 0), "a blank DateTime");
        assert!(
            !W.orders_differ(DAY + 1, login),
            "midnight is no instant of install code"
        );
        assert!(
            !W.orders_differ(DAY + 8 * 3_600_000, DAY + 17 * 3_600_000),
            "two of the test's own"
        );
    }

    #[test]
    fn a_difference_depends_on_the_lead_when_one_side_is_an_instant_of_install_code() {
        assert!(W.differences_differ(FROM + LEAD + 60_000, FROM));
        assert!(!W.differences_differ(TO, FROM));
        assert!(!W.differences_differ(TO + LEAD, DAY + 1));
    }

    #[test]
    fn the_times_of_the_window_are_told_by_the_time_of_day() {
        let t = |v: i64| v - DAY;
        assert!(W.times().orders_differ(t(FROM), t(FROM + LEAD)));
        assert!(!W.times().orders_differ(t(FROM), t(TO)));
    }

    #[test]
    fn a_later_scope_of_the_same_install_widens_the_window() {
        assert_eq!(W.begun(TO + 10, LEAD).from, FROM);
        assert_eq!(W.begun(FROM, LEAD).from, FROM, "another run on the same day");
        assert_eq!(W.begun(FROM + MS_PER_DAY, LEAD).from, FROM + MS_PER_DAY);
        assert_eq!(InstallWindow::default().begun(FROM, LEAD).from, FROM);
    }
}
