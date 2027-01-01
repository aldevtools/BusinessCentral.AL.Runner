//! The Which of the first OnFindRecord of the load lines of a ListPlus host (al-runner issue 11673): `=>`, not `=><`, for
//! the parts and hosts of two probes, corpus PR 2039 (merged, not in the corpus pin) and corpus PR 2661 (open), both
//! pages/extensions/ModifyVariableControlLoadPartReads.al, codeunit "PAG ModVarLP Tests". Served under assumption
//! `listplus-load-lines-first-read-forward`.
//!
//! - 2039, `ModifyVariableControl_AfterLoadPartReads_*_PartTriggersAtOpenAndClose` (`open parts`): host "XA ModVarLP
//!   ListPlus" opened with OpenEdit, its own lines and the two coded ListParts the extension adds each asked `=>`; the
//!   extension's other ListPart has no code.
//! - 2661, the `ModifyVariableControl_AfterChartPartReads_*` cells (`parts at open`): host "XA ModVarCP ListPlus", opened
//!   with OpenEdit, OpenView and the static `Page.RunModal(Id, Rec)`, whose extension adds CardParts only; its own lines
//!   asked `=>`.
//!
//! The gate reads the structure of the host and its parts (`ext_validate_part_reads.rs` has the lines' facts) and the
//! state of the part's Rec. It reads no code body but OnFindRecord's: the host's and the lines' code has run by then, so
//! what it left is read as state. Every other shape keeps main's answer. Entry point:
//! `Session::load_lines_first_read_forward`.

use super::super::ext_validate_part_reads::{
    PartShape, chart_card_measured, lines_extension_measured, load_lines_measured, part_declaration_measured,
    part_page_measured,
};
use super::first_row_which::Held;
use super::*;
use al_builtins::filter::FilterExpr;

/// The host extension's page triggers in both probes (OnClosePage runs after the open).
const HOST_EXTENSION_TRIGGERS: [&str; 3] = ["onaftergetrecord", "onclosepage", "onopenpage"];

/// The later parts of a host, all of one probe.
#[derive(Clone, Copy, PartialEq, Eq)]
enum LaterParts {
    /// Corpus PR 2661: CardParts that run nothing as the host opens.
    Cards,
    /// Corpus PR 2039: ListParts, with no code or with the lines' facts.
    Lists,
}

impl Session {
    /// Whether the open's first OnFindRecord of the part `st` gets `=>` as the probes of the module header measured.
    pub(super) fn load_lines_first_read_forward(&mut self, st: &St) -> Result<bool, Signal> {
        let (host, control) = {
            let s = st.borrow();
            // The part's first fill; its own open wrote no database row, and no AL code took its page before.
            if s.part_first_fill != Some(0) || s.part_reached_by_code {
                return Ok(false);
            }
            let Some((host, control)) = s.host.clone() else {
                return Ok(false);
            };
            let Some(host) = host.upgrade() else { return Ok(false) };
            (host, control)
        };
        if !self.load_lines_host_measured(&host, control) {
            return Ok(false);
        }
        let rec = self.page_rec(st);
        let plain_view = {
            let r = rec.borrow();
            r.temporary
                && r.filters.is_empty()
                && r.key == 0
                && r.ascending
                && r.field_descending == 0
                && r.marks.is_empty()
                && !r.marked_only
        };
        // The lines' OnOpenPage fills the temporary table and ends on FindFirst. The probes' views have two rows; FindFirst
        // in a view of one row gets `=>` too (corpus PR 2072, OpenFirstRowWhich.al:969 at e5f2752).
        let on_first_row = plain_view
            && self.rec_on_a_stored_row(st)?
            && matches!(self.rec_holds_its_stored_row(&rec, false)?, Some(Held::Exactly))
            && self.on_first_row_of_view(&rec)?;
        let forward = on_first_row
            && self
                .first_find_measured(st, Held::Exactly, false)
                .is_some_and(|served| served.plain_find);
        if forward {
            // Not pinned yet: corpus PRs 2039 and 2661.
            al_builtins::assumptions::assume(al_builtins::assumptions::Assumption::ListplusLoadLinesFirstReadForward);
        }
        Ok(forward)
    }

