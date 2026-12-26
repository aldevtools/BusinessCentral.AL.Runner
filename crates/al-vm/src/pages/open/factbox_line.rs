//! The blank line of a ListPart in the FactBoxes area whose only link field has an OnValidate (al-runner issue 7392).
//!
//! BC does not validate the link value there: a Card or Document that opens on a stored row runs OnNewRecord and OnAfterGetCurrRecord
//! once, the part has no row, and a refresh, a filter on the part or a host row with another link value runs the two once more, a host
//! row with the same link value runs nothing (the `*_Factbox_*` cells of `Assumption::PartLinkErrorSwallowed`). Only New validates. Entry points: `factbox_line_unvalidated` and
//! `factbox_line_runs` (`part_links.rs`, the blank line), `call_on_factbox_line` and `control_call_on_factbox_line` (test calls).
//! Every other part of the FactBoxes area runs as in the content area.

use super::failed_link::{part_host, shows_row};
use super::*;
use crate::pages::state::{FactboxOpenLine, FailedLinkScope};
use al_builtins::assumptions::{Assumption, assume};
use al_builtins::page_op::{PageMethod, PageOp};

impl Session {
    /// Whether part `st` takes its link value unvalidated: beside a failed link value (`failed_link.rs`), or on a Card or Document on a
    /// stored row, when the part is a ListPart, its only link field has an OnValidate and no TableRelation.
    pub(super) fn factbox_line_unvalidated(&self, st: &St) -> bool {
        let Some((host, control)) = part_host(st) else {
            return false;
        };
        let engine = self.engine();
        let part = &page_of(&engine, &host).controls[control];
        if !part.factbox || !(self.part_open_running || st.borrow().factbox_open_line == FactboxOpenLine::Unvalidated) {
            return false;
        }
        let h = host.borrow();
        if let Some(failed) = h.failed_link.as_ref() {
            return failed.scope != FailedLinkScope::AsBefore;
        }
        // A part of the FactBoxes area without such a field runs its line in another way beside one that has it, which is not modelled.
        let every_box_validates = (page_of(&engine, &host).controls.iter().enumerate())
            .filter(|(_, c)| c.kind == ir::ControlKind::Part && c.factbox)
            .all(|(i, _)| self.links_validated_field(&host, i));
        every_box_validates
            && !h.lookup
            && h.cursor == Cursor::Row
            && !h.draft
            && self.is_card_or_document(&host)
            && self.part_measured_beside(&host, control)
            && self.other_parts_measured(&host, control)
    }

    /// Whether the only link field of part `control` of `host` has an OnValidate and no TableRelation.
    fn links_validated_field(&self, host: &St, control: usize) -> bool {
        let engine = self.engine();
        let h = host.borrow();
        let link = page_of(&engine, host).controls[control].part_link.as_ref();
        let (Some((_, part)), Some([ir::LinkEntry::Field(own, _)])) = (
            h.parts.iter().find(|(i, _)| *i == control),
            link.map(|l| l.entries.as_slice()),
        ) else {
            return false;
        };
        let table = self.page_rec(part).borrow().table as usize;
        (engine.program.objects[table].table.as_ref())
            .is_some_and(|t| t.fields[*own].on_validate.is_some() && !t.fields[*own].relation)
    }

    /// The runs of the blank line of part `st`, `runs` for a part of the content area.
    pub(super) fn factbox_line_runs(&self, st: &St, runs: usize) -> usize {
        if !self.factbox_line_unvalidated(st) {
            return runs;
        }
        assume(Assumption::PartLinkErrorSwallowed);
        st.borrow_mut().factbox_open_line = FactboxOpenLine::Unvalidated;
        1
    }

