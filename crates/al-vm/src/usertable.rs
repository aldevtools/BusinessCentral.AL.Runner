//! The platform's triggers on the User table (2000000120): what the server does when a User row is
//! written, besides storing it. AL cannot see them as code; they show as side effects.
//!
//! Pinned by the OnPrem corpus app (the topology that asks for unique authentication emails):
//! - Insert and Modify normalise "Authentication Email" after the table's OnBefore events and
//!   triggers, so a subscriber reads the raw text and the text it assigns is the one normalised and
//!   checked (corpus:"Test User Auth Email Order", corpus:"Test User Auth Email Order"/AuthEmailOrder_EmailSetByOnBeforeModifySubscriberIsCheckedForUniqueness).
//! - A normalised address another ENABLED user carries is refused; a disabled user neither holds
//!   its address exclusively nor is refused (TestUserAuthEmailTrigger.al:162-204, :207-220,
//!   corpus:"Test User Auth Email Trigger"/AuthEmail_Insert_DisabledUserWithAnEnabledUsersEmailIsAccepted, corpus:"Test User Auth Email Trigger"/AuthEmail_Modify_DisabledUserToAnEnabledUsersEmailIsAccepted).
//! - Modify refuses a user name another user carries (corpus:"Test User Auth Email Trigger"/UserName_Modify_ToAnotherUsersNameIsRefused, corpus:"Test User Auth Email Trigger"/UserName_Modify_ToAFreshNameIsAccepted).
//! - Modify that changes the email clears the user's "Authentication Object ID"
//!   (corpus:"Test User Auth Email Trigger"/AuthEmail_Modify_ChangingTheEmailClearsTheAuthenticationObjectId, corpus:"Test User Auth Email Trigger"/AuthEmail_Modify_KeepingTheEmailKeepsTheAuthenticationObjectId).
//! - Every User has a "User Property" row, whichever way it is written (corpus:"Test User Property Page Insert":
//!   185-237), the session user included (TestUserPropertySessionUser.al:312-330). Deleting the User
//!   deletes it, after the OnBeforeDelete subscribers and before the OnAfterDelete ones, for Delete
//!   and DeleteAll alike (corpus:"Test User Delete Cascade Order"/UserDeleteOrder_OnBeforeDeleteSubscriberStillSeesUserProperty, corpus:"Test User Delete Cascade Order"/UserDeleteOrder_OnAfterDeleteSubscriberNoLongerSeesUserProperty, corpus:"Test User Delete Cascade Order"/UserDeleteOrder_DeleteAllOnBeforeDeleteSubscriberStillSeesUserProperty).
//!
//! Everything else the server does on a User write is not pinned and is refused when it could matter
//! (hard rule 4): a Windows Security ID or Application ID on the row, an address form the corpus
//! does not show, rows in the tables a delete cascades to, and ModifyAll, Rename and Truncate.
//! The full error texts and codes are pinned for the forms corpus:"LT AV User Insert Errors" shows;
//! the other forms keep the fragments the older tests match (`user_checks`).

use crate::Session;
use crate::platform::set;
use crate::platform::{blank, pos};
use crate::user_email::{EmailProblem, normalise_email};
use al_builtins::native::{AlError, Ctx, Signal, unsupported};
use al_builtins::record_op::RecordOp;
use al_builtins::value::Value;
use al_data::{AccessContext, Row, Scan, Store, TableDef, WriteOutcome};
use std::sync::Arc;

pub(crate) const USER: u32 = 2_000_000_120;
pub(crate) const USER_PROPERTY: u32 = 2_000_000_121;
const ACCESS_CONTROL: u32 = 2_000_000_053;

