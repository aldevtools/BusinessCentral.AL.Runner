//! `SessionSettings` and `Notification`: in-memory value objects (corpus:"Test SessionSettings",
//! corpus:"Test Notification Handler", corpus:"Test CalcDate Notification",
//! corpus:"Test Misc Types").
//!
//! Entry points: `native_for`.

use crate::describe::Describe;
use crate::native::{Ctx, NativeFn, Signal, unsupported};
use crate::signature::Signature;
use crate::value::{LibraryValue, NotificationState, SessionSettingsState, Value};

type Out = Result<Value, Signal>;

fn with_settings<R>(r: Option<&mut Value>, f: impl FnOnce(&mut SessionSettingsState) -> R) -> Result<R, Signal> {
    let Some(Value::Library(_, cell)) = r else {
        return unsupported("SessionSettings method without a receiver");
    };
    let mut lib = cell.borrow_mut();
    if matches!(&*lib, LibraryValue::Empty) {
        *lib = LibraryValue::SessionSettings(SessionSettingsState::default());
    }
    match &mut *lib {
        LibraryValue::SessionSettings(s) => Ok(f(s)),
        other => unsupported(format!("SessionSettings method on {}", other.describe())),
    }
}

fn with_notification<R>(r: Option<&mut Value>, f: impl FnOnce(&mut NotificationState) -> R) -> Result<R, Signal> {
    let Some(Value::Library(_, cell)) = r else {
        return unsupported("Notification method without a receiver");
    };
    let mut lib = cell.borrow_mut();
    if matches!(&*lib, LibraryValue::Empty) {
        *lib = LibraryValue::Notification(NotificationState::default());
    }
    match &mut *lib {
        LibraryValue::Notification(s) => Ok(f(s)),
        other => unsupported(format!("Notification method on {}", other.describe())),
    }
}

fn text(a: &[Value], i: usize) -> Result<String, Signal> {
    match a.get(i).and_then(crate::native::text_of) {
        Some(t) => Ok(t.to_string()),
        None => unsupported(format!("a text argument, got {}", a.get(i).describe())),
    }
}

/// A text that is only stored (a message, a data value): a call stack text is carried (`text_of_carrying_call_stack`).
fn text_stored(a: &[Value], i: usize) -> Result<String, Signal> {
    match a.get(i).and_then(crate::native::text_of_carrying_call_stack) {
        Some(t) => Ok(t.to_string()),
        None => unsupported(format!("a text argument, got {}", a.get(i).describe())),
    }
}

fn int(a: &[Value], i: usize) -> Result<i32, Signal> {
    match a.get(i) {
        Some(Value::Integer(n)) => Ok(*n),
        other => unsupported(format!("an Integer argument, got {}", other.describe())),
    }
}

/// Property accessors: with an argument they set, without one they get. A property nobody wrote
/// is refused on read (see [`SessionSettingsState`]).
fn language_id(_: &mut dyn Ctx, r: Option<&mut Value>, a: &mut [Value]) -> Out {
    if a.is_empty() {
        // Untouched settings read as 0, empty and the null Guid (corpus:"PA Misc Contracts":
        // SessionSettings_PristineProperties).
        return with_settings(r, |s| s.language_id.unwrap_or(0)).map(Value::Integer);
    }
    let n = int(a, 0)?;
    with_settings(r, |s| s.language_id = Some(n)).map(|()| Value::Null)
}

fn locale_id(_: &mut dyn Ctx, r: Option<&mut Value>, a: &mut [Value]) -> Out {
    if a.is_empty() {
        return with_settings(r, |s| s.locale_id.unwrap_or(0)).map(Value::Integer);
    }
    let n = int(a, 0)?;
    with_settings(r, |s| s.locale_id = Some(n)).map(|()| Value::Null)
}

fn time_zone(_: &mut dyn Ctx, r: Option<&mut Value>, a: &mut [Value]) -> Out {
    if a.is_empty() {
        return with_settings(r, |s| s.time_zone.clone().unwrap_or_default()).map(|s| Value::Text(s.into()));
    }
    let t = text(a, 0)?;
    with_settings(r, |s| s.time_zone = Some(t)).map(|()| Value::Null)
}

