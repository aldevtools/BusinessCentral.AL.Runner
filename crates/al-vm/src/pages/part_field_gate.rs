//! What the part control that shows a page says about `Editable()` and `Enabled()` of a control of that page (al-runner issue
//! 10709). Entry: `part_field_gate`, called by `TestField.Editable()` (`controls.rs`) and `Enabled()` (`action_enabled_row.rs`).
//!
//! BC's rule, the same on BC 27.5, 28.5 and 29.0: the part control's `Editable`, a literal or an expression evaluated at the
//! read, decides `Editable()` of a field of the part: false reads No, true leaves the field's own answer. Its `Enabled` decides
//! `Enabled()` the same way. Neither property changes the other read, and neither changes `Enabled()` of an action of the
//! part. The expression itself is the client's (`al-sema` `pages/client_expr.rs`, which refuses what it cannot follow, a call
//! among them).
//! - **Pinned**: the literal `Editable = false` alone, read with Editable(), on any part control, before every other fact
//!   (corpus:"LT PnG Part Rows"/ReadOnlyPartSetValue `ro-descr-editable`). A Card with a source table whose linked
//!   ListPart says `Editable = Flag`, `Enabled = Flag` or both, opened by the test's OpenEdit, the host's page properties
//!   those of the pin's host, `Flag` a page variable the host's OnAfterGetRecord sets, also after the host moves
//!   (corpus:"LT BE Part Editable Tests"/PartEditableExpr_FlagFalse_ControlStates,
//!   corpus:"LT BE Part Editable Tests"/PartEditableExpr_FlagTrue_ControlStates,
//!   corpus:"LT BE Part Editable Tests"/PartEditableExpr_HostMoves_ControlStatesFollow).
//! - **Assumed** (assumption part-field-under-part-control-property; corpus PR 2143 `pages/parts/PartEditableExprSources.al`,
//!   corpus PR 2161 `pages/parts/PartEditableMatrix.al`, corpus PR 2166 `pages/parts/PartEditableFlips.al`): every host of
//!   the matrix (a Card or a Document, with a ListPart or a CardPart, without a source table, with one and unlinked parts,
//!   with one and parts linked by `field(...)`), opened by the test's OpenEdit or OpenView, behind any mix of an Editable or
//!   Enabled expression, the literal `Editable = false`, `Editable = true` or `Enabled = false`; `Enabled()` of an action of
//!   the part. The facts of the host's state that the probes flip, where they flip them, are `flips_measured`.
//! - **Any route, any lock** (assumption part-field-under-part-control-property; corpus PR 2794
//!   `pages/parts/PartEditableModalHost.al` and the part lock cells next to it): how the host opened, a lock on the host or
//!   on the part page, and the rows of the part change only the field's own answer, never what a property that is false
//!   says. The own answer follows the part's mode: for view when the host opened for view or was locked at the open (a page
//!   variable still reads Yes), else for edit. `CurrPage.Editable(false)` in an action changes no read. A part page that
//!   locked itself in OnOpenPage behind an Editable expression that was false loses that lock when the expression turns
//!   true (`own_lock_lifted`).
//! - **The host's state first and last** (`part_host_state`): a group of the host that says false, a CardPart that shows no
//!   row, and a host without a source table that the test opened with OpenView, or whose page says `Editable = false`, answer there, before and after the part
//!   control (al-runner issue 10745).
//! - **Refused**, where BC's answer is measured and the runner's own answer differs, on the hosts, parts and areas
//!   `part_host_state` does not serve (its header lists them; a part in the FactBoxes area among them): a field under a group of the host that says the literal false for the
//!   property the read asks, read through a part control that does not already answer No (`GrpEdOff_Action`,
//!   `GrpEnOff_Action`, corpus PR 2163); Editable() of an editable field through a part control whose Editable is true on a
//!   page without a source table that the test opened for view (PartEditableMatrix.al `CardNoSrcLP_View` `EdLitTrue` `YY..`,
//!   corpus PR 2153); Editable() of a field of a CardPart that shows no row through a part control whose Editable is true,
//!   where the runner's own answer is Yes (PartEditableFlips.al `CardLnkCP_Base_EmptyPart`, corpus PR 2169).
//! - **Every other shape answers as before** (`part_field_gate_unmeasured`): a part further down a chain of parts, a host
//!   that is no Card or Document, a part that is no ListPart or CardPart, a link other than `field(...)` entries, a literal
//!   `Enabled = true`, a host opened for a new record, a part in the FactBoxes area of a host that code opened, and a
//!   property that is true in a state neither `flips_measured` nor `own_answer_measured` takes.

