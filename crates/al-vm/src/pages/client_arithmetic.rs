//! A Boolean control expression with a binary arithmetic operator (`al_ir::Control::client_arithmetic`), which the AL compiler
//! accepts and BC compiles on the client when the page opens, with a grammar that has none (al-runner issue 9698; open corpus pull request
//! 1706, tests/al-language/pages/controls/ControlExpressionArithmetic.al; assumption `control-expr-arithmetic`). On BC 29 a field
//! control's Visible is not evaluated and reads Yes on a Card and No in a List repeater (`client_arithmetic_visible`); an
//! Editable or Enabled, and before 29 a Visible too, fails the open with code Expression:Parse after the first row
//! (`client_arithmetic_open_error`). Every other shape, route and major keeps main's way: the page opens and the expression
//! runs as AL code; only an error out of that evaluation, where main failed, is refused (`refuse_raised_arithmetic`).
//! Entry points: `client_arithmetic_gate`, `client_arithmetic_visible`, `client_arithmetic_open_error`,
//! `refuse_raised_arithmetic`.
use super::*;
use al_builtins::assumptions::{Assumption, assume};

const PROBE: &str =
    "pages/controls/ControlExpressionArithmetic.al, open corpus pull request 1706, al-runner issue 9698";

/// Where a control with arithmetic sits, among the places the probe measured.
#[derive(Clone, Copy, PartialEq, Eq)]
enum Place {
    /// A Card: a field directly in the content area or in a plain group there, or an action of `area(Processing)`.
    Card,
    /// A field in the repeater of a List page's content area.
    ListRepeater,
}

impl Session {
    fn arithmetic_place(&self, st: &St, idx: usize) -> Option<Place> {
        let engine = self.engine();
        let page = page_of(&engine, st);
        let c = &page.controls[idx];
        // The probe's group and repeater state no property that is an expression.
        let plain = |p: usize, kind: ir::ControlKind| {
            let g = &page.controls[p];
            g.kind == kind
                && !g.fixed_or_grid
                && g.parent.is_none()
                && g.props.iter().all(|(_, v)| matches!(v, ir::PropVal::Lit(_)))
        };
        let processing = page
            .action_areas
            .iter()
            .any(|a| a.name.eq_ignore_ascii_case("processing") && a.roots.contains(&idx));
        match (
            &engine.object_facts[st.borrow().object as usize].page_type,
            &c.kind,
            c.parent,
        ) {
            (Some(al_ir::PageType::Card), ir::ControlKind::Field, None) => Some(Place::Card),
            (Some(al_ir::PageType::Card), ir::ControlKind::Field, Some(p)) if plain(p, ir::ControlKind::Group) => {
                Some(Place::Card)
            }
            (Some(al_ir::PageType::Card), ir::ControlKind::Action, _) if processing => Some(Place::Card),
            (Some(al_ir::PageType::List), ir::ControlKind::Field, Some(p)) if plain(p, ir::ControlKind::Repeater) => {
                Some(Place::ListRepeater)
            }
            _ => None,
        }
    }

    /// Before OnInit of page `st`, opened in `mode` by the test itself (`test_open`) or by AL code: whether every control
    /// expression with arithmetic on it, the route and the major are what the probe measured (`PageState::
    /// client_arithmetic_measured`). Measured: Visible, Editable and Enabled of a field control bound to a field of the source
    /// record (`arithmetic_place`) and Enabled of an action of a Card, each with the operators a cell has (`measured_ops`), on a
    /// page with no extension and no part, no control of
    /// issue 8660's rule, and not both kinds at once. A Visible that reads (29) on a Card: OpenView, OpenEdit and OpenNew of a
    /// TestPage, a Trap of `Page.Run(Id, Rec)` and a ModalPageHandler of the statement `Page.RunModal(Id, Rec)`; in a List
    /// repeater: OpenView and OpenEdit. What fails the open (an Editable or Enabled; a Visible before 29, on a Card only):
    /// OpenEdit; on a Card an Editable or Visible of a field also OpenView, OpenNew and a Trap of `Page.Run(Id, Rec)`. The page
    /// triggers are OnInit only, or for a Card logged as page 82052 (an Editable, OpenEdit) or 82053 (a Visible, OpenView) also
    /// OnOpenPage, OnAfterGetRecord, OnAfterGetCurrRecord and OnClosePage. Any other page keeps main's way: it opens and its
    /// expressions run as AL code (`refuse_raised_arithmetic` refuses where that raises, where main fails).
    pub(super) fn client_arithmetic_gate(&self, st: &St, mode: PageMode, test_open: bool) {
        let measured = self.client_arithmetic_measured(st, mode, test_open);
        let mut s = st.borrow_mut();
        s.client_arithmetic_measured = measured;
        s.client_arithmetic_answered = false;
    }

