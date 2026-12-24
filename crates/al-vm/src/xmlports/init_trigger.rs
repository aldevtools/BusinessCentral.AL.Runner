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

/// The `Instance::xp_text` kind set when an Export or Import after that Quit did nothing.
const QUIT_RUN: u8 = 22;

/// What used an xmlport variable first.
#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub(crate) enum FirstUse {
    SetDestination,
    SetSource,
    /// `TextEncoding` with a value: the setter only.
    SetTextEncoding,
    SetTableView,
    /// The static Export, Import or Run: a new instance.
    Static,
    /// A procedure that only stores its parameter, of a port whose trigger only logs ([`only_stores`]).
    Store,
    Other,
}

impl FirstUse {
    /// `args`: the arguments after the receiver.
    pub(crate) fn of_builtin(id: ir::BuiltinId, args: usize) -> Self {
        match id {
            ids::XMLPORT_SETDESTINATION_1 => Self::SetDestination,
            ids::XMLPORT_SETSOURCE_1 => Self::SetSource,
            ids::XMLPORT_TEXTENCODING_1 if args == 1 => Self::SetTextEncoding,
            ids::XMLPORT_SETTABLEVIEW_1 => Self::SetTableView,
            _ => Self::Other,
        }
    }

    pub(crate) fn of_call(object: &ir::Object, init: usize, routine: usize) -> Self {
        if only_stores(object, init, routine) {
            Self::Store
        } else {
            Self::Other
        }
    }
}

/// Whether `routine` is `Global := Parameter` and the trigger `init` is one call of another global with a constant: the
/// bodies of corpus:"LT Y40 XRP Tests" (Y40XmlPortRequestPage.al:112-115, :131-134), where neither sees what the other did.
fn only_stores(object: &ir::Object, init: usize, routine: usize) -> bool {
    let body = |r: usize| -> Vec<&ir::Stmt> {
        let stmts = object.routines.get(r).map_or(&[][..], |r| r.body.stmts());
        stmts.iter().filter(|s| !matches!(s, ir::Stmt::Pos(_))).collect()
    };
    let [ir::Stmt::Assign(ir::Place::Global(stored), ir::Expr::Load(ir::Place::Local(0)))] = body(routine)[..] else {
        return false;
    };
    let [
        ir::Stmt::Expr(ir::Expr::Call {
            instance: Some(on),
            args,
            ..
        }),
    ] = body(init)[..]
    else {
        return false;
    };
    matches!(&**on, ir::Expr::Load(ir::Place::Global(log)) if log != stored)
        && matches!(args.as_slice(), [ir::Arg::Value(a)] if is_text_constant(a))
}

/// A constant passed to an unbounded `Text` parameter, as `Log.Add('init')` is lowered.
fn is_text_constant(a: &ir::Expr) -> bool {
    matches!(a, ir::Expr::Convert(RtType::Text(None), c) if matches!(**c, ir::Expr::Const(ir::Const::Text(_))))
}

/// Whether the pinned corpus shows the trigger at the first use `by` with the end `end` (`None`: its last statement). The one
/// question that keeps a pass clean; every other first use runs through `Assumption::XmlportInitAtFirstUse`.
/// - SetDestination, then Export: corpus:"LT P112 Xml Tests"/P112_Export_TriggerOrder, P112_Export_Init_Skip,
///   P112_Export_Init_Break, P112_Export_Init_Quit.
/// - SetSource, then Import: P112_Import_TriggerOrder, P112_Import_Init_Actions (Skip and Quit).
/// - TextEncoding set, then SetSource and Import: corpus:"XP Root Table Tests"/RT_Full_IssueDoc_Unguarded_Import,
///   corpus:"XP RTV Tests"/RTV_WrapFirst_IssueDoc_Import.
/// - SetTableView: corpus:"Test XmlPort Precompiled Obj"/PrecompiledXmlPort_ConstructsAndKeepsItsIdentity_NoThrow.
/// - A static call: P112_Static_Export_Import, corpus:"LT Y40 XRP Tests"/Y40_Run_Static_RequestWindow_NoHandler.
/// - A procedure that only stores: corpus:"LT Y40 XRP Tests"/Y40_Export_FromCode_Instance.
fn pinned(by: FirstUse, end: Option<Flow>) -> bool {
    match by {
        FirstUse::SetDestination => matches!(end, None | Some(Flow::Skip | Flow::Break | Flow::Quit)),
        FirstUse::SetSource => matches!(end, None | Some(Flow::Skip | Flow::Quit)),
        FirstUse::Static | FirstUse::Store | FirstUse::SetTextEncoding | FirstUse::SetTableView => end.is_none(),
        FirstUse::Other => false,
    }
}

