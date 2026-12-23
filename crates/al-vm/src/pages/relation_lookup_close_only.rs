//! The lookup of a TableRelation field from a List whose handler of the lookup page only closes it (assumption
//! relation-lookup-close-only: open corpus PR 2349, LookupCloseOnlyTests.al at b46cb9f5bf, the file every line below cites).
//! The gate decides before the lookup page opens, by what can run between `Lookup()` and the return of the handler: what the
//! cells measured not to run (the actions, the views, the card of `CardPageId`, the triggers, procedures, subscribers and
//! extensions of the related table) is not compared; a page with a trigger or an event subscriber of its own stays out. Only an
//! admitted lookup takes `TestPage.Close()` in the handler (`relation_lookup_close.rs` `pinned_origin`). Owner of:
//! `relation_close_only` (the gate), `close_only_host_is` (the host page and its row), `host_table_plain` (the source table),
//! `plain_field_relation` (the looked-up field's relation), `close_only_page_is` (the lookup page's controls and code),
//! `handler_only_closes` (the handler's body) and `relation_close_only_ran` (what the handler's calls did, and the flag). Entry points: `relation_close_only`,
//! `relation_footprint` and `relation_close_only_ran`, all called by `lookup_through_page`.

use super::relation_lookup_close::RelationOrigin;
use super::*;
use al_builtins::builtin_id::BuiltinId;
use al_builtins::value::RtType;
use al_ir::{Arg, Expr, Place, Stmt};

impl Session {
    /// Whether the lookup of control `idx` of the List `st` (field `field`) onto `related` holds every fact of the cells of
    /// corpus PR 2349; `false` for every other lookup, which keeps the path it has. Each fact is read by equality with the
    /// cell that measured it:
    /// - the host: `close_only_host_is`;
    /// - the looked-up field: a Normal Code[20] field (every looked-up field of the cells) with no OnLookup (a table field's or a page
    ///   control's OnLookup runs instead of the lookup page and no handler is called, :4533
    ///   HL_NewUntouched_Ref2_TableFieldOnLookup, :4636 HLK_NewTypedKey_PageFieldOnLookup);
    /// - the relation: `plain_field_relation`;
    /// - the lookup page: `close_only_page_is`;
    /// - the handler: `handler_only_closes`.
    ///
    /// The related rows are not read: 0, 1 and 3 rows, and 50 rows with a blank field, give the same (:1974 to :4282).
    pub(super) fn relation_close_only(&self, st: &St, idx: usize, field: &ir::Field, related: &St) -> bool {
        let page = related.borrow().object;
        self.close_only_host_is(st, idx)
            && field.stored
            && field.ty == RtType::Code(Some(20))
            && field.on_lookup.is_none()
            && Self::plain_field_relation(field)
            && self.close_only_page_is(related)
            && self.handler_only_closes(page)
    }

    /// The host page `st`, looked up at control `idx`, is a shape of the hosts of the cells: a List the test opened with OpenEdit
    /// (`relation_host`: no page extension, no event subscriber of the page), with no page property but the plain ones (no
    /// temporary source), no trigger but OnOpenPage, and no control but a repeater and, in it, fields of Rec without trigger
    /// (no part, no action). The looked-up control is one of those and sets nothing but `Visible`, a caption, a tooltip and
    /// an application area. Such hosts: corpus PR 2349, LookupCloseOnlyObjects.al at b46cb9f5bf, pages "LKC Host List",
    /// "LKC HostK List", "LKC HostK2 List", "LKC HostF List", "LKC HostV List", "LKC HostW List", "LKC HostL VisF" and
    /// "VisT"; the states a new row untouched, with a typed key and a stored row (:4036, :4070, :4106
    /// S_B0_Rows1_Blank_*), `Visible` bound to a variable that OnOpenPage sets or leaves (:4705
    /// HVF_NewTypedKey_VisibleVariableFalse, :4741 HVT_NewTypedKey_VisibleVariableTrue), a key field looked up (:4811
    /// HK_NewUntouched_KeyField, :6263 K2_LookupK1_OtherBlank_HostEmpty), a host table with triggers and a field
    /// OnValidate (:5091 HW_NewUntouched_WholeShape, :6695 HV_NoteValidate_NewUntouched), FlowFields (:6571
    /// HF_FlowFields_NewUntouched). The source table is a Normal table with no table extension and no event subscriber: no
    /// table of these hosts is otherwise. The page is editable at the lookup (no cell calls `CurrPage.Editable(false)`), and a
    /// stored row holds no unsaved change: the one cell with one (:6804 HV_NoteValidate_NoteTypedBeforeLookup, a new row with
    /// its key and then another field typed) does not read whether Lookup() saves that field.
    fn close_only_host_is(&self, st: &St, idx: usize) -> bool {
        if self.relation_host(st) != Some(RelationOrigin::List) || !self.relation_control_plain(st, idx) {
            return false;
        }
        let stored_row_changed = {
            let s = st.borrow();
            s.dirty && !s.draft
        };
        if stored_row_changed || !self.page_editable(st) {
            return false;
        }
        let engine = self.engine();
        let object = st.borrow().object as usize;
        let page = page_of(&engine, st);
        let in_repeater = |c: &ir::Control| {
            c.parent
                .is_some_and(|p| page.controls[p].kind == ir::ControlKind::Repeater)
        };
        super::pinned_shape::properties_within(&engine, object, &[])
            && page.triggers.iter().all(|(n, _)| n == "onopenpage")
            && page.controls.iter().all(|c| match c.kind {
                ir::ControlKind::Repeater => c.binding == ir::Binding::None && c.triggers.is_empty(),
                ir::ControlKind::Field => {
                    matches!(c.binding, ir::Binding::Field(_)) && c.triggers.is_empty() && in_repeater(c)
                }
                _ => false,
            })
            && super::pinned_shape::props_in(
                &page.controls[idx].props,
                &["visible", "applicationarea", "caption", "tooltip"],
            )
            && self.host_table_plain(st)
    }

