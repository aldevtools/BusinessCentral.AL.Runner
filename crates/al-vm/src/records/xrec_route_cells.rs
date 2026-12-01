//! The cells of record/validate/XRecTableProcRoutes.al that `cell_facts` in `running_call_xrec.rs` serves beyond the untouched record and the record
//! changed by assignments: what happened to the record since its Validate started (`RecordSince`), who called the outermost
//! Validate (`Callers`), what the outer trigger ran before a nest (`Nest`), which subscribers the event has (`Subscribers`),
//! and the table of the measured combinations (`measured_cell`).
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
/// of an integration event the trigger raises (`through_subscriber`).
#[derive(Clone, Copy, PartialEq, Eq)]
pub(super) enum CellChain {
    Straight,
    Subscriber(Subscribers),
}

/// The subscribers of the event on the subscriber chain (`subscribers_measured` in `running_call_xrec.rs`).
#[derive(Clone, Copy, PartialEq, Eq)]
pub(super) enum Subscribers {
    One,
    /// Two, a set assumption `xrec-table-proc-callers-subscribers` takes.
    Two,
    /// Two, the set of the routes cells with two subscribers (:763, :779, :798, :817; `routes_subscriber_set`): the event
    /// has two `var` parameters, the record and a record of another table (`OnModeElse2` :202-205); the reading subscriber
    /// declares both and receives the event first (a lower codeunit id in the same app); the other one (`XRR Other Subscriber`
    /// :365-372) declares only the record, is the one `local` routine of its codeunit and carries one attribute, this
    /// `EventSubscriber`; the event was raised once since the outermost Validate started.
    TwoMeasured,
}

