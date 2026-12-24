//! What the host's state says about `Editable()` and `Enabled()` of a field of a part, whatever the part control's own
//! properties say (al-runner issues 10734, 10737 and 10744, combined into 10745). Entry: `part_host_says_no`, which
//! `part_field_gate` asks first, and `part_reads_as_edit`, which it asks last.
//!
//! BC's rules, the same on BC 27.5, 28.5 and 29.0 (assumption part-field-under-host-state, until the corpus pins the probes):
//! - **A group of the host** around the part control whose Editable is false, a literal or an expression evaluated at the
//!   read, makes `Editable()` of every field of the part read No: a field of the record, a page variable, a field whose own
//!   Editable is true, through a group that says true inside or around it, behind a part control that says Editable = true.
//!   Its Enabled does the same for `Enabled()`. Neither changes the other read, nor `Enabled()` of an action of the part
//!   (PartUnderGroupNeighbours.al, every test, corpus PR 2207; PartUnderGroupState.al `Editable = Flag`, corpus PR 2163).
//! - **A CardPart that shows no row** reads `Editable()` No for every field bound to its record, also one whose own
//!   Editable is true or a true expression; a page variable reads its own answer (CardPartNoRowNeighbours.al
//!   Card_RowWithoutLines `Base NYNYNNY`, corpus PR 2206; CardPartNoRowEditable.al, corpus PR 2169).
//! - **A host without a source table that the test opened with OpenView**, also one whose OnOpenPage calls
//!   `CurrPage.Editable(false)`, shows its parts' fields as with the parts opened for edit: `Editable()` reads the field's
//!   own answer in edit mode (PartFieldOpenViewNeighbours.al Card_OpenView `Lines YYNYYN`, CardLocked_OpenView, corpus PR
//!   2205; PartFieldOpenViewHostShapes.al, corpus PR 2153). The part opens in view mode still: only the read changes. Such a
//!   host whose page says `Editable = false` makes every field of its parts read `Editable()` No, a page variable too
//!   (CardEdFalse_OpenView `Lines NYNNNN`). A Card, Document or ListPlus without a source table that says
//!   `Editable = false` does the same after OpenEdit (PartUnderGroupNeighbours.al `EdF*`, corpus PR 2513).
//!
//! The cells measure them on a Card (with and without a source table), a Document and a ListPlus that has not switched its
//! mode since it opened, opened by the test's OpenEdit, OpenView or OpenNew, or by Run of a trapped Page variable, alone
//! (Card_PageRun) or after SetRecord; with a ListPart or a CardPart outside the FactBoxes area. A host that
//! `CurrPage.Editable(false)` locked is measured only by the OpenView rules (CardLocked_OpenView); one whose page says
//! `Editable = false` only by them and `sourceless_says_editable_false`. No cell calls `CurrPage.Editable(..)` on the host after it opened, or on the
//! part page. Each rule takes only the part controls its cells have (`PartControl`):
//! - the group: unlinked or linked by `field(..)` entries, a part a page extension adds among them; for `Editable()` a part
//!   control without Editable or Enabled, with `Editable = true` (PartUnderGroupNeighbours.al `OffCtlTrue`) or with an
//!   Enabled expression (PartUnderGroupState.al `EdOffEnPart`); for `Enabled()` one without either or with `Enabled = true`
//!   (PartUnderGroupNeighbours.al `EnOffCtlTrue`); any part control on the pinned layout opened with OpenEdit (a Card with a
//!   source table and a ListPart linked by `field(..)` entries: PartEditableMatrix.al, the groups with Editable = false and
//!   Enabled = false around each of its part controls); the other links, hosts and part controls `group_cell` names,
//!   whatever rows they show (PartUnderGroupRowState.al, corpus PR 2588), a `filter(..)` view only as `filter_view_cell`
//!   names it (PartFilterViewNoRow.al, corpus PR 2619); that view also under a group expression or a true group inside a
//!   false one, and a `const(..)` view that keeps no line on a Document (PartGroupViewShapes.al, corpus PR 2652; the other
//!   `const(..)` and `sorting(..)` shapes there are PartUnderGroupRowState.al `DOff_*`, `DEn_*`);
//! - the CardPart on no row: unlinked, linked by `field(..)` entries, also with a `SubPageView`
//!   (CardPartNoRowNeighbours.al `Filtered`, `Unlinked`), without Editable or Enabled on the part control; unlinked or linked
//!   by `const(..)` also behind the literal true, on a Card, Document and ListPlus with and without a source table
//!   (PartUnderGroupRowState.al `PlainCCstN`, `CardTrue`, corpus PR 2588; PartFilterViewNoRow.al `UEd`, `CEn`, corpus PR
//!   2619; the const link and the literal true under OpenNew and `SetRecord` then `Run` only on a Card with a source
//!   table), and field-linked with a `filter(..)` view (its `PlainCW0`, `EnCW0`); any part control
//!   on a Card with a source table and a CardPart linked by `field(..)` entries opened with OpenEdit (PartEditableFlips.al
//!   `CardLnkCP_Base_EmptyPart`, each of its part controls); on a new host row
//!   PartUnderGroupNeighbours.al Card_OpenNew `EnOffCardPart N...` measures it (a part page with OnNewRecord is refused as it
//!   opens there, `card_part_blank_on_new_host`, before any read: CardPartNoRowNeighbours.al Card_OpenNew);
//! - the OpenView rule: unlinked or linked by `const(..)` entries (PartFieldOpenViewNeighbours.al `Const`), without
//!   Editable or Enabled on the part control and without a host group whose Editable is false; any part control unlinked on
//!   a Card or a Document (PartEditableMatrix.al `CardNoSrcLP_View` and the other hosts without a source table opened with
//!   OpenView) without such a group; on a ListPlus the record fields, on a row, of an unlinked ListPart behind
//!   `Editable = true` (PartUnderGroupNeighbours.al `CtlP_OpenView`, corpus PR 2513); on a Card the record fields of an
//!   unlinked ListPart behind `Enabled = true`, or of one a page extension adds (PartUnderGroupRowState.al `Ctl_OpenView`,
//!   corpus PR 2588); on all three hosts an unlinked or `const(..)`-linked
//!   CardPart behind `Editable = true` or `Enabled = true` (PartFilterViewNoRow.al `*NS_*_OpenView`, corpus PR 2619);
//! - the page `Editable = false` clause: as `sourceless_says_editable_false` names them (CardEdFalse_OpenView,
//!   PartUnderGroupNeighbours.al `EdF*`).
//!
//! Every other host, route, part, link, part control or area keeps the earlier answer: a FactBox part reads every field No
//! on BC (CardPartNoRowNeighbours.al `FactBox NYNNNNN`, al-runner issue 10797), which the runner does not serve.