    /// Whether `host` and the part in its control `control` are as in a probe: an unsubscribed ListPlus over a stored
    /// table, on a row, opened on a route of the probe whose later parts it has, that asked no `CurrPage.Update`; no page
    /// trigger of its own and one extension of another app; its own controls are groups, fields of page variables and
    /// the lines; the extension adds the later parts after them. The part asked about is the lines, or a coded ListPart.
    fn load_lines_host_measured(&self, host: &St, control: usize) -> bool {
        let engine = self.engine();
        let h = host.borrow();
        let object = h.object as usize;
        let program = &engine.program;
        let Some(page) = program.objects[object].page.as_ref() else {
            return false;
        };
        let [extension] = page.extensions.as_slice() else {
            return false;
        };
        let extension = *extension;
        let mut triggers: Vec<&str> = page.ext_triggers.iter().map(|(n, _, _)| n.as_str()).collect();
        triggers.sort_unstable();
        if h.host.is_some()
            || h.cursor != Cursor::Row
            || h.open_read_asks != state::OpenReadAsks::default()
            || engine.object_facts[object].page_type != Some(al_ir::PageType::ListPlus)
            || engine.events.any_subscriber_of(object)
            || !host_properties_measured(&program.objects[object].properties)
            || h.editability_set_by_code()
            || page.dropped_parts != 0
            || !self.load_lines_host_view_measured(host)
            // A database write of the host's code runs before the lines' first find; no cell has one.
            || self.tx.write_counts.all != h.writes_before_open
            || h.parts.iter().any(|(_, p)| p.borrow().updates_asked != 0 || p.borrow().editability_set_by_code())
            || program.objects[extension].app == program.objects[object].app
            || !page.triggers.is_empty()
            || triggers != HOST_EXTENSION_TRIGGERS
            || self.page_rec(host).borrow().temporary
        {
            return false;
        }
        let mut lines = None;
        let mut later = None;
        let mut asked_measured = false;
        for (i, c) in page.controls.iter().enumerate() {
            let measured = match (&c.kind, c.owner) {
                (al_ir::ControlKind::Group, None) => c.props.is_empty(),
                // The probes' two fields: a page variable, a Caption, and on one an Editable from the extension's modify().
                (al_ir::ControlKind::Field, None) => {
                    matches!(c.binding, al_ir::Binding::Var(_))
                        && c.props.iter().all(|(n, v)| match n.as_str() {
                            "applicationarea" | "caption" => true,
                            "editable" => matches!(v, al_ir::PropVal::Ext(e, _) if *e == extension),
                            _ => false,
                        })
                }
                // The extension's two actions.
                (al_ir::ControlKind::Action, Some(owner)) => owner == extension,
                (al_ir::ControlKind::Part, None) if lines.is_none() => {
                    lines = Some(i);
                    asked_measured |= i == control;
                    c.parent.is_none()
                        && !c.factbox
                        && c.props.iter().all(|(n, _)| n == "applicationarea")
                        && c.part_page.is_some_and(|p| self.own_lines_measured(p, object))
                        && part_declaration_measured(c)
                }
                (al_ir::ControlKind::Part, Some(owner)) if lines.is_some() && owner == extension => {
                    let kind = c.part_page.and_then(|p| self.load_later_part(p, extension));
                    // Every card of 2661 takes its Visible from the extension's code; 2039 has a part with none.
                    let as_the_others = kind.is_some()
                        && later.is_none_or(|l| Some(l) == kind)
                        && (kind != Some(LaterParts::Cards) || c.prop("visible").is_some());
                    later = kind;
                    asked_measured |= i == control && c.part_page.is_some_and(|p| load_lines_measured(&engine, p));
                    as_the_others && c.parent.is_none() && !c.factbox && part_declaration_measured(c)
                }
                _ => false,
            };
            if !measured {
                return false;
            }
        }
        asked_measured
            && lines.is_some_and(|i| {
                let part_page = page.controls[i].part_page;
                part_page.is_some_and(|p| self.added_columns_formatted_as_measured(p, later))
            })
            && h.still_as_opened()
            && match later {
                Some(LaterParts::Cards) => h.test_open_edit() || h.test_open_view() || h.static_run_modal_with_record(),
                // 2039 opens its host with OpenEdit only.
                Some(LaterParts::Lists) => h.test_open_edit(),
                None => false,
            }
    }

