//! The lookup of a TableRelation field from a List whose handler of the lookup page only closes it (assumption
//! relation-lookup-close-only: open corpus PR 2349, LookupCloseOnlyTests.al at b46cb9f5bf, the file every line below cites).
//! The gate decides before the lookup page opens, by what can run between `Lookup()` and the return of the handler: what the
//! cells measured not to run (the actions, the views, the card of `CardPageId`, the triggers, procedures, subscribers and
//! extensions of the related table) is not compared; a page with a trigger or an event subscriber of its own stays out. Only an
//! admitted lookup takes `TestPage.Close()` in the handler (`relation_lookup_close.rs` `pinned_origin`). Owner of:
//! `relation_close_only` (the gate), `close_only_page_is` (the lookup page's controls and code), `handler_only_closes` (the
//! handler's body) and `relation_close_only_ran` (what the handler's calls did, and the flag). Entry points: `relation_close_only`,
//! `relation_footprint` and `relation_close_only_ran`, all called by `lookup_through_page`.

use super::relation_lookup_close::RelationOrigin;
use super::*;
use al_builtins::builtin_id::BuiltinId;
use al_ir::{Arg, Expr, Place, Stmt};

impl Session {
    /// Whether the lookup of control `idx` of the List `st` (field `field`) onto `related` holds every fact of the cells of
    /// corpus PR 2349; `false` for every other lookup, which keeps the path it has. Each fact is read by equality with the
    /// cell that measured it:
    /// - the host: a List the test opened with OpenEdit (`relation_host`; every cell opens its host with `OpenEdit`), the
    ///   control a field of Rec declared by the page with no trigger (`relation_control_plain`), its table field with no
    ///   OnLookup (a table field's or a page control's OnLookup runs instead of the lookup page and no handler is called,
    ///   :4533 HL_NewUntouched_Ref2_TableFieldOnLookup, :4636 HLK_NewTypedKey_PageFieldOnLookup). Nothing else of the host is
    ///   read: `Lookup()` runs no host trigger and changes neither the field nor a row, with a new row untouched, with a key
    ///   typed or stored (:4318 HL_NewUntouched_Ref, :4352, :4388), `Visible` bound to a variable (:4705
    ///   HVF_NewTypedKey_VisibleVariableFalse), a key field looked up (:4811 HK_NewUntouched_KeyField, :6263
    ///   K2_LookupK1_OtherBlank_HostEmpty, :6417 K2_LookupK2_OtherBlank_HostEmpty), FlowFields on the page (:6571
    ///   HF_FlowFields_NewUntouched), a trigger on another field that calls a procedure (:6695 HV_NoteValidate_NewUntouched);
    /// - the relation: `plain_field_relation`;
    /// - the lookup page: `close_only_page_is`;
    /// - the handler: `handler_only_closes`.
    ///
    /// The related rows are not read: 0, 1, 3 and 50 rows give the same (:1974 to :4282).
    pub(super) fn relation_close_only(&self, st: &St, idx: usize, field: &ir::Field, related: &St) -> bool {
        let page = related.borrow().object;
        self.relation_host(st) == Some(RelationOrigin::List)
            && field.on_lookup.is_none()
            && Self::plain_field_relation(field)
            && self.relation_control_plain(st, idx)
            && self.close_only_page_is(related)
            && self.handler_only_closes(page)
    }

    /// The relation is the one the field's declaration writes, with one arm, no condition and no where(): the only kind the
    /// cells have (corpus PR 2349, LookupCloseOnlyObjects.al at b46cb9f5bf, `LKC Host` field "Ref", :4318 HL_NewUntouched_Ref).
    /// A control's own TableRelation (its field has none), an `if`/`else` relation and one a `modify(..)` set are not measured.
    fn plain_field_relation(field: &ir::Field) -> bool {
        field.relation
            && field.relation_set_by == ir::RelationSetBy::Declaration
            && matches!(field.relation_arms.as_slice(), [arm]
                if arm.conditions.is_empty() && arm.wheres.as_ref().is_some_and(Vec::is_empty))
    }

