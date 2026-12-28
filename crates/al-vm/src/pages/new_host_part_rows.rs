//! A new, unsaved host whose part, linked by a field, shows stored rows: the new record's key is blank, so the link finds
//! the rows with the blank link value. This module owns the open of such a host (`new_host_shows_part_rows`, asked when the
//! part lands on its first row) and the marks it leaves on the host. The open is the same on every page type: the part shows
//! those rows and nothing is stored.
//! - A Document or a Card host is pinned (pages/parts/PartLineBeforeHostKey.al QH_BlankRows_*). It takes the mark
//!   `new_host_part_rows`; the calls after the open are gated by that mark's readers.
//! - A ListPlus or a List host runs through assumption `open-new-part-rows` (corpus PR 2840,
//!   pages/parts/NewHostLinkedPartBlankRows.al), on the hosts its cells open (`open_new_cell`). It takes the mark
//!   `open_new_cells` too, and until it closes only the calls the cells make are served (`refuse_uncelled_call`).
//! - Any other host is refused. A Worksheet never comes here from OpenNew: BC raises there, and so does the runner.
//!
//! The insert that a first call on a part in the content area makes, and that a part in the FactBoxes does not, is in
//! `new_host_part_access.rs`.

use super::*;
use al_builtins::assumptions::{Assumption, assume};
use al_builtins::page_op::PageMethod;

impl Session {
    /// Part `child`, control `control` of `host`, linked by a field, shows rows while `host` is a new, unsaved record.
    pub(in crate::pages) fn new_host_shows_part_rows(
        &self,
        host: &St,
        child: &St,
        control: usize,
    ) -> Result<(), Signal> {
        let object = host.borrow().object as usize;
        let pinned = host.borrow().host.is_none()
            && matches!(
                self.engine.object_facts[object].page_type,
                Some(ir::PageType::Document | ir::PageType::Card)
            );
        if !pinned {
            if !self.open_new_cell(host, child, control)? {
                return unsupported(
                    "a linked part that shows rows while its host is a new, unsaved record of a page other than a Document or Card page, outside the measured OpenNew of a ListPlus or List page (not pinned)",
                );
            }
            assume(Assumption::OpenNewPartRows);
            host.borrow_mut().open_new_cells = true;
        }
        host.borrow_mut().new_host_part_rows = true;
        Ok(())
    }

    /// Whether a cell of corpus PR 2840 opens `host` so, every fact by equality:
    /// - the test's OpenNew of a page over a stored table with a primary key of one Code field, which is still blank, and
    ///   nothing typed or written into the new record;
    /// - host type, area of the part and part page as one arm of `measured_triggers` has them, and no page trigger outside
    ///   that arm;
    /// - neither page has a page extension, an event subscriber, or a property but the plain ones (`page_declares_within`;
    ///   the part page also the four that make it read-only): no SourceTableView, no `Editable` of the host;
    /// - one part control, and none on the part page: a ListPart over a stored table, linked by one `field(..)` entry of the key to a Code field, without
    ///   a SubPageView or a Provider, and neither the control nor a group around it says `Visible`, `Enabled` or `Editable`.
    fn open_new_cell(&self, host: &St, child: &St, control: usize) -> Result<bool, Signal> {
        let engine = self.engine();
        let part_object = child.borrow().object as usize;
        let controls = &page_of(&engine, host).controls;
        let host_type = engine.object_facts[host.borrow().object as usize].page_type.as_ref();
        let Some((host_triggers, part_triggers)) = measured_triggers(
            host_type,
            controls[control].factbox,
            says_read_only(&engine, part_object),
        ) else {
            return Ok(false);
        };
        let parts_of = |p: &St| {
            page_of(&engine, p)
                .controls
                .iter()
                .filter(|c| c.kind == ir::ControlKind::Part)
                .count()
        };
        let opened_so = {
            let h = host.borrow();
            h.test_open_new() && h.draft_from_open && !h.dirty
        };
        let list_part = matches!(&engine.object_facts[part_object].page_type,
            Some(ir::PageType::Other(t)) if t == "listpart");
        if !(opened_so
            && list_part
            && parts_of(host) == 1
            && parts_of(child) == 0
            && std::iter::successors(Some(control), |&i| controls[i].parent).all(|i| {
                controls[i]
                    .props
                    .iter()
                    .all(|(n, _)| PLAIN_CONTROL_PROPERTIES.contains(&n.as_str()))
            })
            && self.page_declares_within(host, host_triggers, &[])
            && self.page_declares_within(child, part_triggers, &READ_ONLY_PROPERTIES))
        {
            return Ok(false);
        }
        let (host_rec, part_rec) = (self.page_rec(host), self.page_rec(child));
        if host_rec.borrow().temporary || part_rec.borrow().temporary {
            return Ok(false);
        }
        let (host_table, part_table) = (self.table(&host_rec)?, self.table(&part_rec)?);
        let code = |table: &al_data::TableDef, f: usize| matches!(table.fields[f].ty, RtType::Code(_));
        let [key] = host_table.keys[0][..] else {
            return Ok(false);
        };
        let link = controls[control].part_link.as_ref();
        let linked_to_key = link.is_some_and(|l| {
            l.provider.is_none()
                && l.view.is_none()
                && matches!(l.entries[..], [ir::LinkEntry::Field(pf, hf)] if hf == key && code(&part_table, pf))
        });
        Ok(linked_to_key && code(&host_table, key) && self.host_key_blank(host)?)
    }

