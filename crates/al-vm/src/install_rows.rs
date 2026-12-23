//! Reads of a row that show the clock of install code. The mark follows the value: every DateTime of a field that lies in
//! the time install code ran (`EventStats::install_span`) passes assumption `install-row-created-at`, whatever the field,
//! so a temporary copy and a row the test changed count too (a row `NavApp.LoadPackageData` added has a stamp outside it).
//! SystemModifiedAt and SystemRowVersion are refused in a table of an app with two or more install routines in one part
//! (`InstallFacts::row_order`). Entry points: `Session::install_row_order` (a row's field), `mark_install_view` (a find
//! or count over records), `mark_created_read` (a query, a FlowField).

use crate::Session;
use crate::hostvalues::{SYSTEM_CREATED_AT, unix_millis_of_datetime};
use al_builtins::assumptions::Assumption;
use al_builtins::record_op::RecordOp;
use al_builtins::value::{RtType, Value};
use al_data::{AccessContext, TableDef};
use std::collections::BTreeSet;

/// What is known of the order of the install rows of one table (`InstallFacts::row_order`).
#[derive(Debug, Clone)]
pub struct InstallRowOrder {
    /// Why SystemRowVersion and SystemModifiedAt are refused.
    pub why: String,
    /// The assumptions the order of the SystemCreatedAt values rests on besides `install-row-created-at`; `None` where the
    /// order is not known: SystemCreatedAt is then refused too (`Session::install_row_order`).
    pub created_at: Option<BTreeSet<Assumption>>,
}

fn is_datetime(t: &TableDef, pos: usize) -> bool {
    t.fields.get(pos).is_some_and(|f| f.ty == RtType::DateTime)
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

    /// The first and the last DateTime a value of the install clock can be in the session's data, with 2 ms on each side for
    /// the rounding of the SQL datetime column (sqltime.rs); `None` in install code itself, and when none ran.
    fn install_stamps(&self) -> Option<(i64, i64)> {
        if self.install_scope {
            return None;
        }
        let (from, to) = self.events.event_stats.install_span.get()?;
        let zero = unix_millis_of_datetime(0);
        Some((from - zero - 2, to - zero + 2))
    }

    /// The one mark of a read of a DateTime of the install clock in table `table`.
    fn carry_created(&self, table: u32) {
        self.carry_install_mark(Assumption::InstallRowCreatedAt);
        let facts = self.engine.install_facts.get();
        if let Some(order) = facts.and_then(|f| f.row_order.get(&(table as usize))) {
            order
                .created_at
                .iter()
                .flatten()
                .for_each(|&a| self.carry_install_mark(a));
        }
    }

    /// A find, count, sum or bulk write of records filtered or sorted on a DateTime field reads that field of every row of
    /// the table, temporary or not.
    pub(crate) fn mark_install_view(&mut self, t: &TableDef, method: RecordOp, rec: &crate::records::Rec) {
        use RecordOp::*;
        let reads_view = matches!(
            method,
            Find | FindFirst
                | FindLast
                | FindSet
                | Next
                | Count
                | CountApprox
                | IsEmpty
                | CalcSums
                | DeleteAll
                | ModifyAll
        );
        if !reads_view {
            return;
        }
        let read: Vec<usize> = {
            let r = rec.borrow();
            let sorted = t.keys.get(r.key).into_iter().flatten().copied();
            let read = r.filters.iter().map(|f| f.field).chain(sorted);
            read.filter(|&p| is_datetime(t, p)).collect()
        };
        let Some(stamps) = self.install_stamps().filter(|_| !read.is_empty()) else {
            return;
        };
        // Where one of the two refuses, the operation itself does.
        let Ok(cx) = self.cx_for(rec, t) else { return };
        let Ok(store) = self.store_for(rec) else { return };
        if read.iter().any(|&at| store.holds_datetime_in(&cx, t, at, &[stamps])) {
            self.carry_created(t.object);
        }
    }

    /// A query or a FlowField reads the fields at `read` of the rows of table `t` in the company of `cx`.
    pub(crate) fn mark_created_read(&self, cx: &AccessContext, t: &TableDef, mut read: impl Iterator<Item = usize>) {
        let Some(stamps) = self.install_stamps() else {
            return;
        };
        if read.any(|at| is_datetime(t, at) && self.store.holds_datetime_in(cx, t, at, &[stamps])) {
            self.carry_created(t.object);
        }
    }

    /// A read of field `pos` of a row of table `table` (`fields`, the record's values): marks a DateTime of the install
    /// clock, and gives the refusal of a system field of a row install code wrote where the order of the install rows of the
    /// table is not known. Refused: `SystemRowVersion` and `SystemModifiedAt` (ADR-046 amendment 1, A2 item d; the row
    /// version orders rows across tables: the file header of corpus:"LT BF Install Tests",
    /// corpus:"LT BF Install Tests"/InstallOrder_AllInstallRows_InSystemRowVersionOrder), and `SystemCreatedAt` of a row
    /// `NavApp.LoadPackageData` added (its stamp is not one of install code) or of a table whose order is not known
    /// ([`InstallRowOrder::created_at`]).
    pub(crate) fn install_row_order(
        &self,
        table: u32,
        temporary: bool,
        pos: usize,
        fields: &[Value],
    ) -> Option<String> {
        let marked = matches!(fields.get(pos), Some(Value::DateTime(at))
            if self.install_stamps().is_some_and(|(from, to)| (from..=to).contains(at)));
        let facts = self
            .engine
            .install_facts
            .get()
            .filter(|_| !temporary && !self.install_scope);
        if let Some(order) = facts.and_then(|f| f.row_order.get(&(table as usize))) {
            let def = self.engine.tables.get(table as usize)?.as_ref()?;
            let name = match def.fields.get(pos)?.id {
                SYSTEM_CREATED_AT if !(marked && order.created_at.is_some()) => Some("SystemCreatedAt"),
                2_000_000_003 => Some("SystemModifiedAt"),
                2_000_000_005 => Some("SystemRowVersion"),
                _ => None,
            };
            let version = def.fields.iter().position(|f| f.id == 2_000_000_005)?;
            if let Some(name) = name
                && let Some(Value::BigInteger(v)) = fields.get(version)
                && *v > self.restored_row_version
                && *v <= self.install_row_version
            {
                let why = &order.why;
                return Some(format!(
                    "{name} of a row of {} that install code wrote: {why}",
                    def.name
                ));
            }
        }
        if marked {
            self.carry_created(table);
        }
        None
    }
}
