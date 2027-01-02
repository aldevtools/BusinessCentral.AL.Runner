//! ADR-062 stage 3: Execute checks around code a platform event starts (table triggers, event subscribers, OnOpenPage).
//! Values: corpus `corpus:"LT Y84 Perm Execute"` (Y84_Exec_*, BC 29.0 Linux CI).

use crate::Session;
use crate::permissions::{Access, Op};
use al_builtins::native::Signal;
use al_builtins::record_op::RecordOp;
use al_builtins::value::Value;

impl Session {
    /// A record write that runs a table trigger needs Execute on the table first, before the table data permission
    /// (corpus:"LT Y84 Perm Execute" Y84_Exec_TableDenied `t2_run`, `t2_call`: a set with table data but no Execute on the table
    /// gives `(Table <id> <name> Execute: <app>)`, not the Insert denial). A write that runs no trigger loads no code and is
    /// not checked (Insert(false) and a table without the trigger are not pinned and not checked).
    pub(crate) fn permission_table_trigger_execute(
        &mut self,
        method: RecordOp,
        rec: &crate::records::Rec,
        args: &[Value],
        object: usize,
    ) -> Result<(), Signal> {
        let trigger = match method {
            RecordOp::Insert => "OnInsert",
            RecordOp::Modify => "OnModify",
            RecordOp::Delete => "OnDelete",
            _ => return Ok(()),
        };
        if !matches!(args.first(), Some(Value::Boolean(true))) {
            return Ok(());
        }
        let t = self.table(rec)?;
        if self.table_trigger(&t, trigger).is_none() {
            return Ok(());
        }
        self.permission_gate_execute(object)
    }

    /// Whether the call about to start is made by the code of an event subscriber. The code a subscriber calls is not
    /// checked for Execute (corpus:"LT Y84 Perm Execute" Y84_Exec_Subscriber `sub_tab`, `sub_sub`, `sub_both`: a codeunit method called
    /// from a subscriber runs under a set with no Execute on it, with and without the subscriber's own Execute).
    pub(crate) fn permission_caller_is_subscriber(&self) -> bool {
        if self.permission_caller.is_some() {
            return false;
        }
        let (Some(&object), Some(frame)) = (self.frames.last(), self.call_stack.last()) else {
            return false;
        };
        self.is_subscriber_routine(object, frame)
    }

    /// Whether an event subscriber is on the call stack (a boundary the probe did not cross): the subscriber's own body, or code it
    /// called. The start gate of a report that declares InherentPermissions or InherentEntitlements refuses such a start: the
    /// probe (corpus PR 2075) starts from test code, and what BC checks below a subscriber is measured for its immediate callee only.
    pub(crate) fn permission_stack_has_subscriber(&self) -> bool {
        self.frames
            .iter()
            .rev()
            .zip(self.call_stack.iter().rev())
            .any(|(&object, frame)| !frame.event && self.is_subscriber_routine(object, frame))
    }

    fn is_subscriber_routine(&self, object: usize, frame: &crate::CallFrame) -> bool {
        self.engine.program.objects[object].routines[frame.routine]
            .attributes
            .iter()
            .any(|a| a.name.eq_ignore_ascii_case("EventSubscriber"))
    }

