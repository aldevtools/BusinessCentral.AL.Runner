//! Editable() of a field of a part whose host Card says `Editable = false`: it reads No, whatever binds it (al-runner
//! issue 10726). Entry: `read_only_host_part_field`, asked by `part_field_editable` (`factbox_part_editable.rs`) after
//! `factbox_field_editable` and before `part_field_gate`.
//!
//! Probe corpus PR 2204 (merged on corpus master as c2be727, not in the pin yet),
//! tests/al-language/pages/parts/ReadOnlyHostPartCells.al, codeunit 80792 "LT RHP Tests" (assumption
//! `read-only-host-controls`), and corpus PR 2144 `OpenEdit_ReadOnlyCardHost_PartCells`,
//! `OpenView_ReadOnlyCardHost_PartCells`, and corpus PR 2513 round 3 (merged, the same file: `*Ro`, `*RoSrc`, al-runner
//! issue 11094) for the further routes and host states. Every major of the corpus CI agrees in every cell. The deciding fact is the host
//! Card's own `Editable = false`: every field of each part reads No under it. Served are only the facts the cells measured,
//! each by equality; every other shape takes main's path (`part_field_gate`, `control_editable`):
//! - the binding: a field of Rec, a page variable, an element of a page array of a type PR 2144 measured (`Qty`, `Plain`,
//!   `PlainOwnOn`, `Cell1` in every `*Ro*` test);
//! - the host: a Card that is no part, not in lookup mode, without a source table (`*_RoHost*`) or over a table
//!   (`*_RoSrcHost`), with no page property but Caption (corpus PR 2735 `Ro_*_OpenView`), PageType, SourceTable, Editable,
//!   ApplicationArea and UsageCategory;
//! - the route (`host_route_measured`): the test's OpenEdit or OpenView (`OpenEdit_RoHost`, `OpenView_RoHost`), its
//!   OpenNew over a table (`OpenNew_RoSrcHost`), TestPage.Trap with the static `Page.Run(Id)` (`PageRun_RoHost`), the
//!   static `Page.RunModal(Id)` with a handler (`RunModal_RoHost`), still as opened; `Page.Run` or a Page variable's
//!   `Run` answered by a PageHandler (`PageHandlerRo*`, `VarRunHandlerRo*`), a Page variable's `Run` caught by a Trap,
//!   also after SetRecord, and `Page.Run` with a record (`VarRunTrapRo*`, `SetRecordRunTrapRoSrc`,
//!   `RunRecordTrapRoSrc`), its `RunModal` with a handler (`VarRunModalRo*`), and OpenEdit then the View action
//!   (`ViewActionRo*`);
//! - the host's record (`host_record_measured`): a host over a table stands on a row (OpenNew: its new record), or was
//!   opened with OpenEdit or OpenView and shows none, also after a filter that leaves no row (`NoRowRoSrc`,
//!   `BareSrc_OpenView_NoRow`, `Two_*_FilterNone`); the test's calls on it are
//!   reads of the page and its controls, the View action, and after OpenEdit or OpenView `Next`, `Last`, `GoToKey` and a
//!   filter, also on a host that shows no row and a move that fails (`HostReadsRo*`, `NextRoSrc`, `GoToKeyRoSrc`,
//!   `FilteredRoSrc`, `BareSrc_Open*`, `Two_*`); `First`, `Previous` and `GoToRecord` only over a table from a row
//!   (`Two_*_Host*`); without a source table `Next` and `Last` (`Bare_*_Host*`), `GoToKey` and a filter only after
//!   OpenEdit (main's answer, no cell);
//! - the part: a ListPart or a CardPart that is not in lookup mode (`Cells`, `CardCells`), also one that says
//!   `Editable = true` or `Editable = false` (`EdCells`, `RoCells`), with no page property but Caption, PageType, SourceTable,
//!   InsertAllowed, ModifyAllowed, DeleteAllowed, Editable, ApplicationArea and UsageCategory. InsertAllowed,
//!   ModifyAllowed and DeleteAllowed change nothing: absent or set (corpus PR 2759, al-runner issue 11681, same file,
//!   `Bare*`, `Two*`, `NoMod_*`);
//! - the part control (`PART_CONTROL_PROPS`): no property, `Editable = true` (`CellsEdOn`), ApplicationArea All, a
//!   Caption, `UpdatePropagation = Both`, a SubPageLink, Visible, Enabled and Editable from a variable that is true,
//!   `Enabled = false` (`*_RoPropHost`: `AaCells`, `CapCells`, `UpdCells`, `Linked`, `VisCells`, `EnVarCells`,
//!   `EdVarCells`, `EnOffCells`); directly in a content area, in a group with no property
//!   (`GrpCells`) or in `area(FactBoxes)` (`FbCells`);
//! - the field control (`FIELD_CONTROL_PROPS`, the `Props` part): no property, `Editable = true`, `Enabled = false`,
//!   Editable, Enabled and Visible from a variable that is true, a ToolTip, a Caption, ApplicationArea All; in a repeater
//!   or group with no property;
//! - page code (`editable_code_measured`): no `CurrPage.Editable` assignment in host or part, or `CurrPage.Editable(true)`
//!   once in OnOpenPage of the part (`CodeCells`) or of the host (`*_RoCodeHost`);
//! - the part's rows: any row or an empty table. Its row is not a deciding fact: the first, the second after Next()
//!   (`OpenEdit_RoHost_PartNext`) and an empty table (`*_RoHost_Empty`) read the same.
//!
//! A host made read-only another way is not this rule: OnOpenPage's `CurrPage.Editable(false)` leaves the part's page
//! variables Yes (`OpenEdit_LockedHost`), and so does the test's OpenView (`OpenView_Host`, `OpenView_SrcHost`).
//!
//! A part control that says the literal `Editable = false` is `part_field_gate`'s, which answers it on its pin
//! (corpus:"LT PnG Part Rows"/ReadOnlyPartSetValue `ro-descr-editable`), so the pass stays clean.
//!
//! Not served (main's path), as no cell measures them under a read-only host: the Edit action, the View action after
//! another open, a host on no row or moved by another route, a Document or ListPlus host (measured only
//! over a table, by OpenEdit and OpenView, with a linked part: `*_RoDocHost`, `*_RoPlusHost`), a part of a part, a page
//! extension of host or part, a control bound to another expression, any other property or value of the pages, the part
//! control, the field control or a group around them (a literal Visible, a property expression that is false, a
//! SubPageView, a Provider), and `CurrPage.Editable` assigned in OnInit, in a part's OnInit, twice, to false in the part's
//! OnOpenPage, or after the open (a row trigger, an action).

