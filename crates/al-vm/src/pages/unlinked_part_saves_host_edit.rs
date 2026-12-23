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
//! OpenNew, OpenNew + New(), OpenEdit + New() with and without a stored host, and OpenEdit on a stored host. What no cell
//! measures (another page, table or procedure body, a filtered or marked host or part, a modal or lookup page, another host
//! type, any other call) is not served here: it takes the rule of corpus PR 2053 (`typed_new_host_part_visible.rs`), which
//! saves at the first Visible() of a bare part on its own shape and otherwise saves nothing at the call (review of runner
//! PR 10823, round 2, H1).
//!
//! On a host whose table's triggers fail (`CallSave::Fails`) only the steps of the Fail_* cells are measured
//! (`failing_save_measured`, round 1, H1): the test opened the host with OpenNew, typed the Name field once and then made
//! the call, Visible() or Editable() of the part, with nothing between (no host read, no write to the database), the key
//! still blank, the part's table empty and the host's table holding that one row (round 2, H2). There the failure is
//! swallowed (`part_save_swallowed.rs` `swallow_part_call_save`); any other step on that host takes the PR 2053 rule
//! above. A save that leaves a duplicate
//! Insert's error waiting is refused. Entry point: `save_host_edit_at_unlinked_part_call`, called by `first_part_access`
//! (`parts.rs`). The insert of a host nothing was typed into, at a part's first call, is another rule
//! (`new_host_on_part_access`). A part without a source table has its own rule, `sourceless_part_first_call`: its
//! measured cells save nothing at the call, under assumption `sourceless-part-first-call-no-save` (corpus PR 2519).