    /// The lookup page `related` is a shape the cells measured to run no code of its own between the open and the close of the
    /// handler:
    /// - a List with `Editable = false` and no property but the plain ones, `Editable` and `CardPageId` (:1529
    ///   B0_BareBaseline_NewRow_Rows1; the card is never opened and its code never runs, :1257 A5_CardPageWithCode_NewRow_Rows1);
    /// - no trigger of the page, no trigger of an extension and no event subscriber of the page: OnInit, OnOpenPage,
    ///   OnAfterGetRecord, OnQueryClosePage and OnClosePage run before and at the close (:1563, :1597, :1631, :1699, :1733:
    ///   B1, B2, B3, B5, B6), in an order this path does not serve. OnAfterGetCurrRecord never runs in BC (:1665
    ///   B4_OnAfterGetCurrRecord_NewRow_Rows1, :1767 B7, :1801 B8) but the runner runs it at the open, so a page with one is
    ///   not admitted either;
    /// - controls: a repeater, a group or an action group without trigger, a field of Rec without trigger or one that a literal
    ///   `Visible = false` hides (:1393 A9_HiddenControls_NewRow_Rows1: its OnValidate and OnDrillDown never run), an action
    ///   whose only trigger is OnAction (an action never runs, :1121 A1_Action_NewRow_Rows1, :1155
    ///   A2_PromotedAction_NewRow_Rows1, :1189 A3_RunObjectWithLink_NewRow_Rows1), every property a literal, and from a page
    ///   extension a field of Rec without trigger (:1870 B10_ExtensionAddsField_NewRow_Rows1, :6930
    ///   CX_Rows1_Blank_NewUntouched). A `views` block is no control and runs nothing (:1223 A4_Views_NewRow_Rows1). The
    ///   related table is not read: its triggers, field triggers, procedures, subscribers and table extensions never run
    ///   (:1291 A6, :1325 A7, :1359 A8, :1427 A10, :1461 A11), and a FlowField the page shows runs no AL (:1835
    ///   B9_FlowField_NewRow_Rows1).
    fn close_only_page_is(&self, related: &St) -> bool {
        let engine = self.engine();
        let object = related.borrow().object as usize;
        let page = page_of(&engine, related);
        let controls_ok = page.controls.iter().all(|c| {
            let literal = c.props.iter().all(|(_, v)| matches!(v, ir::PropVal::Lit(_)));
            if !literal || !c.ext_triggers.is_empty() {
                return false;
            }
            match (&c.kind, c.owner.is_some()) {
                (&(ir::ControlKind::Repeater | ir::ControlKind::Group | ir::ControlKind::ActionGroup), false) => {
                    c.binding == ir::Binding::None && c.triggers.is_empty()
                }
                (&ir::ControlKind::Field, _) => {
                    let hidden =
                        matches!(c.prop("visible"), Some(ir::PropVal::Lit(t)) if t.eq_ignore_ascii_case("false"));
                    matches!(c.binding, ir::Binding::Field(_)) && (c.triggers.is_empty() || hidden)
                }
                (&ir::ControlKind::Action, false) => c.triggers.iter().all(|(n, _)| n == "onaction"),
                _ => false,
            }
        });
        engine.object_facts[object].page_type == Some(ir::PageType::List)
            && Self::relation_page_editable_false(&engine, related)
            && super::pinned_shape::properties_within(&engine, object, &["editable", "cardpageid"])
            && page.unsupported.is_empty()
            && page.triggers.is_empty()
            && page.ext_triggers.is_empty()
            && !engine.events.any_subscriber_of(object)
            && controls_ok
    }