    /// Whether every field of the primary key of page `host`'s record is blank.
    pub(super) fn host_key_blank(&self, host: &St) -> Result<bool, Signal> {
        let rec = self.page_rec(host);
        let table = self.table(&rec)?;
        Self::key_is_blank(&rec, &table)
    }
}

/// The properties the part control, or a group around it, may have. The cells' part control has ApplicationArea and
/// SubPageLink (`open_new_cell` compares the entries); a caption or a tooltip decides no row.
const PLAIN_CONTROL_PROPERTIES: [&str; 4] = ["applicationarea", "subpagelink", "caption", "tooltip"];

/// The properties the read-only part pages of the cells set to false.
const READ_ONLY_PROPERTIES: [&str; 4] = ["editable", "insertallowed", "modifyallowed", "deleteallowed"];

/// The page triggers the host and the part page of a cell with this host type, area of the part and part page
/// (`says_read_only`) may declare; `None` when there is no such cell. NewHost_LPFactBoxTrace_* have these triggers,
/// NewHost_LPFactBoxRO_* none; NewHost_LPContent_*, NewHost_LPFactBox_* and NewHost_ListFactBoxRO_* none.
fn measured_triggers(
    host: Option<&ir::PageType>,
    factbox: bool,
    read_only: Option<bool>,
) -> Option<(&'static [&'static str], &'static [&'static str])> {
    match (host?, factbox, read_only?) {
        (ir::PageType::ListPlus, true, true) => Some((
            &["onopenpage", "onnewrecord", "onaftergetrecord", "onaftergetcurrrecord"],
            &["onopenpage", "onaftergetrecord", "onaftergetcurrrecord"],
        )),
        (ir::PageType::ListPlus, _, false) | (ir::PageType::List, true, true) => Some((&[], &[])),
        _ => None,
    }
}

/// `Some(true)`: page `object` sets the four `READ_ONLY_PROPERTIES` to false; `Some(false)`: it declares none of them;
/// `None`: anything between, which no cell has.
fn says_read_only(engine: &Engine, object: usize) -> Option<bool> {
    let values: Vec<_> = (engine.program.objects[object].properties.iter())
        .filter(|(n, _)| READ_ONLY_PROPERTIES.iter().any(|p| n.eq_ignore_ascii_case(p)))
        .map(|(_, v)| v.trim())
        .collect();
    match values.len() {
        0 => Some(false),
        4 if values.iter().all(|v| v.eq_ignore_ascii_case("false")) => Some(true),
        _ => None,
    }
}

/// Refuses `call`, made on the open page `host` or on one of its parts or controls, when the host opened through assumption
/// `open-new-part-rows` and no cell makes the call (`celled`).
pub(super) fn refuse_uncelled_call(host: &St, call: PageMethod, celled: bool) -> Result<(), Signal> {
    let h = host.borrow();
    if h.open && h.open_new_cells && !celled {
        return unsupported(format!(
            "{call} after OpenNew of a ListPlus or List page whose part shows rows of the blank key, other than Close, Value of a field, or First and Visible of the part (not pinned)"
        ));
    }
    Ok(())
}

/// Refuses the test client's page call `name` on `host` where a mark of the host says so: on the hosts of the cells
/// everything but Close (`refuse_uncelled_call`), and on every host with `new_host_part_rows` what is not pinned for it.
pub(super) fn refuse_new_host_page_call(host: &St, name: PageMethod) -> Result<(), Signal> {
    refuse_uncelled_call(host, name, name == PageMethod::Close)?;
    let h = host.borrow();
    let measured = matches!(
        name,
        PageMethod::Close | PageMethod::New | PageMethod::OK | PageMethod::Next | PageMethod::Last
    );
    if h.new_host_part_rows
        && h.host.is_none()
        && (!measured || (h.trapped_blank_part_edit && name != PageMethod::Close))
    {
        // A new host whose part shows rows of the blank key: Close and New() are pinned (PartLineBeforeHostKey.al:1944
        // QH_BlankRows_OpenNew_CloseOnly, :1909 QH_BlankRows_HostNew_ThenClose), and Next and Last, which answer No, run no
        // trigger and store nothing (corpus:"LT Y17 AH Tests"/QH_BlankRows_HostNext, corpus:"LT Y17 AH Tests"/QH_BlankRows_HostLast
        // QH_BlankRows_HostLast); nothing else. After the SetValue of `trapped_card_blank_part.rs`, only Close.
        return unsupported(format!(
            "TestPage.{name} on a new, unsaved host whose part shows rows of the blank key (not pinned)"
        ));
    }
    Ok(())
}
