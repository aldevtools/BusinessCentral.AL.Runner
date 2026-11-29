//! The cells of record/validate/XRecTableProcRoutes.al (corpus PR 1583, merged, not pinned yet; assumption
//! `xrec-table-proc-routes`) that `cell_facts` in `running_call_xrec.rs` serves beyond the untouched record and the record
//! changed by assignments: what happened to the record since its Validate started (`RecordSince`), who called the outermost
//! Validate (`Callers`), and the table of the measured combinations (`measured_cell`).
//!
//! What the cells show: a Validate of another field that a codeunit runs gets its own xRec (the record as it is then), and
//! after it returns the table procedure reads the outer trigger's xRec again; a Validate the table's own code nests shares
//! the outer one, also after an `Init` in the outer trigger. The runner keeps the outer trigger's xRec in its instance's
//! slot while the inner Validate runs (`enter_record`, `leave_record`), so the procedure reads it; each sequence of record
//! methods is still served only as measured, every fact by equality (`ValidateRun::touches`).

use super::nested_validate::{Touch, ValidateRun, ValidateSite};
use crate::Session;
use al_builtins::record_op::RecordOp;
use al_ir::ObjKind;

/// The chain `cell_facts` checks: the codeunit procedure the field trigger calls (`straight_from_trigger`), or the subscriber
/// of an integration event the trigger raises, with one or two subscribers (`through_subscriber`).
#[derive(Clone, Copy, PartialEq, Eq)]
pub(super) enum CellChain {
    Straight,
    Subscriber { two: bool },
}

/// The record methods of a completed Validate a codeunit procedure ran on the record before it called the table procedure
/// (`validated_by_codeunit`).
#[derive(Clone, Copy, PartialEq, Eq)]
pub(super) enum CodeunitValidate {
    /// One Validate of another field whose trigger runs no record method on the record (`Codeunit_ValidatesOtherField_TableProc`
    /// :664, `Codeunit_TriggerAssigns_ValidatesOtherField_ThroughOwnProc` :678).
    Plain,
    /// One Validate of another field whose trigger runs `Init`, then a Validate of a third field, on its Rec
    /// (`Codeunit_TriggerAssigns_ValidatesHeavyField_ThroughOwnProc` :839, `..._FromCodeunit` :855; the field Heavy :134-150).
    InitThenNested,
}

/// What happened to the record since the Validate whose trigger runs at the chain's trigger frame started.
#[derive(Clone, Copy, PartialEq, Eq)]
pub(super) enum RecordSince {
    /// No record method, no builtin field write, the same fields (`untouched_since`).
    Untouched,
    /// Fields changed after the OnBeforeValidateEvent returned, by no record method (`changed_after_before_event`), the
    /// Validate being the outermost one.
    Changed,
    /// As `Changed`, besides one completed Validate a codeunit procedure ran (`validated_by_codeunit`).
    ValidatedByCodeunit(CodeunitValidate),
    /// The nested Validate's fields changed as in `Changed`, the outer trigger having run `Init` and then the nest
    /// (`Nested_InitThenTriggerAssigns_TwoSubscribers` :779, the field "Planned No." :120-133).
    NestedChanged,
}

/// Who called the outermost Validate.
#[derive(Clone, Copy, PartialEq, Eq)]
pub(super) enum Callers {
    /// A test codeunit's own procedures (`only_test_codeunit_frames`).
    Test,
    /// The test procedure calling one procedure of another codeunit (`codeunit_procedure_caller`); also one of `Assumed`.
    CodeunitProcedure,
    /// The callers `callers_assumed` lists (assumption `xrec-table-proc-callers-subscribers`).
    Assumed,
    /// A report run from the test procedure, its OnAfterGetRecord calling a procedure of the report (`report_procedure_caller`).
    ReportProcedure,
    /// The subscriber of an integration event a codeunit procedure the test procedure called raises
    /// (`event_subscriber_caller`).
    EventSubscriber,
}

