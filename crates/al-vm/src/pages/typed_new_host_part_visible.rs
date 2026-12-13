//! The save of a typed edit of a TestPage's new host at the first `Visible()` of a part without a link (al-runner issue
//! 10511). The test opened a ListPlus or a Document host with OpenNew and typed a host field outside the primary key while
//! the key was blank: that SetValue inserted the host with the field still blank (`[H.OnInsert:/;]`), and the typed value
//! stays on the page as an edit. BC saves that edit at the next call, the first `Visible()` of a part with no link: the host
//! table's OnModify runs, the stored host holds the typed value right after the call, and Close saves nothing more (corpus
//! PR 2053, pages/parts/TypedHostPartReadSaves.al:195 TypedHost_ListPlus_PartVisible_SavesTheEdit and :215
//! TypedHost_Document_PartVisible_SavesTheEdit: `read_log = [H.OnModify:/N1;]`, `read_rows = 1|/N1`, `close_log = []`,
//! :181-192). It runs through assumption `typed-new-host-unlinked-part-visible-saves` until a corpus bump pins the probe.
//!
//! Only the probe's shape is served (`typed_new_host_part_visible_measured`). Every other page, call or step keeps main's
//! behavior: nothing is saved at the part call, and the next step that saves (Close, an action) saves the edit. A save at
//! the call that fails is refused. Entry point: `save_typed_new_host_at_part_visible`, called by `first_part_access`
//! (`parts.rs`).
//!
//! The insert of a host nothing was typed into, at a part's first call, is another rule (`new_host_on_part_access`).

use super::pinned_shape::{PartStep, PinnedPart, TestCall};
use super::*;
use al_builtins::page_op::PageMethod;

impl Session {
    /// The first call `m` on part `child` of `host` (on the part itself when `on_part`), while `host` holds an unsaved edit of
    /// its stored row: on the measured shape it saves the edit through assumption `typed-new-host-unlinked-part-visible-saves`
    /// and answers `Ok(true)`; otherwise `Ok(false)` and nothing happens. A failed save is refused (the probe measures none).
    pub(super) fn save_typed_new_host_at_part_visible(
        &mut self,
        host: &St,
        child: &St,
        m: PageMethod,
        on_part: bool,
    ) -> Result<bool, Signal> {
        if m != PageMethod::Visible || !on_part || !self.typed_new_host_part_visible_measured(host, child)? {
            return Ok(false);
        }
        al_builtins::assumptions::assume(al_builtins::assumptions::Assumption::TypedNewHostUnlinkedPartVisibleSaves);
        let used = self.ret_used;
        let r = self.save_row(host);
        self.ret_used = used;
        match r {
            Ok(()) => Ok(true),
            Err(Signal::Error(_)) => unsupported(
                "a failed save of a typed new host at the first Visible() of a part without a link (not pinned)",
            ),
            Err(e) => Err(e),
        }
    }