use super::*;
use al_builtins::assumptions::{Assumption, assume};

/// The facts of the host and its part control that the probes measure (see the module header).
struct Layout {
    /// A Card with a source table whose ListPart is linked by `field(...)` entries: the pinned layout.
    pinned: bool,
    /// The part is linked by `field(...)` entries: it shows the rows of the host's row.
    linked: bool,
    /// A host PartEditableFlips.al flips the state of: the pinned layout, a Document with a source table and a linked
    /// ListPart, a Card with a source table and a linked CardPart, a Card or a Document without a source table with a ListPart.
    flipped: bool,
    /// A Card with a source table and a ListPart, linked or not: a host on no row is measured there.
    card_list_with_source: bool,
    /// The part is a CardPart.
    card_part: bool,
    has_source: bool,
    /// The host is in view mode.
    view: bool,
    /// The test's own OpenEdit or OpenView opened the host.
    test_opened: bool,
    /// The part control is in the content area, not in FactBoxes.
    content_area: bool,
}

/// A fact of the host's state that the probes flip (`flips_measured`).
#[derive(Clone, Copy, PartialEq, Eq, Debug)]
enum Flip {
    ModeSwitched,
    HostNotEditable,
    /// `CurrPage.Editable(false)` in OnOpenPage or `Editable(false)` on the page variable (corpus PR 2794).
    HostLockedByCode,
    ExtensionPart,
    HostOnNoRow,
    /// The part shows no row: no cursor, or (a ListPart opened for edit) only the blank new line.
    PartOnNoRow,
    /// The part's cursor is on the blank new line past rows it shows: no probe has it.
    PartPastItsRows,
    /// A group above the part control says the literal true for Editable or Enabled.
    GroupTrue,
    /// A group above the part control says the literal false for the property the read asks.
    GroupFalse,
    /// A group above the part control says the literal false for the property the read does not ask.
    GroupOtherFalse,
    /// A group above the part control says Editable or Enabled by an expression: no probe has it.
    GroupExpression,
}

impl Session {
    /// What the part control that shows `st` says about `Editable()` (`editable` true) or `Enabled()` of control `read` of
    /// `st` (a field, or for `Enabled()` also an action). `Some(false)`: the answer is No. `None`: the part control says
    /// nothing, the control answers by itself.
    pub(super) fn part_field_gate(&mut self, st: &St, read: usize, editable: bool) -> Result<Option<bool>, Signal> {
        // What the host's state says first, and the host without a source table opened for view last (`part_host_state`).
        if self.part_host_says_no(st, read, editable)? {
            return Ok(Some(false));
        }
        if let Some(answer) = self.part_control_gate(st, read, editable)? {
            return Ok(Some(answer));
        }
        if editable {
            return self.part_reads_as_edit(st, read);
        }
        Ok(None)
    }

