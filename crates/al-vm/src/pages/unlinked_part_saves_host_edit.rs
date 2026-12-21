//! The save of a TestPage host's unsaved edit at the first call on its part without a link (al-runner issues 10511 and
//! 10725). The test opened a ListPlus, a Card or a Document host with OpenNew or OpenEdit and typed a host field: a SetValue
//! that inserted a new host with the field still blank (`[H.OnInsert:///0;]`), or one on a stored row. BC saves that edit
//! at the first call on a part with no link, whatever that call is: the host page's OnModifyRecord and the host table's
//! OnModify run, the stored row holds the edit right after the call, and Close saves nothing more (corpus PR 2213,
//! pages/parts/NewHostTypedPartCallShapes.al, codeunit 59350 "LT NTC Tests", Save_{ListPlus,Card,Document}_*: `read_log` =
//! `[H.OnModify:/N1//0;]`, `close_log` = `[]`; corpus PR 2053 TypedHostPartReadSaves.al TypedHost_*_PartVisible_SavesTheEdit;
//! corpus PR 2142 NewHostTypedAfterPartRead.al TypedSave_Card_PartVisible). It runs through assumption
//! `unlinked-part-call-saves-host-edit` until a corpus bump pins the probes.
//!
//! The deciding facts (`unlinked_part_call_saves`): the part has no link and stands in the content area. A part in the
//! FactBoxes saves nothing at the call, and Close saves the edit, which is main's path (Save_*_FactBox: `read_log` = `[]`,
//! `close_log` = `[H.OnModify:/N1//0;]`). A field-linked part keeps its own rule (`linked_part_saves_host_edit.rs`, else
//! `first_part_access`). The other facts the
//! probes vary give the same answer, so they are not gated: the host type, the first call (Visible(), Editable(), First(),
//! Last(), New() of the part, Visible(), Editable(), Value() of a part field), the typed field (Text, Code, Integer, two
//! fields, the key then a field), a host read or a database write before the call, a part that shows rows, a CardPart,
//! a SubPageView, OnModifyRecord on the host page, an OnValidate on the typed field, and the routes OpenNew, OpenNew +
//! New(), OpenEdit + New() with and without a stored host, and OpenEdit on a stored host. A fact no probe varies keeps main's
//! path (nothing saved at the call): another host type, a second part, any other host or part trigger, property, page
//! extension or subscriber, a table extension or subscriber of the host table, a filtered or marked host, a modal or lookup
//! page, and any other call.
//!
//! A save at the call that fails is swallowed (`part_save_swallowed.rs` `swallow_part_call_save`) on the route and edit
//! the Fail_* cells measure (`failing_save_measured`), and refused on any other; one that leaves a duplicate Insert's error
//! waiting is refused. Entry point:
//! `save_host_edit_at_part_call`, called by `first_part_access` (`parts.rs`); it also serves the same save for a part
//! linked to the host's key on the shape `linked_part_saves_host_edit.rs` names (corpus PR 2245). The insert of a host
//! nothing was typed into, at a part's first call, is another rule (`new_host_on_part_access`).

use super::new_host_part_access::plain_unlinked_part;
use super::new_host_part_bodies::unlinked_controls_plain;
use super::pinned_shape::PinnedPart;
use super::*;
use al_builtins::page_op::PageMethod;

/// The host page triggers the probes measure: none, or OnModifyRecord (corpus PR 2213 Save_*_Trigger).
const HOST_TRIGGERS: [&str; 1] = ["onmodifyrecord"];