    /// The page whose OnOpenPage, OnInit or OnAfterGetRecord (corpus:"LT Y90 Perm OpenPage"/Y90_Open_TriggerKinds `on_init`, `after_get_record`) makes the call about to start, when the session grants Execute on codeunits by no wildcard
    /// (an exact set). A codeunit call from OnOpenPage then ends the open with `Page <name> has to close.`, code
    /// `FormAbort:Permission`, whether the codeunit is granted or not (corpus:"LT Y84 Perm Execute" Y84_Exec_PageOpen `page_page`,
    /// `page_both`). Under a session that grants Execute on codeunits by wildcard the call is checked as any other (corpus:"LT Y93 Wild Scope"/Y93_OpenPage_Neighbour).
    pub(crate) fn permission_open_page_abort(&self, callee: usize) -> Option<Signal> {
        if self.permission_caller.is_some() {
            return None;
        }
        let (&object, frame) = (self.frames.last()?, self.call_stack.last()?);
        let heads = self.engine.program.objects.heads();
        let routine = &self.engine.program.objects[object].routines[frame.routine];
        if heads[object].kind != al_ir::ObjKind::Page
            || !routine.is_trigger
            || !["OnOpenPage", "OnInit", "OnAfterGetRecord"]
                .iter()
                .any(|n| routine.name.eq_ignore_ascii_case(n))
            || heads[callee].kind != al_ir::ObjKind::Codeunit
        {
            return None;
        }
        let eff = self.permissions.as_ref()?;
        let wildcard = Access {
            kind: 5,
            id: u32::MAX,
            op: Op::Execute,
        };
        // The callee is granted by name (a set the test assigned lists `codeunit "X" = X`): corpus:"LT Y90 Perm OpenPage"/Y90_Open_D365BasicPlusAppSet (Y90_Open_D365BasicPlusAppSet,
        // `Set('D365 BASIC')` + `Assign` of a set that grants the callee by name) opens the page, and so does an exact set with `system * = X`
        // and the callee by name (corpus:"LT Y90 Perm OpenPage"/Suspect_Open_CodeunitStarSystemStarSet, `exact_sys_star`, set LT Y90 P PagesSys). corpus:"LT Y84 Perm Execute" Y84_Exec_PageOpen
        // `page_both` (the callee by name and no wildcard) aborts.
        let callee_id = heads[callee].id.unwrap_or(0);
        let named = eff.content.named_level(5, callee_id, Op::Execute as usize) == 1;
        let system_wildcard = Access {
            kind: 10,
            id: u32::MAX,
            op: Op::Execute,
        };
        let on_open_page = routine.name.eq_ignore_ascii_case("OnOpenPage");
        if named && (eff.level(wildcard) != 0 || eff.level(system_wildcard) == 1) {
            return None;
        }
        match eff.level(wildcard) {
            0 => {}
            // A wildcard at Yes: the call is checked like any other, and the wildcard grants the callee whatever app declares it
            // (corpus:"LT Y93 Wild Scope"/Y93_Cross_SetInMain_A_1, corpus:"LT Y93 Wild Scope"/Y93_Cross_SetInMain_A_2, corpus:"LT Y93 Wild Scope"/Y93_Cross_SetInMain_B_1, `xa cu|W All`). The page opens: corpus:"LT Y93 Wild Scope"/Y93_OpenPage_Neighbour (q1 `Set('D365 BASIC')`, q2 plus
            // `codeunit * = X`, q4 an exact set of wildcards only, q5 `D365 BASIC` alone, which holds wildcard Execute on every kind),
            // corpus:"LT Y90 Perm OpenPage" `set_not_exact`, `pages_cu_star`.
            1 => return None,
            // `codeunit * = x` (Indirect): not measured.
            _ if on_open_page => {
                return Some(Signal::Unsupported(
                    "a codeunit call from OnOpenPage under a session whose wildcard Execute on codeunits is indirect only (`codeunit * = x`; Y93WildScope.al pins the wildcard at Yes only)".into(),
                ));
            }
            _ => return None,
        }
        Some(self.page_close_for_permission(object))
    }

    /// The error that closes page `object` when a permission check of its open fails: `Page <name> has to close.`, code
    /// `FormAbort:Permission` (corpus:"LT Y84 Perm Execute" Y84_Exec_PageOpen). The text names the page's Caption when it has one
    /// (corpus:"LT Y90 Perm OpenPage"/Suspect_Open_CaptionAndGrants, `Page LT Y90 Shown Caption has to close.`), else its name. A CaptionML without Caption is not
    /// pinned.
    pub(crate) fn page_close_for_permission(&self, object: usize) -> Signal {
        let Some(message) = self.page_close_text(object, false) else {
            return Signal::Unsupported(
                "a permission check ends the open of a page with CaptionML only (the text of `Page <caption> has to close.` is pinned for Caption, Y90PermOpenPage.al:36)".into(),
            );
        };
        Signal::Error(Box::new(al_builtins::native::AlError {
            message,
            code: "FormAbort:Permission".into(),
            ..Default::default()
        }))
    }

    /// `Page <caption, else name> has to close.` for page `object`; `None`: a CaptionML without a Caption, unless the
    /// caller is measured for its ENU text (`enu`; a dialog's abort: corpus PR 2602 (open), PageOpenModesR6DialogClasses.al, *_MlTf).
    pub(crate) fn page_close_text(&self, object: usize, enu: bool) -> Option<String> {
        let heads = self.engine.program.objects.heads();
        let props = &self.engine.program.objects[object].properties;
        let prop = |name: &str| props.iter().find(|(k, _)| k.eq_ignore_ascii_case(name)).map(|(_, v)| v);
        let shown = match (prop("Caption"), prop("CaptionML")) {
            (Some(c), _) => crate::pages::unquote(c),
            (None, Some(ml)) if enu => crate::platform::objects::declared_caption(None, Some(ml), "").ok()?,
            (None, Some(_)) => return None,
            (None, None) => heads[object].name.clone(),
        };
        Some(format!("Page {shown} has to close."))
    }
}

/// Whether an error of an action's OnAction comes out of the test page's Invoke with the code `TestWrapped:Permission`: an Execute
/// denial (corpus:"LT Y84 Perm Execute" Y84_Exec_PageAction) and an Insert denial (permissions/permission-sets/
/// corpus:"LT P116 Page Perms"/P116_PageWithPermissions).
pub(crate) fn wraps_as_permission(code: &str, message: &str) -> bool {
    matches!(code, "DB:ExecuteObjDenied" | "DB:ClientInsertDenied")
        && message.starts_with("Sorry, the current permissions prevented the action.")
}
