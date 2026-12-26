//! The save of a TestPage host's unsaved edit at the first call on a part (`save_host_edit_at_part_call`, for a part with or
//! without a link; al-runner issues 10511, 10725 and 10828). The linked gate is `linked_part_saves_host_edit.rs`; this file
//! holds the entry point and the gate of a part without a link. The test opened a ListPlus, a Card or a Document host with OpenNew or OpenEdit and typed a host field: a SetValue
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
//! `[H.OnModify:/N1//0;]`). A part linked to the host's key has its own gate (`linked_part_saves_host_edit.rs`), else it
//! keeps `first_part_access`'s rule. The other facts the probes vary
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
//! Insert's error waiting is refused. Entry point: `save_host_edit_at_part_call`, called by `first_part_access`
//! (`parts.rs`); it also serves the same save for a part linked to the host's key on the shape
//! `linked_part_saves_host_edit.rs` names (corpus PRs 2245, 2508 and 2723). The insert of a host nothing was typed into, at a
//! part's first call, is another rule (`new_host_on_part_access`). A part without a source table has its own rule, `sourceless_part_first_call`: its
//! measured cells save nothing at the call, under assumption `sourceless-part-first-call-no-save` (corpus PRs 2519 and
//! 2646, which measures 2 and 7 stored rows, host fields and parts). A host with a part link value that failed its validation at
//! the open answers its part calls itself (`open/failed_link.rs`) and saves first by `save_typed_host_beside_failed_link`.

use super::open::{open_pinned, part_host, raised_by_error_statement, scope_of_host, shows_row};
use super::part_call_save_pins::CallSave;
use super::pinned_body::{Callees, Names, callees_deep_are, page_lines, page_table};
use super::pinned_shape::{PartStep, TestCall};
use super::*;
use crate::pages::state::FailedLinkScope;
use al_builtins::assumptions::{Assumption, assume};
use al_builtins::page_op::PageMethod;

/// Page 62582 "LT NSC Part" (NoSourcePartTypedCallPages.al:9).
const SOURCELESS_PART: &[&str] = &[
    "PageType = CardPart",
    "ApplicationArea = All",
    "UsageCategory = None",
    "field PartNote in - = var PartNote: Text {applicationarea=All}",
    "trigger onopenpage: begin PartNote := 'note'; end",
];

/// `Add` of codeunit 53001 "SH Trace", the one procedure the cells' host trigger calls.
const TRACE_ADD: &[&str] = &[
    "\"«L»\".Add: var Entry: Record \"«E»\"; begin Lines.Add(Line); if AlsoToTable then begin Entry.\"Line\" := CopyStr(Line, 1, 250); \
     Entry.Insert(); end; end",
];

/// The position of the Name field in the probes' host tables.
pub(super) const NAME: usize = 1;

