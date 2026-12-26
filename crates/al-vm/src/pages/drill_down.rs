//! `TestField.DrillDown()` on a control with no OnDrillDown trigger: which page opens, on which rows and in which mode.
//!
//! A FlowField opens the control's `DrillDownPageId`, else the one of its CalcFormula's table, and the formula's conditions are
//! filters in group 0 of that page's Rec. A field with a stored value opens the control's `DrillDownPageId` on every row.
//! `Session::drill_down_without_trigger` is the entry point.

use super::*;
use al_builtins::assumptions::{Assumption, assume};
use al_builtins::record_op::RecordOp;

/// The page of the program that a page property names, by name or by id.
fn page_named(engine: &Engine, name: &str) -> Option<usize> {
    engine.program.objects.heads().iter().position(|o| {
        o.is_kind(al_ir::ObjKind::Page)
            && (o.name.eq_ignore_ascii_case(name) || o.id.is_some_and(|i| i.to_string() == name))
    })
}

impl Session {
    /// `TestField.DrillDown` on control `idx`, which has no OnDrillDown trigger; `control_page` is its `DrillDownPageId`. The
    /// page opens non-modally, a `PageHandler` or a Trap() answers it, and the control keeps its value
    /// (corpus:"LT P113 Lookups Page"/P113_LK_DrilldownNonModal; corpus:"LT P123 DrillPage Tests"/P123_DrillDownPageIdFromExtension,
    /// the property set by a page extension's modify block).
    pub(super) fn drill_down_without_trigger(
        &mut self,
        st: &St,
        idx: usize,
        control_page: Option<String>,
    ) -> Result<Value, Signal> {
        // On a request page nothing opens and nothing is raised (corpus:"LT BJ Dd Tests"/RequestPage_DrillDownPageId).
        if control_page.is_some() && self.is_request_page(st) {
            return Ok(Value::Null);
        }
        let engine = self.engine();
        let control = page_of(&engine, st).controls[idx].name.clone();
        let flow_field = self.control_field(st, idx).filter(|f| !f.stored);
        // The CalcFormula table's page is the fallback (corpus:"LT PX Nav Tests"/PX_DrillDowns `DdFlow`).
        let table_page = match &flow_field {
            Some(f) => match &f.calc {
                Some(calc) => {
                    effective_prop(&engine, calc.table, "DrillDownPageId")?.map(|v| v.trim_matches('"').to_string())
                }
                None => {
                    return unsupported(format!(
                        "TestField.DrillDown on FlowField control {control} without a CalcFormula (not pinned)"
                    ));
                }
            },
            None => None,
        };
        // No page on the control and none on the CalcFormula's table: a fixed platform error with the code MethodNotSupported
        // (corpus:"LT BJ Dd Tests"/RequestPage_DrillDownPageId, corpus:"LT U Page Props Tests"/PageExt_DrillDownOnAndOff).
        let Some(target) = control_page.or(table_page) else {
            if flow_field.is_some() {
                assume(Assumption::DrillDownPageRowsAndMode);
            }
            return Err(error_code(
                "The NavDrilldownAction method is not supported.",
                "MethodNotSupported",
            ));
        };
        let Some(page_object) = page_named(&engine, &target) else {
            if names_uncompiled_page(&engine, &target) {
                return unsupported(format!(
                    "the DrillDownPageId of control {control} is page {target}, which belongs to a dependency app and was not compiled (no code the workspace reaches uses it)"
                ));
            }
            return unsupported(format!(
                "the DrillDownPageId {target} of control {control} names no page of the workspace"
            ));
        };
        let related = Rc::new(RefCell::new(PageState::closed(page_object as u32)));
        self.page_instance(&related)?;
        let rows = match &flow_field {
            Some(_) => self.flow_field_rows(st, idx, &related)?,
            None => None,
        };
        let measured = rows.is_some() || (flow_field.is_none() && self.opens_on_every_row(st, idx));
        // A page over one row at most opens as it always did, for edit; so does a page without a source table.
        if rows.is_some() || (self.has_source(&related) && self.has_rows_to_choose(&related)?) {
            if !measured {
                return unsupported(format!(
                    "DrillDown on control {control} onto a table with more than one row (which rows page {target} shows is not pinned)"
                ));
            }
            self.opens_for_view(&related)?;
            assume(Assumption::DrillDownPageRowsAndMode);
        }
        st.borrow_mut().refresh.cancel();
        self.run_page_ui(&related, rows, false)?;
        self.run_refresh(st)?;
        Ok(Value::Null)
    }

