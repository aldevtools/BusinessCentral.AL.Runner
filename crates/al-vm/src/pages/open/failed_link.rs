//! A part whose link value fails its validation as the host opens (al-runner issue 7392).
//!
//! BC swallows an `Error(...)` of the validation, puts the line back as stamped, runs OnNewRecord and OnAfterGetCurrRecord once and
//! goes on; from then on the host and all its parts take no new line and say Editable No, and a part that showed no row shows none
//! (`Assumption::PartLinkErrorSwallowed`). Entry points: `part_open_link_validate_failed` (part_links.rs, the validation of a blank
//! line), `blank_line_beside_failed_link` (the parts that open after it), `call_beside_failed_link` and
//! `control_call_beside_failed_link` (test calls), `read_part_after_failed_link` (every later read of a part). What the test typed
//! into the host is stored at the first call on a part as on every other page (`part_call_stores_pending.rs`):
//! `save_typed_host_beside_failed_link` says which calls reach that rule here.
//!
//! Only parts of the content area. A host with a part in the FactBoxes area keeps main's answer: BC does not validate the link value of
//! such a part at the open, which is not modelled.
//!
//! On a Document whose open the merged tests pin (`FailedLink::open_pinned`) main went on after the error: a shape no cell measures
//! keeps main's answer there. On every other host main refused the open, and such a shape is still refused.

use super::*;
use crate::pages::state::{FailedLink, FailedLinkScope, LinkReopen};
use al_builtins::assumptions::{Assumption, assume};
use al_builtins::filter::FilterExpr;
use al_builtins::native::{AlError, text_of};
use al_builtins::page_op::{PageMethod, PageOp, PageRecv};

/// What BC does with the error of a link value (`Session::failed_link_answer`).
enum Answer {
    /// The error is swallowed and the open goes on.
    Swallowed,
    /// The open raises it.
    Raised,
    /// The open raises it with the code of the client's abort.
    Aborted,
    /// BC does something else, or no cell measures it: the fact.
    Refused(&'static str),
}

impl Session {
    /// The first validation of a part's link value raised `e` as the host opened, or as the test typed another value into the host
    /// field the link reads. `Error(...)` is swallowed (corpus:"LT QJ Part Propagation Tests"/QT_ValPartSplit_Empty_Last_KeyValidateErrors
    /// `open = ok`, `log-open = T.Doc.V(H1 x= ln=0) V.NEW(H1 0 x= 0 below=Yes) V.AGCR(H1 0 a=0 x=H1 0)`;
    /// corpus:"LT QJ Part Propagation Tests"/QT_ValPartPlain_Empty_Last_KeyValidateErrors;
    /// corpus:"PGA LV Link Validate Hosts"/CardBoth_EmptyLines_LinkValidateFails and the CardSplit_, CardDelayed_ and
    /// ListPlusBoth_ tests beside it).
    ///
    /// The first two tests pin a Document host whose part sets both or neither of AutoSplitKey and DelayedInsert: such an open
    /// carries no mark. Everything else is a cell of the assumption, or is refused with the fact.
    pub(super) fn part_open_link_validate_failed(
        &mut self,
        st: &St,
        mut e: Box<AlError>,
        first: bool,
    ) -> Result<(), Signal> {
        let reopen = st.borrow().link_reopen;
        if !first || (!self.part_open_running && reopen == LinkReopen::No) {
            return Err(Signal::Error(e));
        }
        let Some((host, control)) = part_host(st) else {
            return Err(Signal::Error(e));
        };
        let answer = if reopen == LinkReopen::Done {
            Answer::Refused("after another value of the host field was accepted")
        } else {
            self.failed_link_answer(&host, control, st, &e)
        };
        match answer {
            Answer::Swallowed => {}
            Answer::Raised => {
                assume(Assumption::PartLinkErrorSwallowed);
                return Err(Signal::Error(e));
            }
            Answer::Aborted => {
                assume(Assumption::PartLinkErrorSwallowed);
                e.code = "ClientPageAbort:FormAbort".into();
                return Err(Signal::Error(e));
            }
            Answer::Refused(fact) => {
                return unsupported(format!(
                    "a part's link value failed its validation as the host opened, {fact} (not pinned)"
                ));
            }
        }
        let open_pinned = self.failed_open_pinned(&host, st);
        // The merged tests measure Error(...), not a TableRelation that finds nothing in a part after the failed one.
        let after_failed = host.borrow().failed_link.is_some();
        if reopen != LinkReopen::No || !open_pinned || (after_failed && e.raised_by.relation.is_some()) {
            assume(Assumption::PartLinkErrorSwallowed);
        }
        // What an earlier link value's OnValidate assigned is gone too: only the stamp is left.
        let rec = self.page_rec(st);
        let table = rec.borrow().table as usize;
        let failed = std::mem::replace(&mut rec.borrow_mut().fields, self.initial_fields(table));
        self.stamp_from_filters(st, false)?;
        if !Self::same_values(&failed, &rec.borrow().fields) {
            assume(Assumption::PartLinkErrorSwallowed);
        }
        let saves = SavesAsked::take(st);
        let went_on = self.part_trigger_and_event(st, "onnewrecord", "onnewrecordevent", Some(true), open_pinned)?;
        saves.refuse_new_ones(st, !open_pinned)?;
        if went_on {
            self.set_xrec(st);
            self.part_trigger_and_event(
                st,
                "onaftergetcurrrecord",
                "onaftergetcurrrecordevent",
                None,
                open_pinned,
            )?;
        }
        // What GetLastErrorText reads after the swallowed error is not pinned.
        self.replace_last_error(al_builtins::native::unpinned_error());
        let host_key = self.row_key(&self.page_rec(&host))?;
        let scope = if !self.is_card_or_document(&host) {
            FailedLinkScope::OpenOnly
        } else if shows_row(&host)
            && self.error_measured(&host, control, &e)
            && self.other_parts_measured(&host, control)
        {
            FailedLinkScope::Measured
        } else {
            FailedLinkScope::AsBefore
        };
        let rows = self.view_row_count(st)?;
        let mut h = host.borrow_mut();
        let link = h.failed_link.get_or_insert_with(|| FailedLink {
            host_key,
            scope,
            parts: Vec::new(),
            rows_at_open: Vec::new(),
            open_pinned,
            typing: None,
            typed: false,
            kept_error: None,
            read_again: false,
        });
        link.parts.push(control);
        link.rows_at_open.push((control, rows));
        Ok(())
    }