impl Session {
    /// The first call `m` on part `child` of `host` (on its control `target`, or on the part itself; `field_read`: a
    /// `Value()` read of that control), while `host` holds an unsaved edit of its stored row: on a measured shape it saves
    /// the edit and answers `Ok(true)`, otherwise `Ok(false)` and nothing happens. A part without a link runs through
    /// assumption `unlinked-part-call-saves-host-edit` (`unlinked_part_call_saves`; a failed save is swallowed on the shape
    /// `failing_save_measured` names, `swallow_part_call_save`), a part linked to the host's key through
    /// `linked-part-call-saves-host-edit` (`linked_part_saves_host_edit.rs` `linked_part_call_saves`; no cell measures a
    /// failed save there, so it refuses).
    pub(super) fn save_host_edit_at_part_call(
        &mut self,
        host: &St,
        child: &St,
        m: PageMethod,
        target: Option<&ControlTarget>,
        field_read: bool,
    ) -> Result<bool, Signal> {
        let linked = if self.unlinked_part_call_saves(host, child, m, target)? {
            al_builtins::assumptions::assume(al_builtins::assumptions::Assumption::UnlinkedPartCallSavesHostEdit);
            false
        } else if (target.is_none() || field_read) && self.linked_part_call_saves(host, child, m, target)? {
            al_builtins::assumptions::assume(al_builtins::assumptions::Assumption::LinkedPartCallSavesHostEdit);
            true
        } else {
            return Ok(false);
        };
        let before = self.page_rec(host).borrow().fields.clone();
        let failure_measured = !linked && self.failing_save_measured(host, child, m, target)?;
        let used = self.ret_used;
        let pending = self.tx.open.deferred_insert.is_some();
        let writes = self.write_mark();
        host.borrow_mut().part_call_saving = true;
        let r = self.save_row(host);
        host.borrow_mut().part_call_saving = false;
        self.ret_used = used;
        match r {
            // A duplicate Insert of the triggers, whose error waits for the next read (`records.rs`): corpus PR 2213 holds
            // that cell (Held_Fail_*_Exists, the error reached the test where no TryFunction caught it).
            Ok(()) if !pending && self.tx.open.deferred_insert.is_some() => unsupported(if linked {
                "a duplicate Insert whose error waits, in the save at the first call on a part linked by SubPageLink (not pinned)"
            } else {
                "a duplicate Insert whose error waits, in the save at the first call on a part without a link (not pinned)"
            }),
            Ok(()) => Ok(true),
            // The linked gate admits only the probe's tables, whose triggers only log (`tables_are`): neither this error nor
            // the waiting duplicate Insert above happens there, and these arms keep an unforeseen one from being served.
            Err(Signal::Error(_)) if linked => {
                unsupported("a failing save at the first call on a part linked by SubPageLink (not pinned)")
            }
            Err(Signal::Error(_)) if !failure_measured => unsupported(
                "a failing save at the first call on a part without a link, on a route or an edit no cell measures (not pinned)",
            ),
            Err(Signal::Error(e)) => {
                let wrote = self.write_mark() != writes;
                self.swallow_part_call_save(host, *e, &before, wrote).map(|()| true)
            }
            Err(e) => Err(e),
        }
    }

    /// Whether a failing save of `host`'s edit at call `m` on `target` of part `child` is a shape the Fail_* cells of corpus
    /// PR 2213 measure (part_save_swallowed.rs): the first call is Visible() or Editable() of the part; the host page declares
    /// no trigger; the part is a ListPart without a SubPageView whose table holds no row; the test opened the host with
    /// OpenNew and called no New(), the SetValue inserted the row, and the edit differs from the stored row in one Text
    /// field outside the primary key (`P.Name.SetValue('N1')`).
    fn failing_save_measured(
        &mut self,
        host: &St,
        child: &St,
        m: PageMethod,
        target: Option<&ControlTarget>,
    ) -> Result<bool, Signal> {
        let first_call = target.is_none() && matches!(m, PageMethod::Visible | PageMethod::Editable);
        let list_part = {
            let engine = self.engine();
            let view = child
                .borrow()
                .host
                .as_ref()
                .map(|(_, i)| *i)
                .and_then(|i| plain_unlinked_part(&page_of(&engine, host).controls[i]).map(|(_, view)| view));
            matches!(&engine.object_facts[child.borrow().object as usize].page_type, Some(al_ir::PageType::Other(t)) if t == "listpart")
                && view == Some(false)
        };
        if !first_call
            || !list_part
            || HOST_TRIGGERS.iter().any(|t| self.declares_or_ext_declares(host, t))
            || !self.source_table_empty(child)
            || host.borrow().mode != PageMode::New
            || !host.borrow().draft_from_open
        {
            return Ok(false);
        }
        self.one_text_field_edited(host)
    }