/// The measured combinations: whether a fact is only assumed by `xrec-table-proc-callers-subscribers`, and whether by
/// `xrec-table-proc-routes`. `nested`: the chain's trigger is a Validate nested in the outermost one. `None`: not measured.
pub(super) fn measured_cell(
    chain: CellChain,
    since: RecordSince,
    callers: Callers,
    nested: bool,
) -> Option<(bool, bool)> {
    use Callers::*;
    use CellChain::{Straight, Subscriber};
    use CodeunitValidate::*;
    use RecordSince::*;
    match (chain, since, callers) {
        // The cells of record/validate/XRecTableProcThroughSubscriber.al and XRecTableProcThroughCodeunit.al.
        (_, Untouched, Test) => Some((false, false)),
        (_, Untouched, Assumed | CodeunitProcedure) => Some((true, false)),
        // `Codeunit_TriggerAssigns_TableProc` :622, `IntegrationEvent_TriggerAssigns` :608 and their neighbors (one
        // subscriber), `IntegrationEvent_TriggerAssigns_TwoSubscribers` :763 (two).
        (_, Changed, Test) => Some((false, true)),
        (Straight, ValidatedByCodeunit(Plain), Test) => Some((false, true)),
        (Straight, ValidatedByCodeunit(InitThenNested), Test | CodeunitProcedure) => Some((false, true)),
        // `Nested_InitThenTriggerAssigns_TwoSubscribers` :779, `..._FromCodeunit` :798, `..._FromReport` :817.
        (Subscriber { two: true }, NestedChanged, Test | CodeunitProcedure | ReportProcedure) => Some((false, true)),
        // `Caller_ReportRunFromTest_Nested` :726, `Caller_IntegrationEventSubscriber_Nested` :746.
        (Subscriber { two: false }, Untouched, ReportProcedure | EventSubscriber) if nested => Some((false, true)),
        _ => None,
    }
}

impl Session {
    /// What happened to `rc` since the Validate `run` (its trigger in frame `trigger`) started, when it is one `measured_cell`
    /// knows; the outermost Validate's trigger runs in frame `caller`.
    pub(super) fn record_since(
        &self,
        run: &ValidateRun,
        rc: &crate::records::Rec,
        trigger: usize,
        caller: usize,
        chain: CellChain,
    ) -> Option<RecordSince> {
        if self.untouched_since(run, rc) {
            return Some(RecordSince::Untouched);
        }
        let changed = self.changed_by_measured_writers(run, rc);
        if trigger == caller {
            if changed && !run.touched() {
                return Some(RecordSince::Changed);
            }
            if chain == CellChain::Straight && changed {
                return self
                    .validated_by_codeunit(run, trigger)
                    .map(RecordSince::ValidatedByCodeunit);
            }
            return None;
        }
        let nested = matches!(chain, CellChain::Subscriber { .. }) && changed && !run.touched();
        (nested && self.outer_ran_init_then_nest(run, caller)).then_some(RecordSince::NestedChanged)
    }

    /// The Validate the codeunit procedure in the innermost frame ran on the record, when the touches of the outermost Validate
    /// `run` (its trigger in frame `trigger`, a field OnValidate of the table) are one of the measured sequences, each touch by
    /// equality: a `Record.Validate` with a value, of a field that is not the outer one, called by that codeunit procedure
    /// (XRR Helper :388-407); for `InitThenNested` then `Init` and a `Record.Validate` with a value of a third field, both called
    /// by the inner field's own OnValidate trigger (:144-147).
    fn validated_by_codeunit(&self, run: &ValidateRun, trigger: usize) -> Option<CodeunitValidate> {
        let c = self.frames.len().checked_sub(1)?;
        let table = self.frames[trigger];
        let outer_field = self.routine_at(trigger).1.field?;
        let codeunit = (self.frames[c], self.call_stack[c].routine, false);
        let (first, rest) = run.touches.split_first()?;
        let inner_field = Self::al_validate_of(first, c + 1, codeunit)?;
        if inner_field == outer_field {
            return None;
        }
        match rest {
            [] => Some(CodeunitValidate::Plain),
            [init, nested] => {
                let trigger_of_inner = init.caller?;
                let (o, routine, event) = trigger_of_inner;
                let r = &self.engine.program.objects[o].routines[routine];
                let inner_trigger = o == table
                    && !event
                    && r.is_trigger
                    && r.field == Some(inner_field)
                    && r.name.eq_ignore_ascii_case("OnValidate");
                let init_ok = *init
                    == Touch {
                        op: Some(RecordOp::Init),
                        depth: c + 2,
                        caller: Some(trigger_of_inner),
                        validate: None,
                    };
                let third = Self::al_validate_of(nested, c + 2, trigger_of_inner)?;
                (inner_trigger && init_ok && third != inner_field && third != outer_field)
                    .then_some(CodeunitValidate::InitThenNested)
            }
            _ => None,
        }
    }

    /// The field of `touch` when it is a `Record.Validate` from AL code with a value, called at `depth` by `caller`.
    fn al_validate_of(touch: &Touch, depth: usize, caller: (usize, usize, bool)) -> Option<usize> {
        let (field, site, with_value) = touch.validate?;
        let measured = touch.op == Some(RecordOp::Validate)
            && touch.depth == depth
            && touch.caller == Some(caller)
            && site == Some(ValidateSite::AlRecordValidate)
            && with_value;
        measured.then_some(field)
    }

