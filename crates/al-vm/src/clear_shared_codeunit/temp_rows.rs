//! `ClearAll()` over a codeunit instance that nothing else holds and whose temporary table holds rows
//! ([`super::Holding::Written`]). One rule for every owner: BC resets the instance in place, at any depth. The rows of its
//! temporary records stay; a Label keeps its text; a nested SingleInstance codeunit is not touched; every other global goes
//! back to its declared value, a RecordRef is closed; a BindSubscription binding stays. Pinned by ClearAllTempStoreOwnerTests.al
//! (codeunit 88037, TableNo and plain owner) and ClearAllTempStoreInTest.al (88038, the test codeunit); the other kinds of
//! globals and owners, and a handler function, are assumption clear-all-keeps-temp-rows ([`Session::assume_rows_store`]).
//! [`Session::rows_store_unmeasured`] is the gate: what no cell measures keeps the refusal. The stores with a TableNo that
//! `tableno_temp_store.rs` measures run there first. Which bound instances: [`Session::bound_temp_stores`].
//! The refusal of every other instance with temporary rows names its shape ([`Session::temp_rows_refusal`], al-runner
//! issue 9901), bound or not. Entry points: `Session::bound_temp_stores` and `Session::bound_temp_rows_refusal` (from
//! `interp.rs` `clear_all` and `clear_all_bound_globals`) and `Session::temp_rows_refusal` (from
//! `Session::clear_all_in_place` and `Session::clear_all_store_array`).

use super::*;

impl Session {
    /// Why `ClearAll()` in `owner` does not reset the store `v` in place with its rows kept: `None` when it does. The one
    /// gate of the rule, for a store nothing else holds: the owner, then every instance the reset reaches, by what the
    /// instance holds now (an instance no call made, or a SingleInstance one, is not reset, so its globals do not count).
    pub(super) fn rows_store_unmeasured(&self, owner: usize, v: &Value) -> Option<String> {
        let Value::Codeunit(rc) = v else {
            unreachable!("a store global holds a codeunit")
        };
        match self.owner_kind(owner) {
            Some(Owner::Plain | Owner::TableNo | Owner::Test) => {}
            // "CTW M Tests" measure these two with a store that no BindSubscription binds.
            Some(Owner::Normal | Owner::SingleInstance) if !self.holds_bound_codeunit(v) => {}
            Some(o @ (Owner::Normal | Owner::SingleInstance)) => {
                return Some(format!("a bound store held by {} is not measured", o.describe()));
            }
            Some(Owner::Report) | None => {
                return Some("the owner is an object whose ClearAll the corpus does not measure".to_string());
            }
        }
        if self.store_runs(v) {
            return Some("a routine of the store runs".to_string());
        }
        self.reset_unmeasured(rc, 0)
    }