fn profile_id(_: &mut dyn Ctx, r: Option<&mut Value>, a: &mut [Value]) -> Out {
    if a.is_empty() {
        return with_settings(r, |s| s.profile_id.clone().unwrap_or_default()).map(|s| Value::Text(s.into()));
    }
    let t = text(a, 0)?;
    with_settings(r, |s| s.profile_id = Some(t)).map(|()| Value::Null)
}

fn profile_app_id(_: &mut dyn Ctx, r: Option<&mut Value>, a: &mut [Value]) -> Out {
    if a.is_empty() {
        return with_settings(r, |s| s.profile_app_id.unwrap_or([0; 16])).map(Value::Guid);
    }
    let Value::Guid(g) = a[0] else {
        return unsupported(format!("ProfileAppId with {}", a[0].describe()));
    };
    with_settings(r, |s| s.profile_app_id = Some(g)).map(|()| Value::Null)
}

/// An untouched instance is the empty company (corpus:"Test SessionSettings"/SessionSettings_Format_ReflectsTheAssignedValues, corpus:"Test SessionSettings"/SessionSettings_Format_DiffersWhenAPropertyDiffers, corpus:"Test SessionSettings"/SessionSettings_TwoObjectsWithTheSameValues_CompareEqual).
fn company(_: &mut dyn Ctx, r: Option<&mut Value>, a: &mut [Value]) -> Out {
    if a.is_empty() {
        return with_settings(r, |s| Value::Text(s.company.clone().into()));
    }
    let t = text(a, 0)?;
    with_settings(r, |s| s.company = t).map(|()| Value::Null)
}

/// System profiles are deprecated: the setter discards its argument and the property stays false
/// (corpus:"Test SessionSettings"/SessionSettings_TimeZone_LastAssignmentWins, corpus:"Test SessionSettings"/SessionSettings_ProfileId_RoundTripsAssignedValue, corpus:"Test SessionSettings"/SessionSettings_ProfileAppId_RoundTripsAssignedGuid, corpus:"Test SessionSettings"/SessionSettings_ProfileAppId_DistinguishesTwoDifferentGuids).
fn profile_system_scope(_: &mut dyn Ctx, _: Option<&mut Value>, a: &mut [Value]) -> Out {
    if a.is_empty() {
        Ok(Value::Boolean(false))
    } else {
        Ok(Value::Null)
    }
}

/// `Init()` loads the language, locale and time zone of the running session and replaces what
/// the instance held (corpus:"Test SessionSettings"/SessionSettings_Init_ChangesAPristineInstance, corpus:"Test SessionSettings"/SessionSettings_Init_IsRepeatableWithinOneSession, corpus:"Test SessionSettings"/SessionSettings_Init_PopulatesAPositiveLanguageId, corpus:"Test SessionSettings"/SessionSettings_Init_PopulatesANonEmptyTimeZone, corpus:"Test SessionSettings"/SessionSettings_Init_OverwritesValuesAssignedBeforehand). The company stays empty, as BC 27.5
/// leaves it (the same test, "MEASURED"). The profile properties are not pinned: they go back to
/// "nobody set", which a read refuses.
fn init(c: &mut dyn Ctx, r: Option<&mut Value>, _: &mut [Value]) -> Out {
    // A session culture whose locale no probe measured refuses the read (review round 2); de-DE's locale is 1031.
    if let Some(culture) = c.session_culture() {
        if crate::culture::locale_id(culture).is_none() {
            return Err(crate::culture::refusal_named("SessionSettings.Init", culture));
        }
        crate::assumptions::assume(crate::assumptions::Assumption::SessionCultureDeSessionSettings);
    }
    let Some((language, locale, zone)) = c.session_locale() else {
        return unsupported(
            "SessionSettings.Init reads the language, locale and time zone of the running session, which this context does not have (host value, ADR-013)",
        );
    };
    // The profile and the company are those of the session user's User Personalization row (session/
    // corpus:"W6 User Personalization"/SessionSettings_Init_ComparedWithTheRow, BC 27.5 and 29.0).
    let profile = c.session_profile();
    with_settings(r, |s| {
        *s = SessionSettingsState {
            language_id: Some(language),
            locale_id: Some(locale),
            time_zone: Some(zone),
            profile_id: profile.as_ref().map(|p| p.0.clone()),
            profile_app_id: profile.as_ref().map(|p| p.1),
            company: profile.map(|p| p.2).unwrap_or_default(),
        }
    })
    .map(|()| Value::Null)
}