    /// CurrPage.Update or CurrPage.SaveRecord of part `st` while it stands on such a line, called by anything but the triggers of the
    /// line: BC then validates the link value once more (the `*_Factbox_Accepted_PartUpdate` cells), which is not modelled.
    pub(in crate::pages) fn refuse_update_of_factbox_line(st: &St) -> Result<(), Signal> {
        if on_factbox_line(st) {
            return unsupported(
                "an update of a part in the FactBoxes area by its own code while its link value was not validated as the host opened",
            );
        }
        Ok(())
    }

    /// Reads part `st` again with `read` (a refresh, another host row, a filter). A part that stands on such a line and gets a row for it
    /// has no new-row line then: Last answers Yes and runs nothing (the `*_Factbox_LineInserted_*` cells, `last again`).
    pub(in crate::pages) fn reading_factbox_line<T>(&mut self, st: &St, read: impl FnOnce(&mut Self) -> T) -> T {
        let ours = st.borrow().factbox_open_line == FactboxOpenLine::Unvalidated;
        if ours {
            st.borrow_mut().new_line = true;
        }
        let result = read(self);
        if ours && shows_row(st) {
            assume(Assumption::PartLinkErrorSwallowed);
            st.borrow_mut().new_line = false;
        }
        result
    }

    /// A read of part `st` (part `control` of `host`), whose link value was not validated as the host opened, for a link value that reads
    /// differently in its field: BC reads it again at every later step of the host, which is not modelled.
    pub(in crate::pages) fn refuse_changed_text_on_factbox_line(
        &self,
        host: &St,
        control: usize,
        st: &St,
    ) -> Result<(), Signal> {
        if opened_on_factbox_line(st) && !self.link_values_keep_their_text(host, control) {
            return unsupported(
                "a part in the FactBoxes area whose link value was not validated as the host opened, read again for a value that has another text in the part's field (not pinned)",
            );
        }
        Ok(())
    }

    /// New on part `st`, whose link value was not validated as the host opened: BC validates it now.
    fn new_on_factbox_part(&mut self, st: &St) -> Result<Value, Signal> {
        st.borrow_mut().factbox_open_line = FactboxOpenLine::New;
        match self.test_page_op(PageOp::TestPartNew, st, &mut []) {
            // BC ends the test: "Page ... has to close."
            Err(Signal::Error(_)) => unsupported(
                "TestPart.New on a part in the FactBoxes area whose link value fails its validation (not pinned)",
            ),
            other => other,
        }
    }

    /// The answer of the test call `name` on part `st`, which may have left such a line: for a row that was stored for it since, or for the
    /// line of New. `None`: the call runs as usual.
    fn call_after_factbox_line(&mut self, st: &St, name: PageMethod, moves: bool) -> Result<Option<Value>, Signal> {
        let line = st.borrow().factbox_open_line;
        // BC answers No to Last on a line the test typed after New, the runner's line answers Yes.
        if line == FactboxOpenLine::New && moves {
            return unsupported(format!(
                "TestPart.{name} after New on a part in the FactBoxes area whose link value was not validated as the host opened (not pinned)"
            ));
        }
        if line != FactboxOpenLine::Unvalidated || !shows_row(st) {
            return Ok(None);
        }
        if name == PageMethod::New {
            return self.new_on_factbox_part(st).map(Some);
        }
        if name == PageMethod::Editable {
            assume(Assumption::PartLinkErrorSwallowed);
            return Ok(Some(Value::Boolean(false)));
        }
        if matches!(name, PageMethod::Last | PageMethod::Next)
            && !st.borrow().dirty
            && self.on_last_row_of_view(&self.page_rec(st))?
        {
            // Both stay on the last row and read nothing (the `*_Factbox_LineInserted_*` cells, `last again`).
            assume(Assumption::PartLinkErrorSwallowed);
            return Ok(Some(Value::Boolean(name == PageMethod::Last)));
        }
        Ok(None)
    }

