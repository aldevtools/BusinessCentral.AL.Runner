//! Event dispatch: publisher calls reach subscribers; manual subscriptions
//! are bound to codeunit instances (`BindSubscription`).
//!
//! Semantics, with the corpus tests that pin them:
//! - Subscriber parameters are matched to the publisher's by name; a
//!   subscriber may declare any subset (corpus:"Test Codeunit Evt SenderPos":
//!   a trailing parameter may be omitted), and with `IncludeSender` the
//!   one parameter that matches no publisher parameter is the sender, at any
//!   position (same file, SenderFirst/Middle/Last).
//! - `var` parameters write back to the publisher (codeunits/TestEventContracts.al:12,
//!   record/TestTableEventByRefMutation.al:23).
//! - An error in a subscriber reaches the publisher's caller
//!   (corpus:"Test Event Underscore Name", UnderscoredEvent_SubscriberError_Propagates).
//! - A `Manual` subscriber fires only on instances bound by `BindSubscription`
//!   (corpus:"Test Event Manual Binding", Contracts 1-3), once per bound
//!   instance (Contract 7), on the bound instance itself (Contract 2). A
//!   binding lasts until `UnbindSubscription` or until the last reference to
//!   the instance is gone (corpus:"Test Event Manual Binding" Contract 10,
//!   corpus:"Test Manual Bind By Value"); a `SingleInstance` codeunit is its
//!   session-wide instance, so it is never gone.
//! - Isolated events: each subscriber is its own transaction when nothing is
//!   pending (corpus:"Test Isolated Event Sub Error").
//!
//! Event dispatch: publishers run their subscribers; EventCall; isolated events. Entry points:
//! `publish`, `raise`, `event_targets`, `has_listeners`, `subscription`.

use crate::Session;
use al_builtins::describe::Describe;
use al_builtins::native::{AlError, Signal, unsupported};
use al_builtins::ops;
use al_builtins::value::{Instance, RtType, Value};
use std::cell::RefCell;
use std::rc::{Rc, Weak};

type Inst = Rc<RefCell<Instance>>;

/// An event being raised: which one, and what the publisher offers its subscribers.
pub(crate) struct EventCall<'a> {
    /// The object subscribers name (the base table for events of a table extension).
    pub object: usize,
    /// Lower-case event name.
    pub event: &'a str,
    /// Filters field events by field name.
    pub element: Option<&'a str>,
    pub isolated: bool,
    /// The publisher's parameter names, matching `args` of `raise`.
    pub names: &'a [String],
    /// The publishing instance, for `IncludeSender` events.
    pub sender: Option<Value>,
}

/// The Record arguments an event publisher takes by value (not a Variant's, which is copied once, at the raise). Business
/// Central copies such an argument anew for each subscriber, from the record the publisher's caller holds at that moment:
/// what an earlier subscriber changed in that record, through a `var` parameter, a global or the sender, is in the copy the
/// next one gets. The argument is a variable: any other one, such as the record a function returns, is a value of its own and
/// is copied once, at the raise (`tests/neighbors/by-value-record-copy`, test `Pair_FunctionResult`).
#[derive(Default)]
pub(crate) struct EventCopies {
    /// The arguments that are variables, by position (`CallSite::record_variables`).
    variables: Vec<usize>,
    /// The parameter, the caller's record and the loaded fields of the first subscriber's copy as handed to it (`None`
    /// before that copy).
    sources: Vec<(usize, crate::records::Rec, Option<al_builtins::value::LoadState>)>,
    /// The publisher is one `blob_transfer::measured_publisher` names.
    blob_publisher: bool,
}

impl EventCopies {
    /// The state of a publisher call whose by-value Record arguments at `variables` are variables.
    pub(crate) fn of_call(variables: &[u16]) -> EventCopies {
        EventCopies {
            variables: variables.iter().map(|&i| usize::from(i)).collect(),
            ..Default::default()
        }
    }

    pub(crate) fn is_empty(&self) -> bool {
        self.variables.is_empty() && self.sources.is_empty()
    }

    /// Puts a copy for the next subscriber into `args`: the row the caller's record holds now, with the view of the first copy
    /// (`keep_first_view`). A copy whose field values are not the ones the subscriber before
    /// got rests on `by-value-record-copy`; one with other loaded fields than the first copy only does so where they are
    /// read (`LoadState::loaded_otherwise`).
    fn renew(&mut self, session: &mut Session, args: &mut [Value]) {
        for (i, source, first_load) in &mut self.sources {
            let copy = session.record_by_value_unmeasured(source);
            crate::blob_transfer::publisher_copy(self.blob_publisher, source, &copy);
            if let Value::Record(now) = &copy {
                let mut now = now.borrow_mut();
                match (&*first_load, &args[*i]) {
                    (Some(first), Value::Record(before)) => {
                        let before = before.borrow();
                        crate::records::keep_first_view(&before, &mut now);
                        if !Session::same_stored_images(&before.fields, &now.fields) {
                            al_builtins::assumptions::assume(al_builtins::assumptions::Assumption::ByValueRecordCopy);
                        }
                        // The copy without the assumption holds the first copy's loaded fields as they were without it.
                        now.load.loaded_otherwise =
                            first.loaded_otherwise || !crate::partial::same_loaded_fields(first, &now.load);
                    }
                    _ => *first_load = Some(now.load.clone()),
                }
            }
            args[*i] = copy;
        }
    }
}

/// The manual bindings as a check read them ([`Session::bound_at`]).
#[derive(Clone, Copy, PartialEq, Eq, Debug)]
pub(crate) struct BoundAt(u64);

/// One manual subscription: a codeunit instance whose manual subscribers receive events.
pub(crate) struct Binding {
    pub instance: Weak<RefCell<Instance>>,
    /// Bound by `BindSubscription` with no subscriber running: the only bindings whose manual subscribers take a carried
    /// Option's origin (`var_option::carried::manual_takes_carried`).
    pub outside_subscriber: bool,
    /// Where `BindSubscription` made it ([`BoundIn`]); `None` for a binding copied into another session.
    pub bound_in: Option<BoundIn>,
}

/// The call whose `BindSubscription` made a [`Binding`] (read by the posting preview's call path,
/// `Session::preview_subscriber`).
#[derive(Clone, Copy)]
pub(crate) struct BoundIn {
    /// Its index in `Session::call_stack`.
    pub frame: usize,
    /// Its serial (`CallFrame::serial`): a later call at the same index has another one.
    pub serial: u64,
    /// The statement was the first of the routine and bound a new declared local
    /// (`Session::binds_new_declared_local`).
    pub new_declared_local: bool,
}

/// The error of a failed `BindSubscription` statement, code `EventBinding`.
fn binding_error(id: u32, why: &str) -> Signal {
    Signal::Error(Box::new(AlError {
        message: format!("The binding of codeunit {id} was unsuccessful. {why}"),
        code: "EventBinding".into(),
        call_stack: String::new(),
        ..Default::default()
    }))
}

