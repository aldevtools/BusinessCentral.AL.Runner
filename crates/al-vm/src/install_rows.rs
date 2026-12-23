//! The read of SystemCreatedAt, SystemModifiedAt and SystemRowVersion of a row install code wrote, in a table of an app with
//! two or more install routines in one part (`InstallFacts::row_order`): refused, or for SystemCreatedAt served through
//! assumption `install-row-created-at` where `InstallFacts::created_at` says so. Entry: `Session::install_row_order`.

use crate::Session;
use crate::hostvalues::SYSTEM_CREATED_AT;
use al_builtins::assumptions::Assumption;
use al_builtins::record_op::RecordOp;
use al_builtins::value::{RecordState, Value};
use al_data::TableDef;
use std::collections::BTreeSet;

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
    /// the marks of a served table (assumption `install-row-created-at`). A query and a FlowField are not covered.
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
        if !reads_view || r.temporary || self.install_scope {
            return;
        }
        let Some(facts) = self.engine.install_facts.get() else {
            return;
        };
        let Some(Ok(assumed)) = facts.created_at.get(&(t.object as usize)) else {
            return;
        };
        let stamp = |p: usize| t.fields.get(p).is_some_and(|f| f.id == SYSTEM_CREATED_AT);
        if r.filters.iter().any(|f| stamp(f.field)) || t.keys.get(r.key).is_some_and(|k| k.iter().any(|&p| stamp(p))) {
            self.carry_created_marks(assumed);
        }
    }

    /// The marks of a read of SystemCreatedAt that `InstallFacts::created_at` serves.
    fn carry_created_marks(&self, assumed: &BTreeSet<Assumption>) {
        self.carry_install_mark(Assumption::InstallRowCreatedAt);
        assumed.iter().for_each(|&a| self.carry_install_mark(a));
    }

    /// The refusal of a read of field `pos` of a row of table `table` (`fields`, the record's values) when that field is
    /// `SystemRowVersion`, `SystemCreatedAt` or `SystemModifiedAt`, the row was written by install code, and the order of
    /// the install rows of the table is not known (ADR-046 amendment 1, A2 item d; the row version orders rows across
    /// tables: the file header of corpus:"LT BF Install Tests", corpus:"LT BF Install Tests"/InstallOrder_AllInstallRows_InSystemRowVersionOrder).
    /// `SystemCreatedAt` is answered where `InstallFacts::created_at` holds the assumptions of the read, which it marks.
    pub(crate) fn install_row_order(
        &self,
        table: u32,
        temporary: bool,
        pos: usize,
        fields: &[Value],
    ) -> Option<String> {
        if temporary || self.install_scope {
            return None;
        }
        let facts = self.engine.install_facts.get()?;
        if facts.row_order.is_empty() {
            return None;
        }
        let why = facts.row_order.get(&(table as usize))?;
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
        let why = match facts.created_at.get(&(table as usize)) {
            Some(Ok(assumed)) if name == "SystemCreatedAt" => {
                self.carry_created_marks(assumed);
                return None;
            }
            Some(Err(created)) if name == "SystemCreatedAt" => created,
            _ => why,
        };
        Some(format!(
            "{name} of a row of {} that install code wrote: {why}",
            def.name
        ))
    }
}