fn assume_first_use() {
    al_builtins::assumptions::assume(al_builtins::assumptions::Assumption::XmlportInitAtFirstUse);
}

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
/// The pinned corpus shows the first such run only (corpus:"LT P112 Xml Tests"/P112_Export_Init_Quit).
pub(super) fn quit_in_init(inst: &Inst) -> bool {
    if !marked(inst, INIT_QUIT) {
        return false;
    }
    if marked(inst, QUIT_RUN) {
        assume_first_use();
    } else {
        inst.borrow_mut().xp_text.push((QUIT_RUN, String::new()));
    }
    true
}

/// Whether an Export or Import in the wrong direction raises no error, because OnInitXmlPort ended with Quit.
pub(super) fn quit_before_direction(inst: &Inst) -> bool {
    let quit = marked(inst, INIT_QUIT);
    if quit {
        assume_first_use();
    }
    quit
}

/// A static Import that gives false for a pending write, after the trigger ran: not in the pinned corpus.
pub(super) fn blocked_after_init(object: &ir::Object) {
    if init_trigger(object).is_some() {
        assume_first_use();
    }
}

impl Session {
    /// The first use of the xmlport instance `inst`: its globals are made and OnInitXmlPort runs. Every later use does nothing.
    /// Skip, Break and BreakUnbound end the trigger only. An error leaves the instance unused: the next use makes the globals
    /// again and runs the trigger again.
    pub(crate) fn xp_first_use(&mut self, inst: &Inst, by: FirstUse) -> Result<(), Signal> {
        self.ensure_initialized(inst);
        let object = inst.borrow().object as usize;
        let Some(routine) = init_trigger(&self.engine.program.objects[object]) else {
            return Ok(());
        };
        if marked(inst, INIT_RAN) {
            return Ok(());
        }
        inst.borrow_mut().xp_text.push((INIT_RAN, String::new()));
        if let Err(e) = self.xp_run_object_trigger(inst, routine) {
            assume_first_use();
            let mut i = inst.borrow_mut();
            i.initialized = false;
            i.xp_text.clear();
            return Err(e);
        }
        let end = Self::xp_flow(inst);
        if !pinned(by, end) {
            assume_first_use();
        }
        if end == Some(Flow::Quit) {
            inst.borrow_mut().xp_text.push((INIT_QUIT, String::new()));
        }
        Self::xp_clear_flow(inst);
        assigned::note_init_encoding(inst);
        Ok(())
    }

    /// The first use of the new instance of a static Export or Import. An error in the trigger is raised, or with the result used
    /// kept as the last error: then the answer of the call.
    pub(super) fn xp_static_first_use(&mut self, inst: &Inst, ret_used: bool) -> Result<Option<Value>, Signal> {
        match self.xp_first_use(inst, FirstUse::Static) {
            Err(Signal::Error(e)) if ret_used => {
                self.hold_error(*e)?;
                Ok(Some(Value::Boolean(false)))
            }
            other => other.map(|()| None),
        }
    }

    /// `AuxSite::XmlPortFirstUse`: `v` is the receiver of a call, or the right side of an assignment.
    pub(crate) fn xp_first_use_of(&mut self, v: &Value, by: FirstUse) -> Result<(), Signal> {
        match v {
            Value::Codeunit(inst) => self.xp_first_use(&inst.clone(), by),
            _ => Ok(()),
        }
    }
}
