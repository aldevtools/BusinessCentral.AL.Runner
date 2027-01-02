//! The facts an entry predicate of a rule that is pinned for ONE corpus scenario compares with that scenario: the code the
//! page and its table can run, the properties the page declares, and the calls the test made on the page since it opened.
//! Each predicate states the pinned value of every fact and requires equality (al-runner PR 7807 review, round 3: a rule that
//! asks only "is not X" also runs on shapes no probe shows). The predicates are next to their rules: `long_view.rs`,
//! `open/temp_ws_preloaded.rs`, `currpage_run_typed_key.rs`, and for a part on a host `split_key_view.rs`, `part_unsettled.rs`,
//! `part_filter_find.rs` and `end_move_no_read.rs` (al-runner PR 7805 review, round 3), which compare the calls on the host and
//! on the part in the order the test made them (`part_steps`) and the pages of the pin (`PinnedPart`). A rule pinned for an
//! outside reporter's repro compares the objects line for line (`pinned_body.rs`). A rule pinned for one repro or one corpus
//! scenario lets through only the calls the scenario makes after it (`PinnedEnd`).
//!
//! The facts an entry predicate of a rule pinned for one corpus scenario compares with that scenario:
//! the calls the test made on the page since it opened (`note_test_call`, `test_calls`;
//! `test_calls_all_succeeded` gives them only when every earlier call answered Yes or nothing, raised
//! no error and the test wrote nothing between two calls), the code the page and its table can run
//! and the properties the page declares (`page_code_is`), the plain view of Rec (`rec_view_is`); for
//! a part on a host, the calls on the host and the part in the order the test made them, with the
//! store's write mark between them (`part_steps`, `test_call_ended`), and the pages, link, views and
//! filters of the pin (`PinnedPart`, `part_pages_are`); after a rule pinned for one outside repro
//! ran, the only later calls the repro makes (`PinnedEnd`, `refuse_after_pinned_end`; the value reads
//! it lets through, `Reads`: none, any, or `Value()` of controls bound to given fields of Rec). Used
//! by the predicates of `long_view.rs`, `open/temp_ws_preloaded.rs`, `currpage_run_typed_key.rs`,
//! `split_key_view.rs`, `part_unsettled.rs`, `part_filter_find.rs`, `part_refresh_find_forward.rs`,
//! `post_left_new_line.rs`, `end_move_no_read.rs`, `hidden_part_journal.rs` and
//! `list_factbox_new_line.rs`.

use super::part_refill_at_open::{Served, WriteCode};
use super::pinned_body::table_lines;
use super::sourceless_host_filter::{ProbeCalls, Round};
use super::*;
use crate::pages::state::{AfterOpenCall, PreviousOnTopRow};
use al_builtins::builtin_id::ids;
use al_builtins::page_op::{PageMethod, PageOp, PageRecv};

/// One call of the test client on a page (a TestPage, TestField, TestAction or TestFilter method; the page's own `CurrPage`
/// calls and a Page variable's methods are not test calls).
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum TestCall {
    /// A method of the page: `First`, `Next`, `Last`, `Editable`, ...
    Page(PageMethod),
    /// A control's value read: `P.Name.Value()`.
    Read,
    /// A value typed into the control at this index of the page's control list: `SetValue`, `Value := x`.
    Write(usize),
    /// Any other method of a control, an action or the filter.
    Other(PageMethod),
}

/// One call on a page or on one of its direct parts (`PageState::tree_calls`).
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub struct TreeCall {
    /// The control index of the part the call was made on; `None` for the page itself.
    pub part: Option<usize>,
    pub call: TestCall,
    /// The control the call was made on, by index into the control list of the page the call was made on (the part's page
    /// when `part` is set); `None` for a method of the page, a built-in action or the filter.
    pub control: Option<usize>,
    /// The call answered No (a move that did not move, `GoToKey` that found nothing).
    pub no: bool,
    /// The call raised an error (a SetValue whose validation or save failed).
    pub failed: bool,
}

/// One call of `PageState::tree_calls` as a part of the page sees it (`Session::part_steps`). The reads of the part's own
/// controls and of its filter are left out: every pin reads between its steps, and a read changes nothing.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum PartStep {
    /// A call on the host or on one of its controls, a read too, that answered Yes or nothing.
    Host(TestCall),
    /// A call on the host that answered No.
    HostNo(TestCall),
    /// A call on the part or on one of its controls that answered Yes or nothing.
    Own(TestCall),
    /// A call on the part that answered No.
    OwnNo(TestCall),
    /// A call on another part of the host.
    Sibling,
}

/// What a page lets through after a rule pinned for one scenario ran (`PageState::pinned_end`): with `close` Close of the page, with
/// `reads` a read of a control's value or an `AssertEquals`, with `part_reads` a value read of a part's control, with
/// `one_action` one action's Invoke, with `first_ends` a `First`, which ends the limit, with `part_visible` the `Visible` of a
/// part, and with `next` one `Next`, as the scenario makes them. With `no_writes` every
/// call is refused once the calls no longer tell what the page shows (`PageState::tree_calls_unknown`: the test wrote to the
/// store between two calls, or made more calls than are kept).
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub struct PinnedEnd {
    /// The refusal of any other call.
    pub reason: &'static str,
    pub reads: Reads,
    /// `P.Caption()` of the page is let through.
    pub caption: bool,
    /// `P.Part.Control.Value()` is let through.
    pub part_reads: bool,
    /// One `Invoke` of an action is let through; a second one is refused.
    pub one_action: bool,
    /// `First` is let through and ends the limit: the page then reads its view again, as on main's path.
    pub first_ends: bool,
    /// `Visible` of a part of the page (`P.Part.Visible()`) is let through.
    pub part_visible: bool,
    pub no_writes: bool,
    pub next: NextEnd,
    /// `Close` of the page is let through; with `part_steps`, after calls that are the start of one of its lists.
    pub close: bool,
    /// `OK()` of the page is let through, with `part_steps` as `close`; then only one `Invoke` (of that action) is.
    pub ok: bool,
    /// `P.Filter.GetFilter` and the page's `First`, `Next` and `GoToKey` are let through, any number of times (the walks of a
    /// scenario that reads the rows back).
    pub walk: bool,
    /// `P.Filter.SetFilter` is let through.
    pub set_filter: bool,
    /// The test's calls on a part of the page are let through while those since the page opened, past the calls that only
    /// read (`part_steps_past_reads`), are the start of one of these lists; a call on the page itself that only reads
    /// (`call_only_reads`) is let through. Empty: none is, and the other fields decide.
    pub part_steps: &'static [&'static [PartStep]],
    /// After the page's `Close`, the test's next `OpenView`, `OpenEdit` or `OpenNew` of it is let through; the open drops
    /// the end (`PageState::forget_pinned_scenario`).
    pub reopen: bool,
    /// The assumption a call `part_steps` lets through runs under, when its cells are not those of the rule that set the end.
    pub steps_assumption: Option<al_builtins::assumptions::Assumption>,
}

impl PinnedEnd {
    /// What a page lets through after its `OK()`: one `Invoke`, the OK action's; any other call is refused with `reason`.
    pub const fn after_ok(reason: &'static str) -> Self {
        PinnedEnd {
            reason,
            reads: Reads::No,
            caption: false,
            part_reads: false,
            one_action: true,
            first_ends: false,
            part_visible: false,
            no_writes: false,
            next: NextEnd::Refused,
            close: false,
            ok: false,
            walk: false,
            set_filter: false,
            part_steps: &[],
            reopen: false,
            steps_assumption: None,
        }
    }
}

/// Which value reads of the page's controls a [`PinnedEnd`] lets through.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum Reads {
    No,
    /// `Value()`, `AssertEquals` and the typed reads (`AsInteger`, ...) of any control.
    Any,
    /// `Value()` of a control bound to one of these fields of Rec (positions in the table's field list).
    Values(&'static [usize]),
}

/// Whether a [`PinnedEnd`] lets a `Next` of the page through.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum NextEnd {
    Refused,
    /// One `Next` is let through; a second one is refused.
    Once,
    /// That `Next` was let through: the rule that set the end checks what it did.
    Taken,
}

/// More calls on a page and its parts than this are not kept; no pinned scenario of a part has that many.
const KEPT_TREE_CALLS: usize = 32;

/// Whether `PageState::tree_calls` of `s` holds every call the test client made on the page and its parts since it opened,
/// the running one included (fewer calls than it keeps). Unlike `tree_calls_unknown` it does not read writes to the store
/// between the calls.
pub(super) fn tree_calls_all_kept(s: &PageState) -> bool {
    s.tree_calls.len() < KEPT_TREE_CALLS
}

/// Whether `PageState::tree_calls` of `s` is known, also when the test emptied other tables between the calls
/// (`TreeGap::DeletedOtherTable`).
pub(super) fn tree_calls_known_past_deletes(s: &PageState) -> bool {
    !s.tree_calls_unknown || (s.tree_gap == super::tree_gap::TreeGap::DeletedOtherTable && tree_calls_all_kept(s))
}

/// The calls the test made on page `s` since it opened, the running one last and reads of a control left out; `None` when
/// there were too many to keep.
pub(super) fn test_calls_but_reads(s: &PageState) -> Option<Vec<TestCall>> {
    (!s.test_calls_overflow).then(|| s.test_calls.iter().copied().filter(|c| *c != TestCall::Read).collect())
}

/// Whether object `object` declares no property but PageType, SourceTable, ApplicationArea, UsageCategory and Caption (which
/// run nothing and change no read) and those of `extra` (lower case).
pub(super) fn properties_within(engine: &Engine, object: usize, extra: &[&str]) -> bool {
    const PLAIN: [&str; 5] = ["pagetype", "sourcetable", "applicationarea", "usagecategory", "caption"];
    engine.program.objects[object].properties.iter().all(|(k, _)| {
        let k = k.to_ascii_lowercase();
        PLAIN.contains(&k.as_str()) || extra.contains(&k.as_str())
    })
}