    /// The first global that no cell measures in the instances a reset of `rc` reaches: its kind ([`rows_store_kind`]), or
    /// what it holds. A page and a report variable get a new instance (ClearAllVariableTests.al PageUsed :41, ReportUsed :71),
    /// alone or in an array (ClearAllVariableKindTests.al ReportsFirstUsed :49, PagesFirstUsed :100), at any depth, so the
    /// kinds of their globals do not count, only what something outside shares or binds.
    fn reset_unmeasured(&self, rc: &Rc<RefCell<Instance>>, depth: u8) -> Option<String> {
        let inst = rc.borrow();
        if !inst.initialized {
            return None;
        }
        let objects = &self.engine.program.objects;
        let object = inst.object as usize;
        let resets = objects[object].kind == al_ir::ObjKind::Codeunit;
        let shared = |slot: &al_ir::Slot, what: &str| {
            Some(format!(
                "another variable shares {what} global \"{}\" of \"{}\" holds (depth {depth})",
                slot.name, objects[object].name
            ))
        };
        let used = |slot: &al_ir::Slot, what: &str| {
            Some(format!(
                "global \"{}\" of \"{}\" is {what} (depth {depth})",
                slot.name, objects[object].name
            ))
        };
        // The instances of a page or a report variable, which the reset drops.
        let replaced = |slot: &al_ir::Slot, made: Vec<Rc<RefCell<Instance>>>| {
            let mut walk = TempWalk::default();
            for i in &made {
                i.borrow().globals.iter().for_each(|g| self.walk_temp(g, &mut walk));
            }
            if walk.tables.values().any(|t| t.own < t.sharers) {
                return shared(slot, "a temporary table");
            }
            (made.iter()).find_map(|i| self.reset_unmeasured(i, depth.saturating_add(1)))
        };
        let value = |v: &Value, slot: &al_ir::Slot| match v {
            Value::Codeunit(n) => {
                let held = n.borrow().object as usize;
                match objects[held].kind {
                    al_ir::ObjKind::Codeunit if !self.plain_codeunit(held) => None,
                    _ if Rc::strong_count(n) != 1 => shared(slot, "the instance"),
                    al_ir::ObjKind::Codeunit if self.holds_bound_codeunit(v) => {
                        Some("the store holds a codeunit bound by BindSubscription".to_string())
                    }
                    al_ir::ObjKind::Codeunit => self.reset_unmeasured(n, depth.saturating_add(1)),
                    al_ir::ObjKind::Report if n.borrow().rerun || self.report_method_ran_on(n) => {
                        used(slot, "a report variable a report method used")
                    }
                    al_ir::ObjKind::Report => {
                        let exts: Vec<_> = n.borrow().exts.iter().map(|(_, e)| e.clone()).collect();
                        replaced(slot, std::iter::once(n.clone()).chain(exts).collect())
                    }
                    _ => used(slot, "a variable of an object the corpus does not measure"),
                }
            }
            Value::TestPage(p) if crate::pages::state::is_page_of(p, rc) => None,
            Value::TestPage(p) => match crate::pages::state::called_instances(p) {
                Some(made) => replaced(slot, made),
                None => used(
                    slot,
                    "a page variable that ran, that a page method used or that another variable shares",
                ),
            },
            _ if !self.reference_alone(rc, v) => shared(slot, "the value"),
            _ => None,
        };
        (inst.globals.iter().zip(&objects[object].globals).enumerate()).find_map(|(slot, (v, s))| {
            if resets && (!rows_store_kind(s) || s.ty == RtType::Variant && !variant_scalar(v)) {
                return Some(Unpinned::Global { object, slot, depth }.describe(objects));
            }
            match v {
                Value::Array(items) => items.borrow().iter().find_map(|e| value(e, s)),
                _ => value(v, s),
            }
        })
    }

    /// Whether only instance `rc` holds `v`, when `v` is a List, a Dictionary or an object: no other variable, no other Json
    /// variable on the same node, and no RecordRef, FieldRef or KeyRef outside `rc` on the same record. True for any other
    /// value. What a second holder of these reads after the reset is not measured.
    fn reference_alone(&self, rc: &Rc<RefCell<Instance>>, v: &Value) -> bool {
        match v {
            Value::List(l) => Rc::strong_count(l) == 1,
            Value::Dictionary(d) => Rc::strong_count(d) == 1,
            Value::Library(_, l) => {
                Rc::strong_count(l) == 1
                    && !matches!(&*l.borrow(), LibraryValue::JsonVar(node) if Rc::strong_count(node) != 1)
                    && ref_record_alone(rc, v)
            }
            _ => true,
        }
    }