impl Session {
    /// Runs a publisher routine: no body, only its subscribers. Returns the
    /// parameters as the subscribers left them (for `var` write-back).
    pub(crate) fn publish(
        &mut self,
        object: usize,
        routine: usize,
        instance: Inst,
        args: Vec<Value>,
    ) -> Result<(Value, Vec<Value>), Signal> {
        let origins = std::mem::take(&mut self.events.var_origins);
        let lens = std::mem::take(&mut self.events.publisher_var_lens);
        let bound_fields = std::mem::take(&mut self.events.next_bound_fields);
        let engine = self.engine.clone();
        let p = &engine.events.publishers[&(object, routine)];
        // The origin marks reach the subscribers only under the event contract of OptionVarMembersBatch.al (corpus PR 1569):
        // a codeunit's `IntegrationEvent(true, false)`, not isolated, and only from a variable with members (`RunBatch`; no
        // cell raises it with a memberless one) (`var_option::carried::option_carried_of`).
        let carried = std::mem::take(&mut self.events.publisher_option_carried);
        let carried = if p.kind == crate::events::EventKind::Integration
            && p.include_sender
            && !p.global_var_access
            && !p.isolated
            && engine.program.objects[object].kind == al_ir::ObjKind::Codeunit
        {
            carried
        } else {
            Vec::new()
        };
        self.note_event(p.object, &p.event, None);
        if !self.validate_sites.is_empty() {
            self.note_raise_under_validate(object, routine);
        }
        let r = &engine.program.objects[object].routines[routine];
        let blob_publisher = crate::blob_transfer::measured_publisher(engine.program.objects[object].kind, r);
        let mut values = Vec::with_capacity(r.params);
        let mut item_row = false;
        let mut by_value_copies = std::mem::take(&mut self.events.by_value_copies);
        by_value_copies.blob_publisher = blob_publisher.is_some();
        for (i, a) in args.into_iter().enumerate().take(r.params) {
            values.push(match (a, r.by_var.get(i).copied().unwrap_or(false)) {
                (Value::Record(rc), false) => {
                    item_row |= self.item_row_handed(&rc);
                    let variant = matches!(r.locals.get(i).map(|l| &l.ty), Some(RtType::Variant));
                    if !variant && by_value_copies.variables.contains(&i) {
                        // Copied before each subscriber, not here.
                        by_value_copies.sources.push((i, rc.clone(), None));
                        values.push(Value::Record(rc));
                        continue;
                    }
                    let copy = if variant {
                        self.record_into_variant(&rc)
                    } else {
                        self.record_by_value_unmeasured(&rc)
                    };
                    crate::blob_transfer::publisher_copy(blob_publisher.is_some(), &rc, &copy);
                    if variant {
                        crate::consistent_marks::page_view_into_variant(&rc, &copy);
                    }
                    copy
                }
                // A Notification handed by value to an event is the caller's own notification: a subscriber's SetData and Message
                // reach the publisher's caller (corpus:"LT NBV Tests"/Event_ByValueArgument_SubscriberChanges).
                (a @ Value::Library(al_builtins::library_kind::LibraryKind::Notification, _), false) => a,
                // An unknown event argument a subscriber passes on to its own event stays unknown (see `call_inner`).
                (a @ Value::Unknown(_), false) => a,
                // A Variant holding a RecordRef for a Record parameter, as for a procedure (`record_ref_into_record_param`).
                (Value::Library(name, h), false)
                    if name.eq_ignore_ascii_case("RecordRef") && matches!(r.locals[i].ty, RtType::Record(..)) =>
                {
                    let RtType::Record(table, _) = &r.locals[i].ty else {
                        unreachable!()
                    };
                    self.record_ref_into_record_param(&h, *table)?
                }
                // A `var` Option parameter with another member list than the value (`var_option`).
                (a, true) if let Some(v) = crate::var_option::var_binding(&a, &r.locals[i].ty, false) => v?,
                (a, _) => ops::convert(a, &r.locals[i].ty)?,
            });
        }
        let mut sender_refused = None;
        let sender = if p.include_sender {
            let o = &engine.program.objects[object];
            match (o.kind, o.rec_slot) {
                // The sender of a reportextension's event is the report variable the extension belongs to: the subscriber
                // calls the report's procedures and the extension's, and sees the state the caller set before the raise
                // (corpus:"LT RS Report Extension Sender"/Sender_IsTheRaisingReportVariable, Sender_TwoReportVariables, Sender_FreshReportVariable).
                (al_ir::ObjKind::ReportExtension, _) => {
                    match instance.borrow().base.as_ref().and_then(std::rc::Weak::upgrade) {
                        Some(base) => Some(Value::Codeunit(base)),
                        None => {
                            sender_refused = Some(format!(
                                "{}: IncludeSender on a reportextension that runs without its report (not pinned)",
                                r.name
                            ));
                            None
                        }
                    }
                }
                // The sender of a page extension's event is the page instance the extension runs on, as a `Page` variable: the
                // subscriber calls base and extension procedures through it, which read that instance's live Rec and variables
                // (corpus:"LT PES Page Extension Sender"/Card_SubscriberSeesSender, Card_HeldSender_CallsWhileOpen, Card_TwoPagesTwoSenders,
                // List_SenderPerRow, Document_HeaderAndLinesSenders).
                (al_ir::ObjKind::PageExtension, _) => {
                    let base = instance.borrow().base.as_ref().and_then(std::rc::Weak::upgrade);
                    let sender = base.and_then(|base| {
                        let bo = &engine.program.objects[base.borrow().object as usize];
                        let slot = bo.globals.iter().position(|g| g.name == "CurrPage")?;
                        let v = base.borrow().globals[slot].clone();
                        Some(v)
                    });
                    if sender.is_none() {
                        sender_refused = Some(format!(
                            "{}: IncludeSender on a pageextension that runs without its page (not pinned)",
                            r.name
                        ));
                    }
                    sender
                }
                (al_ir::ObjKind::Codeunit, _) => Some(Value::Codeunit(instance)),
                // The sender of a page's event is the page (a `Page` variable), not its Rec: Item Tracking Lines
                // publishes with IncludeSender and Asm. Item Tracking Mgt. takes `var sender: Page "Item Tracking
                // Lines"`. Pinned by corpus:"LT PgSender Tests"/PageEvent_FromOpenPage_SenderIsTheOpenedPage, PageEvent_FromPageVariable_SenderIsTheVariable.
                (al_ir::ObjKind::Page, _) => match o.globals.iter().position(|g| g.name == "CurrPage") {
                    Some(slot) => Some(instance.borrow().globals[slot].clone()),
                    None => return unsupported(format!("{}: IncludeSender on a page without CurrPage", r.name)),
                },
                // The sender of a report's event is the running report, as a Report variable: the subscriber calls the
                // report's procedures and sees its state (corpus:"LT P84 RptSnd Tests").
                (al_ir::ObjKind::Report, _) => Some(Value::Codeunit(instance)),
                (_, Some(slot)) => Some(instance.borrow().globals[slot].clone()),
                _ => return unsupported(format!("{}: IncludeSender on a {}", r.name, o.kind)),
            }
        } else {
            None
        };
        let names: Vec<String> = r.locals[..r.params].iter().map(|s| s.name.clone()).collect();
        let call = EventCall {
            object: p.object,
            event: &p.event,
            element: None,
            isolated: p.isolated,
            names: &names,
            sender,
        };
        // The publisher's event frame stands below its subscribers' (corpus
        // corpus:"Probe Session Callstack"/CharAt).
        self.frames.push(object);
        self.call_stack.push(crate::CallFrame {
            event: true,
            subscriber: false,
            routine,
            pos: al_ir::NO_POS,
            instance: std::ptr::null(),
            serial: self.calls_made,
        });
        self.profile_enter(object, routine, true);
        self.events.publish_frame = true;
        self.events.by_value_copies = by_value_copies;
        self.events.blob_publisher = blob_publisher;
        let raise_args = std::mem::take(&mut self.events.raise_args);
        self.events.by_value_publisher = Some((object, routine, raise_args, item_row));
        self.events.sender_refused = sender_refused;
        self.events.var_origins = origins;
        self.events.publisher_var_lens = lens;
        self.events.publisher_option_carried = carried;
        self.events.publisher_bound_fields = self.publisher_bound_fields(bound_fields, p);
        let raised = self.raise(&call, &mut values);
        self.events.publisher_option_carried.clear();
        self.events.sender_refused = None;
        self.events.publish_frame = false;
        self.profile_leave();
        let top = self.call_stack.pop();
        self.frames.pop();
        if let Err(e) = raised {
            // What earlier subscribers wrote back is what the publisher's caller sees.
            let mut e = e;
            if let (Signal::Error(err), Some(top)) = (&mut e, top) {
                self.add_frame(err, object, top);
            }
            if matches!(e, Signal::Error(_)) {
                self.error_finals = Some(values);
            }
            return Err(e);
        }
        Ok((Value::Null, values))
    }