    /// What the part control's own Editable and Enabled say (see the module header).
    fn part_control_gate(&mut self, st: &St, read: usize, editable: bool) -> Result<Option<bool>, Signal> {
        let Some((host, idx)) = st.borrow().host.clone() else {
            return Ok(None);
        };
        let Some(host) = host.upgrade() else {
            return Ok(None);
        };
        let engine = self.engine();
        let field = match page_of(&engine, st).controls[read].kind {
            ir::ControlKind::Field => true,
            ir::ControlKind::Action if !editable => false,
            _ => return self.part_field_gate_unmeasured(st, editable),
        };
        let control = &page_of(&engine, &host).controls[idx];
        let (ed, en) = (control.prop("editable"), control.prop("enabled"));
        // No property, or a part further down a chain of parts: as without this module.
        let top = host.borrow().host.is_none();
        if (ed.is_none() && en.is_none()) || !top {
            return self.part_field_gate_unmeasured(st, editable);
        }
        // ReadOnlyPartSetValue: the literal `Editable = false` alone, read with Editable(), on any part control.
        if field && editable && literal_false(ed) && en.is_none() {
            return Ok(Some(false));
        }
        let Some(layout) = self.part_layout(st, &host, idx) else {
            return self.part_field_gate_unmeasured(st, editable);
        };
        let flips = self.part_flips(st, &host, idx, editable, &layout)?;
        // PartUnderGroupState.al Card_View `EdOffEnPart`: an Enabled() read behind a part control whose only property is an
        // Enabled expression, under a group that says Editable = false, opened for view (corpus PR 2163).
        let enabled_expression_read = !editable && ed.is_none() && matches!(en, Some(ir::PropVal::Routine(_)));
        // The rule: a property that is false answers No, whatever the state of the host and the part.
        let (asked, other) = if editable {
            ("editable", "enabled")
        } else {
            ("enabled", "editable")
        };
        if field && !self.prop_bool_now(&host, idx, asked, true)? {
            if !self.part_control_pinned(&host, idx, &layout, editable, flips.is_empty()) {
                assume(Assumption::PartFieldUnderPartControlProperty);
            }
            return Ok(Some(false));
        }
        if field && editable && self.own_lock_lifted(st) {
            assume(Assumption::PartFieldUnderPartControlProperty);
            return self.own_answer_without_lock(st, read).map(Some);
        }
        if !layout.test_opened || !flips_measured(&layout, &flips, enabled_expression_read) {
            // Both properties true: the earlier answer, under its own assumption.
            if !field || !own_answer_measured(&layout, &flips) || self.prop_bool_now(&host, idx, other, true)? {
                return self.part_field_gate_unmeasured(st, editable);
            }
            assume(Assumption::PartFieldUnderPartControlProperty);
            return Ok(None);
        }
        if field && flips.contains(&Flip::GroupFalse) {
            // GrpEdOff_Action, GrpEnOff_Action: BC answers No; the runner's own answer leaves the group of the host out.
            return unsupported(format!(
                "{} of a field on a part inside a group of the host that says {} = false, behind a part control whose \
                 property is true by an expression, or a host `part_host_state` does not take (BC answers No; the \
                 runner's own answer leaves the group out, al-runner issue 10745)",
                if editable { "Editable()" } else { "Enabled()" },
                if editable { "Editable" } else { "Enabled" }
            ));
        }
        if !field {
            // An action of the part: Enabled() Yes behind every part control and flip the probes measure, a group that says
            // `Enabled = false` among them (the fifth letter of every read of PartEditableMatrix.al and
            // PartEditableFlips.al).
            assume(Assumption::PartFieldUnderPartControlProperty);
            return Ok(None);
        }
        self.part_field_by_control(st, read, &host, idx, editable, &layout, flips.is_empty())
    }