/// Whether every property of `props` is one of `allowed` (by name): the allow-list a pinned shape checks the controls, tables
/// or fields it covers with.
pub(in crate::pages) fn props_in<V>(props: &[(String, V)], allowed: &[&str]) -> bool {
    props
        .iter()
        .all(|(k, _)| allowed.iter().any(|a| k.eq_ignore_ascii_case(a)))
}

/// `test_calls_but_reads` without the opens (OpenView, OpenEdit) and `Host.Filter`, which is noted as a call of its own before
/// the SetFilter on it: the host's moves and changes as `first_last_stays.rs` and `host_moves_quiet_parts.rs` read them.
pub(super) fn test_moves(s: &PageState) -> Option<Vec<TestCall>> {
    let mut calls = test_calls_but_reads(s)?;
    calls.retain(|c| {
        !matches!(
            c,
            TestCall::Page(PageMethod::OpenView | PageMethod::OpenEdit | PageMethod::Filter)
        )
    });
    Some(calls)
}

/// The pages of a pinned part scenario (see `Session::part_pages_are`): each list is what the pages of the pin declare, and
/// the pages asked may declare nothing outside it.
pub(super) struct PinnedPart<'a> {
    pub host_type: ir::PageType,
    /// The host's own triggers, lower case.
    pub host_triggers: &'a [&'a str],
    /// The part's own triggers, lower case.
    pub part_triggers: &'a [&'a str],
    /// The properties the part may declare next to the plain ones (see `PLAIN_PROPERTIES`), lower case.
    pub part_properties: &'a [&'a str],
    /// The part's controls may be bound to a page variable (else: fields of Rec only). No control of Rec has a trigger.
    pub part_variable_controls: bool,
    /// A control bound to a page variable may have an OnValidate trigger.
    pub part_variable_validate: bool,
    /// A control bound to a field of Rec may have an OnValidate trigger whose only statement is `CurrPage.Update(true)`.
    pub part_field_validate_update: bool,
    /// The part's controls may show an expression.
    pub part_expression_controls: bool,
    /// The part may have no SubPageLink.
    pub unlinked: bool,
    /// The part may be a CardPart (else a ListPart only).
    pub card_part: bool,
    /// The part control's SubPageView may filter: its filters land in the link group (`open_page_as`), on any field.
    pub view_filter: bool,
    /// The part's own SourceTableView may filter.
    pub source_view_filter: bool,
    /// The host may show other parts next to this one.
    pub sibling_parts: bool,
    /// The test's own filter (filter group 0) may be set on the part, next to the link's.
    pub user_filter: bool,
    /// The host is over a temporary source: it declares SourceTableTemporary and its Rec is temporary. Else it declares only
    /// plain properties.
    pub host_temporary: bool,
    /// The part's Rec is temporary. Else it is a stored table.
    pub part_temporary: bool,
}

/// Properties that run nothing and change no read.
pub(super) const PLAIN_PROPERTIES: [&str; 5] =
    ["pagetype", "sourcetable", "applicationarea", "usagecategory", "caption"];

/// More calls than this are not kept; a page with that many is no pinned scenario (`test_calls_overflow`).
const KEPT_CALLS: usize = 256;

/// The code and the properties of a pinned page (see `Session::page_code_is`).
pub(super) struct PinnedCode<'a> {
    /// The page's own triggers, lower case: exactly these.
    pub triggers: &'a [&'a str],
    /// The triggers of the page's controls, lower case, over all controls: exactly these (a name once per control that has it).
    pub control_triggers: &'a [&'a str],
    /// The properties the page may declare, lower case, next to PageType, SourceTable, ApplicationArea, UsageCategory and
    /// Caption (which run nothing and change no read). The predicate checks the value of each one it lists.
    pub properties: &'a [&'a str],
    /// The properties an Action control of the page may set to an expression, lower case; its other properties are
    /// literal. `None`: the page has no Action control.
    pub action_props: Option<&'a [&'a str]>,
    /// The same for a Part control. `None`: the page has no Part control.
    pub part_props: Option<&'a [&'a str]>,
    /// The source table's own triggers, lower case: exactly these, and no procedure or field trigger.
    pub table_triggers: &'a [&'a str],
    /// The page may declare action groups (an `ActionGroup` control with no binding), their actions inside the
    /// same `action_props` rule. `false`: it has none.
    pub action_groups: bool,
}

impl Session {
    /// After a rule pinned for one repro ran on the page tree of `st` (`PageState::pinned_end`), only the calls the repro makes
    /// after it are let through; `call` is the test's call on `st` (`note_test_call`), made on `control` when it names one.
    pub(super) fn refuse_after_pinned_end(
        &mut self,
        st: &St,
        call: Option<TestCall>,
        control: Option<&ControlTarget>,
    ) -> Result<(), Signal> {
        let (root, part) = Self::tree_root(st);
        // A marked log refuses a call on the served part that does more than read. The host's calls run no part code, but
        // for a Close or OK that reads the part, refused there (`unlinked_parts_read_at_end`).
        if part.is_some() && call.is_some_and(|c| !Self::call_only_reads(c)) {
            self.refuse_marked_since_open(&root)?;
        }
        if let Some(call) = call
            && self.sourceless_view_blank_insert(st, call, control)?
        {
            return Ok(());
        }
        // A closed host opens again: the open starts the progress over.
        let served = root.borrow().open && root.borrow().sourceless_filter_served;
        if served && let Some(call) = call {
            self.refuse_after_sourceless_host_filter(st, call, control)?;
        }
        let Some(end) = root.borrow().pinned_end else {
            return Ok(());
        };
        if end.no_writes && call.is_some() && root.borrow().tree_calls_unknown {
            return unsupported(end.reason);
        }
        let let_through = match call {
            // No call to the refusals (`note_test_call`): page code's own, or the order read on a served host.
            None => true,
            // A call on a part that only reads is let through also once the calls no longer tell what the part shows (a
            // write to the store between two calls): a property read, and a value read of a part over a temporary table,
            // whose rows no write to the store changes. A value read of a stored part then is refused.
            Some(c) if part.is_some() && !end.part_steps.is_empty() => {
                Self::steps_measured(st, &end)
                    || (Self::call_only_reads(c)
                        && root.borrow().tree_calls_unknown
                        && (!Self::call_reads_row(c) || self.page_rec(st).borrow().temporary))
            }
            // A call on the page itself, as its parts see it (`PartStep::Host`); one that only reads the page takes no step,
            // also once the calls no longer tell what the parts show.
            Some(c) if part.is_none() && !end.part_steps.is_empty() && Self::call_only_reads(c) => true,
            Some(_) if part.is_none() && !end.part_steps.is_empty() && Self::host_call_measured(&root, &end) => true,
            Some(TestCall::Page(PageMethod::Close)) => {
                end.close && part.is_none() && Self::ends_measured_steps(&root, &end)
            }
            Some(TestCall::Page(PageMethod::OpenView | PageMethod::OpenEdit | PageMethod::OpenNew)) => {
                end.reopen && part.is_none() && !root.borrow().open
            }
            Some(TestCall::Page(PageMethod::OK))
                if end.ok && part.is_none() && Self::ends_measured_steps(&root, &end) =>
            {
                root.borrow_mut().pinned_end = Some(PinnedEnd {
                    reopen: end.reopen,
                    ..PinnedEnd::after_ok(end.reason)
                });
                true
            }
            Some(TestCall::Page(PageMethod::First)) if end.first_ends && part.is_none() => {
                root.borrow_mut().pinned_end = None;
                true
            }
            Some(TestCall::Page(PageMethod::Next)) if end.next == NextEnd::Once && part.is_none() => {
                root.borrow_mut().pinned_end = Some(PinnedEnd {
                    next: NextEnd::Taken,
                    ..end
                });
                true
            }
            Some(TestCall::Page(PageMethod::First | PageMethod::Next | PageMethod::GoToKey | PageMethod::Filter))
                if end.walk =>
            {
                part.is_none()
            }
            Some(TestCall::Other(PageMethod::GetFilter)) if end.walk => part.is_none(),
            Some(TestCall::Other(PageMethod::SetFilter)) if end.set_filter => part.is_none(),
            Some(TestCall::Page(PageMethod::Caption)) => end.caption && part.is_none(),
            Some(TestCall::Page(PageMethod::Visible)) => end.part_visible && part.is_some(),
            Some(TestCall::Read) => self.read_let_through(st, end.reads, control) || (end.part_reads && part.is_some()),
            Some(TestCall::Other(PageMethod::Invoke)) if end.one_action && part.is_none() => {
                root.borrow_mut().pinned_end = Some(PinnedEnd {
                    one_action: false,
                    ..end
                });
                true
            }
            Some(TestCall::Other(m)) => {
                end.reads == Reads::Any && (m == PageMethod::AssertEquals || Self::field_read(m))
            }
            _ => false,
        };
        if let_through { Ok(()) } else { unsupported(end.reason) }
    }

    /// Whether the test's calls on the host of part `st` and its parts since the host opened, as `st` sees them, are the
    /// start of one of `end.part_steps` (`part_steps_past_reads`).
    fn steps_measured(st: &St, end: &PinnedEnd) -> bool {
        let Some(steps) = Self::part_steps_past_reads(st) else {
            return false;
        };
        let measured = end.part_steps.iter().any(|measured| measured.starts_with(&steps));
        // A read takes no step: only a call that does runs under the steps' assumption.
        if measured
            && !steps.is_empty()
            && let Some(a) = end.steps_assumption
        {
            al_builtins::assumptions::assume(a);
        }
        measured
    }