    /// Delivers the event to its subscribers. `var` parameters of subscribers are written
    /// back into `args`. Isolated events: see below.
    pub(crate) fn raise(&mut self, ev: &EventCall, args: &mut [Value]) -> Result<(), Signal> {
        let from_publisher = std::mem::take(&mut self.events.publish_frame);
        // A table event (OnAfterInsertEvent and the others the platform raises) puts no frame of its own
        // between the subscriber and the code that raised it (corpus:"Probe Callstack Sources":
        // Callstack_FromTablePageReportAndExtensionCode, `table event`); page events and Global Triggers are
        // not measured, except these page events, whose subscriber stands right above the code that raised them as well
        // (corpus:"LT P128 PE Tests"/P128_Callstack_PagePlatformEvents, corpus:"LT P129 CS Events"/P129_Callstack_IntegrationEventOfATableAndOfAPage,
        // corpus:"LT P135 CS Tests Page"/P135_Callstack_PagePlatformEvents).
        let pinned_page_event = matches!(
            ev.event,
            "onopenpageevent"
                | "onclosepageevent"
                | "onaftergetrecordevent"
                | "onaftergetcurrrecordevent"
                | "onaftervalidateevent"
                | "onbeforeactionevent"
                | "onafteractionevent"
        );
        let unpinned = !from_publisher
            && self.engine.program.objects.get(ev.object).is_none_or(|o| {
                !(o.is_kind(al_ir::ObjKind::Table) || (o.is_kind(al_ir::ObjKind::Page) && pinned_page_event))
            });
        if unpinned {
            self.events.unpinned_event_depth += 1;
        }
        let shown = self.events.captions_shown.len();
        let r = self.raise_to_subscribers(ev, from_publisher, args);
        self.events.captions_shown.truncate(shown);
        if unpinned {
            self.events.unpinned_event_depth -= 1;
        }
        r
    }

    /// Stores what a subscriber left in its `var` parameters (`finals`, those `keeps` names: the value and the one the
    /// argument holds) into the publisher arguments they take (`params`: position per parameter, `None` for one passed by
    /// value) and, when the argument is a global (`origins`), into the global.
    fn take_back(
        &mut self,
        finals: &[Value],
        params: impl Iterator<Item = Option<usize>>,
        keeps: impl Fn(&Value, &Value) -> bool,
        (captions, origins): (&crate::var_option::Captions, &[Option<(Inst, usize)>]),
        args: &mut [Value],
    ) {
        for (v, j) in finals.iter().zip(params) {
            let Some(j) = j.filter(|j| keeps(v, &args[*j])) else {
                continue;
            };
            if let Value::Library(al_builtins::library_kind::LibraryKind::RecordRef, h) = v {
                self.variant_refs.note_passed_back(h, self.call_stack.len());
            }
            args[j] = crate::var_option::without_captions(captions, j, v, &args[j]);
            if let Some(Some((inst, g))) = origins.get(j) {
                self.marked_wrote(inst);
                self.single_wrote(inst, *g);
                inst.borrow_mut().globals[*g] = args[j].clone();
                self.single_written(inst, *g);
                self.receiver.synced(inst, *g, &args[j]);
            }
        }
    }

    /// [`Self::take_back`] of the subscriber that raised an error (`caught_errors::subscriber_write_kept`).
    fn take_back_after_error(
        &mut self,
        params: impl Iterator<Item = Option<usize>>,
        marks: (&crate::var_option::Captions, &[Option<(Inst, usize)>]),
        args: &mut [Value],
    ) {
        let finals = self.error_finals.take().unwrap_or_default();
        self.take_back(
            &finals,
            params,
            crate::caught_errors::subscriber_write_kept,
            marks,
            args,
        );
    }

    fn raise_to_subscribers(&mut self, ev: &EventCall, from_publisher: bool, args: &mut [Value]) -> Result<(), Signal> {
        let EventCall {
            object,
            event,
            element,
            isolated,
            names,
            sender,
        } = ev;
        let (object, event, element, isolated) = (*object, *event, *element, *isolated);
        let engine = self.engine.clone();
        let sender_refused = self.events.sender_refused.take();
        let blob_publisher = std::mem::take(&mut self.events.blob_publisher);
        let by_value_publisher = self.events.by_value_publisher.take();
        let by_value_publisher = self.event_publisher(by_value_publisher);
        let mut by_value_copies = std::mem::take(&mut self.events.by_value_copies);
        let origins = std::mem::take(&mut self.events.var_origins);
        // The declared lengths of the publisher's `var` Text and Code arguments: a subscriber's `var` parameter reports the
        // length of the publisher's argument (text/text-methods/MaxStrLen.Codeunit.al:172-201,
        // PYC_MaxStrLen_EventSubscriberVarParameter: `direct raise field text100` = 100, `subscriber via var param text30` =
        // 30). An event the platform raises has none: MaxStrLen refuses there when it runs.
        let lens = std::mem::take(&mut self.events.publisher_var_lens);
        let captions = std::mem::take(&mut self.events.publisher_captions);
        self.show_captions(&captions, args);
        let carried = std::mem::take(&mut self.events.publisher_option_carried);
        let bound_fields = std::mem::take(&mut self.events.publisher_bound_fields);
        // The publisher's global a `var` argument names is the variable itself while the event runs: whoever changes it (a subscriber
        // through its parameter, or through the sender) changes what the next subscriber receives and what the publisher's caller sees.
        let refresh = |args: &mut [Value]| {
            for (j, o) in origins.iter().enumerate() {
                if let (Some((inst, g)), Some(a)) = (o, args.get_mut(j)) {
                    *a = inst.borrow().globals[*g].clone();
                }
            }
        };
        // Manual instances that unbound themselves while one of their own subscriber methods ran in this raise.
        let mut self_unbound: Vec<Inst> = Vec::new();
        refresh(args);
        let targets = self.event_targets(object, event, element)?;
        let subscribers = targets.len();
        // The bound instances the raise reaches, per manual subscriber codeunit, as it begins (`manual_takes_carried`).
        let bound_at_raise: Vec<Inst> = if carried.is_empty() {
            Vec::new()
        } else {
            targets
                .iter()
                .filter(|(s, _)| s.manual)
                .map(|(_, i)| i.clone())
                .collect()
        };
        for (s, inst) in targets {
            // A manual instance unbound since the raise began. One that unbound itself in an earlier method of this raise
            // is not called again (events/ProbeEventSubscriberOrder.al:253
            // ManualSubscriber_UnbindsItselfInFirstMethod_SecondMethodInSameRaise); one another subscriber unbound is not pinned.
            if s.manual && !self.is_bound(&inst) {
                if self_unbound.iter().any(|i| Rc::ptr_eq(i, &inst)) {
                    continue;
                }
                return unsupported(format!(
                    "event {event}: a manual subscriber instance of {} was unbound by another subscriber during the raise (not pinned)",
                    engine.program.objects[s.object].name
                ));
            }
            if s.manual && !self.is_login_binding(&inst) {
                self.marked_manual_ran();
            }
            refresh(args);
            by_value_copies.renew(self, args);
            let r = &engine.program.objects[s.object].routines[s.routine];
            let mut map: Vec<Option<usize>> = Vec::with_capacity(r.params);
            let mut sender_taken = false;
            for slot in &r.locals[..r.params] {
                if let Some(j) = names.iter().position(|n| n.eq_ignore_ascii_case(&slot.name)) {
                    map.push(Some(j));
                } else if sender.is_some() && !sender_taken {
                    sender_taken = true;
                    map.push(None);
                } else if let Some(why) = &sender_refused {
                    return unsupported(why.clone());
                } else {
                    return unsupported(format!(
                        "subscriber {}.{}: parameter `{}` matches no parameter of event `{event}`",
                        engine.program.objects[s.object].name, r.name, slot.name
                    ));
                }
            }
            let call_args: Vec<Value> = map
                .iter()
                .zip(&r.locals)
                .map(|(m, l)| match m {
                    Some(j) => crate::var_option::with_captions(&captions, *j, &args[*j], &l.ty),
                    None => sender.clone().expect("sender checked"),
                })
                .collect();
            // An Isolated event runs each subscriber in its own transaction: with nothing pending
            // in the caller's, a subscriber's error is swallowed and only its writes are rolled
            // back; with a write pending the event is not isolated and the error propagates
            // (corpus:"Test Isolated Event Sub Error"). The swallowed error becomes the last
            // error, and a subscriber that succeeds has its writes committed (corpus
            // record/TestTableEventSequenceContracts.al:IsolatedEvent_SubscriberError_BecomesTheLastError_...).
            *self
                .events
                .event_stats
                .calls
                .borrow_mut()
                .entry((s.object, s.routine))
                .or_insert(0) += 1;
            let isolate = isolated && !self.store.has_uncommitted();
            let before = isolate.then(|| self.isolated_subscriber_save());
            let phase = self.tx.phase;
            // A `var` argument that is a global of the publisher is the same variable as the subscriber's parameter.
            self.events.next_aliases = map
                .iter()
                .enumerate()
                .filter_map(|(i, m)| match (m, r.by_var[i]) {
                    (Some(j), true) => origins.get(*j).and_then(Clone::clone).map(|(inst, g)| (i, inst, g)),
                    _ => None,
                })
                .collect();
            if engine.routine_facts(s.object, s.routine).var_lens {
                if object == crate::events::CAPTION_CLASS {
                    al_builtins::assumptions::assume(al_builtins::assumptions::Assumption::CaptionClassEventVarLength);
                }
                self.events.next_var_lens = map
                    .iter()
                    .map(|m| m.and_then(|j| lens.get(j).copied().flatten()))
                    .collect();
            }
            // A subscriber of a codeunit takes the publisher's origin marks (`var_option::option_carried_of`): a static one, or a
            // manual one under the measured binding (`manual_takes_carried`).
            if engine.routine_facts(s.object, s.routine).option_carries
                && engine.program.objects[s.object].kind == al_ir::ObjKind::Codeunit
                && (!s.manual || self.manual_takes_carried(&inst, &bound_at_raise))
            {
                self.events.next_option_carried = map
                    .iter()
                    .map(|m| match m.and_then(|j| carried.get(j).copied()) {
                        Some(crate::var_option::Carried::Members) => crate::var_option::Carried::Raised,
                        _ => crate::var_option::Carried::No,
                    })
                    .collect();
            }
            // Called for every subscriber: it marks the publisher parameters this one reaches written.
            self.events.next_bound_fields =
                self.subscriber_bound_fields(bound_fields.as_deref(), (s.object, s.routine), &map);
            self.events.next_is_subscriber = true;
            self.events.next_event_args = self.event_args(by_value_publisher.as_ref(), object, &s, &map, subscribers);
            self.events.next_blob_event = crate::blob_transfer::measured_subscriber(blob_publisher, s.manual);
            let manual_inst = s.manual.then(|| inst.clone());
            // What the event recursion error would name (see `Session::call`): the publisher and the subscriber routine, for the
            // pinned shapes only (an event a codeunit publishes, a table's OnAfterModifyEvent).
            let recursion_text = engine.program.objects.get(object).and_then(|p| match p.kind {
                al_ir::ObjKind::Codeunit => Some((object, s.object, s.routine)),
                al_ir::ObjKind::Table if event == "onaftermodifyevent" => Some((object, s.object, s.routine)),
                _ => None,
            });
            self.events.subscriber_stack.push(recursion_text);
            self.raise_watch_subscriber(Some((s.object, s.routine)));
            self.runner_log_subscriber(isolate, true);
            self.isolated_subscriber_enter(before);
            // A call that fails before its frame is made leaves none: what an earlier error left is not this subscriber's.
            self.error_finals = None;
            let json_bound = self.receiver.bound.len();
            if engine.routine_facts(s.object, s.routine).var_json {
                // `args` holds the variable while the subscriber runs.
                for ((v, m), by_var) in call_args.iter().zip(&map).zip(&r.by_var) {
                    if m.is_some() && *by_var {
                        self.receiver.bind(v, None);
                    }
                }
            }
            let called = self.call(s.object, s.routine, inst, call_args);
            self.receiver.bound.truncate(json_bound);
            let isolated_frame = self.isolated_subscriber_leave(isolate);
            self.runner_log_subscriber(isolate, false);
            self.raise_watch_subscriber(None);
            self.events.subscriber_stack.pop();
            self.events.next_option_carried.clear();
            self.events.next_is_subscriber = false;
            self.events.next_blob_event = false;
            if let Some(i) = manual_inst {
                if !self.is_bound(&i) {
                    self_unbound.push(i);
                }
            }
            self.events.next_aliases.clear();
            self.events.next_event_args.clear();
            self.events.next_var_lens.clear();
            let var_params = map.iter().zip(&r.by_var).map(|(j, by_var)| j.filter(|_| *by_var));
            // The publisher's variables keep what the subscriber wrote before its error, an isolated event's too: measured
            // for an event a publisher procedure of a codeunit, table or page declares. Any other keeps what the subscribers
            // before this one left.
            let keeps_after_error = from_publisher
                && matches!(called, Err(Signal::Error(_)))
                && engine.program.objects.get(object).is_some_and(|o| {
                    o.is_kind(al_ir::ObjKind::Codeunit)
                        || o.is_kind(al_ir::ObjKind::Table)
                        || o.is_kind(al_ir::ObjKind::Page)
                });
            let (_, finals) = match called {
                // An isolated event does not contain a `Signal::Uncatchable`: the publisher fails and later subscribers
                // do not run (assumption `module-info-read-after-failed-lookup`).
                Err(Signal::Error(e)) if isolate => {
                    // The subscriber's own transaction is gone with its writes since its last Commit (`isolated_commit.rs` owns what
                    // is put back, a nested one's too).
                    let restored =
                        self.isolated_subscriber_restore(isolated_frame.expect("frame pushed when isolating"));
                    self.undo_isolated_subscriber(restored, phase);
                    if keeps_after_error {
                        self.take_back_after_error(var_params, (&captions, &origins), args);
                    }
                    self.catch_error(*e, crate::caught_errors::TrappedBy::IsolatedSubscriber)?;
                    continue;
                }
                Err(e @ Signal::Error(_)) if keeps_after_error => {
                    self.take_back_after_error(var_params, (&captions, &origins), args);
                    return Err(e);
                }
                r => r?,
            };
            if isolate {
                self.commit_as(crate::CommitBy::IsolatedEvent);
            }
            self.take_back(&finals, var_params, |_, _| true, (&captions, &origins), args);
        }
        refresh(args);
        Ok(())
    }

