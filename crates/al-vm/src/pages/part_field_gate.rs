//! What the part control that shows a page says about `Editable()` and `Enabled()` of a field of that page (al-runner issue
//! 10709). Entry: `part_field_gate`, called by `TestField.Editable()` (`controls.rs`) and `Enabled()` (`action_enabled_row.rs`).
//!
//! BC's rule, the same on BC 27.5, 28.5 and 29.0: the part control's `Editable`, a literal or an expression evaluated at the
//! read, decides `Editable()` of a field of the part: false reads No, true leaves the field's own answer. Its `Enabled` decides
//! `Enabled()` the same way. Neither property changes the other read.
//! - **Pinned** (`Shape::Pinned`): a Card with a source table whose linked ListPart says `Editable = Flag`, `Enabled = Flag`,
//!   both, or the literal `Editable = false`, opened by the test's OpenEdit, `Flag` a page variable the host's OnAfterGetRecord
//!   sets, also after the host moves (corpus:"LT BE Part Editable Tests"/PartEditableExpr_FlagFalse_ControlStates,
//!   corpus:"LT BE Part Editable Tests"/PartEditableExpr_FlagTrue_ControlStates,
//!   corpus:"LT BE Part Editable Tests"/PartEditableExpr_HostMoves_ControlStatesFollow). The literal `Editable = false` read
//!   with Editable() is pinned on any part control (corpus:"LT PnG Part Rows"/ReadOnlyPartSetValue `ro-descr-editable`).
//! - **Assumed** (`Shape::Probed`, assumption part-field-under-part-control-property, corpus PR 2143,
//!   `pages/parts/PartEditableExprSources.al`): each fact of the pinned shape flipped once. A Card without a source table, a
//!   Document, a Card with a source table and an unlinked part, a CardPart; an expression that compares a Text variable,
//!   negates a Boolean or reads a field of the host's Rec; the variable set by SetValue of a host field, by the field's
//!   OnValidate, an action or OnOpenPage; the literal `Enabled = false` (on any measured OpenEdit shape), and Enabled()
//!   behind the literal `Editable = false` off the pinned shape. A Card without a source table the test opened with OpenView,
//!   whose unlinked ListPart's control has an Editable expression and no Enabled: Editable() No while it is false, Enabled()
//!   the field's own answer (Card_OpenView, OnOpen_OpenView). Editable() while it is true is refused: BC answers Quantity Yes
//!   there (as on that Card without the property, Plain_OpenView), and a field of a part of a page opened for view answers No
//!   here.
//! - **Every other shape answers as before** (`part_field_gate_unmeasured`): a part further down a chain of parts, a host
//!   that is no Card or Document, a part that is no ListPart or CardPart, a link other than `field(...)` entries, a literal
//!   `Editable = true` or `Enabled = true`, a host the test did not open with its own OpenEdit or OpenView, and OpenView on
//!   another host, part or part control.

use super::*;
use al_builtins::assumptions::{Assumption, assume};

/// How far the probes measure the part control of a field's part.
#[derive(Clone, Copy, PartialEq, Eq)]
enum Shape {
    /// The pinned shape (see the module header).
    Pinned,
    /// A shape of corpus PR 2143: assumption part-field-under-part-control-property.
    Probed,
    /// The OpenView shape of corpus PR 2143 (see the module header): assumption part-field-under-part-control-property.
    View,
}

impl Session {
    /// What the part control that shows `st` says about `Editable()` (`editable` true) or `Enabled()` of a field of `st`.
    /// `Some(false)`: the answer is No. `None`: the part control says nothing, the field answers by itself.
    pub(super) fn part_field_gate(&mut self, st: &St, editable: bool) -> Result<Option<bool>, Signal> {
        let Some((host, idx)) = st.borrow().host.clone() else {
            return Ok(None);
        };
        let Some(host) = host.upgrade() else {
            return Ok(None);
        };
        match self.part_control_shape(st, &host, idx) {
            Some(shape) => self.part_field_by_control(&host, idx, editable, shape),
            None => self.part_field_gate_unmeasured(st, editable),
        }
    }