/// `RequestSessionUpdate(false)` asks the client for a new session and is routed to the test's
/// `[SessionSettingsHandler]`, which gets the assigned settings; the instance stays as it was and
/// so does the running session (session-system/TestSessionSettings.al:464-545). `true` also writes the
/// settings to "User Personalization", which the corpus does not exercise: refused.
fn request_update(c: &mut dyn Ctx, r: Option<&mut Value>, a: &mut [Value]) -> Out {
    match a.first() {
        Some(Value::Boolean(false)) => {}
        Some(Value::Boolean(true)) => {
            return unsupported(
                "SessionSettings.RequestSessionUpdate(true) writes User Personalization (not pinned by the corpus)",
            );
        }
        other => {
            return unsupported(format!(
                "SessionSettings.RequestSessionUpdate with {}",
                other.describe()
            ));
        }
    }
    let sender = match &r {
        Some(Value::Library(_, cell)) => cell.clone(),
        _ => return unsupported("SessionSettings.RequestSessionUpdate without a receiver"),
    };
    let state = with_settings(r, |s| s.clone())?;
    let copy = Value::Library(
        "SessionSettings".into(),
        std::rc::Rc::new(std::cell::RefCell::new(LibraryValue::SessionSettings(state))),
    );
    let copy = c.ui_session_settings(copy.clone())?.unwrap_or(copy);
    // The handler's `var` parameter is the sender's variable: what it changed is there afterwards, whatever it
    // answers (session-system/W5SessionSettings.al:SessionSettings_Update_*, BC 27.5 and 29.0: the handler sets the language
    // to 1031 and the sender reads 1031; a second call sees 1031).
    let after = match &copy {
        Value::Library(_, cell) => match &*cell.borrow() {
            LibraryValue::SessionSettings(s) => Some(s.clone()),
            _ => None,
        },
        _ => None,
    };
    if let Some(after) = after {
        *sender.borrow_mut() = LibraryValue::SessionSettings(after);
    }
    Ok(Value::Null)
}

// ---- Notification ------------------------------------------------------------------------

/// `Message(text)` sets, `Message()` reads (corpus:"Test Notification Handler"/Notification_Message_SetGet). A message
/// nobody set is empty (corpus:"Probe Notification Send"/Notification_NothingSet_HasEmptyDefaults_AndSendGivesAnId).
fn n_message(_: &mut dyn Ctx, r: Option<&mut Value>, a: &mut [Value]) -> Out {
    if a.is_empty() {
        return with_notification(r, |n| n.message.clone().unwrap_or_default()).map(|s| Value::Text(s.into()));
    }
    let t = text_stored(a, 0)?;
    with_notification(r, |n| n.message = Some(t)).map(|()| Value::Null)
}

/// `Id := guid` sets, `Id` reads (corpus:"Test Notification Handler"/Notification_Id_SetGet). The id of a
/// notification nobody gave one, and that was not sent, is the null Guid
/// (corpus:"Probe Notification Send"/Notification_NothingSet_HasEmptyDefaults_AndSendGivesAnId).
fn n_id(_: &mut dyn Ctx, r: Option<&mut Value>, a: &mut [Value]) -> Out {
    match a.first() {
        Some(Value::Guid(g)) => {
            let g = *g;
            with_notification(r, |n| n.id = Some(g)).map(|()| Value::Null)
        }
        None => with_notification(r, |n| n.id.unwrap_or([0; 16])).map(Value::Guid),
        // A Text takes the way a Text assigns into a Guid (record/TestRecordGetBySystemId*.al; Microsoft's Guided
        // Experience tests write `Notification.Id := '9d730988-...'`).
        Some(v @ (Value::Text(_) | Value::Code(_))) => {
            let Value::Guid(g) = crate::ops::convert(v.clone(), &crate::value::RtType::Guid)? else {
                return unsupported("Notification.Id with a Text that is no Guid");
            };
            with_notification(r, |n| n.id = Some(g)).map(|()| Value::Null)
        }
        Some(other) => unsupported(format!("Notification.Id with {}", other.describe())),
    }
}

