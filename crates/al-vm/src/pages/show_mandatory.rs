//! `TestField.ShowMandatory()`: what a control's `ShowMandatory` property, or its absence, answers. Entry point:
//! `test_control_show_mandatory`. An expression is answered only where the probe measures it (assumption
//! `computed-show-mandatory`); every other one keeps the refusal.
use super::*;
use al_builtins::assumptions::{Assumption, assume};
use al_builtins::value::RtType;

const NOT_EVALUATED: &str = "control property showmandatory: an expression the test client does not evaluate";
const NEXT_TO_COMPUTED: &str = "ShowMandatory of a control next to a computed ShowMandatory on the same field";

/// The page types the probe evaluates an expression on (corpus-pr2872:"PGC ShowMand Tests").
#[derive(Clone, Copy, PartialEq, Eq)]
enum Kind {
    Card,
    /// A List or a ListPart.
    List,
    Worksheet,
}

/// Whether `e` has only constants, the loads `load` accepts and the operators a cell has on that kind of page: `not`
/// everywhere; `and` and `>` on a Card; `or`, `=`, `<>` and the orderings on a Worksheet. An ordering stands against an
/// Integer constant (the order of texts is not measured). `xor` is not served: BC does not compile it in a control
/// expression (al-runner 12096). A call is not served: what BC does with one in `ShowMandatory` is not measured.
fn served(e: &ir::Expr, kind: Kind, load: &impl Fn(&ir::Place) -> bool) -> bool {
    use ir::BinOp::{And, Eq, Ge, Gt, Le, Lt, Ne, Or};
    let integer = |e: &ir::Expr| matches!(e, ir::Expr::Const(ir::Const::Integer(_)));
    match e {
        ir::Expr::Const(_) => true,
        ir::Expr::Load(place) => load(place),
        ir::Expr::Unary(ir::UnOp::Not, a) | ir::Expr::Convert(_, a) => served(a, kind, load),
        ir::Expr::Binary(op, a, b) => {
            let measured = match op {
                And => kind == Kind::Card,
                Gt => kind != Kind::List && integer(b),
                Or | Eq | Ne => kind == Kind::Worksheet,
                Lt | Le | Ge => kind == Kind::Worksheet && integer(b),
                _ => false,
            };
            measured && served(a, kind, load) && served(b, kind, load)
        }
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
            // control bound to something else than a table field the answer is not pinned.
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
                let Some(pos) = binding else {
                    return Ok(own);
                };
                let mut marked = None;
                for (i, c) in page.controls.iter().enumerate() {
                    if i == idx || !matches!(c.binding, ir::Binding::Field(p) if p == pos) {
                        continue;
                    }
                    match c.prop("showmandatory") {
                        None => {}
                        Some(ir::PropVal::Lit(l)) => {
                            if lit_bool("showmandatory", l)? {
                                marked = Some(i);
                            }
                        }
                        // Two expressions on one field are not measured.
                        Some(_) => return unsupported(NEXT_TO_COMPUTED),
                    }
                }
                match marked {
                    Some(i) if !own => {
                        if i < idx && self.is_card(st) {
                            Ok(true)
                        } else {
                            unsupported(NOT_EVALUATED)
                        }
                    }
                    _ => Ok(own),
                }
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
                Some(v) => {
                    // An extension's expression there is not measured.
                    later |= !matches!(v, ir::PropVal::Routine(_));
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
        let Some(kind) = self.show_mandatory_kind(st, object != page_object) else {
            return unsupported(NOT_EVALUATED);
        };
        // A Worksheet's cells are controls bound to no field, a List's and a ListPart's controls bound to a field.
        let bound = matches!(page_of(&engine, st).controls[idx].binding, ir::Binding::Field(_));
        if kind == Kind::Worksheet && bound
            || kind == Kind::List && !bound
            || kind == Kind::Card && self.card_does_not_open(st)
            || !served(e, kind, &|place| {
                self.show_mandatory_load_measured(st, object, place, kind, bound)
            })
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

    /// The kind of page `st` when the probe evaluates an expression on it: a Card, List, ListPart or Worksheet, and for
    /// an expression a page extension declares (`extension`) only a Card. `None` (a request page, every other page type)
    /// keeps the refusal.
    fn show_mandatory_kind(&self, st: &St, extension: bool) -> Option<Kind> {
        let object = st.borrow().object as usize;
        if self.is_request_page(st) {
            return None;
        }
        let kind = match &self.engine.object_facts[object].page_type {
            Some(al_ir::PageType::Card) => Kind::Card,
            Some(al_ir::PageType::List) => Kind::List,
            Some(al_ir::PageType::Worksheet) => Kind::Worksheet,
            Some(al_ir::PageType::Other(t)) if t == "listpart" => Kind::List,
            _ => return None,
        };
        (!extension || kind == Kind::Card).then_some(kind)
    }

    /// Whether BC does not open Card `st`: a control bound to no field whose ShowMandatory names a field of the record
    /// ("The identifier 'Qty' could not be found.", corpus-pr2872:"PGC ShowMand Tests" `Card_Operators`). The runner
    /// opens such a page, so no expression on it is answered.
    fn card_does_not_open(&self, st: &St) -> bool {
        let engine = self.engine();
        let page_object = st.borrow().object as usize;
        page_of(&engine, st).controls.iter().any(|c| {
            if matches!(c.binding, ir::Binding::Field(_)) {
                return false;
            }
            let (object, routine) = match c.prop("showmandatory") {
                Some(ir::PropVal::Routine(r)) => (c.owner.unwrap_or(page_object), *r),
                Some(ir::PropVal::Ext(e, r)) => (*e, *r),
                _ => return false,
            };
            let mut reads = false;
            al_ir::types::for_each_expr_post(
                engine.program.objects[object].routines[routine].body.stmts(),
                &mut |e| {
                    reads |= matches!(e, ir::Expr::Load(ir::Place::Field(..)));
                },
            );
            reads
        })
    }

    /// Whether an expression on a `kind` page, a routine of `object` on a control `bound` to a field or not, may read
    /// `place`.
    ///
    /// A page variable: a Boolean, and on a Worksheet also an Integer or a Text without a length. A field of Rec that
    /// some control of the page shows, not from a page extension. On a Card, List or ListPart from a control bound to a
    /// table field: a Boolean, on a Card also an Integer. On a Worksheet: a Boolean, an Integer, a Text[30] or an
    /// unfiltered count FlowField. xRec is not served: no cell has it differ from Rec.
    fn show_mandatory_load_measured(&self, st: &St, object: usize, place: &ir::Place, kind: Kind, bound: bool) -> bool {
        let engine = self.engine();
        let page = page_of(&engine, st);
        let page_object = st.borrow().object as usize;
        let worksheet = kind == Kind::Worksheet;
        let o = &engine.program.objects[object];
        let (record, field) = match place {
            ir::Place::Global(g) => {
                return o.globals.get(*g).is_some_and(|s| {
                    s.ty == RtType::Boolean || worksheet && matches!(s.ty, RtType::Integer | RtType::Text(None))
                });
            }
            ir::Place::Field(record, field) => (record, *field),
            _ => return false,
        };
        let of_page = matches!(**record, ir::Place::Global(g) if Some(g) == o.rec_slot);
        let shown = page
            .controls
            .iter()
            .any(|c| matches!(c.binding, ir::Binding::Field(p) if p == field));
        if object != page_object || !of_page || !shown || !worksheet && !bound {
            return false;
        }
        self.page_source_table(st)
            .and_then(|t| engine.program.objects[t].table.as_ref())
            .and_then(|t| t.fields.get(field))
            .is_some_and(|f| {
                let integer = f.ty == RtType::Integer && kind != Kind::List;
                let plain = f.ty == RtType::Boolean || integer || worksheet && f.ty == RtType::Text(Some(30));
                let counted = worksheet
                    && f.ty == RtType::Integer
                    && f.properties.iter().any(|(n, v)| {
                        let v = v.to_ascii_lowercase();
                        n.eq_ignore_ascii_case("calcformula") && v.starts_with("count(") && !v.contains("where")
                    });
                plain && f.properties.is_empty() || counted
            })
    }
}
