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
//! When a corpus bump pins the assumption, the bindings go with it (`Frame::direct_dotnet`, `RoutineFacts::dotnet_refs`).
//! Entry points: `Session::direct_dotnet_params` (the call), `DotNetState::take_direct_params` (the callee's frame),
//! `mock_param_assign` (the assignment).

use crate::{Frame, Session};
use al_builtins::assumptions::{Assumption, assume};
use al_builtins::value::{RtType, Value};
use al_ir as ir;

/// What `finish_call` leaves for the frame of the routine it calls: the routine (object, routine) and, per parameter, whether
/// it is bound directly.
pub(crate) type DirectParams = Option<((usize, usize), Vec<bool>)>;

/// Whether a call hands `r` a DotNet variable by reference (`RoutineFacts::dotnet_refs`): only such a call works out the
/// bindings.
pub(crate) fn has_dotnet_ref_param(r: &ir::Routine) -> bool {
    (r.locals.iter().zip(&r.by_var).take(r.params)).any(|(l, by_var)| *by_var && matches!(l.ty, RtType::DotNet(_)))
}

impl Session {
    /// For a call by name of `callee` from frame `f`: per parameter, whether it is bound directly (see the module header).
    /// `None` for a call through an interface. An event raise never comes here: `dispatch.rs` calls the subscribers.
    pub(crate) fn direct_dotnet_params(&self, callee: (usize, usize), args: &[ir::Arg], f: &Frame) -> DirectParams {
        if self.next_interface_call {
            return None;
        }
        let caller_params = self.engine.program.objects[f.object].routines[f.routine].params;
        let direct = args
            .iter()
            .map(|a| match a {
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
/// caller's variable takes `recv`. Pinned for a directly bound parameter that holds nothing; assumed otherwise.
pub(super) fn mock_param_assign(recv: Value, args: &[Value], places: &[Option<ir::Place>], f: &Frame) -> Value {
    let direct =
        matches!(places.first(), Some(Some(ir::Place::Local(slot))) if f.direct_dotnet.get(*slot) == Some(&true));
    let pinned = direct && matches!(args.first(), Some(Value::Null));
    if !pinned {
        assume(Assumption::MockGraphQueryByValueParameter);
    }
    recv
}
