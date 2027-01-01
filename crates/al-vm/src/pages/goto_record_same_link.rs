//! The link check of a part that reads its rows again: a part whose SubPageLink filters stay the same keeps what it shows.
//! Which reads ask for that is the caller's (`parts.rs`: a find-records part on a host move, a part behind a Provider), plus
//! the measured host moves here: GoToRecord (al-runner issue 11649), Next and a forward GoToKey or SetFilter (issue 12885).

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
        if asked.is_none() || child.borrow().dirty {
            self.note_link_read(child)?;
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
        // `Some(false)` during a measured host move is `goto_record_link_shape`'s or the find-records callers' (First, Last,
        // Next and Previous; Provider asks with `Some(true)`).
        // A find-records part is the other caller's even when another page's move runs.
        if keeps
            && asked == Some(false)
            && !self.declares(child, "onfindrecord")
            && !self.declares(child, "onnextrecord")
        {
            if self.goes_to_record(host) {
                assume(Assumption::GoToRecordUnchangedLinkPartKeeps);
            } else if self.moves_by_next_key_or_filter(host) {
                assume(Assumption::HostMoveUnchangedLinkPartKeeps);
            }
        }
        if !keeps {
            self.note_link_read(child)?;
        }
        Ok(keeps)
    }

    /// Notes the state of `child`'s table: its link is about to make the part read its rows.
    fn note_link_read(&mut self, child: &St) -> Result<(), Signal> {
        let rec = self.page_rec(child);
        let table = self.table(&rec)?;
        let cx = self.cx_for(&rec, &table)?;
        let stamp = self.store_for(&rec)?.table_stamp(&cx, &table);
        let rollbacks = self.rollbacks_made();
        child.borrow_mut().link_read_stamp = Some((stamp, rollbacks));
        Ok(())
    }

    /// Keeps the host value that `child`'s one `field()` entry is built from, for `goto_record_link_shape`.
    pub(super) fn note_link_host_value(&self, host: &St, link: &ir::PartLink, child: &St) {
        let [LinkEntry::Field(_, host_field)] = link.entries[..] else {
            return;
        };
        let value = self.page_rec(host).borrow().fields.get(host_field).cloned();
        child.borrow_mut().link_host_value = value;
    }

    /// Whether a TestPage GoToRecord moves `host`: the sync at the row it finds, and the syncs at the rows its walk
    /// passes, which run before the move is recorded.
    fn goes_to_record(&self, host: &St) -> bool {
        match self.host_move_running {
            Some(m) => m == HostMove::moved(PageMethod::GoToRecord),
            None => host.borrow().goto_record_moving,
        }
    }

    /// Whether a TestPage Next, or a GoToKey or SetFilter that goes forward to another row, moves `host` (corpus PR 3230, the
    /// Lnk_Next*, Lnk_Key* and Lnk_Filter* cells). Previous, First, Last and moves back are not measured.
    fn moves_by_next_key_or_filter(&self, host: &St) -> bool {
        host.borrow().key_moved_forward || self.host_move_running == Some(HostMove::moved(PageMethod::Next))
    }

    /// Whether `host` stands on a row after the one with the primary key `before`, as the cells move.
    pub(super) fn moved_forward(&mut self, host: &St, before: &[Value]) -> Result<bool, Signal> {
        if host.borrow().cursor != Cursor::Row || !self.host_as_move_cells(host, true)? {
            return Ok(false);
        }
        let rec = self.page_rec(host);
        let table = self.table(&rec)?;
        let after = table.primary_key(&rec.borrow().fields);
        // Keys that do not compare are no measured move: the parts read as before.
        Ok(before.len() == 1 && crate::queries::key_cmp(&after, before, &[]).is_ok_and(|o| o.is_gt()))
    }

    /// Whether `host` is as the Next, GoToKey and filter cells have it: rows in ascending order of a one-field primary key,
    /// no `SetValue` of the test since it opened, and no test filter, or with `key_filter` one on the primary key only.
    fn host_as_move_cells(&mut self, host: &St, key_filter: bool) -> Result<bool, Signal> {
        let rec = self.page_rec(host);
        let table = self.table(&rec)?;
        let Some([key]) = table.keys.first().map(Vec::as_slice) else {
            return Ok(false);
        };
        let h = host.borrow();
        let r = rec.borrow();
        Ok(r.key == 0
            && r.ascending
            && h.set_controls.is_empty()
            && h.test_filters.iter().all(|f| key_filter && f.field == *key))
    }

    /// Whether this is a part read of the cells, for a part of the host that moves. For GoToRecord: a Document the test opened with
    /// OpenEdit, going by GoToRecord onto another row or back, also after the test wrote to it, at the row found or one the
    /// walk passes, and its shown part as they have it, its table not written since the link last made it read (corpus PR 2765,
    /// datatypes/page/update/NoSrcPartOwnUpdate.al, cells Lnk_IntS_, Lnk_CodeS_, Lnk_TextS_, Lnk_OptS_, Lnk_CodeName_
    /// and Lnk_NameCode_Action_Quiet, Lnk_CodeS_Back_, _WroteOther_ and _WroteLink_Quiet, and
    /// Lnk_Walk1To3_, _Walk2To3_, _Walk3To2_, _Walk1To10_, _TwoLines_, _TenLines_, _SecondLine_, _NextThenGoTo_,
    /// _GoToKeyThenGoTo_, _Filtered_, _IntZero_, _OptZero_, _EnumS_, _GuidS_, _DecS_, _BigS_, _Group_, _Capt_, _Lines21_ and
    /// _Lines50_Quiet:
    /// after GoToRecord only the host and the page extension log). A Boolean entry runs the part after each host load there (cell
    /// Lnk_BoolS_Action_Quiet), so it is not this rule. For Next, GoToKey and SetFilter, see `moves_by_next_key_or_filter`.
    pub(super) fn goto_record_link_shape(&mut self, host: &St, control: usize, child: &St) -> Result<bool, Signal> {
        let goto_record = self.goes_to_record(host);
        if !goto_record && !self.moves_by_next_key_or_filter(host) {
            return Ok(false);
        }
        {
            let h = host.borrow();
            if h.mode != PageMode::Edit
                || !h.opened_by_test
                || !h.still_as_opened()
                || h.page_run.is_some()
                || h.host.is_some()
                // A host that asked for an Update or a save since it opened may rely on the read: no cell has either.
                || h.updates_asked != 0
                || h.refresh.asked()
                || h.saves_asked != 0
                || h.editability_set_by_code()
                || h.editable_preset.is_some()
                || !h.parts.iter().any(|(i, c)| *i == control && Rc::ptr_eq(c, child))
            {
                return Ok(false);
            }
        }
        // A part the host asked to update or save, or a host or part whose editability code set, reads as before: no cell has it.
        {
            let c = child.borrow();
            if c.updates_asked != 0
                || c.refresh.asked()
                || c.saves_asked != 0
                || c.editability_set_by_code()
                || c.editable_preset.is_some()
            {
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
        // Lnk_CodeName_ and Lnk_NameCode_Action_Quiet). A Date entry is not one of them: BC reads the part after each host
        // load there (cell Lnk_DateS_Quiet).
        let host_rec = self.page_rec(host);
        let host_table = self.table(&host_rec)?;
        let pair = (&table.fields[part_field].ty, &host_table.fields[host_field].ty);
        if !matches!(
            pair,
            (RtType::Integer, RtType::Integer)
                | (RtType::BigInteger, RtType::BigInteger)
                | (RtType::Decimal, RtType::Decimal)
                | (RtType::Guid, RtType::Guid)
                | (RtType::Option(_), RtType::Option(_))
                | (RtType::Code(_) | RtType::Text(_), RtType::Code(_) | RtType::Text(_))
        ) && !matches!(pair, (RtType::Enum(a), RtType::Enum(b)) if a == b)
        {
            return Ok(false);
        }
        // The Next, GoToKey and filter cells have one Code entry and a part control directly in the page, uncaptioned.
        // A Next is under no test filter; a GoToKey or SetFilter was held to the cells' host by `moved_forward`.
        let next = !host.borrow().key_moved_forward;
        if !goto_record
            && !(matches!(pair, (RtType::Code(_), RtType::Code(_)))
                && self.plain_part_control(host, control)
                && (!next || self.host_as_move_cells(host, false)?))
        {
            return Ok(false);
        }
        // The host value is the one the link was built from, character for character, and not blank: values that differ
        // in case only give the same filter, and BC reads the part again for them (cell Lnk_CodeNameCase_Action_Quiet). Zero
        // is measured for Integer and Option only (cells Lnk_IntZero_ and Lnk_OptZero_Quiet).
        let before = child.borrow().link_host_value.clone();
        let unchanged = match (before, host_rec.borrow().fields.get(host_field)) {
            (Some(Value::Integer(a)), Some(Value::Integer(b))) => a == *b,
            (Some(Value::Option(a, _)), Some(Value::Option(b, _))) => a == *b,
            (Some(Value::BigInteger(a)), Some(Value::BigInteger(b))) => a == *b && a != 0,
            (Some(Value::Decimal(a)), Some(Value::Decimal(b))) => a == *b && !a.is_zero(),
            (Some(Value::Guid(a)), Some(Value::Guid(b))) => a == *b && a != [0; 16],
            (Some(Value::Enum(_, a)), Some(Value::Enum(_, b))) => a == *b && a != 0,
            (Some(Value::Text(a) | Value::Code(a)), Some(Value::Text(b) | Value::Code(b))) => a == *b && !a.is_empty(),
            _ => false,
        };
        if !unchanged {
            return Ok(false);
        }
        // BC leaves the part as it is, also with rows it has not read yet and wherever it stands (cells Lnk_TwoLines_,
        // Lnk_SecondLine_, Lnk_Lines21_, Lnk_Lines50_, Lnk_Lines21At2_, Lnk_Lines21At20_, Lnk_Lines50At2_,
        // Lnk_Lines50At25_, Lnk_Lines21Last_, Lnk_Lines50Last_ and Lnk_Lines50Key45_Quiet). A write to the part's table
        // since the link last made it read keeps the old
        // read (BC ran no trigger either in cell Lnk_Lines50Wrote_Quiet, one write and one insert: other writes are
        // unmeasured, so none is served).
        // The cells' part is in ascending primary-key order, as it read its rows.
        if rec.borrow().key != 0 || !rec.borrow().ascending {
            return Ok(false);
        }
        {
            let c = child.borrow();
            if c.cursor != Cursor::Row || !c.test_filters.is_empty() || c.window.is_empty() {
                return Ok(false);
            }
        }
        let cx = self.cx_for(&rec, &table)?;
        let rollbacks = self.rollbacks_made();
        let noted = child.borrow().link_read_stamp;
        let store = self.store_for(&rec)?;
        // A virtual table's stamp never moves, so it shows no write. A rollback puts an earlier stamp back under rows the
        // part read in between, so it keeps the old read too.
        Ok(!store.is_virtual(&table) && noted == Some((store.table_stamp(&cx, &table), rollbacks)))
    }

    /// Whether the part control at `control` stands directly in the page's areas and has no `Caption`.
    fn plain_part_control(&self, host: &St, control: usize) -> bool {
        let engine = self.engine();
        let control = &page_of(&engine, host).controls[control];
        control.parent.is_none() && !control.props.iter().any(|(n, _)| n.eq_ignore_ascii_case("caption"))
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
            // The part control as the cells have it, with `ApplicationArea` and `SubPageLink`; a subform may also stand in
            // one plain group (cell Lnk_Group_Quiet) or, outside a group, have a `Caption` (cell Lnk_Capt_Quiet).
            || !control.parent.is_none_or(|g| {
                let group = &page.controls[g];
                !control.factbox
                    && group.kind == ir::ControlKind::Group
                    && !group.fixed_or_grid
                    && group.owner.is_none()
                    && group.parent.is_none()
                    && group.props.is_empty()
                    && group.ext_modifies.is_empty()
            })
            || !control.ext_modifies.is_empty()
            || control.owner.is_some()
            || control.props.iter().any(|(n, _)| {
                let caption = !control.factbox && control.parent.is_none() && n.eq_ignore_ascii_case("caption");
                !caption && !["applicationarea", "subpagelink"].iter().any(|a| n.eq_ignore_ascii_case(a))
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
            // The cells' part has its one row trigger and no other code: no procedure the host could call, no other trigger.
            && self.declares(child, row_trigger)
            && engine.program.objects[object]
                .routines
                .iter()
                .all(|r| r.is_trigger && r.name.eq_ignore_ascii_case(row_trigger));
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