// Field ids of the User table.
const F_SID: u32 = 1;
const F_NAME: u32 = 2;
const F_STATE: u32 = 4;
const F_WINDOWS_SID: u32 = 7;
const F_EMAIL: u32 = 11;
const F_APPLICATION_ID: u32 = 16;
// Field ids of User Property.
const P_SID: u32 = 1;
const P_OBJECT_ID: u32 = 7;
const P_TELEMETRY_ID: u32 = 10;
/// `State::Enabled`.
const ENABLED: i32 = 0;

const INVALID_EMAIL: &str = "You must specify a valid email address";
const EMAIL_TAKEN: &str = "is already being used by another user";
const NAME_TAKEN: &str = "The user name must be unique";

/// An error the server raises from the User table trigger whose full text and code are not pinned: the fragment the corpus
/// matches, with no code (kept from before the full texts were probed; see `user_checks`).
fn refuse<T>(message: &str) -> Result<T, Signal> {
    refuse_code(message, "")
}

/// An error the server raises from the User table trigger, with its full text and code.
fn refuse_code<T>(message: &str, code: &str) -> Result<T, Signal> {
    Err(Signal::Error(Box::new(AlError {
        message: message.into(),
        code: code.into(),
        call_stack: String::new(),
        ..Default::default()
    })))
}

fn text_of(v: &Value) -> &str {
    match v {
        Value::Text(s) | Value::Code(s) => s,
        _ => "",
    }
}

fn guid(v: &Value) -> Option<[u8; 16]> {
    match v {
        Value::Guid(g) => Some(*g),
        _ => None,
    }
}

fn is_blank_guid(v: &Value) -> bool {
    !matches!(v, Value::Guid(g) if g.iter().any(|b| *b != 0))
}

impl Session {
    pub(crate) fn table_id(&self, t: &TableDef) -> Option<u32> {
        self.engine.program.objects[t.object as usize].id
    }

    /// The User Personalization table and the session user's row of it, as the running session reads it now.
    /// `held_served`: what the caller answers is measured for a row the starting session changed and did not commit, so that
    /// read does not count as reaching its table.
    fn session_user_personalization(&self, held_served: bool) -> Option<(Arc<TableDef>, Vec<Value>)> {
        let t = self.table_def(2_000_000_073)?;
        let sid = self.host.identity.user_security_id();
        let key = [Value::Guid(sid)];
        let row = match held_served && self.reads_held_row(t.object, &key) {
            true => (self.store.clone()).read_silently(|s| s.get(&self.cx, &t, &key).ok().flatten()),
            false => self.store.get(&self.cx, &t, &key).ok().flatten(),
        }?;
        Some((t, row.to_vec()))
    }

    /// Profile id, profile app id and company of the User Personalization row of the session user, if the row is there.
    pub(crate) fn personalization_of_session_user(&self) -> Option<(String, [u8; 16], String)> {
        // No cell reads a profile or company that the starting session changed.
        let (t, row) = self.session_user_personalization(self.held_profile_is_committed())?;
        let text = |p: usize| match &row[p] {
            Value::Text(s) | Value::Code(s) => s.to_string(),
            _ => String::new(),
        };
        let by_id = |id: u32| t.fields.iter().position(|f| f.id == id);
        let by_name = |n: &str| t.fields.iter().position(|f| f.name.eq_ignore_ascii_case(n));
        let profile = text(by_id(9)?);
        let app = match &row[by_id(10)?] {
            Value::Guid(g) => *g,
            _ => [0; 16],
        };
        let company = text(by_name("Company")?);
        Some((profile, app, company))
    }

