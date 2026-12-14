//! Where a Card stands after one of its actions set filters the row Rec stands on at the action's end does not pass: on the
//! row `Find('=><')` finds from there (the next matching row, else the one before), and with no matching row the Card closes
//! and the TestPage is not open any more. Measured by corpus PR 2058 at c322d074 (`HCL`:
//! tests/al-language/testpage/filters/HandedFilterCardLanding.al, `HPF`: HandedFilterPageFacts.al):
//! - Rec's position at the action's end decides, not the start row (HCL fact 1 and 2): SetRange alone :853 and with
//!   CurrPage.Update(false) :901 land rows 1/2/3/4 on 2/2/4/4; FindFirst :869 on 2, FindLast :885 on 4, Get(2) and Get(1)
//!   :949 on 2 from every row; Next :973 on 2/4/4/4; Modify of another field :917 shows the passing row with its new value and
//!   lands a failing one on the next match; a Modify that makes the row pass :933 stays on it.
//! - No row after it: the one before (HPF:2709 `row 4, IdThree` lands on 3); no row at all closes the Card ("The TestPage is
//!   not open." on the next read, Next and Close, HPF:2709 `row 2, IdNine`).
//! - The Card of the cells: a plain Card opened with OpenView (fields and actions, HCL:853-:973, HPF:2709; OnOpenPage,
//!   HandedFilterSources.al:1562 `action`). The variants (OpenEdit :989, a ListPart :1005, field triggers :1021, Editable = false
//!   :1037 and :1069, OnAfterGetRecord / OnAfterGetCurrRecord :1053) keep main's row: their action and row trigger bodies are
//!   not checked.
//!
//! Every cell starts the action on Rec with no filter, no MarkedOnly and the primary key ascending, on a stored row with no
//! unsaved edit, and ends it with Rec equal to its stored row and one filter in filter group 0: `SetRange(Flag, true)`, or
//! `SetRange(Id, 3)` and `SetRange(Id, 9)` on the Integer field that alone is the primary key, the primary key ascending and no
//! MarkedOnly (`card_end_view_measured`). Every other page, route and state keeps main's row, and `Find` is not asked about
//! it: another end view (`Flag = false`, another Integer field, another key, descending, MarkedOnly, a filter group, a Code or
//! an Option filter, no filter or two), a page extension trigger, a subscriber, another page trigger, a systempart, a part.
//! Assumption card-action-filtered-row-lands. Entry points: `card_action_start` and `card_lands_after_action` (by
//! `run_action_body`).

use super::*;
use al_builtins::assumptions::{Assumption, assume};
use al_builtins::record_op::RecordOp;

impl Session {
    /// Before the body of an action on page `st`: Rec's fields when it has the view of every cell (no filter, no MarkedOnly,
    /// the primary key ascending: HCL:853 `start ... flag filter=`, HandedFilterSources.al:1562 `start=-`), else `None`.
    pub(super) fn card_action_start(&self, st: &St) -> Option<Vec<Value>> {
        if !self.has_source(st) {
            return None;
        }
        let rec = self.page_rec(st);
        let r = rec.borrow();
        (r.filters.is_empty() && !r.marked_only && r.key == 0 && r.ascending).then(|| r.fields.to_vec())
    }

    /// After the body of an action on page `st`: a measured Card whose Rec no longer passes its own filters moves to the row
    /// `Find('=><')` finds, or closes when there is none (module header). `start`: `card_action_start` before the body.
    pub(super) fn card_lands_after_action(&mut self, st: &St, start: Option<Vec<Value>>) -> Result<(), Signal> {
        if start.is_none() || !self.card_landing_page(st) {
            return Ok(());
        }
        let rec = self.page_rec(st);
        if !self.card_end_view_measured(&rec)? {
            return Ok(());
        }
        let Some(stored) = self.stored_row(&rec)? else {
            return Ok(());
        };
        if !Self::same_values(&rec.borrow().fields, &stored) {
            return Ok(());
        }
        let probe = Rc::new(RefCell::new(rec.borrow().clone()));
        self.ret_used = true;
        if matches!(
            self.record_op(RecordOp::Find, &probe, &mut [Value::Text("=".to_string().into())])?,
            Value::Boolean(true)
        ) {
            return Ok(());
        }
        assume(Assumption::CardActionFilteredRowLands);
        self.ret_used = true;
        let found = self.record_op(RecordOp::Find, &probe, &mut [Value::Text("=><".to_string().into())])?;
        if matches!(found, Value::Boolean(true)) {
            let fields = probe.borrow().fields.clone();
            rec.borrow_mut().fields = fields;
        } else {
            self.mark_closed(st);
        }
        Ok(())
    }

