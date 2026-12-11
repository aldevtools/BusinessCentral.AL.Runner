//! What the part control that shows a page says about `Editable()` and `Enabled()` of a control of that page (al-runner issue
//! 10709). Entry: `part_field_gate`, called by `TestField.Editable()` (`controls.rs`) and `Enabled()` (`action_enabled_row.rs`).
//!
//! BC's rule, the same on BC 27.5, 28.5 and 29.0: the part control's `Editable`, a literal or an expression evaluated at the
//! read, decides `Editable()` of a field of the part: false reads No, true leaves the field's own answer. Its `Enabled` decides
//! `Enabled()` the same way. Neither property changes the other read, and neither changes `Enabled()` of an action of the
//! part. The expression itself is the client's (`al-sema` `pages/client_expr.rs`, which refuses what it cannot follow, a call
//! among them).
//! - **Pinned**: a Card with a source table whose linked ListPart says `Editable = Flag`, `Enabled = Flag`, both, or the
//!   literal `Editable = false`, opened by the test's OpenEdit, `Flag` a page variable the host's OnAfterGetRecord sets, also
//!   after the host moves (corpus:"LT BE Part Editable Tests"/PartEditableExpr_FlagFalse_ControlStates,
//!   corpus:"LT BE Part Editable Tests"/PartEditableExpr_FlagTrue_ControlStates,
//!   corpus:"LT BE Part Editable Tests"/PartEditableExpr_HostMoves_ControlStatesFollow). The literal `Editable = false` read
//!   with Editable() is pinned on any part control (corpus:"LT PnG Part Rows"/ReadOnlyPartSetValue `ro-descr-editable`).
//! - **Assumed** (assumption part-field-under-part-control-property; corpus PR 2143 `pages/parts/PartEditableExprSources.al`
//!   and corpus PR 2161 `pages/parts/PartEditableMatrix.al`): every host of the matrix (a Card or a Document, with a ListPart or
//!   a CardPart, without a source table, with one and unlinked parts, with one and parts linked by `field(...)`), opened by
//!   the test's OpenEdit or OpenView, behind any mix of an Editable or Enabled expression, the literal `Editable = false`,
//!   `Editable = true` or `Enabled = false`; `Enabled()` of an action of the part. On the pinned layout also one flip at a
//!   time (`flips_measured`): the Edit or View action, a host page that says `Editable = false`, a part control a page
//!   extension adds, a host on no row (also on a Card with an unlinked ListPart), a part on no row.
//! - **Refused**: Editable() through a part control whose Editable is true on a page without a source table that the test
//!   opened for view. BC answers the field's own Editable() there, Yes (PartEditableMatrix.al `CardNoSrcLP_View` `EdLitTrue`
//!   `YY..`), and the runner's own answer is No (corpus PR 2153). A part control with either property inside a group that
//!   says Editable or Enabled: BC applies the group's value too (`GrpEdOff_Action`, `GrpEnOff_Action`), which the runner's
//!   own answer leaves out. Any other flip or two flips at once.
//! - **Every other shape answers as before** (`part_field_gate_unmeasured`): a part further down a chain of parts, a host
//!   that is no Card or Document, a part that is no ListPart or CardPart, a link other than `field(...)` entries, a literal
//!   `Enabled = true`, a host the test did not open with its own OpenEdit or OpenView.

use super::*;
use al_builtins::assumptions::{Assumption, assume};

/// The facts of the host and its part control that the probes measure (see the module header).
struct Layout {
    /// A Card with a source table whose ListPart is linked by `field(...)` entries: the pinned layout.
    pinned: bool,
    /// A Card with a source table and a ListPart, linked or not: a host on no row is measured there.
    card_list_with_source: bool,
    has_source: bool,
    /// The host is in view mode.
    view: bool,
}

/// A fact the probes flip only on the pinned layout (`flips_measured`).
#[derive(Clone, Copy, PartialEq, Eq)]
enum Flip {
    ModeSwitched,
    HostNotEditable,
    ExtensionPart,
    HostOnNoRow,
    PartOnNoRow,
}

impl Flip {
    fn text(self) -> &'static str {
        match self {
            Flip::ModeSwitched => "after the Edit or View action",
            Flip::HostNotEditable => "on a page that says Editable",
            Flip::ExtensionPart => "added by a page extension",
            Flip::HostOnNoRow => "on a host that shows no row",
            Flip::PartOnNoRow => "on a part that shows no row",
        }
    }
}

