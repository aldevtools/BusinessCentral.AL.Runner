//! `TestField.ShowMandatory()`: what a control's `ShowMandatory` property, or its absence, answers. Entry point:
//! `test_control_show_mandatory`. An expression is answered only where the probe measures it (assumption
//! `computed-show-mandatory`); every other one keeps the refusal.
use super::*;
use al_builtins::assumptions::{Assumption, assume};
use al_builtins::value::RtType;

const NOT_EVALUATED: &str = "control property showmandatory: an expression the test client does not evaluate";
const NEXT_TO_COMPUTED: &str = "ShowMandatory of a control next to a computed ShowMandatory on the same field";

/// Whether `e` has only constants, the loads `load` accepts, `and`, `or`, `not` and comparisons. `xor` is not served: BC
/// does not compile it in a control expression (al-runner 12096). A call is not served: what BC does with one in
/// `ShowMandatory` is not measured.
fn served(e: &ir::Expr, load: &impl Fn(&ir::Place) -> bool) -> bool {
    use ir::BinOp::{And, Eq, Ge, Gt, Le, Lt, Ne, Or};
    match e {
        ir::Expr::Const(_) => true,
        ir::Expr::Load(place) => load(place),
        ir::Expr::Unary(ir::UnOp::Not, a) | ir::Expr::Convert(_, a) => served(a, load),
        ir::Expr::Binary(And | Or | Eq | Ne | Lt | Le | Gt | Ge, a, b) => served(a, load) && served(b, load),
        _ => false,
    }
}