    /// Marks the assumptions a reset of store `object` in `owner` rests on: none for what 88037 and 88038 pin, a plain, TableNo or
    /// Test owner over a store with no TableNo whose globals are temporary records, Integer, Code and List of [Text]
    /// (ClearAllTempStoreObjects.al :244-403), while no handler function runs; the one entry of the temp-text store under a
    /// TableNo owner, in a handler function too.
    pub(super) fn assume_rows_store(&self, owner: usize, object: usize) {
        let owner = self.owner_kind(owner);
        if owner == Some(Owner::TableNo) && self.temp_text_store(object) {
            return assume(Assumption::ClearAllUnsharedTempStore);
        }
        let store = &self.engine.program.objects[object];
        let pinned = |g: &al_ir::Slot| {
            !g.label
                && match &g.ty {
                    RtType::Record(_, true) | RtType::Integer | RtType::Code(_) => true,
                    RtType::List(e) => **e == RtType::Text(None),
                    _ => false,
                }
        };
        let pinned = matches!(owner, Some(Owner::Plain | Owner::TableNo | Owner::Test))
            && store.rec_slot.is_none()
            && store.globals.iter().all(pinned)
            && !self.in_handler();
        if !pinned {
            assume(Assumption::ClearAllKeepsTempRows);
        }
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
    /// in place with its rows kept ([`Session::rows_store_unmeasured`]): the instance stays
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
                            self.rows_store_unmeasured(owner, v).is_none() || self.tableno_in_store(site, owner)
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
            self.rows_store_unmeasured(owner, v).unwrap_or_default()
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

/// Whether a cell measures a reset of global `g` of a store whose temporary rows stay (assumption
/// clear-all-keeps-temp-rows). What the value holds is [`Session::reset_unmeasured`]'s.
fn rows_store_kind(g: &al_ir::Slot) -> bool {
    use al_builtins::library_kind::LibraryKind as L;
    let element = |t: &RtType| {
        matches!(
            t,
            RtType::Integer | RtType::Decimal | RtType::Boolean | RtType::Text(_) | RtType::Code(_)
        )
    };
    let texts = |t: &RtType| matches!(t, RtType::List(e) if matches!(**e, RtType::Text(_)));
    g.label
        || store_global_kind(&g.ty, &|_| true)
        || match &g.ty {
            RtType::DateFormula | RtType::Query(_) | RtType::Page(_) => true,
            RtType::Library(k) => matches!(
                k,
                L::Dialog | L::ErrorInfo | L::JsonToken | L::Notification | L::OutStream | L::RecordId
            ),
            RtType::Array(_, e) => {
                element(e)
                    || matches!(
                        **e,
                        RtType::Record(..) | RtType::Library(L::RecordRef) | RtType::Codeunit(_) | RtType::Page(_)
                    )
            }
            RtType::List(e) => element(e),
            RtType::Dictionary(k, v) => match (&**k, &**v) {
                (RtType::Integer | RtType::Text(_) | RtType::Code(_), RtType::Boolean) => true,
                (RtType::Text(_), RtType::Text(_)) => true,
                (RtType::Integer, v) => texts(v),
                _ => false,
            },
            _ => false,
        }
}

/// Whether the value of a Variant is one the cells measure: a scalar, nothing another variable can share.
fn variant_scalar(v: &Value) -> bool {
    matches!(
        v,
        Value::Null
            | Value::Boolean(_)
            | Value::Integer(_)
            | Value::BigInteger(_)
            | Value::Decimal(_)
            | Value::Text(_)
            | Value::Code(_)
            | Value::Date(..)
            | Value::Time(_)
            | Value::DateTime(_)
            | Value::Guid(_)
    )
}

/// Whether the record a RecordRef, FieldRef or KeyRef `v` of instance `rc` works on is held by globals of `rc` alone.
fn ref_record_alone(rc: &Rc<RefCell<Instance>>, v: &Value) -> bool {
    let Some(rec) = crate::blob_transfer::ref_record(v) else {
        return true;
    };
    let same = |h: &Value| usize::from(crate::blob_transfer::ref_record(h).is_some_and(|r| Rc::ptr_eq(&r, &rec)));
    let held: usize = (rc.borrow().globals.iter())
        .map(|g| match g {
            Value::Array(items) => items.borrow().iter().map(same).sum(),
            _ => same(g),
        })
        .sum();
    // `rec` itself is one more holder.
    Rc::strong_count(&rec) == held + 1
}