    /// The language id, locale id and time zone `SessionSettings.Init` reads: those of the session user's User
    /// Personalization row, not of the running session. `GlobalLanguage(1031)` with a row of 1033 reads 1033
    /// (corpus-pr2924:"LT SHV Tests"/StartedSession_VAR_TEST), a row changed to 1031 and Tokyo time reads that
    /// (corpus-pr2924:"LT SHV Tests"/StartedSession_PERS_RUN). It is the row as this session reads it now: its own change counts
    /// before the Commit and no longer after a rollback, another session's only once committed, and a blank value is read as
    /// it is; without a row, the running session's. Measured in a test session with a client under Disabled or Codeunit
    /// isolation and in the sessions it starts; anywhere else (Function isolation and the worker of a page background
    /// task too), and after a RequestSessionUpdate of the same test, the running session's.
    pub(crate) fn session_settings_locale(&self) -> Option<(i32, i32, String)> {
        let running = Ctx::session_locale(self)?;
        let in_measured_test = self.in_test_codeunit && (self.hub_disabled || self.isolation_codeunit());
        let measured = !self.without_client() && (self.background_session || in_measured_test);
        if !measured || self.global_language.update_requested {
            return Some(running);
        }
        match self.personalization_locale() {
            Some(row) if row != running => {
                al_builtins::assumptions::assume(al_builtins::assumptions::Assumption::StartedSessionHostValues);
                Some(row)
            }
            _ => Some(running),
        }
    }

    /// Language id, locale id and time zone of the session user's row; `None` without a row.
    fn personalization_locale(&self) -> Option<(i32, i32, String)> {
        let (t, row) = self.session_user_personalization(true)?;
        let id_of = |id: u32| match &row[t.fields.iter().position(|f| f.id == id)?] {
            Value::Integer(n) => Some(*n),
            _ => None,
        };
        let zone_at = t.fields.iter().position(|f| f.name.eq_ignore_ascii_case("Time Zone"))?;
        match &row[zone_at] {
            Value::Text(z) | Value::Code(z) => Some((id_of(12)?, id_of(27)?, z.to_string())),
            _ => None,
        }
    }

    /// The compiled table `id`, if the program holds it (a table nothing reaches is not compiled).
    pub(crate) fn table_def(&self, id: u32) -> Option<Arc<TableDef>> {
        self.compiled_table(id).and_then(|i| self.engine.tables[i].clone())
    }

    /// Whether `rec` is a row of the stored User table.
    pub(crate) fn is_user_row(&self, t: &TableDef, temporary: bool) -> bool {
        !temporary && self.table_id(t) == Some(USER)
    }

    pub(crate) fn all_rows(&self, cx: &AccessContext, t: &TableDef) -> Result<Vec<Row>, Signal> {
        let mut out = Vec::new();
        let mut after: Option<Vec<Value>> = None;
        loop {
            let scan = Scan {
                key: 0,
                filters: &[],
                ascending: true,
                after: after.as_deref(),
            };
            match self
                .store
                .next(cx, t, &scan)
                .map_err(|e| Signal::unsupported(format!("{e}")))?
            {
                Some(row) => {
                    after = Some(al_data::position(t, 0, &row));
                    out.push(row);
                }
                None => return Ok(out),
            }
        }
    }

    /// `ModifyAll`, `Rename` and `Truncate` on the User table would skip or change the triggers
    /// above in ways nothing pins.
    pub(crate) fn user_bulk_refusal(&self, t: &TableDef, temporary: bool, method: RecordOp) -> Result<(), Signal> {
        if self.is_user_row(t, temporary)
            && matches!(method, RecordOp::ModifyAll | RecordOp::Rename | RecordOp::Truncate)
        {
            return unsupported(format!(
                "{method} on the User table: the platform's User triggers on it are not pinned (docs/probes-needed.md)"
            ));
        }
        Ok(())
    }