    /// A blank record of the source table of the page a FlowField's drill-down opens, with the conditions of the CalcFormula as
    /// filters in group 0: a const, a filter, the host's value and the host's flow filter alike; a flow filter that is not set
    /// and a blank `field(filter())` add none (drill-down cells `Cnt_*`, `Sum_*`, `Mn_*`, `Mx_*`, `Avg_*`, `CntFF_*`, `Ext_No`).
    /// `None` for a page over another table than the formula's.
    fn flow_field_rows(&mut self, st: &St, idx: usize, related: &St) -> Result<Option<Rec>, Signal> {
        let engine = self.engine();
        let ir::Binding::Field(pos) = page_of(&engine, st).controls[idx].binding else {
            return Ok(None);
        };
        let host = self.page_rec(st);
        let table = host.borrow().table as usize;
        self.check_calc_field(table, pos)?;
        let fields = |t: usize| &engine.program.objects[t].table.as_ref().expect("table").fields;
        let calc = fields(table)[pos].calc.as_ref().expect("checked by check_calc_field");
        if !self.has_source(related) || self.page_rec(related).borrow().table as usize != calc.table {
            return Ok(None);
        }
        // BC reads the host's FlowField without calculating it where the page shows no control of it (cell `Fl_OnFlowField`: a
        // blank value); with a control it is not measured.
        let reads_flow_field = calc.conds.iter().any(|c| {
            !fields(calc.table)[c.field].stored
                || matches!(&c.value, ir::CalcValue::Field(q) | ir::CalcValue::FieldFilter(q)
                    if !fields(table)[*q].stored && !fields(table)[*q].flow_filter)
        });
        if reads_flow_field || host.borrow().company.is_some() {
            return unsupported(format!(
                "TestField.DrillDown on FlowField control {} whose CalcFormula has a condition on a FlowField, or whose record is of another company (the rows its page shows are not pinned)",
                page_of(&engine, st).controls[idx].name
            ));
        }
        let filters = self.calc_filters(&host, calc, &mut Vec::new())?;
        let mut rows = self.fresh_record(calc.table as u32, false);
        rows.filters = filters.into();
        Ok(Some(Rc::new(RefCell::new(rows))))
    }

    /// Whether a drill-down on a field with a stored value shows every row of the page, whatever the field's type, value and
    /// TableRelation (corpus:"LT PX Nav Tests"/PX_DrillDowns `DdNoRel`, `DdRel`; drill-down cells `Pl_*`, `Li_*`). Where another
    /// control over the same field names no page BC raises instead (cells `Plain_*`, `Pl_Rel_*`): not measured in full.
    fn opens_on_every_row(&self, st: &St, idx: usize) -> bool {
        let engine = self.engine();
        let controls = &page_of(&engine, st).controls;
        let ir::Binding::Field(pos) = controls[idx].binding else {
            return false;
        };
        controls
            .iter()
            .filter(|c| matches!(c.binding, ir::Binding::Field(p) if p == pos))
            .all(|c| c.prop("drilldownpageid").is_some())
    }

    /// Whether the table of `page` holds more than one row.
    fn has_rows_to_choose(&mut self, page: &St) -> Result<bool, Signal> {
        let probe = Rc::new(RefCell::new(self.page_rec(page).borrow().clone()));
        let rows = self.record_op(RecordOp::Count, &probe, &mut [])?;
        Ok(!matches!(rows, Value::Integer(n) if n <= 1))
    }

    /// A List, a ListPlus and a Card that a drill-down opens open for view, a Worksheet opens for edit: `CurrPage.Editable()`
    /// and the TestPage's `Editable()` (drill-down cells `Cnt_Ctl`, `Cnt_LPlus`, `Cnt_Card`, `Cnt_WS`, `Pl_LPlus`, `Pl_Card`,
    /// `Pl_WS`, `Cue_Trap`). Another page type is not measured.
    fn opens_for_view(&self, related: &St) -> Result<(), Signal> {
        let object = related.borrow().object as usize;
        let for_view = match self.engine.object_facts[object].page_type_lower() {
            "list" | "listplus" | "card" => true,
            "worksheet" => false,
            other => {
                return unsupported(format!(
                    "a drill-down that opens a {other} page (whether it opens for view is not pinned)"
                ));
            }
        };
        related.borrow_mut().opens_for_view = for_view;
        Ok(())
    }
}
