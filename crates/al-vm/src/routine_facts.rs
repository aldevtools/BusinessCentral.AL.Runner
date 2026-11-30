//! What a call of a routine asks of the routine's declaration (attributes, publisher, `var` parameter kinds, side code),
//! worked out once per object when the engine first calls one of its routines. Entry: `Engine::routine_facts`.

use crate::{Engine, errorcollect, sequence_start, transactions, var_decimal_field};
use al_builtins::value::RtType;
use al_ir as ir;

/// What a call of a routine asks of the routine's declaration, answered once when the engine is built instead of by
/// scanning the attributes and the publisher table on every call.
#[derive(Clone, Copy, Default)]
pub(crate) struct RoutineFacts {
    /// The routine is an event publisher: a call raises the event (`dispatch.rs`).
    pub publisher: bool,
    /// `[TryFunction]`.
    pub is_try: bool,
    /// `[CommitBehavior(...)]`, when the routine declares one that is understood.
    pub commit_behavior: Option<transactions::CommitBehavior>,
    /// `[ErrorBehavior(ErrorBehavior::Collect)]`.
    pub collects: bool,
    /// An attribute is declared that the runtime does not understand (`CommitBehavior` other than Ignore and Error,
    /// `ErrorBehavior` other than Collect, or more than one of either): the call takes the slow path, which reports it.
    pub odd_attributes: bool,
    /// A call hands the routine the declared lengths of its `var` Text and Code arguments (`ir::Routine::reads_var_max_len`;
    /// never for a publisher, whose subscribers would see them).
    pub var_lens: bool,
    /// A `var` Option parameter declared with members, of a routine that is no publisher: a call hands it whether its argument
    /// is a variable the probes measure handing on to a publisher (`var_option::option_hops_of`, `Frame::option_hops`).
    pub option_hops: bool,
    /// A `var` Option parameter declared without members (`var_option::option_carried_of`, `Frame::option_carried`).
    pub option_carries: bool,
    /// A `var` Codeunit parameter, of a routine that is no publisher (`Frame::var_codeunits`).
    pub var_codeunits: bool,
    /// A `var` Decimal parameter of a routine that is no trigger (`var_decimal_field::may_bind_decimal_fields`,
    /// `Frame::decimal_fields`).
    pub var_decimals: bool,
    /// A trigger, event subscriber, handler or page routine (`sequence_start::SideCode`).
    pub side: sequence_start::SideCode,
    /// A routine of an app whose code the runner runs between the tests in the cells (`sequence_start::runner_app`).
    pub runner_app: bool,
}

fn routine_facts(r: &ir::Routine, kind: ir::ObjKind, publisher: bool, runner_app: bool) -> RoutineFacts {
    let mut f = RoutineFacts {
        publisher,
        side: sequence_start::SideCode::of(r, kind),
        runner_app,
        ..Default::default()
    };
    let mut commits = 0;
    let mut collects = 0;
    for a in &r.attributes {
        if a.name.eq_ignore_ascii_case("TryFunction") {
            f.is_try = true;
        } else if a.name.eq_ignore_ascii_case("CommitBehavior") {
            commits += 1;
            f.commit_behavior = transactions::CommitBehavior::from_attribute(&a.text);
            f.odd_attributes |= f.commit_behavior.is_none();
        } else if a.name.eq_ignore_ascii_case("ErrorBehavior") {
            collects += 1;
            f.collects = errorcollect::declares_collect(std::slice::from_ref(a)).unwrap_or(false);
            f.odd_attributes |= !f.collects;
        }
    }
    f.odd_attributes |= commits > 1 || collects > 1;
    f.var_lens = r.reads_var_max_len && !publisher;
    f.var_codeunits = !publisher
        && (r.locals.iter().zip(&r.by_var).take(r.params)).any(|(l, v)| *v && matches!(l.ty, RtType::Codeunit(_)));
    f.var_decimals = var_decimal_field::may_bind_decimal_fields(r);
    f.option_hops = !publisher && crate::var_option::has_var_option_param(r, false);
    f.option_carries = crate::var_option::has_var_option_param(r, true);
    f
}

impl Engine {
    /// What a call of routine `routine` of object `object` needs to know about it, worked out for all routines of the
    /// object the first time one of them is asked about (the call makes the object anyway).
    #[inline]
    pub(crate) fn routine_facts(&self, object: usize, routine: usize) -> RoutineFacts {
        match self.facts[object].get() {
            Some(facts) => facts[routine],
            None => self.object_routine_facts(object)[routine],
        }
    }

    #[cold]
    fn object_routine_facts(&self, object: usize) -> &[RoutineFacts] {
        self.facts[object].get_or_init(|| {
            let o = &self.program.objects[object];
            let runner_app = (self.program.apps.get(o.app as usize)).is_some_and(sequence_start::runner_app);
            (o.routines.iter().enumerate())
                .map(|(r, routine)| {
                    routine_facts(
                        routine,
                        o.kind,
                        self.events.publishers.contains_key(&(object, r)),
                        runner_app,
                    )
                })
                .collect()
        })
    }
}
