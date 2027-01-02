//! The shape of a page whose action hands Rec on (assumption `by-value-validate-hand-on`), by structural equality with the
//! cell pages (corpus PR 2060 at c8127ce14). `CELLS` reads the route, the move, the view and the two facts
//! this file returns ([`PageFacts`]); this file reads what else the page declares and runs before the Validate. A page is a cell
//! page only when each fact below equals the cells', and any other page keeps main's answer. Fact, where it is read, cell:
//!
//! - page properties, by name (`PROPERTIES`) and by value: PageType (`CELLS` kind), ApplicationArea `All` and UsageCategory `None`
//!   (the 24 cell pages state exactly these; they are metadata of the client's search, and are read by equality anyway),
//!   SourceTableView absent or `sorting(Name) where(Status = const(Open))` (ByValueHandOnTableProcedure.al :255, :334),
//!   DelayedInsert absent or `false` (the 23 cell pages without it; the one page with `true`, ByValueHandOnEdgeCells.al :551,
//!   is served on no route: BC counts the typed row, :1621, and the runtime does not), SourceTableTemporary and SourceTable
//!   through `CELLS` (a temporary Rec of a page has no row: the cell pages that have one fill it with `Helper.FillOwn`);
//! - no page extension, no page trigger but OnOpenPage, no control trigger but OnAction, no subscriber of the page's events
//!   (every cell page);
//! - controls: Group, Repeater, Action, and fields bound to a field of Rec. The cells bind Id (Integer, the primary key) and
//!   Name (Text, in the ByName key) only, so a bound field is a Normal field of the base table that is an Integer in the
//!   primary key or a Text in a key; any other field, a FlowField, a FlowFilter, a Blob, a Media and a field of a table
//!   extension keeps main (`bound_field_ok`; ByValueHandOnTableProcedure.al :249-406, ByValueHandOnView.al :5936-5937);
//! - OnOpenPage: absent, or exactly `Rec.FilterGroup(2)`, `Rec.SetRange(<field>, true)`, `Rec.FilterGroup(0)` in that order, the
//!   field a Boolean Normal field of the base table in no key (ByValueHandOnView.al :5963-5965, field Flag); the row `CELLS`
//!   marks `open_filter` is the one cell with it (:2445). The Name and Status fields of the SourceTableView are not read: a
//!   view that does not compile is refused before a page opens;
//! - each OnAction holds, over the whole chain of page procedures it calls, exactly one `Rec.Validate(<Code Normal field of the
//!   base table in no key>, 'X')` (ByValueHandOnTableProcedure.al :278, ByValueHandOnView.al :5911, field Code[10]; the length is
//!   not read: the OnValidate's view does not depend on it), and before it at most one `Rec.<Integer Normal field of the base
//!   table in no key> := 1` (:5910, field Mode); the row `CELLS` marks `assign` is the two cells with it (:2445, :2466). A routine
//!   of the chain is the leaf, whose statements are all those steps, or a forwarder, whose one statement is the call, without
//!   arguments, of a `local` procedure of the page with no local, no return value and no attribute; that procedure is again a
//!   leaf or a forwarder. This is the shape of every `Pg_Tab_*` and `Pg_Own_*` cell, `_OneProcedure` and `_TwoProcedures`, of
//!   ByValueHandOnPageProcedure.al (corpus PR 2060 at 7087546c0c, codeunit "BVP Page Procedure Tests", :2476-3652): the statements
//!   sit in the leaf and each routine above it holds the call alone, and the page rec, the copy, the trigger rec and the caller after read as the
//!   direct form in 54 of 54 comparisons (the procedure runs in its own frame, `records/nested_validate.rs:333`, on the same page
//!   instance). A longer chain is the same step again. Statements spread over routines, an empty procedure, a recursive one, a
//!   public one and one with an attribute such as `[TryFunction]` keep main. A page that calls a procedure is served only on a row
//!   of `CELLS` with `procedure` (the rows that have a twin); the two rows of a missed GoToKey have none. The cells are BC's evidence
//!   that the procedure form equals the direct form; their pages call `Reader.Record` (below), so none of them runs through this
//!   walk, and the neighbor rows `*_Chain*` run the served path. A second Invoke of an action on one page
//!   instance keeps main (`PageState::hand_on_invokes`; the codeunit cells :2600-2946 measure two Validates, no page does).
//!
//! The cells' own pages call an observation codeunit (`Reader.Record`), a helper (`Helper.Pass`, `FillOwn`): a call of another
//! object is no cell statement, so those pages keep main's answer; the served shape stands for the page without those calls.
//! A Validate with xRec handed on from a page action has no page cell: `own_rec_hand_on` keeps main for it.