    /// Whether raising `event` of `object` now would reach a subscriber (a static one, or a manual one with a bound instance),
    /// or would be refused for one.
    pub(crate) fn event_reaches_any(&mut self, object: usize, event: &str) -> bool {
        if !self.engine.events.is_subscribed(object, event) {
            return false;
        }
        !matches!(self.event_targets(object, event, None), Ok(v) if v.is_empty())
    }

    /// The first subscriber of a dependency app that raising `event` under the runtime-raised platform key `key` would reach now,
    /// other than the System Application's codeunit `stand_in` (`al_ir::is_system_application_codeunit`), as `codeunit "Name"`:
    /// a compiled one (a manual one only while an instance is bound, as `event_targets` reaches it), else one the program
    /// cannot run: left out by the compile (`MissingWhy::NotCompiled`; the demand lists no manual one) or compiled with a
    /// publisher it binds to no object (a bare id, `Missing::bound_only` for a manual one). What such a subscriber does is
    /// pinned by no case, so the caller refuses (`filterevents`, `pages/ui_caption_translate`, `pages/caption_class`).
    pub(crate) fn receiving_dependency_subscriber(&self, key: usize, event: &str, stand_in: &str) -> Option<String> {
        let program = &self.engine.program;
        let heads = program.objects.heads();
        let foreign = |object: usize| {
            let o = &heads[object];
            program
                .apps
                .get(o.app as usize)
                .is_some_and(|a| a.dependency && !al_ir::is_system_application_codeunit(stand_in, &o.name, &a.id))
        };
        let compiled = (self
            .engine
            .events
            .subscribers
            .get(&(key, event.to_string()))
            .into_iter()
            .flatten())
        .find(|s| foreign(s.object) && s.can_run(|o| self.is_bound_object(o)));
        if let Some(s) = compiled {
            let o = &heads[s.object];
            return Some(format!("{} \"{}\"", o.kind.label(), o.name));
        }
        (self.engine.events.missing_at(key, event).iter())
            .find(|m| match m.from {
                None => m.why == crate::events::MissingWhy::NotCompiled,
                Some(o) => foreign(o) && m.bound_only().is_none_or(|b| self.is_bound_object(b)),
            })
            .map(|m| m.subscriber.clone())
    }

