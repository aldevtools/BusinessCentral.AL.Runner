//! `Editable()` and `Enabled()` of a control of a page part: BC's rule, whatever opened the host page and whatever locked it
//! (al-runner issues 6924, 10709). Entry: `part_field_gate`, called by `TestField.Editable()` (`controls.rs`) and `Enabled()`
//! (`action_enabled_row.rs`).
//!
//! - `Enabled()` of a field: the Enabled of the part control and of every host group around it, now. `Enabled()` of an
//!   action of the part: its own answer.
//! - `Editable()` of a field: the Editable of the part control and of every host group around it, now, and the field's own
//!   answer in the part. Enabled does not count.
//! - The own answer (`control_editable`) follows the mode of the part. For view when the host opened for view or was locked
//!   at its open: a field of Rec reads No, a page variable Yes, and a lock of the part page itself changes nothing. For edit
//!   also on a host without a source table that opened for view.
//! - The own lock, `CurrPage.Editable(false)` in the part's OnOpenPage, holds while the part control and its groups were
//!   editable after the open and every step of the host since (`measured_host_step`) and on every row a find or a GoToKey passed.
//!   Once one of them was not, the lock is gone (`control_was_not_editable`).
//! - A field of Rec of a CardPart that shows no row reads No.
//! - `CurrPage.Editable(false)` in an action or a row trigger, on the host or the part, changes no read.
//! - After a step of the host that raised an error the rule says nothing: the list below answers alone.
//! - On a host without a source table whose page says `Editable = false` every field reads No.
//!
//! Evidence: assumption part-field-under-part-control-property, the part lock cells (`rule_part` has their scope).
//!
//! `part_field_gate_by_list` holds the shapes that corpus cases pinned or measured before this rule, each under its own mark.
//! It answers first: where the rule gives the same answer, the read keeps those marks (a clean read stays clean). Where the
//! list refuses or answers another value, the rule answers. Outside the scope of the rule the list alone answers.

use super::*;
use al_builtins::assumptions::{Assumption, HitBits, add_hit_bits, assume, take_hit_bits};
use al_builtins::page_op::{PageMethod, PageOp, PageRecv};

/// Whether the test's call `method` is a step of a host after which the client looks at the part controls again. The cells turn
/// an expression to "not editable" with one step and back with the next, with no read between: `PartOpen_FlagFlagRead`,
/// `_ValidateValidateRead`, `_MoveBackRead`, `_MoveToMoveBackToRead`, `PartStep_*_FindNextBack`, `_FindFirstBack`, `_NewBack`,
/// `_RecordBack`, `_ValueBack`, `_Drill2`, `_Assist2`, `_Look2`, `_Pick2`, `_Set2`, `_Rel2`, `_Tab2`, `_Filter2`.
/// The test's OpenEdit is a step too: the parts open before the host reads its first row, and an expression that is true until then
/// and false on that row ends the lock (`PartFirst_*_Reopen`, `_ReadReopen`; true on both keeps it: `_OpenRow`).
fn measured_host_step(method: PageMethod, target: Option<&ControlTarget>, writes: bool) -> bool {
    match target {
        None => matches!(
            method,
            PageMethod::OpenEdit
                | PageMethod::Next
                | PageMethod::Previous
                | PageMethod::First
                | PageMethod::Last
                | PageMethod::GoToKey
                | PageMethod::GoToRecord
                | PageMethod::FindFirstField
                | PageMethod::FindNextField
                | PageMethod::FindPreviousField
                | PageMethod::New
        ),
        Some(ControlTarget::Control(_)) => match method {
            PageMethod::Value => writes,
            _ => matches!(
                method,
                PageMethod::Invoke
                    | PageMethod::SetValue
                    | PageMethod::DrillDown
                    | PageMethod::AssistEdit
                    | PageMethod::Lookup
            ),
        },
        Some(ControlTarget::Filter) => method == PageMethod::SetFilter,
        Some(ControlTarget::BuiltIn(_)) => false,
    }
}