    /// The shape of the part control `idx` of `host` that shows `st`, when the probes measure it (see the module header).
    fn part_control_shape(&self, st: &St, host: &St, idx: usize) -> Option<Shape> {
        // `test_open_edit` and `test_open_view` also say the host is no part itself.
        let view = {
            let h = host.borrow();
            if !h.test_open_edit() && !h.test_open_view() {
                return None;
            }
            h.test_open_view()
        };
        let engine = self.engine();
        let control = &page_of(&engine, host).controls[idx];
        // No probe has a literal `Editable = true` or `Enabled = true`.
        if ["editable", "enabled"]
            .iter()
            .any(|n| matches!(control.prop(n), Some(ir::PropVal::Lit(v)) if is_true(v)))
        {
            return None;
        }
        let host_type = engine.object_facts[host.borrow().object as usize].page_type_lower();
        let part_type = engine.object_facts[st.borrow().object as usize].page_type_lower();
        if !matches!(host_type, "card" | "document") || !matches!(part_type, "listpart" | "cardpart") {
            return None;
        }
        let linked = match &control.part_link {
            None => false,
            Some(l)
                if l.view.is_none()
                    && l.provider.is_none()
                    && l.entries.iter().all(|e| matches!(e, ir::LinkEntry::Field(..))) =>
            {
                !l.entries.is_empty()
            }
            Some(_) => return None,
        };
        let card_listpart = host_type == "card" && part_type == "listpart";
        let has_source = self.has_source(host);
        // OpenView is measured only on the shape of the module header. A Card with a source table and a linked part answers
        // otherwise even without the property (corpus:"CER Tests"/Part_HostOpenView `ctlEd=No`).
        if view {
            let editable_expression = matches!(
                control.prop("editable"),
                Some(ir::PropVal::Routine(_) | ir::PropVal::Ext(..))
            );
            let measured =
                editable_expression && control.prop("enabled").is_none() && card_listpart && !linked && !has_source;
            return measured.then_some(Shape::View);
        }
        Some(if card_listpart && linked && has_source {
            Shape::Pinned
        } else {
            Shape::Probed
        })
    }

    /// The rule of the module header on a measured shape: the property the read asks (`Editable` for Editable(), `Enabled`
    /// for Enabled()) now; false is No, true or no property leaves the field's own answer.
    fn part_field_by_control(
        &mut self,
        host: &St,
        idx: usize,
        editable: bool,
        shape: Shape,
    ) -> Result<Option<bool>, Signal> {
        let engine = self.engine();
        let control = &page_of(&engine, host).controls[idx];
        let (editable_prop, enabled) = (control.prop("editable"), control.prop("enabled"));
        let value = self.prop_bool_now(host, idx, if editable { "editable" } else { "enabled" }, true)?;
        // What the pins show: no property; the pinned shape without the literal `Enabled = false` (no pinned cell has it); the
        // literal `Editable = false` alone, read with Editable(), on any part control (ReadOnlyPartSetValue). Everything else
        // is a cell of corpus PR 2143.
        let pinned = match (editable_prop, enabled) {
            (None, None) => true,
            (_, Some(ir::PropVal::Lit(_))) => false,
            _ if shape == Shape::Pinned => true,
            (Some(ir::PropVal::Lit(_)), None) => editable,
            _ => false,
        };
        if !pinned {
            assume(Assumption::PartFieldUnderPartControlProperty);
        }
        // OpenView behind a true expression: BC answers Quantity Yes (corpus PR 2143 OnOpen_OpenView `open` Yes/Yes/No/Yes), the
        // field's own answer in a part of a page opened for view is No here; not served.
        if shape == Shape::View && editable && value {
            return unsupported(
                "Editable() of a field on a part of a page opened with OpenView whose control has an Editable expression that is \
                 true (not pinned)",
            );
        }
        Ok((!value).then_some(false))
    }

    /// The part controls that show `st` (its host's, and theirs up the chain) on a shape no probe measures, as before this
    /// module served the measured ones. Pinned only for a field read through a part whose control says the literal `Editable = false`: Editable() No
    /// (corpus:"LT PnG Part Rows"/ReadOnlyPartSetValue `ro-descr-editable`; a part a page extension adds,
    /// corpus:"LT U Page Props Tests"/PageExt_PartStates `ext_part_row_*_editable`). An Editable or Enabled expression that
    /// comes out true counts as no property (assumption part-field-under-true-part-expression). Everything else a part
    /// control's Editable or Enabled can do to its fields is refused (hard rule 4): an expression that comes out false,
    /// `Enabled = false`, Enabled() behind `Editable = false`, and `Editable = false` on a part control further up the chain.
    fn part_field_gate_unmeasured(&mut self, st: &St, editable: bool) -> Result<Option<bool>, Signal> {
        let what = if editable { "Editable()" } else { "Enabled()" };
        let engine = self.engine();
        let mut answer = None;
        let mut at = st.borrow().host.clone();
        let mut direct = true;
        while let Some((host, idx)) = at {
            let Some(host) = host.upgrade() else { break };
            for name in ["enabled", "editable"] {
                let shown = if name == "enabled" { "Enabled" } else { "Editable" };
                match page_of(&engine, &host).controls[idx].prop(name) {
                    None => {}
                    Some(ir::PropVal::Lit(v)) => {
                        let v = is_true(v);
                        if !v && name == "editable" && editable && direct {
                            answer = Some(false);
                            continue;
                        }
                        if !v {
                            return unsupported(format!(
                                "{what} of a field on a part whose control says {shown} = false (not pinned)"
                            ));
                        }
                    }
                    // An expression that comes out true is taken as no property (assumption
                    // part-field-under-true-part-expression); one that comes out false is not pinned.
                    Some(_) => {
                        if !self.prop_bool_now(&host, idx, name, true)? {
                            return unsupported(format!(
                                "{what} of a field on a part whose control has an {shown} expression that is false (not pinned)"
                            ));
                        }
                        assume(Assumption::PartFieldUnderTruePartExpression);
                    }
                }
            }
            direct = false;
            at = host.borrow().host.clone();
        }
        Ok(answer)
    }
}