    /// The subscribers an event reaches right now, each with the instance it
    /// runs on: static subscribers always, manual ones once per bound instance.
    /// `element` filters field events by field name.
    fn event_targets(
        &mut self,
        object: usize,
        event: &str,
        element: Option<&str>,
    ) -> Result<Vec<(crate::events::Subscriber, Inst)>, Signal> {
        let engine = self.engine.clone();
        // A subscriber BC would run and this program has no code for: running the event without it
        // would be a wrong answer (ADR-013 decision 6, hard rule 4).
        // A raise to some subscribers only (`Session::raise_to`) does not reach the others, compiled or not.
        let only = self.events.only_targets.take();
        // A binding only a gone page held ends before the event picks its targets (page_held_bindings.rs).
        self.prune_page_held();
        if only.is_none() {
            // A manual subscriber with no bound instance receives nothing (the manual arm below), so a refusal held for one
            // only while bound does not hold then (`Missing::bound_only`).
            let refusal = (engine.events.missing_at(object, event).iter())
                .find(|m| m.reaches(element) && m.bound_only().is_none_or(|c| !self.bound_instances(c).is_empty()));
            if let Some(m) = refusal {
                return unsupported(m.refusal(event));
            }
        }
        let Some(subs) = engine.events.subscribers_at(object, event) else {
            return Ok(Vec::new());
        };
        let mut targets = Vec::new();
        for s in subs {
            if only.as_ref().is_some_and(|o| !o.contains(&(s.object, s.routine))) {
                continue;
            }
            if self
                .events
                .not_installed_apps
                .as_ref()
                .is_some_and(|apps| apps.contains(&engine.program.objects[s.object].app))
            {
                continue;
            }
            if object == engine.events.global_key {
                if let Some(u) = engine.events.unavailable_global.get(&(s.object, s.routine)) {
                    // A subscriber that cannot run would receive this event. BC runs it, and what it
                    // does (change log, Dataverse, API webhooks) AL code can see: refuse. The setup
                    // events are the one exception: while no table the subscriber's decision reads
                    // holds a row, nothing is configured and it answers "no" for every table.
                    let setup = matches!(event, "getglobaltabletriggermask" | "getdatabasetabletriggersetup");
                    let configured = u.config.iter().find(|&&t| self.store.has_rows(t));
                    if !setup || configured.is_some() {
                        let o = &engine.program.objects[s.object];
                        return unsupported(format!(
                            "Global Triggers event {event}: subscriber {}.{} cannot run ({}){}",
                            o.name,
                            o.routines[s.routine].name,
                            u.why,
                            configured.map_or(String::new(), |&t| format!(
                                " and {} holds rows, which it reads",
                                engine.program.objects[t as usize].name
                            ))
                        ));
                    }
                    continue;
                }
            }
            if let Some(el) = element {
                if !s.element.eq_ignore_ascii_case(el) {
                    continue;
                }
            }
            if self.events.skip_dependency_subscribers
                && engine
                    .program
                    .apps
                    .get(engine.program.objects[s.object].app as usize)
                    .is_some_and(|a| a.dependency)
            {
                continue;
            }
            if s.manual {
                for inst in self.bound_instances(s.object) {
                    self.refuse_unpinned_page_binding(&inst)?;
                    self.claim_carried_binding(&inst);
                    targets.push((s.clone(), inst));
                }
            } else {
                targets.push((s.clone(), self.static_instance(s.object)?));
            }
        }
        // Inside one app, subscribers run in ascending codeunit id, a bound manual one among them (corpus
        // record/TestTableEventSequenceContracts.al:Subscribers_RunInAscendingCodeunitIdOrder_...;
        // corpus:"LT BW Subscriber Order Tests"/SubscriberOrder_OneEventOfThisApp_FiveSubscriberCodeunits for five codeunits whose names, namespaces and
        // files predict other orders); the sort is stable, so one codeunit's subscribers keep their declaration order.
        let program = &engine.program;
        let id_of = |s: &crate::events::Subscriber| program.objects[s.object].id.unwrap_or(0);
        let app_of = |s: &crate::events::Subscriber| program.objects[s.object].app as usize;
        if targets.windows(2).all(|w| app_of(&w[0].0) == app_of(&w[1].0)) {
            targets.sort_by_key(|(s, _)| id_of(s));
            return Ok(targets);
        }
        // Across apps, app by app in dependency order (corpus:"LT BW Subscriber Order Tests"/SubscriberOrder_OneEventOfADependencyApp_AcrossFourApps: `A1;A2;B1;B2;C1;C2;P;Q;R;S;T;` on
        // BC 27.5, 28.5 and 29.0, where A, B, C and the main app depend on each other in that order), also where an app
        // has lower subscriber codeunit ids than an app it depends on (corpus:"LT BW Subscriber Order Tests"/SubscriberOrder_DependentAppsWithLowerSubscriberIds_AcrossFourApps: `A;B1;B2;C;M;`, B
        // and C with lower ids than A). The probes cannot tell dependency order from publish order (CI publishes in
        // dependency order). Apps that do not depend on each other: see `outside` below.
        let mut lowest: Vec<(usize, u32)> = Vec::new();
        for (s, _) in &targets {
            let (app, id) = (app_of(s), id_of(s));
            match lowest.iter_mut().find(|(a, _)| *a == app) {
                Some(l) => l.1 = l.1.min(id),
                None => lowest.push((app, id)),
            }
        }
        lowest.sort_by_key(|&(_, id)| id);
        let apps: Vec<usize> = lowest.iter().map(|&(a, _)| a).collect();
        // The order of the apps' blocks; it rests on an implied dependency only where it differs without them
        // (`app_graph.rs`), worked out once per event and set of apps.
        let order = engine.events.apps.answer_once(
            || {
                format!(
                    "{object} {event} {}",
                    apps.iter().map(usize::to_string).collect::<Vec<_>>().join(" ")
                )
            },
            |graph| app_order(program, object, event, &apps, graph),
        );
        // One block per app in `order`, subscribers of one app in ascending subscriber codeunit id.
        let blocks: Vec<(usize, usize)> = order.iter().copied().enumerate().map(|(i, app)| (app, i)).collect();
        let rank = |s: &crate::events::Subscriber| {
            blocks
                .iter()
                .find(|&&(a, _)| a == app_of(s))
                .map_or(usize::MAX, |&(_, b)| b)
        };
        targets.sort_by_key(|(s, _)| (rank(s), id_of(s)));
        Ok(targets)
    }

    /// Whether raising `event` of `object` now would reach any subscriber.
    pub(crate) fn has_listeners(&mut self, object: usize, event: &str, element: Option<&str>) -> Result<bool, Signal> {
        if !self.engine.events.is_subscribed(object, event) {
            return Ok(false);
        }
        Ok(!self.event_targets(object, event, element)?.is_empty())
    }

    /// The subscribers `event` of table or codeunit `object` reaches right now (`event_targets`), without their instances.
    pub(crate) fn event_subscribers(
        &mut self,
        object: usize,
        event: &str,
    ) -> Result<Vec<crate::events::Subscriber>, Signal> {
        Ok(self
            .event_targets(object, event, None)?
            .into_iter()
            .map(|(s, _)| s)
            .collect())
    }

    /// The instance a static (automatic) subscriber runs on: the session's one instance for a
    /// `SingleInstance` codeunit, else a fresh one per event, so its globals start at their defaults
    /// every time (corpus:"Probe Table Events"/Insert_EventsAndTrigger_WithAndWithoutRunTrigger,
    /// where the After event sees `hits=0` after the Before event counted 1).
    fn static_instance(&mut self, object: usize) -> Result<Inst, Signal> {
        let fresh = al_builtins::instance_cycles::shared(Instance {
            object: object as u32,
            ..Default::default()
        });
        Ok(self.shared_instance(fresh))
    }

