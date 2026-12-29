//! The one rule of `ClearAll()` for the codeunit instances the globals of its object hold (al-runner issue 12493): each
//! instance a codeunit or Interface global holds is reset in place, with the instances it holds, so every variable that
//! shares one reads the declared values. Its temporary rows stay, a SingleInstance codeunit keeps its state, and an
//! Interface global stays assigned. The state of the instance (never called, called, written) and what shares it do not
//! matter. A List or Dictionary of interfaces is only emptied. Assumption clear-all-shared-instance.
//! Entry points: `Session::clear_all_shared_instance`, `clear_all_shared_elements` and `clear_all_interface`, called by
//! `Session::clear_all_in_place` where no older pin or assumption serves the global: those keep their own mark.

use super::*;
use al_builtins::library_kind::LibraryKind as L;

impl Session {
    /// Resets the instance `rc` of a global of `owner` in place, when the rule covers it, and says whether it did.
    pub(super) fn clear_all_shared_instance(
        &mut self,
        owner: usize,
        rc: &Rc<RefCell<Instance>>,
    ) -> Result<bool, Signal> {
        let covered = self.shared_instance_owner(owner) && self.shared_instance_resets(rc);
        if covered {
            assume(Assumption::ClearAllSharedInstance);
            self.reset_keeping_rows(rc)?;
        }
        Ok(covered)
    }

    /// `ClearAll()` in `owner` of its global `slot`, which holds `v`, when it is declared an Interface that holds a
    /// SingleInstance codeunit or an array of interfaces nothing shares: whether the rule keeps it assigned.
    pub(super) fn clear_all_interface(&mut self, owner: usize, slot: usize, v: &Value) -> Result<bool, Signal> {
        let engine = self.engine.clone();
        match (v, engine.program.objects[owner].globals.get(slot).map(|g| &g.ty)) {
            (Value::Codeunit(rc), Some(RtType::Interface(_))) => self.clear_all_shared_instance(owner, rc),
            (Value::Array(items), Some(t @ RtType::Array(_, e))) if matches!(**e, RtType::Interface(_)) => {
                self.clear_all_shared_elements(owner, t, items)
            }
            _ => Ok(false),
        }
    }

    /// [`Session::clear_all_shared_instance`] for the global array `items` of `owner`, of type `ty`: one dimension of
    /// codeunits or interfaces, every element covered. A codeunit element nothing else holds whose temporary table holds
    /// rows is not covered: an unshared store with rows has its own cells (`temp_rows.rs`).
    pub(super) fn clear_all_shared_elements(
        &mut self,
        owner: usize,
        ty: &RtType,
        items: &Rc<RefCell<Vec<Value>>>,
    ) -> Result<bool, Signal> {
        let iface = match ty {
            RtType::Array(dims, e) if dims.len() == 1 => match **e {
                RtType::Interface(_) => true,
                RtType::Codeunit(_) => false,
                _ => return Ok(false),
            },
            _ => return Ok(false),
        };
        let held: Vec<_> = (items.borrow().iter())
            .filter_map(|e| match e {
                Value::Codeunit(rc) => Some(rc.clone()),
                _ => None,
            })
            .collect();
        // `held` is one more holder of each instance beside the array.
        let covered = !held.is_empty()
            && self.shared_instance_owner(owner)
            && held.iter().all(|rc| {
                self.shared_instance_resets(rc)
                    && (iface || Rc::strong_count(rc) > 2 || !self.temp_rows_now(&Value::Codeunit(rc.clone())))
            });
        if covered {
            assume(Assumption::ClearAllSharedInstance);
            for rc in &held {
                self.reset_keeping_rows(rc)?;
            }
        }
        Ok(covered)
    }

