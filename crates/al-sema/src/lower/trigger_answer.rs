//! What a page's Boolean close and record triggers answer when nothing states it (al-runner issue 12341): the client
//! presets their return value to Yes, named or not. A bare `exit;`, the end of the trigger and a read of the named
//! return value before an assignment all give that preset. The other Boolean triggers (OnFindRecord, a control's
//! OnLookup) start as No, the type's default, and OnNextRecord as 0: the plain rule of a procedure, so they need
//! nothing here (measured with a standalone app). The preset is pinned by corpus PR 3020. OnDeleteRecord is not measured
//! (no TestPage call deletes a row) and keeps the plain rule.
//!
//! Entry points: `before_body` (before the body is lowered) and `answer_preset` (after).

use super::stmt::guard_exits;
use super::*;
use al_builtins::assumptions::Assumption;
use al_syntax::ast::NodeText;

const CLOSE: &str = "onqueryclosepage";
const RECORD: [&str; 2] = ["oninsertrecord", "onmodifyrecord"];

/// How an OnInsertRecord or OnModifyRecord meets its named return value before the value is surely assigned.
#[derive(Default, Clone, Copy, PartialEq)]
pub(super) enum NamedUse {
    /// Not named at all, or assigned by a `:=` of the trigger's own statement list before any other use: the preset
    /// cannot be seen. Also a value computed from itself (`Ok := not Ok;`), which the preset turns into a veto: it keeps
    /// the default No it read before, until vetoes are served outside their pinned cells.
    #[default]
    Unused,
    /// Read before such an assignment: the preset is what it reads.
    Read,
    /// Only assigned, inside a branch or loop: the preset is the answer when that assignment does not run.
    AssignedInBranch,
}

/// A named return value that starts with the client's preset, while its trigger is lowered.
#[derive(Clone, Copy)]
pub(super) struct PresetRet {
    pub(super) local: usize,
    /// The local that notes an assignment to it (`ir::UNASSIGNED_RETURN`).
    pub(super) flag: usize,
    /// The body starts by storing the preset (`NamedUse::Read`), so a read needs no look at the flag.
    pub(super) filled: bool,
}

fn yes() -> ir::Expr {
    ir::Expr::Const(ir::Const::Boolean(true))
}

/// The preset of an unassigned named return value, behind the `flag` that notes an assignment.
fn unless_assigned(flag: usize, local: usize, mark: Option<Assumption>) -> Vec<ir::Stmt> {
    let mut preset: Vec<ir::Stmt> = mark.map(ir::Stmt::Assume).into_iter().collect();
    preset.push(ir::Stmt::Assign(ir::Place::Local(local), yes()));
    vec![ir::Stmt::If(
        ir::Expr::Unary(ir::UnOp::Not, Box::new(ir::Expr::Load(ir::Place::Local(flag)))),
        preset,
        Vec::new(),
    )]
}

/// Every mention of `name` in `n` as (`n` node, whether it is only the target of a `:=`).
fn mentions(n: &SyntaxNode, name: &str) -> impl Iterator<Item = bool> {
    n.descendants()
        .filter(move |d| {
            // The member of `Rec.<name>` is not the return value.
            let member = d
                .parent()
                .is_some_and(|p| p.kind() == SyntaxKind::MemberExpr && p.children().next().as_ref() != Some(d));
            d.kind() == SyntaxKind::NameRef
                && !member
                && ast::unquote_ident(&d.text_string()).eq_ignore_ascii_case(name)
        })
        .map(|d| {
            d.parent().is_some_and(|p| {
                p.kind() == SyntaxKind::AssignStmt && !is_compound_assign(&p) && p.children().next() == Some(d.clone())
            })
        })
}

/// Whether a `:=` gives `name` a value computed from itself, as `Ok := not Ok;` (`Ok := Ok;` is no such value).
fn computed_from_itself(body: &SyntaxNode, name: &str) -> bool {
    body.descendants()
        .filter(|s| s.kind() == SyntaxKind::AssignStmt)
        .any(|s| {
            let sides: Vec<SyntaxNode> = s.children().collect();
            let [target, value] = sides.as_slice() else {
                return false;
            };
            target.kind() == SyntaxKind::NameRef
                && mentions(target, name).next().is_some()
                && value.kind() != SyntaxKind::NameRef
                && mentions(value, name).next().is_some()
        })
}

fn named_use(body: &SyntaxNode, name: &str) -> NamedUse {
    let mut found = NamedUse::Unused;
    let mut exits = false;
    if computed_from_itself(body, name) {
        return NamedUse::Unused;
    }
    for statement in body.children() {
        let uses: Vec<bool> = mentions(&statement, name).collect();
        if uses.iter().any(|target| !target) {
            return NamedUse::Read;
        }
        if uses.is_empty() {
            exits |= statement.descendants().any(|d| d.kind() == SyntaxKind::ExitStmt);
            continue;
        }
        if statement.kind() == SyntaxKind::AssignStmt {
            // An `exit;` that may run before the assignment answers with the preset.
            return if exits { NamedUse::AssignedInBranch } else { found };
        }
        found = NamedUse::AssignedInBranch;
    }
    found
}

