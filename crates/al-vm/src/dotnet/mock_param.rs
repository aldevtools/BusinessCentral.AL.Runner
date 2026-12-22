//! The assignment to a by-value `MockGraphQuery` parameter (`ir::DotNetOp::MockParamAssign`; al-sema `lower/dotnet.rs`
//! `is_mock_graph_query` passes such a parameter by reference). Measured: Microsoft's
//! "MockGraphQuery Test Library".GetMockGraphQuery, called by name with an empty variable, assigns its by-value parameter and
//! the caller's variable then holds the mock (corpus
//! tests/al-language-onprem-dotnet/dotnet/graph-mock/Y58MockGraphQuery.al, AadGraph_Mock_SaaS_ReadsMock).
//!
//! Measured on BC, not pinned yet (corpus PR 2449, assumption `mock-graph-query-by-value-parameter`): the parameter is the caller's variable
//! in every other shape too. So every assignment is served, and one outside the pinned shape marks the assumption. The pinned
//! shape is decided by how the parameter was bound, not by the routine that holds the assignment: a by-reference DotNet
//! parameter is "bound directly" when a call by name handed it a variable of the caller (a local that is no parameter, or a
//! global of the caller's own instance), or a parameter of the caller that is itself bound directly. A parameter bound by
//! an event raise, by an interface call or by any other argument is not, and neither is one that was handed on from it.
//! A variable handed to two parameters of one call is not bound directly either (`handed_twice`: also two elements of one
//! array, and a global together with the caller's parameter that stands for it).
//!
//! While the call runs, a by-reference mock parameter (`var` or not) and a whole global of the caller's own instance are
//! one variable: `interp.rs` `watch_var_globals` aliases them as it does a scalar passed by `var` (same PR,
//! ByValue_Global_ChangedDuringCall, ByValue_GlobalAssigned_ParamFollows). Reaching that global by its name marks the
//! assumption (`AliasWatch::assumed`). The return writes the parameter back as for every other parameter.
//!
//! Which variable of the caller the argument is, is decided once for every kind of `ir::Place`: `variable_of` gives its
//! `Root`, and `Session::mock_argument` says what the call does about it. A local, an element of a local array and a
//! parameter the caller got are a copy that the return writes back: the callee cannot name them. For every other root
//! (an element of a global array, a global of the base object, a protected variable of another extension or record, a
//! global handed to another instance) one variable is not measured: the call watches the global, and a read, a write or
//! a `ClearAll` of it by its name refuses while the call runs (`interp.rs` `watch_covers`, the one condition). A call that
//! hands an element of an array the caller got by reference refuses (`refuse_array_param_element`): the frame does not know
//! which variable the array is. All of this starts when the session has built a mock object; before that main's answer
//! is kept.
//!
//! One variable handed to two mock parameters of one call is not measured (`Bound::Shared`): an assignment to either
//! parameter is refused, at any number of calls by name or interface calls further down. While an event that was handed such
//! a parameter runs, every assignment of or over a mock to a DotNet parameter is refused: the subscribers' frames do not
//! know the binding. Where no mock is involved (nothing held, nothing assigned; no mock built in the session) main's
//! answer is kept.
//!
//! When a corpus bump pins the assumption, the bindings go with it (`Frame::direct_dotnet`, `RoutineFacts::dotnet_refs`).
//! Entry points: `Session::direct_dotnet_params` and `Session::mock_argument` (the call), `DotNetState::take_direct_params` (the callee's frame),
//! `assign_reference` (the assignment: `refuse_shared`, then `mock_param_assign`), `Session::shared_to_event` (an event raise),
//! `Session::mock_assigned_then_failed` (a failed call).

use crate::{Frame, Session, Signal};
use al_builtins::assumptions::{Assumption, assume};
use al_builtins::dotnet_sigs::MOCK_GRAPH_QUERY;
use al_builtins::value::{RtType, Value};
use al_ir as ir;

/// How a call bound a DotNet parameter passed by reference.
#[derive(Clone, Copy, PartialEq, Eq, Debug)]
pub(crate) enum Bound {
    /// By calls by name only, to a variable of the caller (the module header).
    Direct,
    /// A `MockGraphQuery` parameter whose variable the call, or a call before it, also handed to another parameter.
    Shared,
    /// Any other way.
    Other,
}

/// What `finish_call` leaves for the frame of the routine it calls: the routine (object, routine) and its parameters'
/// bindings.
pub(crate) type DirectParams = Option<((usize, usize), Vec<Bound>)>;

/// Whether a call hands `r` a DotNet variable by reference (`RoutineFacts::dotnet_refs`): only such a call works out the
/// bindings.
pub(crate) fn has_dotnet_ref_param(r: &ir::Routine) -> bool {
    (r.locals.iter().zip(&r.by_var).take(r.params)).any(|(l, by_var)| *by_var && matches!(l.ty, RtType::DotNet(_)))
}

