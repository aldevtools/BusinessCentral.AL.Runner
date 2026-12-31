//! A control expression written with `xor`, which the AL compiler accepts and BC compiles on the client when the page
//! opens, with a compiler that has no `xor` (al-runner issues 12096 and 12409; assumption `control-expr-xor`;
//! tests/al-language/pages/controls/ControlExpressionXor.al, corpus pull request 2921, ControlExpressionXorShapes.al,
//! corpus pull request 2933, ControlExpressionXorCounts.al, corpus pull request 3026, and ControlExpressionXorControls.al,
//! corpus pull request 3095, and ControlExpressionXorHide.al, corpus pull request 3120). Only the measured shapes are answered; every other shape keeps main's way (the expression
//! runs as AL code, HideValue refuses). The message is written by al-sema `xor_client_error` (`Control::client_xor`).
//! Entry points: `client_xor_open`, `client_xor_hide_value`.
use super::*;
use crate::pages::pinned_shape::TestCall;
use al_builtins::assumptions::{Assumption, assume};
use al_builtins::page_op::PageMethod;
use al_builtins::value::RtType;

impl Session {
    /// While page `st` opens in `mode`, opened by the test itself (`test_open`). A page with no source table is checked
    /// before its implicit row (`row_loaded` false), so that OpenNew fails here and not at the insert it may not do; a
    /// page with one after its first row (`row_loaded`), over any row count. On a measured page the open fails with code
    /// Expression:Parse and BC's message (for a written form no cell has, a message `GetLastErrorText` refuses); a
    /// Visible from 29 opens and reads Yes, as main answers it (XorExpr_Visible_OpenEdit_RaisesBefore29ReadsYesFrom29).
    /// A HideValue lets the page open (`client_xor_hide_value`).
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
        let Some(cell) = self.client_xor_cell(st, mode, test_open) else {
            return Ok(());
        };
        if cell.prop == "hidevalue" {
            return Ok(());
        }
        // The same split by major as a Visible with arithmetic (`client_arithmetic.rs`), measured again for `xor`.
        let opens = al_version::control_expr_arithmetic_visible_reads(self.engine.target.as_ref());
        al_builtins::assumptions::inherited_in(self.engine.target.as_ref(), opens);
        if cell.prop == "visible" && opens.value {
            return Ok(());
        }
        Err(cell.raise())
    }

    /// `TestField.HideValue()` of control `idx`, whose property is computed: on a measured page it raises BC's message
    /// (XorExpr_HideValue_Read_RaisesExpressionParse, XorCtl_SourceHideValue_Read, XorCtl_RepeaterHideValue_Read and the
    /// XorHide_* cells of ControlExpressionXorHide.al, corpus pull request 3120, for no or one action, 0, 1 and 2 rows and
    /// the second row). On a card with a source table also on a page opened with OpenView, and after the View and Edit
    /// actions that lead back to edit mode (XorHide_CardView_Read_Raises, XorHide_CardViewThenEdit_Read_Raises,
    /// XorHide_CardEditViewEdit_Read_Raises); on every other page only after a plain OpenEdit. No other call of the test has a cell.
    pub(super) fn client_xor_hide_value(&self, st: &St, idx: usize) -> Result<Value, Signal> {
        let (mode, opened, switched, by_test, other_call) = {
            let s = st.borrow();
            // Only the calls the cells make: the read, `Editable`, the View and Edit actions and a `Next()` to a stored
            // row. Any other call can reach a row no cell reads on (`New()`, a filter that empties the view, an action).
            let measured = s.tree_call_set.all(|part, c| {
                part.is_none()
                    && matches!(
                        c,
                        TestCall::Read
                            | TestCall::Page(
                                PageMethod::Next | PageMethod::Editable | PageMethod::Edit | PageMethod::View
                            )
                            | TestCall::Other(PageMethod::HideValue | PageMethod::Invoke)
                    )
            });
            let on_blank_line =
                s.cursor == Cursor::NewLine && s.tree_call_set.page_any(|c| *c == TestCall::Page(PageMethod::Next));
            let other_call = !measured
                || s.tree_call_set.control_invoked()
                || s.tree_call_set.move_unanswered()
                || s.tree_call_set.written_between()
                || on_blank_line;
            (
                s.mode,
                s.opened_in(),
                s.mode_switched_since_open,
                s.opened_by_test,
                other_call,
            )
        };
        let card = self.engine().object_facts[st.borrow().object as usize].page_type == Some(al_ir::PageType::Card);
        let measured_route = !other_call
            && if card && self.page_source_table(st).is_some() {
                opened != PageMode::New && (mode == PageMode::Edit || !switched)
            } else {
                opened == PageMode::Edit && !switched
            };
        // The page's facts are those of the open in edit mode; the route is checked here.
        let mode = if measured_route { PageMode::Edit } else { PageMode::View };
        match self.client_xor_cell(st, mode, by_test && measured_route) {
            Some(cell) if cell.prop == "hidevalue" && cell.control == idx => {
                // No major split as a Visible has; a major the probe did not run is still flagged.
                let opens = al_version::control_expr_arithmetic_visible_reads(self.engine.target.as_ref());
                al_builtins::assumptions::inherited_in(self.engine.target.as_ref(), opens);
                Err(cell.raise())
            }
            _ => unsupported("TestField.HideValue of a computed property"),
        }
    }

    /// The `xor` property a cell has on page `st`; `None`: not a measured page.
    fn client_xor_cell(&self, st: &St, mode: PageMode, test_open: bool) -> Option<Cell> {
        let engine = self.engine();
        let page = page_of(&engine, st);
        let object = st.borrow().object as usize;
        if !test_open || !self.client_xor_plain_page(object, page) {
            return None;
        }
        if let [part] = page.controls.as_slice()
            && part.kind == ir::ControlKind::Part
        {
            return self.client_xor_part(object, part, mode);
        }
        let mut written = page
            .controls
            .iter()
            .enumerate()
            .filter(|(_, c)| !c.client_xor.is_empty());
        match (written.next(), written.next()) {
            (Some((i, c)), None) if c.kind == ir::ControlKind::Action => self.client_xor_action(st, i, mode),
            (Some((i, c)), None) if c.kind == ir::ControlKind::Group => self.client_xor_group(st, i, mode),
            (Some((_, c)), None) if c.kind != ir::ControlKind::Field => None,
            (_, None) => self.client_xor_field(st, mode),
            _ => None,
        }
    }

    /// No extension, subscriber, dropped control, or property but PageType and SourceTable, as every cell's page.
    fn client_xor_plain_page(&self, object: usize, page: &ir::Page) -> bool {
        let engine = self.engine();
        page.extensions.is_empty()
            && page.dropped_parts == 0
            && !engine.events.any_subscriber_of(object)
            && engine.program.objects[object]
                .properties
                .iter()
                .all(|(k, _)| k.eq_ignore_ascii_case("pagetype") || k.eq_ignore_ascii_case("sourcetable"))
    }

    /// The `xor` property of the one field of page `st`. Measured for every property (pages 89780-89783, `base`): a
    /// TestPage's OpenEdit of a Card with no source table, one field directly in the content area with
    /// `ApplicationArea = All`, one action with OnAction, and OnOpenPage `A := true` for the expression `A xor B`. Each
    /// fact of the page varied by itself (pages 89920-89935 for Editable; XorCtl_* for Visible, Enabled, Editable and
    /// HideValue): a source table (0, 1, 2 and 5 rows) or a temporary one; a Document; a field in a group; a List repeater;
    /// OpenView and OpenNew; no action. For Editable alone also: `ApplicationArea = Basic`; two actions; the other forms
    /// of the expression; OnOpenPage absent or assigning `true` to two variables; a second expression, `Enabled = A or B`.
    fn client_xor_field(&self, st: &St, mode: PageMode) -> Option<Cell> {
        use al_ir::PageType::{Card, Document, List};
        let engine = self.engine();
        let page = page_of(&engine, st);
        let object = st.borrow().object as usize;
        let o = &engine.program.objects[object];
        let mut fields = page
            .controls
            .iter()
            .enumerate()
            .filter(|(_, c)| c.kind == ir::ControlKind::Field);
        let (Some((index, c)), None) = (fields.next(), fields.next()) else {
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
        // The forms every property was measured with on the other shapes.
        let forms = area("all") && !second && pair(&expression, ir::BinOp::Xor).is_some() && assigned == slots[..1];
        let temporary = source && self.page_rec(st).borrow().temporary;
        let varied = match prop.as_str() {
            "editable" => opens && (area("all") || area("basic")),
            "hidevalue" => {
                let repeated = *page_type == Some(List);
                forms
                    && mode == PageMode::Edit
                    && actions.len() <= 1
                    && !temporary
                    && (repeated || (*page_type == Some(Card) && c.parent.is_none()))
            }
            _ => forms && actions.len() <= 1,
        };
        // A field in area(FactBoxes) keeps main's way but where main answered it: `base`, and an Editable.
        let in_factbox = !c.factbox || editable || (base && prop != "hidevalue");
        let measured = (base || (message.is_some() && varied))
            && in_factbox
            && placed
            && others_are_actions
            && measured_props
            && c.owner.is_none()
            && c.triggers.is_empty()
            && matches!(c.binding, ir::Binding::Var(g) if o.globals.get(g).is_some_and(|s| s.ty == RtType::Text(Some(30))))
            && c.ext_modifies.is_empty();
        measured.then(|| Cell {
            control: index,
            prop: prop.clone(),
            message: message.cloned(),
        })
    }

    /// An action's `Visible` or `Enabled` written `A xor B`, on the one page a cell has: the `base` Card with the
    /// expression on its one action and none on its field (XorShape_ActionEnabled_OpenEdit_RaisesExpressionParse,
    /// XorCtl_ActionVisible_Open).
    fn client_xor_action(&self, st: &St, index: usize, mode: PageMode) -> Option<Cell> {
        let engine = self.engine();
        let page = page_of(&engine, st);
        let o = &engine.program.objects[st.borrow().object as usize];
        let [field, action] = page.controls.as_slice() else {
            return None;
        };
        let [(prop, message)] = action.client_xor.as_slice() else {
            return None;
        };
        let (a, b) = pair(o, &expression_body(o, action, prop)?, ir::BinOp::Xor)?;
        let measured = index == 1
            && ["visible", "enabled"].contains(&prop.as_str())
            && mode == PageMode::Edit
            && engine.object_facts[st.borrow().object as usize].page_type == Some(al_ir::PageType::Card)
            && self.page_source_table(st).is_none()
            && plain_field(o, field)
            && field.parent.is_none()
            && all_areas(&field.props)
            && action.parent.is_none()
            && action.owner.is_none()
            && action.ext_modifies.is_empty()
            && action.props.len() == 2
            && action.props.iter().any(|p| all_areas(std::slice::from_ref(p)))
            && on_action(action)
            && matches!(page.action_areas.as_slice(), [x] if x.name.eq_ignore_ascii_case("processing"))
            && assigned_true(page, o)? == [a]
            && a < b;
        measured.then(|| Cell {
            control: index,
            prop: prop.clone(),
            message: Some(message.clone()),
        })
    }

    /// A group's own `Visible`, `Enabled` or `Editable` written `A xor B`: the `base` Card with the field in that group
    /// and no expression on it (XorCtl_GroupOwnVisible_Open, XorCtl_GroupOwnEnabled_Open,
    /// XorCtl_GroupOwnEditable_Open).
    fn client_xor_group(&self, st: &St, index: usize, mode: PageMode) -> Option<Cell> {
        let engine = self.engine();
        let page = page_of(&engine, st);
        let o = &engine.program.objects[st.borrow().object as usize];
        let [group, field, action] = page.controls.as_slice() else {
            return None;
        };
        let [(prop, message)] = group.client_xor.as_slice() else {
            return None;
        };
        let (a, b) = pair(o, &expression_body(o, group, prop)?, ir::BinOp::Xor)?;
        let measured = index == 0
            && ["visible", "enabled", "editable"].contains(&prop.as_str())
            && mode == PageMode::Edit
            && engine.object_facts[st.borrow().object as usize].page_type == Some(al_ir::PageType::Card)
            && self.page_source_table(st).is_none()
            && group.parent.is_none()
            && !group.factbox
            && group.props.len() == 1
            && group.triggers.is_empty()
            && !group.fixed_or_grid
            && group.ext_modifies.is_empty()
            && plain_field(o, field)
            && field.parent == Some(0)
            && all_areas(&field.props)
            && action.parent.is_none()
            && action.owner.is_none()
            && action.ext_modifies.is_empty()
            && all_areas(&action.props)
            && on_action(action)
            && matches!(page.action_areas.as_slice(), [x] if x.name.eq_ignore_ascii_case("processing"))
            && assigned_true(page, o)? == [a]
            && a < b;
        measured.then(|| Cell {
            control: index,
            prop: prop.clone(),
            message: Some(message.clone()),
        })
    }

    /// A field of a ListPart, the one control of a Card with no source table (XorCtl_PartVisible_Open,
    /// XorCtl_PartEnabled_Open, XorCtl_PartEditable_Open).
    fn client_xor_part(&self, host: usize, part: &ir::Control, mode: PageMode) -> Option<Cell> {
        let engine = self.engine();
        let target = part.part_page?;
        let o = &engine.program.objects[target];
        let page = o.page.as_ref()?;
        let host_page = engine.program.objects[host].page.as_ref()?;
        let table = self.object_source_table(target)?;
        let [repeater, field] = page.controls.as_slice() else {
            return None;
        };
        let [(prop, message)] = field.client_xor.as_slice() else {
            return None;
        };
        let (a, b) = pair(o, &expression_body(o, field, prop)?, ir::BinOp::Xor)?;
        let measured = ["visible", "enabled", "editable"].contains(&prop.as_str())
            && mode == PageMode::Edit
            && engine.object_facts[host].page_type == Some(al_ir::PageType::Card)
            && engine.object_facts[target].page_type == Some(al_ir::PageType::Other("listpart".into()))
            && self.object_source_table(host).is_none()
            && host_page.triggers.is_empty()
            && all_areas(&part.props)
            && part.parent.is_none()
            && !part.factbox
            && part.triggers.is_empty()
            && part
                .part_link
                .as_ref()
                .is_none_or(|l| l.entries.is_empty() && l.view.is_none() && l.provider.is_none())
            && part.ext_modifies.is_empty()
            && !temporary_table(&engine.program.objects[table])
            && self.client_xor_plain_page(target, page)
            && repeater.kind == ir::ControlKind::Repeater
            && repeater.parent.is_none()
            && repeater.props.is_empty()
            && plain_field(o, field)
            && field.parent == Some(0)
            && field.props.len() == 2
            && field.props.iter().any(|p| all_areas(std::slice::from_ref(p)))
            && assigned_true(page, o)? == [a]
            && a < b;
        measured.then(|| Cell {
            control: 0,
            prop: prop.clone(),
            message: Some(message.clone()),
        })
    }
}