    /// Whether the test's Close or OK on `host`, the running call, ends calls `end.part_steps` measures: as one of its parts
    /// sees them, the calls before it are the start of one of the lists. With no lists, any calls.
    fn ends_measured_steps(host: &St, end: &PinnedEnd) -> bool {
        if end.part_steps.is_empty() {
            return true;
        }
        let parts: Vec<St> = host.borrow().parts.iter().map(|(_, p)| p.clone()).collect();
        let measured = parts.iter().any(|p| {
            Self::part_steps_past_reads(p).is_some_and(|steps| {
                steps
                    .split_last()
                    .is_some_and(|(_, before)| end.part_steps.iter().any(|measured| measured.starts_with(before)))
            })
        });
        // The Close or OK takes a step: it runs under the steps' assumption, as a call of the lists does (`steps_measured`).
        if measured && let Some(a) = end.steps_assumption {
            al_builtins::assumptions::assume(a);
        }
        measured
    }

    /// Whether the test's call on `host` itself is let through by `end.part_steps`, as one of its parts sees it.
    fn host_call_measured(host: &St, end: &PinnedEnd) -> bool {
        let parts: Vec<St> = host.borrow().parts.iter().map(|(_, p)| p.clone()).collect();
        parts.iter().any(|p| Self::steps_measured(p, end))
    }

    /// `part_steps` without the calls on the host or on the part that only read them (`call_only_reads`), whatever they
    /// answered: what `PinnedEnd::part_steps` compares (review of al-runner PR 10724: a read of the host's own control is no
    /// step).
    pub(super) fn part_steps_past_reads(part: &St) -> Option<Vec<PartStep>> {
        let mut steps = Self::part_steps(part)?;
        steps.retain(|s| {
            !matches!(s, PartStep::Host(c) | PartStep::HostNo(c) | PartStep::Own(c) | PartStep::OwnNo(c)
                if Self::call_only_reads(*c))
        });
        Some(steps)
    }

    /// Whether test call `call` only reads the page or a control (`method_only_reads`) or the filter (`filter_read`), or is
    /// the page's `Filter`, which only hands the filter out.
    pub(super) fn call_only_reads(call: TestCall) -> bool {
        match call {
            TestCall::Read => true,
            TestCall::Page(PageMethod::Filter) => true,
            TestCall::Page(m) | TestCall::Other(m) => {
                m != PageMethod::Value && (Self::method_only_reads(m) || Self::filter_read(m))
            }
            TestCall::Write(_) => false,
        }
    }

    /// Whether test call `call` reads a value of the row a control shows (`Value()`, `AssertEquals`, the `As*` methods).
    pub(super) fn call_reads_row(call: TestCall) -> bool {
        match call {
            TestCall::Read => true,
            TestCall::Page(m) | TestCall::Other(m) => m == PageMethod::AssertEquals || Self::field_read(m),
            TestCall::Write(_) => false,
        }
    }

    /// Whether `reads` lets the `Value()` read of `control` on `st` through.
    fn read_let_through(&self, st: &St, reads: Reads, control: Option<&ControlTarget>) -> bool {
        match (reads, control) {
            (Reads::Any, _) => true,
            (Reads::Values(fields), Some(ControlTarget::Control(i))) => {
                let engine = self.engine();
                matches!(page_of(&engine, st).controls[*i].binding, ir::Binding::Field(f) if fields.contains(&f))
            }
            _ => false,
        }
    }

    /// The test client calls `method` on `st`, on the page itself or on `control`; the call as the pins see it.
    pub(super) fn note_test_call(
        &self,
        st: &St,
        method: PageOp,
        control: Option<&ControlTarget>,
        args: usize,
    ) -> Option<TestCall> {
        if method.recv() == PageRecv::Page {
            return None;
        }
        let m = method.method();
        // Reading the filter's order runs no page code: after a served open on no row it is no call to the refusals.
        if m == PageMethod::Ascending && args == 0 && Self::after_served_open(&Self::tree_root(st).0) {
            return None;
        }
        Self::see_unseen_key_write(st, m);
        let call = match (control, m) {
            (None, _) => TestCall::Page(m),
            (Some(_), PageMethod::Value) if args == 0 => TestCall::Read,
            (Some(ControlTarget::Control(i)), PageMethod::Value | PageMethod::SetValue) => TestCall::Write(*i),
            (Some(_), _) => TestCall::Other(m),
        };
        let on = match control {
            Some(ControlTarget::Control(i)) => Some(*i),
            _ => None,
        };
        self.note_tree_call(st, call, on);
        if let Some(log) = self.pages.lookup_calls.borrow_mut().as_mut() {
            log.push((Rc::downgrade(st), call));
        }
        self.note_shown_vars(st, method, call, control);
        let mut s = st.borrow_mut();
        listpart_own_caption::note_new_line_call(&mut s, call);
        if s.test_calls.len() < KEPT_CALLS {
            s.test_calls.push(call);
        } else {
            s.test_calls_overflow = true;
        }
        Some(call)
    }

    /// The page `tree_calls` of `st` are kept on (`st` itself, or the host of a part) and the part's control index there.
    pub(super) fn tree_root(st: &St) -> (St, Option<usize>) {
        match st
            .borrow()
            .host
            .as_ref()
            .and_then(|(h, i)| h.upgrade().map(|h| (h, *i)))
        {
            Some((host, idx)) => (host, Some(idx)),
            None => (st.clone(), None),
        }
    }

    /// `call` on `st` joins the calls of its page tree. A write to the store since the call before it ended was made by the
    /// test between two calls: no pin does that, so the calls no longer tell what the page shows.
    fn note_tree_call(&self, st: &St, call: TestCall, control: Option<usize>) {
        let (root, part) = Self::tree_root(st);
        self.moved_rec_unmark_row_one(st, &root, call, control);
        let nested = root.borrow().host.is_some();
        let validated = match call {
            TestCall::Write(i) => self.moved_rec_validated_write(st, i),
            _ => None,
        };
        let plain_write = match call {
            TestCall::Write(i) => self.runs_only_the_write(st, i) || validated.is_some(),
            _ => false,
        };
        let served = match (call, control) {
            (TestCall::Write(_), _) if validated.is_some_and(WriteCode::calls_part) => Served::PartCall,
            (TestCall::Other(PageMethod::Invoke), Some(i)) if self.moved_rec_action_served(st, i) => Served::Action,
            (TestCall::Page(PageMethod::Cancel), None) if self.moved_rec_cancel_no_op(st) => Served::NoOp,
            _ => Served::No,
        };
        let typed_over =
            (part.is_none() && plain_write).then(|| self.page_rec(&root).borrow().fields.clone().into_vec());
        let empty_action = control.is_some_and(|i| self.action_does_nothing(st, i));
        st.borrow_mut().validation_left.call_started(call, empty_action);
        if part.is_some() {
            root.borrow_mut().validation_left.looked_at();
        }
        let mark = self.write_mark();
        let page = self.gap_page_view(&root);
        let stepped_up = Self::stepped_up(st);
        let mut r = root.borrow_mut();
        if nested || part.is_some() || r.tree_calls_mark.is_some_and(|m| m != mark) {
            r.tree_calls_eventful = true;
        }
        let written = r.tree_calls_mark.is_some_and(|m| m != mark);
        r.tree_call_set.started(part, call, control.is_some(), written);
        if r.tree_calls_mark.is_some_and(|m| m != mark) {
            r.calls_after_open.mark_unmeasured();
            let inserts_only = r
                .tree_call_end
                .is_some_and(|end| self.inserts_only_since(end, page.as_ref()));
            let deleted_other_table = r
                .tree_call_end
                .is_some_and(|end| self.deletes_other_table_since(end, page.as_ref()));
            r.tree_gap = r.tree_gap.then(r.tree_calls.len(), inserts_only, deleted_other_table);
            r.tree_calls_unknown = true;
        }
        // Before the first call there is no call's mark to compare with: the open's is.
        let written_since_open = r.close_calls.opened_at.is_some_and(|(opened, unstamped)| {
            (r.tree_calls_mark.is_none() && opened != mark) || unstamped != self.writes.unstamped()
        });
        let written_unmeasured = nested || written || written_since_open;
        Self::note_close_call(&mut r, part, call, control, written_unmeasured);
        if nested || r.tree_calls.len() >= KEPT_TREE_CALLS {
            r.tree_calls_unknown = true;
        }
        let kind = Self::after_open_call(part.is_some(), call, control, plain_write, served);
        // A part the host's OnValidate moved Rec of shows its client row until a call that is no value read or Close
        // (`moved_rec_actions.rs` `moved_rec_after_part_call`).
        if !matches!(kind, AfterOpenCall::Read | AfterOpenCall::Close) {
            for (_, p) in &r.parts {
                p.borrow_mut().client_row = None;
            }
        }
        if kind == AfterOpenCall::PartStep && !Self::moved_rec_part_step_measured(&r.parts, part, call) {
            r.calls_after_open.leave_steps();
        }
        // The cells' second refill starts with `Rec.Reset()`: no filter is left on the part's Rec when the test filters.
        if part.is_some()
            && call == TestCall::Other(PageMethod::SetFilter)
            && matches!(r.probe_calls, ProbeCalls::Acted(Round::Second) | ProbeCalls::Refilled)
            && !self.page_rec(st).borrow().filters.is_empty()
        {
            r.probe_calls = ProbeCalls::Broken;
        }
        // A call that starts while another one still runs (a handler reads the part): no probe has one.
        if r.probe_call.is_some() {
            r.probe_calls = ProbeCalls::Broken;
        }
        r.probe_call = Some((part.is_some(), call));
        r.calls_after_open.started(kind, stepped_up);
        r.fields_typed_over = typed_over;
        r.tree_call_running = r.tree_calls.len() < KEPT_TREE_CALLS;
        if r.tree_calls.len() < KEPT_TREE_CALLS {
            r.tree_calls.push(TreeCall {
                part,
                call,
                control,
                no: false,
                failed: false,
            });
        }
    }