use super::page_run_close::PageRunCall;
use super::pinned_shape::TestCall;
use super::*;
use al_builtins::assumptions::{Assumption, assume};
use al_builtins::page_op::PageMethod;

/// How the part control of a host links its part, as the cells name the links.
#[derive(Clone, Copy, PartialEq)]
enum Link {
    None,
    Field,
    FieldWithView,
    Const,
    Other,
}

/// The part control's own Editable and Enabled, as the cells name them.
#[derive(Clone, Copy, PartialEq)]
enum Props {
    None,
    EditableTrue,
    EnabledTrue,
    EnabledExpression,
    /// A property a page extension modified, which no cell has.
    Extended,
    Other,
}

/// The host of a part and the facts of its part control the rules read (see the module header).
struct PartControl {
    host: St,
    idx: usize,
    link: Link,
    props: Props,
    /// The `SubPageView` has a `filter(..)`.
    filter_view: bool,
    /// The `SubPageView` has a `sorting(..)` or `order(..)`.
    sorted_view: bool,
    /// The test called `New()` on the host or a part: not measured
    /// for a `filter(..)` view or a CardPart linked by `const(..)` or behind a literal true (PartFilterViewNoRow.al).
    new_record: bool,
    /// The part control's only property is an Editable expression.
    editable_expression: bool,
    extension: bool,
    card_host: bool,
    document_host: bool,
    list_part: bool,
    host_has_source: bool,
}