    /// Whether the OnAction routine `r` of control `idx` runs only statements the cells ran (HCL:125-:215, HFS:1562): `SetRange`,
    /// `SetFilter`, `FindFirst`, `FindLast`, `Get`, `Next`, `Modify` of a record, `CurrPage.Update(false)`, an assignment, an
    /// `if`, `case`, `for` or `exit` of those, `FieldRef.SetRange` and `SetFilter` through `RecordRef.GetTable` and `SetTable`,
    /// the `Dictionary.Set`, `Format` and `FieldRef.GetFilter` of the cells' observer, and calls of procedures whose bodies hold
    /// only those, at any depth (a call cycle ends at a routine already visited). Any other statement (`CurrPage.Update` with
    /// true, `SaveRecord`, `Insert`, `Delete`, `Rename`, `Reset`, any other builtin) keeps main's row.
    pub(super) fn action_body_measured(&self, st: &St, idx: usize, r: usize) -> bool {
        let engine = self.engine();
        let object = page_of(&engine, st).controls[idx]
            .owner
            .unwrap_or(st.borrow().object as usize);
        let mut visited = vec![(object, r)];
        engine.program.objects[object].routines[r]
            .body
            .read(|stmts| self.stmts_measured(&engine, stmts, &mut visited))
    }

    /// `visited`: the routines whose bodies are checked or being checked, so a call cycle ends at a routine already seen.
    fn stmts_measured(&self, engine: &Engine, stmts: &[al_ir::Stmt], visited: &mut Vec<(usize, usize)>) -> bool {
        use al_ir::{Expr, Stmt};
        stmts.iter().all(|s| match s {
            Stmt::Pos(_) | Stmt::Assume(_) | Stmt::TddMark(_) => true,
            Stmt::Expr(e) => self.expr_measured(engine, e, visited),
            Stmt::If(c, a, b) => {
                self.expr_measured(engine, c, visited)
                    && self.stmts_measured(engine, a, visited)
                    && self.stmts_measured(engine, b, visited)
            }
            Stmt::Assign(_, e) => self.expr_measured(engine, e, visited),
            Stmt::Exit(e) => e.as_ref().is_none_or(|e| self.expr_measured(engine, e, visited)),
            Stmt::Case {
                scrutinee,
                branches,
                otherwise,
                ..
            } => {
                self.expr_measured(engine, scrutinee, visited)
                    && branches.iter().all(|(pats, body)| {
                        pats.iter().all(|p| matches!(p, al_ir::SetElem::One(Expr::Const(_))))
                            && self.stmts_measured(engine, body, visited)
                    })
                    && self.stmts_measured(engine, otherwise, visited)
            }
            Stmt::For { from, to, body, .. } => {
                self.expr_measured(engine, from, visited)
                    && self.expr_measured(engine, to, visited)
                    && self.stmts_measured(engine, body, visited)
            }
            _ => false,
        })
    }