    /// Whether the merged tests pin the open of `host` with the failed part `st`: a Document, both or neither of AutoSplitKey and
    /// DelayedInsert.
    fn failed_open_pinned(&self, host: &St, st: &St) -> bool {
        let engine = self.engine();
        let object = st.borrow().object as usize;
        let on = |name: &str| {
            (engine.program.objects[object].properties.iter()).any(|(k, v)| k.eq_ignore_ascii_case(name) && is_true(v))
        };
        engine.object_facts[host.borrow().object as usize].page_type == Some(al_ir::PageType::Document)
            && on("AutoSplitKey") == on("DelayedInsert")
    }

    /// What BC does with the error `e` of the link value of part `control` of `host` (the cells of the assumption).
    fn failed_link_answer(&self, host: &St, control: usize, st: &St, e: &AlError) -> Answer {
        use al_ir::PageType::{Card, Document, List, ListPlus, StandardDialog, Worksheet};
        let engine = self.engine();
        let controls = &page_of(&engine, host).controls;
        let h = host.borrow();
        let page_type = engine.object_facts[h.object as usize].page_type.as_ref();
        let by_error = raised_by_error_statement(e);
        let measured = self.other_parts_measured(host, control);
        if self.failed_open_pinned(host, st)
            && !(measured && self.only_part(host) && e.code == "NCLCSRTS:TableErrorStr")
        {
            // The merged tests' form, or a neighbor of it that no cell contradicts.
            let on_row = h.cursor == Cursor::Row && !h.draft;
            return if h.lookup && on_row && by_error && measured && self.only_part(host) {
                Answer::Aborted
            } else {
                Answer::Swallowed
            };
        }
        if !matches!(
            page_type,
            Some(Card | Document | List | ListPlus | StandardDialog | Worksheet)
        ) {
            Answer::Refused("on a host of a page type whose sequence differs or is not measured")
        } else if controls[control].factbox {
            Answer::Refused("in the FactBoxes area")
        } else if h.cursor != Cursor::Row || h.draft {
            Answer::Refused("on a host that shows no stored row")
        } else if h.failed_link.is_some() && e.raised_by.relation.is_some() && self.one_plain_relation(host, control) {
            // After a part whose link value failed, BC swallows the error of a TableRelation too.
            Answer::Swallowed
        } else if !self.is_card_or_document(host)
            && (h.lookup || !by_error || (controls.iter().filter(|c| c.kind == ir::ControlKind::Part)).count() > 1)
        {
            Answer::Refused(
                "on a host that is no Card or Document, for lookup, beside another part or with an error other than Error(...)",
            )
        } else if !measured {
            // With a part linked through a Provider BC ends the test ("Page ... has to close.").
            Answer::Refused(
                "beside a part linked through a Provider or a part or link value of another unmeasured form",
            )
        } else if h.lookup && by_error && self.only_part(host) {
            Answer::Aborted
        } else if !h.lookup && e.code == "NCLCSRTS:TableErrorStr" && self.only_part(host) {
            // FieldError.
            Answer::Raised
        } else if h.lookup || !by_error {
            Answer::Refused("with an error other than Error(...), or than FieldError on the only part")
        } else {
            Answer::Swallowed
        }
    }

    /// Whether the cells have the error `e` of the link value of part `control` of `host`: an `Error(...)`, or a missing row of a plain
    /// TableRelation after another part's link value failed.
    fn error_measured(&self, host: &St, control: usize, e: &AlError) -> bool {
        raised_by_error_statement(e)
            || (host.borrow().failed_link.is_some()
                && e.raised_by.relation.is_some()
                && self.one_plain_relation(host, control))
    }

    /// Whether the parts of `host` have a form the cells have beside a failed link value of part `control`: it is the only part, or all
    /// have the form of `part_measured_beside`. None stands in the FactBoxes area, is linked through a Provider or asks its page trigger for
    /// rows.
    pub(super) fn other_parts_measured(&self, host: &St, control: usize) -> bool {
        let engine = self.engine();
        let page = page_of(&engine, host);
        if self.only_part(host) {
            let h = host.borrow();
            let own = h.parts.iter().find(|(i, _)| *i == control);
            return !page.controls[control].factbox
                && (page.controls[control].part_link.as_ref()).is_none_or(|l| l.provider.is_none())
                && self.link_values_keep_their_text(host, control)
                && own.is_none_or(|(_, p)| !self.declares(p, "onfindrecord") && !self.declares(p, "onnextrecord"));
        }
        (page.controls.iter().enumerate())
            .filter(|(_, c)| c.kind == ir::ControlKind::Part)
            .all(|(i, _)| self.part_measured_beside(host, i))
    }

    fn only_part(&self, host: &St) -> bool {
        let engine = self.engine();
        let controls = &page_of(&engine, host).controls;
        controls.iter().filter(|c| c.kind == ir::ControlKind::Part).count() == 1
    }

    /// Whether part `control` of `host` has the form of the parts of the cells: a visible ListPart of the content area, linked by one
    /// field or not at all, whose page and control set nothing else that can matter. AutoSplitKey and DelayedInsert change no answer.
    pub(super) fn part_measured_beside(&self, host: &St, control: usize) -> bool {
        // The properties the cells set, and those that only name, describe or place the page or the control.
        const PAGE: [&str; 13] = [
            "pagetype",
            "sourcetable",
            "autosplitkey",
            "delayedinsert",
            "caption",
            "captionml",
            "applicationarea",
            "usagecategory",
            "extensible",
            "permissions",
            "obsoletestate",
            "obsoletereason",
            "obsoletetag",
        ];
        const CONTROL: [&str; 9] = [
            "subpagelink",
            "updatepropagation",
            "visible",
            "applicationarea",
            "caption",
            "captionml",
            "tooltip",
            "tooltipml",
            "provider",
        ];
        let engine = self.engine();
        let at_host = &page_of(&engine, host).controls[control];
        let h = host.borrow();
        let Some((_, part)) = h.parts.iter().find(|(i, _)| *i == control) else {
            return false;
        };
        let object = part.borrow().object as usize;
        let properties = &engine.program.objects[object].properties;
        let only = |known: &[&str], name: &str| known.contains(&name.to_ascii_lowercase().as_str());
        !at_host.factbox
            && engine.object_facts[object].page_type_lower() == "listpart"
            && properties.iter().all(|(k, _)| only(&PAGE, k))
            && at_host.props.iter().all(|(k, _)| only(&CONTROL, k))
            && !self.declares(part, "onfindrecord")
            && !self.declares(part, "onnextrecord")
            && at_host.part_link.as_ref().is_none_or(|l| {
                l.provider.is_none()
                    && l.view.is_none()
                    && matches!(l.entries.as_slice(), [] | [ir::LinkEntry::Field(..)])
            })
            && self.link_values_keep_their_text(host, control)
    }