/// Whether parameter `i` of `r` is a `MockGraphQuery` passed by reference (written with `var` or without).
pub(crate) fn is_mock_ref_param(program: &ir::Program, r: &ir::Routine, i: usize) -> bool {
    i < r.params
        && r.by_var.get(i) == Some(&true)
        && matches!(&r.locals[i].ty, RtType::DotNet(t) if program.dotnet_types[*t as usize].type_name == MOCK_GRAPH_QUERY)
}

/// The caller's variable behind an argument place. Every kind of `ir::Place` is decided once, in `variable_of`; what the
/// call does about each root is `Session::mock_argument`.
#[derive(Clone, PartialEq, Eq, Debug)]
pub(crate) enum Root {
    /// A local of the frame, or a parameter it got by value: no other routine names it.
    Local(usize),
    /// A parameter the frame got by reference that stands for no known global: the call that bound it decided its variable.
    Param(usize),
    /// A global of the frame's own instance, also for a parameter that stands for it (`Frame::aliases`).
    Global(usize),
    /// A global of the base object's instance, named in an extension.
    Base(usize),
    /// A protected global (slot `.1`) of extension `.0` of the same page.
    Ext(usize, usize),
    /// A protected global (object `.1`, slot `.2`) of the record whose variable has root `.0`.
    Rec(Box<Root>, usize, usize),
}

/// The variable that place `p` is or is part of, as frame `f` of routine `caller` knows it, the record place of a
/// `Root::Rec`, and whether `p` is only a part of the variable (an element, a field).
pub(crate) fn variable_of<'a>(
    p: &'a ir::Place,
    caller: &ir::Routine,
    f: &Frame,
) -> (Root, Option<&'a ir::Place>, bool) {
    root_of(p, &|slot| match crate::interp::own_alias_of_slot(f, slot) {
        Some(g) => Root::Global(g),
        None if slot < caller.params && caller.by_var.get(slot) == Some(&true) => Root::Param(slot),
        None => Root::Local(slot),
    })
}

/// `variable_of`, with the root of a local slot given by `local`. The one match over the kinds of `ir::Place`.
fn root_of<'a>(p: &'a ir::Place, local: &dyn Fn(usize) -> Root) -> (Root, Option<&'a ir::Place>, bool) {
    match p {
        ir::Place::Index(base, _) | ir::Place::Field(base, _) => {
            let (root, rec, _) = root_of(base, local);
            (root, rec, true)
        }
        ir::Place::RecGlobal(base, object, slot) => (
            Root::Rec(Box::new(root_of(base, local).0), *object, *slot),
            Some(base),
            false,
        ),
        ir::Place::Local(slot) => (local(*slot), None, false),
        ir::Place::Global(g) => (Root::Global(*g), None, false),
        ir::Place::BaseGlobal(g) => (Root::Base(*g), None, false),
        ir::Place::ExtGlobal(ext, g) => (Root::Ext(*ext, *g), None, false),
    }
}

/// Whether the call from frame `f` of routine `caller` hands the variable of argument `i` to another parameter too: the
/// two places have one root (`variable_of`). Two elements of one array count as one variable, whatever their indexes;
/// two protected variables of one record are two variables.
pub(crate) fn handed_twice(args: &[ir::Arg], i: usize, caller: &ir::Routine, f: &Frame) -> bool {
    let ir::Arg::Ref(p) = &args[i] else {
        return false;
    };
    let root = variable_of(p, caller, f).0;
    (args.iter().enumerate())
        .any(|(j, a)| j != i && matches!(a, ir::Arg::Ref(q) if variable_of(q, caller, f).0 == root))
}

/// The refusal of an element of an array the caller got by reference, handed to a mock parameter: the frame does not
/// know which variable the array is, so no watch can cover it.
const ARRAY_PARAM_ELEMENT: &str = "an element of an array parameter handed to a DotNet MockGraphQuery parameter (whether \
    the parameter and the caller's variable are one variable is not pinned)";

/// What a by-reference mock parameter is to the caller's variable behind its argument.
pub(crate) enum MockArgument {
    /// No routine but the caller names the variable (a local), or the call that bound the caller's parameter decided it:
    /// the parameter is a copy that the return writes back.
    Copy,
    /// Global `.1` of instance `.0`. `.2`: the argument is that whole global of the caller's own instance, which is one
    /// variable with a parameter of a procedure of the same instance (measured). Otherwise reaching the global by its
    /// name while the call runs is not measured.
    Global(std::rc::Rc<std::cell::RefCell<crate::Instance>>, usize, bool),
}

