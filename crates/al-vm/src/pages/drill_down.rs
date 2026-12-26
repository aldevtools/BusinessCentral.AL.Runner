//! `TestField.DrillDown()` on a control with no OnDrillDown trigger: which page opens, on which rows and in which mode.
//!
//! A FlowField opens the control's `DrillDownPageId`, else the one of its CalcFormula's table, and the formula's conditions are
//! filters in group 0 of that page's Rec. A field with a stored value opens the control's `DrillDownPageId` on every row.
//! `Session::drill_down_without_trigger` is the entry point.

use super::*;
use al_builtins::assumptions::{Assumption, assume};
use al_builtins::filter::FilterExpr;
use al_builtins::record_op::RecordOp;

/// The page of the program that a page property names, by name or by id.
fn page_named(engine: &Engine, name: &str) -> Option<usize> {
    engine.program.objects.heads().iter().position(|o| {
        o.is_kind(al_ir::ObjKind::Page)
            && (o.name.eq_ignore_ascii_case(name) || o.id.is_some_and(|i| i.to_string() == name))
    })
}

fn method_not_supported() -> Signal {
    error_code("The NavDrilldownAction method is not supported.", "MethodNotSupported")
}

/// What [`Session::control_rule`] says of a control that names a `DrillDownPageId`.
#[derive(Clone, Copy)]
enum ControlRule {
    /// Its page opens.
    Opens,
    /// "The NavDrilldownAction method is not supported."
    Raises,
    /// Nothing opens and nothing is raised.
    Nothing,
    /// No cell: the page opens where it shows one row at most.
    Unmeasured,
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
        let named_on_control = control_page.is_some();
        // A FlowField does not follow this rule (cell `BareP`).
        let rule = match &flow_field {
            None if named_on_control => self.control_rule(st, idx),
            _ => ControlRule::Unmeasured,
        };
        match rule {
            ControlRule::Raises => {
                assume(Assumption::DrillDownPageRowsAndMode);
                return Err(method_not_supported());
            }
            ControlRule::Nothing => {
                assume(Assumption::DrillDownPageRowsAndMode);
                return Ok(Value::Null);
            }
            ControlRule::Opens | ControlRule::Unmeasured => {}
        }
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
            return Err(method_not_supported());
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
        let many = self.has_source(&related) && self.has_rows_to_choose(&related)?;
        // Where the control names the page and its table holds one row at most, that page opens unfiltered and for edit
        // without any rule below. A field's TableRelation is not part of this.
        let relation = page_of(&engine, st).controls[idx].prop("tablerelation").is_some()
            || self.control_field(st, idx).is_some_and(|f| f.relation);
        let plain_edit = named_on_control && !relation && !many;
        // A field with a stored value keeps that answer: BC opens a List and a Card for view, which only the mode tells.
        let serve = match (&flow_field, rule) {
            (None, ControlRule::Opens) if !plain_edit && self.has_source(&related) => {
                self.opens_for_view(&related).map(|view| Some((None, view)))
            }
            (Some(_), _) => self.flow_field_answer(st, idx, &related, plain_edit),
            _ => Ok(None),
        };
        let rows = match serve {
            Ok(Some((rows, view))) => {
                related.borrow_mut().opens_for_view = view;
                assume(Assumption::DrillDownPageRowsAndMode);
                rows
            }
            Ok(None) | Err(Signal::Unsupported(_) | Signal::Error(_)) if plain_edit => None,
            Err(refusal) => return Err(refusal),
            Ok(None) => {
                return unsupported(format!(
                    "DrillDown on control {control}: which rows page {target} shows, and in which mode, is not pinned (a table with more than one row, or a TableRelation)"
                ));
            }
        };
        st.borrow_mut().refresh.cancel();
        self.run_page_ui(&related, rows, false)?;
        self.run_refresh(st)?;
        Ok(Value::Null)
    }

    /// The rows and the mode of the page a FlowField's drill-down opens; `None` where the formula's filters have no page to
    /// go to, or where rows and mode are those of `plain_edit`.
    fn flow_field_answer(
        &mut self,
        st: &St,
        idx: usize,
        related: &St,
        plain_edit: bool,
    ) -> Result<Option<(Option<Rec>, bool)>, Signal> {
        let Some(rows) = self.flow_field_rows(st, idx, related)? else {
            return Ok(None);
        };
        let view = self.opens_for_view(related)?;
        let same = plain_edit && !view && rows.borrow().filters.is_empty();
        Ok((!same).then_some((Some(rows), view)))
    }

    /// Which controls of the page decide about a drill-down on the value of control `idx`, which names a page. BC asks the last
    /// control over the same field or variable, in layout order, whether it names a `DrillDownPageId`, and opens the page of
    /// the control the call is on; a control over a variable or an expression that is alone on it opens nothing and raises
    /// nothing (drill-down cells `A1*` to `A7*`, `X1*` to `X3*`, `R1*` to `R5*`, `VarP`, `VarQ`, `ExpP`).
    fn control_rule(&self, st: &St, idx: usize) -> ControlRule {
        let engine = self.engine();
        let controls = &page_of(&engine, st).controls;
        let own = &controls[idx];
        let stored = matches!(own.binding, ir::Binding::Field(_));
        if !stored && !matches!(own.binding, ir::Binding::Var(_) | ir::Binding::Expr(_)) {
            return ControlRule::Unmeasured;
        }
        // A variable and an expression belong to the object that declares the control.
        let mut same = controls
            .iter()
            .filter(|c| c.binding == own.binding && (stored || c.owner == own.owner));
        let count = same.clone().count();
        if same
            .next_back()
            .is_some_and(|last| last.prop("drilldownpageid").is_none())
        {
            ControlRule::Raises
        } else if stored {
            ControlRule::Opens
        } else if count == 1 {
            ControlRule::Nothing
        } else {
            ControlRule::Unmeasured
        }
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
        if calc.conds.iter().any(|c| {
            !fields(calc.table)[c.field].stored
                || matches!(&c.value, ir::CalcValue::FieldFilter(q) if !fields(table)[*q].stored && !fields(table)[*q].flow_filter)
        }) || host.borrow().company.is_some()
        {
            return unsupported(format!(
                "TestField.DrillDown on FlowField control {} whose CalcFormula has a condition on a FlowField, or whose record is of another company (the rows its page shows are not pinned)",
                page_of(&engine, st).controls[idx].name
            ));
        }
        let mut filters = self.calc_filters(&host, calc, &mut Vec::new())?;
        // A condition on a FlowField of the host takes what the host's Rec holds. A visible control of that field has
        // calculated it, which `calc_filters` answers. Without any control it holds what page code calculated, else blank.
        // Where every control of it is hidden BC holds blank unless code calculated it, while this runtime has calculated it
        // either way, so `code_calc` tells them apart (cells `Fl_OnFlowField`, `OnG`, `OnL`, `OnO`, `OnK`, `OnH`, `OnM`,
        // `OnN`, `RecHidden`, `CurrHidden`, `AutoHidden`, `ExtHidden`).
        for c in &calc.conds {
            let ir::CalcValue::Field(q) = c.value else { continue };
            if fields(table)[q].stored || fields(table)[q].flow_filter {
                continue;
            }
            let held = match self.drill_field_shown(st, q)? {
                Some(true) => continue,
                Some(false) if !host.borrow().load.code_calc.contains(&q) => {
                    self.fresh_record(table as u32, false).fields[q].clone()
                }
                _ => host.borrow().fields[q].clone(),
            };
            let held = ops::convert(held, &fields(calc.table)[c.field].ty)?;
            for filter in filters.iter_mut().filter(|f| f.field == c.field) {
                filter.expr = FilterExpr::Eq(held.clone());
            }
        }
        let mut rows = self.fresh_record(calc.table as u32, false);
        rows.filters = filters.into();
        Ok(Some(Rc::new(RefCell::new(rows))))
    }

    /// Whether a control of the page shows field `q` of Rec now; `None` when the page has no control of it.
    fn drill_field_shown(&mut self, st: &St, q: usize) -> Result<Option<bool>, Signal> {
        let engine = self.engine();
        let mut shown = None;
        for (i, c) in page_of(&engine, st).controls.iter().enumerate() {
            if matches!(c.binding, ir::Binding::Field(p) if p == q) {
                if self.control_visible(st, i)? {
                    return Ok(Some(true));
                }
                shown = Some(false);
            }
        }
        Ok(shown)
    }

    /// Whether the table of `page` holds more than one row.
    fn has_rows_to_choose(&mut self, page: &St) -> Result<bool, Signal> {
        let probe = Rc::new(RefCell::new(self.page_rec(page).borrow().clone()));
        let rows = self.record_op(RecordOp::Count, &probe, &mut [])?;
        Ok(!matches!(rows, Value::Integer(n) if n <= 1))
    }

    /// Whether a page a drill-down opens opens for view, by its page type: `CurrPage.Editable()` and the TestPage's
    /// `Editable()` (drill-down cells `Cnt_Ctl`, `Cnt_LPlus`, `Cnt_Card`, `Cnt_WS`, `Pl_LPlus`, `Pl_Card`, `Pl_WS`,
    /// `Cue_Trap`, `Type_*`). Another page type is not measured.
    fn opens_for_view(&self, related: &St) -> Result<bool, Signal> {
        let object = related.borrow().object as usize;
        match self.engine.object_facts[object].page_type_lower() {
            "list" | "listplus" | "card" | "document" => Ok(true),
            "worksheet" | "navigatepage" | "standarddialog" | "confirmationdialog" => Ok(false),
            other => unsupported(format!(
                "a drill-down that opens a {other} page (whether it opens for view is not pinned)"
            )),
        }
    }
}
