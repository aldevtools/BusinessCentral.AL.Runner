//! The value types of a SingleInstance global a partner login subscriber's change is kept for (entry
//! `partner-login-memo-kept`; al-runner issue 10624). A closed list: a type it does not name keeps the refusal of
//! `partner_login::kept`. [`first_unmeasured`] is the one check.
//!
//! The list's cells (the pinned login-session app and corpus PR 2996) read holders that only the login subscriber fills. A
//! codeunit that the row-write trigger events change as well ([`trigger_fed`]) is filled in an order against the login's
//! own reads that those cells do not have: it keeps [`measured_when_trigger_fed`].

use crate::login_ask_cache::ASK;
use crate::runtime::written::{ReachIndex, global_triggers_changes};
use al_builtins::library_kind::LibraryKind;
use al_builtins::value::{RtType, Value};
use al_sema::lower::Lowered;
use al_vm::events::Registry;
use al_vm::{Engine, Session};
use std::collections::BTreeSet;
use std::sync::Arc;

/// The name of the first global of SingleInstance codeunit `memo` whose value type the list does not name, if any.
pub(crate) fn first_unmeasured<'a>(lowered: &'a Lowered, session: &Session, memo: usize) -> Option<&'a str> {
    let mut seen = BTreeSet::from([memo]);
    let mut unmeasured = |g: usize, ty: &RtType| {
        // The walk behind `trigger_fed` is made only for a type that needs it.
        !measured_when_trigger_fed(ty) && {
            let fed = trigger_fed(lowered, &session.engine);
            fed.0.contains(&memo) || !measured(lowered, &fed, ty, || session.single_global(memo, g), &mut seen)
        }
    };
    let mut globals = lowered.program.objects[memo].globals.iter().enumerate();
    globals
        .find(|(g, def)| unmeasured(*g, &def.ty))
        .map(|(_, def)| def.name.as_str())
}

/// The codeunits a row write can change ([`trigger_fed`]), made once per engine.
struct TriggerFed(BTreeSet<usize>);

/// The codeunits that own a global which the static reach of the subscribers of the `Global Triggers` database events
/// changes (`written::global_triggers_changes`): the codeunit's own subscriber, one that calls it, or one behind an
/// app's own event; where a part of that reach is unknown, also what any object run by its id changes. A subscriber
/// that only reads the codeunit does not feed it. What the login subscribers themselves write is not looked at: their
/// change is the one judged here.
///
/// BC asks for a table's trigger setup before the login subscribers run: a holder that such an ask fills when it is empty
/// keeps the ask's values, one that the asks only read keeps the login's (standalone BC run, al-runner issue 10624,
/// holders "SH Lazy" of tests/neighbors/login-single-filled-by-trigger and "SH Holder" of login-single-read-by-trigger).
/// Where the ask's subscriber was not compiled ([`setup_ask_unknown`]) every codeunit counts as changed.
fn trigger_fed(lowered: &Lowered, engine: &Engine) -> Arc<TriggerFed> {
    let index = engine.derived(|| ReachIndex::new(&engine.events, lowered));
    engine.derived(|| {
        if setup_ask_unknown(lowered, &engine.events) {
            return TriggerFed((0..lowered.program.objects.len()).collect());
        }
        let login = crate::login::after_login_subscribers(lowered, &engine.events);
        let changed = global_triggers_changes(&engine.events, lowered, &index, &login);
        TriggerFed(changed.into_iter().map(|(object, _)| object).collect())
    })
}

/// Whether a subscriber of a setup ask of `Global Triggers` has no compiled body. That is so when no compiled code writes
/// a row (ADR-013 decision 6): the runner then never makes the ask, BC makes it at company open, so what it changes is not
/// known. A subscriber of the other events needs no such care: without a body, no compiled code makes its kind of write.
fn setup_ask_unknown(lowered: &Lowered, events: &Registry) -> bool {
    [ASK, "getglobaltabletriggermask"].iter().any(|ask| {
        let subscribers = events.subscribers.get(&(events.global_key, ask.to_string()));
        !events.missing_at(events.global_key, ask).is_empty()
            || (subscribers.into_iter().flatten()).any(|s| !lowered.unsupported[s.object][s.routine].is_empty())
    })
}

