//! OnInitXmlPort: when it runs, and what an end other than its last statement does. The one owner of the rule.
//!
//! The trigger runs once per instance, at the first use of the variable: a procedure of the port, any builtin on it, or its
//! assignment to another variable. It runs before the arguments of that call are evaluated, so the compiler emits
//! `AuxSite::XmlPortFirstUse` between the receiver and the arguments (`exec/compile/xmlport_first_use.rs`). A static Export,
//! Import or Run uses a new instance and calls [`Session::xp_first_use`] itself. Passing the variable to a parameter is no use.
//! Not in the pinned corpus yet: `Assumption::XmlportInitAtFirstUse` names the probes and lists the measured shapes.

use super::*;

/// The `Instance::xp_text` kind set when the trigger of this instance started.
const INIT_RAN: u8 = 11;
/// The `Instance::xp_text` kind set when the trigger ended with Quit: every Export and Import of the instance does nothing.
const INIT_QUIT: u8 = 20;

/// The OnInitXmlPort of `object`, when it is an xmlport that has one.
pub(crate) fn init_trigger(object: &ir::Object) -> Option<usize> {
    object
        .is_kind(al_ir::ObjKind::XmlPort)
        .then(|| {
            object
                .routines
                .iter()
                .position(|r| r.is_trigger && r.name.eq_ignore_ascii_case("OnInitXmlPort"))
        })
        .flatten()
}

fn marked(inst: &Inst, kind: u8) -> bool {
    inst.borrow().xp_text.iter().any(|(k, _)| *k == kind)
}

/// Whether OnInitXmlPort of this instance ended with Quit. The call that was the first use goes on; an Export or Import then
/// writes and reads nothing and succeeds, until Clear makes a new instance.
pub(super) fn quit_in_init(inst: &Inst) -> bool {
    marked(inst, INIT_QUIT)
}

impl Session {
    /// The first use of the xmlport instance `inst`: its globals are made and OnInitXmlPort runs. Every later use does nothing.
    /// Skip, Break and BreakUnbound end the trigger only. An error leaves the instance unused: the next use makes the globals
    /// again and runs the trigger again.
    pub(crate) fn xp_first_use(&mut self, inst: &Inst) -> Result<(), Signal> {
        self.ensure_initialized(inst);
        let object = inst.borrow().object as usize;
        let Some(routine) = init_trigger(&self.engine.program.objects[object]) else {
            return Ok(());
        };
        if marked(inst, INIT_RAN) {
            return Ok(());
        }
        al_builtins::assumptions::assume(al_builtins::assumptions::Assumption::XmlportInitAtFirstUse);
        inst.borrow_mut().xp_text.push((INIT_RAN, String::new()));
        if let Err(e) = self.xp_run_object_trigger(inst, routine) {
            let mut i = inst.borrow_mut();
            i.initialized = false;
            i.xp_text.clear();
            return Err(e);
        }
        if Self::xp_flow(inst) == Some(Flow::Quit) {
            inst.borrow_mut().xp_text.push((INIT_QUIT, String::new()));
        }
        Self::xp_clear_flow(inst);
        assigned::note_init_encoding(inst);
        Ok(())
    }

    /// `AuxSite::XmlPortFirstUse`: `v` is the receiver of a call, or the right side of an assignment.
    pub(crate) fn xp_first_use_of(&mut self, v: &Value) -> Result<(), Signal> {
        match v {
            Value::Codeunit(inst) => self.xp_first_use(&inst.clone()),
            _ => Ok(()),
        }
    }
}