    /// The live bindings of `inst`.
    pub(crate) fn bindings_of<'s>(&'s self, inst: &'s Inst) -> impl Iterator<Item = &'s Binding> + 's {
        self.binding_read();
        self.events
            .bindings
            .iter()
            .filter(move |b| b.instance.upgrade().is_some_and(|i| Rc::ptr_eq(&i, inst)))
    }

    /// Whether `inst` is bound right now.
    pub(crate) fn is_bound(&self, inst: &Inst) -> bool {
        self.bindings_of(inst).next().is_some()
    }

    /// Whether `v` (a codeunit, or an array of them) holds an instance bound right now: `ClearAll()` keeps such an
    /// instance in its variable (`clear_all_bound_globals`, al-runner issue 6974).
    pub(crate) fn holds_bound_codeunit(&self, v: &Value) -> bool {
        match v {
            Value::Codeunit(rc) => self.is_bound(rc),
            Value::Array(items) => items.borrow().iter().any(|i| self.holds_bound_codeunit(i)),
            _ => false,
        }
    }

    /// Whether an instance of codeunit `object` is bound right now.
    pub(crate) fn is_bound_object(&self, object: usize) -> bool {
        self.binding_read();
        self.events
            .bindings
            .iter()
            .filter_map(|b| b.instance.upgrade())
            .any(|i| i.borrow().object as usize == object)
    }

    /// What the manual bindings were when a check read them: only a bind or an unbind moves it (`EventState::binding_revision`).
    pub(crate) fn bound_at(&self) -> BoundAt {
        BoundAt(self.events.binding_revision)
    }

    /// Whether subscriber `u` of an event the runtime does not raise can run in BC: a static one always, a Manual one only
    /// while an instance of its codeunit is bound (an unbound Manual subscriber never runs). When the bindings changed since
    /// `at` (a bind inside a report trigger, then maybe an unbind) a Manual one counts too: whether it was bound when BC
    /// raised the event is not known. Pinned by the cases that pass on BC with such a subscriber in the app and never bind
    /// it: corpus:"LT TK ShowPrintStatus Test"/Layout_T_Run and /Layout_T_SaveAsPdf (layout events, "LT SRS Subs"),
    /// corpus:"LT NF Tests" (CaptionClassTranslate, "LT Y71 CC Subs"); the tests that bind them keep the refusal
    /// (corpus:"LT Y71 Caption Class Events"/CaptionClass_AfterGlobalLanguage1030).
    pub(crate) fn unraised_active(&self, u: &crate::events::Unraised, at: BoundAt) -> bool {
        !u.manual || self.is_bound_object(u.object) || self.bound_at() != at
    }

    /// [`Registry::unraised_subscriber`] for the running test, counting only the subscribers that can run
    /// ([`Session::unraised_active`] at `at`). Every refusal that asks whether a subscriber of an event the runtime does not
    /// raise listens asks this.
    pub(crate) fn unraised_subscriber_since(
        &self,
        publisher: &str,
        event: Option<&str>,
        but: Option<usize>,
        at: BoundAt,
    ) -> Option<(&str, &str)> {
        self.unraised_subscriber_where(publisher, event, but, &|u| self.unraised_active(u, at))
    }

    /// [`Session::unraised_subscriber_since`] for the bindings as they are now.
    pub(crate) fn unraised_subscriber_active(
        &self,
        publisher: &str,
        event: Option<&str>,
        but: Option<usize>,
    ) -> Option<(&str, &str)> {
        self.unraised_subscriber_since(publisher, event, but, self.bound_at())
    }

    /// The subscriber of the event the test can see, bound or not (a Manual one that is not bound now may be bound later).
    pub(crate) fn unraised_subscriber_listed(
        &self,
        publisher: &str,
        event: Option<&str>,
        but: Option<usize>,
    ) -> Option<(&str, &str)> {
        self.unraised_subscriber_where(publisher, event, but, &|_| true)
    }

    fn unraised_subscriber_where(
        &self,
        publisher: &str,
        event: Option<&str>,
        but: Option<usize>,
        active: &dyn Fn(&crate::events::Unraised) -> bool,
    ) -> Option<(&str, &str)> {
        let object = self.test_object();
        let test = object.and_then(|t| self.engine.program.objects.get(t));
        (self.engine.events).unraised_subscriber(publisher, event, test, object, but, active)
    }

    /// Live bound instances of codeunit `object`, oldest binding first.
    pub(crate) fn bound_instances(&mut self, object: usize) -> Vec<Inst> {
        self.binding_read();
        self.events.bindings.retain(|b| b.instance.strong_count() > 0);
        self.events
            .bindings
            .iter()
            .filter_map(|b| b.instance.upgrade())
            .filter(|i| i.borrow().object as usize == object)
            .collect()
    }

    /// The bound instances per manual subscriber codeunit, for the Event Subscription table.
    pub(crate) fn sync_active_instances(&mut self) {
        self.events.bindings.retain(|b| b.instance.strong_count() > 0);
        *self.events.event_stats.active.borrow_mut() = self.live_active_instances();
    }

    /// What [`Session::sync_active_instances`] would write: the bound instances still alive, per subscriber codeunit.
    pub(crate) fn live_active_instances(&self) -> std::collections::HashMap<usize, i64> {
        let mut active = std::collections::HashMap::new();
        for b in &self.events.bindings {
            if let Some(i) = b.instance.upgrade() {
                *active.entry(i.borrow().object as usize).or_insert(0) += 1;
            }
        }
        active
    }

    /// The codeunit instances bound by `BindSubscription` and still alive, as addresses: a test runner compares them
    /// before and after a test to see whether the test left a manual binding (al-runner issue 6924).
    pub fn bound_subscriptions(&self) -> Vec<usize> {
        self.events
            .bindings
            .iter()
            .filter_map(|b| b.instance.upgrade().map(|i| Rc::as_ptr(&i) as usize))
            .collect()
    }

    /// The test session's login ended (al-testrun `open_company`, on every path: run, replayed or taken from a held image):
    /// the manual bindings live now are the ones the login left ([`Session::only_login_bindings`]).
    pub fn note_login_end(&mut self) {
        self.events.login_bindings = self.live_binding_instances().cloned().collect();
    }

    /// The bound instances of the live manual bindings, as `Weak` handles: a handle keeps its allocation, so no later instance
    /// shares its address ([`Session::only_login_bindings`]).
    fn live_binding_instances(&self) -> impl Iterator<Item = &Weak<RefCell<Instance>>> {
        self.events
            .bindings
            .iter()
            .map(|b| &b.instance)
            .filter(|i| i.strong_count() > 0)
    }

    /// Whether `inst` is one of the instances the test session's login bound ([`Session::only_login_bindings`]).
    fn is_login_binding(&self, inst: &Inst) -> bool {
        let login = &self.events.login_bindings;
        login.iter().any(|l| std::ptr::eq(l.as_ptr(), Rc::as_ptr(inst)))
    }

    /// Whether the live manual bindings are none, or exactly the ones the test session's login left
    /// ([`Session::note_login_end`]). BC's test session always runs the login (LgnLoginChecklistTests.al:13, :140), where
    /// Base Application's "API - Upd. Ref. Fields Binder" binds "API - Update Referenced Fields" while API services are on
    /// (TestServerSettingContracts.al:34); the runtime runs that code only when it raises the login (al-testrun `login.rs`).
    pub(crate) fn only_login_bindings(&self) -> bool {
        let live: Vec<_> = self.live_binding_instances().collect();
        let login = &self.events.login_bindings;
        live.is_empty() || (live.len() == login.len() && live.iter().zip(login).all(|(b, l)| Weak::ptr_eq(b, l)))
    }

    /// `BindSubscription(Codeunit)` (`bind`) and `UnbindSubscription(Codeunit)`; `new_declared_local`: see
    /// [`BoundIn::new_declared_local`].
    pub(crate) fn subscription(
        &mut self,
        bind: bool,
        cu: Value,
        ret_used: bool,
        new_declared_local: bool,
    ) -> Result<Value, Signal> {
        let Value::Codeunit(rc) = cu else {
            return unsupported(format!("BindSubscription of {}", cu.describe()));
        };
        let inst = self.shared_instance(rc);
        let object = inst.borrow().object as usize;
        let manual = self.engine.object_facts[object].manual_subscriber;
        self.events.bindings.retain(|b| b.instance.strong_count() > 0);
        let at = self
            .events
            .bindings
            .iter()
            .position(|b| b.instance.upgrade().is_some_and(|i| Rc::ptr_eq(&i, &inst)));
        if bind {
            // Not Manual: false, no error (corpus:"Test Event Manual Binding" Contract 5, the
            // Boolean form only; the statement form is not pinned).
            if !manual {
                return if ret_used {
                    Ok(Value::Boolean(false))
                } else {
                    // corpus:"Probe Table Events"/BindSubscription_Manual_Twice_And_Static_Errors
                    Err(binding_error(
                        crate::object_ids::declared_id(self.engine.program.objects[object].id)?,
                        "The codeunit does not use manual binding",
                    ))
                };
            }
            if at.is_some() {
                // Boolean form: false (Contract 4); statement form: an error (Contract 8).
                return if ret_used {
                    Ok(Value::Boolean(false))
                } else {
                    Err(binding_error(
                        crate::object_ids::declared_id(self.engine.program.objects[object].id)?,
                        "The codeunit has already been bound.",
                    ))
                };
            }
            self.ensure_initialized(&inst);
            self.forget_page_held(&inst);
            self.events.caption_context_revision += 1;
            self.events.binding_revision += 1;
            self.events.bindings.push(Binding {
                instance: Rc::downgrade(&inst),
                outside_subscriber: self.events.subscriber_stack.is_empty(),
                bound_in: (self.call_stack.len().checked_sub(1)).map(|frame| BoundIn {
                    frame,
                    serial: self.call_stack[frame].serial,
                    new_declared_local,
                }),
            });
            self.note_page_binding(&inst);
            self.sync_active_instances();
            Ok(Value::Boolean(true))
        } else if manual {
            // True even when it was never bound (Contract 6, "container-verified").
            if let Some(i) = at {
                self.events.bindings.remove(i);
                self.events.caption_context_revision += 1;
                self.events.binding_revision += 1;
            }
            self.forget_page_held(&inst);
            self.sync_active_instances();
            Ok(Value::Boolean(true))
        } else if ret_used {
            // The corpus pins only that it does not raise (corpus:"Test Event Contracts" Contract 6).
            Ok(Value::Boolean(false))
        } else {
            Ok(Value::Null)
        }
    }
}