use super::page_run_close::PageRunCall;
use super::pinned_shape::TestCall;
use super::state::ModalRun;
use super::*;
use al_builtins::assumptions::{Assumption, assume};
use al_builtins::page_op::PageMethod;

/// A property value a cell measured: any literal, one literal (case ignored), or an expression that comes out true.
#[derive(Clone, Copy)]
enum Measured {
    AnyLit,
    Lit(&'static str),
    ExprTrue,
}

/// The part control's properties the cells measured, by name (the part control's `Editable = true` is `CellsEdOn`).
const PART_CONTROL_PROPS: &[(&str, Measured)] = &[
    ("applicationarea", Measured::Lit("all")),
    ("caption", Measured::AnyLit),
    ("updatepropagation", Measured::Lit("both")),
    ("subpagelink", Measured::AnyLit),
    ("visible", Measured::ExprTrue),
    ("enabled", Measured::Lit("false")),
    ("enabled", Measured::ExprTrue),
    ("editable", Measured::Lit("true")),
    ("editable", Measured::ExprTrue),
];

/// The field control's properties the cells measured, by name (`PlainOwnOn` and the `Props` part's fields).
const FIELD_CONTROL_PROPS: &[(&str, Measured)] = &[
    ("applicationarea", Measured::Lit("all")),
    ("caption", Measured::AnyLit),
    ("tooltip", Measured::AnyLit),
    ("visible", Measured::ExprTrue),
    ("enabled", Measured::Lit("false")),
    ("enabled", Measured::ExprTrue),
    ("editable", Measured::Lit("true")),
    ("editable", Measured::ExprTrue),
];

/// The host Card's page properties the cells had (None: any value).
const HOST_PAGE_PROPS: &[(&str, Option<&str>)] = &[
    ("caption", None),
    ("pagetype", None),
    ("sourcetable", None),
    ("editable", None),
    ("applicationarea", None),
    ("usagecategory", None),
];

/// The part page's properties the cells had (None: any value).
const PART_PAGE_PROPS: &[(&str, Option<&str>)] = &[
    ("caption", None),
    ("pagetype", None),
    ("sourcetable", None),
    ("insertallowed", None),
    ("modifyallowed", None),
    ("deleteallowed", None),
    ("editable", None),
    ("applicationarea", None),
    ("usagecategory", None),
];

impl Session {
    /// Whether control `idx` of part `st` reads Editable() No because the part's host Card says `Editable = false`, in a
    /// shape the cells measured (see the module header).
    pub(super) fn read_only_host_part_field(&mut self, st: &St, idx: usize) -> Result<bool, Signal> {
        let Some((host, part)) = st
            .borrow()
            .host
            .as_ref()
            .and_then(|(h, p)| h.upgrade().map(|h| (h, *p)))
        else {
            return Ok(false);
        };
        if !self.says_editable_false(&host)
            || !self.host_record_measured(&host)
            || !self.read_only_host_part_shape(&host, part, st, idx)
        {
            return Ok(false);
        }
        // A field of Rec or a page variable, or an element of a page array of a type probe corpus PR 2144 measured as its
        // plain-variable twin (`array_element_of_measured_type`; `Cell1` here is an element of an array of Decimal).
        let plain = matches!(
            page_of(&self.engine(), st).controls[idx].binding,
            ir::Binding::Field(_) | ir::Binding::Var(_)
        );
        if !plain && self.array_element_of_measured_type(st, idx) != Some(true) {
            return Ok(false);
        }
        if !self.control_props_measured(&host, part, PART_CONTROL_PROPS)?
            || !self.control_props_measured(st, idx, FIELD_CONTROL_PROPS)?
        {
            return Ok(false);
        }
        assume(Assumption::ReadOnlyHostControls);
        Ok(true)
    }

