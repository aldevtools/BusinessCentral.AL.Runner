//! The value types of a SingleInstance global a partner login subscriber's change is kept for (entry
//! `partner-login-memo-kept`; al-runner issue 10624). A closed list: a type it does not name keeps the refusal of
//! `partner_login::kept`. [`first_unmeasured`] is the one check.
//!
//! The list's cells (the pinned login-session app and corpus PR 2996) read holders that only the login subscriber fills. A
//! codeunit that the row-write trigger events change as well ([`trigger_fed`]) is filled in an order against the login's
//! own reads that those cells do not have: it keeps [`measured_when_trigger_fed`].

use crate::runtime::written::{ReachIndex, global_triggers_reach_facts};
use al_builtins::library_kind::LibraryKind;
use al_builtins::value::{RtType, Value};
use al_sema::lower::Lowered;
use al_vm::{Engine, Session};
use std::collections::BTreeSet;
use std::sync::Arc;

/// The name of the first global of SingleInstance codeunit `memo` whose value type the list does not name, if any.
pub(crate) fn first_unmeasured<'a>(lowered: &'a Lowered, session: &Session, memo: usize) -> Option<&'a str> {
    let fed = trigger_fed(lowered, &session.engine).0.contains(&memo);
    let mut seen = BTreeSet::from([memo]);
    let globals = lowered.program.objects[memo].globals.iter().enumerate();
    (globals.into_iter())
        .find(|(g, def)| match fed {
            true => !measured_when_trigger_fed(&def.ty),
            false => !measured(lowered, &def.ty, || session.single_global(memo, *g), &mut seen),
        })
        .map(|(_, def)| def.name.as_str())
}

/// The codeunits a row write can change ([`trigger_fed`]), made once per engine.
struct TriggerFed(BTreeSet<usize>);

/// The codeunits that own a global which the static reach of the subscribers of the `Global Triggers` database events
/// writes (`written::global_triggers_reach_facts`): the codeunit's own subscriber, one that calls it, or one behind an
/// app's own event. A subscriber that only reads the codeunit does not feed it. What the login subscribers themselves
/// write is not looked at: their change is the one judged here.
fn trigger_fed(lowered: &Lowered, engine: &Engine) -> Arc<TriggerFed> {
    let index = engine.derived(|| ReachIndex::new(&engine.events, lowered));
    engine.derived(|| {
        let login = crate::login::after_login_subscribers(lowered, &engine.events);
        let facts = global_triggers_reach_facts(&engine.events, lowered, &index, &login);
        TriggerFed(facts.globals_written.into_iter().map(|(object, _)| object).collect())
    })
}

/// The types of a trigger-fed codeunit: Boolean, Integer, Text and List of [Text], the globals of the memos of
/// corpus PR 1490's P2XaLoginMemos.al. Its other shapes have entries of their own (`login_ask_cache.rs`,
/// `login_wrapper_cache.rs`).
fn measured_when_trigger_fed(ty: &RtType) -> bool {
    match ty {
        RtType::Boolean | RtType::Integer | RtType::Text(None) => true,
        RtType::List(element) => **element == RtType::Text(None),
        _ => false,
    }
}

/// Whether the value type of a global declared `ty` is on the list. `held` is what the global holds: only a Variant and an
/// Interface take their type from it. `seen` holds the codeunits already looked into.
fn measured(lowered: &Lowered, ty: &RtType, held: impl FnOnce() -> Option<Value>, seen: &mut BTreeSet<usize>) -> bool {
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
        T::Codeunit(object) => measured_codeunit(lowered, *object as usize, seen),
        T::Interface(_) => match held() {
            Some(Value::Codeunit(c)) => {
                let object = c.borrow().object as usize;
                measured_codeunit(lowered, object, seen)
            }
            _ => false,
        },
        T::Variant => matches!(held(), Some(Value::Text(_) | Value::Record(_))),
        T::TestPage(_) | T::Page(_) | T::Query(_) | T::DotNet(_) => false,
    }
}

/// A codeunit held by a global: compiled, and each of its own globals is on the list by its declared type (a Variant or
/// Interface inside it is not, its value is not looked at).
fn measured_codeunit(lowered: &Lowered, object: usize, seen: &mut BTreeSet<usize>) -> bool {
    let obj = &lowered.program.objects[object];
    if !obj.is_kind(al_ir::ObjKind::Codeunit) || obj.uncompiled {
        return false;
    }
    !seen.insert(object) || obj.globals.iter().all(|g| measured(lowered, &g.ty, || None, seen))
}