/// The types of a trigger-fed codeunit: Boolean, Integer, Text and List of [Text], the globals of the memos of
/// corpus PR 1490's P2XaLoginMemos.al. Its other shapes have entries of their own (`login_ask_cache.rs`,
/// `login_wrapper_cache.rs`). Where a setup ask fills such a holder, BC keeps the ask's value and the runner still
/// gives the login's, as before the value types were added (corpus PR 2996, "ML T Fill Read"; not fixed here).
fn measured_when_trigger_fed(ty: &RtType) -> bool {
    match ty {
        RtType::Boolean | RtType::Integer | RtType::Text(None) => true,
        RtType::List(element) => **element == RtType::Text(None),
        _ => false,
    }
}

/// Whether the value type of a global declared `ty` is on the list. `held` is what the global holds: only a Variant and an
/// Interface take their type from it. `seen` holds the codeunits already looked into.
fn measured(
    lowered: &Lowered,
    fed: &TriggerFed,
    ty: &RtType,
    held: impl FnOnce() -> Option<Value>,
    seen: &mut BTreeSet<usize>,
) -> bool {
    use LibraryKind as K;
    use RtType as T;
    match ty {
        T::Boolean | T::Integer | T::BigInteger | T::Decimal | T::Byte | T::Char | T::Text(_) | T::Code(_) => true,
        T::Date | T::Time | T::DateTime | T::Duration | T::Guid | T::DateFormula | T::Option(_) | T::Enum(_) => true,
        // Temporary or not, with its rows, position and filters; a Blob of a temporary record is one of its fields.
        T::Record(..) => true,
        T::Array(dims, element) => dims.len() == 1 && matches!(**element, T::Text(_) | T::Integer),
        T::List(element) => matches!(**element, T::Integer | T::Code(_) | T::Guid | T::Text(None)),
        T::Dictionary(key, value) => match (&**key, &**value) {
            (T::Text(None), T::Text(None)) | (T::Integer, T::Boolean) | (T::Code(_), T::Decimal) => true,
            (T::Integer, T::List(element)) => **element == T::Text(None),
            _ => false,
        },
        T::Library(kind) => matches!(
            kind,
            K::TextBuilder
                | K::BigText
                | K::JsonObject
                | K::JsonArray
                | K::JsonToken
                | K::XmlDocument
                | K::HttpClient
                | K::RecordId
                | K::RecordRef
                | K::FieldRef
                | K::InStream
                | K::SecretText
        ),
        T::Codeunit(object) => measured_codeunit(lowered, fed, *object as usize, seen),
        T::Interface(_) => match held() {
            Some(Value::Codeunit(c)) => {
                let object = c.borrow().object as usize;
                measured_codeunit(lowered, fed, object, seen)
            }
            _ => false,
        },
        T::Variant => matches!(held(), Some(Value::Text(_) | Value::Record(_))),
        T::TestPage(_) | T::Page(_) | T::Query(_) | T::DotNet(_) => false,
    }
}

/// A codeunit held by a global: compiled, not trigger-fed itself, and each of its own globals is on the list by its
/// declared type (a Variant or Interface inside it is not, its value is not looked at).
fn measured_codeunit(lowered: &Lowered, fed: &TriggerFed, object: usize, seen: &mut BTreeSet<usize>) -> bool {
    let obj = &lowered.program.objects[object];
    if !obj.is_kind(al_ir::ObjKind::Codeunit) || obj.uncompiled || fed.0.contains(&object) {
        return false;
    }
    !seen.insert(object) || (obj.globals.iter()).all(|g| measured(lowered, fed, &g.ty, || None, seen))
}
