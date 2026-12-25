//! The blank line of a part in the FactBoxes area whose link field has an OnValidate (al-runner issue 7392).
//!
//! BC does not validate the link value there: a Card or Document that opens on a stored row runs OnNewRecord and OnAfterGetCurrRecord
//! once, the part has no row, and a refresh runs the two once more (the `*_Factbox_*` cells of
//! `Assumption::PartLinkErrorSwallowed`). Only New validates. Entry points: `factbox_line_unvalidated` and `factbox_line_runs`
//! (`part_links.rs`, the blank line), `factbox_line_read_again` (`parts.rs`, a refresh), `call_on_factbox_line` and
//! `control_call_on_factbox_line` (test calls). Every other part of the FactBoxes area runs as in the content area.

use super::failed_link::{part_host, shows_row};
use super::*;
use crate::pages::state::FactboxOpenLine;
use al_builtins::assumptions::{Assumption, assume};
use al_builtins::page_op::{PageMethod, PageOp};

impl Session {
    /// Whether part `st` takes its link value unvalidated: beside a failed link value (`failed_link.rs`), or on a Card or Document on a
    /// stored row, when a link field has an OnValidate and none a TableRelation.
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
        if h.failed_link.is_some() {
            return true;
        }
        let Some(link) = part.part_link.as_ref().filter(|l| l.provider.is_none()) else {
            return false;
        };
        let table = self.page_rec(st).borrow().table as usize;
        let Some(table) = engine.program.objects[table].table.as_ref() else {
            return false;
        };
        let linked: Option<Vec<_>> = (link.entries.iter())
            .map(|e| match e {
                ir::LinkEntry::Field(own, _) => Some(&table.fields[*own]),
                _ => None,
            })
            .collect();
        !h.lookup
            && h.cursor == Cursor::Row
            && !h.draft
            && matches!(
                engine.object_facts[h.object as usize].page_type,
                Some(al_ir::PageType::Card | al_ir::PageType::Document)
            )
            && linked.is_some_and(|l| l.iter().any(|f| f.on_validate.is_some()) && l.iter().all(|f| !f.relation))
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

    /// A part with such a line is read again: only a refresh with the same link values is measured, for another one the part reads as
    /// a part of the content area.
    pub(in crate::pages) fn factbox_line_read_again(
        &mut self,
        host: &St,
        control: usize,
        child: &St,
    ) -> Result<(), Signal> {
        if child.borrow().factbox_open_line == FactboxOpenLine::No {
            return Ok(());
        }
        let engine = self.engine();
        let same = match page_of(&engine, host).controls[control].part_link.as_ref() {
            Some(link) => {
                let (fresh, fields) = self.link_filters(host, control, child, link)?;
                Self::holds_link_filters(&self.page_rec(child), &fresh, &fields)
            }
            None => false,
        };
        if !same {
            child.borrow_mut().factbox_open_line = FactboxOpenLine::No;
        }
        Ok(())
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
            // BC answers No to Last on a line the test typed after New, the runner's line answers Yes.
            return if st.borrow().factbox_open_line == FactboxOpenLine::New && moves {
                unsupported(format!(
                    "TestPart.{name} after New on a part in the FactBoxes area whose link value was not validated as the host opened (not pinned)"
                ))
            } else {
                Ok(None)
            };
        }
        match name {
            _ if moves => {
                assume(Assumption::PartLinkErrorSwallowed);
                Ok(Some(Value::Boolean(false)))
            }
            PageMethod::New => {
                st.borrow_mut().factbox_open_line = FactboxOpenLine::New;
                match self.test_page_op(PageOp::TestPartNew, st, &mut []) {
                    // BC ends the test: "Page ... has to close."
                    Err(Signal::Error(_)) => unsupported(
                        "TestPart.New on a part in the FactBoxes area whose link value fails its validation (not pinned)",
                    ),
                    other => other.map(Some),
                }
            }
            _ => Ok(None),
        }
    }
}

fn on_factbox_line(st: &St) -> bool {
    st.borrow().factbox_open_line == FactboxOpenLine::Unvalidated && !shows_row(st)
}

/// The answer of the test call `name` on a control of part `page` while it stands on such a line; `None`: the call runs as usual.
pub(super) fn control_call_on_factbox_line(page: &St, name: PageMethod, writes: bool) -> Result<Option<Value>, Signal> {
    if !on_factbox_line(page) {
        return Ok(None);
    }
    let answer = match name {
        PageMethod::Editable => Value::Boolean(false),
        PageMethod::Value if !writes => Value::Text("".into()),
        PageMethod::SetValue => {
            assume(Assumption::PartLinkErrorSwallowed);
            return Err(row_not_found());
        }
        _ => return Ok(None),
    };
    assume(Assumption::PartLinkErrorSwallowed);
    Ok(Some(answer))
}
