//! When the first `ModifyAll` or `DeleteAll` on a table asks for its database trigger setup (assumption
//! `group-one-filter-forms-other-variable`, rule 11; standalone run standalone-lg4-round-3-cells-3aca46f5acd6.json, cells B4
//! and B5, and standalone-lg6-round-5-cells-e6f6acbc480b.json, cells 51000 to 51012, on a table an app declares).
//!
//! BC asks before any code of the table, also over no row. Only a statement with RunTrigger true on a table with a trigger for
//! it, the table's own OnModify (`ModifyAll`) or OnDelete (`DeleteAll`) or a table extension's OnBefore, On or OnAfter one,
//! asks later: right before the database event of the first row, and over no row never. An extension's OnAfter trigger alone
//! moves the ask too. The runner follows this but for the `DeleteAll` with such a trigger ([`SetupAsk::FirstBcLater`]).
//! Entry point: `Session::bulk_setup_asked`.

use crate::Session;
use crate::globaltriggers::GlobalOp;
use crate::records::Rec;
use al_builtins::assumptions::{Assumption, assume};
use al_builtins::native::{Signal, unsupported};
use al_data::TableDef;

/// Where a bulk write asks for the setup.
#[derive(Clone, Copy, PartialEq, Eq)]
enum SetupAsk {
    /// Before the rows, as BC does.
    First,
    /// The write of the first row asks itself. BC does so where a modify trigger runs; a platform table and a table whose
    /// Read the license limits are not measured ([`Session::setup_ask_unmeasured`]).
    InRow,
    /// Before the rows, where BC asks after the delete triggers of the first row: the runner picks the way it deletes the rows
    /// before the first one is gone.
    FirstBcLater,
}

impl Session {
    /// Where the bulk write of `op`, `Modify` or `Delete`, on a stored record of `t` asks.
    fn bulk_setup_ask(&self, t: &TableDef, op: GlobalOp, run: bool) -> SetupAsk {
        let (own, of_extension) = match op {
            GlobalOp::Delete => ("OnDelete", ["OnBeforeDelete", "OnDelete", "OnAfterDelete"]),
            _ => ("OnModify", ["OnBeforeModify", "OnModify", "OnAfterModify"]),
        };
        let trigger = run
            && (self.table_trigger(t, own).is_some()
                || of_extension.iter().any(|n| !self.ext_triggers(t, n).is_empty()));
        match op {
            GlobalOp::Delete if trigger => SetupAsk::FirstBcLater,
            GlobalOp::Delete => SetupAsk::First,
            _ if trigger || !self.setup_ask_table_measured(t) => SetupAsk::InRow,
            _ => SetupAsk::First,
        }
    }

    /// `t` is a table as the cells have it: an app declares it, and the license leaves its Read in full (issue 11762).
    fn setup_ask_table_measured(&self, t: &TableDef) -> bool {
        let id = self.engine.program.objects.heads()[t.object as usize].id;
        self.normal_table_of_an_app(t) && id.is_none_or(|id| self.engine.license_leaves_read(id))
    }

    /// The bulk write of `op` on `rec` asked for the setup itself, its database event is on, and no cell has the place of the
    /// ask on its table.
    pub(crate) fn setup_ask_unmeasured(&self, rec: &Rec, op: GlobalOp) -> bool {
        matches!(op, GlobalOp::Modify | GlobalOp::Delete)
            && (self.table(rec)).is_ok_and(|t| self.global_asked_on(&t, op) && !self.setup_ask_table_measured(&t))
    }

    /// Asks the setup of `t` for the bulk write of `op` on `rec`, where it is asked before the rows. `assumed`: only the cells
    /// of this module give the ask this place.
    pub(crate) fn bulk_setup_asked(
        &mut self,
        t: &TableDef,
        rec: &Rec,
        op: GlobalOp,
        run: bool,
        assumed: bool,
    ) -> Result<(), Signal> {
        let ask = self.bulk_setup_ask(t, op, run);
        if rec.borrow().temporary || ask == SetupAsk::InRow {
            return Ok(());
        }
        let known = self.global_setup_noted(t);
        if known || !assumed {
            self.global_setup_asked(t)?;
        } else {
            self.assumed_setup_ask(t)?;
        }
        if ask == SetupAsk::FirstBcLater && !known && self.reads_other_set(rec) && self.global_asked_on(t, op) {
            return unsupported(format!(
                "the first DeleteAll(true) on {}, whose filter group 1 (the global group) another record filters, with an \
                 OnDelete trigger and its global database trigger on (BC asks for the database trigger setup after OnDelete)",
                t.name
            ));
        }
        Ok(())
    }

    /// An ask whose place the pinned corpus does not have. AL sees the place where the ask raises an error, writes a row or a
    /// global, or runs a manual subscriber.
    fn assumed_setup_ask(&mut self, t: &TableDef) -> Result<(), Signal> {
        let writes = self.tx.write_counts.all;
        let (asked, uses) = self.marked_uses_in(|s| s.global_setup_asked(t));
        if asked.is_err() || self.tx.write_counts.all != writes || uses.wrote_global || uses.ran_manual {
            assume(Assumption::GroupOneFilterFormsOtherVariable);
        }
        asked
    }
}