impl PartControl {
    /// The part control is one the matrix probes have: anything but the literal `Enabled = true` and an extension's property.
    fn matrix_props(&self) -> bool {
        !matches!(self.props, Props::EnabledTrue | Props::Extended)
    }

    /// A part control with neither Editable nor Enabled, not added by a page extension.
    fn plain(&self) -> bool {
        self.props == Props::None && !self.extension
    }

    /// The part controls a host without a source table opened with OpenView shows as opened for edit (see the module
    /// header). `record_field`: the field read is bound to the part's record; `on_row`: the part shows a row.
    fn reads_as_edit_whatever_its_row(&self, record_field: bool, on_row: bool) -> bool {
        (matches!(self.link, Link::None | Link::Const) && self.plain())
            || ((self.card_host || self.document_host) && self.link == Link::None && !self.extension && self.matrix_props())
            // A ListPlus (`CtlP_OpenView` `LinesTrue`, al-runner issue 11237): an unlinked ListPart behind `Editable = true`.
            // Its record fields on a row only: a page variable reads its own answer in view mode, and no cell has the part
            // without a row.
            || (record_field
                && on_row
                && !self.card_host
                && !self.document_host
                && self.list_part
                && self.link == Link::None
                && !self.extension
                && self.props == Props::EditableTrue
                && !self.host.borrow().editable_off)
            // A Card: an unlinked ListPart behind `Enabled = true`, or one an extension adds (`Ctl_OpenView` `LinesEn`,
            // `ExtPart`, corpus PR 2588).
            || (record_field
                && self.card_host
                && self.list_part
                && self.link == Link::None
                && (self.props == Props::EnabledTrue || (self.extension && self.props == Props::None))
                && !self.host.borrow().editable_off)
    }

    /// Asked for a record field of a CardPart on no row in view mode: whether it reads `Editable()` No without this
    /// module's rule. So on a host with a source table, and on one without where the part control is not read as opened
    /// for edit.
    fn view_reads_no_already(&self) -> bool {
        self.host_has_source || !self.reads_as_edit_whatever_its_row(true, false)
    }

    /// The routes measured for a CardPart on no row linked by `const(..)` or behind a literal true: OpenEdit and OpenView
    /// on every host (PartFilterViewNoRow.al `LT PGF Row Tests`, corpus PR 2619), OpenNew and `SetRecord` then `Run` only
    /// on a Card with a source table (there, and PartUnderGroupRowState.al, corpus PR 2588).
    fn literal_true_route_measured(&self) -> bool {
        let h = self.host.borrow();
        h.test_open_edit()
            || h.test_open_view()
            || (self.card_host
                && self.host_has_source
                && (h.test_open_new() || h.trapped_run == Some(PageRunCall::VariableAfterSetRecord)))
    }

    /// A part of a Card with a source table, linked by `field(..)` entries, not added by a page extension, opened with
    /// OpenEdit: the hosts PartEditableMatrix.al and PartEditableFlips.al flip with every part control they have (none
    /// says the literal `Enabled = true`, none is modified by an extension).
    fn on_matrix_host(&self) -> bool {
        self.matrix_props()
            && self.card_host
            && self.host_has_source
            && self.link == Link::Field
            && !self.extension
            && self.host.borrow().test_open_edit()
    }
}