    /// The host, part and control facts the cells hold fixed: a field control of a ListPart or a CardPart that is not in
    /// lookup mode, shown by a Card that is no part and not in lookup mode; the page properties of both as the cells had
    /// them; `CurrPage.Editable` assigned only as measured; no page extension of either (so no control one adds).
    fn read_only_host_part_shape(&self, host: &St, part: usize, st: &St, idx: usize) -> bool {
        let engine = self.engine();
        let part_control = &page_of(&engine, host).controls[part];
        let control = &page_of(&engine, st).controls[idx];
        let facts = &engine.object_facts;
        let (h, s) = (host.borrow(), st.borrow());
        let link_measured = part_control.part_link.as_ref().is_none_or(|l| {
            l.view.is_none() && l.provider.is_none() && l.entries.iter().all(|e| matches!(e, ir::LinkEntry::Field(..)))
        });
        control.kind == ir::ControlKind::Field
            && link_measured
            && h.host.is_none()
            && host_route_measured(&h)
            && !s.lookup
            && facts[h.object as usize].page_type_lower() == "card"
            && matches!(facts[s.object as usize].page_type_lower(), "listpart" | "cardpart")
            && editable_code_measured(&h)
            && editable_code_measured(&s)
            && page_props_measured(&engine, h.object as usize, HOST_PAGE_PROPS)
            && page_props_measured(&engine, s.object as usize, PART_PAGE_PROPS)
            && !self.page_extended(h.object as usize)
            && !self.page_extended(s.object as usize)
    }

    /// The host stands as the cells had it: a host over a table on a row (the test's OpenNew: its new record; its
    /// OpenEdit or OpenView: also on no row). The test's calls on it are reads of the page and its controls and, after its
    /// OpenEdit or OpenView, the moves and the filter of the module header.
    fn host_record_measured(&self, host: &St) -> bool {
        let over_table = self.has_source(host);
        let h = host.borrow();
        // `tree_call_set` never fills up: a count of calls is no shape.
        let calls = &h.tree_call_set;
        let moved = calls.page_any(moves_host);
        // Still as opened: after the View action `test_open_view` is true too, and no cell moves such a host.
        let opened = h.still_as_opened() && (h.test_open_edit() || h.test_open_view());
        let on_row = over_table && (h.test_open_new() || h.cursor == Cursor::Row);
        let stands = !over_table || on_row || opened;
        stands
            && (!moved || opened)
            // `First`, `Previous` and `GoToRecord` are measured only over a table, on a row (`Two_*_Host*`).
            && (on_row || !calls.page_any(steps_from_row))
            // Without a source table `GoToKey` and a filter are main's: after OpenEdit only.
            && (over_table || h.test_open_edit() || !calls.page_any(finds_row))
            && calls.all(|part, c| {
                part.is_some()
                    || moves_host(&c)
                    || takes_view_action(&c)
                    || matches!(
                        c,
                        TestCall::Read
                            | TestCall::Page(PageMethod::Value | PageMethod::Editable | PageMethod::Filter)
                            | TestCall::Other(
                                PageMethod::Value
                                    | PageMethod::Editable
                                    | PageMethod::Visible
                                    | PageMethod::Enabled
                                    | PageMethod::Caption
                            )
                    )
            })
            // The one action the cells invoke is the built-in View, which switches the mode.
            && (!calls.page_any(takes_view_action)
                || h.switched_from_edit_to_view() && !calls.control_invoked())
            && (!h.test_open_new() || over_table)
    }