    /// The answer of the test call `name` on part `st` while it stands on such a line; `None`: the call runs as usual.
    pub(in crate::pages) fn call_on_factbox_line(
        &mut self,
        st: &St,
        name: PageMethod,
    ) -> Result<Option<Value>, Signal> {
        let moves = matches!(
            name,
            PageMethod::First | PageMethod::Last | PageMethod::Next | PageMethod::Previous
        );
        if !on_factbox_line(st) {
            return self.call_after_factbox_line(st, name, moves);
        }
        match name {
            _ if moves => {
                assume(Assumption::PartLinkErrorSwallowed);
                Ok(Some(Value::Boolean(false)))
            }
            PageMethod::Editable => {
                assume(Assumption::PartLinkErrorSwallowed);
                Ok(Some(Value::Boolean(false)))
            }
            PageMethod::New => self.new_on_factbox_part(st).map(Some),
            PageMethod::Visible | PageMethod::Enabled | PageMethod::Caption | PageMethod::Filter => Ok(None),
            // BC does not find a row that was stored for the part since the host opened.
            _ if self.page_view_has_rows(st) => unsupported(format!(
                "TestPart.{name} on a part in the FactBoxes area after a row was stored for it, whose link value was not validated as the host opened (not pinned)"
            )),
            _ => Ok(None),
        }
    }
}

/// Runs `triggers`, the triggers of the blank line of part `st`, which may update the part without effect.
pub(super) fn running_its_triggers<T>(st: &St, triggers: impl FnOnce() -> T) -> T {
    let ours = on_factbox_line(st);
    if ours {
        st.borrow_mut().factbox_open_line = FactboxOpenLine::Running;
    }
    let ran = triggers();
    if ours {
        st.borrow_mut().factbox_open_line = FactboxOpenLine::Unvalidated;
    }
    ran
}

/// Whether part `st` stands on such a line. As its host moves to a row with the same link value, BC runs nothing there.
pub(in crate::pages) fn on_factbox_line(st: &St) -> bool {
    st.borrow().factbox_open_line == FactboxOpenLine::Unvalidated && !shows_row(st)
}

/// The answer of the test call `name` on a control of part `page` while it stands on such a line; `None`: the call runs as usual.
pub(super) fn control_call_on_factbox_line(page: &St, name: PageMethod, writes: bool) -> Result<Option<Value>, Signal> {
    if !on_factbox_line(page) {
        if !opened_on_factbox_line(page) {
            return Ok(None);
        }
        // The part shows a row that was stored for it since.
        if name == PageMethod::Editable {
            assume(Assumption::PartLinkErrorSwallowed);
            return Ok(Some(Value::Boolean(false)));
        }
        if name == PageMethod::SetValue {
            // BC closes the page: "Server page is not open."
            return unsupported(
                "TestField.SetValue on a row of a part in the FactBoxes area whose link value was not validated as the host opened (not pinned)",
            );
        }
        return Ok(None);
    }
    let answer = match name {
        PageMethod::Editable => Value::Boolean(false),
        PageMethod::Value if !writes => Value::Text("".into()),
        PageMethod::SetValue | PageMethod::Value => {
            assume(Assumption::PartLinkErrorSwallowed);
            return Err(row_not_found());
        }
        PageMethod::Invoke => {
            return unsupported(
                "an action of a part in the FactBoxes area on its line whose link value was not validated (BC runs the line's triggers once more after it, not implemented)",
            );
        }
        PageMethod::AsBoolean => Value::default_for(&RtType::Boolean),
        PageMethod::AsDate => Value::default_for(&RtType::Date),
        PageMethod::AsDecimal => Value::default_for(&RtType::Decimal),
        PageMethod::AsInteger => Value::default_for(&RtType::Integer),
        PageMethod::AsTime => Value::default_for(&RtType::Time),
        _ => return Ok(None),
    };
    assume(Assumption::PartLinkErrorSwallowed);
    Ok(Some(answer))
}

/// Whether part `st` left such a line for a row or stands on it: a host move back reads it as a move forward does.
pub(in crate::pages) fn opened_on_factbox_line(st: &St) -> bool {
    st.borrow().factbox_open_line == FactboxOpenLine::Unvalidated
}