    /// The test's call `method` on `st` ended with `result`: its answer, whether it raised, and the store's write mark are noted.
    /// A call of the page's own code (`CurrPage.Update` inside a trigger) is no test call (`note_test_call`): the test's call
    /// that runs it still runs.
    pub(super) fn test_call_ended(&self, method: PageOp, st: &St, result: &Result<Value, Signal>) {
        if method.recv() == PageRecv::Page {
            return;
        }
        let (root, _) = Self::tree_root(st);
        let stepped_up = Self::stepped_up(st);
        let typed_over = root.borrow_mut().fields_typed_over.take();
        let value_changed = typed_over.is_some_and(|before| {
            let after = self.page_rec(&root).borrow().fields.clone().into_vec();
            !before.iter().zip(&after).all(|(b, a)| b.identical(a))
        });
        let no = matches!(result, Ok(Value::Boolean(false)));
        let pending = root.borrow_mut().probe_call.take();
        if let Some((_, call)) = pending {
            st.borrow_mut().validation_left.call_ended(call, result.is_ok() && !no);
        }
        if let Some((on_part, call)) = pending
            && let Some(insert) = root.borrow_mut().blank_insert.as_mut()
        {
            insert.note_call(on_part, call);
            if result.is_err() {
                insert.note_error();
            }
        }
        let progress = pending.map(|(on_part, call)| {
            let next = root.borrow().probe_calls.after(on_part, call, no);
            match next {
                _ if result.is_err() => ProbeCalls::Broken,
                ProbeCalls::Filtered(Round::First) if !self.filtered_the_shown_column(st) => ProbeCalls::Broken,
                next => next,
            }
        });
        let mut r = root.borrow_mut();
        if value_changed {
            r.calls_after_open.mark_host_value_changed();
        }
        r.tree_calls_mark = Some(self.write_mark());
        r.tree_call_end = Some(self.call_end());
        r.tree_call_running = false;
        if let Some(progress) = progress {
            r.probe_calls = progress;
        }
        (r.calls_after_open).ended(no, result.is_err(), stepped_up);
        // A value read that gives false answers no question of a move.
        if result.is_err() || (no && !pending.is_some_and(|(_, call)| Self::call_reads_row(call))) {
            r.close_calls.unmeasured = true;
        }
        r.tree_call_set.ended(method.method(), no || result.is_err());
        if result.is_err() || no {
            r.tree_calls_eventful = true;
        }
        if result.is_err()
            && let Some(last) = r.tree_calls.last_mut()
        {
            last.failed = true;
        }
        if no && let Some(last) = r.tree_calls.last_mut() {
            last.no = true;
        }
        drop(r);
        match result {
            Ok(_) => self.shown_vars_refreshed(st, method),
            Err(_) => self.shown_vars_unmeasured(st),
        }
    }

    /// Page `st` holds the rows its Previous on the top row held stepped up to (`held_above.rs` `previous_on_top_row_held`).
    fn stepped_up(st: &St) -> bool {
        let held = st.borrow().window_held_above;
        matches!(
            held.and_then(|h| h.previous_on_top_row),
            Some(PreviousOnTopRow::SteppedUp { .. })
        )
    }

    /// The test's call on the host of `part` itself that runs now (`PageState::tree_call_running`); `None` when no call on the
    /// host runs, when the calls do not tell (`PageState::tree_calls_unknown`), and for a page that is no direct part of a
    /// top-level page.
    pub(super) fn running_host_call(part: &St) -> Option<TestCall> {
        let (host, idx) = Self::tree_root(part);
        idx?;
        let h = host.borrow();
        if h.host.is_some() || h.tree_calls_unknown || !h.tree_call_running {
            return None;
        }
        h.tree_calls.last().filter(|c| c.part.is_none()).map(|c| c.call)
    }

    /// The calls the test made on the host of `part` and on its parts since the host opened, as `part` sees them, the running
    /// one last. `None` when the calls do not tell what the page shows (`PageState::tree_calls_unknown`), and for a page
    /// that is no direct part of a top-level page.
    pub(super) fn part_steps(part: &St) -> Option<Vec<PartStep>> {
        let (host, idx) = Self::tree_root(part);
        let idx = idx?;
        let h = host.borrow();
        if h.host.is_some() || h.tree_calls_unknown {
            return None;
        }
        let read = |c: &TestCall| match c {
            // `P.Part.Filter` only hands out the filter.
            TestCall::Read | TestCall::Page(PageMethod::Filter) => true,
            TestCall::Other(m) => *m == PageMethod::GetFilter || Self::field_read(*m),
            _ => false,
        };
        Some(
            h.tree_calls
                .iter()
                .filter(|c| !(c.part == Some(idx) && read(&c.call)))
                .map(|c| match c.part {
                    None if c.no => PartStep::HostNo(c.call),
                    None => PartStep::Host(c.call),
                    Some(i) if i != idx => PartStep::Sibling,
                    Some(_) if c.no => PartStep::OwnNo(c.call),
                    Some(_) => PartStep::Own(c.call),
                })
                .collect(),
        )
    }

    /// Whether page `p` declares no trigger outside `triggers` and no property outside the plain ones and `properties` (lower
    /// case), has no page extension and no event subscriber, and its controls come from the page itself, with literal
    /// properties and no extension trigger.
    pub(super) fn page_declares_within(&self, p: &St, triggers: &[&str], properties: &[&str]) -> bool {
        let engine = self.engine();
        let object = p.borrow().object as usize;
        let page = page_of(&engine, p);
        page.triggers.iter().all(|(n, _)| triggers.contains(&n.as_str()))
            && page.extensions.is_empty()
            && page.ext_triggers.is_empty()
            && !engine.events.any_subscriber_of(object)
            && engine.program.objects[object].properties.iter().all(|(k, _)| {
                let k = k.to_ascii_lowercase();
                PLAIN_PROPERTIES.contains(&k.as_str()) || properties.contains(&k.as_str())
            })
            && page.controls.iter().all(|c| {
                c.owner.is_none()
                    && c.ext_triggers.is_empty()
                    && c.props.iter().all(|(_, v)| matches!(v, ir::PropVal::Lit(_)))
            })
    }

    /// Whether page `p` declares a SourceTableView with a `where`.
    pub(super) fn view_filters_rows(&self, p: &St) -> bool {
        let object = p.borrow().object as usize;
        self.object_property(object, "SourceTableView")
            .is_some_and(|v| v.to_ascii_lowercase().contains("where"))
    }

    /// Whether the table of the page's Rec has no table extension and no event subscriber.
    pub(super) fn unextended_table(&self, st: &St) -> Result<bool, Signal> {
        let engine = self.engine();
        let object = self.table(&self.page_rec(st))?.object as usize;
        Ok(engine.program.objects[object]
            .table
            .as_ref()
            .is_some_and(|x| x.extensions.is_empty())
            && !engine.events.any_subscriber_of(object))
    }