impl Session {
    /// Whether the host's state makes `Editable()` (`editable` true) or `Enabled()` of field `read` of part `st` read No:
    /// a group of the host that says false for the property the read asks, or (Editable() only) a CardPart on no row.
    pub(super) fn part_host_says_no(&mut self, st: &St, read: usize, editable: bool) -> Result<bool, Signal> {
        if page_of(&self.engine(), st).controls[read].kind != ir::ControlKind::Field {
            return Ok(false);
        }
        let record_field = matches!(
            page_of(&self.engine(), st).controls[read].binding,
            ir::Binding::Field(_)
        );
        // A record field of a part in view mode reads No without a rule (`view_reads_no_already`): no assumption there,
        // a clean answer stays clean.
        let in_view = editable && record_field && st.borrow().mode == PageMode::View;
        if editable && self.sourceless_says_editable_false(st, read) {
            if in_view
                && let Some(pc) = self.measured_host_part(st, true)
                && self.blocked_view_no_stands(&pc)?
            {
                return Ok(false);
            }
            assume(Assumption::PartFieldUnderHostState);
            return Ok(true);
        }
        let Some(pc) = self.measured_host_part(st, false) else {
            return Ok(false);
        };
        if self.host_group_says_false(&pc, editable)? {
            if in_view && self.blocked_view_no_stands(&pc)? {
                return Ok(false);
            }
            let measured = matches!(pc.link, Link::None | Link::Field)
                && (match editable {
                    true => matches!(pc.props, Props::None | Props::EditableTrue | Props::EnabledExpression),
                    false => matches!(pc.props, Props::None | Props::EnabledTrue),
                } || (pc.on_matrix_host() && pc.list_part));
            if measured || self.group_over_other_link_measured(&pc, editable)? {
                assume(Assumption::PartFieldUnderHostState);
                return Ok(true);
            }
        }
        let card_part = !pc.list_part;
        // A `const(..)` link too, behind no property or the literal true, and an unlinked part behind the literal true
        // (PartUnderGroupRowState.al `KPlain_*` `PlainCCstN`, `DPlain_NoHost_*` `PlainCCst`, `Ctl_Empty_*` `CCst`,
        // `CardTrue`, corpus PR 2588; PartFilterViewNoRow.al `LT PGF Row Tests`, both literal trues on every host, and
        // its `PlainCW0` for a field link with a `filter(..)` view, corpus PR 2619).
        let measured = (matches!(pc.link, Link::None | Link::Field | Link::FieldWithView) && pc.plain())
            || pc.on_matrix_host()
            || (matches!(pc.link, Link::None | Link::Const)
                && !pc.extension
                && matches!(pc.props, Props::None | Props::EditableTrue | Props::EnabledTrue)
                && !pc.new_record
                && pc.literal_true_route_measured()
                && !(in_view && pc.view_reads_no_already()));
        if editable && card_part && record_field && measured && st.borrow().cursor == Cursor::None {
            assume(Assumption::PartFieldUnderHostState);
            return Ok(true);
        }
        Ok(false)
    }

    /// For a record field of a part in view mode under a false host group or page `Editable = false`: whether the
    /// control-property gate answers No with no rule of this module, and cannot refuse. So without a property, behind a
    /// literal true on a host with a source table, and behind an Editable expression that is true now. An Enabled
    /// expression, or one that is false, keeps this module's answer (the gate refuses some of them).
    fn blocked_view_no_stands(&mut self, pc: &PartControl) -> Result<bool, Signal> {
        Ok(match pc.props {
            Props::None => pc.host_has_source || pc.plain(),
            Props::EditableTrue | Props::EnabledTrue => pc.host_has_source,
            _ => pc.editable_expression && self.prop_bool_now(&pc.host, pc.idx, "editable", true)?,
        })
    }

    /// Past the first group arm: the links, part types and row states measured under a group that says false (no host
    /// record, no part row, the blank new line), so those rows are not read here (PartUnderGroupNeighbours.al `Lnk_*`,
    /// `LnkNS_*`, corpus PR 2513; PartUnderGroupRowState.al, corpus PR 2588), each under one group with a literal; a `filter(..)`
    /// view also under a group expression or nested groups. Which part control each host and link takes is `group_cell`. Never a host `CurrPage.Editable(false)` locked, a part an extension adds, or another link.
    fn group_over_other_link_measured(&mut self, pc: &PartControl, editable: bool) -> Result<bool, Signal> {
        let h = pc.host.borrow();
        let locked = h.editable_off;
        let opened = h.test_open_edit() || h.test_open_view();
        drop(h);
        // A `filter(..)` view (PartFilterViewNoRow.al `LT PGF View Tests`, corpus PR 2619): a Card or Document with a
        // source table, OpenEdit or OpenView, the host on a record, no property on the part control, no `sorting(..)`.
        let filter_view_cell = (pc.card_host || pc.document_host)
            && pc.host_has_source
            && opened
            && pc.props == Props::None
            && !pc.sorted_view
            && !pc.new_record
            && pc.host.borrow().cursor != Cursor::None;
        // Only the `filter(..)` view cells have a group expression or nested groups (corpus PR 2652), and no cell has these
        // links after a Page variable's `Run` without `SetRecord`.
        let run_only = pc.host.borrow().trapped_run == Some(PageRunCall::VariableRunOnly);
        let cell = if pc.filter_view {
            filter_view_cell
        } else {
            !run_only && self.one_literal_group(pc, editable)
        };
        if locked || pc.extension || !cell {
            return Ok(false);
        }
        self.group_cell(pc, editable, opened)
    }

