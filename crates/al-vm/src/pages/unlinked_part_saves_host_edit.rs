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
//! The deciding facts (`unlinked_part_call_saves`): the part has no link and stands in the content area, and the host page,
//! the part page, their tables and every procedure their triggers call read line for line as a cell's
//! (`part_call_save_pins.rs` `part_call_save_cell`, review of runner PR 10823 round 1, H3). A part in the FactBoxes saves
//! nothing at the call, and Close saves the edit, which is main's path (Save_*_FactBox: `read_log` = `[]`, `close_log` =
//! `[H.OnModify:/N1//0;]`). A field-linked part keeps its own rule (`first_part_access`). The other facts the probes vary
//! give the same answer, so they are not gated: the host type of each cell, the first call (Visible(), Editable(), First(),
//! Last(), New() of the part, Visible(), Editable(), Value() of a part field), the typed field (Text, Code, Integer, two
//! fields, the key then a field), a host read or a database write before the call, a part that shows rows, and the routes
//! OpenNew, OpenNew + New(), OpenEdit + New() with and without a stored host, and OpenEdit on a stored host. Any other
//! page, table or procedure body on a ListPlus, a Card or a Document host whose part has no link and stands in the
//! content area is refused (a second part, a part trigger or property, a host trigger, a table body no cell has). A fact
//! no probe varies outside that class keeps main's path (nothing saved at the call): a filtered or marked host or part,
//! a modal or lookup page, another host type, and any other call.
//!
//! On a host whose table's triggers fail (`CallSave::Fails`) only the steps of the Fail_* cells are measured
//! (`failing_save_measured`, round 1, H1): the test opened the host with OpenNew, typed the Name field once and then made
//! the call, Visible() or Editable() of the part, with nothing between (no host read, no write to the database), the key
//! still blank, and the part's table empty. There the failure is swallowed (`part_save_swallowed.rs`
//! `swallow_part_call_save`); any other step on that host is refused before the save runs. A save that leaves a duplicate
//! Insert's error waiting is refused. Entry point: `save_host_edit_at_unlinked_part_call`, called by `first_part_access`
//! (`parts.rs`). The insert of a host nothing was typed into, at a part's first call, is another rule
//! (`new_host_on_part_access`).

use super::part_call_save_pins::CallSave;
use super::pinned_shape::{PartStep, TestCall};
use super::*;
use al_builtins::page_op::PageMethod;

impl Session {
    /// The first call `m` on part `child` of `host` (on its control `target`, or on the part itself), while `host` holds an
    /// unsaved edit of its stored row: on a measured cell it saves the edit through assumption
    /// `unlinked-part-call-saves-host-edit` and answers `Ok(true)` (a failed save is swallowed, `swallow_part_call_save`);
    /// otherwise `Ok(false)` and nothing happens.
    pub(super) fn save_host_edit_at_unlinked_part_call(
        &mut self,
        host: &St,
        child: &St,
        m: PageMethod,
        target: Option<&ControlTarget>,
    ) -> Result<bool, Signal> {
        let Some(save) = self.unlinked_part_call_saves(host, child, m, target)? else {
            return Ok(false);
        };
        let fails = match save {
            CallSave::Saves => None,
            CallSave::Fails(kind) => match self.failing_save_measured(host, child, m, target)? {
                Some(typed) => Some((kind, typed)),
                None => {
                    return unsupported(
                        "the save at the first call on a part without a link, of a host whose triggers fail, after steps no cell measures (not pinned)",
                    );
                }
            },
        };
        al_builtins::assumptions::assume(al_builtins::assumptions::Assumption::UnlinkedPartCallSavesHostEdit);
        let before = self.page_rec(host).borrow().fields.clone();
        let used = self.ret_used;
        let pending = self.tx.open.deferred_insert.is_some();
        host.borrow_mut().part_call_saving = true;
        let r = self.save_row(host);
        host.borrow_mut().part_call_saving = false;
        self.ret_used = used;
        if !pending && self.tx.open.deferred_insert.is_some() {
            // A duplicate Insert of the triggers, whose error waits for the next read (`records.rs`): corpus PR 2213 holds
            // that cell (Held_Fail_*_Exists, the error reached the test where no TryFunction caught it).
            return unsupported(
                "a duplicate Insert whose error waits, in the save at the first call on a part without a link (not pinned)",
            );
        }
        match (r, fails) {
            (Ok(()), None) => Ok(true),
            (Err(Signal::Error(e)), Some((kind, typed))) => self
                .swallow_part_call_save(host, *e, &before, kind, typed)
                .map(|()| true),
            (Ok(()), Some(_)) => unsupported(
                "a save at the first call on a part without a link that stored the edit, of a host whose triggers fail in every cell (not pinned)",
            ),
            (Err(Signal::Error(_)), None) => unsupported(
                "a failing save at the first call on a part without a link, of a host whose triggers save in every cell (not pinned)",
            ),
            (Err(e), _) => Err(e),
        }
    }