impl Session {
    /// Before a call of `callee` from frame `f`, once a mock object exists: refused when an element of an array the caller
    /// got by reference goes to a by-reference `MockGraphQuery` parameter (`ARRAY_PARAM_ELEMENT`).
    pub(crate) fn refuse_array_param_element(
        &self,
        callee: (usize, usize),
        args: &[ir::Arg],
        f: &Frame,
    ) -> Result<(), Signal> {
        if self.dotnet.mocks_made == 0 {
            return Ok(());
        }
        let program = &self.engine.program;
        let r = &program.objects[callee.0].routines[callee.1];
        let caller = &program.objects[f.object].routines[f.routine];
        let refused = (args.iter().enumerate()).any(|(i, a)| {
            matches!(a, ir::Arg::Ref(p) if is_mock_ref_param(program, r, i)
                && matches!(variable_of(p, caller, f), (Root::Param(_), _, true)))
        });
        match refused {
            true => Err(Signal::unsupported(ARRAY_PARAM_ELEMENT)),
            false => Ok(()),
        }
    }

    /// For argument place `p` of a by-reference `MockGraphQuery` parameter, in a call from frame `f`: the caller's variable
    /// the call watches. Every root kind is decided here. The argument was read just before, so its instance exists; one
    /// that does not resolve is not watched.
    pub(crate) fn mock_argument(&mut self, p: &ir::Place, f: &mut Frame) -> MockArgument {
        let engine = self.engine.clone();
        let caller = &engine.program.objects[f.object].routines[f.routine];
        let (root, rec, part) = variable_of(p, caller, f);
        let other = |instance: Result<_, Signal>, g| match instance {
            Ok(instance) => MockArgument::Global(instance, g, false),
            Err(_) => MockArgument::Copy,
        };
        match (root, rec) {
            // A local; a parameter (the call that bound it watches its variable; its element: `refuse_array_param_element`).
            (Root::Local(_) | Root::Param(_), _) => MockArgument::Copy,
            (Root::Global(g), _) => MockArgument::Global(f.instance.clone(), g, !part),
            (Root::Base(g), _) => other(self.base_instance(f), g),
            (Root::Ext(ext, g), _) => other(self.sibling_instance(f, ext), g),
            (Root::Rec(_, object, g), Some(base)) => other(self.record_instance(base, object, f), g),
            (Root::Rec(..), None) => MockArgument::Copy,
        }
    }
}

const SHARED: &str = "one variable handed to two parameters of a call, one of them a DotNet MockGraphQuery";

impl Session {
    /// For a call of `callee` from frame `f`: how each parameter is bound. A call through an interface binds nothing
    /// directly. An event's subscribers get no bindings (`dispatch.rs` calls them); `shared_to_event` covers them.
    pub(crate) fn direct_dotnet_params(&self, callee: (usize, usize), args: &[ir::Arg], f: &Frame) -> DirectParams {
        let by_name = !self.next_interface_call;
        let program = &self.engine.program;
        let r = &program.objects[callee.0].routines[callee.1];
        let caller = &program.objects[f.object].routines[f.routine];
        let of_caller = |slot: usize| f.direct_dotnet.get(slot).copied().unwrap_or(Bound::Other);
        let bound: Vec<Bound> = (args.iter().enumerate())
            .map(|(i, a)| match a {
                ir::Arg::Ref(ir::Place::Local(slot)) if *slot < caller.params && of_caller(*slot) == Bound::Shared => {
                    Bound::Shared
                }
                ir::Arg::Ref(_) if handed_twice(args, i, caller, f) => match is_mock_ref_param(program, r, i) {
                    true => Bound::Shared,
                    false => Bound::Other,
                },
                ir::Arg::Ref(ir::Place::Local(slot)) if by_name && *slot < caller.params => of_caller(*slot),
                ir::Arg::Ref(ir::Place::Global(_) | ir::Place::Local(_)) if by_name => Bound::Direct,
                _ => Bound::Other,
            })
            .collect();
        Some((callee, bound))
    }

    /// Whether the bindings left for a call hold a shared mock parameter: for the raise of an event, whose subscribers'
    /// frames do not know it (`DotNetState::shared_in_event` counts the running ones).
    pub(crate) fn shared_to_event(&self) -> bool {
        matches!(&self.dotnet.next_direct_params, Some((_, bound)) if bound.contains(&Bound::Shared))
    }

    /// After a call of a routine with a DotNet parameter by reference failed with an error: an assignment to a by-value mock
    /// parameter that ran during it (`since`: `DotNetState::mock_param_assigns` before the call) and stays in the caller's
    /// variable is assumed (corpus PR 2449, ByValue_AssignThenError_Kept).
    pub(crate) fn mock_assigned_then_failed(&self, since: u64) {
        if self.dotnet.mock_param_assigns != since {
            assume(Assumption::MockGraphQueryByValueParameter);
        }
    }
}

