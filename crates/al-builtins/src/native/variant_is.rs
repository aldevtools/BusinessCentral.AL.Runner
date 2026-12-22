//! The Variant.IsXxx methods that corpus:"LT VaM Is Matrix" pins (al-runner issue 7963):
//! IsTransactionType, IsDataClassificationType and IsSecurityFiltering answer
//! only for the kinds the probe held ([`measured`]); every other kind refuses. IsOption of a TransactionType value is false. A
//! TransactionType value is one whose declared type is TransactionType (`sysenum::is_transaction_type`); an Option with the same
//! members is an Option. The IsJson and IsXml methods stay in `xml::lists`.

use super::*;
use crate::library_kind::LibraryKind;

/// The kinds of value the probe put into a Variant (corpus:"LT VaM Is Matrix"/TransactionType_AllValues TransactionType, corpus:"LT VaM Is Matrix"/Unassigned_Variant unassigned, corpus:"LT VaM Is Matrix"/Simple_Kinds simple kinds,
/// corpus:"LT VaM Is Matrix"/Date_Time_Kinds date and time kinds, corpus:"LT VaM Is Matrix"/Record_Kinds record kinds, corpus:"LT VaM Is Matrix"/Stream_Builder_Collection_Kinds streams and collections, corpus:"LT VaM Is Matrix"/Json_Kinds JSON, corpus:"LT VaM Is Matrix"/Platform_Option_Kinds platform options, corpus:"LT VaM Is Matrix"/Xml_Kinds_A, corpus:"LT VaM Is Matrix"/Xml_Kinds_B
/// XML). An XmlNode counts only while it holds an element (corpus:"LT VaM Is Matrix"/Xml_Kinds_B).
fn measured(c: &mut dyn Ctx, v: Option<&mut Value>) -> Result<bool, Signal> {
    let Some(v) = v else { return Ok(true) };
    Ok(match v {
        Value::Null
        | Value::Boolean(_)
        | Value::Integer(_)
        | Value::BigInteger(_)
        | Value::Decimal(_)
        | Value::Byte(_)
        | Value::Char(_)
        | Value::Text(_)
        | Value::Code(_)
        | Value::TextConst(..)
        | Value::Enum(..)
        | Value::Date(..)
        | Value::Time(_)
        | Value::DateTime(_)
        | Value::Duration(_)
        | Value::DateFormula(_)
        | Value::Guid(_)
        | Value::Record(_)
        | Value::Codeunit(_)
        | Value::List(_)
        | Value::Dictionary(_) => true,
        // An option the app declares, one of the platform options the probe held (:393), or a TransactionType value (:126-152).
        Value::Option(_, members) => {
            !crate::sysenum::is_platform(members)
                || crate::sysenum::kind_of(members).is_some()
                || crate::sysenum::is_transaction_type(members)
        }
        Value::Library(LibraryKind::XmlNode, _) => crate::xml::variant_node_is_element(c, Some(v))?,
        Value::Library(kind, _) => {
            matches!(
                kind,
                LibraryKind::RecordId
                    | LibraryKind::RecordRef
                    | LibraryKind::FieldRef
                    | LibraryKind::InStream
                    | LibraryKind::OutStream
                    | LibraryKind::TextBuilder
                    | LibraryKind::Notification
                    | LibraryKind::FilterPageBuilder
                    | LibraryKind::JsonArray
                    | LibraryKind::JsonObject
                    | LibraryKind::JsonToken
                    | LibraryKind::JsonValue
                    | LibraryKind::XmlAttribute
                    | LibraryKind::XmlAttributeCollection
                    | LibraryKind::XmlCData
                    | LibraryKind::XmlComment
                    | LibraryKind::XmlDeclaration
                    | LibraryKind::XmlDocument
                    | LibraryKind::XmlDocumentType
                    | LibraryKind::XmlElement
                    | LibraryKind::XmlNamespaceManager
                    | LibraryKind::XmlNameTable
                    | LibraryKind::XmlNodeList
                    | LibraryKind::XmlProcessingInstruction
                    | LibraryKind::XmlText
            ) || ["XmlReadOptions", "XmlWriteOptions"]
                .iter()
                .any(|n| kind.as_str().eq_ignore_ascii_case(n))
        }
        _ => false,
    })
}

/// `Variant.Is<kind>` for one of the methods of this module: a TransactionType value is IsTransactionType (:135), a
/// DataClassification value is IsDataClassificationType (:393), and IsSecurityFiltering is true for none of the held kinds.
fn is_kind(c: &mut dyn Ctx, r: Option<&mut Value>, kind: &str) -> Result<Value, Signal> {
    let held = r.as_deref().map(|v| v.describe()).unwrap_or_default();
    let mut r = r;
    if !measured(c, r.as_deref_mut())? {
        return unsupported(format!(
            "Variant.Is{kind} of a {held} value (VariantIsMatrix.al measures only the kinds it puts into a Variant)"
        ));
    }
    // The default TransactionType value is IsTransactionType: pinned by corpus:"Test Variant Extended"/Variant_IsTransactionType_ReturnsTrue_WhenAssignedTransactionType.
    if kind == "TransactionType"
        && matches!(r.as_deref(), Some(Value::Option(0, m)) if crate::sysenum::is_transaction_type(m))
    {
        return Ok(Value::Boolean(true));
    }
    let answer = match r {
        None | Some(Value::Null) => false,
        Some(Value::Option(_, members)) => match kind {
            "TransactionType" => crate::sysenum::is_transaction_type(members),
            "DataClassificationType" => crate::sysenum::kind_of(members) == Some("dataclassification"),
            _ => false,
        },
        Some(_) => false,
    };
    Ok(Value::Boolean(answer))
}

/// `Variant.IsOption`: a TransactionType value is no Option (:135, every TransactionType value answers only IsTransactionType);
/// every other value answers as `Value::is` says.
fn is_option(r: Option<&mut Value>) -> Result<Value, Signal> {
    if let Some(Value::Option(_, members)) = r.as_deref() {
        if crate::sysenum::is_transaction_type(members) {
            return Ok(Value::Boolean(false));
        }
    }
    is(r, "Option")
}

macro_rules! variant_is {
    ($($kind:literal),* $(,)?) => {
        &[$((concat!("Variant.Is", $kind, "#1"), |c, r, _| is_kind(c, r, $kind))),*]
    };
}

pub(super) const OPTION: (&str, NativeFn) = ("Variant.IsOption#1", |_, r, _| is_option(r));

/// A value whose declared type is TransactionType going into a Variant (al-sema `convert_after_char_literal`): it carries the
/// shared member list of its type, which the methods above read.
pub(super) const FROM_TRANSACTION_TYPE: (&str, NativeFn) =
    ("Variant.FromTransactionType#1", |_, _, a| match a.first() {
        Some(Value::Option(o, _)) => Ok(Value::Option(*o, crate::sysenum::transaction_type_members())),
        _ => unsupported("a TransactionType from a value that is no option"),
    });

pub(super) const REGISTRY: &[(&str, NativeFn)] =
    variant_is!("TransactionType", "DataClassificationType", "SecurityFiltering");