    /// Whether the Rec of `host` is in its primary key, ascending, not MarkedOnly, and filtered as the probes' routes leave
    /// it: not at all after the test's OpenEdit and OpenView, and by `SetRecFilter` alone for `Page.RunModal(Id, Rec)`, as
    /// 2661's `ReportedSequence` cells pass it.
    fn load_lines_host_view_measured(&self, host: &St) -> bool {
        let rec = self.page_rec(host);
        let Ok(table) = self.table(&rec) else {
            return false;
        };
        let r = rec.borrow();
        let pk = &table.keys[0];
        // The filter `SetRecFilter` puts on field `p`: group 0, both ends the value Rec holds.
        let on_the_held_value = |p: usize| {
            let held = &r.fields[p];
            r.filters.iter().any(|f| match &f.expr {
                FilterExpr::Range(Some(a), Some(b)) => {
                    f.field == p && f.group == 0 && a.identical(held) && b.identical(held)
                }
                _ => false,
            })
        };
        let rec_filter = r.filters.len() == pk.len() && pk.iter().all(|&p| on_the_held_value(p));
        let filtered_as_the_route = if host.borrow().modal {
            rec_filter
        } else {
            r.filters.is_empty()
        };
        filtered_as_the_route
            && r.decimal_cut_filters.is_empty()
            && !r.marked_only
            && r.key == 0
            && r.adhoc.is_none()
            && r.ascending
            && r.field_descending == 0
    }

    /// Whether page `object` is the lines of its host (object `host`): a page of the host's app with the load lines' facts and
    /// one extension of another app, as both probes have them.
    fn own_lines_measured(&self, object: usize, host: usize) -> bool {
        let engine = self.engine();
        let objects = &engine.program.objects;
        objects[object].app == objects[host].app
            && load_lines_measured(&engine, object)
            && objects[object].page.as_ref().is_some_and(|p| p.extensions.len() == 1)
            // Corpus PR 2661's added columns declare AutoFormatType, which the part reads of 2039 do not.
            && lines_extension_measured(&engine, object, &["autoformattype"])
            && !engine.events.any_subscriber_of(object)
    }

    /// Whether the columns the extension adds to the lines page `object` declare AutoFormatType as the cells of `later`'s
    /// probe do: 0 or 2 next to 2661's CardParts, none next to 2039's ListParts.
    fn added_columns_formatted_as_measured(&self, object: usize, later: Option<LaterParts>) -> bool {
        let engine = self.engine();
        let Some(page) = engine.program.objects[object].page.as_ref() else {
            return false;
        };
        page.controls
            .iter()
            .filter(|c| c.owner.is_some())
            .filter_map(|c| c.prop("autoformattype"))
            .all(|v| {
                later == Some(LaterParts::Cards) && matches!(v, al_ir::PropVal::Lit(v) if matches!(v.trim(), "0" | "2"))
            })
    }

    /// The probe whose later parts page `object`, added by the host extension `extension`, is one of.
    fn load_later_part(&self, object: usize, extension: usize) -> Option<LaterParts> {
        let engine = self.engine();
        let objects = &engine.program.objects;
        let o = &objects[object];
        let page = o.page.as_ref()?;
        if o.app != objects[extension].app || !page.extensions.is_empty() || engine.events.any_subscriber_of(object) {
            return None;
        }
        if part_page_measured(&engine, object, PartShape::OwnListPart) || load_lines_measured(&engine, object) {
            return Some(LaterParts::Lists);
        }
        chart_card_measured(&engine, object).then_some(LaterParts::Cards)
    }
}

/// The probes' hosts declare no property but these.
fn host_properties_measured(properties: &[(String, String)]) -> bool {
    properties.iter().all(|(n, _)| {
        ["applicationarea", "caption", "pagetype", "sourcetable", "usagecategory"]
            .iter()
            .any(|p| n.eq_ignore_ascii_case(p))
    })
}
