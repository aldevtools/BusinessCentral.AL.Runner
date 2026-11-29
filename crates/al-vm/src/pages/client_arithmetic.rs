//! A Boolean control expression with a binary arithmetic operator (`al_ir::Control::client_arithmetic`), which the AL compiler
//! accepts and BC fails to compile on the client when the page opens (al-runner issues 9694 and 9695; open corpus pull request
//! 1706, tests/al-language/pages/controls/ControlExpressionArithmetic.al; assumption `control-expr-arithmetic`). On BC 29 a field
//! control's Visible is not evaluated and reads Yes on a Card and No in a List repeater (`client_arithmetic_visible`); an
//! Editable or Enabled, and before 29 a Visible too, fails the open with code Expression:Parse after the first row
//! (`client_arithmetic_open_error`). Every shape, route and major the probe did not measure is refused before OnInit
//! (`client_arithmetic_gate`).
//! Entry points: `client_arithmetic_gate`, `client_arithmetic_visible`, `client_arithmetic_open_error`.
use super::*;
use al_builtins::assumptions::{Assumption, assume};

const PROBE: &str =
    "pages/controls/ControlExpressionArithmetic.al, open corpus pull request 1706, al-runner issues 9694 and 9695";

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

    /// Before OnInit of page `st`, opened in `mode` by the test itself (`test_open`) or by AL code: refuses a page with a control
    /// expression with arithmetic unless every such expression, the route and the major are what the probe measured, and marks
    /// the assumption then. Measured: Visible, Editable and Enabled of a field control bound to a field of the source record
    /// (`arithmetic_place`) and Enabled of an action of a Card, on a page with no extension and no part, no control of issue
    /// 8660's rule, and not both kinds at once. A Visible that reads (29) on a Card: OpenView, OpenEdit and OpenNew of a
    /// TestPage, a Trap of `Page.Run(Id, Rec)` and a ModalPageHandler of the statement `Page.RunModal(Id, Rec)`; in a List
    /// repeater: OpenView and OpenEdit. What fails the open (an Editable or Enabled; a Visible before 29, on a Card only):
    /// OpenEdit; on a Card an Editable or Visible of a field also OpenView, OpenNew and a Trap of `Page.Run(Id, Rec)`. The page
    /// triggers are OnInit only, or for a Card logged as page 82052 (an Editable, OpenEdit) or 82053 (a Visible, OpenView) also
    /// OnOpenPage, OnAfterGetRecord, OnAfterGetCurrRecord and OnClosePage.
    pub(super) fn client_arithmetic_gate(&self, st: &St, mode: PageMode, test_open: bool) -> Result<(), Signal> {
        let engine = self.engine();
        let page = page_of(&engine, st);
        let with: Vec<usize> = (0..page.controls.len())
            .filter(|&i| !page.controls[i].client_arithmetic.is_empty())
            .collect();
        if with.is_empty() {
            return Ok(());
        }
        let refuse = |what: String| {
            unsupported(format!(
                "a control expression with a binary arithmetic operator {what}, which the probe did not measure ({PROBE})"
            ))
        };
        let Some(visible_reads) = al_version::control_expr_arithmetic_visible_reads(self.engine.target.as_ref()) else {
            return refuse("on this BC version".into());
        };
        if !page.extensions.is_empty() {
            return refuse("on a page with an extension".into());
        }
        let (mut raises, mut editable_fields_only, mut visible_only) = (false, true, true);
        for &i in &with {
            let c = &page.controls[i];
            let field = c.kind == ir::ControlKind::Field && matches!(c.binding, ir::Binding::Field(_));
            let place = self.arithmetic_place(st, i);
            for prop in &c.client_arithmetic {
                let measured = match prop.as_str() {
                    "visible" | "editable" => field && place.is_some(),
                    "enabled" => (field || c.kind == ir::ControlKind::Action) && place.is_some(),
                    _ => false,
                };
                if !measured {
                    return refuse(format!("in property {prop} of control {}", c.name));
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
        if !route {
            return refuse("on a page opened this way".into());
        }
        // Which page triggers run is measured with a Card's own triggers logged: an Editable that fails OpenEdit (page 82052,
        // OnInit to OnAfterGetCurrRecord), a Visible after OpenView (page 82053: on 29 every trigger as usual, before 29 the
        // open fails after OnOpenPage). Every other cell's page has OnInit only, no part, and no control of al-runner issue
        // 8660's rule (`visible_row_field`), whose error would compete before 29. Both kinds on one page are not measured.
        let any_visible = with
            .iter()
            .any(|&i| page.controls[i].client_arithmetic.iter().any(|p| p == "visible"));
        if any_visible && !visible_only {
            return refuse("in Visible and in Editable or Enabled on one page".into());
        }
        if any_visible && !visible_reads && !card {
            // The List cells stood on a row; before 29 the open fails before any row is read, so an empty view is not told
            // apart.
            return refuse("in a List repeater before 29".into());
        }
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
        if !page.triggers.iter().all(|(t, _)| allowed.contains(&t.as_str())) {
            return refuse("on a page with other triggers".into());
        }
        if page
            .controls
            .iter()
            .any(|c| c.kind == ir::ControlKind::Part || c.visible_row_field.is_some())
        {
            return refuse(
                "on a page with a part or with a control whose Visible names a field of a record it is not bound to"
                    .into(),
            );
        }
        assume(Assumption::ControlExprArithmetic);
        Ok(())
    }

    /// The Visible a TestPage reads for control `idx` when its own Visible has arithmetic (`client_arithmetic_gate` let the
    /// page open): on 29 Yes on a Card whatever the expression's value (ControlExpressionArithmetic.al
    /// VisibleDivZero_CardGroup_OpenView_ReadsYesFrom29, VisibleDivFalse_Card_OpenView_ReadsYesFrom29 and the other `_Card_`
    /// cells), No in a List repeater (VisibleDivTrue_ListRepeater_OpenView_ReadsNoFrom29); `None` without arithmetic. Before
    /// 29 the open fails here, after OnOpenPage and before the first row (their `#else`, VisibleDivZero_CardLogged_OpenView,
    /// also on an empty table, VisibleDivZero_CardGroupNoRow_OpenView), with the error of `parse_error`.
    pub(super) fn client_arithmetic_visible(&self, st: &St, idx: usize) -> Result<Option<bool>, Signal> {
        let engine = self.engine();
        let own = page_of(&engine, st).controls[idx]
            .client_arithmetic
            .iter()
            .any(|p| p == "visible");
        if own && al_version::control_expr_arithmetic_visible_reads(self.engine.target.as_ref()) != Some(true) {
            return Err(parse_error());
        }
        Ok(own.then(|| self.arithmetic_place(st, idx) == Some(Place::Card)))
    }

    /// After the first row's OnAfterGetCurrRecord: an Editable or Enabled with arithmetic fails the open with code
    /// Expression:Parse, before OnClosePage would run (ControlExpressionArithmetic.al
    /// EditableDivTrue_CardLogged_OpenEdit_RaisesAfterFirstRowTriggers; EditableDivZero_Card_OpenEdit_RaisesParseError and the
    /// other `_RaisesParseError` cells). Every cell stood on its one row, a new one for OpenNew; only a Card's Visible was also
    /// opened by OpenView on an empty table (VisibleDivZero_CardGroupNoRow_OpenView_ReadsYesFrom29): any other page that opens
    /// on no row is refused here.
    pub(super) fn client_arithmetic_open_error(&self, st: &St) -> Result<(), Signal> {
        let engine = self.engine();
        let page = page_of(&engine, st);
        if page.controls.iter().all(|c| c.client_arithmetic.is_empty()) {
            return Ok(());
        }
        let raises = page
            .controls
            .iter()
            .any(|c| c.client_arithmetic.iter().any(|p| p != "visible"));
        let card = engine.object_facts[st.borrow().object as usize].page_type == Some(al_ir::PageType::Card);
        let s = st.borrow();
        let on_row = if s.mode == PageMode::New {
            s.draft
        } else {
            s.cursor == Cursor::Row && !s.draft
        };
        let empty_card_view = !raises && card && s.mode == PageMode::View && s.cursor == Cursor::None;
        if !on_row && !empty_card_view {
            return unsupported(format!(
                "a control expression with a binary arithmetic operator on a page that opens on no row, which the probe did not measure ({PROBE})"
            ));
        }
        if raises {
            return Err(parse_error());
        }
        Ok(())
    }
}

/// The error of an open the client compile fails: code Expression:Parse. BC's text quotes the expression as its client
/// rewrites it, by a rule no cell pins, so `GetLastErrorText` refuses.
fn parse_error() -> Signal {
    Signal::Error(Box::new(al_builtins::native::unpinned_text_error(
        "Expression:Parse",
        "control-expr-arithmetic",
    )))
}
