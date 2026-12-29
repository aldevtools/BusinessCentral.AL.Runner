//! A control expression written with `xor`, which the AL compiler accepts and BC compiles on the client when the page
//! opens, with a compiler that has no `xor` (al-runner issue 12096; assumption `control-expr-xor`;
//! tests/al-language/pages/controls/ControlExpressionXor.al, corpus pull request 2921, and
//! ControlExpressionXorShapes.al, corpus pull request 2933, and ControlExpressionXorCounts.al, corpus pull request
//! 3026). Only the measured shapes are answered; every other shape
//! keeps main's way (the expression runs as AL code). The message is written by al-sema `xor_client_error`
//! (`Control::client_xor`).
//! Entry point: `client_xor_open`.
use super::*;
use al_builtins::assumptions::{Assumption, assume};
use al_builtins::value::RtType;

impl Session {
    /// While page `st` opens in `mode`, opened by the test itself (`test_open`). A page with no source table is checked
    /// before its implicit row (`row_loaded` false), so that OpenNew fails here and not at the insert it may not do; a
    /// page with one after its first row (`row_loaded`), over any row count. On a measured
    /// page the open fails with code Expression:Parse and BC's message (for a written form no cell has, a message
    /// `GetLastErrorText` refuses); a Visible from 29 opens and reads Yes, as main
    /// answers it (XorExpr_Visible_OpenEdit_RaisesBefore29ReadsYesFrom29). HideValue keeps main's refusal of a computed
    /// property.
    pub(super) fn client_xor_open(
        &self,
        st: &St,
        mode: PageMode,
        test_open: bool,
        row_loaded: bool,
    ) -> Result<(), Signal> {
        if row_loaded != self.page_source_table(st).is_some() {
            return Ok(());
        }
        let property = self.client_xor_property(st, mode, test_open);
        let Some((visible, message)) = property.or_else(|| self.client_xor_action(st, mode, test_open)) else {
            return Ok(());
        };
        // The same split by major as a Visible with arithmetic (`client_arithmetic.rs`), measured again for `xor`.
        let opens = al_version::control_expr_arithmetic_visible_reads(self.engine.target.as_ref());
        al_builtins::assumptions::inherited_in(self.engine.target.as_ref(), opens);
        if visible && opens.value {
            return Ok(());
        }
        assume(Assumption::ControlExprXor);
        Err(match message {
            Some(message) => error_code(message, "Expression:Parse"),
            None => Signal::Error(Box::new(al_builtins::native::unpinned_text_error(
                "Expression:Parse",
                "control-expr-xor",
            ))),
        })
    }