/// What the rule says about a read.
#[derive(Clone, Copy, PartialEq, Eq)]
enum PartRule {
    /// No cell of the rule has the shape.
    OutOfScope,
    Answer(bool),
    /// The control answers by itself.
    Own,
}

/// A part the rule covers, as its host shows it.
struct RulePart {
    host: St,
    idx: usize,
    list_part: bool,
    host_has_source: bool,
    /// The part is linked by `field(..)` entries.
    linked: bool,
}

/// Whether part `st` locked itself in OnOpenPage and that lock still holds (module header).
fn own_lock_holds(st: &St) -> bool {
    let s = st.borrow();
    s.editable_off && !s.control_was_not_editable
}

/// Runs `read`; its assumption marks are returned, not added to the test's.
pub(super) fn marks_apart<T>(read: impl FnOnce() -> T) -> (T, HitBits) {
    let before = take_hit_bits();
    let value = read();
    let marks = take_hit_bits();
    add_hit_bits(before);
    (value, marks)
}

impl Session {
    /// What the host of part `st` says about `Editable()` (`editable` true) or `Enabled()` of control `read` of `st`.
    /// `None`: nothing, the control answers by itself.
    pub(super) fn part_field_gate(&mut self, st: &St, read: usize, editable: bool) -> Result<Option<bool>, Signal> {
        let (listed, list_marks) = marks_apart(|| self.part_field_gate_by_list(st, read, editable));
        let (rule, rule_marks) = marks_apart(|| self.part_field_rule(st, read, editable));
        let rule = match rule {
            Err(Signal::Unsupported(..)) => PartRule::OutOfScope,
            rule => rule?,
        };
        let own_is = |s: &mut Self, value: bool| {
            let (own, _) = marks_apart(|| match editable {
                true => s.control_editable(st, read),
                false => s.control_enabled(st, read),
            });
            own.is_ok_and(|own| own == value)
        };
        let listed_stands = match (rule, &listed) {
            (PartRule::OutOfScope, _) | (PartRule::Own, Ok(None)) => true,
            (_, Err(e)) => !matches!(e, Signal::Unsupported(..)),
            (PartRule::Answer(now), Ok(Some(before))) => now == *before,
            (PartRule::Answer(now), Ok(None)) => own_is(self, now),
            (PartRule::Own, Ok(Some(before))) => own_is(self, *before),
        };
        if listed_stands {
            add_hit_bits(list_marks);
            return listed;
        }
        add_hit_bits(rule_marks);
        assume(Assumption::PartFieldUnderPartControlProperty);
        Ok(match rule {
            PartRule::Answer(now) => Some(now),
            _ => None,
        })
    }

    /// The rule of the module header.
    fn part_field_rule(&mut self, st: &St, read: usize, editable: bool) -> Result<PartRule, Signal> {
        let Some(part) = self.rule_part(st) else {
            return Ok(PartRule::OutOfScope);
        };
        let (field, record_field) = {
            let engine = self.engine();
            let control = &page_of(&engine, st).controls[read];
            let field = control.kind == ir::ControlKind::Field;
            if !field && (editable || control.kind != ir::ControlKind::Action) {
                return Ok(PartRule::OutOfScope);
            }
            (field, matches!(control.binding, ir::Binding::Field(_)))
        };
        if !field {
            // The cells read an action of a linked ListPart outside every group.
            let engine = self.engine();
            let grouped = page_of(&engine, &part.host).controls[part.idx].parent.is_some_and(|p| {
                let parent = &page_of(&engine, &part.host).controls[p];
                parent.prop("editable").is_some() || parent.prop("enabled").is_some() || parent.parent.is_some()
            });
            return Ok(
                match part.list_part && part.linked && part.host_has_source && !grouped {
                    true => PartRule::Own,
                    false => PartRule::OutOfScope,
                },
            );
        }
        if !self.host_lets(&part.host, part.idx, editable)? {
            return Ok(PartRule::Answer(false));
        }
        if !editable {
            return Ok(PartRule::Own);
        }
        if !part.host_has_source && self.says_editable_false(&part.host) {
            return Ok(PartRule::Answer(false));
        }
        if record_field && !part.list_part && st.borrow().cursor == Cursor::None {
            return Ok(PartRule::Answer(false));
        }
        let own_lock_lifted = {
            let s = st.borrow();
            s.mode == PageMode::Edit && s.editable_off && s.control_was_not_editable
        };
        let sourceless_view = !part.host_has_source && part.host.borrow().mode == PageMode::View;
        if own_lock_lifted || sourceless_view {
            return self.editable_as_opened_for_edit(st, read).map(PartRule::Answer);
        }
        Ok(PartRule::Own)
    }