    /// Whether every link value of part `control` of `host` reads the same in the host field and in the part's field. It does not when a
    /// Text holds lower-case letters and the part's field is a Code: BC then reads the part again at every step of the host (the
    /// `*_TextLink_*` cells of "PGF Typed Host Tests"), which is not modelled.
    pub(super) fn link_values_keep_their_text(&self, host: &St, control: usize) -> bool {
        let engine = self.engine();
        let h = host.borrow();
        let link = page_of(&engine, host).controls[control].part_link.as_ref();
        let part = h.parts.iter().find(|(i, _)| *i == control).map(|(_, part)| part);
        let (Some(link), Some(part)) = (link.filter(|l| l.provider.is_none()), part) else {
            return true;
        };
        let at_host = self.page_rec(host);
        let table = |rec: &Rec| engine.program.objects[rec.borrow().table as usize].table.as_ref();
        let (Some(from), Some(to)) = (table(&at_host), table(&self.page_rec(part))) else {
            return true;
        };
        link.entries.iter().all(|entry| {
            let ir::LinkEntry::Field(own, theirs) = entry else {
                return true;
            };
            let (from, to) = (&from.fields[*theirs].ty, &to.fields[*own].ty);
            let value = at_host.borrow().fields[*theirs].clone();
            from == to || ops::convert(value.clone(), to).is_ok_and(|v| text_of(&v) == text_of(&value))
        })
    }

    /// Whether part `control` of `host`, a Card or a Document, has one link field, with a TableRelation that names a table alone.
    fn one_plain_relation(&self, host: &St, control: usize) -> bool {
        let engine = self.engine();
        let part = host
            .borrow()
            .parts
            .iter()
            .find(|(i, _)| *i == control)
            .map(|(_, p)| p.clone());
        let link = page_of(&engine, host).controls[control].part_link.as_ref();
        let (Some(part), Some([ir::LinkEntry::Field(own, _)])) = (part, link.map(|l| l.entries.as_slice())) else {
            return false;
        };
        self.is_card_or_document(host)
            && (self.table(&self.page_rec(&part))).is_ok_and(|table| self.relation_is_plain(&table, *own))
    }

    /// Whether a TableRelation of a field link of part `control` stops the open of `host` before the validation (the cells of the
    /// assumption: a Card or Document that opens on a stored row).
    pub(super) fn opens_on_field_link(&self, host: &St, control: usize) -> bool {
        let h = host.borrow();
        self.part_open_running
            && self.one_plain_relation(host, control)
            && self.part_measured_beside(host, control)
            && self.other_parts_measured(host, control)
            && h.failed_link.is_none()
            && !h.lookup
            && h.cursor == Cursor::Row
            && !h.draft
    }

    /// Runs trigger `name` of a part whose link value failed and then its page event. `false`: one of them raised an `Error(...)`,
    /// which BC swallows too; nothing runs after it.
    /// Another error is raised, as on main, where the merged tests pin the open (`pinned`), else refused.
    fn part_trigger_and_event(
        &mut self,
        st: &St,
        name: &str,
        event: &str,
        below: Option<bool>,
        pinned: bool,
    ) -> Result<bool, Signal> {
        let args = below.map(Value::Boolean).into_iter().collect();
        let ran = self.page_trigger(st, name, args);
        if !Self::part_trigger_went_on(ran, pinned)? {
            return Ok(false);
        }
        let heard = self.page_event(st, event, None, below);
        Self::part_trigger_went_on(heard, pinned)
    }

    /// Whether a trigger or a page event subscriber of a part whose link value failed ran to its end.
    fn part_trigger_went_on<T>(ran: Result<T, Signal>, pinned: bool) -> Result<bool, Signal> {
        match ran {
            Ok(_) => Ok(true),
            Err(Signal::Error(e)) if raised_by_error_statement(&e) => {
                assume(Assumption::PartLinkErrorSwallowed);
                Ok(false)
            }
            Err(Signal::Error(e)) if pinned => Err(Signal::Error(e)),
            Err(Signal::Error(_)) => unsupported(
                "a trigger of a part failed with an error other than Error(...) after the part's link value failed its validation as the host opened (not pinned)",
            ),
            Err(other) => Err(other),
        }
    }

    /// The runs of the blank line of part `st`, `runs` for a part alone: one less for a part that opens after a part whose link value
    /// failed and for one that a filter leaves without a row.
    pub(super) fn blank_line_beside_failed_link(&mut self, st: &St, runs: usize) -> Result<usize, Signal> {
        let Some(failed) = beside_failed_link(st) else {
            return Ok(runs);
        };
        if failed || runs != 3 {
            if open_pinned(st) {
                return Ok(runs);
            }
            return unsupported(
                "a blank line of a part beside a link value that failed its validation as the host opened, other than the one it opens with or a filter leaves (not pinned)",
            );
        }
        Ok(2)
    }

    /// Marks the answer after part `st` ran its blank line fewer times than a part alone; one whose own link value failed runs it once
    /// either way.
    pub(super) fn assume_fewer_blank_lines(&self, st: &St) {
        if beside_failed_link(st) != Some(true) {
            self.assume_where_blank_line_seen(st);
        }
    }

    /// Whether GoToKey onto the row `host` stands on reads nothing in part `control`: a failed part of a host that is no Card or Document
    /// (corpus:"PGA LV Link Validate Hosts"/ListPlusBoth_EmptyLines_LinkValidateFails `log-open`), where every other read is refused.
    pub(in crate::pages) fn failed_part_stays(host: &St, control: usize) -> bool {
        let stays = (host.borrow().failed_link.as_ref())
            .is_some_and(|l| l.scope == FailedLinkScope::OpenOnly && l.parts.contains(&control));
        if stays {
            assume(Assumption::PartLinkErrorSwallowed);
        }
        stays
    }

    /// Whether part `control` of `host` is read as `read_part_after_failed_link` says.
    pub(in crate::pages) fn reads_after_failed_link(host: &St, control: usize) -> bool {
        (host.borrow().failed_link.as_ref())
            .is_some_and(|l| l.scope != FailedLinkScope::AsBefore || l.parts.contains(&control))
    }