    /// Whether the `xor` property of measured page `st` is Visible, and BC's message (`None`: not a measured page).
    /// Measured for every property (pages 89780-89782, `base`): a TestPage's OpenEdit of a Card with no source table,
    /// one field directly in the content area with `ApplicationArea = All`, one action with OnAction, and OnOpenPage
    /// `A := true` for the expression `A xor B`. Measured for Editable alone, each fact varied by itself (pages
    /// 89920-89935): `ApplicationArea = Basic`; no action or two; OpenView and OpenNew; a source table (0, 1, 2 and 5 rows,
    /// ControlExpressionXorCounts.al, corpus pull request 3026); a Document; a field in a group; a List repeater;
    /// the other forms of the expression; OnOpenPage absent or
    /// assigning `true` to two variables; a second expression, `Enabled = A or B`.
    fn client_xor_property(&self, st: &St, mode: PageMode, test_open: bool) -> Option<(bool, Option<String>)> {
        use al_ir::PageType::{Card, Document, List};
        let engine = self.engine();
        let page = page_of(&engine, st);
        let object = st.borrow().object as usize;
        let o = &engine.program.objects[object];
        let mut fields = page.controls.iter().filter(|c| c.kind == ir::ControlKind::Field);
        let (Some(c), None) = (fields.next(), fields.next()) else {
            return None;
        };
        // The property with the message, or else the control's one computed property: a written form no cell has keeps
        // the answer of `base`, whose message is then not pinned.
        let (prop, message) = match c.client_xor.as_slice() {
            [(prop, message)] => (prop, Some(message)),
            [] => {
                let mut computed = c.props.iter().filter(|(_, v)| !matches!(v, ir::PropVal::Lit(_)));
                match (computed.next(), computed.next()) {
                    (Some((prop, _)), None) if ["visible", "editable", "enabled"].contains(&prop.as_str()) => {
                        (prop, None)
                    }
                    _ => return None,
                }
            }
            _ => return None,
        };
        let editable = prop == "editable";
        let body = |name: &str| expression_body(o, c, name);
        let pair = |e: &ir::Expr, op| pair(o, e, op);
        let variable = |e: &ir::Expr| boolean_global(o, e);
        let expression = body(prop)?;
        // The two other forms have a message only: `A xor true` and `(A xor B) and A`.
        let slots = match (pair(&expression, ir::BinOp::Xor), &expression) {
            (Some((a, b)), _) => vec![a, b],
            (None, ir::Expr::Binary(ir::BinOp::Xor, a, b))
                if message.is_some() && matches!(**b, ir::Expr::Const(ir::Const::Boolean(true))) =>
            {
                vec![variable(a)?]
            }
            (None, ir::Expr::Binary(ir::BinOp::And, inner, a)) if message.is_some() => {
                let (x, y) = pair(inner, ir::BinOp::Xor)?;
                variable(a).filter(|a| *a == x)?;
                vec![x, y]
            }
            _ => return None,
        };
        let assigned = assigned_true(page, o)?;
        let page_type = &engine.object_facts[object].page_type;
        let source = self.page_source_table(st).is_some();
        // A container of the field that states no property and sits directly in the content area.
        let container = |kind: ir::ControlKind| {
            c.parent
                .and_then(|p| page.controls.get(p))
                .is_some_and(|g| g.kind == kind && g.parent.is_none() && g.props.is_empty() && !g.fixed_or_grid)
        };
        let placed = match *page_type {
            Some(Card) if source => c.parent.is_none() && mode == PageMode::Edit,
            Some(Card) => c.parent.is_none() || container(ir::ControlKind::Group),
            Some(Document) => !source && c.parent.is_none() && mode == PageMode::Edit,
            Some(List) => source && mode == PageMode::Edit && container(ir::ControlKind::Repeater),
            _ => false,
        };
        let others_are_actions = page.controls.iter().enumerate().all(|(i, other)| match other.kind {
            ir::ControlKind::Field => true,
            ir::ControlKind::Action => {
                all_areas(&other.props) && matches!(other.triggers.as_slice(), [(t, _)] if t.as_str() == "onaction")
            }
            _ => Some(i) == c.parent,
        });
        let actions: Vec<_> = page
            .controls
            .iter()
            .filter(|a| a.kind == ir::ControlKind::Action)
            .collect();
        // Every property but the expression: the area, and for an Editable a second expression `Enabled = A or B`.
        let area = |all: &str| {
            c.props
                .iter()
                .any(|(n, v)| n == "applicationarea" && matches!(v, ir::PropVal::Lit(v) if v.eq_ignore_ascii_case(all)))
        };
        let second = editable
            && body("enabled")
                .and_then(|e| pair(&e, ir::BinOp::Or))
                .is_some_and(|(a, b)| slots.len() == 2 && a < b && slots.contains(&a) && slots.contains(&b));
        let measured_props = c.props.len() == 2 + usize::from(second) && c.props.iter().any(|(n, _)| n == prop);
        // OnOpenPage as the cells have it: none, `A := true` for the variable declared first, or that and `B := true`.
        let mut declared = slots.clone();
        declared.sort_unstable();
        let opens = page.triggers.is_empty() || assigned == declared[..1] || assigned == declared;
        // What only the cells of an Editable vary.
        let base = *page_type == Some(Card)
            && !source
            && c.parent.is_none()
            && mode == PageMode::Edit
            && area("all")
            && !second
            && pair(&expression, ir::BinOp::Xor).is_some()
            && assigned == slots[..1]
            && actions.len() == 1;
        let measured = (base || (editable && message.is_some() && opens && (area("all") || area("basic"))))
            && test_open
            && placed
            // No cell has a field in area(FactBoxes), which has no parent either. It passes here all the same: it is
            // answered so without this check too, and no cell says to answer it otherwise.
            // No cell has a temporary source table.
            && !(source && self.page_rec(st).borrow().temporary)
            && others_are_actions
            && measured_props
            && c.owner.is_none()
            && c.triggers.is_empty()
            && matches!(c.binding, ir::Binding::Var(g) if o.globals.get(g).is_some_and(|s| s.ty == RtType::Text(Some(30))))
            && page.extensions.is_empty()
            && page.dropped_parts == 0
            && !engine.events.any_subscriber_of(object)
            && o.properties
                .iter()
                .all(|(k, _)| k.eq_ignore_ascii_case("pagetype") || k.eq_ignore_ascii_case("sourcetable"));
        measured.then(|| (prop == "visible", message.cloned()))
    }