impl Session {
    /// What the part control that shows `st` says about `Editable()` (`editable` true) or `Enabled()` of control `read` of
    /// `st` (a field, or for `Enabled()` also an action). `Some(false)`: the answer is No. `None`: the part control says
    /// nothing, the control answers by itself.
    pub(super) fn part_field_gate(&mut self, st: &St, read: usize, editable: bool) -> Result<Option<bool>, Signal> {
        let Some((host, idx)) = st.borrow().host.clone() else {
            return Ok(None);
        };
        let Some(host) = host.upgrade() else {
            return Ok(None);
        };
        let Some(layout) = self.part_layout(st, &host, idx) else {
            return self.part_field_gate_unmeasured(st, editable);
        };
        let engine = self.engine();
        let control = &page_of(&engine, &host).controls[idx];
        let has_property = control.prop("editable").is_some() || control.prop("enabled").is_some();
        match page_of(&engine, st).controls[read].kind {
            ir::ControlKind::Field if has_property => {
                self.part_field_by_control(st, read, &host, idx, editable, &layout)
            }
            // No property: the field's own answer, as without this module.
            ir::ControlKind::Field => Ok(None),
            // An action of the part: Enabled() Yes behind every part control and flip of the matrix
            // (PartEditableMatrix.al, the fifth letter of every read).
            ir::ControlKind::Action if !editable => {
                if has_property {
                    assume(Assumption::PartFieldUnderPartControlProperty);
                }
                Ok(None)
            }
            _ => self.part_field_gate_unmeasured(st, editable),
        }
    }

    /// The layout of the part control `idx` of `host` that shows `st`, when the probes measure it (see the module header).
    fn part_layout(&self, st: &St, host: &St, idx: usize) -> Option<Layout> {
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
        // No probe has a literal `Enabled = true`; a page extension cannot change either property of a part control.
        if matches!(control.prop("enabled"), Some(ir::PropVal::Lit(v)) if is_true(v))
            || ["editable", "enabled"]
                .iter()
                .any(|n| matches!(control.prop(n), Some(ir::PropVal::Ext(..))))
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
        let has_source = self.has_source(host);
        let card_list_with_source = host_type == "card" && part_type == "listpart" && has_source;
        Some(Layout {
            pinned: card_list_with_source && linked,
            card_list_with_source,
            has_source,
            view,
        })
    }

    /// The rule of the module header for a field of a part whose control has Editable or Enabled: the property the read asks
    /// (`Editable` for Editable(), `Enabled` for Enabled()) now; false is No, true leaves the field's own answer.
    fn part_field_by_control(
        &mut self,
        st: &St,
        read: usize,
        host: &St,
        idx: usize,
        editable: bool,
        layout: &Layout,
    ) -> Result<Option<bool>, Signal> {
        let what = if editable { "Editable()" } else { "Enabled()" };
        if self.part_in_group_with_state(host, idx) {
            return unsupported(format!(
                "{what} of a field on a part whose control has Editable or Enabled, inside a group that says Editable or \
                 Enabled (BC applies the group's value too; not served)"
            ));
        }
        let flips = self.part_flips(st, host, idx);
        if !flips_measured(layout, &flips) {
            let facts: Vec<&str> = flips.iter().map(|f| f.text()).collect();
            return unsupported(format!(
                "{what} of a field on a part whose control has Editable or Enabled, {} (not measured)",
                facts.join(", ")
            ));
        }
        let value = self.prop_bool_now(host, idx, if editable { "editable" } else { "enabled" }, true)?;
        let engine = self.engine();
        let own_read_only =
            matches!(page_of(&engine, st).controls[read].prop("editable"), Some(ir::PropVal::Lit(v)) if !is_true(v));
        if layout.view && !layout.has_source && editable && value && !own_read_only {
            return unsupported(
                "Editable() of a field on a part of a page without a source table opened for view, whose control's Editable \
                 is true (BC answers the field's own Editable() Yes there; not served)",
            );
        }
        if !self.part_control_pinned(host, idx, layout, editable, flips.is_empty()) {
            assume(Assumption::PartFieldUnderPartControlProperty);
        }
        Ok((!value).then_some(false))
    }

    /// Whether a group above part control `idx` of `host` says Editable or Enabled.
    fn part_in_group_with_state(&self, host: &St, idx: usize) -> bool {
        let engine = self.engine();
        let page = page_of(&engine, host);
        let mut at = page.controls[idx].parent;
        while let Some(p) = at {
            if page.controls[p].prop("editable").is_some() || page.controls[p].prop("enabled").is_some() {
                return true;
            }
            at = page.controls[p].parent;
        }
        false
    }