/// Setting a scope must not throw (corpus:"Test CalcDate Notification"/Notification_Scope_SetGet); reading one
/// back is not pinned.
fn n_scope(_: &mut dyn Ctx, r: Option<&mut Value>, a: &mut [Value]) -> Out {
    match a.first() {
        Some(Value::Option(o, _)) => {
            let o = *o;
            with_notification(r, |n| n.scope = Some(o)).map(|()| Value::Null)
        }
        // A notification nobody set a scope on is LocalScope (corpus:"Probe Notification Send"/Notification_NothingSet_HasEmptyDefaults_AndSendGivesAnId).
        None => with_notification(r, |n| n.scope.unwrap_or(0)).map(|o| {
            let members: std::sync::Arc<[String]> = crate::sysenum::option_members("NotificationScope")
                .expect("a system option")
                .into();
            Value::Option(o, members)
        }),
        Some(other) => unsupported(format!("Notification.Scope with {}", other.describe())),
    }
}

/// Data is a text map: a second `SetData` of a name replaces its value
/// (corpus:"Test CalcDate Notification"/Notification_SetData_GetData_Roundtrip, corpus:"Test CalcDate Notification"/Notification_HasData_BeforeSet_ReturnsFalse, corpus:"Test CalcDate Notification"/Notification_HasData_AfterSet_ReturnsTrue, corpus:"Test CalcDate Notification"/Notification_MultipleData_Isolated).
fn n_set_data(_: &mut dyn Ctx, r: Option<&mut Value>, a: &mut [Value]) -> Out {
    // A Guid value is its text form: corpus:"LT Guid As Text Argument"/Guid_AsTextArgument_NotificationData
    // Guid_AsTextArgument_NotificationData (SetData with a Guid, GetData reads `{XXXXXXXX-...}`).
    let v = match a.get(1) {
        Some(Value::Guid(g)) => crate::format::format_guid(g),
        _ => text_stored(a, 1)?,
    };
    let k = text(a, 0)?;
    with_notification(r, |n| match n.data.iter_mut().find(|(name, _)| *name == k) {
        Some(slot) => slot.1 = v,
        None => n.data.push((k, v)),
    })
    .map(|()| Value::Null)
}

fn n_has_data(_: &mut dyn Ctx, r: Option<&mut Value>, a: &mut [Value]) -> Out {
    let k = text(a, 0)?;
    with_notification(r, |n| Value::Boolean(n.data.iter().any(|(name, _)| *name == k)))
}

/// A name nobody set reads empty (corpus:"Probe Notification Send"/Notification_NothingSet_HasEmptyDefaults_AndSendGivesAnId).
fn n_get_data(_: &mut dyn Ctx, r: Option<&mut Value>, a: &mut [Value]) -> Out {
    let k = text(a, 0)?;
    with_notification(r, |n| {
        n.data
            .iter()
            .find(|(name, _)| *name == k)
            .map(|(_, v)| v.clone())
            .unwrap_or_default()
    })
    .map(|s| Value::Text(s.into()))
}

/// Stored, never run: an action only matters when the notification is sent to a client
/// (corpus:"Test System Extended"/NotificationAddAction_AddsActionWithoutError, corpus:"Test System Extended"/NotificationAddAction_MultipleActions, corpus:"Test Misc Complete"/Notification_AddAction_WithDescription_Succeeds pin that it does not throw).
fn n_add_action(_: &mut dyn Ctx, r: Option<&mut Value>, a: &mut [Value]) -> Out {
    let (caption, codeunit, method) = (text(a, 0)?, int(a, 1)?, text(a, 2)?);
    let description = if a.len() > 3 { Some(text(a, 3)?) } else { None };
    with_notification(r, |n| n.actions.push((caption, codeunit, method, description))).map(|()| Value::Null)
}

/// A copy of the notification for a handler, which gets its own (corpus:"Test Notification Handler":
/// 74-79 read the message from the parameter).
fn notification_copy(r: Option<&mut Value>) -> Result<Value, Signal> {
    let state = with_notification(r, |n| n.clone())?;
    Ok(Value::Library(
        "Notification".into(),
        std::rc::Rc::new(std::cell::RefCell::new(LibraryValue::Notification(state))),
    ))
}