    /// Whether the outermost Validate of the record, whose trigger runs in frame `caller`, ran exactly `Init` from that trigger
    /// and then the nest of `inner` (its `Record.Validate` with a value, called from the frame below the inner trigger):
    /// the field "Planned No." of `Nested_InitThenTriggerAssigns_TwoSubscribers` (:120-133, :158-166).
    fn outer_ran_init_then_nest(&self, inner: &ValidateRun, caller: usize) -> bool {
        let handle = inner.handle;
        let Some(outer) = self
            .validate_sites
            .iter()
            .find(|v| v.handle == handle && v.depth == caller)
        else {
            return false;
        };
        let at = |d: usize| (self.frames[d], self.call_stack[d].routine, self.call_stack[d].event);
        let init = Touch {
            op: Some(RecordOp::Init),
            depth: caller + 1,
            caller: Some(at(caller)),
            validate: None,
        };
        let inner_field = self.routine_at(inner.depth).1.field;
        match outer.touches.as_slice() {
            [i, nest] => {
                *i == init
                    && inner.depth > caller + 1
                    && Self::al_validate_of(nest, inner.depth, at(inner.depth - 1))
                        .is_some_and(|f| Some(f) == inner_field)
            }
            _ => false,
        }
    }

    /// Who called the outermost Validate, whose trigger runs in frame `caller`, when it is one `measured_cell` knows.
    pub(super) fn validate_callers(&self, caller: usize, subscriber: bool) -> Option<Callers> {
        if self.only_test_codeunit_frames(0, self.frames.len() - caller) {
            return Some(Callers::Test);
        }
        let base = self.test_frame_base();
        if caller <= base || caller > self.frames.len() || self.call_stack.len() != self.frames.len() {
            return None;
        }
        if self.callers_assumed(caller, subscriber) {
            let codeunit =
                caller == base + 2 && self.test_procedure_at(base) && self.plain_codeunit_procedure_at(base + 1);
            return Some(if codeunit {
                Callers::CodeunitProcedure
            } else {
                Callers::Assumed
            });
        }
        if subscriber && self.report_procedure_caller(base, caller) {
            return Some(Callers::ReportProcedure);
        }
        (subscriber && self.event_subscriber_caller(base, caller)).then_some(Callers::EventSubscriber)
    }

    /// Whether frame `d` runs a test procedure whose one attribute is `[Test]`, of a test codeunit, called directly.
    fn test_procedure_at(&self, d: usize) -> bool {
        let (o, r) = self.routine_at(d);
        Self::is_test_codeunit(o)
            && !self.call_stack[d].event
            && !r.is_trigger
            && matches!(r.attributes.as_slice(), [a] if a.name.eq_ignore_ascii_case("Test") && a.args.is_empty())
    }

    /// Whether frame `d` runs a procedure without attributes, no trigger, of a codeunit that is neither a test codeunit nor
    /// SingleInstance, called directly (not as an event, not through an interface): XRR Helper's `ValidateMode`,
    /// `ValidatePlanned` and `RequestLine` (:409-427).
    fn plain_codeunit_procedure_at(&self, d: usize) -> bool {
        let (o, r) = self.routine_at(d);
        o.kind == ObjKind::Codeunit
            && !Self::is_test_codeunit(o)
            && !self.engine.object_facts[self.frames[d]].single_instance
            && !self.call_stack[d].event
            && !self.iface_frames.contains(&d)
            && !r.is_trigger
            && r.attributes.is_empty()
    }

    /// The callers of `Caller_ReportRunFromTest_Nested` (:726) and `Nested_InitThenTriggerAssigns_TwoSubscribers_FromReport`
    /// (:817): the test procedure runs a report (`Run`), whose dataitem's OnAfterGetRecord calls a procedure of the report
    /// without attributes, which validates (XRR Report :218-244).
    fn report_procedure_caller(&self, base: usize, caller: usize) -> bool {
        if caller != base + 3 || !self.test_procedure_at(base) {
            return false;
        }
        let (report, get_record) = self.routine_at(base + 1);
        let (proc_o, proc) = self.routine_at(base + 2);
        report.kind == ObjKind::Report
            && !self.call_stack[base + 1].event
            && get_record.is_trigger
            && get_record.name.eq_ignore_ascii_case("OnAfterGetRecord")
            && self.frames[base + 2] == self.frames[base + 1]
            && proc_o.kind == ObjKind::Report
            && !self.call_stack[base + 2].event
            && !proc.is_trigger
            && proc.attributes.is_empty()
    }

