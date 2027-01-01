//! Interface variables: casting a value to an interface and calling through one.
//!
//! An interface variable holds the codeunit instance it was assigned, or `Null` while
//! unassigned. The lowering resolved which codeunit answers for an enum value (corpus
//! corpus:"EDI Default Impl Tests") and lists every implementing routine of an
//! interface procedure; the VM only picks among them by the instance's object.
//!
//! Interface variables: dispatch through the implementing codeunit. Entry points: `interface_test`,
//! `interface_target`, `enum_implementation`.

use crate::records::EventPublisher;
use crate::transactions::al_error_code;
use crate::{Session, Signal};
use al_builtins::describe::Describe;
use al_builtins::native::AlError;
use al_builtins::value::{Instance, RtType, Value};
use std::cell::RefCell;
use std::rc::Rc;

/// A call on an interface variable that holds no implementation
/// (corpus:"Probe Interface Contracts"/Interface_CallOnUnassignedVariable_Throws_InterfaceNotInitialized,
/// Interface_CallOnUnassignedVariable_Throws_InterfaceNotInitialized). GetLastErrorText(true) leaves the text
/// (corpus:"ERR LastErr Codes Test" InvalidOperationSites_ExcludeFlag `interface_true`; corpus pull request 1327).
fn not_initialized() -> Signal {
    Signal::Error(Box::new(AlError {
        message: "Interface not initialized".into(),
        code: "InvalidOperation".into(),
        call_stack: String::new(),
        origin: al_builtins::native::ErrorOrigin::SameText,
        raised_by: al_builtins::native::RaisedBy {
            unset_interface: true,
            ..Default::default()
        },
        ..Default::default()
    }))
}

/// `CopyArray` of interfaces, after the native filled `into`: BC copies element by element and raises at the first unset
/// one, so the elements from there on keep what they held, `own` (corpus-pr3163:"LT UNI CopyArray Tests"; assumption
/// `unassigned-interface-read`).
pub(crate) fn stop_at_unset_element(into: &RefCell<Vec<Value>>, own: Vec<Value>) -> Result<(), Signal> {
    let Some(unset) = into.borrow().iter().position(|v| matches!(v, Value::Null)) else {
        return Ok(());
    };
    for (cell, own) in into.borrow_mut().iter_mut().zip(own).skip(unset) {
        *cell = own;
    }
    al_builtins::assumptions::assume(al_builtins::assumptions::Assumption::UnassignedInterfaceRead);
    Err(not_initialized())
}

/// Notes the assumption where the late read of an interface argument (`exec/compile/late_interface_args.rs`) can give
/// another result than a read at its place: `value` holds no implementation there (`early` is `None`), or after the later
/// arguments the variable holds another `value` than the `early` one. Every other call stays clean.
pub(crate) fn note_late_read(value: &Value, early: Option<&Value>) {
    let same = match (value, early) {
        (Value::Null, _) => false,
        (_, None) => true,
        (Value::Codeunit(now), Some(Value::Codeunit(then))) => Rc::ptr_eq(now, then),
        _ => false,
    };
    if !same {
        al_builtins::assumptions::assume(al_builtins::assumptions::Assumption::UnassignedInterfaceRead);
    }
}

impl Session {
    /// `value is I` / `value as I`: the instance the interface variable holds is a codeunit
    /// from `objects`. `is` is false, not an error, for an instance that does not implement `I` and
    /// for an unassigned variable; `as` to such an interface or on an unassigned variable raises
    /// `The expression cannot be the target interface.` / `UnableToCast`
    /// (corpus:"Probe Interface Is As"/Is_ReportsWhetherTheInstanceImplementsTheInterface, corpus:"Probe Interface Is As"/As_ToAnImplementedInterface_Works_ToAnotherOne_Throws, corpus:"Probe Interface Is As"/UnassignedInterface_Is_IsFalse_As_Throws; the implemented case:
    /// corpus:"Probe Interface Contracts"/Interface_ExtendedInterface_IsAndAs).
    pub(crate) fn interface_test(&mut self, value: Value, objects: &[u32], cast: bool) -> Result<Value, Signal> {
        let unable = || al_error_code("The expression cannot be the target interface.", "UnableToCast");
        match value {
            Value::Codeunit(i) => {
                let implements = objects.contains(&i.borrow().object);
                match (cast, implements) {
                    (false, hit) => Ok(Value::Boolean(hit)),
                    (true, true) => Ok(Value::Codeunit(i)),
                    (true, false) => Err(unable()),
                }
            }
            Value::Null if cast => Err(unable()),
            Value::Null => Ok(Value::Boolean(false)),
            other => Err(Signal::unsupported(format!("`is` or `as` on {}", other.describe()))),
        }
    }

