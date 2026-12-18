//! Whether a list whose repeater says `Editable` shows the blank new-row line.

use super::*;

/// What the `Editable` of the page's repeater says about the blank new-row line.
#[derive(Clone, Copy, PartialEq, Eq, Debug)]
pub(in crate::pages) enum RepeaterLine {
    /// No repeater says Editable, or it says the literal `true`: the page decides as before.
    Free,
    /// The repeater's Editable is false: no new-row line.
    Denied,
    /// The repeater's Editable is an expression the page's variables alone do not decide (a procedure call, a field): not pinned.
    Unknown,
}

impl Session {
    /// The value of the repeater's `Editable`, evaluated now, decides whether the new-row line shows (corpus branch
    /// al-runtime-rs-staging-y65 eefaf01b, pages/readonly-repeater/Y65ReadOnlyRepeater.al, al-runner issue 6674):
    /// - `Editable = false` (:255 List, :422 Worksheet, :443 ListPart in a Card) and a page variable that is false (:297): no
    ///   line, Next on the last row answers false and stays there;
    /// - a page variable that is true (:339): the line shows, as on a repeater without the property.
    ///
    /// An expression of the page's variables, constants and operators is taken by its value; any other expression (a procedure
    /// call, a field of Rec) is not pinned (`Unknown`, refused where the line would show).
    pub(in crate::pages) fn repeater_line(&mut self, st: &St) -> Result<RepeaterLine, Signal> {
        let engine = self.engine();
        let Some(idx) = page_of(&engine, st).controls.iter().position(|c| {
            c.kind == ir::ControlKind::Repeater
                && match c.prop("editable") {
                    Some(ir::PropVal::Lit(v)) => !v.trim().eq_ignore_ascii_case("true"),
                    Some(_) => true,
                    None => false,
                }
        }) else {
            return Ok(RepeaterLine::Free);
        };
        let literal = matches!(
            page_of(&engine, st).controls[idx].prop("editable"),
            Some(ir::PropVal::Lit(_))
        );
        drop(engine);
        if !literal && self.prop_global_slots(st, idx, "editable").is_none() {
            return Ok(RepeaterLine::Unknown);
        }
        Ok(if self.prop_bool_now(st, idx, "editable", true)? {
            RepeaterLine::Free
        } else {
            RepeaterLine::Denied
        })
    }

    /// TestPage.Editable(): the page's own editability, except that a Worksheet whose repeater says Editable = false answers
    /// Yes when it is opened with OpenView (corpus:"LT Y65 RO Tests"/WalkWorksheet `view two rows`
    /// `editable=No/Yes`). A Worksheet opened for view with an editable repeater is not pinned and keeps the earlier answer.
    pub(in crate::pages) fn test_page_editable(&mut self, st: &St) -> Result<bool, Signal> {
        self.refuse_unpinned_lookup_editable(st)?;
        // A part in the FactBoxes area (`factbox_part_editable`).
        if let Some(b) = self.factbox_part_editable(st) {
            return Ok(b);
        }
        if self.page_editable(st) {
            return Ok(true);
        }
        let object = st.borrow().object as usize;
        let worksheet = self.engine.object_facts[object].page_type == Some(al_ir::PageType::Worksheet);
        let only_view = {
            let s = st.borrow();
            s.mode == PageMode::View && !s.editable_off && !s.lookup && s.host.is_none()
        };
        let page_says_read_only = self.engine().program.objects[object]
            .properties
            .iter()
            .any(|(k, v)| k.eq_ignore_ascii_case("Editable") && v.trim().eq_ignore_ascii_case("false"));
        Ok(worksheet && only_view && !page_says_read_only && self.repeater_line(st)? == RepeaterLine::Denied)
    }

    /// A page opened for edit over an empty view whose repeater's Editable is false, the literal or a page variable that is
    /// false, runs OnNewRecord and OnAfterGetCurrRecord once on a blank record at the open, as a Card does, and shows no row.
    /// - A List (corpus:"LT Y42 Nr Repeater Editable"/NrEd_ListRepeaterFalse_Empty `log open` = `new;agcr ;`,
    ///   corpus:"LT Y42 Nr Repeater Editable"/NrEd_ListRepeaterVarFalse_Empty `open editable=No;new;agcr ;`).
    /// - A Worksheet or a ListPlus page whose own Editable is not false (assumption `blank-row-repeater-editable`, corpus branch
    ///   p1218-blank-row-editable, W_E5, P_E5: one run, `Init;Open;New`; the repeater's Editable decides only whether a second
    ///   run follows) and whose frame is the measured one (`new_record_frame_measured`).
    pub(in crate::pages) fn blank_landing_of_denied_repeater(&mut self, st: &St) -> Result<bool, Signal> {
        let object = st.borrow().object as usize;
        let page_type = self.engine.object_facts[object].page_type.clone();
        let shape = {
            let s = st.borrow();
            s.mode == PageMode::Edit && s.host.is_none() && !s.new_line
        } && self.tree_indentation(st).is_none()
            && self.has_source(st);
        if !shape || self.repeater_line(st)? != RepeaterLine::Denied {
            return Ok(false);
        }
        match page_type {
            Some(al_ir::PageType::List) => Ok(true),
            Some(al_ir::PageType::Worksheet | al_ir::PageType::ListPlus) => {
                let measured = !st.borrow().lookup && self.page_editable(st) && self.new_record_frame_measured(st);
                if measured {
                    al_builtins::assumptions::assume(al_builtins::assumptions::Assumption::BlankRowRepeaterEditable);
                }
                Ok(measured)
            }
            _ => Ok(false),
        }
    }
}
