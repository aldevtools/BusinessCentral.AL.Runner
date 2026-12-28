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
    /// cannot be seen.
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
    /// The local that notes an assignment to it (`ir::UNASSIGNED_RETURN`); `None` when the body has no assignment to it.
    pub(super) flag: Option<usize>,
    /// The body starts by storing the preset (`NamedUse::Read`), so a read needs no look at the flag.
    pub(super) filled: bool,
    /// A page extension's local that notes a read of the preset (`ir::PRESET_WAS_READ`): the answer of an extension that
    /// is No after such a read is not covered, so al-vm has to know it.
    pub(super) read: Option<usize>,
}

fn yes() -> ir::Expr {
    ir::Expr::Const(ir::Const::Boolean(true))
}

/// `then` behind the `flag` that notes an assignment to a named return value: it runs while the value is unassigned.
fn while_unassigned(flag: usize, then: Vec<ir::Stmt>) -> ir::Stmt {
    let unassigned = ir::Expr::Unary(ir::UnOp::Not, Box::new(ir::Expr::Load(ir::Place::Local(flag))));
    ir::Stmt::If(unassigned, then, Vec::new())
}

/// The preset stored in the named return value `local`.
fn store_preset(local: usize) -> ir::Stmt {
    ir::Stmt::Assign(ir::Place::Local(local), yes())
}

/// Every mention of `name` in `n`, and whether it is only the target of a `:=`.
fn mentions(n: &SyntaxNode, name: &str) -> impl Iterator<Item = (SyntaxNode, bool)> {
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
            let target = d.parent().is_some_and(|p| {
                p.kind() == SyntaxKind::AssignStmt && !is_compound_assign(&p) && p.children().next() == Some(d.clone())
            });
            (d, target)
        })
}

/// Whether statement `s` itself, not a statement nested in it, uses `name` other than as the target of a `:=`.
fn reads(s: &SyntaxNode, name: &str) -> bool {
    mentions(s, name).any(|(d, target)| !target && d.ancestors().find(|a| is_stmt(a.kind())).as_ref() == Some(s))
}

/// `body` with `guard` before every bare `exit;` and at its end.
fn guard_ends(body: Vec<ir::Stmt>, guard: ir::Stmt) -> Vec<ir::Stmt> {
    let mut body = guard_exits(body, std::slice::from_ref(&guard));
    body.push(guard);
    body
}

fn named_use(body: &SyntaxNode, name: &str) -> NamedUse {
    let mut found = NamedUse::Unused;
    let mut exits = false;
    for statement in body.children() {
        let uses: Vec<bool> = mentions(&statement, name).map(|(_, target)| target).collect();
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
            NamedUse::Read => body.is_some_and(|b| mentions(b, &name).any(|(_, target)| target)),
            NamedUse::AssignedInBranch => true,
        };
        let filled = used == NamedUse::Read;
        if noted || filled {
            let mut noting = |name: &str| {
                locals.push(ir::Slot::new(name, RtType::Boolean));
                locals.len() - 1
            };
            let flag = noted.then(|| noting(ir::UNASSIGNED_RETURN));
            let extension = self.ws.objects[self.oi].kind == ObjKind::PageExtension;
            let read = (extension && filled && noted).then(|| noting(ir::PRESET_WAS_READ));
            self.preset_ret = Some(PresetRet {
                local,
                flag,
                filled,
                read,
            });
            self.preset_name = filled.then_some(name);
        }
        used
    }

    /// Statement `s` of a trigger that stores the preset (`NamedUse::Read`): the mark that goes in front of it when it
    /// reads the named return value, for the runs in which no assignment gave the value yet.
    pub(super) fn preset_read_mark(&self, s: &SyntaxNode) -> Option<ir::Stmt> {
        let preset = self.preset_ret.filter(|_| {
            self.preset_name
                .as_deref()
                .is_some_and(|name| s.kind() != SyntaxKind::Block && reads(s, name))
        })?;
        let mark = ir::Stmt::Assume(Assumption::PageTriggerAnswerStartsYes);
        let Some(flag) = preset.flag else {
            return Some(mark);
        };
        let note = preset.read.map(|read| ir::Stmt::Assign(ir::Place::Local(read), yes()));
        Some(while_unassigned(flag, std::iter::once(mark).chain(note).collect()))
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
            if let Some(PresetRet {
                local,
                flag: Some(flag),
                ..
            }) = self.preset_ret.take()
            {
                return guard_ends(body, while_unassigned(flag, vec![store_preset(local)]));
            }
            body = guard_exits(body, &[ir::Stmt::Assume(mark), ir::Stmt::Exit(Some(yes()))]);
            body.push(ir::Stmt::Exit(Some(yes())));
        }
        if let Some(local) = self.named_ret {
            // The client reads the value the named return value ends with (al-vm pages/record_trigger_answer.rs).
            // A trigger that only assigns it in its own statement list keeps its body as it is (`NamedUse::Unused`).
            let flag = self.preset_ret.take().and_then(|p| p.flag);
            self.preset_name = None;
            // An extension's trigger that assigned nothing always saved the row: no new answer, no mark.
            let own = self.ws.objects[self.oi].kind != ObjKind::PageExtension;
            let mut at_end: Vec<ir::Stmt> = own.then_some(ir::Stmt::Assume(mark)).into_iter().collect();
            if used == NamedUse::AssignedInBranch {
                at_end.push(store_preset(local));
            }
            if let Some(flag) = flag.filter(|_| !at_end.is_empty()) {
                body = guard_ends(body, while_unassigned(flag, at_end));
            }
            if used == NamedUse::Read {
                // In a branch of its own, so that al-vm `assigned_by_code` can tell it from an assignment of the AL code.
                let stored = ir::Stmt::If(yes(), vec![store_preset(local)], Vec::new());
                body.insert(0, stored);
            }
        }
        // An unnamed return value: the client reads whether an `exit(value)` ran (al-vm pages/record_trigger_answer.rs).
        body
    }
}
