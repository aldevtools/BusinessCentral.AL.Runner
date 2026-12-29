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
    List,
    ListPart,
    Worksheet,
}

/// Whether `e` has only constants, the loads `load` accepts and the operators a cell has on that kind of page: `not`
/// everywhere but on a ListPart; `and` and `>` on a Card and a Worksheet; `or`, `=`, `<>` and the other orderings on a Worksheet. `=` and
/// `<>` compare Integers and Texts. An ordering stands against an Integer constant (the order of texts is not measured).
/// `xor` is not served: BC does not compile it in a control expression (al-runner 12096). A call is not served: what BC
/// does with one in `ShowMandatory` is not measured.
fn served(e: &ir::Expr, kind: Kind, load: &impl Fn(&ir::Place) -> Option<RtType>) -> bool {
    use ir::BinOp::{And, Eq, Ge, Gt, Le, Lt, Ne, Or};
    let integer = |e: &ir::Expr| matches!(e, ir::Expr::Const(ir::Const::Integer(_)));
    match e {
        ir::Expr::Const(_) => true,
        ir::Expr::Load(place) => load(place).is_some(),
        ir::Expr::Unary(ir::UnOp::Not, a) => kind != Kind::ListPart && served(a, kind, load),
        ir::Expr::Convert(_, a) => served(a, kind, load),
        ir::Expr::Binary(op, a, b) => {
            let compared = |e: &ir::Expr| compares_integer_or_text(e, load);
            let measured = match op {
                And => matches!(kind, Kind::Card | Kind::Worksheet),
                Gt => matches!(kind, Kind::Card | Kind::Worksheet) && integer(b),
                Or => kind == Kind::Worksheet,
                Eq | Ne => kind == Kind::Worksheet && compared(a) && compared(b),
                Lt | Le | Ge => kind == Kind::Worksheet && integer(b),
                _ => false,
            };
            measured && served(a, kind, load) && served(b, kind, load)
        }
        _ => false,
    }
}

/// The value of a ShowMandatory written as `true` or `false`; `None` for an expression.
fn boolean_literal(v: &ir::PropVal) -> Option<bool> {
    match v {
        ir::PropVal::Lit(l) => lit_bool("showmandatory", l).ok(),
        _ => None,
    }
}