    /// Whether AL code can tell a reset of instance `rc` in place, which nothing else holds, from main's fresh instance: it
    /// holds, at any level, an assigned interface or a codeunit instance another variable shares.
    pub(super) fn holds_shared_link(&self, rc: &Rc<RefCell<Instance>>) -> bool {
        let inst = rc.borrow();
        let slots = &self.engine.program.objects[inst.object as usize].globals;
        (inst.globals.iter().zip(slots)).any(|(v, slot)| match (v, &slot.ty) {
            (Value::Codeunit(_), RtType::Interface(_)) => true,
            (Value::Codeunit(inner), RtType::Codeunit(_)) if self.plain_codeunit(inner.borrow().object as usize) => {
                Rc::strong_count(inner) > 1 || self.holds_shared_link(inner)
            }
            _ => false,
        })
    }

    /// Whether the rule covers instance `rc`: every instance the reset reaches has only globals of a measured kind, no
    /// record outside shares a temporary table in it, it is not bound by BindSubscription and none of its routines runs.
    fn shared_instance_resets(&self, rc: &Rc<RefCell<Instance>>) -> bool {
        let v = Value::Codeunit(rc.clone());
        self.reset_kinds(rc, &mut Vec::new())
            && matches!(self.temp_hold(&v), TempHold::Empty | TempHold::Rows)
            && !self.holds_bound_codeunit(&v)
            && !self.store_runs(&v)
    }

    /// Whether the globals of `rc`, and of each instance the reset reaches from it, are of a kind the reset is measured
    /// for, called yet or not. The reset leaves a SingleInstance codeunit as it is: nothing to measure. No cell measures an
    /// instance that reaches itself (`path`: the instances above this one).
    fn reset_kinds(&self, rc: &Rc<RefCell<Instance>>, path: &mut Vec<*const RefCell<Instance>>) -> bool {
        let inst = rc.borrow();
        let object = inst.object as usize;
        if !self.plain_codeunit(object) {
            return true;
        }
        if path.contains(&Rc::as_ptr(rc)) {
            return false;
        }
        path.push(Rc::as_ptr(rc));
        let o = &self.engine.program.objects[object];
        let covered = o.rec_slot.is_none()
            && (o.globals.iter().enumerate()).all(|(i, slot)| match inst.globals.get(i) {
                _ if slot.plain_label || slot.label => slot.plain_label,
                Some(Value::Codeunit(inner)) if matches!(slot.ty, RtType::Codeunit(_) | RtType::Interface(_)) => {
                    self.reset_kinds(inner, path)
                }
                Some(Value::Array(items)) if measured_kind(&slot.ty) => items.borrow().iter().all(|e| match e {
                    Value::Codeunit(inner) => self.reset_kinds(inner, path),
                    _ => true,
                }),
                _ => measured_kind(&slot.ty),
            });
        path.pop();
        covered
    }

    /// Resets instance `rc` in place, as `ClearAll()` in a measured owner does to a store global: its globals go back to
    /// their declared values, a temporary record keeping its table (`keep_temp_table`), so its rows stay
    /// (ClearSharedCodeunitSIOwner.al A3_Step3_ClearAllInOwner :447, rows=1 ref11=0 int1=0), and the record loses its
    /// filters, marks, current key, sort order and field values (open corpus PR 1800 ClearAllTempRowsRun.al
    /// TempMarksKeyAuto_ClearAll :438, a fresh record state on the same table; assumption clear-all-unshared-temp-store); the store a
    /// [`Store::Wrapper`] holds is reset in place the same way and kept, so its alias sees the reset
    /// (ClearSharedCodeunitOwnerKinds.al Deep_StoreAliasWroteBefore :723). An instance nothing made yet stays as it is. The
    /// caller marks its assumption.
    pub(super) fn reset_keeping_rows(&mut self, rc: &Rc<RefCell<Instance>>) -> Result<(), Signal> {
        self.reset_once(rc, &mut Vec::new())
    }