impl Lowerer<'_> {
    /// Sets up what the body's lowering needs for a named return value, and says how a record trigger uses its name.
    ///
    /// OnQueryClosePage with a named Boolean return value (corpus:"LT QCR Named Tests"): never assigned, the trigger
    /// answers Yes and the page closes (corpus:"LT QCR Named Tests"/OnQueryClosePage_NamedNeverAssignedHandlerOk_Observed, corpus:"LT QCR Named Tests"/OnQueryClosePage_NamedNeverAssignedHandlerCancel_Observed);
    /// read before an assignment it reads as Yes (corpus:"LT QCR Named Tests"/OnQueryClosePage_NamedReadsResultFirstHandlerOk_Observed, corpus:"LT QCR Named Tests"/OnQueryClosePage_NamedReadsResultFirstHandlerCancel_Observed, see the Load in
    /// lower/expr.rs); assigned false and ending without `exit`, the page stays open (corpus:"LT QCR Named Tests"/OnQueryClosePage_NamedFalseThenFallThroughHandlerOk_Observed, corpus:"LT QCR Named Tests"/OnQueryClosePage_NamedFalseThenFallThroughHandlerCancel_Observed). The `__assigned` flag
    /// tells an unassigned value from an assigned one.
    pub(super) fn before_body(
        &mut self,
        trigger: Option<&str>,
        ret: Option<(usize, String)>,
        body: Option<&SyntaxNode>,
        locals: &mut Vec<ir::Slot>,
    ) -> NamedUse {
        let (Some(trigger), Some((local, name))) = (trigger, ret) else {
            return NamedUse::Unused;
        };
        let used = match body {
            Some(b) if RECORD.contains(&trigger) => named_use(b, &name),
            _ => NamedUse::Unused,
        };
        let noted = match used {
            NamedUse::Unused => trigger == CLOSE,
            NamedUse::Read => body.is_some_and(|b| mentions(b, &name).any(|target| target)),
            NamedUse::AssignedInBranch => true,
        };
        if noted {
            let flag = locals.len();
            locals.push(ir::Slot::new(ir::UNASSIGNED_RETURN, RtType::Boolean));
            self.preset_ret = Some(PresetRet {
                local,
                flag,
                filled: used == NamedUse::Read,
            });
        }
        used
    }

    /// The body of the Boolean trigger `trigger` with the client's preset answer where nothing states one.
    pub(super) fn answer_preset(
        &mut self,
        trigger: Option<&str>,
        used: NamedUse,
        mut body: Vec<ir::Stmt>,
    ) -> Vec<ir::Stmt> {
        let Some(name) = trigger.filter(|n| *n == CLOSE || RECORD.contains(n)) else {
            return body;
        };
        let mark = Assumption::PageTriggerAnswerStartsYes;
        if name == CLOSE {
            // A Boolean OnQueryClosePage that reaches its end without a value lets the page close
            // (corpus:"LT QCR Branch Tests"/OnQueryClosePage_NamedTrueIfFlagFlagFalseHandlerOk_Observed and its siblings).
            if let Some(p) = self.preset_ret.take() {
                let guard = unless_assigned(p.flag, p.local, None);
                body = guard_exits(body, &guard);
                body.extend(guard);
                return body;
            }
            body = guard_exits(body, &[ir::Stmt::Assume(mark), ir::Stmt::Exit(Some(yes()))]);
            body.push(ir::Stmt::Exit(Some(yes())));
        }
        if let Some(local) = self.named_ret {
            // The client reads the value the named return value ends with (al-vm pages/record_trigger_answer.rs).
            // A trigger that only assigns it in its own statement list keeps its body as it is (`NamedUse::Unused`).
            let noted = self.preset_ret.take();
            match used {
                NamedUse::Unused => {}
                NamedUse::Read => {
                    let preset = [ir::Stmt::Assume(mark), ir::Stmt::Assign(ir::Place::Local(local), yes())];
                    body.splice(0..0, preset);
                }
                NamedUse::AssignedInBranch => {
                    if let Some(p) = noted {
                        // An extension's trigger that assigned nothing always saved the row: no new answer, no mark.
                        let own = self.ws.objects[self.oi].kind != ObjKind::PageExtension;
                        let guard = unless_assigned(p.flag, p.local, own.then_some(mark));
                        body = guard_exits(body, &guard);
                        body.extend(guard);
                    }
                }
            }
        }
        // An unnamed return value: the client reads whether an `exit(value)` ran (al-vm pages/record_trigger_answer.rs).
        body
    }
}
