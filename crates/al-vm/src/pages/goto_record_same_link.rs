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

/// The platform's fields start here; its user-name FlowFields are on every table, the cells' too.
const FIRST_SYSTEM_FIELD: u32 = 2_000_000_000;

/// The page properties of the cells' host and parts (a part also `Editable = false`).
const PAGE_PROPERTIES: [&str; 5] = ["pagetype", "sourcetable", "applicationarea", "usagecategory", "caption"];

impl Session {
    /// Whether `child`, about to be filtered by `fresh` on its link's `fields`, keeps its rows and runs nothing: the filters
    /// are the ones it has, and it stands on a row or `keeps_link` says it keeps a blank one too.
    pub(super) fn part_keeps_same_link(
        &mut self,
        host: &St,
        child: &St,
        fresh: &[FieldFilter],
        fields: &[usize],
    ) -> Result<bool, Signal> {
        let asked = self.part_sync_keeps_same_link.take();
        // Whether the host stands on another row than at the part's last read, however it got there (a move, a walk, a
        // filter, an action that moved `Rec`).
        let moved = if self.has_source(host) {
            let rec = self.page_rec(host);
            let table = self.table(&rec)?;
            let host_key = table.primary_key(&rec.borrow().fields);
            child
                .borrow_mut()
                .host_key_read
                .replace(host_key.clone())
                .is_some_and(|read| !Self::same_values(&read, &host_key))
        } else {
            false
        };
        if (asked.is_none() && !moved) || child.borrow().dirty {
            return Ok(false);
        }
        let same = self.same_link_filters(child, fresh, fields);
        let keeps = asked.is_some() && same && (child.borrow().cursor == Cursor::Row || asked == Some(true));
        // Read here for another host row at a link that stayed: BC may not have read it, so a gate that counts its triggers must know
        // (`no_source_part_row_triggers.rs`).
        if !keeps && same && moved {
            child.borrow_mut().read_at_unchanged_link = true;
        }
        // `Some(false)` during a GoToRecord is `goto_record_link_shape`'s: the other callers ask on First, Last, Next and
        // Previous (find-records parts) or with `Some(true)` (Provider).
        // A find-records part is the other caller's even when another page's move runs.
        if keeps
            && asked == Some(false)
            && self.goes_to_record()
            && !self.declares(child, "onfindrecord")
            && !self.declares(child, "onnextrecord")
        {
            assume(Assumption::GoToRecordUnchangedLinkPartKeeps);
        }
        Ok(keeps)
    }

    /// Whether the link filters `child` has are `fresh`, on the link's `fields`.
    fn same_link_filters(&mut self, child: &St, fresh: &[FieldFilter], fields: &[usize]) -> bool {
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
    }

    /// Whether `child`, the linked part at `control`, still has to read for the row its host stands on, at the link it
    /// has, outside the shape that leaves it alone: it would then run triggers BC may not.
    pub(super) fn will_reread_unchanged_link(&mut self, host: &St, control: usize, child: &St) -> Result<bool, Signal> {
        let read = child.borrow().host_key_read.clone();
        let Some(read) = read else {
            return Ok(false);
        };
        let rec = self.page_rec(host);
        let table = self.table(&rec)?;
        let host_key = table.primary_key(&rec.borrow().fields);
        if Self::same_values(&read, &host_key) {
            return Ok(false);
        }
        let engine = self.engine();
        let Some(link) = page_of(&engine, host).controls[control].part_link.as_ref() else {
            return Ok(false);
        };
        let (fresh, fields) = self.link_filters(host, control, child, link)?;
        Ok(self.same_link_filters(child, &fresh, &fields) && !self.goto_record_link_shape(host, control, child)?)
    }

    /// Keeps the host value that `child`'s one `field()` entry is built from, for `goto_record_link_shape`.
    pub(super) fn note_link_host_value(&self, host: &St, link: &ir::PartLink, child: &St) {
        let [LinkEntry::Field(_, host_field)] = link.entries[..] else {
            return;
        };
        let value = self.page_rec(host).borrow().fields.get(host_field).cloned();
        child.borrow_mut().link_host_value = value;
    }

