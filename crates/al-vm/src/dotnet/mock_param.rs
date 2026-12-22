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
//! A variable handed to two parameters of one call is not bound directly either.
//!
//! A by-reference mock parameter goes back to the caller only when it no longer holds the object it was bound with
//! (`settle_mock_params`). The callee may change that variable by another way meanwhile (a global by its name, a second
//! parameter), and the old value must not overwrite it (same PR, ByValue_GlobalAssigned_ParamFollows).
//! When the parameter and that variable were both assigned during the call, their order is not kept: the call refuses.
//!
//! When a corpus bump pins the assumption, the bindings go with it (`Frame::direct_dotnet`, `RoutineFacts::dotnet_refs`).
//! Entry points: `Session::direct_dotnet_params` (the call), `DotNetState::take_direct_params` (the callee's frame),
//! `mock_param_assign` (the assignment), `bound_mocks` and `Session::settle_mock_params` (the return).

use crate::{Frame, Session, Signal};
use al_builtins::assumptions::{Assumption, assume};
use al_builtins::dotnet_sigs::MOCK_GRAPH_QUERY;
use al_builtins::value::{RtType, Value};
use al_ir as ir;
use std::rc::Rc;

/// What `finish_call` leaves for the frame of the routine it calls: the routine (object, routine) and, per parameter, whether
/// it is bound directly.
pub(crate) type DirectParams = Option<((usize, usize), Vec<bool>)>;

/// Whether a call hands `r` a DotNet variable by reference (`RoutineFacts::dotnet_refs`): only such a call works out the
/// bindings.
pub(crate) fn has_dotnet_ref_param(r: &ir::Routine) -> bool {
    (r.locals.iter().zip(&r.by_var).take(r.params)).any(|(l, by_var)| *by_var && matches!(l.ty, RtType::DotNet(_)))
}

/// The value each by-reference `MockGraphQuery` parameter of `r` is bound with, by argument index.
pub(crate) fn bound_mocks(program: &ir::Program, r: &ir::Routine, values: &[Value]) -> Vec<(usize, Value)> {
    let is_mock = |ty: &RtType| match ty {
        RtType::DotNet(i) => program.dotnet_types[*i as usize].type_name == MOCK_GRAPH_QUERY,
        _ => false,
    };
    (r.locals.iter().zip(&r.by_var).zip(values).take(r.params).enumerate())
        .filter(|(_, ((l, by_var), _))| **by_var && is_mock(&l.ty))
        .map(|(i, (_, v))| (i, v.clone()))
        .collect()
}

const BOTH_ASSIGNED: &str = "a MockGraphQuery parameter and the variable it stands for were both assigned during the call: \
                             the order of the two assignments is not kept";

/// The same object, or nothing both times.
fn still_holds(now: &Value, was: &Value) -> bool {
    match (now, was) {
        (Value::Null, Value::Null) => true,
        (Value::DotNet(a), Value::DotNet(b)) => Rc::ptr_eq(a, b),
        _ => false,
    }
}

impl Session {
    /// Before a call's final values go back: a mock parameter that still holds what it was bound with is added to `kept`, so
    /// the caller's variable stays as it is. The assumption is marked when that variable no longer holds the bound object,
    /// and when an error (`failed`) leaves a parameter changed (corpus PR 2449, ByValue_AssignThenError_Kept).
    ///
    /// Unsupported: a changed parameter whose variable also took another value, by its name or through a second parameter.
    pub(crate) fn settle_mock_params(
        &mut self,
        bound: &[(usize, Value)],
        args: &[ir::Arg],
        finals: &[Value],
        failed: bool,
        kept: &mut Vec<usize>,
        f: &mut Frame,
    ) -> Result<(), Signal> {
        for (i, was) in bound {
            let Some(now) = finals.get(*i) else { continue };
            if !still_holds(now, was) {
                let by_name = matches!(args.get(*i), Some(ir::Arg::Ref(p))
                    if !self.read(p, f).is_ok_and(|caller| still_holds(&caller, was) || still_holds(&caller, now)));
                let by_parameter = bound.iter().any(|(j, was_j)| {
                    args.get(*j) == args.get(*i)
                        && finals
                            .get(*j)
                            .is_some_and(|other| !still_holds(other, was_j) && !still_holds(other, now))
                });
                if by_name || by_parameter {
                    return Err(Signal::unsupported(BOTH_ASSIGNED.to_string()));
                }
                if failed {
                    assume(Assumption::MockGraphQueryByValueParameter);
                }
                continue;
            }
            kept.push(*i);
            if let Some(ir::Arg::Ref(p)) = args.get(*i)
                && !self.read(p, f).is_ok_and(|caller| still_holds(&caller, was))
            {
                assume(Assumption::MockGraphQueryByValueParameter);
            }
        }
        Ok(())
    }

    /// For a call by name of `callee` from frame `f`: per parameter, whether it is bound directly (see the module header).
    /// `None` for a call through an interface. An event raise never comes here: `dispatch.rs` calls the subscribers.
    pub(crate) fn direct_dotnet_params(&self, callee: (usize, usize), args: &[ir::Arg], f: &Frame) -> DirectParams {
        if self.next_interface_call {
            return None;
        }
        let caller_params = self.engine.program.objects[f.object].routines[f.routine].params;
        let twice = |p: &ir::Place| args.iter().filter(|a| matches!(a, ir::Arg::Ref(q) if q == p)).count() > 1;
        let direct = args
            .iter()
            .map(|a| match a {
                ir::Arg::Ref(p) if twice(p) => false,
                ir::Arg::Ref(ir::Place::Global(_)) => true,
                ir::Arg::Ref(ir::Place::Local(slot)) if *slot < caller_params => {
                    f.direct_dotnet.get(*slot) == Some(&true)
                }
                ir::Arg::Ref(ir::Place::Local(_)) => true,
                _ => false,
            })
            .collect();
        Some((callee, direct))
    }
}

impl super::DotNetState {
    /// The bindings `direct_dotnet_params` left for the frame of `callee`; empty for any other frame (a subscriber, the
    /// routine of an interface call, a routine the platform calls).
    pub(crate) fn take_direct_params(&mut self, callee: (usize, usize)) -> Vec<bool> {
        match self.next_direct_params.take() {
            Some((routine, direct)) if routine == callee => direct,
            _ => Vec::new(),
        }
    }
}

/// `Target := recv` where `Target` is a by-value `MockGraphQuery` parameter: `places` names it, `args` holds its value. The
/// caller's variable takes `recv`. Pinned for a directly bound parameter that holds nothing and is given an object;
/// assumed otherwise.
pub(super) fn mock_param_assign(recv: Value, args: &[Value], places: &[Option<ir::Place>], f: &Frame) -> Value {
    let direct =
        matches!(places.first(), Some(Some(ir::Place::Local(slot))) if f.direct_dotnet.get(*slot) == Some(&true));
    let pinned = direct && matches!(args.first(), Some(Value::Null)) && !matches!(recv, Value::Null);
    if !pinned {
        assume(Assumption::MockGraphQueryByValueParameter);
    }
    recv
}
