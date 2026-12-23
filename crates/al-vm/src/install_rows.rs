//! The read of SystemCreatedAt, SystemModifiedAt and SystemRowVersion of a row install code wrote, in a table of an app with
//! two or more install routines in one part (`InstallFacts::row_order`): refused, or for SystemCreatedAt served through
//! assumption `install-row-created-at` where `InstallRowOrder::created_at` says so. Entry: `Session::install_row_order`.

use crate::Session;
use crate::hostvalues::SYSTEM_CREATED_AT;
use crate::package_data::SYSTEM_ID;
use al_builtins::assumptions::Assumption;
use al_builtins::record_op::RecordOp;
use al_builtins::value::{RecordState, Value};
use al_data::TableDef;
use std::collections::BTreeSet;

/// What is known of the order of the install rows of one table (`InstallFacts::row_order`).
#[derive(Debug, Clone)]
pub struct InstallRowOrder {
    /// Why SystemRowVersion and SystemModifiedAt are refused.
    pub why: String,
    /// The assumptions the order of the SystemCreatedAt values rests on besides `install-row-created-at`, or why the run
    /// order of the routines that write the table is not known.
    pub created_at: Result<std::collections::BTreeSet<al_builtins::assumptions::Assumption>, String>,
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

    /// A find, count, sum or bulk write of records filtered or sorted on SystemCreatedAt reads the stamp too: it carries
    /// the marks of a served table (assumption `install-row-created-at`).
    pub(crate) fn mark_install_view(&self, t: &TableDef, method: RecordOp, r: &RecordState) {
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
        if !reads_view || r.temporary {
            return;
        }
        let stamp = |p: usize| t.fields.get(p).is_some_and(|f| f.id == SYSTEM_CREATED_AT);
        if r.filters.iter().any(|f| stamp(f.field)) || t.keys.get(r.key).is_some_and(|k| k.iter().any(|&p| stamp(p))) {
            self.carry_created_marks(t.object as usize);
        }
    }

    /// A query or a FlowField reads the fields at `read` of table `t`: it carries the marks when SystemCreatedAt is one.
    pub(crate) fn mark_created_read(&self, t: &TableDef, mut read: impl Iterator<Item = usize>) {
        if read.any(|p| t.fields.get(p).is_some_and(|f| f.id == SYSTEM_CREATED_AT)) {
            self.carry_created_marks(t.object as usize);
        }
    }

    /// The marks of a read of SystemCreatedAt of the rows of `table` in another way than from a row (a filter, a sort, a
    /// query, a FlowField): those of [`Self::install_row_order`].
    pub(crate) fn carry_created_marks(&self, table: usize) {
        if let Some(Ok(assumed)) = self.row_order_of(table).map(|o| &o.created_at) {
            self.carry_created(assumed);
        }
    }

    /// What is known of the order of the install rows of `table`: the one entry condition of every read here.
    fn row_order_of(&self, table: usize) -> Option<&crate::InstallRowOrder> {
        match self.install_scope {
            true => None,
            false => self.engine.install_facts.get()?.row_order.get(&table),
        }
    }

    fn carry_created(&self, assumed: &BTreeSet<Assumption>) {
        self.carry_install_mark(Assumption::InstallRowCreatedAt);
        assumed.iter().for_each(|&a| self.carry_install_mark(a));
    }

    /// The refusal of a read of field `pos` of a row of table `table` (`fields`, the record's values) when that field is
    /// `SystemRowVersion`, `SystemCreatedAt` or `SystemModifiedAt`, the row was written by install code, and the order of
    /// the install rows of the table is not known (ADR-046 amendment 1, A2 item d; the row version orders rows across
    /// tables: the file header of corpus:"LT BF Install Tests", corpus:"LT BF Install Tests"/InstallOrder_AllInstallRows_InSystemRowVersionOrder).
    /// `SystemCreatedAt` is answered where `InstallRowOrder::created_at` holds the assumptions of the read, which it marks.
    pub(crate) fn install_row_order(
        &self,
        table: u32,
        temporary: bool,
        pos: usize,
        fields: &[Value],
    ) -> Option<String> {
        if temporary {
            return None;
        }
        let order = self.row_order_of(table as usize)?;
        let def = self.engine.tables.get(table as usize)?.as_ref()?;
        let name = match def.fields.get(pos)?.id {
            SYSTEM_CREATED_AT => "SystemCreatedAt",
            2_000_000_003 => "SystemModifiedAt",
            2_000_000_005 => "SystemRowVersion",
            _ => return None,
        };
        let version = def.fields.iter().position(|f| f.id == 2_000_000_005)?;
        match fields.get(version) {
            Some(Value::BigInteger(v)) if *v > self.restored_row_version && *v <= self.install_row_version => {}
            _ => return None,
        }
        let id = def
            .fields
            .iter()
            .position(|f| f.id == SYSTEM_ID)
            .and_then(|p| fields.get(p));
        let why = match &order.created_at {
            _ if name != "SystemCreatedAt" => &order.why,
            // When BC stamps the rows of a data file is not measured (corpus PR 2614 measures every other form).
            Ok(_) if matches!(id, Some(Value::Guid(id)) if self.is_package_row(table as usize, id)) => {
                "NavApp.LoadPackageData added it, and when BC stamps such a row is not pinned (issue 11009)"
            }
            Ok(assumed) => {
                self.carry_created(assumed);
                return None;
            }
            Err(why) => why,
        };
        Some(format!(
            "{name} of a row of {} that install code wrote: {why}",
            def.name
        ))
    }
}