    fn goes_to_record(&self) -> bool {
        self.host_move_running
            .is_some_and(|m| m == HostMove::moved(PageMethod::GoToRecord))
    }

    /// Whether this is a part read of the cells, for a part of the host that moves: a Document the test opened with
    /// OpenEdit, going by GoToRecord onto another row or back, also after the test wrote to it, without a walk, and its
    /// shown part as they have it, holding the one stored row it read (corpus PR 2765,
    /// datatypes/page/update/NoSrcPartOwnUpdate.al, cells Lnk_IntS_, Lnk_CodeS_, Lnk_TextS_, Lnk_OptS_, Lnk_CodeName_
    /// and Lnk_NameCode_Action_Quiet, Lnk_CodeS_Back_, _WroteOther_ and _WroteLink_Quiet: after GoToRecord only the host
    /// and the page extension log). A Boolean entry runs the part after each host load there (cell
    /// Lnk_BoolS_Action_Quiet), so it is not this rule.
    pub(super) fn goto_record_link_shape(&mut self, host: &St, control: usize, child: &St) -> Result<bool, Signal> {
        if !self.goes_to_record() {
            return Ok(false);
        }
        {
            let h = host.borrow();
            if h.mode != PageMode::Edit
                || !h.opened_by_test
                || !h.still_as_opened()
                || h.page_run.is_some()
                || h.host.is_some()
                || h.walk_synced_parts
                // A host that asked for an Update or a save since it opened may rely on the read: no cell has either.
                || h.updates_asked != 0
                || h.refresh.asked()
                || h.save_record_called
                || !h.parts.iter().any(|(i, c)| *i == control && Rc::ptr_eq(c, child))
            {
                return Ok(false);
            }
        }
        // A part the host asked to update or save, now or since it opened, reads as before: no cell has it.
        {
            let c = child.borrow();
            if c.updates_asked != 0 || c.refresh.asked() || c.save_record_called {
                return Ok(false);
            }
        }
        let Some((part_field, host_field)) = self.measured_part_and_link(host, control, child) else {
            return Ok(false);
        };
        let rec = self.page_rec(child);
        let table = self.table(&self.page_rec(child))?;
        // The cells link a stored host field, not a calculated one.
        if !self.table(&self.page_rec(host))?.fields[host_field].stored {
            return Ok(false);
        }
        // A FlowField may have changed with no write to the row; a filter beside the link may hide the shown row.
        if table.fields.iter().any(|f| !f.stored && f.id < FIRST_SYSTEM_FIELD)
            || rec.borrow().filters.iter().any(|f| f.group != LINK_GROUP)
        {
            return Ok(false);
        }
        // The measured pairs of part and host field types: the same type, or Code and Text either way round (cells
        // Lnk_CodeName_ and Lnk_NameCode_Action_Quiet).
        let host_rec = self.page_rec(host);
        let host_table = self.table(&host_rec)?;
        if !matches!(
            (&table.fields[part_field].ty, &host_table.fields[host_field].ty),
            (RtType::Integer, RtType::Integer)
                | (RtType::Option(_), RtType::Option(_))
                | (RtType::Code(_) | RtType::Text(_), RtType::Code(_) | RtType::Text(_))
        ) {
            return Ok(false);
        }
        // The host value is the one the link was built from, character for character, and not blank: values that differ
        // in case only give the same filter, and BC reads the part again for them (cell Lnk_CodeNameCase_Action_Quiet).
        let before = child.borrow().link_host_value.clone();
        let unchanged = match (before, host_rec.borrow().fields.get(host_field)) {
            (Some(Value::Integer(a)), Some(Value::Integer(b))) => a == *b && a != 0,
            (Some(Value::Option(a, _)), Some(Value::Option(b, _))) => a == *b && a != 0,
            (Some(Value::Text(a) | Value::Code(a)), Some(Value::Text(b) | Value::Code(b))) => a == *b && !a.is_empty(),
            _ => false,
        };
        if !unchanged {
            return Ok(false);
        }
        let shown = {
            let c = child.borrow();
            (c.cursor == Cursor::Row && c.window.len() == 1 && c.test_filters.is_empty()).then(|| c.window[0].clone())
        };
        let Some(shown) = shown else {
            return Ok(false);
        };
        // The row the part read is still the one row of its source, read without counting a read: BC makes none here.
        let (filters, pk) = {
            let r = rec.borrow();
            let filters: Vec<FieldFilter> = r.filters.iter().cloned().collect();
            (filters, table.primary_key(&r.fields))
        };
        let cx = self.cx_for(&rec, &table)?;
        let store = self.store_for(&rec)?;
        Ok(store.read_silently(|s| {
            matches!(s.count(&cx, &table, &filters), Ok(1))
                && matches!(s.get(&cx, &table, &pk), Ok(Some(row)) if Self::same_values(&row, &shown.stored))
        }))
    }

