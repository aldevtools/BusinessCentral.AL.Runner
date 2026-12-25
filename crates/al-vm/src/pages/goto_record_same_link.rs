//! The link check of a part that reads its rows again: a part whose SubPageLink filters stay the same keeps what it shows.
//! Which reads ask for that is the caller's (`parts.rs`: a find-records part on a host move, a part behind a Provider), plus
//! the measured host GoToRecord here (al-runner issue 11649).

use al_builtins::assumptions::{Assumption, assume};
use al_builtins::filter::{FieldFilter, FilterExpr};
use al_builtins::page_op::PageMethod;
use al_builtins::value::RtType;
use al_ir::{self as ir, LinkEntry};

use super::parts::LINK_GROUP;
use super::*;

impl Session {
    /// Whether `child`, about to be filtered by `fresh` on its link's `fields`, keeps its rows and runs nothing: the filters
    /// are the ones it has, and it stands on a row or `keeps_link` says it keeps a blank one too.
    pub(super) fn part_keeps_same_link(
        &mut self,
        host: &St,
        control: usize,
        child: &St,
        fresh: &[FieldFilter],
        fields: &[usize],
    ) -> Result<bool, Signal> {
        let asked = self.part_sync_keeps_same_link.take();
        let measured = asked.is_none() && self.goto_record_link_shape(host, control, child)?;
        if (asked.is_none() && !measured) || child.borrow().dirty {
            return Ok(false);
        }
        let same = {
            let rec = self.page_rec(child);
            let r = rec.borrow();
            let old: Vec<&FieldFilter> = r
                .filters
                .iter()
                .filter(|f| f.group == LINK_GROUP && fields.contains(&f.field))
                .collect();
            old.len() == fresh.len()
                && old.iter().zip(fresh).all(|(a, b)| {
                    a.field == b.field
                        && match (&a.expr, &b.expr) {
                            (FilterExpr::Range(Some(x1), Some(y1)), FilterExpr::Range(Some(x2), Some(y2))) => {
                                Self::same_values(std::slice::from_ref(x1), std::slice::from_ref(x2))
                                    && Self::same_values(std::slice::from_ref(y1), std::slice::from_ref(y2))
                            }
                            // Both name no row: the Provider still passes none.
                            (FilterExpr::Or(x), FilterExpr::Or(y)) => x.is_empty() && y.is_empty(),
                            _ => false,
                        }
                })
        };
        let keeps = same && (child.borrow().cursor == Cursor::Row || asked == Some(true));
        if keeps && measured {
            assume(Assumption::GoToRecordUnchangedLinkPartKeeps);
        }
        Ok(keeps)
    }

    /// Whether this is a part read of the cells: a Document host after OpenEdit, moving by GoToRecord, and its shown part as
    /// they have it (corpus PR 2765, testpage/parts/NoSrcPartOwnUpdate.al, cells Lnk_IntS_, Lnk_CodeS_, Lnk_TextS_ and
    /// Lnk_OptS_Action_Quiet: after GoToRecord only the host and the page extension log). A Boolean entry runs the part
    /// after each host load there (cell Lnk_BoolS_Action_Quiet), so it is not this rule.
    fn goto_record_link_shape(&self, host: &St, control: usize, child: &St) -> Result<bool, Signal> {
        let goes_to_record = self
            .host_move_running
            .is_some_and(|m| m == HostMove::moved(PageMethod::GoToRecord));
        if !goes_to_record || host.borrow().mode != PageMode::Edit {
            return Ok(false);
        }
        let shown = host
            .borrow()
            .parts
            .iter()
            .any(|(i, c)| *i == control && Rc::ptr_eq(c, child));
        let engine = self.engine();
        let page = page_of(&engine, host);
        let control: &ir::Control = &page.controls[control];
        let object = child.borrow().object as usize;
        let document = engine.object_facts[host.borrow().object as usize].page_type == Some(al_ir::PageType::Document);
        let Some(link) = control.part_link.as_ref() else {
            return Ok(false);
        };
        let [LinkEntry::Field(part_field, _)] = link.entries[..] else {
            return Ok(false);
        };
        let row_trigger = if control.factbox {
            "onaftergetcurrrecord"
        } else {
            "onaftergetrecord"
        };
        let one_row = {
            let c = child.borrow();
            c.cursor == Cursor::Row && c.window.len() == 1
        };
        if !shown
            || !document
            || link.view.is_some()
            || link.provider.is_some()
            || !one_row
            || engine.object_facts[object].page_type_lower() != "listpart"
            || !self.declares(child, row_trigger)
            || ["onfindrecord", "onnextrecord"]
                .iter()
                .any(|t| self.declares_or_ext_declares(child, t))
        {
            return Ok(false);
        }
        let table = self.table(&self.page_rec(child))?;
        Ok(matches!(
            table.fields[part_field].ty,
            RtType::Integer | RtType::Code(_) | RtType::Text(_) | RtType::Option(_)
        ))
    }
}
