//! `TestField.ShowMandatory()`: what a control's `ShowMandatory` property, or its absence, answers. Entry point:
//! `test_control_show_mandatory`. Corpus: "PGC ShowMand Tests" for an expression.
use super::*;
use al_builtins::assumptions::{Assumption, assume};

/// Whether `e` reads only variables, constants, the record fields `field` accepts, `and`, `or`, `not` and comparisons.
/// `xor` is not served: BC does not compile it in a control expression (al-runner 12096). A call is not served: what BC
/// does with one in `ShowMandatory` is not measured.
fn served(e: &ir::Expr, field: &impl Fn(&ir::Place, usize) -> bool) -> bool {
    use ir::BinOp::{And, Eq, Ge, Gt, Le, Lt, Ne, Or};
    match e {
        ir::Expr::Const(_) => true,
        ir::Expr::Load(ir::Place::Field(record, f)) => field(record, *f),
        ir::Expr::Load(place) => served_place(place),
        ir::Expr::Unary(_, a) | ir::Expr::Convert(_, a) => served(a, field),
        ir::Expr::Binary(And | Or | Eq | Ne | Lt | Le | Gt | Ge, a, b) => served(a, field) && served(b, field),
        _ => false,
    }
}

fn served_place(p: &ir::Place) -> bool {
    matches!(p, ir::Place::Local(_) | ir::Place::Global(_))
}

/// Whether `e` reads a variable of the page, not only fields and constants.
fn reads_variable(e: &ir::Expr) -> bool {
    match e {
        ir::Expr::Load(ir::Place::Global(_) | ir::Place::Local(_)) => true,
        ir::Expr::Unary(_, a) | ir::Expr::Convert(_, a) => reads_variable(a),
        ir::Expr::Binary(_, a, b) => reads_variable(a) || reads_variable(b),
        _ => false,
    }
}

impl Session {
    pub(super) fn test_control_show_mandatory(&mut self, st: &St, idx: usize) -> Result<bool, Signal> {
        let engine = self.engine();
        let page = page_of(&engine, st);
        let control = &page.controls[idx];
        match control.prop("showmandatory") {
            // A label shows no mandatory mark (corpus:"LT PnG Control Kinds"/LabelValueAndCaption `label-mandatory = No`).
            None if matches!(control.binding, ir::Binding::Caption) => Ok(false),
            // ShowMandatory without the property is Yes when another control of the page shows the same table field with
            // ShowMandatory = true, else No (corpus:"LT PnG Find Field"/HideValueAndShowMandatoryLiterals: `PlainGrpCtl` Yes
            // next to `MandatoryCtl` on the same field, `NameCtl` No; corpus:"LT P82 TestField":
            // Properties_DynamicVisible_And_ShowMandatory `no-showmandatory` No; corpus:"PA Page Handler Contracts":
            // TestPage_Members_ShowMandatoryHideValue_Defaults `name_showmandatory` Yes next to `ShowMandatoryField`). A sibling
            // with an expression does not count (corpus-pr2872:"PGC ShowMand Tests" `SibCtl` No). For a control bound to something
            // else than a table field the answer is not pinned. Without the property the answer is Yes when the page says
            // nothing about that field (TestPage_Members_ShowMandatoryHideValue_Defaults).
            None => match control.binding {
                ir::Binding::Field(pos) => self.sibling_shows_mandatory(st, pos),
                _ => {
                    unsupported("ShowMandatory of a control that is no table field, without the property (not pinned)")
                }
            },
            Some(ir::PropVal::Lit(l)) => lit_bool("showmandatory", l),
            // An expression is evaluated when the test reads it, for the row the TestPage stands on (corpus-pr2872:"PGC ShowMand Tests"). A sibling on the same table field with `ShowMandatory = true` still marks the control
            // (`SibTrueVarCtl` Yes while its own expression is false).
            Some(prop) => {
                let binding = match control.binding {
                    ir::Binding::Field(pos) => Some(pos),
                    _ => None,
                };
                let own = self.show_mandatory_expression(st, idx, prop)?;
                match binding {
                    Some(pos) if !own => self.sibling_shows_mandatory(st, pos),
                    _ => Ok(own),
                }
            }
        }
    }

