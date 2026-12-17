//! The shape of a page whose action hands Rec on (assumption `by-value-validate-hand-on`), by structural equality with the
//! cell pages (corpus PR 2060 at c8127ce14). `CELLS` reads the route and the move; this reads what else the page declares and
//! runs before the Validate. A page is a cell page only when each fact below equals the cells', and any other page keeps main's
//! answer. Fact, where it is read, cell:
//!
//! - page properties: PageType, ApplicationArea, UsageCategory, SourceTable, SourceTableTemporary, SourceTableView and
//!   DelayedInsert by name (`PROPERTIES`; the values of the last two are read by `CELLS` (temporary) and by `hand_on_route.rs`
//!   `types_a_new_key` (DelayedInsert)); no page extension; no page trigger but OnOpenPage (every cell page,
//!   ByValueHandOnTableProcedure.al :249-406, ByValueHandOnEdgeCells.al :290-700, ByValueHandOnView.al :5908-6929);
//! - SourceTableView: absent or `sorting(Name) where(Status = const(Open))` (`CELL_VIEW`; ByValueHandOnTableProcedure.al :255, :334);
//! - controls: fields bound to a field of Rec, groups, repeaters and actions with no property, no part, no control trigger but
//!   OnAction (the same pages);
//! - OnOpenPage: absent, or exactly `Rec.FilterGroup(2)`, `Rec.SetRange(<Boolean field>, true)`, `Rec.FilterGroup(0)` in that
//!   order (`open_page_ok`; ByValueHandOnView.al :5963-5965);
//! - each OnAction, with the page procedures it calls without arguments followed to the end, in the order they run: exactly one
//!   `Rec.Validate(<field>, <text constant>)` (`action_ok`; ByValueHandOnTableProcedure.al :278, ByValueHandOnView.al :5911), and
//!   before it at most one `Rec.<field> := <integer constant>` (:5910). No cell calls a page procedure: a chain stands for the
//!   cell's inline body, counted over the whole chain, not per routine, and a routine that calls itself keeps main;
//! - no subscriber of the page's events (`Session::raise_page_event` counts those that run, but what a subscriber wrote stays).
//!
//! The cells' own pages call an observation codeunit (`Reader.Record`), a helper (`Helper.Pass`, `FillOwn`): a call of another
//! object is no cell statement, so those pages keep main's answer. Not read, and not a cell fact either: the page's Rec
//! `rec_slot` is the only record the statements name, the Validate's field (its OnValidate decides the hand-off, `own_rec_hand_on`).

use super::*;
use al_builtins::builtin_id::ids;
use al_builtins::value::RtType;
use al_ir::{Arg, Const, ControlKind, Expr, Place, Stmt};

/// The view the cells' pages with a SourceTableView declare, in the form `normal_view` returns.
const CELL_VIEW: &str = "sorting(name)where(status=const(open))";

/// The statements of `stmts` without the markers the lowering adds.
fn code(stmts: &[Stmt]) -> impl Iterator<Item = &Stmt> {
    stmts
        .iter()
        .filter(|s| !matches!(s, Stmt::Pos(_) | Stmt::Assume(_) | Stmt::TddMark(_)))
}

/// The property text without blanks, in lower case.
fn normal_view(v: &str) -> String {
    v.chars()
        .filter(|c| !c.is_whitespace())
        .flat_map(char::to_lowercase)
        .collect()
}

/// What a body does to Rec, in the order it runs.
#[derive(PartialEq, Eq)]
enum Step {
    Assign,
    Validate,
}

impl Session {
    /// Whether page object `object` declares and runs what the cells' pages do, nothing else.
    pub(super) fn page_has_cell_shape(&self, object: usize) -> bool {
        let engine = &self.engine;
        let o = &engine.program.objects[object];
        let Some(page) = o.page.as_ref() else {
            return false;
        };
        // The properties the cells' pages state, and no page extension (`Page::extensions`, `ext_triggers`).
        const PROPERTIES: [&str; 7] = [
            "pagetype",
            "applicationarea",
            "usagecategory",
            "sourcetable",
            "sourcetabletemporary",
            "sourcetableview",
            "delayedinsert",
        ];
        let declares_only_cell_parts = o
            .properties
            .iter()
            .all(|(k, _)| PROPERTIES.iter().any(|p| k.eq_ignore_ascii_case(p)))
            && page.extensions.is_empty()
            && page.ext_triggers.is_empty();
        let view_ok = o
            .properties
            .iter()
            .find(|(k, _)| k.eq_ignore_ascii_case("SourceTableView"))
            .is_none_or(|(_, v)| normal_view(v) == CELL_VIEW);
        declares_only_cell_parts
            && view_ok
            && !engine.events.any_subscriber_of(object)
            && page.controls.iter().all(|c| {
                let kind_ok = match c.kind {
                    ControlKind::Field => matches!(c.binding, ir::Binding::Field(_)),
                    ControlKind::Group | ControlKind::Repeater | ControlKind::Action => true,
                    _ => false,
                };
                kind_ok
                    && c.props.is_empty()
                    && c.part_page.is_none()
                    && c.triggers
                        .iter()
                        .all(|(n, r)| n == "onaction" && self.action_ok(object, *r))
            })
            && page
                .triggers
                .iter()
                .all(|(n, r)| n == "onopenpage" && self.open_page_ok(object, *r))
    }

