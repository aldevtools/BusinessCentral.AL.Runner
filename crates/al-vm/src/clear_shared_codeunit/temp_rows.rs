//! The store cell of `ClearAll()` over a codeunit instance that nothing else holds and whose temporary table holds rows
//! ([`super::Holding::Written`] of a [`super::Store::Kinds`] store, assumption clear-all-unshared-temp-store, open corpus
//! PR 1800, tests/al-language/codeunits/clear-instance/ClearAllTempRowsRun.al): the probe's model of Microsoft's "Change
//! Global Dimensions", a TableNo codeunit whose ResetState calls `ClearAll()` over its log manager, a manual subscriber
//! whose state is a temporary buffer then a Text. Microsoft's own log manager holds the buffer alone: no cell measures it,
//! so it is refused. BC resets the instance in place: its temporary rows stay, everything else goes back to its declared
//! value, and a BindSubscription binding stays. Which owners and stores the cell takes is
//! [`super::measured`]'s and [`Session::temp_text_store`]'s; which bound instances [`Session::bound_temp_stores`]'s.
//! The refusal of every other instance with temporary rows names its shape ([`Session::temp_rows_refusal`], al-runner
//! issue 9901), bound or not. Entry points: `Session::bound_temp_stores` and `Session::bound_temp_rows_refusal` (from
//! `interp.rs` `clear_all` and `clear_all_bound_globals`) and `Session::temp_rows_refusal` (from
//! `Session::clear_all_in_place` and `Session::clear_all_store_array`).

use super::*;

impl Session {
    /// Whether store codeunit `object` is the store the owner with a TableNo is measured with, "CTR Log Mgt"
    /// (ClearAllTempRowsRun.al:83-89): `EventSubscriberInstance = Manual`, no interface after `implements`, and its globals
    /// exactly a temporary record then a Text. A store with the Text first, with no Manual or that implements an interface
    /// is not measured (neighbors TableNoOwner_StoreTextFirst, _StoreNotManual, _StoreImplementsInterface), nor is the
    /// temporary record alone (the globals of Microsoft's "Change Global Dim. Log Mgt."): refused, docs/probes-needed.md.
    pub(super) fn temp_text_store(&self, object: usize) -> bool {
        let globals = &self.engine.program.objects[object].globals;
        let temp = |g: &al_ir::Slot| !g.label && matches!(g.ty, RtType::Record(_, true));
        let text = |g: &al_ir::Slot| !g.label && g.ty == RtType::Text(None);
        self.engine.object_facts[object].manual_subscriber
            && self.implements_no_interface(object)
            && matches!(globals.as_slice(), [a, b] if temp(a) && text(b))
    }

    /// The slots of the globals of `owner` (not in `keep`) whose instance BindSubscription binds and that `ClearAll()` resets
    /// in place in the measured cell ([`Session::measured_cell`], [`Holding::Written`] with rows now): the instance stays
    /// bound and its subscriber runs on the reset instance (ClearAllTempRowsRun.al RunBound_ClearAllInOnRun :335 'M:3' and
    /// the second BindSubscription's error; Procedure_ResetState_Bound :416). `clear_all_bound_globals` leaves these to
    /// [`Session::clear_all_in_place`]; every other bound instance keeps its answer there.
    pub(crate) fn bound_temp_stores(&self, owner: usize, site: &ClearAllSite<'_>, keep: &[usize]) -> Vec<usize> {
        (site.globals.iter().enumerate())
            .filter(|(i, v)| {
                // `ClearAll` takes a copy of the globals: an instance nothing else holds has two holders. The probe measures
                // a Codeunit global; an Interface global keeps main's answer (neighbor TableNoOwner_BoundStoreInInterface).
                !keep.contains(i)
                    && self.codeunit_global(owner, *i)
                    && matches!(v, Value::Codeunit(rc) if self.plain_codeunit(rc.borrow().object as usize))
                    && self.holds_bound_codeunit(v)
                    && self.temp_hold(v) == TempHold::Rows
                    && match v {
                        Value::Codeunit(rc) if Rc::strong_count(rc) == 2 => {
                            self.measured_cell(owner, v, Holding::Written, TempHold::Rows, site)
                                || self.tableno_in_store(site, owner)
                        }
                        Value::Codeunit(rc) => self.tableno_owner_alias(site, owner, *i, rc),
                        _ => false,
                    }
            })
            .map(|(i, _)| i)
            .collect()
    }