    /// The source table of page `st` has `TableType` Normal (or none), no table extension and no event subscriber.
    fn host_table_plain(&self, st: &St) -> bool {
        let rec = self.page_rec(st);
        let Ok(table) = self.table(&rec) else {
            return false;
        };
        let object = table.object as usize;
        let engine = self.engine();
        matches!(
            engine.object_facts[object].table_type,
            None | Some(ir::TableType::Normal)
        ) && engine.program.objects[object]
            .table
            .as_ref()
            .is_some_and(|t| t.extensions.is_empty())
            && !engine.events.any_subscriber_of(object)
    }

    /// The relation has one arm, no condition and no where(): the only kind the
    /// cells have (corpus PR 2349, LookupCloseOnlyObjects.al at b46cb9f5bf, `LKC Host` field "R_b0", :4106
    /// S_B0_Rows1_Blank_Existing).
    /// A control's own TableRelation (its field has none) and an `if`/`else` relation are not measured.
    /// `TableRelation = Table;` is the same arm with the related table's primary key field: a lookup over that form writes
    /// the picked row's key (corpus:"PGA LC Lookup Handler Close"/CardField_Lookup_HandlerOkOnOtherRow).
    fn plain_field_relation(field: &ir::Field) -> bool {
        field.relation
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
    /// the one statement that uses the page parameter, and around it calls of a procedure of a global codeunit variable with literal arguments (a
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
        let globals = &engine.program.objects[object].globals;
        let test = |o: u32| Self::is_test_codeunit(&engine.program.objects[o as usize]);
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
                .all(|s| is_close(s) || matches!(s, Stmt::Expr(e) if is_literal_call(e, globals, &test)))
    }

    /// What a run of the handler's calls can have done that the session counts or holds ([`Footprint`]).
    pub(super) fn relation_footprint(&self) -> Footprint {
        Footprint {
            writes: self.store.writes(),
            commits: self.commits,
            rollbacks: self.rollbacks,
            handlers: self.ui_handler_runs(),
            caught_errors: self.caught_errors(),
            last_error: self.last_error.clone(),
            traps: self.pages.traps.len(),
            bindings: self.bound_subscriptions(),
            random: self.random_state(),
            state: self.state_stamp(),
        }
    }

    /// An admitted lookup ran, with the outcome `ran`. A run that raised, or whose handler made no `Close()` on the lookup
    /// page, keeps its result: main answers it. A run that closed the page and returned is what main refuses, and is served
    /// here, flagged: the cells measured calls that only write to the memory of a codeunit (the log), so a call that changed
    /// anything [`Footprint`] holds since `before` is refused. The static test of the body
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
                "a TableRelation lookup whose handler only closes the page, run after a call of the handler did more than write to a codeunit's memory (not measured)",
            );
        }
        al_builtins::assumptions::assume(al_builtins::assumptions::Assumption::RelationLookupCloseOnly);
        Ok(())
    }
}

/// What [`Session::relation_footprint`] takes. The counts only go up, so a write that is undone, or one that leaves the row
/// count equal, still moves them. Not seen: a read of a table, a write of a temporary record and what else lives in the
/// memory of a codeunit or a variable.
#[derive(PartialEq)]
pub(super) struct Footprint {
    writes: u64,
    commits: u64,
    rollbacks: u64,
    /// The handlers of the test that ran.
    handlers: u64,
    caught_errors: u64,
    /// `ClearLastError` empties it.
    last_error: al_builtins::native::AlError,
    /// The number of traps still open: `Page.Run` onto a trap set before takes it (one the call set itself is not seen).
    traps: usize,
    /// `BindSubscription`.
    bindings: Vec<usize>,
    random: crate::state_stamp::RandomState,
    /// The session language, `WorkDate`, number sequences and isolated storage.
    state: crate::state_stamp::StateStamp,
}

/// A call of a procedure on a global codeunit variable of `globals`, every argument a literal. Not one: a procedure of the
/// handler's own codeunit, or of a variable of a test codeunit (`test`, by object index): it can reach TestPage variables. Every cell's calls are on a global codeunit variable
/// (:1006 H_b0, `Log.Add`).
fn is_literal_call(e: &Expr, globals: &[ir::Slot], test: &dyn Fn(u32) -> bool) -> bool {
    fn literal(e: &Expr) -> bool {
        match e {
            Expr::Const(_) => true,
            Expr::Convert(_, inner) => literal(inner),
            _ => false,
        }
    }
    let Expr::Call {
        instance: Some(instance),
        args,
        try_call: false,
        ..
    } = e
    else {
        return false;
    };
    matches!(&**instance, Expr::Load(Place::Global(g))
        if globals.get(*g).is_some_and(|s| matches!(s.ty, RtType::Codeunit(o) if !test(o))))
        && args.iter().all(|a| matches!(a, Arg::Value(v) if literal(v)))
}
