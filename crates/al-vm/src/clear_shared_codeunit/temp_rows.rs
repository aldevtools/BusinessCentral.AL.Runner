//! The store cell of `ClearAll()` over a codeunit instance that nothing else holds and whose temporary table holds rows
//! ([`super::Holding::Written`] of a [`super::Store::Kinds`] store). One rule, pinned by ClearAllTempStoreOwnerTests.al
//! (codeunit 88037, TableNo and plain owner) and ClearAllTempStoreInTest.al (88038, the test codeunit): BC resets the
//! instance in place, its temporary rows stay, everything else goes back to its declared value, and a BindSubscription
//! binding stays. The owners are [`super::measured`]'s. The conditions no cell measures keep the refusal: the kinds of the
//! globals, a nested SingleInstance or TableNo codeunit and the depth are [`Session::kinds_unpinned`]'s, what another
//! variable shares and a nested binding [`Session::rows_store_excluded`]'s. Which passes carry an assumption id says
//! [`Session::rows_store_assumption`]; which bound instances the cell takes [`Session::bound_temp_stores`].
//! The refusal of every other instance with temporary rows names its shape ([`Session::temp_rows_refusal`], al-runner
//! issue 9901), bound or not. Entry points: `Session::bound_temp_stores` and `Session::bound_temp_rows_refusal` (from
//! `interp.rs` `clear_all` and `clear_all_bound_globals`) and `Session::temp_rows_refusal` (from
//! `Session::clear_all_in_place` and `Session::clear_all_store_array`).

use super::*;

impl Session {
    /// The first condition of store instance `rc` that no cell measures and that only the instance shows (its declared
    /// globals are [`Session::kinds_unpinned`]'s): `None` when `ClearAll()` resets it in place. The stores of
    /// ClearAllTempStoreObjects.al (:244-403) share nothing they hold. A condition a probe measures leaves this list.
    pub(super) fn rows_store_excluded(&self, rc: &Rc<RefCell<Instance>>) -> Option<&'static str> {
        if !self.held_alone(rc) {
            return Some(
                "another variable shares a codeunit, List, Dictionary or object the store holds, or a RecordRef of the \
                 store read or wrote a row",
            );
        }
        (rc.borrow().globals.iter())
            .any(|g| self.nested_bound(g))
            .then_some("the store holds a codeunit bound by BindSubscription")
    }

    /// Whether only instance `rc` holds each codeunit instance, List, Dictionary and object its globals reach. An instance
    /// two globals of the store hold counts as shared, so a cycle ends.
    fn held_alone(&self, rc: &Rc<RefCell<Instance>>) -> bool {
        let nested = |n: &Rc<RefCell<Instance>>| Rc::strong_count(n) == 1 && self.held_alone(n);
        rc.borrow().globals.iter().all(|g| match g {
            Value::Codeunit(n) => nested(n),
            Value::Array(items) => (items.borrow().iter()).all(|e| !matches!(e, Value::Codeunit(n) if !nested(n))),
            _ => self.reference_alone(rc, g),
        })
    }

    /// Whether `v` is or holds a codeunit instance BindSubscription binds, at any depth ([`Session::held_alone`] holds).
    fn nested_bound(&self, v: &Value) -> bool {
        self.holds_bound_codeunit(v)
            || match v {
                Value::Codeunit(n) => n.borrow().globals.iter().any(|g| self.nested_bound(g)),
                Value::Array(items) => items.borrow().iter().any(|e| self.nested_bound(e)),
                _ => false,
            }
    }

    /// The assumption id a reset of store `object` in `owner` carries. None for the globals the pinned stores hold: a
    /// temporary record, Integer, Code and List of [Text] (ClearAllTempStoreObjects.al :244-403). Any other kind is the
    /// reset of that kind, measured on a store another variable shares.
    pub(super) fn rows_store_assumption(&self, owner: usize, object: usize) -> Option<Assumption> {
        if self.owner_kind(owner) == Some(Owner::TableNo) && self.temp_text_store(object) {
            return Some(Assumption::ClearAllUnsharedTempStore);
        }
        let pinned = |g: &al_ir::Slot| {
            !g.label
                && match &g.ty {
                    RtType::Record(_, true) | RtType::Integer | RtType::Code(_) => true,
                    RtType::List(e) => **e == RtType::Text(None),
                    _ => false,
                }
        };
        (!self.engine.program.objects[object].globals.iter().all(pinned))
            .then_some(Assumption::ClearAllStoreGlobalKinds)
    }

    /// Whether store codeunit `object` is "CTR Log Mgt" (ClearAllTempRowsRun.al:67-89), whose reset under an owner with a
    /// TableNo is assumption clear-all-unshared-temp-store: `EventSubscriberInstance = Manual`, no interface after
    /// `implements`, and its globals exactly a temporary record then a Text.
    fn temp_text_store(&self, object: usize) -> bool {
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