    /// Whether `part` and its host are pages as `pin` lists them, every fact required:
    /// - the host: a top-level page of `pin.host_type` that declares no property but the plain ones and no trigger outside
    ///   `pin.host_triggers`; its controls are fields of Rec without a trigger, groups and this one part (other parts with
    ///   `pin.sibling_parts`);
    /// - the part: a ListPart (with `pin.card_part` also a CardPart) with a SourceTable that declares no property outside `pin.part_properties` and no trigger outside
    ///   `pin.part_triggers`; its controls are a repeater and fields of Rec without a trigger (with
    ///   `pin.part_variable_controls` also page variables, with `pin.part_variable_validate` an OnValidate trigger on them,
    ///   with `pin.part_expression_controls` also expressions);
    /// - neither page has a page extension or an event subscriber, and neither does the part's source table have a table
    ///   extension or a subscriber;
    /// - the part control: a SubPageLink of `field(..)` entries only, on the leading fields of the part's primary key in
    ///   their order (none at all with `pin.unlinked`), no Provider, and a SubPageView that only sorts (no `where`; with
    ///   `pin.view_filter` any); the part's own SourceTableView only sorts (with `pin.source_view_filter` any);
    /// - the part's Rec: a stored table (with `pin.part_temporary` a temporary one), no marks, and no filter in any filter
    ///   group but the link's on the link's fields (with `pin.view_filter` on any field, with `pin.user_filter` also the
    ///   test's own, filter group 0).
    pub(super) fn part_pages_are(&self, part: &St, pin: &PinnedPart) -> Result<bool, Signal> {
        let (host, Some(idx)) = Self::tree_root(part) else {
            return Ok(false);
        };
        if host.borrow().host.is_some() {
            return Ok(false);
        }
        let engine = self.engine();
        let object_of = |p: &St| p.borrow().object as usize;
        let page_type = |p: &St| engine.object_facts[object_of(p)].page_type.clone();
        let declares_within =
            |p: &St, triggers: &[&str], properties: &[&str]| self.page_declares_within(p, triggers, properties);
        let plain_field = |c: &ir::Control| matches!(c.binding, ir::Binding::Field(_)) && c.triggers.is_empty();
        let host_page = page_of(&engine, &host);
        let host_properties: &[&str] = if pin.host_temporary {
            &["sourcetabletemporary"]
        } else {
            &[]
        };
        let host_ok = page_type(&host) == Some(pin.host_type.clone())
            && declares_within(&host, pin.host_triggers, host_properties)
            && (!pin.host_temporary || (self.has_source(&host) && self.page_rec(&host).borrow().temporary))
            && host_page.controls.iter().enumerate().all(|(i, c)| match c.kind {
                ir::ControlKind::Group => true,
                ir::ControlKind::Field => plain_field(c),
                ir::ControlKind::Part => i == idx || pin.sibling_parts,
                _ => false,
            });
        let part_page = page_of(&engine, part);
        let part_type_ok = |t: &str| t == "listpart" || (pin.card_part && t == "cardpart");
        // A part page without a SourceTable has no Rec to read below.
        let part_ok = self.has_source(part)
            && matches!(page_type(part), Some(ir::PageType::Other(t)) if part_type_ok(&t))
            && declares_within(part, pin.part_triggers, pin.part_properties)
            && part_page.controls.iter().all(|c| match c.kind {
                ir::ControlKind::Repeater => true,
                ir::ControlKind::Field => match c.binding {
                    ir::Binding::Field(_) => {
                        c.triggers.is_empty()
                            || (pin.part_field_validate_update
                                && matches!(c.triggers.as_slice(), [(n, r)] if n == "onvalidate"
                                    && matches!(code_stmts(&engine.program, object_of(part), *r).as_slice(),
                                        [s] if is_curr_page_update_with(s, part_page.curr_page_slot, Some(true)))))
                    }
                    ir::Binding::Var(_) => {
                        pin.part_variable_controls
                            && (c.triggers.is_empty()
                                || (pin.part_variable_validate && c.triggers.iter().all(|(n, _)| n == "onvalidate")))
                    }
                    ir::Binding::Expr(_) => pin.part_expression_controls && c.triggers.is_empty(),
                    _ => false,
                },
                _ => false,
            });
        if !host_ok || !part_ok {
            return Ok(false);
        }
        let rec = self.page_rec(part);
        let table = self.table(&rec)?;
        let table_ok = self.unextended_table(part)?;
        let sorts_only = |view: Option<&str>| view.is_none_or(|v| !v.to_ascii_lowercase().contains("where"));
        let link = host_page.controls[idx].part_link.as_ref();
        let link_fields: Option<Vec<usize>> = match link {
            None => Some(Vec::new()),
            Some(l) => l
                .entries
                .iter()
                .map(|e| match e {
                    ir::LinkEntry::Field(part_field, _) => Some(*part_field),
                    _ => None,
                })
                .collect(),
        };
        let Some(link_fields) = link_fields else {
            return Ok(false);
        };
        let key = &table.keys[0];
        let link_ok = link.is_none_or(|l| l.provider.is_none() && (pin.view_filter || sorts_only(l.view.as_deref())))
            && if link_fields.is_empty() {
                pin.unlinked
            } else {
                link_fields.len() < key.len() && key[..link_fields.len()] == link_fields[..]
            }
            && (pin.source_view_filter
                || sorts_only(
                    engine.program.objects[object_of(part)]
                        .properties
                        .iter()
                        .find(|(k, _)| k.eq_ignore_ascii_case("SourceTableView"))
                        .map(|(_, v)| v.as_str()),
                ));
        let r = rec.borrow();
        let rec_ok = r.temporary == pin.part_temporary
            && !r.marked_only
            && r.filters.iter().all(|f| {
                (f.group == super::parts::LINK_GROUP && (pin.view_filter || link_fields.contains(&f.field)))
                    || (pin.user_filter && f.group == 0)
                    // The group the part's own SourceTableView filters in.
                    || (pin.source_view_filter
                        && f.group == super::filter_enum::VIEW_GROUP
                        && self.view_filters_rows(part))
            });
        Ok(table_ok && link_ok && rec_ok)
    }

    /// The calls the test made on the page since it opened, the running one last; `None` when there were too many to keep.
    pub(super) fn test_calls(st: &St) -> Option<Vec<TestCall>> {
        let s = st.borrow();
        (!s.test_calls_overflow).then(|| s.test_calls.clone())
    }

    /// Whether every call the test client made on `st` since it opened is one of `kinds`, made on the page itself, answered
    /// Yes or nothing (the running one is not ended yet), with no write by the test between two calls. Unlike `tree_calls` it
    /// holds for any number of calls: a count of calls is no shape (CLAUDE.md rule 3).
    pub(super) fn test_calls_since_open_only(st: &St, kinds: &[TestCall]) -> bool {
        let s = st.borrow();
        s.host.is_none() && !s.tree_calls_eventful && s.tree_call_set.all(|_, c| kinds.contains(&c))
    }

    /// The calls the test made on the top-level page `st` since it opened, the running one last, when every call before the
    /// running one ended as a pinned call does: it answered Yes or nothing and raised no error (`TreeCall::no`,
    /// `TreeCall::failed`). `None` for a part, after a call on a part, and when the calls do not tell what the page shows
    /// (`PageState::tree_calls_unknown`: test code wrote to the store between two calls, or too many calls to keep).
    pub(super) fn test_calls_all_succeeded(st: &St) -> Option<Vec<TestCall>> {
        Self::calls_all_succeeded(st, false)
    }

    /// [`Session::test_calls_all_succeeded`] for the one reader of `trapped_static_list_line`: two calls, with the Insert of
    /// one gap after a `New()` between them (`TreeGap::OneInsert`, `tree_gap.rs`) no longer making the calls unknown.
    pub(super) fn test_calls_all_succeeded_over_inserts(st: &St) -> Option<Vec<TestCall>> {
        Self::calls_all_succeeded(st, true)
    }

    fn calls_all_succeeded(st: &St, over_inserts: bool) -> Option<Vec<TestCall>> {
        let s = st.borrow();
        let gap_only = over_inserts
            && matches!(s.tree_calls.as_slice(), [first, _] if first.call == TestCall::Page(PageMethod::New))
            && s.tree_gap == super::tree_gap::TreeGap::OneInsert { after: 1 };
        if s.host.is_some() || (s.tree_calls_unknown && !gap_only) {
            return None;
        }
        let (_, earlier) = s.tree_calls.split_last()?;
        let pinned = s.tree_calls.iter().all(|c| c.part.is_none()) && earlier.iter().all(|c| !c.no && !c.failed);
        pinned.then(|| s.tree_calls.iter().map(|c| c.call).collect())
    }

    /// Whether the only code the page and its source table can run is what `pin` lists, and the page declares no property
    /// outside `pin.properties`:
    /// - the page's own triggers are exactly `pin.triggers`; no page extension extends it; nothing subscribes to an event of it;
    /// - every control is the repeater, a group or a field bound to a field of Rec (no variable or expression source; an action
    ///   only with `pin.action_props`, a part only with `pin.part_props`), declared by the page itself, with literal properties
    ///   but the ones those two list; the control triggers are exactly `pin.control_triggers`; no extension adds one;
    /// - the source table's triggers are exactly `pin.table_triggers`; it has no procedure, no field trigger, no table extension
    ///   and no subscriber.
    pub(super) fn page_code_is(&self, st: &St, pin: &PinnedCode) -> Result<bool, Signal> {
        if !self.page_own_code_is(st, pin) {
            return Ok(false);
        }
        let table = self.table(&self.page_rec(st))?.object as usize;
        Ok(self.table_code_is(table, pin.table_triggers))
    }

    /// The page half of `page_code_is`: its first two points, the source table not read (`pin.table_triggers` unused).
    pub(super) fn page_own_code_is(&self, st: &St, pin: &PinnedCode) -> bool {
        let engine = self.engine();
        let object = st.borrow().object as usize;
        let page = page_of(&engine, st);
        let same_names = |have: Vec<&str>, want: &[&str]| {
            let mut have = have;
            let mut want = want.to_vec();
            have.sort_unstable();
            want.sort_unstable();
            have == want
        };
        let page_code = same_names(page.triggers.iter().map(|(n, _)| n.as_str()).collect(), pin.triggers)
            && page.extensions.is_empty()
            && page.ext_triggers.is_empty()
            && !engine.events.any_subscriber_of(object);
        let properties = properties_within(&engine, object, pin.properties);
        let controls = page.controls.iter().all(|c| {
            let kind = match c.kind {
                ir::ControlKind::Repeater | ir::ControlKind::Group => c.binding == ir::Binding::None,
                ir::ControlKind::Field => matches!(c.binding, ir::Binding::Field(_)),
                ir::ControlKind::Action => pin.action_props.is_some() && c.binding == ir::Binding::None,
                ir::ControlKind::ActionGroup => {
                    pin.action_props.is_some() && pin.action_groups && c.binding == ir::Binding::None
                }
                ir::ControlKind::Part => pin.part_props.is_some() && c.binding == ir::Binding::None,
                _ => false,
            };
            let expressions = match c.kind {
                ir::ControlKind::Action => pin.action_props,
                ir::ControlKind::Part => pin.part_props,
                _ => None,
            };
            kind && c.owner.is_none()
                && c.ext_triggers.is_empty()
                && c.props.iter().all(|(k, v)| {
                    matches!(v, ir::PropVal::Lit(_))
                        || expressions.is_some_and(|e| e.contains(&k.to_ascii_lowercase().as_str()))
                })
        }) && same_names(
            page.controls
                .iter()
                .flat_map(|c| c.triggers.iter().map(|(n, _)| n.as_str()))
                .collect(),
            pin.control_triggers,
        );
        page_code && properties && controls
    }

    /// Whether page `st` declares property `name` once, as `true`.
    pub(super) fn page_property_true(&self, st: &St, name: &str) -> bool {
        self.page_property_is(st, name, "true")
    }