    /// [`Session::reset_keeping_rows`], each instance reset once (`seen`): a codeunit global that holds an instance being
    /// reset already keeps it as it is, so the back link of a cycle stays (ClearSharedCodeunitTableNoRegister.al
    /// CycReg_Primed_OwnerRun :829-832, 'cyc=0/1': the nested Integer reset, the caller reads the register through the link;
    /// assumption clear-all-tableno-register).
    fn reset_once(
        &mut self,
        rc: &Rc<RefCell<Instance>>,
        seen: &mut Vec<*const RefCell<Instance>>,
    ) -> Result<(), Signal> {
        // A SingleInstance codeunit keeps its state and stays the session's one instance
        // (ClearSharedCodeunitNestedSingleInstance.al D1_Written_OwnerClearAll :2025, D3_Written_OwnerClearAll :2209,
        // Chain_Written_OwnerClearAll :2270; assumption clear-all-register-single-instance).
        if !rc.borrow().initialized
            || seen.contains(&Rc::as_ptr(rc))
            || !self.plain_codeunit(rc.borrow().object as usize)
        {
            return Ok(());
        }
        self.reset_unwatched(rc)?;
        seen.push(Rc::as_ptr(rc));
        let engine = self.engine.clone();
        let object = rc.borrow().object as usize;
        let slots = &engine.program.objects[object].globals;
        let mut fresh = self.slot_defaults(slots);
        let old = rc.borrow().globals.clone();
        for ((old, new), slot) in old.iter().zip(fresh.iter_mut()).zip(slots) {
            match (old, &slot.ty) {
                (Value::Codeunit(inner), RtType::Codeunit(_) | RtType::Interface(_)) => {
                    self.reset_once(inner, seen)?;
                    *new = old.clone();
                }
                // Each element of an array of codeunits is reset in place and the variable that shares it sees the reset
                // (ClearSharedCodeunitGlobalKinds.al ClearAll_SetterVar_Codeunits :801-802 'arr1' 'arr2' 0, :809 'ha' 0).
                (Value::Array(items), RtType::Array(_, e))
                    if matches!(**e, RtType::Codeunit(_) | RtType::Interface(_)) =>
                {
                    for e in items.borrow().iter() {
                        if let Value::Codeunit(inner) = e {
                            self.reset_once(inner, seen)?;
                        }
                    }
                    *new = old.clone();
                }
                _ => crate::interp::keep_temp_table(old, new),
            }
        }
        rc.borrow_mut().globals = fresh;
        Ok(())
    }

    /// Whether the rule is measured for `ClearAll()` in object `owner`: a codeunit of an [`Owner`] kind, a report, or a
    /// page or table no extension of which declares a codeunit or Interface global (`ClearAll()` clears the globals of the
    /// extension too, and an instance shared there is not measured).
    fn shared_instance_owner(&self, owner: usize) -> bool {
        use al_ir::ObjKind;
        let objects = &self.engine.program.objects;
        let o = &objects[owner];
        match o.kind {
            ObjKind::Codeunit => self.owner_kind(owner).is_some(),
            ObjKind::Report => true,
            ObjKind::Page | ObjKind::Table => !objects.heads().iter().enumerate().any(|(i, h)| {
                h.kind.extended() == Some(o.kind)
                    && objects[i].extends_id == o.id
                    && (objects[i].globals.iter()).any(|g| matches!(g.ty, RtType::Codeunit(_) | RtType::Interface(_)))
            }),
            _ => false,
        }
    }
}

/// Whether the reset is measured for a global of type `t`: the kinds of [`store_global_kind`], an array of interfaces, and
/// the four more library kinds the probe's handler holds.
fn measured_kind(t: &RtType) -> bool {
    store_global_kind(t, &|_| true)
        || matches!(t, RtType::Array(d, e) if d.len() == 1 && matches!(**e, RtType::Interface(_)))
        || matches!(
            t,
            RtType::Library(L::XmlDocument | L::InStream | L::HttpClient | L::SecretText)
        )
}