    /// Part `st` when the cells of the rule have its shape: a ListPart or a CardPart in the content area of a Card or a
    /// Document that is no part itself, opened for edit or for view on any route and still in that mode, no step of the test on
    /// it since then raised an error (`host_step_ended`), no property of the part control changed by a page extension. On a
    /// host with a source table: linked by `field(..)` entries, or not linked on a host that shows a row; the page does not say
    /// `Editable = false`. On a host without one: a ListPart, the test's own OpenEdit or OpenView, no lock in the host's
    /// OnOpenPage.
    fn rule_part(&self, st: &St) -> Option<RulePart> {
        let (host, idx) = st.borrow().host.clone()?;
        let host = host.upgrade()?;
        let engine = self.engine();
        let control = &page_of(&engine, &host).controls[idx];
        let extended = |name| matches!(control.prop(name), Some(ir::PropVal::Ext(..)));
        if control.factbox || extended("editable") || extended("enabled") {
            return None;
        }
        let host_type = engine.object_facts[host.borrow().object as usize].page_type_lower();
        let part_type = engine.object_facts[st.borrow().object as usize].page_type_lower();
        if !matches!(host_type, "card" | "document") || !matches!(part_type, "listpart" | "cardpart") {
            return None;
        }
        let linked = match &control.part_link {
            None => false,
            Some(l) => {
                let fields = l.entries.iter().all(|e| matches!(e, ir::LinkEntry::Field(..)));
                if l.view.is_some() || l.provider.is_some() || !fields {
                    return None;
                }
                !l.entries.is_empty()
            }
        };
        let list_part = part_type == "listpart";
        let host_has_source = self.has_source(&host);
        let measured = {
            let h = host.borrow();
            let opened = h.host.is_none() && h.mode != PageMode::New && !h.mode_switched_since_open;
            opened
                && !h.host_step_failed
                && match host_has_source {
                    true => (linked || h.cursor != Cursor::None) && !self.says_editable_false(&host),
                    false => list_part && !h.editable_off && (h.test_open_edit() || h.test_open_view()),
                }
        };
        measured.then_some(RulePart {
            host,
            idx,
            list_part,
            host_has_source,
            linked,
        })
    }

    /// Whether the part control `idx` of `host` and every group around it say true, now, for Editable (`editable`) or Enabled.
    fn host_lets(&mut self, host: &St, idx: usize, editable: bool) -> Result<bool, Signal> {
        let asked = if editable { "editable" } else { "enabled" };
        Ok(self.prop_bool_now(host, idx, asked, true)? && !self.host_group_says_false(host, idx, editable)?)
    }