    /// The facts of `flips_measured` that hold for the part `st` that part control `idx` of `host` shows.
    fn part_flips(&self, st: &St, host: &St, idx: usize) -> Vec<Flip> {
        let engine = self.engine();
        let h = host.borrow();
        let host_no_row = self.has_source(host) && h.cursor == Cursor::None;
        [
            (Flip::ModeSwitched, h.mode_switched_since_open),
            // A page's Editable takes no expression (BePartEditableExpr.al:14); any value counts.
            (
                Flip::HostNotEditable,
                effective_prop(&engine, h.object as usize, "Editable").map_or(true, |v| v.is_some()),
            ),
            (
                Flip::ExtensionPart,
                page_of(&engine, host).controls[idx].owner.is_some(),
            ),
            (Flip::HostOnNoRow, host_no_row),
            // A linked part of a host on no row is on no row too: one flip.
            (Flip::PartOnNoRow, !host_no_row && st.borrow().cursor == Cursor::None),
        ]
        .into_iter()
        .filter_map(|(f, on)| on.then_some(f))
        .collect()
    }

    /// Whether the cell is the pinned one (see the module header): no assumption.
    fn part_control_pinned(&self, host: &St, idx: usize, layout: &Layout, editable: bool, no_flip: bool) -> bool {
        let engine = self.engine();
        let control = &page_of(&engine, host).controls[idx];
        let (ed, en) = (control.prop("editable"), control.prop("enabled"));
        let literal_false = |p: Option<&ir::PropVal>| matches!(p, Some(ir::PropVal::Lit(v)) if !is_true(v));
        // ReadOnlyPartSetValue: the literal `Editable = false` alone, read with Editable(), on any part control.
        if editable && literal_false(ed) && en.is_none() {
            return true;
        }
        if !layout.pinned || layout.view || !no_flip {
            return false;
        }
        // BePartEditableExpr.al: a page variable alone in Editable, in Enabled or in both, or the literal `Editable = false`.
        let object = control.owner.unwrap_or(host.borrow().object as usize);
        let variable = |p: Option<&ir::PropVal>| -> Option<String> {
            let Some(ir::PropVal::Routine(r)) = p else { return None };
            let mut callees = Vec::new();
            let text = pinned_body::routine_text(&engine.program, object, *r, &mut callees)?;
            let mut names = pinned_body::Names::default();
            if !callees.is_empty() || !names.line_is(&text, "begin exit(«V»); end") {
                return None;
            }
            names.bound('V').map(str::to_string)
        };
        let var = match (ed, en) {
            (Some(_), None) if literal_false(ed) => return true,
            (Some(_), None) => variable(ed),
            (None, Some(_)) => variable(en),
            (Some(_), Some(_)) => variable(ed).filter(|v| variable(en).as_ref() == Some(v)),
            (None, None) => return true,
        };
        var.is_some_and(|v| self.set_only_on_get_record(host, &v))
    }

    /// Whether the only code of `host` is its OnAfterGetRecord setting Boolean page variable `var` from a field of Rec, as
    /// the pin's host has it (BePartEditableExpr.al:147-153).
    fn set_only_on_get_record(&self, host: &St, var: &str) -> bool {
        let engine = self.engine();
        let object = host.borrow().object as usize;
        let mut callees = Vec::new();
        let Some(lines) = pinned_body::page_lines(&engine.program, object, &mut callees) else {
            return false;
        };
        // AL names are case-insensitive: compared in lower case.
        let lower = |l: Vec<String>| -> Vec<String> { l.into_iter().map(|l| l.to_lowercase()).collect() };
        let code = lower(
            lines
                .into_iter()
                .filter(|l| l.trim_start().starts_with("trigger "))
                .collect(),
        );
        let mut names = pinned_body::Names::default();
        names.line_is(&var.to_lowercase(), "«V»")
            && names.lines_are(&code, &["trigger onaftergetrecord: begin «V» := rec.\"«F»\"; end"])
            && pinned_body::object_code_lines(&engine.program, object, &mut callees)
                .is_some_and(|l| names.lines_are(&lower(l), &["var «V»: boolean"]))
            && callees.is_empty()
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

/// Whether the probes measure `flips` on `layout`: none on every layout, in either mode; one on the pinned layout, opened for
/// edit, or the Edit or View action there (PartEditableMatrix.al `HostEdOff_Action`, `Extension_Actions`,
/// `Pinned_OpenViewThenEdit`, `Pinned_OpenEditThenView`, `Pinned_HostOnNoRow`, `Pinned_PartOnNoRow`); a host on no row
/// also on a Card with an unlinked ListPart (`Unlinked_HostOnNoRow`).
fn flips_measured(layout: &Layout, flips: &[Flip]) -> bool {
    match flips {
        [] => true,
        [Flip::ModeSwitched] => layout.pinned,
        [Flip::HostOnNoRow] => layout.card_list_with_source && !layout.view,
        [_] => layout.pinned && !layout.view,
        _ => false,
    }
}