impl Session {
    /// The two assignments of an object reference that pass `refuse_shared` first: `ClientAssign` and `MockParamAssign`.
    pub(super) fn assign_reference(
        &mut self,
        op: &ir::DotNetOp,
        recv: Value,
        args: &[Value],
        places: &[Option<ir::Place>],
        f: &mut Frame,
    ) -> Result<Value, Signal> {
        refuse_shared(&recv, args, places, self.dotnet.shared_in_event > 0, f)?;
        match op {
            ir::DotNetOp::ClientAssign => self.run_on_client_assign(recv, args),
            _ => Ok(self.dotnet.mock_param_assign(recv, args, places, f)),
        }
    }
}

impl super::DotNetState {
    /// The bindings `direct_dotnet_params` left for the frame of `callee`; empty for any other frame (a subscriber, the
    /// routine of an interface call, a routine the platform calls).
    pub(crate) fn take_direct_params(&mut self, callee: (usize, usize)) -> Vec<Bound> {
        match self.next_direct_params.take() {
            Some((routine, bound)) if routine == callee => bound,
            _ => Vec::new(),
        }
    }

    /// `Target := recv` where `Target` is a by-value `MockGraphQuery` parameter: `places` names it, `args` holds its value.
    /// The caller's variable takes `recv`. Pinned for a directly bound parameter that holds nothing and is given an object;
    /// assumed otherwise.
    pub(super) fn mock_param_assign(
        &mut self,
        recv: Value,
        args: &[Value],
        places: &[Option<ir::Place>],
        f: &Frame,
    ) -> Value {
        self.mock_param_assigns += 1;
        let direct = bound_of(places, f) == Some(Bound::Direct);
        let pinned = direct && matches!(args.first(), Some(Value::Null)) && !matches!(recv, Value::Null);
        if !pinned {
            assume(Assumption::MockGraphQueryByValueParameter);
        }
        recv
    }
}

/// How the parameter that `places` names, the target of an assignment, is bound.
fn bound_of(places: &[Option<ir::Place>], f: &Frame) -> Option<Bound> {
    match places.first() {
        Some(Some(ir::Place::Local(slot))) => f.direct_dotnet.get(*slot).copied(),
        _ => None,
    }
}

/// Unsupported: `Target := recv` where `Target` (`places`, its value in `args`) is a shared mock parameter, or any
/// parameter given or holding a mock while an event that was handed a shared mock parameter runs (`in_event`). Which of the
/// two parameters the caller's variable follows is not measured. Nothing assigned to nothing keeps main's answer.
fn refuse_shared(
    recv: &Value,
    args: &[Value],
    places: &[Option<ir::Place>],
    in_event: bool,
    f: &Frame,
) -> Result<(), Signal> {
    let is_mock = |v: &Value| super::graph_mock::is_mock(v);
    let shared = match bound_of(places, f) {
        Some(Bound::Shared) => !matches!(recv, Value::Null) || !matches!(args.first(), Some(Value::Null) | None),
        _ => in_event && (is_mock(recv) || args.first().is_some_and(is_mock)),
    };
    match shared {
        true => Err(Signal::unsupported(format!("{SHARED}: an assignment to the parameter"))),
        false => Ok(()),
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    fn root(p: &ir::Place) -> Root {
        root_of(p, &Root::Local).0
    }

    fn rec_global(object: usize, slot: usize) -> ir::Place {
        ir::Place::RecGlobal(Box::new(ir::Place::Local(0)), object, slot)
    }

    /// Lowering refuses `Other.<protected var>` as an argument today, so no AL test reaches these roots.
    #[test]
    fn two_protected_variables_of_one_record_are_two_variables() {
        assert_ne!(root(&rec_global(7, 1)), root(&rec_global(7, 2)));
        assert_ne!(root(&rec_global(7, 1)), root(&rec_global(8, 1)));
        assert_eq!(root(&rec_global(7, 1)), root(&rec_global(7, 1)));
        assert_eq!(root(&rec_global(7, 1)), Root::Rec(Box::new(Root::Local(0)), 7, 1));
    }

    #[test]
    fn a_protected_variable_of_another_extension_keeps_extension_and_slot() {
        assert_ne!(root(&ir::Place::ExtGlobal(1, 3)), root(&ir::Place::ExtGlobal(2, 3)));
        assert_ne!(root(&ir::Place::ExtGlobal(1, 3)), root(&ir::Place::BaseGlobal(3)));
        assert_ne!(root(&ir::Place::BaseGlobal(3)), root(&ir::Place::Global(3)));
    }
}