/// What the outer Validate's trigger ran on the record, when the chain's trigger is a Validate the table's own code nested in
/// it (`outer_nest`).
#[derive(Clone, Copy, PartialEq, Eq)]
pub(super) enum Nest {
    /// Not nested: the chain's trigger is the outermost Validate's.
    None,
    /// Only the nest: the field "Item No." of `Caller_ReportRunFromTest_Nested` :726 and
    /// `Caller_IntegrationEventSubscriber_Nested` :746 (:97-108).
    Bare,
    /// `Init`, then the nest: the field "Planned No." of `Nested_InitThenTriggerAssigns_TwoSubscribers` :779 (:120-133).
    AfterInit,
    /// Any other sequence of record methods.
    Other,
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
    /// Fields changed after the OnBeforeValidateEvent returned, by no record method (`changed_after_before_event`).
    Changed,
    /// As `Changed`, besides one completed Validate a codeunit procedure ran (`validated_by_codeunit`).
    ValidatedByCodeunit(CodeunitValidate),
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

/// The measured combinations: whether a fact is only assumed by `xrec-table-proc-callers-subscribers`, and whether the
/// combination is one of the routes cells of record/validate/XRecTableProcRoutes.al (`straight_from_trigger` refuses those on a
/// table extension field). `None`: not measured.
pub(super) fn measured_cell(
    chain: CellChain,
    since: RecordSince,
    callers: Callers,
    nest: Nest,
) -> Option<(bool, bool)> {
    use Callers::*;
    use CellChain::{Straight, Subscriber};
    use CodeunitValidate::*;
    use RecordSince::*;
    use Subscribers::{One, TwoMeasured};
    match (chain, since, callers, nest) {
        // The cells of record/validate/XRecTableProcThroughSubscriber.al and XRecTableProcThroughCodeunit.al.
        (_, Untouched, Test, _) => Some((false, false)),
        (_, Untouched, Assumed | CodeunitProcedure, _) => Some((true, false)),
        // `Codeunit_TriggerAssigns_TableProc` :622, `IntegrationEvent_TriggerAssigns` :608 and their neighbors (one
        // subscriber), `IntegrationEvent_TriggerAssigns_TwoSubscribers` :763 (two).
        (Straight | Subscriber(One | TwoMeasured), Changed, Test, Nest::None) => Some((false, true)),
        (Straight, ValidatedByCodeunit(Plain), Test, Nest::None) => Some((false, true)),
        (Straight, ValidatedByCodeunit(InitThenNested), Test | CodeunitProcedure, Nest::None) => Some((false, true)),
        // `Nested_InitThenTriggerAssigns_TwoSubscribers` :779, `..._FromCodeunit` :798, `..._FromReport` :817.
        (Subscriber(TwoMeasured), Changed, Test | CodeunitProcedure | ReportProcedure, Nest::AfterInit) => {
            Some((false, true))
        }
        // `Caller_ReportRunFromTest_Nested` :726, `Caller_IntegrationEventSubscriber_Nested` :746.
        (Subscriber(One), Untouched, ReportProcedure | EventSubscriber, Nest::Bare) => Some((false, true)),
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
        if changed && !run.touched() {
            return Some(RecordSince::Changed);
        }
        if trigger == caller && chain == CellChain::Straight && changed {
            return self
                .validated_by_codeunit(run, trigger)
                .map(RecordSince::ValidatedByCodeunit);
        }
        None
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

    /// What the outermost Validate of the record, whose trigger runs in frame `caller`, ran on it from that trigger when the
    /// Validate `inner` is nested in it, each touch by equality: only the nest of `inner` (its `Record.Validate` with a value of
    /// the inner field, called from the frame below the inner trigger; `Bare`), or `Init` called by that trigger and then the
    /// nest (`AfterInit`). `Nest::None` when `inner` is the outermost Validate.
    pub(super) fn outer_nest(&self, inner: &ValidateRun, caller: usize) -> Nest {
        if inner.depth == caller {
            return Nest::None;
        }
        let handle = inner.handle;
        let Some(outer) = self
            .validate_sites
            .iter()
            .find(|v| v.handle == handle && v.depth == caller)
        else {
            return Nest::Other;
        };
        let at = |d: usize| (self.frames[d], self.call_stack[d].routine, self.call_stack[d].event);
        let init = Touch {
            op: Some(RecordOp::Init),
            depth: caller + 1,
            caller: Some(at(caller)),
            validate: None,
        };
        let inner_field = self.routine_at(inner.depth).1.field;
        let is_nest = |nest: &Touch| {
            inner.depth > caller + 1
                && Self::al_validate_of(nest, inner.depth, at(inner.depth - 1)).is_some_and(|f| Some(f) == inner_field)
        };
        match outer.touches.as_slice() {
            [nest] if is_nest(nest) => Nest::Bare,
            [i, nest] if *i == init && is_nest(nest) => Nest::AfterInit,
            _ => Nest::Other,
        }
    }

    /// Who called the outermost Validate of a record of `table`, whose trigger runs in frame `caller`, when it is one
    /// `measured_cell` knows.
    pub(super) fn validate_callers(&self, caller: usize, subscriber: bool, table: usize) -> Option<Callers> {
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
        if subscriber && self.report_procedure_caller(base, caller, table) {
            return Some(Callers::ReportProcedure);
        }
        (subscriber && self.event_subscriber_caller(base, caller, table)).then_some(Callers::EventSubscriber)
    }

    /// Whether `r` has one parameter, by `var`, a record of `table`: `InsertLine(var Line)` (:235), `OnLineRequested(var Line)`
    /// (:359, :430).
    fn one_var_record_of(r: &al_ir::Routine, table: usize) -> bool {
        Self::one_record_param_of(r, table) && r.by_var.first() == Some(&true)
    }

    /// Whether `r` calls `Record.Validate` and every `Record.Validate` and `Record.Validate` with a Variant it calls runs on its
    /// first parameter (`Line.Validate(..)` :240-242, :361): the outer Validate, which frame `r` calls, is of that record.
    fn validates_its_first_parameter(r: &al_ir::Routine) -> bool {
        use al_builtins::builtin_id::ids::{RECORD_VALIDATE_1, RECORD_VALIDATEVARIANT_1};
        let (mut validates, mut other) = (false, false);
        al_ir::types::for_each_expr_post(r.body.stmts(), &mut |e| {
            if let al_ir::Expr::Builtin { id, receiver, .. } = e {
                if *id == RECORD_VALIDATE_1 || *id == RECORD_VALIDATEVARIANT_1 {
                    let first = matches!(receiver.as_deref(), Some(al_ir::Arg::Ref(al_ir::Place::Local(0))));
                    validates |= first && *id == RECORD_VALIDATE_1;
                    other |= !first;
                }
            }
        });
        validates && !other
    }

    /// Whether the two subscribers `subscribers_measured` took, of the event that publisher `publisher` (object and routine)
    /// raised on the record at `handle`, are the set of the routes cells with two subscribers (:763, :779, :798, :817;
    /// `Subscribers::TwoMeasured`), each fact by equality:
    /// - the publisher has two parameters (`OnModeElse2(var Line; var Number: Record Integer)` :202-205;
    ///   `through_subscriber` checks their kinds);
    /// - the other subscriber declares only the record, and has the facts of `XRR Other Subscriber` (:365-372) that let it
    ///   run only through a raise of this publisher (`runs_only_as_this_subscriber`);
    /// - both are of one app, and the reading subscriber `reader` (object and routine) is of a codeunit with a lower id (97167
    ///   and 97171), so it receives each raise first (`event_targets` in dispatch.rs: ascending codeunit id inside one app);
    /// - AL code raised the publisher exactly once since the outermost Validate of the record started
    ///   (`ValidateRun::raises`): the cells raise it once (:89 in the Mode trigger, through `CopyFromItem` :158-166 in the
    ///   nest); with the other subscriber's facts above and the reader first, the other subscriber has not run before the
    ///   read.
    pub(super) fn routes_subscriber_set(
        &self,
        handle: usize,
        publisher: (usize, usize),
        reader: (usize, usize),
    ) -> bool {
        let objects = &self.engine.program.objects;
        let (table, routine) = publisher;
        let publisher = &objects[table].routines[routine];
        let subscribers = self.subscribers_of(table, publisher);
        let Some([a, b]) = subscribers.map(Vec::as_slice) else {
            return false;
        };
        let other = match ((a.object, a.routine) == reader, (b.object, b.routine) == reader) {
            (true, false) => b,
            (false, true) => a,
            _ => return false,
        };
        let (reader_o, other_o) = (&objects[reader.0], &objects[other.object]);
        let raises = self
            .validate_sites
            .iter()
            .find(|v| v.handle == handle)
            .map(|v| v.raises_of((table, routine)));
        publisher.params == 2
            && self.only_the_record(other, table)
            && Self::runs_only_as_this_subscriber(other_o, other.routine)
            && reader_o.app == other_o.app
            && reader_o.id.zip(other_o.id).is_some_and(|(r, o)| r < o)
            && raises == Some(1)
    }

    /// Whether routine `routine` of codeunit `o` can run only as the subscriber `subscribers_of` registered it for, each fact
    /// by equality with `XRR Other Subscriber` (:365-372): the codeunit declares exactly one routine (no sibling calls it),
    /// that routine is `local` and not `internal` (no other object calls it), and it carries exactly one attribute, an
    /// `EventSubscriber` (no second event runs it).
    fn runs_only_as_this_subscriber(o: &al_ir::Object, routine: usize) -> bool {
        let r = &o.routines[routine];
        o.kind == ObjKind::Codeunit
            && o.routines.len() == 1
            && (r.local, r.internal) == (true, false)
            && Self::one_event_subscriber_attribute(r)
    }

    /// Whether `r` carries exactly one attribute, an `EventSubscriber`.
    fn one_event_subscriber_attribute(r: &al_ir::Routine) -> bool {
        matches!(r.attributes.as_slice(), [a] if a.name.eq_ignore_ascii_case("EventSubscriber"))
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
        self.plain_codeunit(self.frames[d])
            && !Self::is_test_codeunit(o)
            && !self.call_stack[d].event
            && !self.iface_frames.contains(&d)
            && !r.is_trigger
            && r.attributes.is_empty()
    }

    /// The callers of `Caller_ReportRunFromTest_Nested` (:726) and `Nested_InitThenTriggerAssigns_TwoSubscribers_FromReport`
    /// (:817): the test procedure runs a report through `Run` on a report variable (`GetLines.Run()` :738, :831), whose
    /// dataitem of a record of `table` has an OnAfterGetRecord that calls a procedure of the report without attributes with
    /// that dataitem's record as its one `var` parameter (`InsertLine(LineItem)` :230), which validates that parameter (XRR
    /// Report :218-244).
    fn report_procedure_caller(&self, base: usize, caller: usize, table: usize) -> bool {
        use crate::state::ReportStart;
        if caller != base + 3 || !self.test_procedure_at(base) {
            return false;
        }
        let run = (self.report.run_by_variable, self.report.run_modal) == (true, false)
            && self.report.report_preview_pinned.last() == Some(&ReportStart::Run);
        let (report, get_record) = self.routine_at(base + 1);
        let (proc_o, proc) = self.routine_at(base + 2);
        let proc_routine = self.call_stack[base + 2].routine;
        let get_record_routine = self.call_stack[base + 1].routine;
        let item = report.report.as_ref().and_then(|r| {
            r.items
                .iter()
                .find(|i| i.on_after_get == Some(get_record_routine) && i.table == Some(table))
        });
        let Some(slot) = item.and_then(|i| i.slot) else {
            return false;
        };
        // Every call of the procedure in the trigger hands it the dataitem's record.
        let mut calls = (0, 0);
        al_ir::types::for_each_expr_post(get_record.body.stmts(), &mut |e| {
            if let al_ir::Expr::Call {
                object, routine, args, ..
            } = e
            {
                if *object == self.frames[base + 1] && *routine == proc_routine {
                    calls.0 += 1;
                    calls.1 += usize::from(
                        matches!(args.as_slice(), [al_ir::Arg::Ref(al_ir::Place::Global(g))] if *g == slot),
                    );
                }
            }
        });
        run && report.kind == ObjKind::Report
            && !self.call_stack[base + 1].event
            && get_record.is_trigger
            && get_record.name.eq_ignore_ascii_case("OnAfterGetRecord")
            && calls.0 >= 1
            && calls.0 == calls.1
            && self.frames[base + 2] == self.frames[base + 1]
            && proc_o.kind == ObjKind::Report
            && !self.call_stack[base + 2].event
            && !proc.is_trigger
            && proc.attributes.is_empty()
            && Self::one_var_record_of(proc, table)
            && Self::validates_its_first_parameter(proc)
    }

    /// The callers of `Caller_IntegrationEventSubscriber_Nested` (:746): the test procedure calls a procedure of a codeunit
    /// (`plain_codeunit_procedure_at`) that raises an `[IntegrationEvent(false, false)]` of its own codeunit with one `var`
    /// parameter, a record of `table`; the event has one subscriber, of a codeunit neither bound manually nor SingleInstance,
    /// carrying only `[EventSubscriber]`, with that one `var` parameter, which it validates (XRR Helper `RequestLine` :424-432,
    /// XRR Subscriber `OnLineRequested` :358-362).
    fn event_subscriber_caller(&self, base: usize, caller: usize, table: usize) -> bool {
        if caller != base + 4 || !self.test_procedure_at(base) || !self.plain_codeunit_procedure_at(base + 1) {
            return false;
        }
        let (publisher_o, publisher) = (self.frames[base + 2], self.routine_at(base + 2).1);
        let (sub_o, sub) = (self.frames[base + 3], self.routine_at(base + 3).1);
        let subscribers = self.subscribers_of(publisher_o, publisher).map_or(0, Vec::len);
        publisher_o == self.frames[base + 1]
            && self.call_stack[base + 2].event
            && Self::integration_event_measured(publisher)
            && Self::one_var_record_of(publisher, table)
            && subscribers == 1
            && self.plain_codeunit(sub_o)
            && !self.engine.object_facts[sub_o].manual_subscriber
            && !self.call_stack[base + 3].event
            && Self::one_event_subscriber_attribute(sub)
            && Self::one_var_record_of(sub, table)
            && Self::validates_its_first_parameter(sub)
    }
}

#[cfg(test)]
mod tests {
    use super::Callers::*;
    use super::CellChain::{Straight, Subscriber};
    use super::CodeunitValidate::*;
    use super::RecordSince::*;
    use super::Subscribers::{One, Two, TwoMeasured};
    use super::{Nest, measured_cell};

    /// The combinations main served keep their answer: the untouched record from test code (pinned) or from the assumed callers,
    /// the record changed by assignments from test code with one subscriber (record/validate/XRecTableProcRoutes.al).
    #[test]
    fn main_combinations_keep_their_answer() {
        for chain in [Straight, Subscriber(One), Subscriber(Two)] {
            for nest in [Nest::None, Nest::Bare, Nest::AfterInit, Nest::Other] {
                assert_eq!(measured_cell(chain, Untouched, Test, nest), Some((false, false)));
                assert_eq!(measured_cell(chain, Untouched, Assumed, nest), Some((true, false)));
                assert_eq!(
                    measured_cell(chain, Untouched, CodeunitProcedure, nest),
                    Some((true, false))
                );
            }
            assert_eq!(measured_cell(chain, Changed, Assumed, Nest::None), None);
            assert_eq!(measured_cell(chain, Changed, CodeunitProcedure, Nest::None), None);
        }
        for chain in [Straight, Subscriber(One)] {
            assert_eq!(measured_cell(chain, Changed, Test, Nest::None), Some((false, true)));
        }
    }

    /// The ten cells of record/validate/XRecTableProcRoutes.al main refused (the routes rows of `measured_cell`).
    #[test]
    fn the_measured_cells_run_through_the_routes_entry() {
        let routes = Some((false, true));
        let two = Subscriber(TwoMeasured);
        assert_eq!(
            measured_cell(Straight, ValidatedByCodeunit(Plain), Test, Nest::None),
            routes
        );
        for callers in [Test, CodeunitProcedure] {
            assert_eq!(
                measured_cell(Straight, ValidatedByCodeunit(InitThenNested), callers, Nest::None),
                routes
            );
        }
        assert_eq!(measured_cell(two, Changed, Test, Nest::None), routes);
        for callers in [Test, CodeunitProcedure, ReportProcedure] {
            assert_eq!(measured_cell(two, Changed, callers, Nest::AfterInit), routes);
        }
        for callers in [ReportProcedure, EventSubscriber] {
            assert_eq!(measured_cell(Subscriber(One), Untouched, callers, Nest::Bare), routes);
        }
    }

    /// The combinations no cell measured stay refused.
    #[test]
    fn unmeasured_combinations_refuse() {
        let two = Subscriber(TwoMeasured);
        let one = Subscriber(One);
        assert_eq!(
            measured_cell(Straight, ValidatedByCodeunit(Plain), CodeunitProcedure, Nest::None),
            None
        );
        assert_eq!(
            measured_cell(Straight, ValidatedByCodeunit(Plain), Assumed, Nest::None),
            None
        );
        assert_eq!(
            measured_cell(Straight, ValidatedByCodeunit(InitThenNested), Assumed, Nest::None),
            None
        );
        assert_eq!(measured_cell(one, ValidatedByCodeunit(Plain), Test, Nest::None), None);
        // Two subscribers outside the routes cells' set.
        assert_eq!(measured_cell(Subscriber(Two), Changed, Test, Nest::None), None);
        assert_eq!(measured_cell(Subscriber(Two), Changed, Test, Nest::AfterInit), None);
        // A changed record under a nest other than Init then the nest, or with one subscriber.
        for nest in [Nest::Bare, Nest::Other] {
            assert_eq!(measured_cell(two, Changed, Test, nest), None);
        }
        assert_eq!(measured_cell(Straight, Changed, Test, Nest::AfterInit), None);
        assert_eq!(measured_cell(one, Changed, Test, Nest::AfterInit), None);
        assert_eq!(measured_cell(two, Changed, Assumed, Nest::AfterInit), None);
        assert_eq!(measured_cell(two, Changed, EventSubscriber, Nest::AfterInit), None);
        // The report and event subscriber callers: only the bare nest, one subscriber, the record untouched.
        for nest in [Nest::None, Nest::AfterInit, Nest::Other] {
            assert_eq!(measured_cell(one, Untouched, ReportProcedure, nest), None);
            assert_eq!(measured_cell(one, Untouched, EventSubscriber, nest), None);
        }
        assert_eq!(measured_cell(two, Untouched, ReportProcedure, Nest::Bare), None);
        assert_eq!(
            measured_cell(Subscriber(Two), Untouched, EventSubscriber, Nest::Bare),
            None
        );
        assert_eq!(measured_cell(Straight, Untouched, ReportProcedure, Nest::Bare), None);
        assert_eq!(measured_cell(one, Changed, ReportProcedure, Nest::None), None);
    }
}