    /// Whether `host` and its part `child` are the shape corpus PR 2053 measures (pages/parts/TypedHostPartReadSaves.al,
    /// codeunit 78098 "LT HPS Tests"), every fact by equality:
    /// - the pages (`part_pages_are`): a ListPlus (:101) or a Document (:121) host with no trigger and no property but the
    ///   plain ones, whose controls are groups, fields of Rec without a trigger and this one part; a ListPart (:82) with no
    ///   trigger, a repeater of fields of Rec without a trigger, over a stored table with no table extension and no subscriber,
    ///   no filter and no marks on its Rec; no page extension or subscriber;
    /// - the part control (:116, :136): in the content area, no SubPageLink, Provider or SubPageView, no trigger, no property
    ///   but ApplicationArea;
    ///   the part shows no row (the lines table is empty, :156);
    /// - the host opened by the test's own OpenNew, still as opened (:200, :220);
    /// - the host table (:14): no table extension, no subscriber, no field OnValidate; the host's Rec a stored table with no
    ///   filter and no marks;
    /// - the calls (`part_steps`): one SetValue of a host control bound to a Text field outside the primary key, then the
    ///   running `Visible()` of the part (:202-:205), with no write to the store by the test between them;
    /// - the host as that SetValue left it: its primary key blank, stored with the typed field blank (`typed_rows = 1|/`), the
    ///   page's record the stored row with only that field typed.
    fn typed_new_host_part_visible_measured(&mut self, host: &St, child: &St) -> Result<bool, Signal> {
        let o = host.borrow().object as usize;
        let host_type = match self.engine.object_facts[o].page_type.clone() {
            Some(t @ (al_ir::PageType::ListPlus | al_ir::PageType::Document)) => t,
            _ => return Ok(false),
        };
        if Self::part_host_opened(child) != Some((true, PageMode::New, false, false))
            || !host.borrow().still_as_opened()
        {
            return Ok(false);
        }
        let no_row = {
            let c = child.borrow();
            c.cursor != Cursor::Row && c.window.is_empty()
        };
        if !no_row || !self.part_control_is_bare(host, child) {
            return Ok(false);
        }
        let pin = PinnedPart {
            host_type,
            host_triggers: &[],
            part_triggers: &[],
            part_properties: &[],
            part_variable_controls: false,
            part_variable_validate: false,
            part_field_validate_update: false,
            part_expression_controls: false,
            unlinked: true,
            card_part: false,
            view_filter: false,
            sibling_parts: false,
            user_filter: false,
            host_temporary: false,
            part_temporary: false,
        };
        if !self.part_pages_are(child, &pin)? {
            return Ok(false);
        }
        let Some(typed) = self.typed_field_of_steps(host, child) else {
            return Ok(false);
        };
        let hrec = self.page_rec(host);
        if !hrec.borrow().filters.is_empty() || hrec.borrow().marked_only || hrec.borrow().temporary {
            return Ok(false);
        }
        let table = self.table(&hrec)?;
        let table_object = table.object as usize;
        let engine = self.engine();
        let host_table_plain = engine.program.objects[table_object]
            .table
            .as_ref()
            .is_some_and(|t| t.extensions.is_empty() && t.fields.iter().all(|f| f.on_validate.is_none()))
            && !engine.events.any_subscriber_of(table_object);
        let key = &table.keys[0];
        let blank = |pos: usize, v: &Value| {
            Self::same_values(
                std::slice::from_ref(v),
                std::slice::from_ref(&Value::default_for(&table.fields[pos].ty)),
            )
        };
        if !host_table_plain || key.contains(&typed) || !matches!(table.fields[typed].ty, RtType::Text(_)) {
            return Ok(false);
        }
        let fields = hrec.borrow().fields.clone();
        if !key.iter().all(|k| blank(*k, &fields[*k])) || blank(typed, &fields[typed]) {
            return Ok(false);
        }
        let Some(stored) = self.stored_row(&hrec)? else {
            return Ok(false);
        };
        Ok(blank(typed, &stored[typed])
            && stored.len() == fields.len()
            && (0..fields.len()).all(|i| {
                i == typed || Self::same_values(std::slice::from_ref(&stored[i]), std::slice::from_ref(&fields[i]))
            }))
    }

    /// The part control of `child` on `host` stands in the content area (not the FactBoxes) and declares no SubPageLink,
    /// Provider or SubPageView, no trigger, and no property but ApplicationArea.
    fn part_control_is_bare(&self, host: &St, child: &St) -> bool {
        let Some(idx) = child.borrow().host.as_ref().map(|(_, i)| *i) else {
            return false;
        };
        let engine = self.engine();
        let c = &page_of(&engine, host).controls[idx];
        !c.factbox
            && c.part_link.as_ref().is_none_or(|l| *l == ir::PartLink::default())
            && c.triggers.is_empty()
            && c.ext_triggers.is_empty()
            && c.props.iter().all(|(name, _)| name == "applicationarea")
    }

    /// The field position the test typed into on `host` when the calls on it and its part `child` since it opened are exactly
    /// one SetValue of a host control bound to a field of Rec, which raised no error, then the running `Visible()` of the part.
    fn typed_field_of_steps(&self, host: &St, child: &St) -> Option<usize> {
        // The SetValue raised no error (a failed call carries no step of its own in `part_steps`).
        if host.borrow().tree_calls.iter().any(|c| c.failed) {
            return None;
        }
        let steps = Self::part_steps(child)?;
        let [
            PartStep::Host(TestCall::Write(i)),
            PartStep::Own(TestCall::Page(PageMethod::Visible)),
        ] = steps.as_slice()
        else {
            return None;
        };
        let engine = self.engine();
        match page_of(&engine, host).controls.get(*i)?.binding {
            ir::Binding::Field(pos) => Some(pos),
            _ => None,
        }
    }
}
