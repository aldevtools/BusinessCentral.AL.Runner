//! The insert that BC refuses in Tenant Permission Set Rel. (2000000253): a relation to a set of scope System without the App ID
//! of that set. Entry: `refuse_system_relation_without_app`, called below the insert events and triggers.
//!
//! Measured (assumption `permission-set-relations`) with the null App ID, the null Related App ID, Related Scope System and
//! Type Include, for `Insert(true)` and for a codeunit run that does it: one OnBeforeInsertEvent, no OnAfterInsertEvent
//! (corpus-pr2655:"LT TenantRel Super Write"/Control_Insert_SystemSet_NullApp,
//! corpus-pr2655:"LT TenantRel Super Write"/Control_RunInsert_SystemSet_NullApp); `Insert()` gives the same code
//! (corpus-pr2423:"LT PS Probe R4"/O_TEN_EQ_SYS_TEN).
//!
//! Every other shape is accepted as before: Type Exclude, an Insert whose return value is used, a session of another language
//! (the text is measured in English only), and SUPER and SECURITY, which BC refuses with another text (al-runner issue 10493).

use super::*;
use al_builtins::assumptions::{Assumption, assume};
use al_builtins::native::text_of;

/// The language of the measured text, English (United States).
const MEASURED_LANGUAGE: i32 = 1033;

impl Session {
    pub(super) fn refuse_system_relation_without_app(&self, t: &TableDef, rec: &Rec) -> Result<(), Signal> {
        if self.engine.program.objects[t.object as usize].id != Some(2_000_000_253)
            || self.ret_used
            || self.platform_text_language() != Some(MEASURED_LANGUAGE)
            || !is_system_include_without_app(t, rec)
        {
            return Ok(());
        }
        assume(Assumption::PermissionSetRelations);
        Err(Signal::Error(Box::new(AlError {
            message: "The field 'App ID' cannot be empty for permission sets of scope 'System'.".into(),
            code: "DB:Ok".into(),
            call_stack: String::new(),
            ..Default::default()
        })))
    }
}

/// The measured row: stored, both App IDs null, Related Scope System, Type Include, related to a set other than SUPER and SECURITY.
fn is_system_include_without_app(t: &TableDef, rec: &Rec) -> bool {
    let r = rec.borrow();
    let value = |name: &str| {
        let at = t.fields.iter().position(|f| f.name.eq_ignore_ascii_case(name))?;
        r.fields.get(at)
    };
    let null = |name: &str| matches!(value(name), Some(Value::Guid(g)) if *g == [0; 16]);
    let zero = |name: &str| matches!(value(name), Some(Value::Option(0, _) | Value::Integer(0)));
    let related_role = value("Related Role ID").and_then(text_of);
    let ordinary =
        related_role.is_some_and(|r| !r.eq_ignore_ascii_case("SUPER") && !r.eq_ignore_ascii_case("SECURITY"));
    !r.temporary && null("App ID") && null("Related App ID") && zero("Related Scope") && zero("Type") && ordinary
}