/// Whether `e` is an Integer or a Text, as an operand of `=` and `<>`: the probe compares no other type.
fn compares_integer_or_text(e: &ir::Expr, load: &impl Fn(&ir::Place) -> Option<RtType>) -> bool {
    match e {
        ir::Expr::Const(c) => matches!(c, ir::Const::Integer(_) | ir::Const::Text(_)),
        ir::Expr::Load(place) => matches!(load(place), Some(RtType::Integer | RtType::Text(_))),
        ir::Expr::Convert(_, a) => compares_integer_or_text(a, load),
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
                ir::Binding::Field(pos) => self.unmarked_shows_mandatory(st, pos),
                _ => {
                    unsupported("ShowMandatory of a control that is no table field, without the property (not pinned)")
                }
            },
            Some(v) if boolean_literal(v).is_some() => Ok(boolean_literal(v) == Some(true)),
            // An expression is evaluated when the test reads it, for the row the TestPage stands on
            // (corpus-pr2872:"PGC ShowMand Tests"). An earlier control on the same table field with
            // `ShowMandatory = true` still marks the control (`SibTrueVarCtl` Yes while its own expression is false); a
            // later one is not measured.
            Some(_) => {
                let binding = match control.binding {
                    ir::Binding::Field(pos) => Some(pos),
                    _ => None,
                };
                let own = self.show_mandatory_expression(st, idx)?;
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
                        Some(v) => match boolean_literal(v) {
                            Some(true) => marked = Some(i),
                            Some(false) => {}
                            // Each computed control answers its own expression.
                            None if self.computed_siblings_measured(st, pos) => {}
                            None => return unsupported(NEXT_TO_COMPUTED),
                        },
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
    /// `ShowMandatory = true`. Next to computed ones it is No, whatever they answer, where `computed_siblings_measured`;
    /// any other computed one on that field is refused.
    fn unmarked_shows_mandatory(&self, st: &St, pos: usize) -> Result<bool, Signal> {
        let engine = self.engine();
        let mut any = false;
        for c in page_of(&engine, st).controls.iter() {
            if !matches!(c.binding, ir::Binding::Field(p) if p == pos) {
                continue;
            }
            match c.prop("showmandatory") {
                None => {}
                Some(v) => match boolean_literal(v) {
                    Some(b) => any |= b,
                    None if self.computed_siblings_measured(st, pos) => {
                        assume(Assumption::ComputedShowMandatory);
                        return Ok(false);
                    }
                    None => return unsupported(NEXT_TO_COMPUTED),
                },
            }
        }
        Ok(any)
    }

    /// Whether the controls of table field `pos`, one or more of them computed, stand as a cell has them: a Card that
    /// opens, each control directly in the content area, declared by the page and modified by no extension, with no `Visible` and no
    /// trigger; each ShowMandatory a Boolean page variable alone; and at most one control without the property, after every
    /// computed one (corpus-pr2872:"PGC ShowMand Tests" `VarCtl`, `SibCtl`; corpus-pr2949:"PGC ShowMandSib Tests" and
    /// corpus-pr3057:"PGC ShowMandSib Tests": one, two and five computed, true, false and mixed). A literal ShowMandatory
    /// beside two computed ones is not measured.
    fn computed_siblings_measured(&self, st: &St, pos: usize) -> bool {
        let engine = self.engine();
        let page = page_of(&engine, st);
        if self.show_mandatory_kind(st, false) != Some(Kind::Card) || self.card_does_not_open(st) {
            return false;
        }
        // An extension of another app: a move of its is not recorded.
        let app = |o: usize| engine.program.objects[o].app;
        if page
            .extensions
            .iter()
            .any(|&e| app(e) != app(st.borrow().object as usize))
        {
            return false;
        }
        let mut unmarked = false;
        page.controls
            .iter()
            .enumerate()
            .filter(|(_, c)| matches!(c.binding, ir::Binding::Field(p) if p == pos))
            .all(|(i, c)| {
                // Directly in the content area: no group or repeater around it, and not area(FactBoxes).
                let placed = c.parent.is_none()
                    && !c.factbox
                    && c.owner.is_none()
                    && c.ext_modifies.is_empty()
                    && !c.moved
                    && c.triggers.is_empty()
                    && c.prop("visible").is_none();
                if c.prop("showmandatory").is_none() {
                    // A second control without the property is not measured.
                    if std::mem::replace(&mut unmarked, true) {
                        return false;
                    }
                    return placed;
                }
                placed && !unmarked && self.show_mandatory_is_variable(st, i)
            })
    }

    /// Whether the ShowMandatory of control `idx` is one Boolean page variable.
    fn show_mandatory_is_variable(&self, st: &St, idx: usize) -> bool {
        let engine = self.engine();
        let Some((object, routine)) = self.show_mandatory_routine(st, idx) else {
            return false;
        };
        let o = &engine.program.objects[object];
        let [ir::Stmt::Exit(Some(ir::Expr::Load(ir::Place::Global(g))))] = &o.routines[routine].body[..] else {
            return false;
        };
        o.globals.get(*g).is_some_and(|v| v.ty == RtType::Boolean)
    }

    /// The routine of the `ShowMandatory` expression of control `idx`, with the object it belongs to: the object that
    /// declares the control, or a page extension that changes it. `None` when the expression has none, or when more than
    /// one of these objects has a routine for this text (which one states the property is then not told).
    fn show_mandatory_routine(&self, st: &St, idx: usize) -> Option<(usize, usize)> {
        let engine = self.engine();
        let control = &page_of(&engine, st).controls[idx];
        let Some(ir::PropVal::Lit(text)) = control.prop("showmandatory") else {
            return None;
        };
        let name = ir::show_mandatory_routine_name(text);
        let declares = control.owner.unwrap_or(st.borrow().object as usize);
        let mut objects = vec![declares];
        for e in &control.ext_modifies {
            if !objects.contains(e) {
                objects.push(*e);
            }
        }
        let mut found = objects.into_iter().filter_map(|o| {
            let at = engine.program.objects[o].routines.iter().position(|r| r.name == name)?;
            Some((o, at))
        });
        let first = found.next()?;
        found.next().is_none().then_some(first)
    }

    /// Property `name` of control `idx` as a value to evaluate: a computed `ShowMandatory`, which the property holds as
    /// text, as its routine.
    pub(super) fn control_expression_prop(&self, st: &St, idx: usize, name: &str) -> Option<ir::PropVal> {
        let engine = self.engine();
        let control = &page_of(&engine, st).controls[idx];
        let prop = control.prop(name)?;
        if name == "showmandatory"
            && boolean_literal(prop).is_none()
            && let Some((object, routine)) = self.show_mandatory_routine(st, idx)
        {
            let declares = control.owner.unwrap_or(st.borrow().object as usize);
            return Some(if object == declares {
                ir::PropVal::Routine(routine)
            } else {
                ir::PropVal::Ext(object, routine)
            });
        }
        Some(prop.clone())
    }

    /// The value of the `ShowMandatory` expression of control `idx`.
    fn show_mandatory_expression(&mut self, st: &St, idx: usize) -> Result<bool, Signal> {
        let engine = self.engine();
        let page_object = st.borrow().object as usize;
        let Some((object, routine)) = self.show_mandatory_routine(st, idx) else {
            return unsupported(NOT_EVALUATED);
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
        // The probe's cells stand in the repeater on a Worksheet, List and ListPart, and outside one on a Card.
        if self.in_repeater(st, idx) == (kind == Kind::Card)
            || kind == Kind::Worksheet && bound
            || matches!(kind, Kind::List | Kind::ListPart) && !bound
            || kind == Kind::Card && self.card_does_not_open(st)
            || !served(e, kind, &|place| {
                self.show_mandatory_load_type(st, object, place, kind, bound)
            })
        {
            return unsupported(NOT_EVALUATED);
        }
        // An empty page and a new line are measured on a Card (`Card_Empty`, `Card_OpenNew`), a new line `New()` started
        // also on a List and a ListPart (`List_Moves`, `ListPart_New`); every other state keeps the refusal.
        let measured_row = {
            let s = st.borrow();
            let row = s.cursor == Cursor::Row && !s.draft;
            match kind {
                Kind::Card => true,
                // Read straight after `New()`: nothing is typed into the line.
                Kind::List | Kind::ListPart => row || s.draft && s.new_by_call && !s.dirty,
                Kind::Worksheet => row,
            }
        };
        if !measured_row {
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
            Some(al_ir::PageType::Other(t)) if t == "listpart" => Kind::ListPart,
            _ => return None,
        };
        (!extension || kind == Kind::Card).then_some(kind)
    }

    /// Whether BC does not open Card `st`: a control bound to no field whose ShowMandatory names a field of the record
    /// ("The identifier 'Qty' could not be found.", corpus-pr2872:"PGC ShowMand Tests" `Card_Operators`). The runner
    /// opens such a page, so no expression on it is answered. An expression the compiler keeps as text counts as such
    /// a one, as what it names is not read.
    fn card_does_not_open(&self, st: &St) -> bool {
        let engine = self.engine();
        page_of(&engine, st).controls.iter().enumerate().any(|(i, c)| {
            let computed = c.prop("showmandatory").is_some_and(|v| boolean_literal(v).is_none());
            if matches!(c.binding, ir::Binding::Field(_)) || !computed {
                return false;
            }
            let Some((object, routine)) = self.show_mandatory_routine(st, i) else {
                return true;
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

    /// The type of `place` when an expression on a `kind` page, a routine of `object` on a control `bound` to a field
    /// or not, may read it.
    ///
    /// A page variable: a Boolean, and on a Worksheet also an Integer or a Text without a length. A field of Rec that
    /// some visible control of the page shows, not from a page extension. On a Card, List or ListPart from a control bound to a
    /// table field: a Boolean, on a Card also an Integer. On a Worksheet: a Boolean, an Integer, a Text[30] or an
    /// unfiltered count FlowField. xRec is not served: no cell has it differ from Rec.
    fn show_mandatory_load_type(
        &self,
        st: &St,
        object: usize,
        place: &ir::Place,
        kind: Kind,
        bound: bool,
    ) -> Option<RtType> {
        let engine = self.engine();
        let page = page_of(&engine, st);
        let page_object = st.borrow().object as usize;
        let worksheet = kind == Kind::Worksheet;
        let o = &engine.program.objects[object];
        let (record, field) = match place {
            ir::Place::Global(g) => {
                let ty = &o.globals.get(*g)?.ty;
                let measured =
                    *ty == RtType::Boolean || worksheet && matches!(ty, RtType::Integer | RtType::Text(None));
                return measured.then(|| ty.clone());
            }
            ir::Place::Field(record, field) => (record, *field),
            _ => return None,
        };
        let of_page = matches!(**record, ir::Place::Global(g) if Some(g) == o.rec_slot);
        // Whether BC reads a field that only a hidden control shows is not measured.
        let visible = |mut i: usize| loop {
            if page.controls[i].prop("visible").is_some() {
                return false;
            }
            match page.controls[i].parent {
                Some(p) => i = p,
                None => return true,
            }
        };
        let shown = (page.controls.iter().enumerate())
            .any(|(i, c)| matches!(c.binding, ir::Binding::Field(p) if p == field) && visible(i));
        if object != page_object || !of_page || !shown || !worksheet && !bound {
            return None;
        }
        self.page_source_table(st)
            .and_then(|t| engine.program.objects[t].table.as_ref())
            .and_then(|t| t.fields.get(field))
            .filter(|f| {
                let integer = f.ty == RtType::Integer && matches!(kind, Kind::Card | Kind::Worksheet);
                let plain = f.ty == RtType::Boolean || integer || worksheet && f.ty == RtType::Text(Some(30));
                let counted = worksheet
                    && f.ty == RtType::Integer
                    && f.properties.iter().any(|(n, v)| {
                        let v = v.to_ascii_lowercase();
                        n.eq_ignore_ascii_case("calcformula") && v.starts_with("count(") && !v.contains("where")
                    });
                plain && f.properties.is_empty() || counted
            })
            .map(|f| f.ty.clone())
    }
}