    /// The layout of the part control `idx` of `host` that shows `st`, when the probes measure it (see the module header).
    fn part_layout(&self, st: &St, host: &St, idx: usize) -> Option<Layout> {
        let (view, test_opened) = {
            let h = host.borrow();
            let test_opened = h.test_open_edit() || h.test_open_view();
            if h.mode == PageMode::New {
                return None;
            }
            (h.mode == PageMode::View, test_opened)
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
        // The FactBoxes area says more there (`factbox_part_editable`).
        if !test_opened && control.factbox {
            return None;
        }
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
        let list = part_type == "listpart";
        let card_list_with_source = host_type == "card" && list && has_source;
        Some(Layout {
            pinned: card_list_with_source && linked,
            linked,
            flipped: if has_source {
                linked && (list || host_type == "card")
            } else {
                list
            },
            card_list_with_source,
            card_part: !list,
            has_source,
            view,
            test_opened,
            content_area: !control.factbox,
        })
    }

    /// The rule of the module header for a field of a part whose control has Editable or Enabled: the property the read asks
    /// (`Editable` for Editable(), `Enabled` for Enabled()) now; false is No, true leaves the field's own answer.
    #[allow(clippy::too_many_arguments)]
    fn part_field_by_control(
        &mut self,
        st: &St,
        read: usize,
        host: &St,
        idx: usize,
        editable: bool,
        layout: &Layout,
        no_flip: bool,
    ) -> Result<Option<bool>, Signal> {
        let value = self.prop_bool_now(host, idx, if editable { "editable" } else { "enabled" }, true)?;
        if layout.view && !layout.has_source && editable && value && !self.part_reads_as_edit_applies(st, read)? {
            let engine = self.engine();
            let own_read_only = literal_false(page_of(&engine, st).controls[read].prop("editable"));
            drop(engine);
            // PartEditableMatrix.al `CardNoSrcLP_View` `EdLitTrue` `..N.` measures a field with its own literal
            // `Editable = false`; any other read-only field answers as before.
            if !own_read_only {
                if self.part_read_control_read_only(st, read)? {
                    return self.part_field_gate_unmeasured(st, editable);
                }
                return unsupported(
                    "Editable() of a field on a part of a page without a source table opened for view, whose control's \
                     Editable is true (BC answers the field's own Editable() Yes there; not served)",
                );
            }
        }
        // PartEditableFlips.al `CardLnkCP_Base_EmptyPart`, `CardLnkCP_Base_HostNoRow`: every field of a CardPart that shows no
        // row reads Editable() No, also behind no property (corpus PR 2169). `part_host_state` answers first where its cells
        // measure the part control (its header); this refuses the rest where the runner's own answer is Yes.
        if editable
            && value
            && layout.card_part
            && st.borrow().cursor == Cursor::None
            && self.control_editable(st, read)?
        {
            return unsupported(
                "Editable() of a field on a CardPart that shows no row, whose part control's Editable is true (BC answers No \
                 there; the runner's own answer is Yes)",
            );
        }
        if !self.part_control_pinned(host, idx, layout, editable, no_flip) {
            assume(Assumption::PartFieldUnderPartControlProperty);
        }
        Ok((!value).then_some(false))
    }

    /// Whether the control that shows part `st` has an Editable that is false now; no for a page that is no part.
    pub(super) fn part_control_says_not_editable(&mut self, st: &St) -> Result<bool, Signal> {
        let Some((host, idx)) = st.borrow().host.clone() else {
            return Ok(false);
        };
        let Some(host) = host.upgrade() else {
            return Ok(false);
        };
        Ok(!self.prop_bool_now(&host, idx, "editable", true)?)
    }

    /// Whether part `st`, opened for edit, locked itself in OnOpenPage while its control's Editable was false. Asked where
    /// that Editable is true now: BC gave the part its Editable back and the lock is gone (part lock cells `PartOpen`,
    /// controls `EdFlag` and `Both`, read `turned`). With an Editable that was true from the open the lock stays.
    fn own_lock_lifted(&self, st: &St) -> bool {
        let s = st.borrow();
        s.mode == PageMode::Edit && s.editable_off && s.locked_under_false_control
    }

    /// `Editable()` of control `read` of part `st` as without the lock of its own OnOpenPage.
    fn own_answer_without_lock(&mut self, st: &St, read: usize) -> Result<bool, Signal> {
        st.borrow_mut().editable_off = false;
        let own = self.control_editable(st, read);
        st.borrow_mut().editable_off = true;
        own
    }

    /// Whether control `read` of part `st` is read-only by its own Editable or that of a group, a repeater or the part page.
    fn part_read_control_read_only(&mut self, st: &St, read: usize) -> Result<bool, Signal> {
        let object = st.borrow().object as usize;
        if flag_denied(&self.engine(), object, "Editable")? {
            return Ok(true);
        }
        let mut at = Some(read);
        while let Some(c) = at {
            if !self.prop_bool_now(st, c, "editable", true)? {
                return Ok(true);
            }
            at = page_of(&self.engine(), st).controls[c].parent;
        }
        Ok(false)
    }

    /// The facts of `flips_measured` that hold for the part `st` that part control `idx` of `host` shows, read with
    /// Editable() (`editable`) or Enabled().
    fn part_flips(&self, st: &St, host: &St, idx: usize, editable: bool, layout: &Layout) -> Result<Vec<Flip>, Signal> {
        let asked = if editable { "editable" } else { "enabled" };
        // The probes measure a group's literal only (PartEditableMatrix.al `GrpEdOff`, PartEditableFlips.al `GrpEdOn`).
        let (mut group_true, mut group_false, mut group_other_false, mut group_expression) =
            (false, false, false, false);
        let engine = self.engine();
        let mut at = page_of(&engine, host).controls[idx].parent;
        while let Some(p) = at {
            let control = &page_of(&engine, host).controls[p];
            for name in ["editable", "enabled"] {
                match control.prop(name) {
                    None => {}
                    Some(ir::PropVal::Lit(v)) if is_true(v) => group_true = true,
                    Some(ir::PropVal::Lit(_)) if name == asked => group_false = true,
                    Some(ir::PropVal::Lit(_)) => group_other_false = true,
                    Some(_) => group_expression = true,
                }
            }
            at = control.parent;
        }
        let h = host.borrow();
        let host_no_row = self.has_source(host) && h.cursor == Cursor::None;
        let (part_no_row, part_past_rows) = {
            let s = st.borrow();
            let new_line = s.cursor == Cursor::NewLine;
            (
                s.cursor == Cursor::None || (new_line && s.window.is_empty()),
                new_line && !s.window.is_empty(),
            )
        };
        let object = h.object as usize;
        Ok([
            (Flip::ModeSwitched, h.mode_switched_since_open),
            // A page's Editable takes no expression (BePartEditableExpr.al:14); `Editable = true` is measured as no flip
            // (PartEditableFlips.al `HostEdOn`).
            (
                Flip::HostNotEditable,
                flag_denied(&engine, object, "Editable").unwrap_or(true),
            ),
            (Flip::HostLockedByCode, h.editable_off),
            (
                Flip::ExtensionPart,
                page_of(&engine, host).controls[idx].owner.is_some(),
            ),
            (Flip::HostOnNoRow, host_no_row),
            // A linked part of a host on no row is on no row too: one flip. An unlinked part shows its own table, so its
            // rows are a fact of their own.
            (Flip::PartOnNoRow, (!layout.linked || !host_no_row) && part_no_row),
            (Flip::PartPastItsRows, part_past_rows),
            // A true literal is a flip of its own, also beside a false literal or an expression (review round 4): the probes
            // measure either alone, never both on one chain.
            (Flip::GroupTrue, group_true),
            (Flip::GroupFalse, group_false),
            (Flip::GroupOtherFalse, group_other_false),
            (Flip::GroupExpression, group_expression),
        ]
        .into_iter()
        .filter_map(|(f, on)| on.then_some(f))
        .collect())
    }

    /// Whether the cell is the pinned one (see the module header): no assumption.
    fn part_control_pinned(&self, host: &St, idx: usize, layout: &Layout, editable: bool, no_flip: bool) -> bool {
        let engine = self.engine();
        let control = &page_of(&engine, host).controls[idx];
        let (ed, en) = (control.prop("editable"), control.prop("enabled"));
        if !layout.pinned || layout.view || !no_flip {
            return false;
        }
        // BePartEditableExpr.al: a page variable alone in Editable, in Enabled or in both, or the literal `Editable = false`
        // read with Enabled() (`H1-lit-enabled` Yes).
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
            (Some(_), None) if literal_false(ed) => return !editable,
            (Some(_), None) => variable(ed),
            (None, Some(_)) => variable(en),
            (Some(_), Some(_)) => variable(ed).filter(|v| variable(en).as_ref() == Some(v)),
            (None, None) => return true,
        };
        var.is_some_and(|v| self.set_only_on_get_record(host, &v))
    }