    /// Whether a place is the page's Rec.
    fn is_page_rec(&self, object: usize, p: &Place) -> bool {
        matches!(p, Place::Global(g) if Some(*g) == self.engine.program.objects[object].rec_slot)
    }

    /// OnOpenPage `routine`: exactly `Rec.FilterGroup(2)`, `Rec.SetRange(<Boolean field>, true)`, `Rec.FilterGroup(0)`
    /// (ByValueHandOnView.al :5963-5965).
    fn open_page_ok(&self, object: usize, routine: usize) -> bool {
        let o = &self.engine.program.objects[object];
        let r = &o.routines[routine];
        let stmts: Vec<&Stmt> = code(&r.body).collect();
        let on_rec = |receiver: &Option<Box<Arg>>| matches!(receiver.as_deref(), Some(Arg::Ref(p)) if self.is_page_rec(object, p));
        let group = |s: &Stmt, n: i32| {
            matches!(s, Stmt::Expr(Expr::Builtin { id, receiver, args, .. })
                if *id == ids::RECORD_FILTERGROUP_1
                    && on_rec(receiver)
                    && matches!(args.as_slice(), [Arg::Value(Expr::Const(Const::Integer(g)))] if *g == n))
        };
        let boolean_field = |pos: u32| {
            let table = match o.rec_slot.and_then(|g| o.globals.get(g)).map(|g| &g.ty) {
                Some(RtType::Record(t, _)) => *t as usize,
                _ => return false,
            };
            self.engine.program.objects[table]
                .table
                .as_ref()
                .and_then(|t| t.fields.get(pos as usize))
                .is_some_and(|f| matches!(f.ty, RtType::Boolean))
        };
        let set_range = |s: &Stmt| {
            matches!(s, Stmt::Expr(Expr::Builtin { id, receiver, args, .. })
                if *id == ids::RECORD_SETRANGE_1
                    && on_rec(receiver)
                    && matches!(args.as_slice(),
                        [Arg::Value(Expr::Const(Const::FieldPos(f))), Arg::Value(Expr::Const(Const::Boolean(true)))]
                            if boolean_field(*f)))
        };
        match stmts.as_slice() {
            [] => true,
            [a, b, c] => group(a, 2) && set_range(b) && group(c, 0),
            _ => false,
        }
    }

    /// Whether OnAction `routine` of page `object`, with the page procedures it calls, does exactly what the cells' actions do
    /// to Rec: one Validate with a text constant, and before it at most one assignment of an integer constant.
    fn action_ok(&self, object: usize, routine: usize) -> bool {
        let mut steps = Vec::new();
        let mut active = Vec::new();
        self.walk_action(object, routine, &mut active, &mut steps)
            && matches!(steps.as_slice(), [Step::Validate] | [Step::Assign, Step::Validate])
    }

    /// Appends the steps of routine `routine` to `steps` in the order they run; false for a statement that is no cell's, and
    /// for a routine that is already running (recursion). `active` holds the routines of the chain being walked.
    fn walk_action(&self, object: usize, routine: usize, active: &mut Vec<usize>, steps: &mut Vec<Step>) -> bool {
        let o = &self.engine.program.objects[object];
        let r = &o.routines[routine];
        if active.contains(&routine) || r.locals.len() > r.params {
            return false;
        }
        active.push(routine);
        let ok = code(&r.body).all(|s| match s {
            Stmt::Assign(Place::Field(base, _), Expr::Const(Const::Integer(_))) if self.is_page_rec(object, base) => {
                steps.push(Step::Assign);
                true
            }
            Stmt::Expr(Expr::Builtin { id, receiver, args, .. }) => {
                let on_rec = matches!(receiver.as_deref(), Some(Arg::Ref(p)) if self.is_page_rec(object, p));
                let validate = *id == ids::RECORD_VALIDATE_1
                    && matches!(
                        args.as_slice(),
                        [
                            Arg::Value(Expr::Const(Const::FieldPos(_))),
                            Arg::Value(Expr::Const(Const::Text(_)))
                        ]
                    );
                if on_rec && validate {
                    steps.push(Step::Validate);
                }
                on_rec && validate
            }
            Stmt::Expr(Expr::Call {
                object: callee,
                routine: next,
                instance: None,
                args,
                try_call: false,
            }) => {
                *callee == object
                    && args.is_empty()
                    && !o.routines[*next].is_trigger
                    && self.walk_action(object, *next, active, steps)
            }
            _ => false,
        });
        active.pop();
        ok
    }
}