    /// Whether the only group of the host around the part control says the asked property as a literal.
    fn one_literal_group(&self, pc: &PartControl, editable: bool) -> bool {
        let asked = if editable { "editable" } else { "enabled" };
        let engine = self.engine();
        let controls = &page_of(&engine, &pc.host).controls;
        let groups: Vec<_> = std::iter::successors(controls[pc.idx].parent, |&p| controls[p].parent)
            .filter(|&p| controls[p].kind == ir::ControlKind::Group)
            .collect();
        matches!(groups[..], [g] if matches!(controls[g].prop(asked), Some(ir::PropVal::Lit(_))))
    }

    /// The host, link and part control a cell has together under a false group; no cell crosses them otherwise.
    fn group_cell(&mut self, pc: &PartControl, editable: bool, opened: bool) -> Result<bool, Signal> {
        // The literal true of the property the read asks.
        let own_literal = pc.props
            == if editable {
                Props::EditableTrue
            } else {
                Props::EnabledTrue
            };
        let plain = pc.props == Props::None;
        let expression = match pc.props {
            Props::EnabledExpression => self.prop_bool_now(&pc.host, pc.idx, "enabled", true)?,
            Props::Other => pc.editable_expression && self.prop_bool_now(&pc.host, pc.idx, "editable", true)?,
            _ => false,
        };
        let literal = matches!(pc.props, Props::EditableTrue | Props::EnabledTrue);
        Ok(match (pc.card_host, pc.document_host, pc.host_has_source, pc.link) {
            // Every route: no property, or the read property's literal true on a const link.
            (true, _, true, Link::Const) => plain || own_literal,
            // Every route without a property; OpenEdit and OpenView with one, on a ListPart.
            (true, _, true, Link::Field) => plain || (opened && pc.list_part && literal),
            (true, _, true, Link::FieldWithView) => plain,
            (true, _, false, Link::Const) => opened && plain,
            (true, _, false, Link::None) => opened && pc.list_part && (plain || expression),
            (_, true, true, Link::Const) => opened && (plain || (editable && pc.list_part && own_literal)),
            (_, true, true, Link::Field | Link::FieldWithView) => opened && plain,
            _ => false,
        })
    }

    /// Whether a group of the host around the part control says false, now, for the property the read asks.
    fn host_group_says_false(&mut self, pc: &PartControl, editable: bool) -> Result<bool, Signal> {
        let asked = if editable { "editable" } else { "enabled" };
        let mut at = page_of(&self.engine(), &pc.host).controls[pc.idx].parent;
        while let Some(p) = at {
            let engine = self.engine();
            let group = page_of(&engine, &pc.host).controls[p].kind == ir::ControlKind::Group;
            at = page_of(&engine, &pc.host).controls[p].parent;
            drop(engine);
            if group && !self.prop_bool_now(&pc.host, p, asked, true)? {
                return Ok(true);
            }
        }
        Ok(false)
    }

    /// `Editable()` of field `read` of part `st` on a host without a source table that the test opened with OpenView: the
    /// field's own answer with the part in edit mode. `None` elsewhere.
    pub(super) fn part_reads_as_edit(&mut self, st: &St, read: usize) -> Result<Option<bool>, Signal> {
        if !self.part_reads_as_edit_applies(st, read)? || self.read_only_expression_control(st, read) {
            return Ok(None);
        }
        assume(Assumption::PartFieldUnderHostState);
        let mode = std::mem::replace(&mut st.borrow_mut().mode, PageMode::Edit);
        let answer = self.control_editable(st, read);
        st.borrow_mut().mode = mode;
        answer.map(Some)
    }