/// The orders in which BC may visit the apps of `apps` for an event's subscribers, one per reading that the corpus
/// probes allow (see `event_targets`), each with what it assumes that the probes do not pin. The first is the pinned
/// rule: every app in ascending app id, each app's dependencies placed before it, depth first (post-order), the
/// dependencies themselves in ascending app id (writer UI: not in declared order, and not by publisher). The others
/// start the walk only from the apps no other app depends on, in ascending app id or sorted by publisher first: both
/// probes give the same order under these readings, so they do not tell them apart.
/// One measured order of two apps that do not depend on each other, on one event: `first` runs before `later`.
struct MeasuredPair {
    /// The app that publishes the event, its object id and the event name (lowercase).
    publisher_app: &'static str,
    publisher_object: u32,
    event: &'static str,
    first: &'static str,
    later: &'static str,
}

const BASE_APPLICATION: &str = "437dbf0e-84ff-417a-965d-ed2bb9650972";
const TESTS_TESTLIBRARIES: &str = "5d86850b-0d76-4eca-bd7b-951ad998e997";

/// Measured on BC 27.5, 28.5 and 29.0, not derived from a rule (the order of apps that do not depend on each other is not
/// predictable across the probes: corpus PR 883 and corpus:"LT BW Subscriber Order Tests"/SubscriberOrder_PlatformTableEvent_DependenciesVisitedInAppIdOrderNotDeclaredOrder). Base Application's
/// GlobalTriggerManagement (codeunit 49) .OnAfterGetDatabaseTableTriggerSetup, in the corpus TestLibraries job:
/// - XApp D (e92be076-...) runs, then Tests-TestLibraries' 130011 "Backup Management", then the main corpus app
///   (a1b2c3d4-...): corpus PR 883, tests/al-language-testlibraries/test-framework/setup-order/Y3SetupOrderTests.al:38-46
///   (`M: seq=2 in=YesYesYesYes | D: seq=1 in=NoNoNoNo`);
/// - 130011 runs before the corpus testlibraries app (a93b8636-...): tests/al-language-testlibraries/test-framework/trigger-setup/
///   the file header of corpus:"LT BI Trigger Setup";
/// - XApp C (0df0fadc-...) runs before 130011: corpus:"LT Y3 Setup Order"/SetupOrder_MicrosoftTestLibrariesAgainstPartnerApps (`C: seq=2 in=NoNoNoNo | A: seq=1 in=NoNoNoNo`,
///   neither saw 130011's flags). XApp A and XApp D come before C through C's dependencies.
/// - XApp A (cd6a4292-...) runs before 130011 too: the same line, A runs first and does not see 130011's flags (the order
///   that lets the corpus install routine "LT UT Install" run in the TestLibraries job, al-runner issue 6665).
const MEASURED_PAIRS: &[MeasuredPair] = &[
    MeasuredPair {
        publisher_app: BASE_APPLICATION,
        publisher_object: 49,
        event: "onaftergetdatabasetabletriggersetup",
        first: "cd6a4292-f27b-4af9-89bc-15a5956f5c71",
        later: TESTS_TESTLIBRARIES,
    },
    MeasuredPair {
        publisher_app: BASE_APPLICATION,
        publisher_object: 49,
        event: "onaftergetdatabasetabletriggersetup",
        first: "0df0fadc-d339-4b0f-a1d5-51dc51f10900",
        later: TESTS_TESTLIBRARIES,
    },
    MeasuredPair {
        publisher_app: BASE_APPLICATION,
        publisher_object: 49,
        event: "onaftergetdatabasetabletriggersetup",
        first: "e92be076-de11-44ed-895e-17031341df29",
        later: TESTS_TESTLIBRARIES,
    },
    MeasuredPair {
        publisher_app: BASE_APPLICATION,
        publisher_object: 49,
        event: "onaftergetdatabasetabletriggersetup",
        first: TESTS_TESTLIBRARIES,
        later: "a1b2c3d4-e5f6-7890-abcd-ef1234567890",
    },
    MeasuredPair {
        publisher_app: BASE_APPLICATION,
        publisher_object: 49,
        event: "onaftergetdatabasetabletriggersetup",
        first: TESTS_TESTLIBRARIES,
        later: "a93b8636-cd55-4966-b98c-98f1e70e13f9",
    },
];

/// The order of the blocks of `apps` (indexes into `program.apps`, in the order of their lowest subscriber codeunit id)
/// for `event` of `object`, with the dependencies of `graph`.
fn app_order(
    program: &al_ir::Program,
    object: usize,
    event: &str,
    apps: &[usize],
    graph: crate::app_graph::View<'_>,
) -> Vec<usize> {
    let depends = |a: usize, b: usize| graph.depends(a, b);
    // Dependency order; apps that do not depend on each other keep the order of their lowest subscriber id.
    let mut order: Vec<usize> = Vec::with_capacity(apps.len());
    let mut left: Vec<usize> = apps.to_vec();
    while !left.is_empty() {
        let at = left
            .iter()
            .position(|&a| !left.iter().any(|&b| b != a && depends(a, b)))
            .unwrap_or(0);
        order.push(left.remove(at));
    }
    let unrelated = order
        .iter()
        .enumerate()
        .any(|(i, &first)| order[i + 1..].iter().any(|&later| !depends(later, first)));
    if !unrelated {
        return order;
    }
    // Apps under test that do not depend on each other. BC visits the apps in ascending app id and places each
    // app's dependencies before it (depth first, post-order), the dependencies themselves in ascending app id:
    // - corpus branch al-runtime-rs-staging-ua (bump PR 794), corpus:"LT BW Subscriber Order Tests"
    //   SubscriberOrder_PlatformTableEvent_AppsThatDoNotDependOnEachOther_SixApps and
    //   SubscriberOrder_PlatformTableEvent_DuringInstallOfTheTestApp: A runs before F (lower app id; F has the
    //   earlier name, the lower subscriber ids and was published first);
    // - corpus branch al-runtime-rs-staging-ui (bump PR 801), the same file,
    //   SubscriberOrder_PlatformTableEvent_DependenciesVisitedInAppIdOrderNotDeclaredOrder and
    //   SubscriberOrder_PlatformTableEvent_DependenciesVisitedInAppIdOrder_DuringInstall,
    //   `A1;A2;F1;F2;B1;B2;D1;D2;C1;C2;M1;M2;`: B declares F before A and A still runs first (declared order has no
    //   effect); B (Zulu) runs before D (Mike) by app id (the publisher does not order dependencies).
    // Still not pinned, so still refused where it changes the order (`visit_orders`): whether BC walks from every
    // app or only from the apps no other app depends on, and whether it sorts those apps by publisher first. Both
    // probes give the same order under each of these readings.
    // Measured pairs of apps that do not depend on each other, for one event (`MEASURED_PAIRS`): when they and the
    // dependencies order every pair of apps here, that order is served; anything else falls through to the readings.
    if let Some(measured) = measured_order(program, object, event, &order, &depends) {
        return measured;
    }
    // Every app in ascending app id, each app's dependencies before it (depth first, post-order). Pinned for apps that do
    // not depend on each other by corpus:"LT TT Subscriber Order Tests"/SubscriberOrder_CompanyOnAfterModifyEvent_TwoTopLevelApps (`N;A;M;T;` on every major:
    // BC walks from every app, not only from the apps no other app depends on, and does not sort by publisher; al-runner
    // issue 6924).
    // Pinned by corpus:"LT BW Subscriber Order Tests" SubscriberOrder_PlatformTableEvent_AppsThatDoNotDependOnEachOther_SixApps, SubscriberOrder_PlatformTableEvent_DuringInstallOfTheTestApp, SubscriberOrder_PlatformTableEvent_DependenciesVisitedInAppIdOrderNotDeclaredOrder, SubscriberOrder_PlatformTableEvent_DependenciesVisitedInAppIdOrder_DuringInstall (was assumption `cross-app-subscriber-order-by-app-id`).
    let models = visit_orders(&program.apps, graph);
    models[0].1.iter().copied().filter(|a| order.contains(a)).collect()
}

