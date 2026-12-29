//! The general rule of `ClearAll()` for a codeunit or Interface global whose instance another variable shares (al-runner
//! issue 12493): the instance is reset in place and the global keeps it, whatever the state of the instance (never
//! called, called, written, rows in its temporary table) and whatever variable shares it. Every sharer reads the declared
//! values, the temporary rows stay, and an Interface global stays assigned. Assumption clear-all-shared-instance.
//! Entry point: `Session::clear_all_shared_instance`, called by `Session::clear_all_in_place` where it would refuse the
//! shared instance: a cell an older pin or assumption serves keeps its own mark.

use super::*;

impl Session {
    /// Resets the shared instance `rc` of a global of `owner` in place, when the general rule covers it, and says whether
    /// it did.
    pub(super) fn clear_all_shared_instance(
        &mut self,
        owner: usize,
        rc: &Rc<RefCell<Instance>>,
    ) -> Result<bool, Signal> {
        let covered = self.shared_instance_resets(owner, rc);
        if covered {
            assume(Assumption::ClearAllSharedInstance);
            self.reset_keeping_rows(rc)?;
        }
        Ok(covered)
    }

    /// Whether the general rule covers shared instance `rc` of a global of `owner`: the owner is of a measured kind
    /// ([`Session::shared_instance_owner`]); the codeunit and those it holds have only globals of the kinds the reset is
    /// measured for ([`Session::kinds_store`], [`Session::kinds_instances`]); no record outside shares a temporary table
    /// in it, it is not bound by BindSubscription and none of its routines runs.
    fn shared_instance_resets(&self, owner: usize, rc: &Rc<RefCell<Instance>>) -> bool {
        let v = Value::Codeunit(rc.clone());
        self.shared_instance_owner(owner)
            && self.kinds_store(rc.borrow().object as usize, 0)
            && self.kinds_instances(rc, 0)
            && matches!(self.temp_hold(&v), TempHold::Empty | TempHold::Rows)
            && !self.holds_bound_codeunit(&v)
            && !self.store_runs(&v)
    }

    /// Whether the general rule is measured for `ClearAll()` in object `owner`: a codeunit with no TableNo and no Subtype,
    /// SingleInstance or not, a report, or a page or table no extension of which declares a codeunit or Interface global
    /// (`ClearAll()` clears the globals of the extension too, and an instance shared there is not measured).
    fn shared_instance_owner(&self, owner: usize) -> bool {
        use al_ir::ObjKind;
        let objects = &self.engine.program.objects;
        let o = &objects[owner];
        match o.kind {
            ObjKind::Codeunit => matches!(self.owner_kind(owner), Some(Owner::Plain | Owner::SingleInstance)),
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
