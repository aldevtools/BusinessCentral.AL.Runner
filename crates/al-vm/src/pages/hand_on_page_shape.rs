//! The shape of a page whose action hands Rec on (assumption `by-value-validate-hand-on`), by structural equality with the
//! cell pages (corpus PR 2060 at c8127ce14: ByValueHandOnTableProcedure.al :249-406, ByValueHandOnEdgeCells.al :290-700,
//! ByValueHandOnView.al :5908-6929). `CELLS` reads the route and the move; this reads what else the page does before the
//! Validate: a page is a cell page only when every fact below equals the cells' page, and any other page keeps main's answer.
//!
//! - the page properties PageType, ApplicationArea, UsageCategory, SourceTable, SourceTableTemporary, SourceTableView and
//!   DelayedInsert, no page extension, and no page trigger but OnOpenPage;
//! - SourceTableView absent or equal to the cells' `sorting(Name) where(Status = const(Open))`;
//! - controls: fields bound to a field of Rec, groups, repeaters and actions, none with a property, none a part; no
//!   control OnValidate;
//! - OnOpenPage and each OnAction: statement by statement, only what the cells' bodies hold of Rec: `Rec.SetRange(<field>,
//!   <constant>)`, optionally inside `Rec.FilterGroup(2)` and `Rec.FilterGroup(0)`, `Rec.<field> := <constant>`, one
//!   `Rec.Validate(<field>[, <constant>])` and a call of a procedure of the page that holds the same. A read of another row
//!   (FindFirst, FindLast, Get, Next), a call of another object, a condition, a loop or an Error is not a cell's body;
//! - no subscriber of the page's events (`Session::raise_page_event` counts those that run, but what a subscriber wrote stays).
//!
//! The cells' own pages call an observation codeunit (`Reader.Record`) and a helper that fills a temporary Rec: no page of a
//! user has them, and a call of another object is not equal to the cells' body, so those pages keep main's answer.

use super::*;
use al_builtins::builtin_id::ids;
use al_ir::{Arg, ControlKind, Expr, Place, Stmt};

/// The view the cells' pages with a SourceTableView declare, in the form `normal_view` returns.
const CELL_VIEW: &str = "sorting(name)where(status=const(open))";

/// The statements of `stmts` without the markers the lowering adds.
fn code(stmts: &[Stmt]) -> impl Iterator<Item = &Stmt> {
    stmts
        .iter()
        .filter(|s| !matches!(s, Stmt::Pos(_) | Stmt::Assume(_) | Stmt::TddMark(_)))
}

/// A constant, with or without the conversion to the field's type.
fn is_const(e: &Expr) -> bool {
    match e {
        Expr::Const(_) => true,
        Expr::Convert(_, inner) => is_const(inner),
        _ => false,
    }
}

/// The property text without blanks, in lower case.
fn normal_view(v: &str) -> String {
    v.chars()
        .filter(|c| !c.is_whitespace())
        .flat_map(char::to_lowercase)
        .collect()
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
                        .all(|(n, r)| n == "onaction" && self.cell_body(object, *r, 0, false))
            })
            && page
                .triggers
                .iter()
                .all(|(n, r)| n == "onopenpage" && self.cell_body(object, *r, 0, true))
    }

    /// Whether routine `routine` of page `object` holds only what the cells' bodies hold of Rec. `open_page`: the body is
    /// OnOpenPage, which also sets the filters the cells' lists have.
    fn cell_body(&self, object: usize, routine: usize, depth: u32, open_page: bool) -> bool {
        let o = &self.engine.program.objects[object];
        let r = &o.routines[routine];
        let rec = |p: &Place| matches!(p, Place::Global(g) if Some(*g) == o.rec_slot);
        // The field the call names, then at most one constant (SetRange: two).
        let field_const = |a: &[Arg]| match a {
            [Arg::Value(_), rest @ ..] => {
                rest.len() <= 2 && rest.iter().all(|x| matches!(x, Arg::Value(e) if is_const(e)))
            }
            _ => false,
        };
        if depth > 2 || !r.locals.is_empty() && r.locals.len() > r.params {
            return false;
        }
        code(&r.body).all(|s| match s {
            Stmt::Assign(Place::Field(base, _), e) => rec(base) && is_const(e),
            Stmt::Expr(Expr::Builtin { id, receiver, args, .. }) => {
                let on_rec = matches!(receiver.as_deref(), Some(Arg::Ref(p)) if rec(p));
                on_rec
                    && (((*id == ids::RECORD_VALIDATE_1) && field_const(args))
                        || (open_page && *id == ids::RECORD_SETRANGE_1 && field_const(args))
                        || (open_page
                            && *id == ids::RECORD_FILTERGROUP_1
                            && matches!(args.as_slice(), [Arg::Value(e)] if is_const(e))))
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
                    && self.cell_body(object, *next, depth + 1, false)
            }
            _ => false,
        })
    }
}