/// `Send()` gives a notification without one an Id, goes to the test's `[SendNotificationHandler]`
/// if there is one, and answers true whatever the handler answers. What the handler changed in its
/// `var Notification` is seen by the sender (corpus:"Probe Notification Send"/Notification_NothingSet_HasEmptyDefaults_AndSendGivesAnId, corpus:"Probe Notification Send"/Send_HandlerAnsweringFalse_StillReturnsTrue_AndTheSenderSeesTheChange).
fn n_send(c: &mut dyn Ctx, r: Option<&mut Value>, _: &mut [Value]) -> Out {
    let Some(recv) = r else {
        return unsupported("Notification.Send without a receiver");
    };
    // A notification with no message cannot be sent (corpus:"LT EnT Notification"/Send_EmptyMessage); no handler runs.
    if with_notification(Some(&mut *recv), |n| n.message.is_none())? {
        // Unchecked only: an error in a Send whose result is used does not reach the caller on BC (al-runner issue 8341,
        // a handler's error), and what the checked form answers here is not pinned.
        if c.ret_used() {
            return unsupported(
                "Notification.Send of a notification with no message while its result is used (not pinned)",
            );
        }
        return Err(Signal::Error(Box::new(crate::native::AlError {
            message: "Message cannot be empty when sending a Notification.".into(),
            code: "Notification".into(),
            call_stack: String::new(),
            ..Default::default()
        })));
    }
    let fresh = c.new_guid();
    let id = with_notification(Some(&mut *recv), |n| *n.id.get_or_insert(fresh))?;
    let copy = notification_copy(Some(&mut *recv))?;
    if let Some(Value::Library(_, cell)) = c.ui_send_notification(copy, id)? {
        let left = match &*cell.borrow() {
            LibraryValue::Notification(s) => Some(s.clone()),
            _ => None,
        };
        if let Some(left) = left {
            with_notification(Some(recv), |n| {
                n.message = left.message;
                n.scope = left.scope;
                n.data = left.data;
                n.actions = left.actions;
            })?;
        }
    }
    Ok(Value::Boolean(true))
}

/// `Recall()` of a sent notification is true, of one never sent false
/// (corpus:"Probe Notification Send"/Recall_RunsTheRecallHandlerWithTheCurrentNotification, corpus:"Probe Notification Send"/Recall_AfterSendWithNoRecallHandler_ReturnsTrue, corpus:"Probe Notification Send"/Recall_NeverSent_ReturnsFalse). A notification with no Id goes to the UI as the null
/// Guid: `Ctx::ui_recall_notification` decides what a never-sent one does with a recall handler bound.
fn n_recall(c: &mut dyn Ctx, r: Option<&mut Value>, _: &mut [Value]) -> Out {
    let Some(recv) = r else {
        return unsupported("Notification.Recall without a receiver");
    };
    let id = with_notification(Some(&mut *recv), |n| n.id)?.unwrap_or([0; 16]);
    let copy = notification_copy(Some(recv))?;
    c.ui_recall_notification(copy, id).map(Value::Boolean)
}

pub fn native_for(sig: &Signature) -> Option<NativeFn> {
    Some(match (sig.receiver.as_str(), sig.name.as_str()) {
        ("SessionSettings", "LanguageId") => language_id,
        ("SessionSettings", "LocaleId") => locale_id,
        ("SessionSettings", "TimeZone") => time_zone,
        ("SessionSettings", "ProfileId") => profile_id,
        ("SessionSettings", "ProfileAppId") => profile_app_id,
        ("SessionSettings", "Company") => company,
        ("SessionSettings", "ProfileSystemScope") => profile_system_scope,
        ("SessionSettings", "Init") => init,
        ("SessionSettings", "RequestSessionUpdate") => request_update,
        ("Notification", "Message") => n_message,
        ("Notification", "Scope") => n_scope,
        ("Notification", "Id") => n_id,
        ("Notification", "SetData") => n_set_data,
        ("Notification", "HasData") => n_has_data,
        ("Notification", "GetData") => n_get_data,
        ("Notification", "AddAction") => n_add_action,
        ("Notification", "Send") => n_send,
        ("Notification", "Recall") => n_recall,
        _ => return None,
    })
}
