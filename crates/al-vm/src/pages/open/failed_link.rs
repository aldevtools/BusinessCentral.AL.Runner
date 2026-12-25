//! A part whose link value fails its validation as the host opens (al-runner issue 7392).
//!
//! BC swallows an `Error(...)` of the validation, puts the line back as stamped, runs OnNewRecord and OnAfterGetCurrRecord once and
//! goes on; from then on the host and all its parts take no new line and say Editable No, and a part that showed no row shows none
//! (`Assumption::PartLinkErrorSwallowed`). Entry points: `part_open_link_validate_failed` (part_links.rs, the validation of a blank
//! line), `blank_line_beside_failed_link` (the parts that open after it), `call_on_part_beside_failed_link` and
//! `control_call_beside_failed_link` (test calls), `read_part_after_failed_link` (every later read of a part).

use super::*;
use crate::pages::state::{FailedLink, LinkReopen};
use al_builtins::assumptions::{Assumption, assume};
use al_builtins::filter::FilterExpr;
use al_builtins::native::AlError;
use al_builtins::page_op::PageMethod;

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
            self.failed_link_answer(&host, control, &e)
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
        if reopen != LinkReopen::No || !self.failed_open_pinned(&host, st) {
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
        if self.part_trigger_and_event(st, "onnewrecord", "onnewrecordevent", Some(true))? {
            self.set_xrec(st);
            self.part_trigger_and_event(st, "onaftergetcurrrecord", "onaftergetcurrrecordevent", None)?;
        }
        // What GetLastErrorText reads after the swallowed error is not pinned.
        self.last_error = al_builtins::native::unpinned_error();
        let host_key = self.row_key(&self.page_rec(&host))?;
        let card_or_document = self.is_card_or_document(&host);
        let mut h = host.borrow_mut();
        let link = h.failed_link.get_or_insert_with(|| FailedLink {
            host_key,
            card_or_document,
            parts: Vec::new(),
            typing: None,
        });
        link.parts.push(control);
        for (_, part) in &h.parts {
            Self::deny_new_line(part);
        }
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
    fn failed_link_answer(&self, host: &St, control: usize, e: &AlError) -> Answer {
        use al_ir::PageType::{Card, Document, List, ListPlus, StandardDialog, Worksheet};
        let engine = self.engine();
        let controls = &page_of(&engine, host).controls;
        let h = host.borrow();
        let page_type = engine.object_facts[h.object as usize].page_type.as_ref();
        let by_error = raised_by_error_statement(e);
        if !matches!(
            page_type,
            Some(Card | Document | List | ListPlus | StandardDialog | Worksheet)
        ) {
            Answer::Refused("on a host of a page type whose sequence differs or is not measured")
        } else if controls[control].factbox {
            // A shape `factbox_line.rs` does not serve: BC does not validate the link value there.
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
        } else if h.lookup && by_error {
            Answer::Aborted
        } else if !h.lookup && e.code == "NCLCSRTS:TableErrorStr" {
            // FieldError.
            Answer::Raised
        } else if h.lookup || !by_error {
            Answer::Refused("with an error other than Error(...) or FieldError")
        } else {
            Answer::Swallowed
        }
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
    /// assumption: a Card or Document that opens on a stored row, a part outside the FactBoxes area).
    pub(super) fn opens_on_field_link(&self, host: &St, control: usize) -> bool {
        let engine = self.engine();
        let part = &page_of(&engine, host).controls[control];
        let h = host.borrow();
        self.part_open_running
            && !part.factbox
            && h.failed_link.is_none()
            && !h.lookup
            && h.cursor == Cursor::Row
            && !h.draft
            && self.is_card_or_document(host)
            && (part.part_link.as_ref()).is_some_and(|l| {
                l.provider.is_none()
                    && l.entries
                        .iter()
                        .all(|e| matches!(e, ir::LinkEntry::Field(..) | ir::LinkEntry::Filter(..)))
            })
    }

    /// Runs trigger `name` of a part whose link value failed and then its page event. `false`: one of them raised an `Error(...)`,
    /// which BC swallows too; nothing runs after it.
    fn part_trigger_and_event(
        &mut self,
        st: &St,
        name: &str,
        event: &str,
        below: Option<bool>,
    ) -> Result<bool, Signal> {
        let args = below.map(Value::Boolean).into_iter().collect();
        let ran = self.page_trigger(st, name, args);
        if !Self::part_trigger_went_on(ran)? {
            return Ok(false);
        }
        let heard = self.page_event(st, event, None, below);
        Self::part_trigger_went_on(heard)
    }

    /// Whether a trigger or a page event subscriber of a part whose link value failed ran to its end.
    fn part_trigger_went_on<T>(ran: Result<T, Signal>) -> Result<bool, Signal> {
        match ran {
            Ok(_) => Ok(true),
            Err(Signal::Error(e)) if raised_by_error_statement(&e) => {
                assume(Assumption::PartLinkErrorSwallowed);
                Ok(false)
            }
            Err(Signal::Error(_)) => unsupported(
                "a trigger of a part failed with an error other than Error(...) after the part's link value failed its validation as the host opened (not pinned)",
            ),
            Err(other) => Err(other),
        }
    }

    /// The runs of the blank line of part `st`, `runs` for a part alone: one less for a part that opens after a part whose link
    /// value failed, and one in the FactBoxes area.
    pub(super) fn blank_line_beside_failed_link(&mut self, st: &St, runs: usize) -> Result<usize, Signal> {
        let Some((host, control)) = part_host(st).filter(|(h, _)| h.borrow().failed_link.is_some()) else {
            return Ok(self.factbox_line_runs(st, runs));
        };
        if !self.part_open_running || runs != 3 {
            return unsupported(
                "a blank line of a part beside one whose link value failed its validation as the host opened, other than the one it opens with (not pinned)",
            );
        }
        self.assume_where_blank_line_seen(st);
        let factbox = page_of(&self.engine(), &host).controls[control].factbox;
        Ok(if factbox { 1 } else { 2 })
    }

    /// A part that shows rows beside a failed link value has no new-row line any more: Last reads the last row alone.
    fn deny_new_line(part: &St) {
        if shows_row(part) {
            part.borrow_mut().new_line = false;
        }
    }

    /// [`Self::deny_new_line`] for a part that filled its rows after another part of `host` failed.
    pub(in crate::pages) fn deny_new_line_beside_failed_link(host: &St, part: &St) {
        if host.borrow().failed_link.is_some() {
            Self::deny_new_line(part);
        }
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

    /// The answer of the test call `name` on part `st` while a link value of its host failed; `None`: the call runs as usual.
    /// Last on the failed part answers No and runs nothing
    /// (corpus:"LT QJ Part Propagation Tests"/QT_ValPartSplit_Empty_Last_KeyValidateErrors
    /// `last = ok No`, `log-last` empty), the other answers are cells of the assumption.
    pub(in crate::pages) fn call_on_part_beside_failed_link(
        &mut self,
        st: &St,
        name: PageMethod,
    ) -> Result<Option<Value>, Signal> {
        let Some(failed) = beside_failed_link(st) else {
            return self.call_on_factbox_line(st, name);
        };
        if name != PageMethod::Last && !on_card_or_document(st) {
            return unsupported(format!(
                "TestPart.{name} after a link value failed its validation as a host that is no Card or Document opened (not pinned)"
            ));
        }
        if name == PageMethod::New {
            assume(Assumption::PartLinkErrorSwallowed);
            return Err(self.new_denied_error(st)?);
        }
        if shows_row(st) {
            let rec = self.page_rec(st);
            if !matches!(name, PageMethod::Last | PageMethod::Next)
                || st.borrow().dirty
                || !self.on_last_row_of_view(&rec)?
            {
                return Ok(None);
            }
            // On the last row both stay and read nothing: Last answers Yes, Next answers No, for there is no new-row line.
            assume(Assumption::PartLinkErrorSwallowed);
            return Ok(Some(Value::Boolean(name == PageMethod::Last)));
        }
        if !matches!(
            name,
            PageMethod::Last | PageMethod::First | PageMethod::Next | PageMethod::Previous
        ) {
            return unsupported(format!(
                "TestPart.{name} on a part without a row after a link value of its host failed its validation (not pinned)"
            ));
        }
        if !failed {
            self.assume_where_blank_line_seen(st);
        } else if name != PageMethod::Last {
            assume(Assumption::PartLinkErrorSwallowed);
        }
        Ok(Some(Value::Boolean(false)))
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
    /// stays on its row and the link values stay the same, also for CurrPage.Update, CurrPage.SaveRecord and an update of the
    /// part itself. Another link value the test types opens the part's blank line again, as the host's open did.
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
        assume(Assumption::PartLinkErrorSwallowed);
        // What the test typed into a row of the part is stored.
        self.save_row(child)?;
        let engine = self.engine();
        let Some(link) = page_of(&engine, host).controls[control].part_link.as_ref() else {
            return Ok(());
        };
        let (fresh, fields) = self.link_filters(host, control, child, link)?;
        if Self::holds_link_filters(&self.page_rec(child), &fresh, &fields) {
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
        if shows_row(child) {
            return unsupported(
                "another link value of a part that has rows for it, after its link value failed its validation as the host opened (not pinned)",
            );
        }
        Ok(())
    }

    /// CurrPage.Update or CurrPage.SaveRecord on a host with a failed link value after code changed Rec: BC drops the change, which
    /// is not modelled. Neither is the refresh after another link value was accepted.
    pub(in crate::pages) fn refuse_save_beside_failed_link(&mut self, st: &St) -> Result<(), Signal> {
        let reopened = |(_, part): &(usize, St)| part.borrow().link_reopen == LinkReopen::Done;
        if st.borrow().failed_link.is_none() {
            return if st.borrow().parts.iter().any(reopened) {
                unsupported(
                    "a refresh of a host after another link value of its part was accepted, the first one having failed its validation (not pinned)",
                )
            } else {
                Ok(())
            };
        }
        let rec = self.page_rec(st);
        let stored = self.stored_row(&rec)?;
        if stored.is_some_and(|row| Self::same_values(&row, &rec.borrow().fields)) {
            return Ok(());
        }
        unsupported(
            "a host that saves a change of its code after the link value of a part failed its validation as the host opened (not pinned)",
        )
    }
}

/// The host of part `st` and the part's control on it.
pub(super) fn part_host(st: &St) -> Option<(St, usize)> {
    let s = st.borrow();
    let (host, control) = s.host.as_ref()?;
    Some((host.upgrade()?, *control))
}

pub(super) fn shows_row(st: &St) -> bool {
    let s = st.borrow();
    s.cursor == Cursor::Row && !s.draft
}

/// `Some` for a part of a host with a failed link value: whether the value of this part failed.
fn beside_failed_link(st: &St) -> Option<bool> {
    let (host, control) = part_host(st)?;
    let h = host.borrow();
    h.failed_link.as_ref().map(|l| l.parts.contains(&control))
}

/// Whether the host of part `st` with a failed link value is a Card or a Document.
fn on_card_or_document(st: &St) -> bool {
    part_host(st).is_some_and(|(h, _)| h.borrow().failed_link.as_ref().is_some_and(|l| l.card_or_document))
}

/// Whether `e` was raised by an `Error(...)` statement, in any of its forms and at any depth.
fn raised_by_error_statement(e: &AlError) -> bool {
    e.raised_by.call.is_some_and(|id| id.name().starts_with("Dialog.Error"))
}

/// The answer of the test call `name` on a control of `page`, a host with a failed link value or one of its parts; `None`: the call
/// runs as usual. A write to a part without a row raises TestRowNotFound
/// (corpus:"LT QJ Part Propagation Tests"/QT_ValPartSplit_Empty_Last_KeyValidateErrors
/// `type|text = The row does not exist on the TestPage.`, `type|code =
/// TestRowNotFound`, nothing logged or stored); Editable answers No for every field of the host and its parts.
pub(in crate::pages) fn control_call_beside_failed_link(
    page: &St,
    name: PageMethod,
    writes: bool,
) -> Result<Option<Value>, Signal> {
    let failed = beside_failed_link(page);
    if failed.is_none() && page.borrow().failed_link.is_none() {
        return super::factbox_line::control_call_on_factbox_line(page, name, writes);
    }
    if let Some(link) = page.borrow_mut().failed_link.as_mut() {
        link.typing = None;
    }
    if !(name == PageMethod::SetValue && failed == Some(true)) {
        let host_measured = page.borrow().failed_link.as_ref().is_some_and(|l| l.card_or_document);
        if !(host_measured || on_card_or_document(page)) {
            return unsupported(format!(
                "TestField.{name} after a link value failed its validation as a host that is no Card or Document opened (not pinned)"
            ));
        }
    }
    if name == PageMethod::Editable {
        assume(Assumption::PartLinkErrorSwallowed);
        return Ok(Some(Value::Boolean(false)));
    }
    let Some(failed) = failed.filter(|_| !shows_row(page)) else {
        return Ok(None);
    };
    match name {
        PageMethod::SetValue => {
            if !failed {
                assume(Assumption::PartLinkErrorSwallowed);
            }
            Err(row_not_found())
        }
        PageMethod::Value if !writes => {
            assume(Assumption::PartLinkErrorSwallowed);
            Ok(Some(Value::Text("".into())))
        }
        _ => unsupported(format!(
            "TestField.{name} on a part without a row after a link value of its host failed its validation (not pinned)"
        )),
    }
}