impl Session {
    /// The first call `m` on part `child` of `host` (on its control `target`, or on the part itself; `field_read`: a
    /// `Value()` read of that control), while `host` holds an unsaved edit of its stored row: on a measured cell it saves
    /// the edit and answers `Ok(true)`, otherwise `Ok(false)` and nothing happens. A part without a link runs through
    /// assumption `unlinked-part-call-saves-host-edit` (a failed save is swallowed, `swallow_part_call_save`), a part
    /// linked to the host's key through `linked-part-call-saves-host-edit` (`linked_part_saves_host_edit.rs`
    /// `linked_part_call_saves`; its cells hold no failing save, so one refuses).
    pub(super) fn save_host_edit_at_part_call(
        &mut self,
        host: &St,
        child: &St,
        m: PageMethod,
        target: Option<&ControlTarget>,
        field_read: bool,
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
        let (linked, fails) = if let Some(fails) = measured {
            al_builtins::assumptions::assume(al_builtins::assumptions::Assumption::UnlinkedPartCallSavesHostEdit);
            (false, fails)
        } else if (target.is_none() || field_read) && self.linked_part_call_saves(host, child, m, target)? {
            al_builtins::assumptions::assume(al_builtins::assumptions::Assumption::LinkedPartCallSavesHostEdit);
            (true, None)
        } else {
            // What no cell of PR 2213 measures keeps the narrower rule of corpus PR 2053, or saves nothing at the call.
            return self.save_typed_new_host_at_part_visible(host, child, m, target.is_none());
        };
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
            return unsupported(if linked {
                "a duplicate Insert whose error waits, in the save at the first call on a part linked by SubPageLink (not pinned)"
            } else {
                "a duplicate Insert whose error waits, in the save at the first call on a part without a link (not pinned)"
            });
        }
        match (r, fails) {
            (Ok(()), None) => Ok(true),
            (Err(Signal::Error(e)), Some((kind, typed))) => self
                .swallow_part_call_save(host, *e, &before, kind, typed)
                .map(|()| true),
            (Ok(()), Some(_)) => unsupported(
                "a save at the first call on a part without a link that stored the edit, of a host whose triggers fail in every cell (not pinned)",
            ),
            // The linked gate admits only the probe's tables, whose triggers only log (`tables_are`): neither this error nor
            // the waiting duplicate Insert above happens there, and these arms keep an unforeseen one from being served.
            (Err(Signal::Error(_)), None) => unsupported(if linked {
                "a failing save at the first call on a part linked by SubPageLink (not pinned)"
            } else {
                "a failing save at the first call on a part without a link, of a host whose triggers save in every cell (not pinned)"
            }),
            (Err(e), _) => Err(e),
        }
    }

    /// Stores what the test typed into the host of part `st`, one with a failed link value whose parts all have a measured form, at the
    /// test call `name` on the part (`on_field`: on a field of it; `writes`: `.Value :=`). The first call on a part stores it, Activate
    /// and SetValue on a field always do, no later call does (the `TypedHost_*` cells of "PGF Typed Host Tests"). An `Error(...)` of
    /// the save is swallowed: nothing is stored, and Close does not ask again (`TypedHost_Coded_Fail_*`).
    pub(super) fn save_typed_host_beside_failed_link(
        &mut self,
        st: &St,
        name: PageMethod,
        on_field: bool,
        writes: bool,
    ) -> Result<(), Signal> {
        let Some((host, _)) = part_host(st) else {
            return Ok(());
        };
        if !host.borrow().dirty || scope_of_host(st) != Some(FailedLinkScope::Measured) {
            return Ok(());
        }
        if !call_measured_after_typing(name, on_field) || !self.typed_host_save_measured(&host)? {
            if open_pinned(&host) {
                // Main's rules (`first_part_access`).
                return Ok(());
            }
            return unsupported(format!(
                "TestPart.{name} after the test typed into a host with a failed link value (whether this call stores its row is not pinned)"
            ));
        }
        let writes = writes && name == PageMethod::Value;
        let focuses = on_field && (writes || matches!(name, PageMethod::Activate | PageMethod::SetValue));
        // `first_part_access` has nothing left to store.
        let reached = std::mem::replace(&mut st.borrow_mut().part_accessed, true);
        // Main stores the row there too, by the rules for a part write and for the first field read (`first_part_access`).
        let as_main = open_pinned(&host)
            && shows_row(st)
            && (writes || name == PageMethod::SetValue || (on_field && name == PageMethod::Value && !reached));
        // Where main opens the host, only a save that does something is a new answer: it is marked below.
        if !open_pinned(&host) {
            assume(Assumption::PartLinkErrorSwallowed);
        }
        if !focuses && reached {
            return Ok(());
        }
        let used = self.ret_used;
        // With the error of such a save BC drops a value written to a row of the part too, which is not modelled.
        let writes_row = (writes || name == PageMethod::SetValue) && shows_row(st);
        host.borrow_mut().part_call_saving = !writes_row;
        let stored = self.write_mark();
        let saved = self.save_row(&host);
        host.borrow_mut().part_call_saving = false;
        self.ret_used = used;
        if !as_main && self.write_mark() != stored {
            assume(Assumption::PartLinkErrorSwallowed);
        }
        match saved {
            // Not swallowed on a host the merged tests pin: Close raises it, as on main, but the triggers ran here too.
            Err(Signal::Error(_)) if !writes_row => {
                assume(Assumption::PartLinkErrorSwallowed);
                return Ok(());
            }
            saved => saved?,
        }
        // OnModifyRecord answered false: nothing is stored, and Close does not ask again (`TypedHost_Coded_Veto_*`).
        if std::mem::replace(&mut host.borrow_mut().dirty, false) {
            assume(Assumption::PartLinkErrorSwallowed);
        }
        Ok(())
    }

    /// What the save of `st` answers, which ended with `saved` and began at the write mark `stored`: on a host with a failed link value
    /// whose parts all have a measured form, BC swallows an `Error(...)` of the save that a call on a part or Close asked for
    /// (`TypedHost_Coded_Fail_*`). Every other error is raised as on main where the merged tests pin the open, else refused.
    pub(super) fn failed_save_beside_failed_link(
        &mut self,
        st: &St,
        saved: Result<(), Signal>,
        stored: (i64, u64),
    ) -> Result<(), Signal> {
        let measured = (st.borrow().failed_link.as_ref()).is_some_and(|l| l.scope == FailedLinkScope::Measured);
        let Err(Signal::Error(e)) = saved else {
            return saved;
        };
        if !measured {
            return Err(Signal::Error(e));
        }
        let asked = st.borrow().part_call_saving || st.borrow().close.saving;
        if asked && raised_by_error_statement(&e) && self.write_mark() == stored {
            assume(Assumption::PartLinkErrorSwallowed);
            st.borrow_mut().dirty = false;
            self.last_error = al_builtins::native::unpinned_error();
            return Ok(());
        }
        if open_pinned(st) {
            return Err(Signal::Error(e));
        }
        unsupported(
            "an error other than Error(...), or after a write, in the save of a host with a failed link value, or in a save no call on a part and no Close asked for (not pinned)",
        )
    }

    /// Whether the save of the row of `host` has the form of the `TypedHost_*` cells: a stored row, on a page that allows it, without a
    /// table extension or a subscriber of the page.
    fn typed_host_save_measured(&mut self, host: &St) -> Result<bool, Signal> {
        let engine = self.engine();
        let page = host.borrow().object as usize;
        let rec = self.page_rec(host);
        let table = rec.borrow().table as usize;
        // `first_part_access` saves nothing for the two either.
        if !shows_row(host) || rec.borrow().temporary || self.stored_row(&rec)?.is_none() {
            return Ok(false);
        }
        Ok(
            !matches!(flag_denied(&engine, page, "ModifyAllowed"), Ok(true) | Err(_))
                && !engine.events.any_subscriber_of(page)
                && (engine.program.objects[table].table.as_ref()).is_some_and(|t| t.extensions.is_empty()),
        )
    }

    /// [`Session::save_host_edit_at_part_call`] on a part without a source table (al-runner issue 11180):
    /// `Ok(true)` (nothing saved, nothing else to do) on the cells of corpus PRs 2519 and 2646,
    /// pages/parts/NoSourcePartTypedCall.al (codeunit 62580 "LT NSC Tests"), under assumption
    /// `sourceless-part-first-call-no-save`: Value() of the part's field or Visible() of the part, the next call after one
    /// SetValue, on a host opened with OpenEdit, after a GoToRecord or none and reads of the host; the pages, the trace procedure and the edited row as the cells' (see
    /// [`Session::sourceless_cell_pages`] and [`Session::sourceless_cell_edit`]). Any other call that
    /// [`Session::unlinked_part_call_saves`] would read is refused; the rest goes on as for a host that saves nothing here.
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
        let opened = matches!(
            Self::part_host_opened(child),
            Some((true, PageMode::Edit, false, false))
        );
        let as_opened = {
            let h = host.borrow();
            h.still_as_opened() && h.tree_calls.iter().all(|c| !c.failed)
        };
        // A read of the part's own control is no step.
        let steps = Self::part_steps(child);
        // A GoToRecord and then reads of the host before the SetValue are measured (PR 2646, `before`, Rows<n>To<k>).
        let steps = steps.as_deref().map(|s| match s {
            [PartStep::Host(TestCall::Page(PageMethod::GoToRecord)), rest @ ..] => rest,
            s => s,
        });
        let steps = steps.map(|mut s| {
            while let [PartStep::Host(TestCall::Read), rest @ ..] = s {
                s = rest;
            }
            s
        });
        let typed = match (m, target, steps) {
            (PageMethod::Value, Some(ControlTarget::Control(_)), Some(&[PartStep::Host(TestCall::Write(typed))])) => {
                Some(typed)
            }
            (
                PageMethod::Visible,
                None,
                Some(
                    &[
                        PartStep::Host(TestCall::Write(typed)),
                        PartStep::Own(TestCall::Page(PageMethod::Visible)),
                    ],
                ),
            ) => Some(typed),
            _ => None,
        };
        let measured = match typed {
            Some(typed) if opened && as_opened && self.sourceless_cell_pages(host, child) => {
                self.sourceless_cell_edit(host, typed)?
            }
            _ => false,
        };
        if !measured {
            return unsupported(
                "this first call on a part without a source table while its host holds a typed, unsaved edit (whether the \
                 host saves is measured only for the pages, the edit and the steps of corpus PRs 2519 and 2646)",
            );
        }
        al_builtins::assumptions::assume(al_builtins::assumptions::Assumption::SourcelessPartFirstCallNoSave);
        child.borrow_mut().served_unsaved = true;
        Ok(true)
    }

    /// Whether the host page, the part page and the trace procedure read line for line as a cell of PR 2519 or 2646: a
    /// Card, ListPlus or Document over record fields and parts, in the content area or the FactBoxes, whose one trigger logs; a
    /// CardPart over one Text variable its OnOpenPage sets; no extension and no event subscriber.
    fn sourceless_cell_pages(&self, host: &St, child: &St) -> bool {
        let engine = self.engine();
        let program = &engine.program;
        let (h, c) = (host.borrow().object as usize, child.borrow().object as usize);
        let mut callees = Callees::new();
        let (Some(host_lines), Some(part_lines)) = (
            page_lines(program, h, &mut callees),
            page_lines(program, c, &mut callees),
        ) else {
            return false;
        };
        // Any number of record fields after the first, and any number of parts of the same page in the same area (PR 2646:
        // 2 and 7 of each).
        let field_lines: Vec<&str> = host_lines
            .iter()
            .map(String::as_str)
            .filter(|l| {
                l.starts_with("field ")
                    && l.ends_with(" {applicationarea=All}")
                    && l.contains(" in General = ")
                    && !l.contains(" = var ")
            })
            .collect();
        let read = |page_type: &str, factbox: &str| {
            let names = &mut Names::default();
            let page_type = format!("PageType = {page_type}");
            let parts: Vec<String> = host_lines
                .iter()
                .filter_map(|l| {
                    l.strip_prefix(factbox)?
                        .strip_prefix("part ")?
                        .split_once(" in - page ")
                })
                .map(|(name, _)| format!("{factbox}part {name} in - page «P» {{applicationarea=All}}"))
                .collect();
            let mut want = vec![
                page_type.as_str(),
                "SourceTable = \"«T»\"",
                "ApplicationArea = All",
                "UsageCategory = None",
                "group General in - {}",
                "field Note in General = «F» {applicationarea=All}",
            ];
            want.extend(field_lines.iter().skip(1).copied());
            want.extend(parts.iter().map(String::as_str));
            // The pinned pages log one field or two (PR 2646).
            let logs_two = "trigger onmodifyrecord: var Log: Codeunit \"«L»\"; begin Log.Add(((('OnModify:' + Rec.\"«F»\") + '|') + Rec.\"«G»\")); end";
            want.push(if host_lines.iter().any(|l| l.contains("+ '|')")) {
                logs_two
            } else {
                "trigger onmodifyrecord: var Log: Codeunit \"«L»\"; begin Log.Add(('OnModify:' + Rec.\"«F»\")); end"
            });
            !parts.is_empty()
                && page_of(&engine, host)
                    .controls
                    .iter()
                    .all(|c| c.part_page.is_some() || matches!(c.binding, ir::Binding::Field(_) | ir::Binding::None))
                && names.lines_are(&host_lines, &want)
                && names.lines_are(&part_lines, SOURCELESS_PART)
                && names.bound('P') == Some(program.objects[c].name.as_str())
                && callees_deep_are(&engine, &callees, TRACE_ADD, names)
        };
        ["Card", "ListPlus", "Document"]
            .iter()
            .any(|t| ["", "factbox "].iter().any(|f| read(t, f)))
            && ![h, c]
                .iter()
                .chain(callees.iter().map(|(o, _)| o))
                .any(|&o| engine.events.any_subscriber_of(o))
    }

    pub(super) fn any_part_served_unsaved(host: &St) -> bool {
        let h = host.borrow();
        h.parts
            .iter()
            .chain(h.hidden_parts.iter())
            .any(|(_, c)| c.try_borrow().is_ok_and(|c| c.served_unsaved))
    }

    /// Whether `host`'s edit is the cells': its table has an Integer primary key and either no trigger, extension or event
    /// subscriber or only the code of the probe's fixture table ([`Session::universal_fixture_code`]), and the row
    /// shown differs from it in the typed Text field alone, which is not blank.
    fn sourceless_cell_edit(&mut self, host: &St, typed: usize) -> Result<bool, Signal> {
        let Some(t) = page_table(&self.engine().program, host.borrow().object as usize) else {
            return Ok(false);
        };
        let pos = {
            let engine = self.engine();
            let object = &engine.program.objects[t];
            let Some(table) = object.table.as_ref() else {
                return Ok(false);
            };
            let Some(&ir::Binding::Field(pos)) = page_of(&engine, host).controls.get(typed).map(|c| &c.binding) else {
                return Ok(false);
            };
            let key_is_integer = matches!(
                table.keys.first().map(Vec::as_slice),
                Some(&[k]) if k != pos && table.fields.get(k).is_some_and(|f| matches!(f.ty, RtType::Integer))
            );
            let text = table.fields.get(pos).is_some_and(|f| {
                matches!(f.ty, RtType::Text(_)) && f.on_validate.is_none() && f.ext_before_validate.is_empty()
            });
            if !key_is_integer || !text {
                return Ok(false);
            }
            pos
        };
        let plain = {
            let engine = self.engine();
            let object = &engine.program.objects[t];
            object.table.as_ref().is_some_and(|s| s.extensions.is_empty())
                && !object.routines.iter().any(|r| r.is_trigger)
                && !engine.events.any_subscriber_of(t)
        };
        if !(plain || self.universal_fixture_code(t)) {
            return Ok(false);
        }
        let Some(changed) = self.edited_fields(host)? else {
            return Ok(false);
        };
        let fields = self.page_rec(host).borrow().fields.to_vec();
        let blank = matches!(fields.get(pos), Some(Value::Text(t)) if t.is_empty());
        Ok(changed == [pos] && !blank)
    }

    /// Where the record `host` holds differs from its stored row (an unwritten Blob is no difference); `None` when no row
    /// is stored.
    fn edited_fields(&mut self, host: &St) -> Result<Option<Vec<usize>>, Signal> {
        let hrec = self.page_rec(host);
        let Some(stored) = self.gate_read(|s| s.stored_row(&hrec))? else {
            return Ok(None);
        };
        let fields = hrec.borrow().fields.to_vec();
        let changed: Vec<usize> = (0..fields.len().max(stored.len()))
            // The probe's table has a Blob field, which no value compare reads, and an empty slot that reads Null.
            .filter(|&i| {
                !(fields.get(i..=i).zip(stored.get(i..=i))).is_some_and(|(a, b)| {
                    matches!((a, b), ([Value::Null], [Value::Null])) || Self::same_but_unwritten_blobs(a, b)
                })
            })
            .collect();
        Ok(Some(changed))
    }

    /// Whether the edit `host` holds differs from its stored row in one Text field outside the primary key that is not blank,
    /// as `P.Name.SetValue('N1')` leaves it in the cells of corpus PRs 2245, 2508 and 2723. No cell types a blank value.
    pub(super) fn one_text_field_edited(&mut self, host: &St) -> Result<bool, Signal> {
        let Some(changed) = self.edited_fields(host)? else {
            return Ok(false);
        };
        let hrec = self.page_rec(host);
        let t = self.table(&hrec)?;
        let fields = &hrec.borrow().fields;
        Ok(matches!(changed.as_slice(), &[i]
            if matches!(t.fields.get(i).map(|f| &f.ty), Some(RtType::Text(_)))
                && !t.keys[0].contains(&i)
                && matches!(fields.get(i), Some(Value::Text(v)) if !v.trim().is_empty())))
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

/// Whether the `TypedHost_*` cells make the test call `name` on a part (`on_field`: on a field of it) after typing into the host.
fn call_measured_after_typing(name: PageMethod, on_field: bool) -> bool {
    use PageMethod as M;
    if matches!(name, M::Visible | M::Enabled | M::Caption | M::Editable) {
        return true;
    }
    if on_field {
        matches!(
            name,
            M::Value
                | M::SetValue
                | M::Activate
                | M::AssertEquals
                | M::DrillDown
                | M::AsBoolean
                | M::AsDate
                | M::AsDecimal
                | M::AsInteger
                | M::AsTime
        )
    } else {
        matches!(
            name,
            M::First | M::Last | M::Next | M::Previous | M::New | M::GoToKey | M::FindFirstField | M::Filter
        )
    }
}