    /// The callers of `Caller_IntegrationEventSubscriber_Nested` (:746): the test procedure calls a procedure of a codeunit
    /// (`plain_codeunit_procedure_at`) that raises an `[IntegrationEvent(false, false)]` of its own codeunit, whose subscriber,
    /// of a codeunit neither bound manually nor SingleInstance and carrying only `[EventSubscriber]`, validates (XRR Helper
    /// `RequestLine` :424-432, XRR Subscriber `OnLineRequested` :358-362).
    fn event_subscriber_caller(&self, base: usize, caller: usize) -> bool {
        if caller != base + 4 || !self.test_procedure_at(base) || !self.plain_codeunit_procedure_at(base + 1) {
            return false;
        }
        let (publisher_o, publisher) = (self.frames[base + 2], self.routine_at(base + 2).1);
        let (sub_o, sub) = (self.frames[base + 3], self.routine_at(base + 3).1);
        let facts = &self.engine.object_facts[sub_o];
        publisher_o == self.frames[base + 1]
            && self.call_stack[base + 2].event
            && Self::integration_event_measured(publisher)
            && self.engine.program.objects[sub_o].kind == ObjKind::Codeunit
            && !facts.manual_subscriber
            && !facts.single_instance
            && !self.call_stack[base + 3].event
            && matches!(sub.attributes.as_slice(), [a] if a.name.eq_ignore_ascii_case("EventSubscriber"))
    }
}

#[cfg(test)]
mod tests {
    use super::Callers::*;
    use super::CellChain::{Straight, Subscriber};
    use super::CodeunitValidate::*;
    use super::RecordSince::*;
    use super::measured_cell;

    /// The combinations main served keep their answer: the untouched record from test code (pinned) or from the assumed callers,
    /// the record changed by assignments from test code (`xrec-table-proc-routes`).
    #[test]
    fn main_combinations_keep_their_answer() {
        for chain in [Straight, Subscriber { two: false }] {
            assert_eq!(measured_cell(chain, Untouched, Test, false), Some((false, false)));
            assert_eq!(measured_cell(chain, Untouched, Assumed, false), Some((true, false)));
            assert_eq!(
                measured_cell(chain, Untouched, CodeunitProcedure, true),
                Some((true, false))
            );
            assert_eq!(measured_cell(chain, Changed, Test, false), Some((false, true)));
            assert_eq!(measured_cell(chain, Changed, Assumed, false), None);
            assert_eq!(measured_cell(chain, Changed, CodeunitProcedure, false), None);
        }
    }

    /// The ten cells of record/validate/XRecTableProcRoutes.al main refused, each through `xrec-table-proc-routes` only.
    #[test]
    fn the_measured_cells_run_through_the_routes_entry() {
        let routes = Some((false, true));
        let two = Subscriber { two: true };
        let one = Subscriber { two: false };
        assert_eq!(measured_cell(Straight, ValidatedByCodeunit(Plain), Test, false), routes);
        assert_eq!(
            measured_cell(Straight, ValidatedByCodeunit(InitThenNested), Test, false),
            routes
        );
        assert_eq!(
            measured_cell(Straight, ValidatedByCodeunit(InitThenNested), CodeunitProcedure, false),
            routes
        );
        assert_eq!(measured_cell(two, Changed, Test, false), routes);
        for callers in [Test, CodeunitProcedure, ReportProcedure] {
            assert_eq!(measured_cell(two, NestedChanged, callers, true), routes);
        }
        for callers in [ReportProcedure, EventSubscriber] {
            assert_eq!(measured_cell(one, Untouched, callers, true), routes);
        }
    }

    /// The combinations no cell measured stay refused.
    #[test]
    fn unmeasured_combinations_refuse() {
        let two = Subscriber { two: true };
        let one = Subscriber { two: false };
        assert_eq!(
            measured_cell(Straight, ValidatedByCodeunit(Plain), CodeunitProcedure, false),
            None
        );
        assert_eq!(
            measured_cell(Straight, ValidatedByCodeunit(Plain), Assumed, false),
            None
        );
        assert_eq!(
            measured_cell(Straight, ValidatedByCodeunit(InitThenNested), Assumed, false),
            None
        );
        assert_eq!(measured_cell(one, ValidatedByCodeunit(Plain), Test, false), None);
        assert_eq!(measured_cell(Straight, NestedChanged, Test, true), None);
        assert_eq!(measured_cell(one, NestedChanged, Test, true), None);
        assert_eq!(measured_cell(two, NestedChanged, Assumed, true), None);
        assert_eq!(measured_cell(two, NestedChanged, EventSubscriber, true), None);
        assert_eq!(measured_cell(one, Untouched, ReportProcedure, false), None);
        assert_eq!(measured_cell(one, Untouched, EventSubscriber, false), None);
        assert_eq!(measured_cell(two, Untouched, ReportProcedure, true), None);
        assert_eq!(measured_cell(Straight, Untouched, ReportProcedure, true), None);
        assert_eq!(measured_cell(one, Changed, ReportProcedure, false), None);
    }
}