    /// The part and host fields of the one `field()` entry, when the part is as the cells have it: a ListPart,
    /// `Editable = false`, without page extension or subscriber, with one row trigger (OnAfterGetRecord outside the
    /// FactBoxes, OnAfterGetCurrRecord in them), and the host a Document.
    fn measured_part_and_link(&self, host: &St, control: usize, child: &St) -> Option<(usize, usize)> {
        let engine = self.engine();
        let page = page_of(&engine, host);
        let control: &ir::Control = &page.controls[control];
        let object = child.borrow().object as usize;
        let link = control.part_link.as_ref()?;
        let [LinkEntry::Field(part_field, host_field)] = link.entries[..] else {
            return None;
        };
        let row_trigger = if control.factbox {
            "onaftergetcurrrecord"
        } else {
            "onaftergetrecord"
        };
        // The pages declare what the cells' pages do and no more: a property such as SourceTableTemporary or
        // RefreshOnActivate is another shape, and so is UpdatePropagation or a table that is not a normal one.
        let host_object = host.borrow().object as usize;
        let declares_only = |o: usize, allowed: &[&str]| {
            let extensions = engine.program.objects[o]
                .page
                .iter()
                .flat_map(|p| p.extensions.iter().copied());
            std::iter::once(o)
                .chain(extensions)
                .flat_map(|o| engine.program.objects[o].properties.iter())
                .all(|(n, _)| allowed.iter().any(|a| n.eq_ignore_ascii_case(a)))
        };
        if !declares_only(host_object, &PAGE_PROPERTIES)
            || !declares_only(object, &[&PAGE_PROPERTIES[..], &["editable"]].concat())
            // The part control as the cells have it: in no group, with `ApplicationArea` and `SubPageLink` alone.
            || control.parent.is_some()
            || !control.ext_modifies.is_empty()
            || control.props.iter().any(|(n, _)| {
                !["applicationarea", "subpagelink"].iter().any(|a| n.eq_ignore_ascii_case(a))
            })
            || ![host, child].into_iter().all(|st| self.on_a_normal_table(st))
        {
            return None;
        }
        let read_only = engine.program.objects[object]
            .properties
            .iter()
            .any(|(n, v)| n.eq_ignore_ascii_case("editable") && v.trim().eq_ignore_ascii_case("false"));
        let measured = engine.object_facts[host.borrow().object as usize].page_type == Some(al_ir::PageType::Document)
            && link.view.is_none()
            && link.provider.is_none()
            && read_only
            && engine.object_facts[object].page_type_lower() == "listpart"
            && self.unextended_unsubscribed(child)
            // No procedure the host could call to set a variable, a filter or a mark on the part.
            && engine.program.objects[object].routines.iter().all(|r| r.is_trigger)
            && [
                "onaftergetcurrrecord",
                "onaftergetrecord",
                "onfindrecord",
                "onnextrecord",
            ]
            .iter()
            .all(|t| self.declares(child, t) == (*t == row_trigger));
        measured.then_some((part_field, host_field))
    }

    /// Whether the page's records are of a table without a `TableType` other than `Normal`.
    fn on_a_normal_table(&self, st: &St) -> bool {
        let table = self.page_rec(st).borrow().table as usize;
        let engine = self.engine();
        let object = engine.tables[table].as_ref().map(|t| t.object as usize);
        object.is_some_and(|o| matches!(engine.object_facts[o].table_type, None | Some(al_ir::TableType::Normal)))
    }
}