use super::*;
use al_builtins::builtin_id::ids;
use al_ir::{Arg, Const, ControlKind, Expr, Place, Stmt};

/// The view the cells' pages with a SourceTableView declare, in the form `normal_view` returns.
const CELL_VIEW: &str = "sorting(name)where(status=const(open))";

/// What a cell page does that only some of the cells' pages do; the `CELLS` row states each by equality.
#[derive(Clone, Copy, PartialEq, Eq)]
pub(super) struct PageFacts {
    /// An action assigns an integer constant to a field of Rec before the Validate (ByValueHandOnView.al :5910).
    pub assign: bool,
    /// OnOpenPage holds the filter groups and the SetRange of the cells' flag list (ByValueHandOnView.al :5963-5965).
    pub open_filter: bool,
    /// An action reaches the Validate through a local page procedure (`Pg_*_OneProcedure`, `_TwoProcedures`).
    pub procedure: bool,
}

/// What `action_ok` reads of one action.
#[derive(Clone, Copy, PartialEq, Eq)]
struct ActionFacts {
    assign: bool,
    procedure: bool,
}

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
    /// The page's facts when page object `object` declares and runs what the cells' pages do, nothing else; `None` otherwise.
    pub(super) fn page_cell_facts(&self, object: usize) -> Option<PageFacts> {
        let engine = &self.engine;
        let o = &engine.program.objects[object];
        let page = o.page.as_ref()?;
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
        let property = |name: &str| {
            o.properties
                .iter()
                .find(|(k, _)| k.eq_ignore_ascii_case(name))
                .map(|(_, v)| v.trim())
        };
        let is = |name: &str, want: &str| property(name).is_some_and(|v| v.eq_ignore_ascii_case(want));
        let properties_ok = o
            .properties
            .iter()
            .all(|(k, _)| PROPERTIES.iter().any(|p| k.eq_ignore_ascii_case(p)))
            && is("applicationarea", "all")
            && is("usagecategory", "none")
            && property("delayedinsert").is_none_or(|v| v.eq_ignore_ascii_case("false"))
            && property("sourcetableview").is_none_or(|v| normal_view(v) == CELL_VIEW)
            && page.extensions.is_empty()
            && page.ext_triggers.is_empty()
            && !engine.events.any_subscriber_of(object);
        if !properties_ok {
            return None;
        }
        let controls_ok = page.controls.iter().all(|c| {
            let kind_ok = match c.kind {
                ControlKind::Field => matches!(c.binding, ir::Binding::Field(f) if self.bound_field_ok(object, f)),
                ControlKind::Group | ControlKind::Repeater | ControlKind::Action => true,
                _ => false,
            };
            kind_ok && c.props.is_empty() && c.part_page.is_none() && c.triggers.iter().all(|(n, _)| n == "onaction")
        });
        if !controls_ok {
            return None;
        }
        let open_filter = match page.triggers.as_slice() {
            [] => false,
            [(n, r)] if n == "onopenpage" => self.open_page_ok(object, *r)?,
            _ => return None,
        };
        // Every action does the same: all assign, or none does, all call a page procedure or none does (the row states which).
        let mut assigns = page
            .controls
            .iter()
            .flat_map(|c| c.triggers.iter())
            .map(|(_, r)| self.action_ok(object, *r));
        let first = assigns.next().flatten()?;
        assigns.all(|a| a == Some(first)).then_some(PageFacts {
            assign: first.assign,
            open_filter,
            procedure: first.procedure,
        })
    }

    /// Whether a place is the page's Rec.
    fn is_page_rec(&self, object: usize, p: &Place) -> bool {
        matches!(p, Place::Global(g) if Some(*g) == self.engine.program.objects[object].rec_slot)
    }

    /// The table of page `object`'s Rec: its object index and its fields and keys.
    fn page_table(&self, object: usize) -> Option<(u32, &ir::Table)> {
        let o = &self.engine.program.objects[object];
        match o.rec_slot.and_then(|g| o.globals.get(g)).map(|g| &g.ty) {
            Some(RtType::Record(t, _)) => Some((*t, self.engine.program.objects[*t as usize].table.as_ref()?)),
            _ => None,
        }
    }

    /// Field `pos` of the page's table when it is a Normal field the base table declares (not a FlowField, a FlowFilter or a
    /// field of a table extension).
    fn base_normal_field(&self, object: usize, pos: usize) -> Option<&ir::Field> {
        let (table_object, table) = self.page_table(object)?;
        let f = table.fields.get(pos)?;
        (f.stored && !f.flow_filter && f.declared_in.is_none_or(|d| d == table_object)).then_some(f)
    }

    /// A control bound to field `pos`: a Normal base field the cells bind, an Integer in the primary key (Id) or a Text in a key
    /// (Name).
    fn bound_field_ok(&self, object: usize, pos: usize) -> bool {
        let in_primary_key = self
            .page_table(object)
            .is_some_and(|(_, t)| t.keys.first().is_some_and(|k| k.contains(&pos)));
        self.base_normal_field(object, pos).is_some_and(|f| match f.ty {
            RtType::Integer => in_primary_key,
            RtType::Text(_) => self.in_a_key(object, pos),
            _ => false,
        })
    }

    /// Whether field `pos` of the page's table is a key field.
    fn in_a_key(&self, object: usize, pos: usize) -> bool {
        self.page_table(object)
            .is_some_and(|(_, t)| t.keys.iter().any(|k| k.contains(&pos)))
    }

    /// OnOpenPage `routine`: `Some(true)` for exactly `Rec.FilterGroup(2)`, `Rec.SetRange(<Boolean field>, true)`,
    /// `Rec.FilterGroup(0)` (ByValueHandOnView.al :5963-5965), `Some(false)` for an empty body, `None` for any other.
    fn open_page_ok(&self, object: usize, routine: usize) -> Option<bool> {
        let r = &self.engine.program.objects[object].routines[routine];
        let stmts: Vec<&Stmt> = code(&r.body).collect();
        let on_rec = |receiver: &Option<Box<Arg>>| matches!(receiver.as_deref(), Some(Arg::Ref(p)) if self.is_page_rec(object, p));
        let group = |s: &Stmt, n: i32| {
            matches!(s, Stmt::Expr(Expr::Builtin { id, receiver, args, .. })
                if *id == ids::RECORD_FILTERGROUP_1
                    && on_rec(receiver)
                    && matches!(args.as_slice(), [Arg::Value(Expr::Const(Const::Integer(g)))] if *g == n))
        };
        let set_range = |s: &Stmt| {
            matches!(s, Stmt::Expr(Expr::Builtin { id, receiver, args, .. })
                if *id == ids::RECORD_SETRANGE_1
                    && on_rec(receiver)
                    && matches!(args.as_slice(),
                        [Arg::Value(Expr::Const(Const::FieldPos(f))), Arg::Value(Expr::Const(Const::Boolean(true)))]
                            if self.base_normal_field(object, *f as usize).is_some_and(|x| matches!(x.ty, RtType::Boolean))
                                && !self.in_a_key(object, *f as usize)))
        };
        match stmts.as_slice() {
            [] => Some(false),
            [a, b, c] => (group(a, 2) && set_range(b) && group(c, 0)).then_some(true),
            _ => None,
        }
    }

    /// OnAction `routine` of page `object`, with the page procedures it calls: `Some` of the facts of the action when it does
    /// exactly what the cells' actions do to Rec (one Validate of a Code field in no key with 'X', and before it at most one
    /// `:= 1` of an Integer field in no key), `None` otherwise.
    fn action_ok(&self, object: usize, routine: usize) -> Option<ActionFacts> {
        let mut steps = Vec::new();
        let mut active = Vec::new();
        let mut procedure = false;
        if !self.walk_action(object, routine, &mut active, &mut steps, &mut procedure) {
            return None;
        }
        match steps.as_slice() {
            [Step::Validate] => Some(ActionFacts {
                assign: false,
                procedure,
            }),
            [Step::Assign, Step::Validate] => Some(ActionFacts {
                assign: true,
                procedure,
            }),
            _ => None,
        }
    }

    /// Appends the steps of routine `routine` to `steps` in the order they run, and sets `procedure` when a page procedure is
    /// followed. A routine is either a forwarder, whose one statement is the call of a local procedure of the page, or the leaf,
    /// whose statements are all steps: in every `Pg_*_OneProcedure` and `_TwoProcedures` cell of ByValueHandOnPageProcedure.al
    /// the statements sit in the leaf and each routine above it holds the call alone. False for any other body, for a
    /// routine already running (recursion), and for a routine that is not the cells' (`active` holds the routines of the chain).
    fn walk_action(
        &self,
        object: usize,
        routine: usize,
        active: &mut Vec<usize>,
        steps: &mut Vec<Step>,
        procedure: &mut bool,
    ) -> bool {
        let o = &self.engine.program.objects[object];
        let r = &o.routines[routine];
        if active.contains(&routine) || r.locals.len() > r.params || !r.attributes.is_empty() || r.ret.is_some() {
            return false;
        }
        active.push(routine);
        let body: Vec<&Stmt> = code(&r.body).collect();
        let ok = match body.as_slice() {
            [
                Stmt::Expr(Expr::Call {
                    object: callee,
                    routine: next,
                    instance: None,
                    args,
                    try_call: false,
                }),
            ] => {
                *procedure = true;
                *callee == object
                    && args.is_empty()
                    && o.routines[*next].local
                    && self.walk_action(object, *next, active, steps, procedure)
            }
            _ => body.iter().all(|s| self.leaf_step(object, s, steps)),
        };
        active.pop();
        ok
    }

    /// Appends the step of statement `s` of a leaf routine; false when it is no step of the cells.
    fn leaf_step(&self, object: usize, s: &Stmt, steps: &mut Vec<Step>) -> bool {
        match s {
            Stmt::Assign(Place::Field(base, pos), Expr::Const(Const::Integer(1)))
                if self.is_page_rec(object, base)
                    && self
                        .base_normal_field(object, *pos)
                        .is_some_and(|f| matches!(f.ty, RtType::Integer))
                    && !self.in_a_key(object, *pos) =>
            {
                steps.push(Step::Assign);
                true
            }
            Stmt::Expr(Expr::Builtin { id, receiver, args, .. }) => {
                let on_rec = matches!(receiver.as_deref(), Some(Arg::Ref(p)) if self.is_page_rec(object, p));
                let validate = *id == ids::RECORD_VALIDATE_1
                    && matches!(args.as_slice(),
                        [Arg::Value(Expr::Const(Const::FieldPos(f))), Arg::Value(Expr::Const(Const::Text(t)))]
                            if t == "X"
                                && self.base_normal_field(object, *f as usize)
                                    .is_some_and(|x| matches!(x.ty, RtType::Code(_)))
                                && !self.in_a_key(object, *f as usize));
                if on_rec && validate {
                    steps.push(Step::Validate);
                }
                on_rec && validate
            }
            _ => false,
        }
    }
}
