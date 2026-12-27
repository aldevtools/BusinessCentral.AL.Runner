//! The value types of a SingleInstance global a partner login subscriber's change is kept for (entry
//! `partner-login-memo-kept`; al-runner issue 10624). A closed list: a type it does not name keeps the refusal of
//! `partner_login::kept`. [`first_unmeasured`] is the one check.

use al_builtins::library_kind::LibraryKind;
use al_builtins::value::{RtType, Value};
use al_sema::lower::Lowered;
use al_vm::Session;
use std::collections::BTreeSet;

/// The name of the first global of SingleInstance codeunit `memo` whose value type the list does not name, if any.
pub(crate) fn first_unmeasured<'a>(lowered: &'a Lowered, session: &Session, memo: usize) -> Option<&'a str> {
    let mut seen = BTreeSet::from([memo]);
    let globals = lowered.program.objects[memo].globals.iter().enumerate();
    (globals.into_iter())
        .find(|(g, def)| !measured(lowered, &def.ty, || session.single_global(memo, *g), &mut seen))
        .map(|(_, def)| def.name.as_str())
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