    /// The test's handler for the lookup page `page` has the body `<Page>.Close()` among calls that name no part of the page:
    /// the one statement that uses the page parameter, and around it calls of a procedure with literal arguments (a codeunit's
    /// `Enqueue(true)`, a log call before and after the close; what such a call does is checked after the run,
    /// `relation_close_only_ran`). Any other body (a read of a control, a GoToKey, OK or Cancel, a branch, a second use
    /// of the page) is not admitted. Every cell's handler is `Close()` with log calls (:1529 B0_BareBaseline_NewRow_Rows1).
    fn handler_only_closes(&self, page: u32) -> bool {
        let Some((object, routine)) = self.bound_test_page_handler(UiKind::ModalPage, page) else {
            return false;
        };
        let Some(close) = BuiltinId::of("TestPage.Close#1") else {
            return false;
        };
        let engine = self.engine();
        let routine = &engine.program.objects[object].routines[routine];
        let stmts: Vec<&Stmt> = routine
            .body
            .stmts()
            .iter()
            .filter(|s| !matches!(s, Stmt::Pos(_) | Stmt::Assume(_)))
            .collect();
        let is_close = |s: &&Stmt| {
            matches!(
                s,
                Stmt::Expr(Expr::Builtin { id, receiver: Some(recv), args, .. })
                    if *id == close && args.is_empty() && matches!(&**recv, Arg::Ref(Place::Local(0)))
            )
        };
        routine.params == 1
            && stmts.iter().filter(|s| is_close(s)).count() == 1
            && stmts
                .iter()
                .all(|s| is_close(s) || matches!(s, Stmt::Expr(e) if is_literal_call(e)))
    }

    /// What a run of the handler's calls can have done to the database, the transaction and the UI ([`Footprint`]).
    pub(super) fn relation_footprint(&self) -> Footprint {
        Footprint {
            writes: self.store.writes(),
            commits: self.commits,
            rollbacks: self.rollbacks,
            handlers: self.ui_handler_runs(),
        }
    }

    /// An admitted lookup ran, with the outcome `ran`. A run that raised, or whose handler made no `Close()` on the lookup
    /// page, keeps its result: main answers it. A run that closed the page and returned is what main refuses, and is served
    /// here, flagged: the cells measured calls that only write to the memory of a codeunit (the log), so a call that wrote to a
    /// table, ended the transaction or ran another handler since `before` is refused. The static test of the body
    /// (`handler_only_closes`) does not look into a callee; this one sees what a callee did, whatever it called.
    pub(super) fn relation_close_only_ran(
        &self,
        related: &St,
        before: Footprint,
        ran: &Result<Value, Signal>,
    ) -> Result<(), Signal> {
        if ran.is_err() || Self::pinned_origin(related).is_none() {
            return Ok(());
        }
        // The lookup page's own handler runs once between the two footprints; another one is a dialog, a message or a page a
        // call of the handler raised.
        let only_the_handler = Footprint {
            handlers: before.handlers + 1,
            ..before
        };
        if self.relation_footprint() != only_the_handler {
            return unsupported(
                "a TableRelation lookup whose handler only closes the page, run after a call of the handler wrote to the database, ended the transaction or ran another handler (not measured)",
            );
        }
        al_builtins::assumptions::assume(al_builtins::assumptions::Assumption::RelationLookupCloseOnly);
        Ok(())
    }
}

/// The counts of [`Session::relation_footprint`]. Every count only goes up, so a write that is undone, or one that leaves the
/// row count equal, still moves it.
#[derive(Clone, Copy, PartialEq, Eq)]
pub(super) struct Footprint {
    writes: u64,
    commits: u64,
    rollbacks: u64,
    /// The handlers of the test that ran.
    handlers: u64,
}

/// A call of a procedure on the current instance or on a global codeunit variable, every argument a literal.
fn is_literal_call(e: &Expr) -> bool {
    fn literal(e: &Expr) -> bool {
        match e {
            Expr::Const(_) => true,
            Expr::Convert(_, inner) => literal(inner),
            _ => false,
        }
    }
    let Expr::Call {
        instance,
        args,
        try_call: false,
        ..
    } = e
    else {
        return false;
    };
    instance
        .as_ref()
        .is_none_or(|i| matches!(&**i, Expr::Load(Place::Global(_))))
        && args.iter().all(|a| matches!(a, Arg::Value(v) if literal(v)))
}