    /// Whether page `st` declares property `name` once, as `value`.
    pub(super) fn page_property_is(&self, st: &St, name: &str, value: &str) -> bool {
        let engine = self.engine();
        let props = &engine.program.objects[st.borrow().object as usize].properties;
        let mut found = props.iter().filter(|(k, _)| k.eq_ignore_ascii_case(name));
        matches!((found.next(), found.next()), (Some((_, v)), None) if v.trim().eq_ignore_ascii_case(value))
    }

    /// Whether a write to field `field` of table object `table` and the insert or modify of its row run no code: the table has
    /// no table trigger, the field no trigger, no table extension extends the table, and nothing subscribes to its events. The
    /// table's procedures and its other fields' triggers run only when code calls them.
    pub(super) fn table_runs_no_code_for(&self, table: usize, field: usize) -> bool {
        let engine = self.engine();
        let t = &engine.program.objects[table];
        t.routines
            .iter()
            .all(|r| !r.is_trigger || r.field.is_some_and(|f| f != field))
            && t.table.as_ref().is_some_and(|x| x.extensions.is_empty())
            && !engine.events.any_subscriber_of(table)
    }

    /// Whether every control of page `st` is a repeater or a group, a field over Rec without a trigger, or (with `actions`) an
    /// action whose only trigger is OnAction.
    pub(super) fn controls_are_rec_fields(&self, st: &St, actions: bool) -> bool {
        let engine = self.engine();
        page_of(&engine, st).controls.iter().all(|c| match c.kind {
            ir::ControlKind::Repeater | ir::ControlKind::Group => {
                c.binding == ir::Binding::None && c.triggers.is_empty()
            }
            ir::ControlKind::Field => matches!(c.binding, ir::Binding::Field(_)) && c.triggers.is_empty(),
            ir::ControlKind::Action => actions && matches!(c.triggers.as_slice(), [(n, _)] if n == "onaction"),
            _ => false,
        })
    }

    /// Whether the only code table object `table` can run is its own triggers `triggers` (lower case, exactly these): no
    /// procedure, no field trigger, no table extension and no subscriber to an event of the table.
    pub(crate) fn table_code_is(&self, table: usize, triggers: &[&str]) -> bool {
        let engine = self.engine();
        let t = &engine.program.objects[table];
        let mut names: Vec<String> = t.routines.iter().map(|r| r.name.to_ascii_lowercase()).collect();
        let mut want: Vec<String> = triggers.iter().map(|n| n.to_string()).collect();
        names.sort_unstable();
        want.sort_unstable();
        t.routines.iter().all(|r| r.is_trigger && r.field.is_none())
            && names == want
            && t.table.as_ref().is_some_and(|x| x.extensions.is_empty())
            && !engine.events.any_subscriber_of(table)
    }

    /// Whether table object `table` runs code only when code calls it: no table or field trigger, no table extension and no
    /// subscriber to an event of the table. Its procedures may exist.
    pub(crate) fn table_runs_no_trigger(&self, table: usize) -> bool {
        let engine = self.engine();
        let t = &engine.program.objects[table];
        t.routines.iter().all(|r| !r.is_trigger)
            && t.table.as_ref().is_some_and(|x| x.extensions.is_empty())
            && !engine.events.any_subscriber_of(table)
    }

    /// The stored rows of the table of `rec` that pass `filters` alone (none of `rec`'s own filters or marks): a fact the
    /// entry predicates compare with the rows their pin stored.
    pub(super) fn stored_rows_passing(
        &mut self,
        rec: &Rec,
        filters: Vec<al_builtins::filter::FieldFilter>,
    ) -> Result<i32, Signal> {
        let probe = Rc::new(RefCell::new(rec.borrow().working_copy()));
        {
            let mut rows = probe.borrow_mut();
            rows.filters = filters.into();
            rows.marks.clear();
            rows.marked_only = false;
        }
        self.ret_used = true;
        Ok(
            match self.record_op(al_builtins::record_op::RecordOp::Count, &probe, &mut [])? {
                Value::Integer(n) => n,
                _ => 0,
            },
        )
    }

    /// Whether Rec is in the plain view of a pinned page: `key` (a position in the table's key list), ascending, no filter in
    /// any group, no marks.
    pub(super) fn rec_view_is(&self, st: &St, key: usize) -> bool {
        let rec = self.page_rec(st);
        let r = rec.borrow();
        r.key == key
            && r.adhoc.is_none()
            && r.ascending
            && r.field_descending == 0
            && r.filters.is_empty()
            && !r.marked_only
    }

    /// The fields of the row `step` (1 or -1) from Rec's key in its view, read on a copy of Rec; `None` when no row is there.
    pub(super) fn neighbor_row(&mut self, rec: &Rec, step: i32) -> Result<Option<Vec<Value>>, Signal> {
        let probe = Rc::new(RefCell::new(rec.borrow().working_copy()));
        self.ret_used = true;
        let moved = matches!(
            self.record_op(al_builtins::record_op::RecordOp::Next, &probe, &mut [Value::Integer(step)])?,
            Value::Integer(n) if n == step
        );
        Ok(moved.then(|| probe.borrow().fields.to_vec()))
    }
}

impl Session {
    /// Whether the last field of the primary key of the part's table is an Integer and the SubPageLink covers every field
    /// before it (the line tables of the pins: document number, line number).
    pub(super) fn part_key_is_link_then_integer(&self, part: &St) -> Result<bool, Signal> {
        let (host, Some(idx)) = Self::tree_root(part) else {
            return Ok(false);
        };
        let engine = self.engine();
        let linked = page_of(&engine, &host).controls[idx]
            .part_link
            .as_ref()
            .map_or(0, |l| l.entries.len());
        let table = self.table(&self.page_rec(part))?;
        let key = &table.keys[0];
        Ok(key.len() == linked + 1
            && key
                .last()
                .is_some_and(|&last| matches!(table.fields[last].ty, RtType::Integer)))
    }

    /// How the host of `part` was opened: by the test's own Open call or not, its mode, modal or not, as a lookup or not.
    pub(super) fn part_host_opened(part: &St) -> Option<(bool, PageMode, bool, bool)> {
        let (host, _) = Self::tree_root(part);
        let h = host.borrow();
        h.open.then_some((h.opened_by_test, h.mode, h.modal, h.lookup))
    }
}

/// The statements of routine `r` of `object` that run code: position, assumption and `--tdd` markers left out.
pub(super) fn code_stmts(program: &ir::Program, object: usize, r: usize) -> Vec<&ir::Stmt> {
    program.objects[object]
        .routines
        .get(r)
        .map_or_else(Vec::new, |routine| {
            routine
                .body
                .stmts()
                .iter()
                .filter(|s| !matches!(s, ir::Stmt::Pos(_) | ir::Stmt::Assume(_) | ir::Stmt::TddMark(_)))
                .collect()
        })
}

/// The statements of the nested `body` (a branch, a loop body) without the position marks.
pub(super) fn without_pos(body: &[ir::Stmt]) -> Vec<&ir::Stmt> {
    body.iter().filter(|s| !matches!(s, ir::Stmt::Pos(_))).collect()
}

/// `e` calls a procedure of a codeunit that a global variable of `object` holds (`Cfg.Query('doc', CloseAction)`), not
/// as a try call.
pub(super) fn codeunit_var_call(program: &ir::Program, object: usize, e: &ir::Expr) -> bool {
    let e = match e {
        ir::Expr::Convert(_, inner) => inner,
        e => e,
    };
    match e {
        ir::Expr::Call {
            instance: Some(inst),
            try_call: false,
            ..
        } => matches!(&**inst, ir::Expr::Load(ir::Place::Global(g))
            if program.objects[object].globals.get(*g).is_some_and(|s| matches!(s.ty, RtType::Codeunit(_)))),
        _ => false,
    }
}

/// `e` calls a procedure of a codeunit that a global variable of page `object` holds, with arguments that are text built of
/// constants and fields of Rec with `+` (`Log.Add('I ' + Rec."Code" + ' ' + Rec.Name)`), and the procedure only appends to a
/// text of its codeunit (`text_log_routine`): the log call of the probe pages of corpus:"PG6 RT Trigger Return" and
/// corpus:"PG6 FL Reopen State".
pub(super) fn rec_text_log_call(program: &ir::Program, object: usize, e: &ir::Expr) -> bool {
    rec_log_call(program, object, e, &|callee, routine| {
        text_log_routine(program, callee, routine)
    })
}

/// As `rec_text_log_call`, and the procedure may also be the shared trace's Add (`trace_log_routine`): the log call of the
/// pages of corpus:"LT FB Tests" (LTFBLog.Codeunit.al:61, :89, :99 at corpus b9d177abd).
pub(super) fn rec_text_or_trace_log_call(
    sess: &crate::Session,
    object: usize,
    e: &ir::Expr,
    page_tables: &[usize],
) -> bool {
    let program = &sess.engine.program;
    rec_log_call(program, object, e, &|callee, routine| {
        text_log_routine(program, callee, routine) || trace_log_routine(&sess.engine, callee, routine, page_tables)
    })
}

fn rec_log_call(program: &ir::Program, object: usize, e: &ir::Expr, callee_ok: &dyn Fn(usize, usize) -> bool) -> bool {
    fn rec_text(rec: usize, e: &ir::Expr) -> bool {
        match e {
            ir::Expr::Const(_) => true,
            ir::Expr::Load(ir::Place::Field(base, _)) => matches!(**base, ir::Place::Global(g) if g == rec),
            ir::Expr::Binary(ir::BinOp::Add, a, b) => rec_text(rec, a) && rec_text(rec, b),
            ir::Expr::Convert(_, a) => rec_text(rec, a),
            _ => false,
        }
    }
    let Some(rec) = program.objects[object].rec_slot else {
        return false;
    };
    codeunit_var_call(program, object, e)
        && matches!(e, ir::Expr::Call { object: callee, routine, args, .. }
            if callee_ok(*callee, *routine)
                && args.iter().all(|a| matches!(a, ir::Arg::Value(v) if rec_text(rec, v))))
}