    /// Whether part `st` shows on a host without a source table whose page says `Editable = false`: every field of the
    /// part reads Editable() No, a page variable too, on a Card with or without a row. Opened with OpenView on a Card, an unlinked
    /// ListPart without a property (CardEdFalse_OpenView `Lines NYNNNN`). Opened with OpenView or OpenEdit, with no
    /// `CurrPage.Editable(false)`: on a Card an unlinked or `const(..)`-linked ListPart or CardPart without a property, an
    /// unlinked part behind the literal `Editable = true`, an unlinked ListPart behind `Enabled = true`, and an unlinked
    /// ListPart without a property that an extension adds (PartUnderGroupRowState.al `EdF_*`, corpus PR 2588); on a
    /// Document or ListPlus, on a row, an unlinked part without a property, or a ListPart behind `Editable = true`
    /// (PartUnderGroupNeighbours.al `EdFD_*`, `EdFP_*`, corpus PR 2513).
    fn sourceless_says_editable_false(&self, st: &St, read: usize) -> bool {
        let record_field = matches!(
            page_of(&self.engine(), st).controls[read].binding,
            ir::Binding::Field(_)
        );
        self.measured_host_part(st, true).is_some_and(|pc| {
            let h = pc.host.borrow();
            let locked = h.editable_off;
            let view = h.test_open_view();
            let route = view || h.test_open_edit();
            drop(h);
            let open_view_cell = view && pc.card_host && pc.list_part && pc.plain() && pc.link == Link::None;
            let card_cell = pc.card_host
                && match (pc.link, pc.props) {
                    (Link::None, Props::None) => pc.list_part || !pc.extension,
                    (Link::Const, Props::None) => !pc.extension,
                    // A ListPart on no row: its record fields only (PartEditableFlips.al).
                    (Link::None, Props::EditableTrue) => {
                        !pc.extension && (!pc.list_part || record_field || st.borrow().cursor == Cursor::Row)
                    }
                    (Link::None, Props::EnabledTrue) => pc.list_part && !pc.extension,
                    _ => false,
                };
            // A Document or ListPlus: on a row only.
            let other_cell = !pc.card_host
                && !pc.extension
                && pc.link == Link::None
                && (pc.props == Props::None || (pc.list_part && pc.props == Props::EditableTrue))
                && st.borrow().cursor == Cursor::Row;
            (open_view_cell || (route && !locked && (card_cell || other_cell)))
                && !pc.host_has_source
                && self.says_editable_false(&pc.host)
        })
    }

    /// Whether `part_reads_as_edit` answers for field `read` of part `st` (see the module header).
    pub(super) fn part_reads_as_edit_applies(&mut self, st: &St, read: usize) -> Result<bool, Signal> {
        let Some(pc) = self.measured_host_part(st, true) else {
            return Ok(false);
        };
        // An unlinked or `const(..)`-linked CardPart behind the literal true, on all three hosts
        // (PartFilterViewNoRow.al `CardNS_Match_OpenView`, `DocNS_*`, `PlusNS_*`: `UEd`, `CEn`, corpus PR 2619). Record
        // fields on a row only: on no row they keep view mode and read No, and a page variable reads its own answer.
        let binds_record = matches!(
            page_of(&self.engine(), st).controls[read].binding,
            ir::Binding::Field(_)
        );
        let literal_true_card_part = !pc.list_part
            && matches!(pc.link, Link::None | Link::Const)
            && !pc.extension
            && matches!(pc.props, Props::EditableTrue | Props::EnabledTrue)
            && !pc.host.borrow().editable_off
            && binds_record
            && st.borrow().cursor != Cursor::None;
        let on_row = st.borrow().cursor != Cursor::None;
        let part_control = literal_true_card_part || pc.reads_as_edit_whatever_its_row(binds_record, on_row);
        let applies = part_control
            && !pc.host_has_source
            && pc.host.borrow().test_open_view()
            && !self.says_editable_false(&pc.host)
            && page_of(&self.engine(), st).controls[read].kind == ir::ControlKind::Field;
        if !applies {
            return Ok(false);
        }
        Ok(!self.host_group_says_false(&pc, true)?)
    }