    fn client_arithmetic_measured(&self, st: &St, mode: PageMode, test_open: bool) -> bool {
        let engine = self.engine();
        let page = page_of(&engine, st);
        let with: Vec<usize> = (0..page.controls.len())
            .filter(|&i| !page.controls[i].client_arithmetic.is_empty())
            .collect();
        let Some(visible_reads) = al_version::control_expr_arithmetic_visible_reads(self.engine.target.as_ref()) else {
            return false;
        };
        if with.is_empty() || !page.extensions.is_empty() {
            return false;
        }
        let (mut raises, mut editable_fields_only, mut visible_only) = (false, true, true);
        for &i in &with {
            let c = &page.controls[i];
            let field = c.kind == ir::ControlKind::Field && matches!(c.binding, ir::Binding::Field(_));
            let action = c.kind == ir::ControlKind::Action;
            let place = self.arithmetic_place(st, i);
            for entry in &c.client_arithmetic {
                let prop = &entry.prop;
                let cells = match place {
                    Some(place) if field || action => measured_ops(prop, place, field),
                    _ => &[],
                };
                if !entry.plain || c.owner.is_some() || !entry.ops.iter().all(|op| cells.contains(op)) {
                    return false;
                }
                // Before 29 a Visible fails the open as an Editable does (the `#else` of the `_From29` cells).
                raises |= prop != "visible" || !visible_reads;
                editable_fields_only &= prop == "visible" || prop == "editable" && field;
                visible_only &= prop == "visible";
            }
        }
        let card = engine.object_facts[st.borrow().object as usize].page_type == Some(al_ir::PageType::Card);
        let s = st.borrow();
        let trapped = s.caught_by_trap && s.trapped_run == Some(super::page_run_close::PageRunCall::StaticWithRecord);
        let modal = s.modal
            && s.modal_run == ModalRun::Static
            && s.static_run_record_only
            && !s.lookup
            && s.lookup_kind != LookupKind::StaticRunModal
            && !s.lookup_page_from_table;
        let route = match (card, raises) {
            (true, false) => test_open || trapped || modal,
            (false, false) => test_open && matches!(mode, PageMode::View | PageMode::Edit),
            (true, true) => test_open && mode == PageMode::Edit || editable_fields_only && (test_open || trapped),
            (false, true) => test_open && (mode == PageMode::Edit || visible_only && mode == PageMode::View),
        };
        // Which page triggers run is measured with a Card's own triggers logged: an Editable that fails OpenEdit (page 82052,
        // OnInit to OnAfterGetCurrRecord), a Visible after OpenView (page 82053: on 29 every trigger as usual, before 29 the
        // open fails after OnOpenPage). Every other cell's page has OnInit only, no part, and no control of al-runner issue
        // 8660's rule (`visible_row_field`), whose error would compete before 29. Both kinds on one page are not measured, nor
        // a List before 29 (its cells stood on a row; the open fails before any row is read).
        let any_visible = with.iter().any(|&i| arithmetic_on(&page.controls[i], "visible"));
        let logged = card
            && test_open
            && mode
                == if raises && !any_visible {
                    PageMode::Edit
                } else {
                    PageMode::View
                };
        let allowed: &[&str] = if logged {
            &[
                "oninit",
                "onopenpage",
                "onaftergetrecord",
                "onaftergetcurrrecord",
                "onclosepage",
            ]
        } else {
            &["oninit"]
        };
        route
            && !(any_visible && !visible_only)
            && !(any_visible && !visible_reads && !card)
            && page.triggers.iter().all(|(t, _)| allowed.contains(&t.as_str()))
            && !page
                .controls
                .iter()
                .any(|c| c.kind == ir::ControlKind::Part || c.visible_row_field.is_some())
    }