/// Routine `routine` of `callee` is a procedure of a codeunit that only appends text to one Text global of the codeunit: it has
/// value parameters only, no local variable and no return value, and each statement is `G += <text>` or
/// `if G <> <constant> then G += <text>;`, the text built of constants and the parameters with `+`. The log procedures of the
/// pins: corpus:"LT CC Log"/Add (`Buffer += Entry + ';'`),
/// corpus:"PG6 RT Log"/Add (`Lines += Line + '; '`) and
/// corpus:"PG6 FL Log"/Add (`if Entries <> '' then Entries += ' '; Entries += Line;`).
pub(super) fn text_log_routine(program: &ir::Program, callee: usize, routine: usize) -> bool {
    fn text(params: usize, e: &ir::Expr) -> bool {
        match e.unconverted() {
            ir::Expr::Const(ir::Const::Text(_)) => true,
            ir::Expr::Load(ir::Place::Local(l)) => *l < params,
            ir::Expr::Binary(ir::BinOp::Add, a, b) => text(params, a) && text(params, b),
            _ => false,
        }
    }
    let o = &program.objects[callee];
    let Some(r) = o.routines.get(routine) else {
        return false;
    };
    let plain = o.kind == ir::ObjKind::Codeunit
        && !r.is_trigger
        && r.ret.is_none()
        && r.locals.len() == r.params
        && r.by_var.iter().all(|v| !v);
    let is_log = |g: usize| o.globals.get(g).is_some_and(|s| matches!(s.ty, RtType::Text(_)));
    // `G += <text>`: the global it appends to.
    let append = |s: &ir::Stmt| match s {
        ir::Stmt::Assign(ir::Place::Global(g), e) => match e.unconverted() {
            ir::Expr::Binary(ir::BinOp::Add, a, b)
                if matches!(a.unconverted(), ir::Expr::Load(ir::Place::Global(h)) if h == g) && text(r.params, b) =>
            {
                Some(*g)
            }
            _ => None,
        },
        _ => None,
    };
    let stmts = code_stmts(program, callee, routine);
    let mut log = None;
    let mut same_log = |g: Option<usize>| match (g, log) {
        (Some(g), None) if is_log(g) => {
            log = Some(g);
            true
        }
        (Some(g), Some(l)) => g == l,
        _ => false,
    };
    plain
        && !stmts.is_empty()
        && stmts.iter().all(|s| match s {
            ir::Stmt::If(ir::Expr::Binary(ir::BinOp::Ne, a, b), then, otherwise) => {
                let then = without_pos(then);
                let tested = match (a.unconverted(), b.unconverted()) {
                    (ir::Expr::Load(ir::Place::Global(g)), ir::Expr::Const(ir::Const::Text(_))) => Some(*g),
                    _ => None,
                };
                otherwise.is_empty() && same_log(tested) && matches!(then.as_slice(), [one] if same_log(append(one)))
            }
            s => same_log(append(s)),
        })
}

/// `e` is log text: text constants, `Format(x)` of a value `formatted` accepts and the values `leaf` accepts, joined with `+`.
pub(super) fn log_text(e: &ir::Expr, formatted: &dyn Fn(&ir::Expr) -> bool, leaf: &dyn Fn(&ir::Expr) -> bool) -> bool {
    match e.unconverted() {
        ir::Expr::Const(ir::Const::Text(_)) => true,
        ir::Expr::Binary(ir::BinOp::Add, a, b) => log_text(a, formatted, leaf) && log_text(b, formatted, leaf),
        ir::Expr::Builtin {
            id,
            receiver: None,
            args,
            ..
        } if id.written_base() == al_builtins::builtin_id::ids::SYSTEM_FORMAT_1 => {
            matches!(args.as_slice(), [ir::Arg::Value(v)] if formatted(v.unconverted()))
        }
        e => leaf(e),
    }
}

/// Statement `s` of routine `routine` is a log call (`Log.Add('T-I ' + Format("Line No."))`): a procedure that only appends
/// text (`text_log_routine`) of a codeunit in a local variable, not as a try call, with one argument that is `log_text`.
pub(super) fn log_call(
    program: &ir::Program,
    routine: &ir::Routine,
    s: &ir::Stmt,
    formatted: &dyn Fn(&ir::Expr) -> bool,
    leaf: &dyn Fn(&ir::Expr) -> bool,
) -> bool {
    log_call_to(routine, s, formatted, leaf, &|callee, r| {
        text_log_routine(program, callee, r)
    })
}

/// As `log_call`, and the procedure may also be the shared trace's Add (`trace_log_routine`): the next corpus pin's trigger
/// code of the parts of corpus:"PG SR Split Key RunModal" calls it (tests/al-language/objects/page/properties/autosplitkey/
/// PGSRLog.Codeunit.al:42 at corpus ae228e042).
pub(super) fn log_or_trace_call(
    engine: &crate::Engine,
    page_tables: &[usize],
    routine: &ir::Routine,
    s: &ir::Stmt,
    formatted: &dyn Fn(&ir::Expr) -> bool,
    leaf: &dyn Fn(&ir::Expr) -> bool,
) -> bool {
    log_call_to(routine, s, formatted, leaf, &|callee, r| {
        text_log_routine(&engine.program, callee, r) || trace_log_routine(engine, callee, r, page_tables)
    })
}

fn log_call_to(
    routine: &ir::Routine,
    s: &ir::Stmt,
    formatted: &dyn Fn(&ir::Expr) -> bool,
    leaf: &dyn Fn(&ir::Expr) -> bool,
    callee_ok: &dyn Fn(usize, usize) -> bool,
) -> bool {
    let ir::Stmt::Expr(ir::Expr::Call {
        object,
        routine: callee,
        instance: Some(instance),
        args,
        try_call: false,
    }) = s
    else {
        return false;
    };
    matches!(&**instance, ir::Expr::Load(ir::Place::Local(l))
        if routine.locals.get(*l).is_some_and(|s| s.ty == RtType::Codeunit(*object as u32)))
        && callee_ok(*object, *callee)
        && matches!(args.as_slice(), [ir::Arg::Value(v)] if log_text(v, formatted, leaf))
}

/// `e` reads a field of the record in global `slot`.
pub(super) fn field_of(e: &ir::Expr, slot: usize) -> Option<usize> {
    match e {
        ir::Expr::Load(ir::Place::Field(base, f)) if matches!(**base, ir::Place::Global(g) if g == slot) => Some(*f),
        _ => None,
    }
}

/// The declaration of the shared trace's entry table, as `table_lines` writes it (SHTrace.Codeunit.al, table "SH Trace Entry",
/// at corpus b9d177abd): an AutoIncrement Integer field, the Text[250] field the trace's Add assigns, and the clustered key on
/// the first.
const TRACE_ENTRY_TABLE: &[&str] = &[
    "DataClassification = SystemMetadata",
    "field 1 \"Seq\": Integer AutoIncrement",
    "field 2 \"Line\": Text[250]",
    "key \"Seq\" {Clustered=true}",
];