use super::part_call_save_pins::CallSave;
use super::pinned_body::page_table;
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
        // Such a part has no Rec, which the facts below read.
        if !self.has_source(child) {
            return self.sourceless_part_first_call(host, child, m, target);
        }
        let measured = match self.unlinked_part_call_saves(host, child, m, target)? {
            Some(CallSave::Saves) => Some(None),
            Some(CallSave::Fails(kind)) => self
                .failing_save_measured(host, child, m, target)?
                .map(|typed| Some((kind, typed))),
            None => None,
        };
        // What no cell of PR 2213 measures keeps the narrower rule of corpus PR 2053, or saves nothing at the call.
        let Some(fails) = measured else {
            return self.save_typed_new_host_at_part_visible(host, child, m, target.is_none());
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

    /// [`Session::save_host_edit_at_unlinked_part_call`] on a part without a source table (al-runner issue 11180):
    /// `Ok(true)` (nothing saved, nothing else to do) on the cells of corpus PR 2519,
    /// pages/parts/NoSourcePartTypedCall.al (codeunit 62580 "LT NSC Tests"), under assumption
    /// `sourceless-part-first-call-no-save`: Value() of a part field or Visible() of the part, on a Card, ListPlus or
    /// Document host with that one part, opened with OpenEdit, as the next call after one SetValue, on the code of
    /// [`Session::sourceless_cell_code`]; the part in the content
    /// area or the FactBoxes gives the same. Any other call that [`Session::unlinked_part_call_saves`] would read is refused;
    /// the rest goes on as for a host that saves nothing here.
    fn sourceless_part_first_call(
        &mut self,
        host: &St,
        child: &St,
        m: PageMethod,
        target: Option<&ControlTarget>,
    ) -> Result<bool, Signal> {
        if !self.part_call_reaches_save_facts(host, child, m, target) {
            return Ok(false);
        }
        let o = host.borrow().object as usize;
        let measured_host = matches!(
            self.engine.object_facts[o].page_type,
            Some(al_ir::PageType::Card | al_ir::PageType::ListPlus | al_ir::PageType::Document)
        );
        let measured_call = matches!(
            (m, target),
            (PageMethod::Visible, None) | (PageMethod::Value, Some(ControlTarget::Control(_)))
        );
        let edit = matches!(
            Self::part_host_opened(child),
            Some((true, PageMode::Edit, false, false))
        );
        // PR 2519 makes one SetValue after the open and then the call (a read of the part's control is no step).
        let steps = Self::part_steps(child);
        let measured_steps = matches!(
            (target, steps.as_deref()),
            (Some(_), Some([PartStep::Host(TestCall::Write(_))]))
                | (
                    None,
                    Some([
                        PartStep::Host(TestCall::Write(_)),
                        PartStep::Own(TestCall::Page(PageMethod::Visible))
                    ])
                )
        );
        let as_opened = {
            let h = host.borrow();
            h.still_as_opened() && h.tree_calls.iter().all(|c| !c.failed)
        };
        // With a sibling part, its later first call would see this one and skip the save rule: unmeasured.
        let one_part = page_of(&self.engine(), host)
            .controls
            .iter()
            .filter(|c| c.kind == ir::ControlKind::Part)
            .count()
            == 1;
        if !(measured_host
            && measured_call
            && edit
            && measured_steps
            && as_opened
            && one_part
            && self.sourceless_cell_code(host, child, steps.as_deref()))
        {
            return unsupported(
                "this first call on a part without a source table while its host holds a typed, unsaved edit (whether the \
                 host saves is measured only for Value() or Visible() as the next call after one SetValue on a Card, \
                 ListPlus or Document with that one CardPart, a typed Text field and no other code, opened with OpenEdit)",
            );
        }
        al_builtins::assumptions::assume(al_builtins::assumptions::Assumption::SourcelessPartFirstCallNoSave);
        Ok(true)
    }

    /// Whether the typed control, the pages, the host's table and their code are of the kind PR 2519 measures: a typed Text
    /// field with no validate code, a host whose only trigger is OnModifyRecord over a table with none, a CardPart whose only
    /// trigger is OnOpenPage, no page or table extension and no event subscriber.
    fn sourceless_cell_code(&self, host: &St, child: &St, steps: Option<&[PartStep]>) -> bool {
        let Some([PartStep::Host(TestCall::Write(typed)), ..]) = steps else {
            return false;
        };
        let engine = self.engine();
        let program = &engine.program;
        let (h, c) = (host.borrow().object as usize, child.borrow().object as usize);
        let Some(t) = page_table(program, h) else {
            return false;
        };
        let Some(table) = program.objects[t].table.as_ref() else {
            return false;
        };
        let only = |st: &St, trigger: &str| {
            let page = page_of(&engine, st);
            page.triggers.iter().all(|(n, _)| n == trigger)
                && page.extensions.is_empty()
                && page.ext_triggers.is_empty()
                && page
                    .controls
                    .iter()
                    .all(|k| k.triggers.is_empty() && k.ext_triggers.is_empty())
        };
        let typed_text = matches!(
            page_of(&engine, host).controls.get(*typed).map(|k| &k.binding),
            Some(ir::Binding::Field(f)) if table.fields.get(*f).is_some_and(|f| {
                matches!(f.ty, RtType::Text(_)) && f.on_validate.is_none() && f.ext_before_validate.is_empty()
            })
        );
        typed_text
            && only(host, "onmodifyrecord")
            && only(child, "onopenpage")
            && engine.object_facts[c].page_type == Some(al_ir::PageType::Other("cardpart".into()))
            && table.extensions.is_empty()
            && !program.objects[t].routines.iter().any(|r| r.is_trigger)
            && ![h, c, t].iter().any(|&o| engine.events.any_subscriber_of(o))
    }

    /// Whether call `m` on `target` of part `child` is one whose save [`Session::unlinked_part_call_saves`] decides by the
    /// host's and the part's records: the call, the open and the host's place are a cell's kind (see there).
    fn part_call_reaches_save_facts(
        &mut self,
        host: &St,
        child: &St,
        m: PageMethod,
        target: Option<&ControlTarget>,
    ) -> bool {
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
        measured_call
            && opened
            && top_level
            && host.borrow().hidden_parts.is_empty()
            && self.plain_rec(&self.page_rec(host), None)
    }

    fn plain_rec(&self, rec: &Rec, group: Option<i32>) -> bool {
        let r = rec.borrow();
        !r.marked_only && !r.temporary && r.filters.iter().all(|f| Some(f.group) == group)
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
        // The moves after the swallow are measured with the one host row the SetValue inserted.
        if call != m || !typed_name || !state || !self.source_table_empty(child) || !self.source_table_holds(host, 1) {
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
        if !self.part_call_reaches_save_facts(host, child, m, target)
            || !self.plain_rec(&self.page_rec(child), Some(super::parts::LINK_GROUP))
        {
            return Ok(None);
        }
        Ok(self.part_call_save_cell(host, child))
    }
}
