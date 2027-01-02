//! The link check of a part that reads its rows again: a part whose SubPageLink filters stay the same keeps what it shows.
//! Which reads ask for that is the caller's (`parts.rs`: a find-records part on a host move, a part behind a Provider), plus
//! the measured host moves here: GoToRecord (al-runner issue 11649), Next and a forward GoToKey or SetFilter (issue 12885).

use al_builtins::assumptions::{Assumption, assume};
use al_builtins::filter::{FieldFilter, FilterExpr};
use al_builtins::page_op::PageMethod;
use al_builtins::value::RtType;
use al_ir::{self as ir, LinkEntry};

use super::parts::LINK_GROUP;
use super::walk_parts::WalkParts;
use super::*;

/// The platform's fields start here; its user-name FlowFields are on every table, the cells' too.
const FIRST_SYSTEM_FIELD: u32 = 2_000_000_000;

/// The page properties of the cells' host and parts (a part also `Editable = false`).
const PAGE_PROPERTIES: [&str; 5] = ["pagetype", "sourcetable", "applicationarea", "usagecategory", "caption"];

/// Whether the filter a host passed to a part again is the one the part has: [`crate::records::same_expr`], and equal
/// values of the forms it answers false for, whose reading or text is not pinned. Only a part's link asks this.
fn same_passed_expr(a: &FilterExpr, b: &FilterExpr) -> bool {
    use FilterExpr as F;
    match a {
        F::Range(..)
        | F::Eq(_)
        | F::RangeSame(_)
        | F::Ne(_)
        | F::Lt(_)
        | F::Le(_)
        | F::Gt(_)
        | F::Ge(_)
        | F::Like(..)
        | F::NotLike(..) => crate::records::same_expr(a, b),
        F::Or(x) => matches!(b, F::Or(y) if same_passed_exprs(x, y)),
        F::And(x) => matches!(b, F::And(y) if same_passed_exprs(x, y)),
        F::AtSignAlone(x) => matches!(b, F::AtSignAlone(y) if x == y),
        F::AtSignAloneCode(x) => matches!(b, F::AtSignAloneCode(y) if x == y),
        F::EmptyViewValue => matches!(b, F::EmptyViewValue),
        F::NumCode(x) => matches!(b, F::NumCode(y) if same_passed_expr(x, y)),
        F::UnpinnedText(x) => matches!(b, F::UnpinnedText(y) if same_passed_expr(x, y)),
        F::UnpinnedMatch(x, t) => matches!(b, F::UnpinnedMatch(y, u) if t == u && same_passed_expr(x, y)),
        F::TrimmedIn(x) => matches!(b, F::TrimmedIn(y) if x == y),
    }
}

fn same_passed_exprs(a: &[FilterExpr], b: &[FilterExpr]) -> bool {
    a.len() == b.len() && a.iter().zip(b).all(|(a, b)| same_passed_expr(a, b))
}

impl Session {
    /// Whether `child`, about to be filtered by `fresh` on its link's `fields`, keeps its rows and runs nothing: the filters
    /// are the ones it has, and it stands on a row or `keeps_link` says it keeps a blank one too.
    pub(super) fn part_keeps_same_link(
        &mut self,
        host: &St,
        child: &St,
        link: &ir::PartLink,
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
            self.note_link_read(child)?;
            return Ok(false);
        }
        let same = self.same_link_filters(child, link, fresh, fields)?;
        let keeps = asked.is_some() && same && (child.borrow().cursor == Cursor::Row || asked == Some(true));
        // Read here for another host row at a link that stayed: BC may not have read it, so a gate that counts its triggers must know
        // (`no_source_part_row_triggers.rs`).
        if !keeps && same && moved {
            child.borrow_mut().read_at_unchanged_link = true;
        }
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