    /// The part of the User insert and modify triggers both share: the refusals for fields whose
    /// rules are not pinned, the user name, and the authentication email. Normalises the email in
    /// `row`. `own` is the row's security id on a Modify (it does not compete with itself).
    fn user_checks(&self, t: &TableDef, row: &mut Row, insert: bool) -> Result<(), Signal> {
        let sid_at = pos(t, F_SID)?;
        let name_at = pos(t, F_NAME)?;
        let state_at = pos(t, F_STATE)?;
        if !text_of(&row[pos(t, F_WINDOWS_SID)?]).is_empty() {
            return unsupported(
                "a User with a Windows Security ID: the platform's uniqueness rule for it is not pinned",
            );
        }
        if t.fields.iter().any(|f| f.id == F_APPLICATION_ID) && !is_blank_guid(&row[pos(t, F_APPLICATION_ID)?]) {
            return unsupported("a User with an Application ID: the platform's validation of it is not pinned");
        }
        if is_blank_guid(&row[sid_at]) {
            return unsupported("a User with a blank User Security ID: what the platform does is not pinned");
        }
        let cx = self.cx.clone();
        let own = row[sid_at].clone();
        let others: Vec<Row> = self
            .all_rows(&cx, t)?
            .into_iter()
            .filter(|r| insert || guid(&r[sid_at]) != guid(&own))
            .collect();

        // User name: one user per name (corpus:"Test User Auth Email Trigger"/UserName_Modify_ToAnotherUsersNameIsRefused). The Insert trigger is
        // said to do the same by the corpus header (the file header of corpus:"Test User Auth Email Trigger").
        let name = text_of(&row[name_at]).to_string();
        // Full text and code, Insert and Modify alike (corpus:"LT AV User Insert Errors"/Modify_UserNameOfAnotherUser, corpus:"LT AV User Insert Errors"/Insert_UserNameOfAnotherUser).
        if others.iter().any(|r| text_of(&r[name_at]) == name) {
            return refuse_code(&format!("{NAME_TAKEN}."), "UserTableUserNameMustBeUnique");
        }

        // Authentication email.
        let raw = text_of(&row[pos(t, F_EMAIL)?]).to_string();
        let email = match normalise_email(&raw, self.has(al_version::Gate::ProbedValuesDifferFrom29)) {
            Ok(e) => e,
            // Full text and code of an Insert (corpus:"LT AV User Insert Errors"/Insert_AuthenticationEmailWithoutAt). A Modify's are not pinned.
            Err(EmailProblem::Invalid) if insert => {
                return refuse_code(&format!("{INVALID_EMAIL}."), "CannotSpecifyAuthenticationEmail");
            }
            Err(EmailProblem::Invalid) => {
                return Err(Signal::Error(Box::new(al_builtins::native::unpinned_error_for(
                    "user-modify-invalid-email-text",
                ))));
            }
            Err(EmailProblem::Unpinned(why)) => {
                return unsupported(format!("User authentication email, {why}: not pinned"));
            }
        };
        let enabled = |r: &Row| matches!(r[state_at], Value::Option(ENABLED, _));
        if !email.is_empty() && enabled(row) {
            for r in others.iter().filter(|r| enabled(r)) {
                let theirs = text_of(&r[pos(t, F_EMAIL)?]);
                if theirs == email {
                    // Full text and code of an Insert whose address needed no normalising (corpus:"LT AV User Insert Errors"/Insert_EmailOfAnotherEnabledUser).
                    // Which form a normalised address takes in the text, and a Modify's text and code, are not pinned:
                    // they keep the fragment corpus:"Test User Auth Email Trigger"/AuthEmail_Insert_EmailOfAnotherEnabledUserIsRefused, corpus:"Test User Auth Email Trigger"/AuthEmail_Modify_EmailOfAnotherEnabledUserIsRefused match.
                    if insert && raw == email {
                        return refuse_code(
                            &format!(
                                "The specified authentication email address '{email}' {EMAIL_TAKEN}. You must specify a unique email address."
                            ),
                            "UserTableAuthEmailMustBeUnique",
                        );
                    }
                    return refuse(EMAIL_TAKEN);
                }
                if theirs.eq_ignore_ascii_case(&email) {
                    return unsupported("User authentication emails that differ only in case: not pinned");
                }
            }
        }
        if email != raw {
            set!(row, t, F_EMAIL, Value::Text(email.into()));
        }
        Ok(())
    }