    /// Whether the edit `host` holds differs from its stored row in one Text field outside the primary key, as
    /// `P.Name.SetValue('N1')` leaves it in the Fail_* cells of corpus PR 2213 and every cell of corpus PR 2245.
    pub(super) fn one_text_field_edited(&mut self, host: &St) -> Result<bool, Signal> {
        let hrec = self.page_rec(host);
        let Some(stored) = self.stored_row(&hrec)? else {
            return Ok(false);
        };
        let t = self.table(&hrec)?;
        let fields = hrec.borrow().fields.to_vec();
        let mut changed =
            (0..fields.len().min(stored.len())).filter(|&i| !Self::same_values(&fields[i..=i], &stored[i..=i]));
        Ok(match (changed.next(), changed.next()) {
            (Some(i), None) => {
                matches!(t.fields.get(i).map(|f| &f.ty), Some(RtType::Text(_))) && !t.keys[0].contains(&i)
            }
            _ => false,
        })
    }

    /// Whether `m` on `target` of part `child` is a first call corpus PR 2213 measures saving the edit of `host`, every
    /// fact a probe varies by the answer it gave (module header):
    /// - the call: Visible(), Editable(), First(), Last() or New() of the part, or Visible(), Editable() or Value() of a
    ///   field of it (Save_*_Part*, Save_*_Column*);
    /// - the host: a ListPlus, a Card or a Document the test opened with OpenNew or OpenEdit, not modally and not as a
    ///   lookup, with no trigger but OnModifyRecord, whose controls are groups, fields of Rec without a trigger and this
    ///   one part, none declaring a property but ApplicationArea; its table has no table extension and no subscriber; its
    ///   Rec no filter and no marks;
    /// - the part control: no SubPageLink and no Provider, in the content area (not the FactBoxes), no trigger and no
    ///   property but ApplicationArea and a SubPageView (`plain_unlinked_part`);
    /// - the part: a ListPart or a CardPart over a stored table, no trigger, no page extension and no subscriber
    ///   (`part_pages_are`).
    fn unlinked_part_call_saves(
        &mut self,
        host: &St,
        child: &St,
        m: PageMethod,
        target: Option<&ControlTarget>,
    ) -> Result<bool, Signal> {
        let measured_call = match target {
            None => matches!(
                m,
                PageMethod::Visible | PageMethod::Editable | PageMethod::First | PageMethod::Last | PageMethod::New
            ),
            Some(ControlTarget::Control(_)) => {
                matches!(m, PageMethod::Visible | PageMethod::Editable | PageMethod::Value)
            }
            Some(_) => false,
        };
        let o = host.borrow().object as usize;
        let host_type = match self.engine.object_facts[o].page_type.clone() {
            Some(t @ (al_ir::PageType::ListPlus | al_ir::PageType::Card | al_ir::PageType::Document)) => t,
            _ => return Ok(false),
        };
        let opened = matches!(
            Self::part_host_opened(child),
            Some((true, PageMode::New | PageMode::Edit, false, false))
        );
        if !measured_call || !opened || !host.borrow().hidden_parts.is_empty() {
            return Ok(false);
        }
        {
            let engine = self.engine();
            if !unlinked_controls_plain(&engine, o) {
                return Ok(false);
            }
            let Some(idx) = child.borrow().host.as_ref().map(|(_, i)| *i) else {
                return Ok(false);
            };
            let controls = &page_of(&engine, host).controls;
            if !matches!(plain_unlinked_part(&controls[idx]), Some((false, _))) {
                return Ok(false);
            }
        }
        let pin = PinnedPart {
            host_type,
            host_triggers: &HOST_TRIGGERS,
            part_triggers: &[],
            part_properties: &[],
            part_variable_controls: false,
            part_variable_validate: false,
            part_field_validate_update: false,
            part_expression_controls: false,
            unlinked: true,
            card_part: true,
            view_filter: true,
            sibling_parts: false,
            user_filter: false,
        };
        if !self.part_pages_are(child, &pin)? {
            return Ok(false);
        }
        let hrec = self.page_rec(host);
        if !hrec.borrow().filters.is_empty() || hrec.borrow().marked_only {
            return Ok(false);
        }
        let table_object = self.table(&hrec)?.object as usize;
        let engine = self.engine();
        Ok(engine.program.objects[table_object]
            .table
            .as_ref()
            .is_some_and(|t| t.extensions.is_empty())
            && !engine.events.any_subscriber_of(table_object))
    }
}