    /// Whether `host` has the page properties of the pin's host and its only code is its OnAfterGetRecord setting Boolean
    /// page variable `var` from a field of Rec, as the pin's host has it (BePartEditableExpr.al:97-153).
    fn set_only_on_get_record(&self, host: &St, var: &str) -> bool {
        let engine = self.engine();
        let object = host.borrow().object as usize;
        let mut callees = Vec::new();
        let Some(lines) = pinned_body::page_lines(&engine.program, object, &mut callees) else {
            return false;
        };
        // AL names are case-insensitive: compared in lower case.
        let lower = |l: Vec<String>| -> Vec<String> { l.into_iter().map(|l| l.to_lowercase()).collect() };
        let props = engine.program.objects[object].properties.len();
        let mut properties = lower(lines[..props.min(lines.len())].to_vec());
        properties.sort();
        let code = lower(
            lines
                .into_iter()
                .filter(|l| l.trim_start().starts_with("trigger "))
                .collect(),
        );
        let mut names = pinned_body::Names::default();
        names.lines_are(
            &properties,
            &[
                "applicationarea = all",
                "pagetype = card",
                "sourcetable = \"«T»\"",
                "usagecategory = none",
            ],
        ) && names.line_is(&var.to_lowercase(), "«V»")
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

/// Whether `p` is the literal false.
fn literal_false(p: Option<&ir::PropVal>) -> bool {
    matches!(p, Some(ir::PropVal::Lit(v)) if !is_true(v))
}

/// Whether the cells read the field's own answer behind a part control whose other property is false: a Card or a Document
/// with a source table and its linked ListPart in the content area, locked or not, the part on a row or on none (corpus PR
/// 2794 and the part lock cells).
fn own_answer_measured(layout: &Layout, flips: &[Flip]) -> bool {
    let state = |f: &Flip| matches!(f, Flip::HostLockedByCode | Flip::PartOnNoRow);
    layout.content_area && layout.linked && layout.has_source && !layout.card_part && flips.iter().all(state)
}

/// Whether the probes measure `flips` on `layout`. None on every layout, in either mode (PartEditableMatrix.al). On the
/// pinned layout opened for edit: a part control a page extension adds, a group that says the literal false for either
/// property (`Extension_Actions`, `GrpEdOff_Action`, `GrpEnOff_Action`), and opened for view a group that says
/// `Editable = false` around a part control whose only property is an Enabled expression, read with `Enabled()`
/// (PartUnderGroupState.al Card_View `EdOffEnPart`); a host on no row also on a Card with an
/// unlinked ListPart whose table has rows (`Unlinked_HostOnNoRow`). On the hosts of PartEditableFlips.al
/// (`Layout::flipped`): the Edit or View action alone or with one other flip, in either mode; else one or two of a page
/// that says `Editable = false`, a group that says the literal true, a host on no row and a part on no row, opened for
/// edit. A group that says Editable or Enabled by an expression is measured nowhere. The Edit action of a page without
/// a source table or with `Editable = false` is no cell: BC has no such action and raises (PartEditableFlips.al,
/// header).
fn flips_measured(layout: &Layout, flips: &[Flip], enabled_expression_read: bool) -> bool {
    use Flip::*;
    let edit = !layout.view;
    let flippable = |f: &Flip| matches!(f, HostNotEditable | GroupTrue | HostOnNoRow | PartOnNoRow);
    let edit_action = edit && flips.contains(&ModeSwitched);
    match flips {
        [] => true,
        _ if edit_action && (!layout.has_source || flips.contains(&HostNotEditable)) => false,
        [ExtensionPart] | [GroupFalse] => layout.pinned && edit,
        [GroupOtherFalse] => layout.pinned && (edit || enabled_expression_read),
        [HostOnNoRow] if layout.card_list_with_source && edit => true,
        _ if !layout.flipped => false,
        [ModeSwitched] => true,
        [ModeSwitched, f] => flippable(f),
        [f] => edit && flippable(f),
        [f, g] => edit && flippable(f) && flippable(g),
        _ => false,
    }
}