    /// Before the User row is stored by an Insert (any RunTrigger), below the OnBefore events and
    /// triggers. Normalises the email in `rec`.
    pub(crate) fn user_before_insert(&mut self, t: &TableDef, rec: &crate::records::Rec) -> Result<(), Signal> {
        let mut row = rec.borrow().fields.to_vec();
        self.user_checks(t, &mut row, true)?;
        rec.borrow_mut().fields = row.into();
        Ok(())
    }

    /// After the User row is stored: the User Property row every User has.
    pub(crate) fn user_after_insert(&mut self, t: &TableDef, rec: &crate::records::Rec) -> Result<(), Signal> {
        let Some(up) = self.table_def(USER_PROPERTY) else {
            // Nothing in the program can read the table, so its row cannot be seen.
            return Ok(());
        };
        let mut row = blank(&up);
        set!(row, &up, P_SID, rec.borrow().fields[pos(t, F_SID)?].clone());
        set!(row, &up, P_TELEMETRY_ID, Value::Guid(self.new_guid()));
        if let Some(p) = up.fields.iter().position(|f| f.id == 2_000_000_000) {
            row[p] = Value::Guid(self.new_guid());
        }
        let cx = self.cx.clone();
        // An existing row is left alone; a write the store refuses refuses (al-runner issue 7644).
        self.store.insert(&cx, &up, row)?;
        Ok(())
    }

    /// Before a Modify stores the User row, below the OnBefore events and triggers.
    pub(crate) fn user_before_modify(&mut self, t: &TableDef, rec: &crate::records::Rec) -> Result<(), Signal> {
        let email_at = pos(t, F_EMAIL)?;
        let mut row = rec.borrow().fields.to_vec();
        let before = self.store.get(&self.cx.clone(), t, &t.primary_key(&row))?;
        self.user_checks(t, &mut row, false)?;
        let email = text_of(&row[email_at]).to_string();
        let stored_email = before.as_ref().map(|r| text_of(&r[email_at]).to_string());
        rec.borrow_mut().fields = row.into();
        // A changed email clears the user's Authentication Object ID (corpus:"Test User Auth Email Trigger"/AuthEmail_Modify_ChangingTheEmailClearsTheAuthenticationObjectId, corpus:"Test User Auth Email Trigger"/AuthEmail_Modify_KeepingTheEmailKeepsTheAuthenticationObjectId).
        let changed = stored_email.as_deref().is_some_and(|s| s != email);
        let up = self.table_def(USER_PROPERTY);
        if let Some(up) = up {
            let sid = rec.borrow().fields[pos(t, F_SID)?].clone();
            let cx = self.cx.clone();
            if let Some(mut prop) = self
                .store
                .get(&cx, &up, &[sid])
                .map_err(|e| Signal::unsupported(format!("{e}")))?
            {
                let object_id = pos(&up, P_OBJECT_ID)?;
                if changed {
                    if !text_of(&prop[object_id]).is_empty() {
                        prop[object_id] = Value::Text(String::new().into());
                        self.store.modify(&cx, &up, prop)?;
                    }
                } else if email.is_empty()
                    && stored_email.as_deref() == Some("")
                    && !text_of(&prop[object_id]).is_empty()
                {
                    // An empty email that stays empty: whether the server clears the object id
                    // here is not pinned.
                    return unsupported(
                        "Modify of a User whose authentication email is empty and stays empty, with an Authentication Object ID set: not pinned",
                    );
                }
            }
        }
        Ok(())
    }