/// Routine `routine` of `callee` is the Add of the shared trace codeunit, as the corpus declares it (SHTrace.Codeunit.al:
/// codeunit "SH Trace" and its Add, :48-56, at corpus b9d177abd), compared by structure and not by id or name: a SingleInstance
/// codeunit with a compiled Add of one Text value parameter with no bound, one local record variable, no return value, no attribute,
/// exactly two statements: `<List of [Text] global, elements with no bound>.Add(<parameter>)` (a bounded one raises on a
/// longer line, which the trace never does; the trace's declarations at :13 and :48 at corpus ae228e042), then
/// `if <Boolean global> then begin <local>.<field> := CopyStr(<parameter>, 1, <length of the field>); <local>.Insert(); end;`.
/// The local's table is declared as the trace's entry table (`TRACE_ENTRY_TABLE`: key, AutoIncrement, the assigned field and
/// its length), is none of `page_tables` (the tables the rule's pages read: source, part, header, lookup) and neither it nor the
/// codeunit has a subscriber.
/// The Boolean is never on: nothing in the program sets it (`trace_boolean::never_on`; no case of the pinned corpus calls
/// `WriteTable(true)`, corpus b9d177abd), so the answer does not depend on when it is asked; a program that can set it keeps
/// the answer of main. With it off the call changes nothing a page shows: the pins that
/// call it are the corpus cases of the issue 11008 (PGORLogH.Codeunit.al:540, OpenNewTempOnOpenPageRow.al:348,
/// PGR7820Log.Codeunit.al:146, ListValidateViewReads.al:443, LTFBLog.Codeunit.al:136 at corpus b9d177abd), which have the same
/// asserts as the private log they replaced.
pub(crate) fn trace_log_routine(engine: &crate::Engine, callee: usize, routine: usize, page_tables: &[usize]) -> bool {
    let program = &engine.program;
    let o = &program.objects[callee];
    let Some(r) = o.routines.get(routine) else {
        return false;
    };
    let plain = o.kind == ir::ObjKind::Codeunit
        && !o.uncompiled
        && engine.object_facts[callee].single_instance
        && !r.is_trigger
        && r.ret.is_none()
        && r.attributes.is_empty()
        && r.params == 1
        && r.by_var == [false]
        && r.locals.len() == 2
        && matches!(r.locals[0].ty, RtType::Text(None));
    let Some(RtType::Record(table, false)) = r.locals.get(1).map(|l| &l.ty) else {
        return false;
    };
    let table = *table as usize;
    let global = |g: usize, want: fn(&RtType) -> bool| o.globals.get(g).is_some_and(|s| want(&s.ty));
    let param = |e: &ir::Expr| matches!(e.unconverted(), ir::Expr::Load(ir::Place::Local(0)));
    let int = |a: &ir::Arg, v: i32| matches!(a, ir::Arg::Value(ir::Expr::Const(ir::Const::Integer(i))) if *i == v);
    let stmts = code_stmts(program, callee, routine);
    let [
        ir::Stmt::Expr(ir::Expr::Builtin {
            id: add,
            receiver: Some(list),
            args: add_args,
            ..
        }),
        ir::Stmt::If(ir::Expr::Load(ir::Place::Global(on)), then, otherwise),
    ] = stmts.as_slice()
    else {
        return false;
    };
    let then = without_pos(then);
    let [
        ir::Stmt::Assign(ir::Place::Field(base, field), copy),
        ir::Stmt::Expr(ir::Expr::Builtin {
            id: insert,
            receiver: Some(rec),
            args: insert_args,
            ..
        }),
    ] = then.as_slice()
    else {
        return false;
    };
    // The assigned field is a Text of the length the CopyStr constant cuts to.
    let length = |t: &ir::Object| match t.table.as_ref().and_then(|t| t.fields.get(*field)).map(|f| &f.ty) {
        Some(RtType::Text(Some(n))) => i32::try_from(*n).ok(),
        _ => None,
    };
    plain
        && *add == ids::LIST_ADD_1
        && matches!(&**list, ir::Arg::Ref(ir::Place::Global(g)) if global(*g, |t| matches!(t, RtType::List(i) if matches!(**i, RtType::Text(None)))))
        && matches!(add_args.as_slice(), [ir::Arg::Value(e)] if param(e))
        && global(*on, |t| matches!(t, RtType::Boolean))
        && otherwise.is_empty()
        && matches!(**base, ir::Place::Local(1))
        && matches!(copy.unconverted(), ir::Expr::Builtin { id, receiver: None, args, .. }
            if *id == ids::TEXT_COPYSTR_1
                && matches!(args.as_slice(), [ir::Arg::Value(e), one, ir::Arg::Value(ir::Expr::Const(ir::Const::Integer(n)))]
                    if param(e) && int(one, 1) && Some(*n) == length(&program.objects[table])))
        && *insert == ids::RECORD_INSERT_1
        && matches!(&**rec, ir::Arg::Ref(ir::Place::Local(1)))
        && insert_args.is_empty()
        && !page_tables.contains(&table)
        && table_lines(program, table, &mut Vec::new())
            .is_some_and(|l| l.iter().map(String::as_str).eq(TRACE_ENTRY_TABLE.iter().copied()))
        && !engine.events.any_subscriber_of(callee)
        && !engine.events.any_subscriber_of(table)
        && super::trace_boolean::never_on(engine, callee, *on)
}

/// Whether trigger `name` (routine `r`) of page `object` has the body the pages of the close-errors fixtures give it
/// (corpus:page:"CEM Card"/OnModifyRecord, corpus:page:"CEM Card"/OnInsertRecord, corpus:page:"CEM Card"/OnQueryClosePage, corpus:page:"CEM Card"/OnClosePage CEM Card, corpus:page:"CEM Doc"/OnModifyRecord, corpus:page:"CEM Doc"/OnQueryClosePage, corpus:page:"CEM Doc"/OnClosePage CEM Doc): OnModifyRecord and OnInsertRecord call a procedure of a codeunit
/// variable, then `exit(true)`; OnQueryClosePage is the `exit` of such a call; OnClosePage is such a call. `false` for
/// every other trigger and body.
pub(super) fn cem_trigger_body(program: &ir::Program, object: usize, name: &str, r: usize) -> bool {
    cem_trigger_call(program, object, name, r).is_some()
}

/// The call of a procedure of a codeunit variable in trigger `name` (routine `r`) of page `object`, when the trigger has
/// the body of `cem_trigger_body`; `None` for every other trigger and body.
pub(super) fn cem_trigger_call<'p>(
    program: &'p ir::Program,
    object: usize,
    name: &str,
    r: usize,
) -> Option<&'p ir::Expr> {
    let call = |e: &'p ir::Expr| codeunit_var_call(program, object, e).then_some(e);
    let mut stmts = code_stmts(program, object, r);
    // The lowering ends a trigger with a return value by an `exit` of its default, unreachable after an `exit`.
    if let [.., ir::Stmt::Exit(Some(_)), ir::Stmt::Exit(Some(_))] = stmts.as_slice() {
        stmts.pop();
    }
    match (name, stmts.as_slice()) {
        ("onmodifyrecord" | "oninsertrecord", [ir::Stmt::Expr(e), ir::Stmt::Exit(Some(t))]) => {
            let exits_true = matches!(t, ir::Expr::Const(ir::Const::Boolean(true)))
                | matches!(t, ir::Expr::Convert(_, b) if matches!(**b, ir::Expr::Const(ir::Const::Boolean(true))));
            call(e).filter(|_| exits_true)
        }
        ("onqueryclosepage", [ir::Stmt::Exit(Some(e))]) | ("onclosepage", [ir::Stmt::Expr(e)]) => call(e),
        _ => None,
    }
}

/// `s` is `CurrPage.Update()` without an argument (it saves the row: the parameter defaults to true) on the page whose
/// `CurrPage` is global slot `curr_page`.
pub(super) fn is_curr_page_update(s: &ir::Stmt, curr_page: usize) -> bool {
    is_curr_page_update_with(s, curr_page, None)
}

/// `s` is `CurrPage.Update(save)` with the literal argument `save`, or without an argument for `None`, on the page whose
/// `CurrPage` is global slot `curr_page`.
pub(super) fn is_curr_page_update_with(s: &ir::Stmt, curr_page: usize, save: Option<bool>) -> bool {
    let ir::Stmt::Expr(ir::Expr::Builtin {
        id,
        receiver: Some(receiver),
        args,
        ..
    }) = s
    else {
        return false;
    };
    let args_ok = match (save, args.as_slice()) {
        (None, []) => true,
        (Some(want), [ir::Arg::Value(ir::Expr::Const(ir::Const::Boolean(b)))]) => *b == want,
        _ => false,
    };
    *id == al_builtins::builtin_id::ids::PAGE_UPDATE_1
        && args_ok
        && matches!(&**receiver, ir::Arg::Value(ir::Expr::Load(ir::Place::Global(g))) | ir::Arg::Ref(ir::Place::Global(g))
            if *g == curr_page)
}

/// The code table `object` can run: its own triggers (lower case, sorted) and whether it has a field trigger or a
/// procedure; `None` when it has a table extension or an event subscriber.
pub(super) fn table_code(engine: &Engine, object: usize) -> Option<(Vec<String>, bool)> {
    let t = &engine.program.objects[object];
    if !t.table.as_ref().is_some_and(|x| x.extensions.is_empty()) || engine.events.any_subscriber_of(object) {
        return None;
    }
    Some(own_table_code(t))
}

/// The triggers table `t` declares itself (lower case, sorted) and whether it has a field trigger or a procedure; its table
/// extensions and subscribers are the caller's to check.
pub(super) fn own_table_code(t: &ir::Object) -> (Vec<String>, bool) {
    let mut triggers: Vec<String> = t
        .routines
        .iter()
        .filter(|r| r.is_trigger && r.field.is_none())
        .map(|r| r.name.to_ascii_lowercase())
        .collect();
    triggers.sort_unstable();
    let more = t.routines.iter().any(|r| r.field.is_some() || !r.is_trigger);
    (triggers, more)
}

/// A filter value of the kind the pins of corpus:"LT SSN Tests" set (`'SELECTED'` on page 67996, `'VISIBLE'` on page
/// 67999): one or more ASCII capital letters.
pub(super) fn capital_word(value: &str) -> bool {
    !value.is_empty() && value.bytes().all(|b| b.is_ascii_uppercase())
}

/// The OnOpenPage of `page` (object `object`) is, statement by statement, the one of pages 67996 and 67999
/// (corpus:"LT SSN Tests"): `Rec.FilterGroup(..); Rec.SetRange(..); Rec.FilterGroup(..); if Rec.FindFirst()
/// then;`. The values the filters take are the callers' to check.
pub(super) fn open_page_filters_then_find(program: &ir::Program, object: usize, page: &ir::Page) -> bool {
    use al_builtins::builtin_id::ids;
    let Some(rec) = program.objects[object].rec_slot else {
        return false;
    };
    let Some((_, r)) = page.triggers.iter().find(|(n, _)| n == "onopenpage") else {
        return false;
    };
    let on_rec = |e: &ir::Expr, want: al_builtins::builtin_id::BuiltinId| {
        matches!(e, ir::Expr::Builtin { id, receiver: Some(receiver), .. } if id.written_base() == want
            && matches!(&**receiver, ir::Arg::Value(ir::Expr::Load(ir::Place::Global(g))) | ir::Arg::Ref(ir::Place::Global(g))
                if *g == rec))
    };
    let call = |s: &ir::Stmt, want| matches!(s, ir::Stmt::Expr(e) if on_rec(e, want));
    let empty = |b: &[ir::Stmt]| b.iter().all(|s| matches!(s, ir::Stmt::Pos(_)));
    match code_stmts(program, object, *r).as_slice() {
        [group, range, group_back, ir::Stmt::If(find, then, otherwise)] => {
            call(group, ids::RECORD_FILTERGROUP_1)
                && call(range, ids::RECORD_SETRANGE_1)
                && call(group_back, ids::RECORD_FILTERGROUP_1)
                && on_rec(find, ids::RECORD_FINDFIRST_1)
                && empty(then)
                && empty(otherwise)
        }
        _ => false,
    }
}