    /// The routine an interface call runs: the target belonging to the object of the instance
    /// the receiver holds, and that instance.
    pub(crate) fn interface_target_value(
        &mut self,
        receiver: Value,
        targets: &[(usize, usize)],
    ) -> Result<(usize, usize, Rc<RefCell<Instance>>), Signal> {
        match receiver {
            Value::Codeunit(i) => {
                let object = i.borrow().object as usize;
                match targets.iter().find(|(o, _)| *o == object) {
                    // The codeunit does not declare the member: the interface's default body runs on its
                    // instance (corpus:"LT CW Default Methods"/CW_Default_InheritAndOverride, corpus:"LT CW Default Methods"/CW_Default_NonPublicImplementations, CW_Default_InheritAndOverride).
                    Some((_, al_ir::walk::DEFAULT_BODY)) => {
                        let kinds = &self.engine.program.objects;
                        match targets
                            .iter()
                            .find(|(o, _)| kinds[*o].kind == al_ir::ObjKind::Interface)
                        {
                            Some((o, r)) => Ok((*o, *r, self.shared_instance(i))),
                            None => Err(Signal::Unsupported(
                                "interface call: the default body of the interface is not compiled".into(),
                            )),
                        }
                    }
                    Some((o, r)) => Ok((*o, *r, self.shared_instance(i))),
                    None => Err(Signal::unsupported(format!(
                        "interface call on an instance of `{}`, which the interface does not list",
                        self.engine.program.objects[object].name
                    ))),
                }
            }
            // corpus:"Probe Interface Contracts"/Interface_CallOnUnassignedVariable_Throws_InterfaceNotInitialized
            // (Interface_CallOnUnassignedVariable_Throws_InterfaceNotInitialized).
            Value::Null => Err(not_initialized()),
            other => Err(Signal::unsupported(format!("interface call on {}", other.describe()))),
        }
    }

    /// An enum value cast to an interface: a fresh, lazily initialised instance of the
    /// implementing codeunit (corpus:"Test Interface CU StateField": the
    /// implementation's own state must be alive after the cast). An ordinal with no value takes `unknown`; without it, a
    /// cast that lowering gave a `cast_index` raises "Unable to cast enum ..." (al-sema `lower/enum_lists_both.rs`), any
    /// other "Enum does not contain value N.".
    pub(crate) fn enum_implementation(
        &mut self,
        value: Value,
        by_ordinal: &[(i32, usize)],
        unknown: Option<usize>,
        cast_index: Option<u32>,
    ) -> Result<Value, Signal> {
        let Value::Enum(id, ordinal) = value else {
            return Err(Signal::unsupported(format!("enum cast of {}", value.describe())));
        };
        self.note_enum(id);
        let object = match (by_ordinal.iter().find(|(o, _)| *o == ordinal), unknown, cast_index) {
            (Some((_, c)), _, _) => *c,
            (None, Some(c), _) => c,
            // Assumption `enum-lists-base-and-derived-interface`: another interface of the enum has an
            // UnknownValueImplementation (corpus pull request 1886, IxEnumOtherInterface.al:388, IxEnumCrossApp.al:374).
            (None, None, Some(index)) => {
                al_builtins::assumptions::assume(
                    al_builtins::assumptions::Assumption::EnumListsBaseAndDerivedInterface,
                );
                let name = &self.engine.program.objects[id as usize].name;
                return Err(al_error_code(
                    &format!(
                        "Unable to cast enum '{name}' with value '{ordinal}' to interface at index {index}. Try to recompile dependent extensions."
                    ),
                    "Argument",
                ));
            }
            // An ordinal the enum does not declare and no UnknownValueImplementation to answer for
            // it: corpus:"Probe Interface Contracts"/Interface_CastUndeclaredEnumOrdinalWithoutUnknownImplementation_Throws
            // (Interface_CastUndeclaredEnumOrdinalWithoutUnknownImplementation_Throws).
            (None, None, None) => {
                return Err(al_error_code(
                    &format!("Enum does not contain value {ordinal}."),
                    "ArgumentOutOfRange",
                ));
            }
        };
        Ok(Value::Codeunit(self.instance(object)))
    }

    /// The by-value arguments of an event publisher are read per subscriber: one that takes an unset interface by value
    /// from a by-value publisher parameter raises (corpus-pr3163:"LT UNI Uses Tests", cell `never.eventByValue`; assumption
    /// `unassigned-interface-read`). A `var` publisher parameter is not measured.
    pub(crate) fn subscriber_reads_interfaces(
        &self,
        publisher: Option<&EventPublisher>,
        subscriber: (usize, usize),
        map: &[Option<usize>],
        args: &[Value],
    ) -> Result<(), Signal> {
        let Some(publisher) = publisher else {
            return Ok(());
        };
        let (object, routine) = publisher.routine_ids();
        let by_var = &self.engine.program.objects[object].routines[routine].by_var;
        let r = &self.engine.program.objects[subscriber.0].routines[subscriber.1];
        for (i, (m, value)) in map.iter().zip(args).enumerate() {
            if matches!(value, Value::Null)
                && matches!(r.locals[i].ty, RtType::Interface(_))
                && !r.by_var[i]
                && m.is_some_and(|j| by_var.get(j) == Some(&false))
            {
                al_builtins::assumptions::assume(al_builtins::assumptions::Assumption::UnassignedInterfaceRead);
                return Err(not_initialized());
            }
        }
        Ok(())
    }
}