    /// Before a Delete stores. With IsSaaS true (the default environment) the only enabled user holding
    /// the SUPER role cannot go (staging corpus:"PZ User Delete":
    /// DeleteAllUsers_AsTheOnlySuperUser_IsRefused, BC 29.0: the text and the code Dialog). The IsSaaS false
    /// side is not reachable on that tier, so on-prem it stays allowed (unprobed, docs/probes-needed.md).
    pub(crate) fn user_before_delete(&mut self, t: &TableDef, rec: &crate::records::Rec) -> Result<(), Signal> {
        if self.host.identity.environment() != al_host::Environment::Saas {
            return Ok(());
        }
        let Some(ac) = self.table_def(ACCESS_CONTROL) else {
            return Ok(());
        };
        let sid = rec.borrow().fields[pos(t, F_SID)?].clone();
        let cx = self.cx.clone();
        let role_at = pos(&ac, 2)?;
        let ac_sid_at = pos(&ac, P_SID)?;
        let supers: Vec<Value> = self
            .all_rows(&cx, &ac)?
            .into_iter()
            .filter(|r| matches!(&r[role_at], Value::Text(s) | Value::Code(s) if s.eq_ignore_ascii_case("SUPER")))
            .map(|r| r[ac_sid_at].clone())
            .collect();
        if !supers.iter().any(|g| guid(g) == guid(&sid)) {
            return Ok(());
        }
        let mut other_enabled = false;
        for u in self.all_rows(&cx, t)? {
            let other = &u[pos(t, F_SID)?];
            if guid(other) != guid(&sid)
                && supers.iter().any(|g| guid(g) == guid(other))
                && matches!(u[pos(t, F_STATE)?], Value::Option(ENABLED, _))
            {
                other_enabled = true;
                break;
            }
        }
        if other_enabled {
            return Ok(());
        }
        Err(Signal::Error(Box::new(AlError {
            message: "There should be at least one enabled 'SUPER' user.".into(),
            code: "Dialog".into(),
            call_stack: String::new(),
            ..Default::default()
        })))
    }

    /// After the User row is deleted: its User Property row goes (corpus:"Test User Delete Cascade Order"/UserDeleteOrder_OnBeforeDeleteSubscriberStillSeesUserProperty, corpus:"Test User Delete Cascade Order"/UserDeleteOrder_OnAfterDeleteSubscriberNoLongerSeesUserProperty, corpus:"Test User Delete Cascade Order"/UserDeleteOrder_DeleteAllOnBeforeDeleteSubscriberStillSeesUserProperty),
    /// and so do its Access Control rows (staging corpus:"PZ User Delete", BC 29.0, with and
    /// without RunTrigger).
    pub(crate) fn user_after_delete(&mut self, t: &TableDef, rec: &crate::records::Rec) -> Result<(), Signal> {
        let sid = rec.borrow().fields[pos(t, F_SID)?].clone();
        let cx = self.cx.clone();
        if let Some(up) = self.table_def(USER_PROPERTY) {
            if let Ok(WriteOutcome::Done | WriteOutcome::NotFound) =
                self.store.delete(&cx, &up, std::slice::from_ref(&sid))
            {}
        }
        if let Some(ac) = self.table_def(ACCESS_CONTROL) {
            let ac_sid_at = pos(&ac, P_SID)?;
            let mine: Vec<Row> = self
                .all_rows(&cx, &ac)?
                .into_iter()
                .filter(|r| guid(&r[ac_sid_at]) == guid(&sid))
                .collect();
            for row in mine {
                let pk = ac.primary_key(&row);
                if let Err(e) = self.store.delete(&cx, &ac, &pk) {
                    return unsupported(format!("deleting an Access Control row of a deleted User: {e}"));
                }
            }
        }
        Ok(())
    }
}

/// The User Property row of the session user, written with the other platform rows at start
/// (TestUserPropertySessionUser.al:312-330).
pub(crate) fn property_seed(up: &TableDef, sid: [u8; 16], telemetry: [u8; 16]) -> Row {
    let mut r = blank(up);
    set!(r, up, P_SID, Value::Guid(sid));
    set!(r, up, P_TELEMETRY_ID, Value::Guid(telemetry));
    r
}