    /// The Visible a TestPage reads for control `idx` when its own Visible has arithmetic on a measured page: on 29 Yes on a
    /// Card whatever the expression's value (ControlExpressionArithmetic.al VisibleDivZero_CardGroup_OpenView_ReadsYesFrom29,
    /// VisibleDivFalse_Card_OpenView_ReadsYesFrom29 and the other `_Card_` cells), No in a List repeater
    /// (VisibleDivTrue_ListRepeater_OpenView_ReadsNoFrom29). Before 29 the open fails here, after OnOpenPage and before the
    /// first row (their `#else`, VisibleDivZero_CardLogged_OpenView, also on an empty table, VisibleDivZero_CardGroupNoRow_
    /// OpenView), with the error of `parse_error`. `None` without arithmetic, or on a page that keeps main's way.
    pub(super) fn client_arithmetic_visible(&self, st: &St, idx: usize) -> Result<Option<bool>, Signal> {
        let engine = self.engine();
        if !arithmetic_on(&page_of(&engine, st).controls[idx], "visible") || !st.borrow().client_arithmetic_measured {
            return Ok(None);
        }
        if al_version::control_expr_arithmetic_visible_reads(self.engine.target.as_ref()) != Some(true) {
            assume(Assumption::ControlExprArithmetic);
            return Err(parse_error());
        }
        st.borrow_mut().client_arithmetic_answered = true;
        Ok(Some(self.arithmetic_place(st, idx) == Some(Place::Card)))
    }

    /// After the first row's OnAfterGetCurrRecord, on a measured page: an Editable or Enabled with arithmetic fails the open
    /// with code Expression:Parse, before OnClosePage would run (ControlExpressionArithmetic.al
    /// EditableDivTrue_CardLogged_OpenEdit_RaisesAfterFirstRowTriggers; EditableDivZero_Card_OpenEdit_RaisesParseError and the
    /// other `_RaisesParseError` cells), and the assumption marks the measured answers. Every cell stood on its one row, a new
    /// one for OpenNew; only a Card's Visible was also opened by OpenView on an empty table
    /// (VisibleDivZero_CardGroupNoRow_OpenView_ReadsYesFrom29). A page that opens on no row otherwise goes back to main's way:
    /// the Visible frozen at the open is evaluated as main does, and nothing raises.
    pub(super) fn client_arithmetic_open_error(&mut self, st: &St) -> Result<(), Signal> {
        if !st.borrow().client_arithmetic_measured {
            return Ok(());
        }
        let (settled, raises) = self.arithmetic_open_settled(st, false);
        if !settled {
            return self.arithmetic_back_to_main(st);
        }
        assume(Assumption::ControlExprArithmetic);
        if raises {
            return Err(parse_error());
        }
        Ok(())
    }

    /// The error of an open of a measured page that failed after its Visible was frozen with the measured answer, before
    /// `client_arithmetic_open_error` (a trigger of the first row raised, or the row read failed): main evaluated that Visible
    /// at the freeze, so the result rests on the assumption. Where the answer is measured (on a row; a Card's Visible by
    /// OpenView, on a row or on none, the only measured shape whose page triggers run after the freeze) the assumption is
    /// marked and `e` stands. Elsewhere the page goes back to main's way: the Visible is evaluated as main does, an error out
    /// of it is refused (main failed there first), and otherwise `e` stands.
    pub(super) fn client_arithmetic_failed_open(&mut self, st: &St, e: Signal) -> Signal {
        let answered = {
            let s = st.borrow();
            s.client_arithmetic_measured && s.client_arithmetic_answered
        };
        if !answered || matches!(e, Signal::Unsupported(_)) {
            return e;
        }
        if self.arithmetic_open_settled(st, true).0 {
            assume(Assumption::ControlExprArithmetic);
            return e;
        }
        match self.arithmetic_back_to_main(st) {
            Err(refused @ Signal::Unsupported(_)) => refused,
            _ => e,
        }
    }

    /// Whether the open of measured page `st` stands where the cells did, and whether its expressions fail the open (an
    /// Editable or Enabled). Every cell stood on its one row, a new one for OpenNew; only a Card's Visible was also opened by
    /// OpenView on an empty table (VisibleDivZero_CardGroupNoRow_OpenView_ReadsYesFrom29). `failed`: the open failed before
    /// it settled, so a Card's Visible by OpenView counts whatever the cursor.
    fn arithmetic_open_settled(&self, st: &St, failed: bool) -> (bool, bool) {
        let engine = self.engine();
        let page = page_of(&engine, st);
        let raises = page
            .controls
            .iter()
            .any(|c| c.client_arithmetic.iter().any(|e| e.prop != "visible"));
        let card = engine.object_facts[st.borrow().object as usize].page_type == Some(al_ir::PageType::Card);
        let s = st.borrow();
        let on_row = if s.mode == PageMode::New {
            s.draft
        } else {
            s.cursor == Cursor::Row && !s.draft
        };
        let card_view = !raises && card && s.mode == PageMode::View && (failed || s.cursor == Cursor::None);
        (on_row || card_view, raises)
    }