/// The `xor` property of a measured page.
struct Cell {
    /// The control that states it.
    control: usize,
    prop: String,
    /// `None`: a written form no cell has.
    message: Option<String>,
}

impl Cell {
    fn raise(self) -> Signal {
        assume(Assumption::ControlExprXor);
        match self.message {
            Some(message) => error_code(message, "Expression:Parse"),
            None => Signal::Error(Box::new(al_builtins::native::unpinned_text_error(
                "Expression:Parse",
                "control-expr-xor",
            ))),
        }
    }
}

/// A field with no trigger bound to a `Text[30]` page variable, as every cell's field.
fn plain_field(o: &ir::Object, c: &ir::Control) -> bool {
    c.kind == ir::ControlKind::Field
        && !c.factbox
        && c.owner.is_none()
        && c.ext_modifies.is_empty()
        && c.triggers.is_empty()
        && matches!(c.binding, ir::Binding::Var(g) if o.globals.get(g).is_some_and(|s| s.ty == RtType::Text(Some(30))))
}

fn on_action(c: &ir::Control) -> bool {
    c.kind == ir::ControlKind::Action && matches!(c.triggers.as_slice(), [(t, _)] if t.as_str() == "onaction")
}

fn temporary_table(o: &ir::Object) -> bool {
    o.properties
        .iter()
        .any(|(k, v)| k.eq_ignore_ascii_case("tabletype") && v.trim().eq_ignore_ascii_case("temporary"))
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