    /// Marks the answer when AL code can see how often the blank line of part `st` runs.
    fn assume_where_blank_line_seen(&self, st: &St) {
        let engine = self.engine();
        let object = st.borrow().object as usize;
        let table = self.page_rec(st).borrow().table as usize;
        let validates = (engine.program.objects[table].table.as_ref())
            .is_some_and(|t| t.fields.iter().any(|f| f.on_validate.is_some()));
        if validates
            || ["onnewrecord", "onaftergetcurrrecord"]
                .iter()
                .any(|t| self.declares(st, t) || engine.events.is_subscribed(object, &format!("{t}event")))
        {
            assume(Assumption::PartLinkErrorSwallowed);
        }
    }

    /// The answer of the test call `name` on the host or the part `st` while a link value of the host failed; `None`: the call runs as
    /// usual. CurrPage calls share the caller and are not asked.
    pub(in crate::pages) fn call_beside_failed_link(
        &mut self,
        st: &St,
        recv: PageRecv,
        name: PageMethod,
    ) -> Result<Option<Value>, Signal> {
        match recv {
            PageRecv::TestPart => {
                Self::refuse_after_missed_read(st, name)?;
                self.save_typed_host_beside_failed_link(st, name, None, false)?;
                let answer = self.call_on_part_beside_failed_link(st, name);
                note_part_reached(st, &answer);
                answer
            }
            PageRecv::TestPage => refuse_unmeasured_beside_failed_link(st, name, false).map(|()| None),
            _ => Ok(None),
        }
    }

    /// Stores what the test typed into the host of part `st`, one with a failed link value whose parts all have a measured form, at the
    /// test call `name` on the part (`target`: on a control of it; `writes`: `.Value :=`). The first call on a part stores it, also
    /// after an earlier first call on another part that had nothing to store
    /// (`Document_TypedHost_LinkedAfter_LinesLast_Type_QuietLast` of "PGF Typed Host Tests"); Activate and SetValue on a field
    /// always do, no later call does. The save is main's own (`store_pending_at_first_part_call`, `save_at_part_call`).
    fn save_typed_host_beside_failed_link(
        &mut self,
        st: &St,
        name: PageMethod,
        target: Option<&ControlTarget>,
        writes: bool,
    ) -> Result<(), Signal> {
        let Some((host, _)) = part_host(st) else {
            return Ok(());
        };
        // After a swallowed error nothing is stored any more (`part_save_swallowed.rs`).
        if !host.borrow().dirty
            || host.borrow().part_save_swallowed.is_some()
            || scope_of_host(st) != Some(FailedLinkScope::Measured)
        {
            return Ok(());
        }
        let pinned = open_pinned(&host);
        if !call_measured_after_typing(name, target.is_some()) || !self.typed_host_save_measured(&host)? {
            if pinned {
                // Main's rules (`first_part_access`).
                return Ok(());
            }
            return unsupported(format!(
                "TestPart.{name} after the test typed into a host with a failed link value (whether this call stores its row is not pinned)"
            ));
        }
        let writes = name == PageMethod::SetValue || (writes && name == PageMethod::Value);
        if pinned && writes && shows_row(st) {
            // The write path of the part stores the host.
            return Ok(());
        }
        let field_read = target.is_some() && Self::field_read(name) && !writes;
        let reached = st.borrow().part_accessed;
        // The calls whose first one stores the host on main too: not on the failed part, which main answers without a save.
        let as_main = pinned && !reached && !writes && beside_failed_link(st) == Some(false);
        let kept = (host.borrow().failed_link.as_ref()).is_some_and(|l| l.kept_error.is_some());
        // Nothing to store: the field holds the value it had, or the save ran already and its error waits for a save of main.
        if self.holds_stored_values(&host) || (kept && !as_main) {
            return Ok(());
        }
        // Where main opens the host, only a save whose effect is seen before Close is a new answer: it is marked below.
        if !pinned {
            assume(Assumption::PartLinkErrorSwallowed);
        }
        let held = host.borrow().saved_by_part_call.is_some();
        let stored = self.write_mark();
        let calls = self.calls_made;
        let opened = !self.in_write_transaction().is_ok_and(|open| open);
        if !reached && !writes {
            if !self.store_pending_at_first_part_call(&host, st, name, target, field_read)? {
                return Ok(());
            }
        } else if writes || (target.is_some() && name == PageMethod::Activate) {
            self.save_at_part_call(&host, &host)?;
        } else {
            return Ok(());
        }
        // `first_part_access` has nothing left to store.
        st.borrow_mut().part_accessed = true;
        let vetoed = {
            let mut h = host.borrow_mut();
            // An edit held for Close is not asked for again (`held_until_close`).
            let left = h.dirty && !held && h.part_save_swallowed.is_none() && h.saved_by_part_call.is_some();
            h.dirty &= !left;
            left
        };
        if vetoed {
            // OnModifyRecord answered false: nothing is stored, and Close does not ask again (`TypedHost_Coded_Veto_*`).
            assume(Assumption::PartLinkErrorSwallowed);
        }
        if as_main {
            return Ok(());
        }
        if self.calls_made != calls {
            assume(Assumption::PartLinkErrorSwallowed);
        } else if self.write_mark() != stored {
            // Main stores the same row at Close: only what looks at it before can tell (`early_stored_host.rs`).
            self.note_early_stored(&host, Assumption::PartLinkErrorSwallowed, opened)?;
        }
        self.keep_measured_swallow(&host, writes && shows_row(st), stored)
    }

    /// After a save of `host` at a part call only this module makes, begun at the write mark `stored`: the cells swallow an
    /// `Error(...)` before any write (`TypedHost_Coded_Fail_*`). Any other error is kept where the merged tests pin the open: the
    /// save main makes later raises it there and runs nothing (`take_kept_save_error`). Elsewhere the call is refused; so is an error at a write to a row of a part (`writes_row`), whose
    /// value BC drops too.
    fn keep_measured_swallow(&mut self, host: &St, writes_row: bool, stored: (i64, u64)) -> Result<(), Signal> {
        let failed = {
            let h = host.borrow();
            // `Error('')` leaves the edit pending; so does an edit held for Close, which is no failure (`held_until_close`).
            h.part_save_swallowed.is_some() || (h.dirty && h.saved_by_part_call.is_none())
        };
        if !failed {
            return Ok(());
        }
        assume(Assumption::PartLinkErrorSwallowed);
        let plain = raised_by_error_statement(&self.last_error) && !self.last_error.message.is_empty();
        if plain && !writes_row && self.write_mark() == stored {
            return Ok(());
        }
        if open_pinned(host) {
            let mut h = host.borrow_mut();
            h.part_save_swallowed = None;
            h.dirty = true;
            if let Some(link) = h.failed_link.as_mut() {
                link.kept_error = Some(Box::new((*self.last_error).clone()));
            }
            return Ok(());
        }
        unsupported(
            "an error other than Error(...), or after a write, or at a write to a row of a part, in the save of a host with a failed link value at a call on a part (not pinned)",
        )
    }