    /// A measured page that opened where no cell stood goes back to main's way: the Visible frozen at the open with the
    /// measured answer is evaluated as main does (an error out of it is refused, `refuse_raised_arithmetic`).
    fn arithmetic_back_to_main(&mut self, st: &St) -> Result<(), Signal> {
        st.borrow_mut().client_arithmetic_measured = false;
        let engine = self.engine();
        let page = page_of(&engine, st);
        for i in 0..page.controls.len() {
            if arithmetic_on(&page.controls[i], "visible") {
                let v = self.prop_bool_now(st, i, "visible", true)?;
                if let Some(f) = st.borrow_mut().frozen_visible.get_mut(i) {
                    *f = v;
                }
            }
        }
        Ok(())
    }

    /// `r`, the value of property value `v` of control `idx`: an error out of a control expression with arithmetic that runs
    /// as AL code (a page `client_arithmetic_gate` did not measure) is refused, since BC does not evaluate the expression
    /// that way; main failed there. Any other result is `r`.
    pub(super) fn refuse_raised_arithmetic(
        &self,
        st: &St,
        idx: usize,
        v: &ir::PropVal,
        r: Result<Option<Value>, Signal>,
    ) -> Result<Option<Value>, Signal> {
        if !matches!(r, Err(Signal::Error(_))) {
            return r;
        }
        let engine = self.engine();
        let c = &page_of(&engine, st).controls[idx];
        match c.props.iter().find(|(_, pv)| pv == v) {
            Some((name, _)) if arithmetic_on(c, name) => unsupported(format!(
                "an error out of the control expression with a binary arithmetic operator in property {name} of control {}, \
                 which BC compiles on the client when the page opens and does not run as AL code; this shape keeps main's way, \
                 and what BC does where that raises is not measured ({PROBE})",
                c.name
            )),
            _ => r,
        }
    }
}

/// The binary operators corpus pull request 1706 has a cell for, for property `prop` of a field (`field`) or an action at
/// `place` (the "Not measured" line of its header); any other operator keeps main's way. A field on a Card: Visible and
/// Editable with every operator (VisibleDivTrue_Card_OpenView_ReadsYesFrom29, VisibleSlashZero_, VisibleModFalse_,
/// VisibleTimesFalse_, VisiblePlusFalse_, VisibleMinusFalse_Card_OpenView_ReadsYesFrom29; EditableDivZero_, EditableSlashZero_,
/// EditableModTrue_, EditableTimesTrue_, EditablePlusTrue_, EditableMinusTrue_Card_OpenEdit_RaisesParseError), Enabled with
/// div, * and + (EnabledDivZero_, EnabledTimesTrue_, EnabledPlusTrue_Card_OpenEdit_RaisesParseError). A field in a List
/// repeater: Visible with div and + (VisibleDivTrue_, VisiblePlusTrue_ListRepeater_OpenView_ReadsNoFrom29), Editable with div
/// (EditableDivTrue_ListRepeater_OpenEdit_RaisesParseError), Enabled with + (EnabledPlusTrue_ListRepeater_OpenEdit_
/// RaisesParseError). An action of a Card: Enabled with + (EnabledActionPlus_Card_OpenEdit_RaisesParseError).
fn measured_ops(prop: &str, place: Place, field: bool) -> &'static [ir::ArithOp] {
    use ir::ArithOp::{Div, Minus, Mod, Plus, Slash, Times};
    match (prop, place, field) {
        ("visible" | "editable", Place::Card, true) => &[Div, Mod, Times, Slash, Plus, Minus],
        ("enabled", Place::Card, true) => &[Div, Times, Plus],
        ("enabled", Place::Card, false) => &[Plus],
        ("visible", Place::ListRepeater, true) => &[Div, Plus],
        ("editable", Place::ListRepeater, true) => &[Div],
        ("enabled", Place::ListRepeater, true) => &[Plus],
        _ => &[],
    }
}

/// Whether property `prop` of control `c` is a control expression with a binary arithmetic operator.
fn arithmetic_on(c: &ir::Control, prop: &str) -> bool {
    c.client_arithmetic.iter().any(|e| e.prop == prop)
}

/// The error of an open the client compile fails: code Expression:Parse. BC's text quotes the expression as its client
/// rewrites it, by a rule no cell pins, so `GetLastErrorText` refuses.
fn parse_error() -> Signal {
    Signal::Error(Box::new(al_builtins::native::unpinned_text_error(
        "Expression:Parse",
        "control-expr-arithmetic",
    )))
}
