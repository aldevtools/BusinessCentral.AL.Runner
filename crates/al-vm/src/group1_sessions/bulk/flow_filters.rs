//! `FieldRef.CalcField` while a row of a `DeleteAll` or `ModifyAll` is written and filter group 1 of the table holds other
//! FlowFilters than the record of the FieldRef: code inside the statement gave or took them (assumption
//! `group-one-filter-forms-other-variable`, rule 1).
//!
//! BC calculates the FlowField of the event's RecordRef with the FlowFilters the set has at that moment (cells `B3_FlowFlt_*`
//! of standalone-lg4-round-3-cells-3aca46f5acd6.json and `FT_*_EV_*` of standalone-lg6-round-5-cells-e6f6acbc480b.json).
//! Another RecordRef has no cell: over the set of another variable with the event on the read is refused, where the new
//! FlowFilters change the value; in any other statement it calculates with the filters the record has.
//! `Record.CalcFields` of such a record never comes here: `Session::group1_use` refuses it.
//! Entry points: `Session::calc_field_ref_in_set_of_now`, `stale_flow_read`.

use super::*;

/// What a `CalcField` does with the FlowFilters of the set where the record has others.
#[derive(Clone, Copy, PartialEq, Eq)]
enum SetOfNow {
    /// The RecordRef of the statement's event: the value is calculated with them.
    Serve,
    /// A statement over the set of another variable, its event on.
    Refuse,
    /// The same before the statement asked whether its event is on.
    Undecided,
}

impl Session {
    /// Runs `calc`, `FieldRef.CalcField` of the field at `pos` of `rec`, with the FlowFilters `t` has in filter group 1 now.
    pub(crate) fn calc_field_ref_in_set_of_now(
        &mut self,
        t: &TableDef,
        rec: &Rec,
        pos: usize,
        calc: impl Fn(&mut Self) -> Result<Value, Signal>,
    ) -> Result<Value, Signal> {
        let Some((use_, now)) = self.flow_filters_of_now(t, rec) else {
            return calc(self);
        };
        calc(self)?;
        let (held, old) = {
            let mut r = rec.borrow_mut();
            let held = r.filters.clone();
            put_group1(&mut r, now);
            (held, r.fields[pos].clone())
        };
        let result = calc(self);
        let mut r = rec.borrow_mut();
        r.filters = held;
        if result.is_ok() && crate::hostvalues::same_value(&old, &r.fields[pos]) {
            return result;
        }
        match use_ {
            SetOfNow::Serve => {
                assume(Assumption::GroupOneFilterFormsOtherVariable);
                result
            }
            SetOfNow::Refuse => unsupported(
                "FieldRef.CalcField of a FlowField in a DeleteAll or ModifyAll over the set of another record, whose filter \
                 group 1 (the global group) got another FlowFilter in the statement",
            ),
            SetOfNow::Undecided => {
                r.fields[pos] = old;
                self.event_writes.stale_flow_reads.borrow_mut().push(t.object);
                Ok(Value::Boolean(true))
            }
        }
    }

    /// The set of `t`, where a row of a statement is written and the set has other FlowFilters than `rec`.
    fn flow_filters_of_now(&self, t: &TableDef, rec: &Rec) -> Option<(SetOfNow, Vec<FieldFilter>)> {
        self.event_writes.row.as_ref()?;
        let now = &self.global_group1.filters.by_table.get(&t.object)?.filters;
        let flow_filters = |filters: &mut dyn Iterator<Item = &FieldFilter>| {
            let held: Vec<FieldFilter> = (filters.filter(|f| f.group == 1 && self.is_flow_filter(t.object, f.field)))
                .cloned()
                .collect();
            signature_of(&held, 1)
        };
        if flow_filters(&mut now.iter()) == flow_filters(&mut rec.borrow().filters.iter()) {
            return None;
        }
        let measured = || {
            let mut given = now.iter().filter(|f| self.is_flow_filter(t.object, f.field));
            given.all(|f| self.event_form_measured(t, f))
        };
        let over_other_set = self.event_writes.other_set_tables.contains(&t.object);
        let use_ = if self.is_bulk_event_ref(rec) && measured() {
            SetOfNow::Serve
        } else if !over_other_set {
            return None;
        } else if [GlobalOp::Modify, GlobalOp::Delete]
            .iter()
            .any(|&op| self.global_asked_on(t, op))
        {
            SetOfNow::Refuse
        } else if !self.global_setup_noted(t) {
            SetOfNow::Undecided
        } else {
            return None;
        };
        Some((use_, now.to_vec()))
    }

    /// `rec` is the record of the RecordRef that the running event of a statement's row holds.
    fn is_bulk_event_ref(&self, rec: &Rec) -> bool {
        let Some(row) = &self.event_writes.row else {
            return false;
        };
        row.in_event && Rc::ptr_eq(&row.row, rec)
            || (self.event_writes.handed_ref.as_ref())
                .is_some_and(|h| h.copy.as_ptr() == Rc::as_ptr(rec) && h.writer.as_ptr() == Rc::as_ptr(&row.row))
    }

    /// Code of a write of `op` on `rec` read a FlowField without the FlowFilters of the set before the write asked for the setup
    /// ([`SetOfNow::Undecided`]), and the database event is on. Forgets that read.
    pub(crate) fn stale_flow_read(&self, rec: &Rec, table: u32, op: GlobalOp) -> bool {
        let mut reads = self.event_writes.stale_flow_reads.borrow_mut();
        let before = reads.len();
        reads.retain(|t| *t != table);
        before != reads.len() && self.table(rec).is_ok_and(|t| self.global_asked_on(&t, op))
    }
}