    /// Whether Next from the last row of part `st` answers No and stays there (cells `*PastRows*`, first letters): the part
    /// control or a group around it is not editable now, or the part locked itself in OnOpenPage and that lock still holds. A
    /// linked ListPart on a host with a source table, the only shape those cells have. An expression the runner cannot follow
    /// denies nothing, as before.
    pub(super) fn denies_new_line(&mut self, st: &St) -> bool {
        let Some(part) = self.rule_part(st) else {
            return false;
        };
        if !(part.list_part && part.linked && part.host_has_source) {
            return false;
        }
        let own_lock = own_lock_holds(st);
        let (lets, _) = marks_apart(|| self.host_lets(&part.host, part.idx, true));
        let denied = own_lock || matches!(lets, Ok(false));
        if denied {
            assume(Assumption::PartFieldUnderPartControlProperty);
        }
        denied
    }

    /// `Editable()` of control `read` of part `st` as in a part opened for edit that did not lock itself.
    pub(super) fn editable_as_opened_for_edit(&mut self, st: &St, read: usize) -> Result<bool, Signal> {
        let (mode, locked) = {
            let mut s = st.borrow_mut();
            (
                std::mem::replace(&mut s.mode, PageMode::Edit),
                std::mem::replace(&mut s.editable_off, false),
            )
        };
        let own = self.control_editable(st, read);
        let mut s = st.borrow_mut();
        s.mode = mode;
        s.editable_off = locked;
        own
    }

    /// `note_part_not_editable` for each part of `host` that locked itself in OnOpenPage. The client evaluates the properties
    /// again after every step of the host (`host_step_ended`) and on every row that a FindFirstField, FindNextField,
    /// FindPreviousField or GoToKey passes (cells `PartStep_*_FindNextOver`, `_FindFirstOver`, `_FindPrevOver`,
    /// `_GoToKeyOver`, `_RecordOver`, `_FindMiss`, `_GoToKeyMiss`).
    /// Not on a row that Last passes (`_LastOver`), and not between two turns inside one trigger (`_DrillBoth`, `_ActBoth`).
    pub(super) fn note_locked_parts(&mut self, host: &St) {
        let parts: Vec<St> = host
            .borrow()
            .parts
            .iter()
            .filter(|(_, p)| own_lock_holds(p))
            .map(|(_, p)| p.clone())
            .collect();
        for part in parts {
            self.note_part_not_editable(&part);
        }
    }

    /// Arrives on a row a GoToKey passes or finds, with the row triggers, and notes the locked parts there.
    pub(super) fn arrive_passing(&mut self, st: &St) -> Result<(), Signal> {
        let r = self.arrive(st);
        self.torn_down_on_error(st, r)?;
        self.note_locked_parts(st);
        Ok(())
    }

    /// A call of the test on page `st` ended with `result`: a step of a host the cells measured notes the locked parts, whatever
    /// the step did. One that raised an error puts the parts of the page out of the rule (`rule_part`): BC puts the variables of
    /// the page back or not, by the kind of step (al-runner issues 11916, 11917). `writes`: the call has an argument
    /// (`Value := x`).
    pub(super) fn host_step_ended(
        &mut self,
        method: PageOp,
        st: &St,
        target: Option<&ControlTarget>,
        writes: bool,
        result: &Result<Value, Signal>,
    ) {
        if method.recv() == PageRecv::Page || !measured_host_step(method.method(), target, writes) {
            return;
        }
        match result {
            Ok(_) => self.note_locked_parts(st),
            Err(_) => st.borrow_mut().host_step_failed = true,
        }
    }

    /// Notes on part `st`, which locked itself in OnOpenPage, that its part control or a group around it is not editable now:
    /// the lock is gone when they are editable again. An expression the runner cannot follow notes nothing; a read refuses it.
    pub(super) fn note_part_not_editable(&mut self, st: &St) {
        let Some((host, idx)) = st.borrow().host.clone() else {
            return;
        };
        let Some(host) = host.upgrade() else {
            return;
        };
        let (lets, _) = marks_apart(|| self.host_lets(&host, idx, true));
        if matches!(lets, Ok(false)) {
            st.borrow_mut().control_was_not_editable = true;
        }
    }
}