    /// Control `idx` of page `st` has only the properties `measured` lists, each with a measured value, and every group or
    /// repeater around it has none.
    fn control_props_measured(&mut self, st: &St, idx: usize, measured: &[(&str, Measured)]) -> Result<bool, Signal> {
        let exprs: Vec<String> = {
            let engine = self.engine();
            let controls = &page_of(&engine, st).controls;
            let mut parent = controls[idx].parent;
            while let Some(p) = parent {
                if !controls[p].props.is_empty()
                    || !matches!(controls[p].kind, ir::ControlKind::Group | ir::ControlKind::Repeater)
                {
                    return Ok(false);
                }
                parent = controls[p].parent;
            }
            let mut exprs = Vec::new();
            for (name, value) in &controls[idx].props {
                let mut kinds = measured.iter().filter(|(n, _)| n == name).map(|(_, m)| *m);
                let ok = match value {
                    ir::PropVal::Lit(v) => {
                        let v = v.trim().trim_matches('\'');
                        kinds.any(|m| match m {
                            Measured::AnyLit => true,
                            Measured::Lit(want) => v.eq_ignore_ascii_case(want),
                            Measured::ExprTrue => false,
                        })
                    }
                    _ => {
                        exprs.push(name.clone());
                        kinds.any(|m| matches!(m, Measured::ExprTrue))
                    }
                };
                if !ok {
                    return Ok(false);
                }
            }
            exprs
        };
        // An expression the cells measured only as true: one that comes out false is not measured.
        for name in exprs {
            if !self.prop_bool_now(st, idx, &name, true)? {
                return Ok(false);
            }
        }
        Ok(true)
    }
}

/// A call of the test that takes the built-in View action: `TestPage.View()` and its `Invoke`.
fn takes_view_action(c: &TestCall) -> bool {
    matches!(
        c,
        TestCall::Page(PageMethod::View) | TestCall::Other(PageMethod::Invoke)
    )
}

/// A move the cells make only from a row.
fn steps_from_row(call: &TestCall) -> bool {
    matches!(
        call,
        TestCall::Page(PageMethod::First | PageMethod::Previous | PageMethod::GoToRecord)
    )
}

/// A move that looks for a row by its values.
fn finds_row(call: &TestCall) -> bool {
    matches!(
        call,
        TestCall::Page(PageMethod::GoToKey) | TestCall::Other(PageMethod::SetFilter)
    )
}

/// A call of the test that moves the host's row, as the cells have them.
fn moves_host(c: &TestCall) -> bool {
    matches!(
        c,
        TestCall::Page(PageMethod::Next | PageMethod::Last | PageMethod::GoToKey)
            | TestCall::Other(PageMethod::SetFilter)
    ) || steps_from_row(c)
}

/// The host is open on a route a cell has (see the module header): the test's own open, still as opened or switched
/// from OpenEdit to view by the View action (`ViewActionRo`); AL's run caught by a Trap; AL's run answered by a handler.
/// None of them in lookup mode.
fn host_route_measured(h: &PageState) -> bool {
    use PageRunCall::{StaticWithRecord, StaticWithoutRecord, VariableAfterSetRecord, VariableRunOnly};
    let test_open = h.still_as_opened() && (h.test_open_edit() || h.test_open_view() || h.test_open_new());
    let trapped = h.still_as_opened()
        && h.caught_by_trap
        && !h.modal
        && matches!(
            h.trapped_run,
            Some(StaticWithoutRecord | StaticWithRecord | VariableRunOnly | VariableAfterSetRecord)
        );
    // `Page.Run` and a Page variable's `Run` answered by a PageHandler, and both `RunModal`s with a ModalPageHandler.
    let handled = h.still_as_opened()
        && !h.caught_by_trap
        && !h.static_run_record
        && match h.page_run.as_ref() {
            // A non-modal run keeps its `PageRun` while the PageHandler reads.
            Some(run) => !h.modal && matches!(run.call(), StaticWithoutRecord | VariableRunOnly),
            None => {
                h.modal
                    && match h.modal_run {
                        ModalRun::Static => true,
                        ModalRun::Variable => h.code_calls.as_slice() == [PageMethod::RunModal],
                        ModalRun::Other => false,
                    }
            }
        };
    test_open || trapped || handled || h.switched_from_edit_to_view()
}

/// Page code assigned `CurrPage.Editable` only as the cells measured: never, or once, to true, in OnOpenPage (`CodeCells`,
/// `*_RoCodeHost`). An assignment in OnInit (a part's OnInit runs before the part opens and leaves `editable_preset`), a
/// second one, one to false and one after the open are not measured under a read-only host.
fn editable_code_measured(s: &PageState) -> bool {
    s.editable_preset.is_none()
        && !s.editable_set_after_open
        && matches!(s.open_editable, OpenEditable::Unset | OpenEditable::InOpenPage(true))
}

/// Page `object` has only the page properties `measured` lists, each with a measured value (case ignored).
fn page_props_measured(engine: &Engine, object: usize, measured: &[(&str, Option<&str>)]) -> bool {
    engine.program.objects[object].properties.iter().all(|(k, v)| {
        measured
            .iter()
            .any(|(name, want)| k.eq_ignore_ascii_case(name) && want.is_none_or(|w| v.trim().eq_ignore_ascii_case(w)))
    })
}