    fn expr_measured(&self, engine: &Engine, e: &al_ir::Expr, visited: &mut Vec<(usize, usize)>) -> bool {
        use al_ir::{Arg, Const, Expr};
        match e {
            Expr::Builtin { id, args, .. } => match id.name() {
                "Record.SetRange#1" | "Record.SetFilter#1" | "Record.FindFirst#1" | "Record.FindLast#1"
                | "Record.Get#1" | "Record.Next#1" | "Record.Modify#1" => true,
                "System.Format#1"
                | "Dictionary.Set#1"
                | "RecordRef.GetTable#1"
                | "RecordRef.SetTable#1"
                | "RecordRef.Field#1"
                | "RecordRef.Field#2"
                | "FieldRef.GetFilter#1"
                | "FieldRef.SetRange#1"
                | "FieldRef.SetFilter#1" => args
                    .iter()
                    .all(|a| matches!(a, Arg::Value(x) if self.expr_measured(engine, x, visited))),
                "Page.Update#1" => matches!(args.as_slice(), [Arg::Value(Expr::Const(Const::Boolean(false)))]),
                _ => false,
            },
            Expr::Const(_) | Expr::Load(_) => true,
            Expr::Convert(_, x) => self.expr_measured(engine, x, visited),
            Expr::Binary(_, a, b) => self.expr_measured(engine, a, visited) && self.expr_measured(engine, b, visited),
            Expr::Call {
                object,
                routine,
                args,
                try_call: false,
                ..
            } => {
                if !args.iter().all(|a| match a {
                    Arg::Value(x) => self.expr_measured(engine, x, visited),
                    _ => true,
                }) {
                    return false;
                }
                if visited.contains(&(*object, *routine)) {
                    return true;
                }
                visited.push((*object, *routine));
                engine.program.objects[*object].routines[*routine]
                    .body
                    .read(|stmts| self.stmts_measured(engine, stmts, visited))
            }
            _ => false,
        }
    }

    /// The view every action of the cells ends with, by equality: `SetRange(Flag, true)` (HCL:853-:973), or `SetRange(Id, 3)` and
    /// `SetRange(Id, 9)` (HPF:2709) on the Integer field that alone is the primary key; one filter in filter group 0, the
    /// primary key ascending and no MarkedOnly. Any other end view (`Flag = false`, an Integer field outside the primary key,
    /// another key, descending, MarkedOnly, a filter group, a Code or an Option filter, no filter or two) keeps main's row, and
    /// `Find` is not asked about it.
    fn card_end_view_measured(&self, rec: &Rec) -> Result<bool, Signal> {
        use al_builtins::filter::FilterExpr;
        let table = self.table(rec)?;
        let r = rec.borrow();
        let measured = |f: &al_builtins::filter::FieldFilter| {
            f.group == 0
                && match &f.expr {
                    FilterExpr::Range(Some(Value::Boolean(true)), Some(Value::Boolean(true))) => true,
                    FilterExpr::Range(Some(Value::Integer(a)), Some(Value::Integer(b))) => {
                        a == b && table.keys[0] == [f.field]
                    }
                    _ => false,
                }
        };
        Ok(r.key == 0 && r.ascending && !r.marked_only && matches!(r.filters.as_slice(), [f] if measured(f)))
    }

    /// The Card of the cells (module header): the plain Card of every action body (HCL:853-:973): PageType Card over a stored
    /// table, opened with the test's OpenView at the top level, still as it opened, on a stored row with no edit, with field
    /// controls without triggers, no part, no Editable property, no page trigger but OnOpenPage, no page extension trigger and no
    /// subscriber.
    fn card_landing_page(&self, st: &St) -> bool {
        let object = st.borrow().object as usize;
        let engine = self.engine();
        let page = page_of(&engine, st);
        let s = st.borrow();
        let rec = self.page_rec(st);
        let only = |names: &[&str]| page.triggers.iter().all(|(n, _)| names.contains(&n.as_str()));
        let plain = s.mode == PageMode::View
            && page.controls.iter().all(|c| match c.kind {
                al_ir::ControlKind::Part => false,
                al_ir::ControlKind::Field => c.triggers.is_empty(),
                _ => true,
            })
            && self.object_property(object, "Editable").is_none()
            && only(&["onopenpage"]);
        engine.object_facts[object].page_type == Some(al_ir::PageType::Card)
            && s.opened_by_test
            && matches!(s.mode, PageMode::View | PageMode::Edit)
            && !s.modal
            && s.host.is_none()
            && s.still_as_opened()
            && s.cursor == Cursor::Row
            && !s.draft
            && !s.dirty
            && plain
            && page.dropped_parts == 0
            && page.ext_triggers.is_empty()
            && !engine.events.any_subscriber_of(object)
            && !rec.borrow().temporary
    }
}