    /// An action's `Enabled` written `A xor B`, on the one page a cell has: the `base` Card of `client_xor_property` with
    /// the expression on its one action and none on its field (`PGC XorShape ActionEnabled`, page 89936,
    /// ControlExpressionXorShapes.al XorShape_ActionEnabled_OpenEdit_RaisesExpressionParse, corpus pull request 2933).
    /// `(false, message)`: not a Visible, and BC's message.
    fn client_xor_action(&self, st: &St, mode: PageMode, test_open: bool) -> Option<(bool, Option<String>)> {
        let engine = self.engine();
        let page = page_of(&engine, st);
        let object = st.borrow().object as usize;
        let o = &engine.program.objects[object];
        let [field, action] = page.controls.as_slice() else {
            return None;
        };
        let [(prop, message)] = action.client_xor.as_slice() else {
            return None;
        };
        let (a, b) = pair(o, &expression_body(o, action, "enabled")?, ir::BinOp::Xor)?;
        let plain = |c: &ir::Control| c.parent.is_none() && c.owner.is_none() && c.ext_modifies.is_empty();
        let text = |g: usize| o.globals.get(g).is_some_and(|s| s.ty == RtType::Text(Some(30)));
        let area = |p: &(String, ir::PropVal)| all_areas(std::slice::from_ref(p));
        let measured = prop == "enabled"
            && test_open
            && mode == PageMode::Edit
            && engine.object_facts[object].page_type == Some(al_ir::PageType::Card)
            && self.page_source_table(st).is_none()
            && field.kind == ir::ControlKind::Field
            && action.kind == ir::ControlKind::Action
            && plain(field)
            && !field.factbox
            && plain(action)
            && matches!(field.binding, ir::Binding::Var(g) if text(g))
            && field.triggers.is_empty()
            && all_areas(&field.props)
            && action.props.len() == 2
            && action.props.iter().any(area)
            && matches!(action.triggers.as_slice(), [(t, _)] if t.as_str() == "onaction")
            && matches!(page.action_areas.as_slice(), [x] if x.name.eq_ignore_ascii_case("processing"))
            && assigned_true(page, o)? == [a]
            && a < b
            && page.extensions.is_empty()
            && page.dropped_parts == 0
            && !engine.events.any_subscriber_of(object)
            && o.properties.iter().all(|(k, _)| k.eq_ignore_ascii_case("pagetype"));
        measured.then(|| (false, Some(message.clone())))
    }
}

/// The body of the expression of property `name` of control `c`, where it is one routine of page `o` that returns it.
fn expression_body(o: &ir::Object, c: &ir::Control, name: &str) -> Option<ir::Expr> {
    let (_, ir::PropVal::Routine(r)) = c.props.iter().find(|(n, _)| n == name)? else {
        return None;
    };
    match o.routines.get(*r)?.body.stmts().as_slice() {
        [ir::Stmt::Exit(Some(e))] => Some(e.clone()),
        _ => None,
    }
}

/// The Boolean page variable `e` reads, where it reads one and nothing else.
fn boolean_global(o: &ir::Object, e: &ir::Expr) -> Option<usize> {
    match e {
        ir::Expr::Load(ir::Place::Global(g)) if o.globals.get(*g).is_some_and(|s| s.ty == RtType::Boolean) => Some(*g),
        _ => None,
    }
}

/// `A op B` of two different Boolean page variables, and nothing else.
fn pair(o: &ir::Object, e: &ir::Expr, op: ir::BinOp) -> Option<(usize, usize)> {
    match e {
        ir::Expr::Binary(o2, a, b) if *o2 == op => {
            boolean_global(o, a).zip(boolean_global(o, b)).filter(|(a, b)| a != b)
        }
        _ => None,
    }
}

/// The variables OnOpenPage, the only page trigger, assigns `true` to; empty with no page trigger. `None`: any other
/// trigger or statement.
fn assigned_true(page: &ir::Page, o: &ir::Object) -> Option<Vec<usize>> {
    match page.triggers.as_slice() {
        [] => Some(Vec::new()),
        [(name, r)] if name.as_str() == "onopenpage" => o
            .routines
            .get(*r)?
            .body
            .stmts()
            .iter()
            .filter(|s| !matches!(s, ir::Stmt::Pos(_)))
            .map(|s| match s {
                ir::Stmt::Assign(ir::Place::Global(g), ir::Expr::Const(ir::Const::Boolean(true))) => Some(*g),
                _ => None,
            })
            .collect(),
        _ => None,
    }
}

/// Whether the properties are `ApplicationArea = All` and nothing else.
fn all_areas(props: &[(String, ir::PropVal)]) -> bool {
    matches!(props, [(n, ir::PropVal::Lit(v))] if n == "applicationarea" && v.eq_ignore_ascii_case("all"))
}
