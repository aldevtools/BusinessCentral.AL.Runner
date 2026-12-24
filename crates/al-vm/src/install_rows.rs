//! `SystemCreatedAt` of a row install code added, read in a test session (ADR-045 amendment 2026-12-24, assumption
//! `install-row-created-at`). On BC install code ran before the test session logged in; here both start on the run clock.
//! So the one reader changes, a record's own field read: it answers the stored stamp minus one constant of the session.
//! Nothing is moved at the write: install code, its clock, the stored rows and every other reader see the run clock.
//! Entry points: `Session::record_install_span` (the writer of `EventStats::install_span`) and
//! `Session::install_created_at` (the read).

use crate::Session;
use crate::hostvalues::unix_millis_of_datetime;
use al_builtins::assumptions::Assumption;
use al_builtins::value::Value;
use std::collections::BTreeSet;

/// What is known of the order of the install rows of one table (`InstallFacts::row_order`).
#[derive(Debug, Clone)]
pub struct InstallRowOrder {
    /// Why the system fields are refused.
    pub why: String,
    /// The assumptions the order of the SystemCreatedAt values rests on besides `install-row-created-at`; `None` where the
    /// order is not known: SystemCreatedAt then stays refused.
    pub created_at: Option<BTreeSet<Assumption>>,
}

const SYSTEM_CREATED_AT: u32 = 2_000_000_001;
const SYSTEM_ROW_VERSION: u32 = 2_000_000_005;

/// The least time between the last install stamp and the Login Datetime a shifted read answers: 5 minutes. On BC it is the
/// time from publish to login.
const INSTALL_LEAD_MS: i64 = 300_000;

/// What a shifted read takes off a stamp: 5 minutes past the end `to` of the install code, seen from the login. A multiple
/// of 10 ms, which keeps the 1/300 s digits of the SQL datetime (sqltime.rs).
fn lead(to: i64, login: i64) -> i64 {
    let lead = (to + INSTALL_LEAD_MS - login).max(0);
    (lead + 9) / 10 * 10
}

impl Session {
    /// Marks assumption `a` of an install row that is read. In the code the test session runs when it opens the company the
    /// marks are kept apart (`company_open_assumed`).
    pub(crate) fn carry_install_mark(&self, a: Assumption) {
        match self.opening_company {
            true => self.company_open_assumed.set(self.company_open_assumed.get().with(a)),
            false => al_builtins::assumptions::assume(a),
        }
    }

    /// Install code begins (`on`) or ends (`Session::set_install_scope`, its one caller): records the span of the clock
    /// its rows are stamped in, over every install code of the session's data.
    pub(crate) fn record_install_span(&mut self, on: bool) {
        if on == self.install_scope {
            return;
        }
        let span = &self.events.event_stats.install_span;
        match on {
            // The end is not known yet.
            true if span.get().is_none() => span.set(Some((self.now_millis(), i64::MIN))),
            true => {}
            false => span.set(span.get().map(|(from, _)| (from, self.last_stamp))),
        }
    }

    /// The one mark of a shifted read of table `table`.
    fn carry_created(&self, order: Option<&BTreeSet<Assumption>>) {
        self.carry_install_mark(Assumption::InstallRowCreatedAt);
        order.into_iter().flatten().for_each(|&a| self.carry_install_mark(a));
    }

    /// The answer of a record's own read of field `pos` of a row of table `table` (`fields`, the record's values) where it
    /// is not the stored value: `SystemCreatedAt` of a stored row install code added, in a test session, in a table no
    /// `NavApp.LoadPackageData` of install code added rows to, and whose order of install rows is known
    /// ([`InstallRowOrder::created_at`]). `None`: the caller answers as for any other field.
    pub(crate) fn install_created_at(
        &self,
        table: u32,
        temporary: bool,
        pos: usize,
        fields: &[Value],
    ) -> Option<Value> {
        let stats = &self.events.event_stats;
        let (from, to) = stats.install_span.get()?;
        if self.install_scope || temporary || stats.install_loaded.borrow().contains(&table) {
            return None;
        }
        let def = self.engine.tables.get(table as usize)?.as_ref()?;
        if def.fields.get(pos)?.id != SYSTEM_CREATED_AT {
            return None;
        }
        let version = def.fields.iter().position(|f| f.id == SYSTEM_ROW_VERSION)?;
        let added = matches!(fields.get(version), Some(Value::BigInteger(v))
            if *v > self.restored_row_version && *v <= self.install_row_version);
        let stamp = match fields.get(pos)? {
            Value::DateTime(at) if added && (from..=to).contains(&unix_millis_of_datetime(*at)) => *at,
            _ => return None,
        };
        let facts = self.engine.install_facts.get();
        let order = match facts.and_then(|f| f.row_order.get(&(table as usize))) {
            Some(known) => Some(known.created_at.as_ref()?),
            None => None,
        };
        self.carry_created(order);
        Some(Value::DateTime(stamp - lead(to, self.login_millis)))
    }
}