/// The order of the apps in `apps` (indexes into `program.apps`) when the dependencies (`depends(a, b)`: a depends on b)
/// and the measured pairs of this event order every pair of them, else `None`.
fn measured_order(
    program: &al_ir::Program,
    object: usize,
    event: &str,
    apps: &[usize],
    depends: &dyn Fn(usize, usize) -> bool,
) -> Option<Vec<usize>> {
    let obj = program.objects.get(object)?;
    let publisher = program.apps.get(obj.app as usize)?;
    let pairs: Vec<&MeasuredPair> = MEASURED_PAIRS
        .iter()
        .filter(|p| {
            p.event == event && obj.id == Some(p.publisher_object) && publisher.id.eq_ignore_ascii_case(p.publisher_app)
        })
        .collect();
    if pairs.is_empty() {
        return None;
    }
    let id = |a: usize| program.apps.get(a).map_or("", |x| x.id.as_str());
    // `before(a, b)`: a must run before b.
    let before = |a: usize, b: usize| {
        depends(b, a)
            || pairs
                .iter()
                .any(|p| p.first.eq_ignore_ascii_case(id(a)) && p.later.eq_ignore_ascii_case(id(b)))
    };
    let mut order = Vec::with_capacity(apps.len());
    let mut left = apps.to_vec();
    while !left.is_empty() {
        let at = left
            .iter()
            .position(|&a| !left.iter().any(|&b| b != a && before(b, a)))?;
        let a = left.remove(at);
        // A pair the dependencies and the measured pairs leave open (no chain of them orders it): not served.
        if !left.iter().all(|&b| reaches(a, b, apps, &before)) {
            return None;
        }
        order.push(a);
    }
    Some(order)
}

/// Whether `a` must run before `b` through a chain of `before` steps over `apps`.
fn reaches(a: usize, b: usize, apps: &[usize], before: &dyn Fn(usize, usize) -> bool) -> bool {
    let mut seen = vec![a];
    let mut stack = vec![a];
    while let Some(x) = stack.pop() {
        if x == b {
            return true;
        }
        for &y in apps {
            if !seen.contains(&y) && before(x, y) {
                seen.push(y);
                stack.push(y);
            }
        }
    }
    false
}

/// The apps reached by a depth-first walk from `roots`, in the order the walk leaves them: each app's dependencies before it
/// (`graph.direct`, ascending app id), the roots in the order given. An app is placed once.
pub(crate) fn dependency_walk(apps: usize, graph: crate::app_graph::View<'_>, roots: &[usize]) -> Vec<usize> {
    let mut placed = vec![false; apps];
    let mut entered = vec![false; apps];
    let mut out = Vec::with_capacity(apps);
    let children = |a: usize| {
        let mut d = graph.direct(a).to_vec();
        d.reverse(); // popped from the end
        d
    };
    // Depth first with an explicit stack: (app, its dependencies still to visit).
    for &root in roots {
        if entered[root] {
            continue;
        }
        entered[root] = true;
        let mut stack: Vec<(usize, Vec<usize>)> = vec![(root, children(root))];
        while let Some((a, rest)) = stack.last_mut() {
            match rest.pop() {
                Some(d) if !entered[d] => {
                    entered[d] = true;
                    stack.push((d, children(d)));
                }
                Some(_) => {}
                None => {
                    let a = *a;
                    stack.pop();
                    if !placed[a] {
                        placed[a] = true;
                        out.push(a);
                    }
                }
            }
        }
    }
    out
}

/// The apps' lower-cased ids, the key of "ascending app id".
pub(crate) fn app_id_keys(apps: &[al_ir::AppInfo]) -> Vec<String> {
    apps.iter().map(|a| a.id.to_ascii_lowercase()).collect()
}

pub(crate) fn visit_orders(
    apps: &[al_ir::AppInfo],
    graph: crate::app_graph::View<'_>,
) -> Vec<(&'static str, Vec<usize>)> {
    // Each app's dependencies that are apps here, in ascending app id (`app_graph.rs`).
    let keys = app_id_keys(apps);
    let key = |a: usize| keys[a].as_str();
    let depended_on: Vec<bool> = (0..apps.len())
        .map(|a| (0..apps.len()).any(|o| o != a && graph.direct(o).contains(&a)))
        .collect();
    let visit = |roots: Vec<usize>| dependency_walk(apps.len(), graph, &roots);
    let mut all: Vec<usize> = (0..apps.len()).collect();
    all.sort_by_key(|&a| key(a));
    let mut tops: Vec<usize> = all.iter().copied().filter(|&a| !depended_on[a]).collect();
    let by_id = visit(all);
    let tops_by_id = visit(tops.clone());
    tops.sort_by_cached_key(|&a| (apps[a].publisher.to_lowercase(), key(a).to_string()));
    let tops_by_publisher = visit(tops);
    vec![
        ("", by_id),
        (
            "whether BC walks from every app in ascending app id or only from the apps no other app depends on",
            tops_by_id,
        ),
        (
            "whether BC sorts the apps no other app depends on by publisher before app id",
            tops_by_publisher,
        ),
    ]
}

#[cfg(test)]
mod login_binding_tests {
    use super::*;

    fn bind(s: &mut Session, inst: &Inst) {
        s.events.bindings.push(Binding {
            instance: Rc::downgrade(inst),
            outside_subscriber: true,
            bound_in: None,
        });
    }

    // The login's bound instance is unbound and freed, then the test binds a new instance: whatever address the new one
    // gets, it is the test's own binding, not the login's (`only_login_bindings`).
    #[test]
    fn a_new_instance_after_the_login_instance_is_freed_is_not_the_login_binding() {
        let mut s = crate::session_fields::tests::session();
        let held = Rc::new(RefCell::new(Instance::default()));
        bind(&mut s, &held);
        s.note_login_end();
        assert!(s.only_login_bindings());
        s.events.bindings.clear();
        drop(held);
        assert!(s.only_login_bindings());
        for _ in 0..64 {
            let own = Rc::new(RefCell::new(Instance::default()));
            bind(&mut s, &own);
            assert!(!s.only_login_bindings());
            s.events.bindings.clear();
        }
    }

    // Strict order: the single instance the login of the first test codeunit's session bound moves to the next session and
    // replaces the one that session's own login made. Its binding is still the login's (strict-order nightly of 2026-12-20,
    // corpus:"CCA Own Area Tests" CaptionClassOwnArea.al:226 after codeunit 62357, whose own-area caption gate reads it); a
    // single instance the test bound and that moved too is not the login's, and neither is a binding the test adds.
    #[test]
    fn a_login_binding_carried_to_the_next_session_is_still_the_login_binding() {
        let carried = |test_binds_single: bool| {
            let mut first = crate::session_fields::tests::session();
            let held = Rc::new(RefCell::new(Instance::default()));
            bind(&mut first, &held);
            first.singletons.insert(0, held.clone());
            first.note_login_end();
            let extra = Rc::new(RefCell::new(Instance::default()));
            if test_binds_single {
                bind(&mut first, &extra);
                first.singletons.insert(1, extra.clone());
            }
            let moved = first.take_single_instances();
            let mut second = crate::session_fields::tests::session();
            let own_login = Rc::new(RefCell::new(Instance::default()));
            bind(&mut second, &own_login);
            second.singletons.insert(0, own_login);
            second.note_login_end();
            second.adopt_single_instances(moved);
            (second, held, extra)
        };
        let (second, _held, _extra) = carried(false);
        assert!(second.only_login_bindings());
        let (second, _held, _extra) = carried(true);
        assert!(!second.only_login_bindings());
        let (mut second, _held, _extra) = carried(false);
        let own = Rc::new(RefCell::new(Instance::default()));
        bind(&mut second, &own);
        assert!(!second.only_login_bindings());
    }
}