    /// The host of part `st` and its part control, when the cells measure them (see the module header). A host that
    /// `CurrPage.Editable(false)` locked in its OnOpenPage counts only where `locked_measured`.
    fn measured_host_part(&self, st: &St, locked_measured: bool) -> Option<PartControl> {
        let (host, idx) = st.borrow().host.clone()?;
        let host = host.upgrade()?;
        let engine = self.engine();
        let control = &page_of(&engine, &host).controls[idx];
        if control.factbox {
            return None;
        }
        let host_type = engine.object_facts[host.borrow().object as usize].page_type_lower();
        let part_type = engine.object_facts[st.borrow().object as usize].page_type_lower();
        if !matches!(host_type, "card" | "document" | "listplus") || !matches!(part_type, "listpart" | "cardpart") {
            return None;
        }
        let (link, props, extension) = (link_of(control), props_of(control), control.owner.is_some());
        let editable_expression =
            matches!(control.prop("editable"), Some(ir::PropVal::Routine(_))) && control.prop("enabled").is_none();
        let view = control.part_link.as_ref().and_then(|l| l.view.as_ref());
        let view = view.map(|v| v.to_ascii_lowercase().split_whitespace().collect::<String>());
        let filter_view = view.as_ref().is_some_and(|v| v.contains("filter("));
        let sorted_view = view.is_some_and(|v| v.contains("sorting(") || v.contains("order("));
        let (card_host, document_host, list_part) =
            (host_type == "card", host_type == "document", part_type == "listpart");
        drop(engine);
        let host_has_source = self.has_source(&host);
        let h = host.borrow();
        let route = h.test_open_edit()
            || h.test_open_view()
            || h.test_open_new()
            || (h.caught_by_trap
                && !h.modal
                && matches!(
                    h.trapped_run,
                    Some(PageRunCall::VariableAfterSetRecord | PageRunCall::VariableRunOnly)
                ));
        let locked = h.editable_off && !locked_measured;
        // No cell calls `CurrPage.Editable(..)` on the host after it opened (an action or a validate), nor on the part
        // page at all: those keep the earlier answer.
        let part = st.borrow();
        let set_by_code = h.editable_set_after_open || part.editable_off || part.editable_set_after_open;
        let new_record = !h.tree_call_set.all(|_, c| c != TestCall::Page(PageMethod::New));
        drop(part);
        let measured = h.still_as_opened() && route && !locked && !set_by_code;
        drop(h);
        (measured && (locked_measured || !self.says_editable_false(&host))).then_some(PartControl {
            host,
            idx,
            link,
            props,
            editable_expression,
            extension,
            filter_view,
            sorted_view,
            new_record,
            card_host,
            document_host,
            list_part,
            host_has_source,
        })
    }
}

/// How `control` links its part (see `Link`).
fn link_of(control: &ir::Control) -> Link {
    let Some(l) = &control.part_link else {
        return Link::None;
    };
    if l.provider.is_some() {
        return Link::Other;
    }
    let fields = l.entries.iter().all(|e| matches!(e, ir::LinkEntry::Field(..)));
    let consts = (0..l.entries.len()).all(|i| l.consts.contains(&i));
    match (l.entries.is_empty(), l.view.is_some()) {
        (true, false) => Link::None,
        (false, false) if fields => Link::Field,
        (false, true) if fields => Link::FieldWithView,
        (false, false) if consts => Link::Const,
        _ => Link::Other,
    }
}

/// What `control` says itself about Editable and Enabled (see `Props`).
fn props_of(control: &ir::Control) -> Props {
    let literal_true = |p: Option<&ir::PropVal>| matches!(p, Some(ir::PropVal::Lit(v)) if is_true(v));
    let extended = |p: Option<&ir::PropVal>| matches!(p, Some(ir::PropVal::Ext(..)));
    if extended(control.prop("editable")) || extended(control.prop("enabled")) {
        return Props::Extended;
    }
    match (control.prop("editable"), control.prop("enabled")) {
        (None, None) => Props::None,
        (ed @ Some(_), None) if literal_true(ed) => Props::EditableTrue,
        (None, en @ Some(_)) if literal_true(en) => Props::EnabledTrue,
        (None, Some(ir::PropVal::Routine(_))) => Props::EnabledExpression,
        _ => Props::Other,
    }
}