    /// The refusal of `ClearAll()` in `owner` of global `slot` whose instance BindSubscription binds and holds temporary
    /// rows, one [`Session::bound_temp_stores`] does not take: [`Session::temp_rows_refusal`], so the bound and the unbound
    /// store refuse with one text (al-runner issue 9901). `None` for every other bound instance, which keeps its answer in
    /// `clear_all_bound_globals`.
    pub(crate) fn bound_temp_rows_refusal(&self, owner: usize, slot: usize, v: &Value) -> Option<Signal> {
        let Value::Codeunit(rc) = v else { return None };
        if self.temp_hold(v) != TempHold::Rows {
            return None;
        }
        let why = if !self.codeunit_global(owner, slot) {
            "an Interface global holds the bound store".to_string()
        } else if Rc::strong_count(rc) != 2 {
            "another variable shares the bound store".to_string()
        } else {
            self.unmeasured_why(owner, v, Holding::Written, TempHold::Rows)
        };
        Some(self.temp_rows_refusal(owner, slot, v, &why))
    }

    /// Whether global `slot` of `owner` is declared as a codeunit (not an interface): the only global the probe measures.
    fn codeunit_global(&self, owner: usize, slot: usize) -> bool {
        matches!(
            self.engine.program.objects[owner].globals.get(slot).map(|g| &g.ty),
            Some(RtType::Codeunit(_))
        )
    }

    /// The refusal of `ClearAll()` in `owner` of global `slot`, whose value `v` (a codeunit or an array of codeunits)
    /// reaches a temporary table that holds rows, in a shape the probes do not measure: the common text, then the owner and
    /// its kind, the global, the store it holds (of an array, each element with rows), each temporary table with rows by
    /// name and its row count, and `why` (a diagnostic only, ADR-009; which shapes refuse is the caller's).
    pub(super) fn temp_rows_refusal(&self, owner: usize, slot: usize, v: &Value, why: &str) -> Signal {
        let objects = &self.engine.program.objects;
        let kind = self
            .owner_kind(owner)
            .map_or("an object whose ClearAll the corpus does not measure", Owner::describe);
        let store = |rc: &Rc<RefCell<Instance>>| format!("\"{}\"", objects[rc.borrow().object as usize].name);
        let held = match v {
            Value::Codeunit(rc) => format!("{}, {}", store(rc), self.rows_text(v)),
            Value::Array(items) => (items.borrow().iter().enumerate())
                .filter_map(|(n, e)| match (e, self.rows_text(e)) {
                    (Value::Codeunit(rc), rows) if !rows.is_empty() => {
                        Some(format!("{} in element {}, {rows}", store(rc), n + 1))
                    }
                    _ => None,
                })
                .collect::<Vec<_>>()
                .join(", "),
            _ => self.rows_text(v),
        };
        Signal::unsupported(format!(
            "ClearAll of a global codeunit variable whose instance holds temporary rows, in a shape the corpus does not \
             pin: owner \"{}\" ({kind}), global \"{}\" holds {held}; {why}",
            objects[owner].name, objects[owner].globals[slot].name,
        ))
    }

    /// Each temporary table `v` reaches that holds rows, in the order of the table names, with its row count.
    fn rows_text(&self, v: &Value) -> String {
        let objects = &self.engine.program.objects;
        let mut tables: Vec<(&str, usize)> = (self.temp_walk(v).tables.values())
            .filter(|t| t.rows > 0)
            .map(|t| (objects[t.table as usize].name.as_str(), t.rows))
            .collect();
        tables.sort();
        (tables.iter())
            .map(|(name, rows)| {
                format!(
                    "temporary table \"{name}\" holds {rows} {}",
                    if *rows == 1 { "row" } else { "rows" }
                )
            })
            .collect::<Vec<_>>()
            .join(", ")
    }
}