    /// The error that the save of the row of `st` raised at an earlier call on a failed part, where main had not saved yet
    /// (`keep_measured_swallow`).
    pub(in crate::pages) fn take_kept_save_error(st: &St) -> Option<Box<AlError>> {
        let mut s = st.borrow_mut();
        if !s.dirty {
            return None;
        }
        s.failed_link.as_mut()?.kept_error.take()
    }

    /// What the save of `st` answers, which ended with `saved` and began at the write mark `stored`: on a host with a failed link value
    /// whose parts all have a measured form, BC swallows an `Error(...)` of the save that Close asks for, stores nothing and does not
    /// ask again (the cells `Card_` and `Document_TypedHost_Coded_Fail_NoCall` and `_Pageerror_NoCall` of
    /// "PGF Typed Host Tests": no call on a part before Close). Every
    /// other error is raised as on main where the merged tests pin the open, else refused.
    pub(in crate::pages) fn failed_save_beside_failed_link(
        &mut self,
        st: &St,
        saved: Result<(), Signal>,
        stored: (i64, u64),
    ) -> Result<(), Signal> {
        let measured = (st.borrow().failed_link.as_ref()).is_some_and(|l| l.scope == FailedLinkScope::Measured);
        let Err(Signal::Error(e)) = saved else {
            return saved;
        };
        // The save at a part call has its own rule for the error (`save_at_part_call`).
        if !measured || st.borrow().part_call_saving.is_some() {
            return Err(Signal::Error(e));
        }
        if st.borrow().close.saving
            && raised_by_error_statement(&e)
            && self.write_mark() == stored
            && self.typed_host_save_measured(st)?
        {
            assume(Assumption::PartLinkErrorSwallowed);
            st.borrow_mut().dirty = false;
            self.replace_last_error(al_builtins::native::unpinned_error());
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

    /// The answer of the test call `name` on part `st` while a link value of its host failed; `None`: the call runs as usual.
    /// Last on the failed part answers No and runs nothing
    /// (corpus:"LT QJ Part Propagation Tests"/QT_ValPartSplit_Empty_Last_KeyValidateErrors
    /// `last = ok No`, `log-last` empty), the other answers are cells of the assumption.
    fn call_on_part_beside_failed_link(&mut self, st: &St, name: PageMethod) -> Result<Option<Value>, Signal> {
        let Some(failed) = beside_failed_link(st) else {
            return Ok(None);
        };
        if name != PageMethod::Last && scope_of_host(st) != Some(FailedLinkScope::Measured) {
            return unsupported(format!(
                "TestPart.{name} after a link value failed its validation as a host opened that is no Card or Document or has another part of an unmeasured form (not pinned)"
            ));
        }
        if name == PageMethod::New {
            if self.declares_caption(st) {
                if !failed && open_pinned(st) {
                    return Ok(None);
                }
                // The error names the caption (`new_denied_caption.rs`), but no cell has a part with one here.
                return unsupported(
                    "TestPart.New on a part with a Caption beside a link value that failed its validation as the host opened (not pinned)",
                );
            }
            assume(Assumption::PartLinkErrorSwallowed);
            return Err(self.new_denied_error(st)?);
        }
        let moves = matches!(
            name,
            PageMethod::Last | PageMethod::First | PageMethod::Next | PageMethod::Previous
        );
        if !moves && (failed || !open_pinned(st)) {
            return unsupported(format!(
                "TestPart.{name} beside a link value that failed its validation as the host opened (not pinned)"
            ));
        }
        if failed {
            if (name != PageMethod::Last || !open_pinned(st))
                && typed_beside_failed_link(st)
                && self.page_view_has_rows(st)
            {
                // BC shows a row that was stored for the part.
                return unsupported(format!(
                    "TestPart.{name} on a part whose link value failed its validation as the host opened, after the test typed into the host (not pinned)"
                ));
            }
            if name != PageMethod::Last {
                assume(Assumption::PartLinkErrorSwallowed);
            }
            return Ok(Some(Value::Boolean(false)));
        }
        if !matches!(name, PageMethod::Last | PageMethod::Next) {
            return Ok(None);
        }
        if !shows_row(st) {
            if name == PageMethod::Last {
                self.assume_where_blank_line_seen(st);
            }
            return Ok(Some(Value::Boolean(false)));
        }
        let rec = self.page_rec(st);
        // A typed change stays on the row, not stored, as Next answers No.
        if (name == PageMethod::Next || !st.borrow().dirty) && self.on_last_row_of_view(&rec)? {
            // On the last row both stay and read nothing: Last answers Yes, Next answers No, for there is no new-row line.
            assume(Assumption::PartLinkErrorSwallowed);
            return Ok(Some(Value::Boolean(name == PageMethod::Last)));
        }
        if name == PageMethod::Next || !st.borrow().new_line {
            return Ok(None);
        }
        // Last reads the last row and no new-row line.
        if !st.borrow().dirty && self.part_view_held(st) {
            self.assume_where_blank_line_seen(st);
        }
        st.borrow_mut().new_line = false;
        let answer = self.test_page_op(PageOp::TestPartLast, st, &mut []);
        st.borrow_mut().new_line = true;
        answer.map(Some)
    }

    /// The answer of the test call `name` on a control of `page`, a host with a failed link value or one of its parts; `None`: the call
    /// runs as usual. A write to a part without a row raises TestRowNotFound
    /// (corpus:"LT QJ Part Propagation Tests"/QT_ValPartSplit_Empty_Last_KeyValidateErrors
    /// `type|text = The row does not exist on the TestPage.`, `type|code =
    /// TestRowNotFound`, nothing logged or stored); Editable answers No for every field of the host and its parts.
    pub(in crate::pages) fn control_call_beside_failed_link(
        &mut self,
        c: &ControlRef,
        name: PageMethod,
        writes: bool,
    ) -> Result<Option<Value>, Signal> {
        let page = &c.page;
        Self::refuse_after_missed_read(page, name)?;
        self.save_typed_host_beside_failed_link(page, name, Some(&c.target), writes)?;
        let answer = self.answer_control_beside_failed_link(c, name, writes);
        note_part_reached(page, &answer);
        if matches!(&answer, Err(Signal::Error(_))) && !open_pinned(page) && self.control_validates(c) {
            return unsupported(
                "TestField.SetValue on a field with an OnValidate of a part that shows no row beside a link value that failed its validation as the host opened (BC runs the trigger before its error, not implemented)",
            );
        }
        answer
    }

    /// Whether the field control `c` or the table field it shows has an OnValidate.
    fn control_validates(&self, c: &ControlRef) -> bool {
        let ControlTarget::Control(idx) = c.target else {
            return false;
        };
        let engine = self.engine();
        let control = &page_of(&engine, &c.page).controls[idx];
        let table = self.page_rec(&c.page).borrow().table as usize;
        let table = engine.program.objects[table].table.as_ref();
        control.trigger("onvalidate").is_some()
            || matches!(control.binding, ir::Binding::Field(pos)
                if table.is_some_and(|t| t.fields[pos].on_validate.is_some()))
    }

    /// Whether control `idx` of `page` is an action of the page itself with an OnAction and without a RunObject, as in the
    /// `HostCode_Failed_*Action*` cells.
    fn own_action_with_code(&self, page: &St, idx: usize) -> bool {
        let engine = self.engine();
        let control = &page_of(&engine, page).controls[idx];
        control.trigger("onaction").is_some()
            && control.run_object.is_none()
            && control.action_ref.is_none()
            && control.owner.is_none()
            && control.ext_modifies.is_empty()
            && control.ext_triggers.is_empty()
    }

    fn answer_control_beside_failed_link(
        &mut self,
        c: &ControlRef,
        name: PageMethod,
        writes: bool,
    ) -> Result<Option<Value>, Signal> {
        let page = &c.page;
        let failed = beside_failed_link(page);
        let own = page.borrow().failed_link.as_ref().map(|l| l.scope);
        if failed.is_none() && own.is_none_or(|s| s == FailedLinkScope::AsBefore) {
            return Ok(None);
        }
        if let Some(link) = page.borrow_mut().failed_link.as_mut() {
            link.typing = None;
        }
        let scope = own.or_else(|| scope_of_host(page));
        if !(name == PageMethod::SetValue && failed == Some(true)) && scope != Some(FailedLinkScope::Measured) {
            return unsupported(format!(
                "TestField.{name} after a link value failed its validation as a host opened that is no Card or Document or has another part of an unmeasured form (not pinned)"
            ));
        }
        if let (PageMethod::Invoke, true, ControlTarget::Control(idx)) = (name, own.is_some(), &c.target) {
            if !self.own_action_with_code(page, *idx) {
                if open_pinned(page) {
                    // Main's answer for the action and for every step after it, a second read of the part included.
                    if let Some(link) = page.borrow_mut().failed_link.as_mut() {
                        link.scope = FailedLinkScope::AsBefore;
                    }
                    return Ok(None);
                }
                return unsupported(
                    "an action with a RunObject, of a page extension or an actionref, on a host with a failed link value (whether it runs is not pinned)",
                );
            }
            // BC runs no action the host page declares: Invoke answers, and only what the test typed into a row of a part is stored
            // (the `HostCode_Failed_*Action*` cells of "PGF Typed Host Tests", `*_Rows_TypeRefresh` of "PGF Failed Link Beside Tests").
            assume(Assumption::PartLinkErrorSwallowed);
            let parts: Vec<St> = page.borrow().parts.iter().map(|(_, part)| part.clone()).collect();
            for part in &parts {
                self.save_row(part)?;
            }
            return Ok(Some(Value::Null));
        }
        if name == PageMethod::Editable {
            assume(Assumption::PartLinkErrorSwallowed);
            return Ok(Some(Value::Boolean(false)));
        }
        if !(open_pinned(page)
            || matches!(name, PageMethod::Value | PageMethod::SetValue)
            // No cell runs an action of a part.
            || (matches!(name, PageMethod::SetFilter | PageMethod::Invoke) && own.is_some())
            || failed == Some(true))
        {
            return unsupported(format!(
                "TestField.{name} beside a link value that failed its validation as the host opened (not pinned)"
            ));
        }
        // A failed part shows no row, also when its own OnNewRecord stored the line (the *_OnNewRecord_* cells).
        let Some(failed) = failed.filter(|failed| *failed || !shows_row(page)) else {
            return Ok(None);
        };
        match name {
            PageMethod::SetValue => {
                if !failed {
                    assume(Assumption::PartLinkErrorSwallowed);
                }
                Err(row_not_found())
            }
            _ if !failed => Ok(None),
            // BC shows a row that was stored for the part once the test typed into the host.
            PageMethod::Value if !writes && !(typed_beside_failed_link(page) && self.page_view_has_rows(page)) => {
                assume(Assumption::PartLinkErrorSwallowed);
                Ok(Some(Value::Text("".into())))
            }
            _ => unsupported(format!(
                "TestField.{name} on a part without a row after a link value of its host failed its validation (not pinned)"
            )),
        }
    }

    fn declares_caption(&self, st: &St) -> bool {
        let properties = &self.engine().program.objects[st.borrow().object as usize].properties;
        (properties.iter()).any(|(k, _)| k.eq_ignore_ascii_case("Caption") || k.eq_ignore_ascii_case("CaptionML"))
    }

    /// Notes that the test types into field control `control` of `st`: the only measured way to another
    /// link value on a host with a failed one.
    pub(in crate::pages) fn note_typing_beside_failed_link(&mut self, st: &St, control: usize) {
        if st.borrow().failed_link.is_none() {
            return;
        }
        let typing = match page_of(&self.engine(), st).controls[control].binding {
            ir::Binding::Field(pos) => Some((pos, self.page_rec(st).borrow().fields.to_vec())),
            _ => None,
        };
        if let Some(link) = st.borrow_mut().failed_link.as_mut() {
            link.typing = typing;
            link.typed = true;
            link.kept_error = None;
        }
    }

    /// Whether the row of `host` changed in the field the test types into and in no other, outside the field's OnValidate.
    fn only_typed_field_changed(&self, host: &St) -> bool {
        let now = self.page_rec(host).borrow().fields.clone();
        let h = host.borrow();
        let Some((typed, before)) = h.failed_link.as_ref().and_then(|l| l.typing.as_ref()) else {
            return false;
        };
        h.control_onvalidate.is_none()
            && (before.iter().zip(now.iter()).enumerate())
                .all(|(i, (x, y))| i == *typed || Self::same_values(std::slice::from_ref(x), std::slice::from_ref(y)))
    }

    /// Reads part `child` of `host` again while a link value of the host is a failed one. BC runs and reads nothing while the host
    /// stays on its row and the link values stay the same, also for an update of the part itself. CurrPage.Update and SaveRecord of
    /// the host are refused (`refuse_save_beside_failed_link`). Another link value the test types opens the part's blank line again, as the host's open did.
    pub(in crate::pages) fn read_part_after_failed_link(
        &mut self,
        host: &St,
        control: usize,
        child: &St,
    ) -> Result<(), Signal> {
        let key = self.row_key(&self.page_rec(host))?;
        let typed = self.only_typed_field_changed(host);
        let (same_row, failed) = {
            let h = host.borrow();
            let link = h.failed_link.as_ref();
            (
                h.cursor == Cursor::Row && !h.draft && link.is_some_and(|l| Self::same_values(&l.host_key, &key)),
                link.is_some_and(|l| l.parts.contains(&control)),
            )
        };
        if !same_row {
            return unsupported(
                "a part read again on another row of the host after a link value failed its validation as the host opened (not pinned)",
            );
        }
        if (host.borrow().failed_link.as_ref()).is_some_and(|l| l.scope != FailedLinkScope::Measured) {
            return unsupported(
                "a part read again after its link value failed its validation as the host opened, on a host that is no Card or Document, beside a part of an unmeasured form or with an error other than Error(...) (not pinned)",
            );
        }
        assume(Assumption::PartLinkErrorSwallowed);
        // What the test typed into a row of the part is stored.
        self.save_row(child)?;
        let engine = self.engine();
        let Some(link) = page_of(&engine, host).controls[control].part_link.as_ref() else {
            return Ok(());
        };
        if !self.link_values_keep_their_text(host, control) {
            return unsupported(
                "a link value that has another text in the part's field, after a link value failed its validation as the host opened (BC reads the part again at every step of the host, not implemented)",
            );
        }
        let (fresh, fields) = self.link_filters(host, control, child, link)?;
        if self.same_link_filters(child, link, &fresh, &fields, true)? {
            return Ok(());
        }
        let rec = self.page_rec(child);
        let table = self.table(&rec)?;
        let blank = fresh.iter().any(|f| match &f.expr {
            FilterExpr::Range(Some(v), _) => Self::same_values(
                std::slice::from_ref(v),
                &[Value::default_for(&table.fields[f.field].ty)],
            ),
            _ => false,
        });
        if !typed
            || blank
            || !failed
            || !self.is_card_or_document(host)
            || Self::open_parts_with_hidden(host).len() != 1
        {
            return unsupported(
                "another link value of a part after its link value failed its validation as the host opened, blank, set by code, beside another part or on a host that is no Card or Document (not pinned)",
            );
        }
        host.borrow_mut().failed_link = None;
        child.borrow_mut().link_reopen = LinkReopen::Running;
        let read = self.sync_part(host, control, child);
        child.borrow_mut().link_reopen = LinkReopen::Done;
        read?;
        if host.borrow().failed_link.is_some() {
            // The typed value is refused too: BC stores the host's row at once, not at Close as an accepted one
            // (`*_LinkField_RefusedAgain_HostStored`, `*_LinkField_AcceptedValue_HostStored`).
            self.save_row(host)?;
        }
        if shows_row(child) {
            return unsupported(
                "another link value of a part that has rows for it, after its link value failed its validation as the host opened (not pinned)",
            );
        }
        Ok(())
    }

    /// A host move (`stayed`: GoToKey or GoToRecord onto the row it stands on) after a row was stored for part `control` that shows none,
    /// because its link value failed its validation as the host opened. Some versions read the part again first
    /// (`failed_link_part_reread_at_stay`), which is refused; on the others only another link value reads it.
    pub(in crate::pages) fn refuse_early_read_of_stored_row(
        &mut self,
        host: &St,
        control: usize,
        child: &St,
        stayed: bool,
    ) -> Result<(), Signal> {
        let failed = (host.borrow().failed_link.as_ref()).is_some_and(|l| l.parts.contains(&control));
        // A line the part stored in its own OnNewRecord as the host opened is not read again (local run on 29.0).
        let at_open = (host.borrow().failed_link.as_ref())
            .and_then(|l| l.rows_at_open.iter().find(|(c, _)| *c == control))
            .map_or(0, |(_, rows)| *rows);
        if failed
            && stayed
            && al_version::failed_link_part_reread_at_stay(self.engine.target.as_ref())
            && self.view_row_count(child)? > at_open
        {
            if open_pinned(host) {
                // Main's answer stays for the step itself, and for Last and SetValue after it (`refuse_after_missed_read`).
                if let Some(link) = host.borrow_mut().failed_link.as_mut() {
                    link.read_again = true;
                }
                return Ok(());
            }
            return unsupported(
                "a host move after a line was added to a part whose link value failed its validation as the host opened (measured on one line, not implemented)",
            );
        }
        Ok(())
    }

    /// Refuses the test call `name` on part `st`, whose link value failed, after a step at which BC read the part again and the runner did not
    /// (`refuse_early_read_of_stored_row`). Last and SetValue keep main's answer.
    fn refuse_after_missed_read(st: &St, name: PageMethod) -> Result<(), Signal> {
        let missed = beside_failed_link(st) == Some(true)
            && part_host(st).is_some_and(|(host, _)| host.borrow().failed_link.as_ref().is_some_and(|l| l.read_again));
        if missed && !matches!(name, PageMethod::Last | PageMethod::SetValue) {
            return unsupported(format!(
                "{name} on a part whose link value failed its validation as the host opened, after a line was added and the host went to its own row (BC reads the part there, not implemented)"
            ));
        }
        Ok(())
    }

    /// CurrPage.Update or CurrPage.SaveRecord on a host with a failed link value (from an OnValidate: BC runs no action there) validates the
    /// link value once more, which is refused. So is the refresh after another link value
    /// was accepted. On a Document the merged tests pin, SaveRecord (`save_record`) keeps main's answer.
    pub(in crate::pages) fn refuse_save_beside_failed_link(st: &St, save_record: bool) -> Result<(), Signal> {
        if save_record && open_pinned(st) {
            return Ok(());
        }
        let reopened = |(_, part): &(usize, St)| part.borrow().link_reopen == LinkReopen::Done;
        let s = st.borrow();
        if s.failed_link.is_some() {
            return unsupported(
                "CurrPage.Update or CurrPage.SaveRecord on a host with a failed link value (BC validates the value once more, not implemented)",
            );
        }
        if s.parts.iter().any(reopened) {
            return unsupported(
                "a refresh of a host after another link value of its part was accepted, the first one having failed its validation (not pinned)",
            );
        }
        Ok(())
    }
}

/// The saves page code had asked for before a part's OnNewRecord ran on a line of this module.
pub(super) struct SavesAsked {
    update: bool,
    save_record: bool,
}

impl SavesAsked {
    pub(super) fn take(st: &St) -> Self {
        let mut s = st.borrow_mut();
        Self {
            update: std::mem::take(&mut s.saving_update_asked),
            save_record: std::mem::take(&mut s.save_record_called),
        }
    }

    /// Refuses, with `refuse`, a CurrPage.Update(true) or CurrPage.SaveRecord of the part itself since `take`: BC stores the line and
    /// the part still shows no row (the `*_OnNewRecord_*` cells of "PGF Failed Link Beside Tests"), the runner's part would show it.
    pub(super) fn refuse_new_ones(self, st: &St, refuse: bool) -> Result<(), Signal> {
        let mut s = st.borrow_mut();
        let new = s.saving_update_asked || s.save_record_called;
        s.saving_update_asked |= self.update;
        s.save_record_called |= self.save_record;
        if new && refuse {
            return unsupported(
                "a part that saves its line in its own OnNewRecord, beside a link value that failed its validation as the host opened",
            );
        }
        Ok(())
    }
}

/// The host of part `st` and the part's control on it.
fn part_host(st: &St) -> Option<(St, usize)> {
    let s = st.borrow();
    let (host, control) = s.host.as_ref()?;
    Some((host.upgrade()?, *control))
}

fn shows_row(st: &St) -> bool {
    let s = st.borrow();
    s.cursor == Cursor::Row && !s.draft
}

/// Whether part `st` runs the triggers of its blank line as only this module does: beside a failed link value on a host the
/// merged tests do not pin.
pub(super) fn line_beside_failed_link(st: &St) -> bool {
    beside_failed_link(st).is_some() && !open_pinned(st)
}

/// `Some` for a part of a host with a failed link value that answers in another way for it: whether the value of this part failed.
fn beside_failed_link(st: &St) -> Option<bool> {
    let (host, control) = part_host(st)?;
    let h = host.borrow();
    let link = h.failed_link.as_ref()?;
    let failed = link.parts.contains(&control);
    (failed || link.scope != FailedLinkScope::AsBefore).then_some(failed)
}

/// Whether the test typed into a field of the host of part `st` since a link value failed.
fn typed_beside_failed_link(st: &St) -> bool {
    part_host(st).is_some_and(|(host, _)| host.borrow().failed_link.as_ref().is_some_and(|l| l.typed))
}

/// The scope of the failed link value on the host of part `st`.
fn scope_of_host(st: &St) -> Option<FailedLinkScope> {
    let (host, _) = part_host(st)?;
    let h = host.borrow();
    h.failed_link.as_ref().map(|l| l.scope)
}

/// Whether the merged tests pin the open of `st`, a host with a failed link value or a part of one.
fn open_pinned(st: &St) -> bool {
    let of = |h: &St| h.borrow().failed_link.as_ref().is_some_and(|l| l.open_pinned);
    of(st) || part_host(st).is_some_and(|(h, _)| of(&h))
}

/// Whether `e` was raised by an `Error(...)` statement, in any of its forms and at any depth.
fn raised_by_error_statement(e: &AlError) -> bool {
    e.raised_by.call.is_some_and(|id| id.name().starts_with("Dialog.Error"))
}

/// Refuses a call no cell has on a host whose open the merged tests do not pin: `name` on the host page `st`, or (`on_filter`) on the
/// TestFilter of its part `st`.
pub(in crate::pages) fn refuse_unmeasured_beside_failed_link(
    st: &St,
    name: PageMethod,
    on_filter: bool,
) -> Result<(), Signal> {
    use PageMethod::{
        Caption, Close, Editable, Filter, First, GoToKey, GoToRecord, Last, New, Next, OK, Previous, SetFilter,
    };
    let open_only = |h: &St| (h.borrow().failed_link.as_ref()).is_some_and(|l| l.scope == FailedLinkScope::OpenOnly);
    let measured = match (on_filter, name) {
        // On a host that is no Card or Document the cells only close the page or go to the row it stands on
        // (corpus:"PGA LV Link Validate Hosts"/ListPlusBoth_EmptyLines_LinkValidateFails).
        (false, _) if open_only(st) => matches!(name, Close | GoToKey),
        (true, _) if open_only(st) => false,
        (true, SetFilter) => beside_failed_link(st) != Some(true),
        (true, _) => beside_failed_link(st).is_none(),
        (
            false,
            Caption | Close | Editable | Filter | First | GoToKey | GoToRecord | Last | New | Next | OK | Previous,
        ) => true,
        (false, _) => st.borrow().failed_link.is_none(),
    };
    if measured || open_pinned(st) {
        return Ok(());
    }
    let on = if on_filter { "TestFilter" } else { "TestPage" };
    unsupported(format!(
        "{on}.{name} after a link value of a part failed its validation as the host opened (not pinned)"
    ))
}

/// Refuses a filter that left part `st` with rows on such a host: the cells have only one that leaves none.
pub(in crate::pages) fn refuse_rows_after_filter_beside_failed_link(st: &St) -> Result<(), Signal> {
    if beside_failed_link(st).is_none() || open_pinned(st) || !shows_row(st) {
        return Ok(());
    }
    unsupported(
        "a filter that leaves rows in a part beside a link value that failed its validation as the host opened (not pinned)",
    )
}

/// Notes that a test call this module answered reached part `st`, as `first_part_access` does for the others.
fn note_part_reached(st: &St, answer: &Result<Option<Value>, Signal>) {
    if !matches!(answer, Ok(None)) && scope_of_host(st) == Some(FailedLinkScope::Measured) {
        st.borrow_mut().part_accessed = true;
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
