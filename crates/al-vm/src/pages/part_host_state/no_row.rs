//! What a part linked by `const(..)` shows when its host cannot give it a row (al-runner issue 11290). The `const`
//! filter does not read the host, so without this the part finds its lines also where BC shows none. Entry points:
//! `keep_no_row_on_recordless_host` (`sync_part`) and `const_card_part_no_row` (`TestField.Editable()`).
//!
//! BC's rules, the same on BC 27.5, 28.5 and 29.0 (assumption const-part-shows-no-row, until the corpus pins the probe:
//! PartUnderGroupRowState.al, codeunit 81132, corpus PR 2588):
//! - a Card or Document host on no record shows no row in a part, also one linked by `const(..)` to a value a line has
//!   (KPlain_NoHost_OpenView, DPlain_NoHost_OpenEdit `PlainCst.row N`). A field-linked part shows none there already: the
//!   blank value of the host selects no line of the probe;
//! - a `const`-linked CardPart that shows no row reads `Editable()` No for every field bound to its record (KPlain_OpenEdit
//!   `PlainCCstN NYNYNY...`, Ctl_OpenEdit `CCstN`), and so does an unlinked one with `Editable = true` on a Card without a
//!   source table (Ctl_Empty_OpenEdit `CardTrue`). Field-linked and plain unlinked ones are `part_host_says_no`'s.

use super::*;
use al_builtins::filter::{FieldFilter, FilterExpr};
use al_builtins::record_op::RecordOp;

/// The filter group of the filter that leaves a part without rows. No `FilterGroup(..)` of AL reads or writes it, so the
/// part's own filters read as before.
const NO_ROW_GROUP: i32 = -2;

impl PartControl {
    /// The part controls the `const` cells have: a Card or a Document, every link a `const(..)`, without a property or
    /// with a literal `Editable = true` or `Enabled = true`, not added by a page extension.
    fn const_cells(&self) -> bool {
        (self.card_host || self.document_host)
            && self.link == Link::Const
            && matches!(self.props, Props::None | Props::EditableTrue | Props::EnabledTrue)
            && !self.extension
    }

    /// An unlinked part with a literal `Editable = true` on a Card without a source table (Ctl_Empty_OpenEdit `CardTrue`).
    fn unlinked_true_cells(&self) -> bool {
        self.card_host
            && !self.host_has_source
            && self.link == Link::None
            && self.props == Props::EditableTrue
            && !self.extension
    }
}

impl Session {
    /// Called as part `child` reads its rows again: leaves it without rows while its host stands on no record, and gives
    /// them back as the host has one. Field `field` is one the part's link filters.
    pub(in crate::pages) fn keep_no_row_on_recordless_host(
        &mut self,
        child: &St,
        field: Option<usize>,
    ) -> Result<(), Signal> {
        let none = match field {
            Some(f) if self.recordless_host_part(child)? => Some(f),
            _ => None,
        };
        let rec = self.page_rec(child);
        let mut r = rec.borrow_mut();
        r.filters.retain(|f| f.group != NO_ROW_GROUP);
        if let Some(field) = none {
            al_builtins::assumptions::assume(Assumption::ConstPartShowsNoRow);
            r.filters.push(FieldFilter {
                typed_equal_ends: false,
                lang: al_builtins::filter::filter_language(),
                field,
                // No alternative: matches no row.
                expr: FilterExpr::Or(Vec::new()),
                group: NO_ROW_GROUP,
            });
        }
        Ok(())
    }

    /// New() on a part a host on no record left without rows finds its rows again: no cell calls New() there, so what
    /// follows keeps the earlier answer.
    pub(in crate::pages) fn forget_no_row(&mut self, st: &St) {
        if self.has_source(st) {
            self.page_rec(st)
                .borrow_mut()
                .filters
                .retain(|f| f.group != NO_ROW_GROUP);
        }
    }

    /// Whether part `child` would find lines of its `const(..)` link on a host that stands on no record. Only the test's
    /// OpenEdit and OpenView are measured there; a part with its own OnFindRecord or OnNextRecord finds its rows itself and
    /// is not measured.
    fn recordless_host_part(&mut self, child: &St) -> Result<bool, Signal> {
        let Some(pc) = self.measured_host_part(child, false) else {
            return Ok(false);
        };
        let h = pc.host.borrow();
        let measured = pc.const_cells()
            && pc.host_has_source
            && h.cursor == Cursor::None
            && (h.test_open_edit() || h.test_open_view());
        drop(h);
        Ok(measured
            && !self.declares(child, "onfindrecord")
            && !self.declares(child, "onnextrecord")
            // Only where a line matches is the answer another than without the filter.
            && self.part_has_a_line(child)?)
    }

    fn part_has_a_line(&mut self, child: &St) -> Result<bool, Signal> {
        let rec = self.page_rec(child);
        let probe = Rc::new(RefCell::new(rec.borrow().clone()));
        probe.borrow_mut().filters.retain(|f| f.group != NO_ROW_GROUP);
        self.ret_used = true;
        let found = self.record_op(RecordOp::FindFirst, &probe, &mut [])?;
        Ok(matches!(found, Value::Boolean(true)))
    }

    /// Whether field `read` of part `st` belongs to a CardPart of these cells that shows no row and is bound to its record.
    pub(in crate::pages) fn const_card_part_no_row(&self, st: &St, read: usize) -> bool {
        let engine = self.engine();
        let control = &page_of(&engine, st).controls[read];
        let record_field = control.kind == ir::ControlKind::Field && matches!(control.binding, ir::Binding::Field(_));
        drop(engine);
        record_field
            && st.borrow().cursor == Cursor::None
            && self
                .measured_host_part(st, false)
                .is_some_and(|pc| !pc.list_part && (pc.const_cells() || pc.unlinked_true_cells()))
    }
}