    /// Whether a control of the page on table field `pos` has `ShowMandatory = true`.
    fn sibling_shows_mandatory(&self, st: &St, pos: usize) -> Result<bool, Signal> {
        let engine = self.engine();
        let mut any = false;
        for c in &page_of(&engine, st).controls {
            if matches!(c.binding, ir::Binding::Field(p) if p == pos)
                && let Some(ir::PropVal::Lit(l)) = c.prop("showmandatory")
            {
                any |= lit_bool("showmandatory", l)?;
            }
        }
        Ok(any)
    }

    /// Whether page `st` is of a type the probe evaluates an expression on: a Card, List, ListPart or Worksheet
    /// (corpus-pr2872:"PGC ShowMand Tests"). A request page and every other page type keep the refusal.
    fn show_mandatory_page_measured(&self, st: &St) -> bool {
        let object = st.borrow().object as usize;
        !self.is_request_page(st)
            && match &self.engine.object_facts[object].page_type {
                Some(al_ir::PageType::Card | al_ir::PageType::List | al_ir::PageType::Worksheet) => true,
                Some(al_ir::PageType::Other(t)) => t == "listpart",
                _ => false,
            }
    }

    /// Whether the expression of control `idx` may read field `field` of record `record`: Rec or xRec, a field some
    /// control of the page shows. On a Worksheet the control is bound to no field (corpus-pr2872:"PGC ShowMand Tests"
    /// Worksheet_Operators). On a Card, List or ListPart it is bound to a table field: with another control BC does not
    /// open a Card (Card_Operators, "The identifier 'Qty' could not be found."). There a field with no property is read,
    /// a Boolean, and on a Card an Integer.
    fn show_mandatory_field_measured(&self, st: &St, idx: usize, record: &ir::Place, field: usize) -> bool {
        use al_builtins::value::RtType;
        let engine = self.engine();
        let page = page_of(&engine, st);
        let object = st.borrow().object as usize;
        let o = &engine.program.objects[object];
        let of_page = matches!(*record, ir::Place::Global(g) if Some(g) == o.rec_slot || Some(g) == o.xrec_slot);
        let shown = page
            .controls
            .iter()
            .any(|c| matches!(c.binding, ir::Binding::Field(p) if p == field));
        if !of_page || !shown {
            return false;
        }
        let bound = matches!(page.controls[idx].binding, ir::Binding::Field(_));
        let card = self.is_card(st);
        if engine.object_facts[object].page_type == Some(al_ir::PageType::Worksheet) {
            return !bound;
        }
        let measured = self
            .page_source_table(st)
            .and_then(|t| engine.program.objects[t].table.as_ref())
            .and_then(|t| t.fields.get(field))
            .is_some_and(|f| f.properties.is_empty() && (f.ty == RtType::Boolean || card && f.ty == RtType::Integer));
        bound && measured
    }

    /// The value of the expression `prop` of control `idx`.
    fn show_mandatory_expression(&mut self, st: &St, idx: usize, prop: &ir::PropVal) -> Result<bool, Signal> {
        let engine = self.engine();
        let (object, routine) = match prop {
            ir::PropVal::Routine(r) => (page_of(&engine, st).controls[idx].owner, *r),
            ir::PropVal::Ext(e, r) => (Some(*e), *r),
            ir::PropVal::Lit(l) => return lit_bool("showmandatory", l),
        };
        let object = object.unwrap_or(st.borrow().object as usize);
        let body: &[ir::Stmt] = &engine.program.objects[object].routines[routine].body;
        let [ir::Stmt::Exit(Some(e))] = body else {
            return unsupported("control property showmandatory: an expression the test client does not evaluate");
        };
        if !self.show_mandatory_page_measured(st)
            || !served(e, &|record, field| {
                self.show_mandatory_field_measured(st, idx, record, field)
            })
        {
            return unsupported("control property showmandatory: an expression the test client does not evaluate");
        }
        assume(Assumption::ComputedShowMandatory);
        // Fields are read from the row the page stands on. A variable on a repeater row follows `row_prop_bool`.
        if reads_variable(e) {
            self.row_prop_bool(st, idx, "showmandatory", false)
        } else {
            self.prop_bool_now(st, idx, "showmandatory", false)
        }
    }
}