/// Whether `e` reads a variable of the page, not only fields and constants.
fn reads_variable(e: &ir::Expr) -> bool {
    match e {
        ir::Expr::Load(ir::Place::Global(_)) => true,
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
            // TestPage_Members_ShowMandatoryHideValue_Defaults `name_showmandatory` Yes next to `ShowMandatoryField`). For a
            // control bound to something else than a table field the answer is not pinned. Without the property the answer
            // is Yes when the page says nothing about that field (TestPage_Members_ShowMandatoryHideValue_Defaults).
            None => match control.binding {
                ir::Binding::Field(pos) => self.unmarked_shows_mandatory(st, idx, pos),
                _ => {
                    unsupported("ShowMandatory of a control that is no table field, without the property (not pinned)")
                }
            },
            Some(ir::PropVal::Lit(l)) => lit_bool("showmandatory", l),
            // An expression is evaluated when the test reads it, for the row the TestPage stands on
            // (corpus-pr2872:"PGC ShowMand Tests"). An earlier control on the same table field with
            // `ShowMandatory = true` still marks the control (`SibTrueVarCtl` Yes while its own expression is false); a
            // later one is not measured.
            Some(prop) => {
                let binding = match control.binding {
                    ir::Binding::Field(pos) => Some(pos),
                    _ => None,
                };
                let own = self.show_mandatory_expression(st, idx, prop)?;
                let Some(pos) = binding.filter(|_| !own) else {
                    return Ok(own);
                };
                for (i, c) in page.controls.iter().enumerate() {
                    if matches!(c.binding, ir::Binding::Field(p) if p == pos)
                        && let Some(ir::PropVal::Lit(l)) = c.prop("showmandatory")
                        && lit_bool("showmandatory", l)?
                    {
                        return if i < idx { Ok(true) } else { unsupported(NOT_EVALUATED) };
                    }
                }
                Ok(false)
            }
        }
    }

    /// Control `idx` on table field `pos` states no ShowMandatory: Yes when another control of that field has
    /// `ShowMandatory = true`. A computed one there is refused, except on a Card where it comes first and no control
    /// has `true` (corpus-pr2872:"PGC ShowMand Tests" `SibCtl` No after `VarCtl`).
    fn unmarked_shows_mandatory(&self, st: &St, idx: usize, pos: usize) -> Result<bool, Signal> {
        let engine = self.engine();
        let (mut any, mut computed, mut later) = (false, false, false);
        for (i, c) in page_of(&engine, st).controls.iter().enumerate() {
            if !matches!(c.binding, ir::Binding::Field(p) if p == pos) {
                continue;
            }
            match c.prop("showmandatory") {
                None => {}
                Some(ir::PropVal::Lit(l)) => any |= lit_bool("showmandatory", l)?,
                Some(_) => {
                    computed = true;
                    later |= i > idx;
                }
            }
        }
        if computed {
            if any || later || !self.is_card(st) {
                return unsupported(NEXT_TO_COMPUTED);
            }
            assume(Assumption::ComputedShowMandatory);
        }
        Ok(any)
    }

    /// The value of the expression `prop` of control `idx`.
    fn show_mandatory_expression(&mut self, st: &St, idx: usize, prop: &ir::PropVal) -> Result<bool, Signal> {
        let engine = self.engine();
        let page_object = st.borrow().object as usize;
        let (object, routine) = match prop {
            ir::PropVal::Routine(r) => (page_of(&engine, st).controls[idx].owner.unwrap_or(page_object), *r),
            ir::PropVal::Ext(e, r) => (*e, *r),
            ir::PropVal::Lit(l) => return lit_bool("showmandatory", l),
        };
        let body: &[ir::Stmt] = &engine.program.objects[object].routines[routine].body;
        let [ir::Stmt::Exit(Some(e))] = body else {
            return unsupported(NOT_EVALUATED);
        };
        if !self.show_mandatory_page_measured(st, object != page_object)
            || !served(e, &|place| self.show_mandatory_load_measured(st, idx, object, place))
        {
            return unsupported(NOT_EVALUATED);
        }
        assume(Assumption::ComputedShowMandatory);
        // Fields are read from the row the page stands on. A variable on a repeater row follows `row_prop_bool`.
        if reads_variable(e) {
            self.row_prop_bool(st, idx, "showmandatory", false)
        } else {
            self.prop_bool_now(st, idx, "showmandatory", false)
        }
    }

    /// Whether page `st` is of a type the probe evaluates an expression on: a Card, List, ListPart or Worksheet, and
    /// for an expression a page extension declares (`extension`) a Card. A request page and every other page type keep
    /// the refusal.
    fn show_mandatory_page_measured(&self, st: &St, extension: bool) -> bool {
        let object = st.borrow().object as usize;
        !self.is_request_page(st)
            && match &self.engine.object_facts[object].page_type {
                Some(al_ir::PageType::Card) => true,
                Some(al_ir::PageType::List | al_ir::PageType::Worksheet) => !extension,
                Some(al_ir::PageType::Other(t)) => !extension && t == "listpart",
                _ => false,
            }
    }

    /// Whether the expression of control `idx`, a routine of `object`, may read `place`.
    ///
    /// A page variable: a Boolean, and on a Worksheet also an Integer or a Text[30]. A field of the page's record that
    /// some control of the page shows, not from a page extension: on a Worksheet (with xRec too) from a control bound to
    /// no field; on a Card, List or ListPart from a control bound to a table field, since with another control BC does
    /// not open a Card ("The identifier 'Qty' could not be found.", Card_Operators). The field is a Boolean, on a Card
    /// also an Integer, on a Worksheet also an Integer, a Text[30] or a count FlowField.
    fn show_mandatory_load_measured(&self, st: &St, idx: usize, object: usize, place: &ir::Place) -> bool {
        let engine = self.engine();
        let page = page_of(&engine, st);
        let page_object = st.borrow().object as usize;
        let worksheet = engine.object_facts[page_object].page_type == Some(al_ir::PageType::Worksheet);
        let o = &engine.program.objects[object];
        let (record, field) = match place {
            ir::Place::Global(g) => {
                return o.globals.get(*g).is_some_and(|s| {
                    s.ty == RtType::Boolean || worksheet && matches!(s.ty, RtType::Integer | RtType::Text(Some(30)))
                });
            }
            ir::Place::Field(record, field) => (record, *field),
            _ => return false,
        };
        let of_page = matches!(**record, ir::Place::Global(g)
            if Some(g) == o.rec_slot || worksheet && Some(g) == o.xrec_slot);
        let bound = matches!(page.controls[idx].binding, ir::Binding::Field(_));
        let shown = page
            .controls
            .iter()
            .any(|c| matches!(c.binding, ir::Binding::Field(p) if p == field));
        if object != page_object || !of_page || !shown || bound == worksheet {
            return false;
        }
        let card = self.is_card(st);
        self.page_source_table(st)
            .and_then(|t| engine.program.objects[t].table.as_ref())
            .and_then(|t| t.fields.get(field))
            .is_some_and(|f| {
                let integer = f.ty == RtType::Integer && (card || worksheet);
                let plain = f.ty == RtType::Boolean || integer || worksheet && f.ty == RtType::Text(Some(30));
                let counted = worksheet
                    && f.ty == RtType::Integer
                    && f.properties.iter().any(|(n, v)| {
                        n.eq_ignore_ascii_case("calcformula") && v.to_ascii_lowercase().starts_with("count(")
                    });
                plain && f.properties.is_empty() || counted
            })
    }
}