    /// Whether the link filters `child` has are `fresh`, on the link's `fields`.
    fn same_link_filters(
        &mut self,
        child: &St,
        link: &ir::PartLink,
        fresh: &[FieldFilter],
        fields: &[usize],
    ) -> Result<bool, Signal> {
        let rec = self.page_rec(child);
        // A `field()` entry into a FlowFilter carries the host's filter, in any form: compared as a filter.
        let facts = &self.engine.field_facts[self.table(&rec)?.object as usize];
        let carries_filter = |field: usize| {
            facts[field].class == ir::FieldClass::FlowFilter
                && link
                    .entries
                    .iter()
                    .any(|e| matches!(e, LinkEntry::Field(pf, _) if *pf == field))
        };
        let r = rec.borrow();
        let old: Vec<&FieldFilter> = r
            .filters
            .iter()
            .filter(|f| f.group == LINK_GROUP && fields.contains(&f.field))
            .collect();
        Ok(old.len() == fresh.len()
            && old.iter().zip(fresh).all(|(a, b)| {
                a.field == b.field
                    && match (&a.expr, &b.expr) {
                        (FilterExpr::Range(Some(x1), Some(y1)), FilterExpr::Range(Some(x2), Some(y2))) => {
                            Self::same_values(std::slice::from_ref(x1), std::slice::from_ref(x2))
                                && Self::same_values(std::slice::from_ref(y1), std::slice::from_ref(y2))
                        }
                        // Both name no row: the Provider still passes none.
                        (FilterExpr::Or(x), FilterExpr::Or(y)) if x.is_empty() && y.is_empty() => true,
                        (x, y) => carries_filter(a.field) && same_passed_expr(x, y),
                    }
            }))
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
        Ok(self.same_link_filters(child, link, &fresh, &fields)?
            && !self.goto_record_link_shape(host, control, child)?)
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
    /// Lnk_Next*, Lnk_Key* and Lnk_Filter* cells; corpus PR 3319, the Hop_* and Lay_* cells). Previous, First, Last and moves back are not measured.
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

    /// Whether `from` is the key of the first row of the view of `st`, as the GoToKey cells start, and with `want` whether the
    /// view holds that row too. A view that cannot be read is no measured move.
    pub(super) fn starts_at_first_row(&mut self, st: &St, from: &[Value], want: Option<&[Value]>) -> bool {
        let rec = self.page_rec(st);
        let limit = if want.is_some() { usize::MAX } else { 1 };
        let (Ok(table), Ok(rows)) = (self.table(&rec), self.view_rows(&rec, limit)) else {
            return false;
        };
        let is = |row: &Vec<Value>, key: &[Value]| Self::same_key(&table.primary_key(row), key);
        rows.first().is_some_and(|row| is(row, from)) && want.is_none_or(|want| rows.iter().any(|row| is(row, want)))
    }

    /// `sync_parts_passed` at a row the walk of a GoToKey passes, with the host marked when that row is forward of the row
    /// `from` the walk was asked at: BC leaves a part with an unchanged link alone there too (corpus PR 3319, the Hop_Key* cells).
    pub(super) fn sync_parts_passed_from(
        &mut self,
        st: &St,
        walk: Option<WalkParts>,
        from: Option<&[Value]>,
    ) -> Result<(), Signal> {
        let forward = match from {
            Some(from) if walk == Some(WalkParts::DocumentHost) => self.moved_forward(st, from)?,
            _ => false,
        };
        st.borrow_mut().key_moved_forward = forward;
        let synced = self.sync_parts_passed(st, walk);
        st.borrow_mut().key_moved_forward = false;
        synced
    }

    /// The parts of `st` after a TestPage move that none of the other arms takes, with the host marked when it is a GoToKey
    /// that went forward from the row `before`.
    pub(super) fn sync_parts_after_unstayed_move(
        &mut self,
        st: &St,
        name: PageMethod,
        before: Option<&[Value]>,
        stayed: bool,
    ) -> Result<(), Signal> {
        let forward = match before {
            Some(b) if name == PageMethod::GoToKey => {
                self.starts_at_first_row(st, b, None) && self.moved_forward(st, b)?
            }
            _ => false,
        };
        st.borrow_mut().key_moved_forward = forward;
        let synced = self.during_host_move(HostMove::moved(name), |s| {
            s.sync_parts_after_other_move(st, name, before.is_some() && !stayed)
        });
        st.borrow_mut().key_moved_forward = false;
        synced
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
        // The Next, GoToKey and filter cells link Code or Integer entries, with every part of the host measured.
        // The Next, GoToKey and filter cells have Code and Integer entries (corpus PR 3319, `Lay_IntSib_*`). A Next is under no
        // test filter; a GoToKey or SetFilter was held to the cells' host by `moved_forward`.
        let next = !host.borrow().key_moved_forward;
        if !goto_record
            && !(matches!(
                pair,
                (RtType::Code(_), RtType::Code(_)) | (RtType::Integer, RtType::Integer)
            ) && self.only_measured_parts(host)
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

    /// Whether every part control of the page of `host`, also one not built yet, holds a measured linked part, as on the
    /// cells' host: a move also reads the others.
    fn only_measured_parts(&self, host: &St) -> bool {
        let parts = host.borrow().parts.clone();
        let engine = self.engine();
        page_of(&engine, host)
            .controls
            .iter()
            .enumerate()
            .filter(|(_, c)| c.kind == ir::ControlKind::Part)
            .all(|(i, _)| {
                parts
                    .iter()
                    .any(|(at, c)| *at == i && self.measured_part_and_link(host, i, c).is_some())
            })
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