    /// The host control the test typed, when the save of `host`'s edit at call `m` on `target` of part `child` follows the
    /// steps of the Fail_* cells of corpus PR 2213 (every one reads `/N1//0`): the test opened the host with OpenNew, its
    /// SetValue of the Name field inserted the row with the key blank, and its next call is this one, Visible() or Editable()
    /// of the part, with no host read and no write to the database between (`part_steps`) and no call that raised; the
    /// part's table holds no row, and the edit differs from the stored row in the Name field alone. `None` otherwise.
    fn failing_save_measured(
        &mut self,
        host: &St,
        child: &St,
        m: PageMethod,
        target: Option<&ControlTarget>,
    ) -> Result<Option<usize>, Signal> {
        // The Name field of every pinned host table (`part_call_save_pins.rs`): `field 2 "Name": Text[30]`.
        const NAME: usize = 1;
        if target.is_some() || !matches!(m, PageMethod::Visible | PageMethod::Editable) {
            return Ok(None);
        }
        let Some(
            &[
                PartStep::Host(TestCall::Write(typed)),
                PartStep::Own(TestCall::Page(call)),
            ],
        ) = Self::part_steps(child).as_deref()
        else {
            return Ok(None);
        };
        let typed_name = matches!(
            page_of(&self.engine(), host).controls.get(typed).map(|c| &c.binding),
            Some(ir::Binding::Field(NAME))
        );
        let state = {
            let h = host.borrow();
            h.mode == PageMode::New && h.draft_from_open && h.tree_calls.iter().all(|c| !c.failed)
        };
        if call != m || !typed_name || !state || !self.source_table_empty(child) {
            return Ok(None);
        }
        let hrec = self.page_rec(host);
        let Some(stored) = self.stored_row(&hrec)? else {
            return Ok(None);
        };
        let fields = hrec.borrow().fields.to_vec();
        let key_blank = matches!(stored.first(), Some(Value::Code(k)) if k.is_empty());
        let changed: Vec<usize> = (0..fields.len().max(stored.len()))
            .filter(|&i| !(fields.get(i..=i).zip(stored.get(i..=i))).is_some_and(|(a, b)| Self::same_values(a, b)))
            .collect();
        Ok((key_blank && changed == [NAME]).then_some(typed))
    }

    /// What the save of `host`'s edit at the first call `m` on `target` of part `child` does, when corpus PR 2213 measures
    /// it, every fact a probe varies by the answer it gave (module header):
    /// - the call: Visible(), Editable(), First(), Last() or New() of the part, or Visible(), Editable() or Value() of a
    ///   field of it (Save_*_Part*, Save_*_Column*);
    /// - the host: a top-level page the test opened with OpenNew or OpenEdit, not modally and not as a lookup, with no
    ///   hidden part, its Rec with no filter and no marks; the part's Rec with no marks and no filter but its view's;
    /// - the pages, their tables and the procedures they call read as a cell's (`part_call_save_cell`).
    fn unlinked_part_call_saves(
        &mut self,
        host: &St,
        child: &St,
        m: PageMethod,
        target: Option<&ControlTarget>,
    ) -> Result<Option<CallSave>, Signal> {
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
        let opened = matches!(
            Self::part_host_opened(child),
            Some((true, PageMode::New | PageMode::Edit, false, false))
        );
        let top_level = host.borrow().host.is_none() && Self::tree_root(child).0.borrow().host.is_none();
        if !measured_call || !opened || !top_level || !host.borrow().hidden_parts.is_empty() {
            return Ok(None);
        }
        let plain_rec = |rec: &Rec, group: Option<i32>| {
            let r = rec.borrow();
            !r.marked_only && !r.temporary && r.filters.iter().all(|f| Some(f.group) == group)
        };
        if !plain_rec(&self.page_rec(host), None) || !plain_rec(&self.page_rec(child), Some(super::parts::LINK_GROUP)) {
            return Ok(None);
        }
        if let Some(save) = self.part_call_save_cell(host, child) {
            return Ok(Some(save));
        }
        // The class every cell is in, by its structure: a ListPlus, a Card or a Document host whose part has no SubPageLink
        // and no Provider and stands in the content area. BC saves the edit at the call on every page, table and trigger
        // body the probes measure; on another body what it does is not measured, so the call is refused rather than run
        // as main does (review of runner PR 10823, round 1, H3).
        let engine = self.engine();
        let in_class = matches!(
            engine.object_facts[host.borrow().object as usize].page_type,
            Some(al_ir::PageType::ListPlus | al_ir::PageType::Card | al_ir::PageType::Document)
        ) && child.borrow().host.as_ref().is_some_and(|(_, i)| {
            let c = &page_of(&engine, host).controls[*i];
            !c.factbox
                && c.part_link
                    .as_ref()
                    .is_none_or(|l| l.entries.is_empty() && l.provider.is_none())
        });
        if in_class {
            return unsupported(
                "the save of a host's edit at the first call on a part without a link, with a page, table or trigger body no cell measures (not pinned)",
            );
        }
        Ok(None)
    }
}
