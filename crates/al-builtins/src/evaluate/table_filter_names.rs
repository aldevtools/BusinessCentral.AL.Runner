//! `Evaluate` into a TableFilter: which field the field part of a condition names, and the error tail for a table part that
//! names no table, in English and German. The table part itself is resolved by the context (`Ctx::table_filter_table`).
//!
//! Field order: an exact name, then an exact caption (in any casing), then a field number, then the first field whose name
//! starts with the text, then the first whose caption starts with it (`first`). The first three are pinned by
//! corpus:"W4 Platform Tests"/TableFilterEvaluate_AcceptedForms and
//! corpus:"TableFilter Evaluate Tests"/TableFilter_Evaluate_NumericIds_NormalizesValue; the Unicode case rules, the prefixes
//! and their order by corpus PR 1890 (format-evaluate/tablefilter-neutral/TableFilterNameResolve.al and
//! TableFilterNameResolveR1.al), under the assumption tablefilter-name-prefix; the error texts under tablefilter-name-forms,
//! until a bump pins those files.

use crate::assumptions::{Assumption, assume};
use crate::native::{NameMatch, TableFilterField, TableFilterTable, table_filter_name_match};

/// The first field number of the system fields (SystemId, SystemCreatedAt, ...).
const SYSTEM_FIELDS: u32 = 2_000_000_000;

/// What a table part that names no table is.
pub(super) enum UnknownTable {
    /// A name (also a quoted or empty one, or digits followed by a letter).
    Name,
    /// A number BC reads as a table id (an optional sign, leading zeros), 0 and up or -1.
    Number(i32),
    /// Digits too many for a table id.
    Overflow,
    /// Digits too many for a 64-bit number: main read it as a name (not measured).
    TooLarge,
    /// Another negative number.
    OtherNumber,
}

impl UnknownTable {
    /// The kind of table part `table` (trimmed, unquoted) is: TableFilterNameResolveR1.al:802 TableNumber_Forms and :843
    /// TableNumber_Forms_Bare (`+50320`, `050320`, `"099499"` read as numbers, `50320x` as a name, `99999999999` names Table -1).
    pub(super) fn of(table: &str) -> Self {
        match table.parse::<i32>() {
            Ok(n) if n >= -1 => Self::Number(n),
            Ok(_) => Self::OtherNumber,
            Err(_) if table.parse::<i64>().is_ok() => Self::Overflow,
            Err(_) if crate::native::table_filter_number_text(table) => Self::TooLarge,
            Err(_) => Self::Name,
        }
    }
}

/// The head of a TableFilter error, `The value "<text>" can't be evaluated into type TableFilter.`, then `more`.
pub(super) fn english(text: &str, more: &str) -> String {
    format!("The value \"{text}\" can't be evaluated into type TableFilter.{more}")
}

/// The German head (corpus PR 1890, TableFilterNameResolve.al:559 and :564, Language_Deu under GlobalLanguage 1031), then
/// `more`.
fn german(text: &str, more: &str) -> String {
    format!("Der Wert \"{text}\" kann nicht ausgewertet werden in den Typ TableFilter.{more}")
}

/// The MetadataNotFound message of a table part that names no table, in the session language `language`. A name in English:
/// a space, then each part after a real backslash and six spaces, the last one after four spaces, naming `Table -1`
/// (corpus:"LT Y88 XmlPort Probes"/Y88_EvaluateTableFilter_UnqualifiedErrorText, Y88_XmlPortImport_UnqualifiedFilterErrorText;
/// corpus:"W4 Platform Tests"/TableFilterEvaluate_ErrorsAsStatement pins the head up to the backslash), in German the same
/// parts in German (corpus PR 1890, TableFilterNameResolve.al:559 Language_Deu `deu_caption`). A number in English: the same
/// tail naming `Table <n>`, the number without its sign or leading zeros, and `Table -1` for too many digits
/// (TableFilterNameResolve.al:436 NoMatch_RetUnknownNumber, :446 NoMatch_BareUnknownNumber; TableFilterNameResolveR1.al:802
/// TableNumber_Forms, :843 TableNumber_Forms_Bare: `+50320`, `099499`, `0`, `-1`, `99999999999`). A number in German and any
/// other negative number keep the head alone, and a number too large for 64 bits the English text naming Table -1 in every
/// language (main's texts; not measured). The corpus PR 1890 texts run under the assumption
/// tablefilter-name-forms until a bump pins those files.
pub(super) fn unknown_table(text: &str, table: UnknownTable, language: i32) -> String {
    match (table, language) {
        (UnknownTable::Name, 1031) => {
            assume(Assumption::TablefilterNameForms);
            german(
                text,
                " \\      Das Metadatenobjekt Table -1 wurde nicht gefunden.\\      Die Anwendung ist möglicherweise nicht mit dem aktuellen Compiler kompatibel. Bitte heben Sie die Veröffentlichung der Anwendung, die das Anwendungsobjekt Table -1 enthält, auf, und veröffentlichen Sie sie erneut. \\      Oder führen Sie ein technisches Upgrade der Anwendungsdatenbank mit gesetztem „Force“-Flag aus.\\    ",
            )
        }
        (UnknownTable::Name | UnknownTable::TooLarge, _) => english(text, &english_tail("-1")),
        (UnknownTable::Number(n), 1033) => {
            assume(Assumption::TablefilterNameForms);
            english(text, &english_tail(&n.to_string()))
        }
        (UnknownTable::Overflow, 1033) => {
            assume(Assumption::TablefilterNameForms);
            english(text, &english_tail("-1"))
        }
        (UnknownTable::Number(_) | UnknownTable::Overflow | UnknownTable::OtherNumber, _) => english(text, ""),
    }
}

/// The MetadataNotFound message of [`crate::native::TableFilterLookup::KeepMain`]: main's text (a name names Table -1, a
/// 64-bit number gives the head alone).
pub(super) fn keep_main(text: &str, table: &str) -> String {
    match table.parse::<i64>() {
        Err(_) => english(text, &english_tail("-1")),
        Ok(_) => english(text, ""),
    }
}

fn english_tail(id: &str) -> String {
    format!(
        " \\      The metadata object Table {id} was not found.\\      The application might be incompatible with the current compiler. Please unpublish the application that contains the application object Table {id} and republish it. \\      Or, run a technical upgrade of the application database with the 'Force' flag set.\\    "
    )
}

/// The FieldNotFound message of a field part that names no field of the table with caption `caption`: in English
/// (corpus:"W4 Platform Tests"/TableFilterEvaluate_RejectedForms; corpus PR 1890, TableFilterNameResolve.al:461
/// NoMatch_FieldAndKeep `ret_unknown_field`), in German under GlobalLanguage 1031 (corpus PR 1890, TableFilterNameResolve.al:564
/// Language_Deu `unknown_field`, under the assumption tablefilter-name-prefix).
pub(super) fn field_not_found(text: &str, field: &str, def: &TableFilterTable, language: i32) -> String {
    if def.caption_assumed {
        assume(Assumption::TablefilterNameForms);
    }
    let caption = &def.caption;
    if language == 1031 {
        assume(Assumption::TablefilterNameForms);
        return german(
            text,
            &format!(" Die angegebene Feldnummer '{field}' kann in der Tabelle '{caption}' nicht gefunden werden."),
        );
    }
    english(
        text,
        &format!(" The supplied field number '{field}' cannot be found in the '{caption}' table."),
    )
}

/// The field `text` names in table `def`: `Ok(Some(field))`, `Ok(None)` for the FieldNotFound error, or `Err(why)` for a
/// refusal. A field found marks the assumption its caption is served under (it is stored by that caption).
pub(super) fn field<'a>(def: &'a TableFilterTable, text: &str) -> Result<Option<&'a TableFilterField>, String> {
    let found = find(def, text)?;
    if let Some(a) = found.and_then(|f| f.caption_assumed) {
        assume(a);
    }
    Ok(found)
}

/// One stage of names or captions: the field whose text equals `text` in ASCII casing (pinned), else with Unicode case rules
/// (TableFilterNameResolveR1.al:512 Unicode_FieldNames `ärger b f`, `ÉX`; tablefilter-name-prefix). A field with
/// `Enabled = false` is not a candidate (R1.al:689 FieldKinds_Prefix `kd_disabled_exact` gives FieldNotFound).
fn exact<'a>(
    def: &'a TableFilterTable,
    text: &str,
    key: impl Fn(&TableFilterField) -> Option<&str>,
    what: &str,
) -> Result<Option<&'a TableFilterField>, String> {
    let enabled = || def.fields.iter().filter(|f| !f.disabled);
    let ascii_equal = |k: &str| k.eq_ignore_ascii_case(text);
    let unicode_equal = |k: &str| table_filter_name_match(k, text) == Some(NameMatch::Equal);
    // A disabled field that would match is passed over under the assumption (main found it).
    if def
        .fields
        .iter()
        .any(|f| f.disabled && key(f).is_some_and(|k| ascii_equal(k) || unicode_equal(k)))
    {
        assume(Assumption::TablefilterNamePrefix);
    }
    let one = |found: Vec<&'a TableFilterField>| match found.as_slice() {
        [] => Ok(None),
        [f] => Ok(Some(*f)),
        _ => Err(format!("a field {what} two fields have")),
    };
    let ascii = one(enabled().filter(|f| key(f).is_some_and(ascii_equal)).collect())?;
    if ascii.is_some() {
        return Ok(ascii);
    }
    let unicode = one(enabled().filter(|f| key(f).is_some_and(unicode_equal)).collect())?;
    if unicode.is_some() {
        assume(Assumption::TablefilterNamePrefix);
    }
    Ok(unicode)
}

fn find<'a>(def: &'a TableFilterTable, text: &str) -> Result<Option<&'a TableFilterField>, String> {
    if let Some(f) = exact(def, text, |f| Some(&f.name), "name")? {
        return Ok(Some(f));
    }
    if let Some(f) = exact(def, text, |f| f.caption.as_deref().ok(), "caption")? {
        return Ok(Some(f));
    }
    // A CaptionClass text the runner reads is never a field's caption (R1.al:574 CaptionClass_Prefix `class_text`;
    // tablefilter-name-forms): a text equal to one is passed over under the assumption.
    if def
        .fields
        .iter()
        .any(|f| f.class_text.as_deref().is_some_and(|c| c.eq_ignore_ascii_case(text)))
    {
        assume(Assumption::TablefilterNameForms);
    }
    // The declared Caption of a field with a CaptionClass is not pinned as a field of the text.
    if def
        .fields
        .iter()
        .any(|f| f.class_caption.as_ref().is_some_and(|c| c.eq_ignore_ascii_case(text)))
    {
        return Err("the declared caption of a field with a CaptionClass".into());
    }
    // A field by its number when no name or caption matches (corpus:"TableFilter Evaluate Tests"/TableFilter_Evaluate_NumericIds_NormalizesValue:
    // `67021: 2=1`), also a disabled one (R1.al:689 FieldKinds_Prefix `kd_disabled_number`). A number no field has is not pinned.
    if !text.is_empty() && text.chars().all(|ch| ch.is_ascii_digit()) {
        return match text
            .parse::<u32>()
            .ok()
            .and_then(|n| def.fields.iter().find(|f| f.number == n))
        {
            Some(f) => Ok(Some(f)),
            None => Err("a field number no field has".into()),
        };
    }
    if text.is_empty() {
        return unknown(def);
    }
    // An exact caption the runner does not read goes before a prefix (FieldName_PrefixOrder `Lambda`, `Omega`).
    if refused_caption(def) {
        return Err("a field prefix in a table whose captions are refused".into());
    }
    let starts = |s: &str| table_filter_name_match(s, text) == Some(NameMatch::Prefix);
    // A name prefix, then a caption prefix: the first field in prefix order (`first`). TableFilterNameResolve.al:519
    // FieldName_PrefixOrder `Zeta` gives the name `Zeta Name Long` before the caption `Zeta Cap`; :523 `Zeta Ca` gives `Zeta Cap`.
    match first(def, |f| starts(&f.name)) {
        Ok(Some(f)) => return prefixed(def, f),
        Ok(None) => {}
        Err(Unmeasured) => return unknown(def),
    }
    // The probe's caption prefixes are on fields without a CaptionClass. A field before the found one that declares a
    // CaptionClass is passed over when neither its stored caption nor its CaptionClass text starts with the text
    // (R1.al:587 and :599 CaptionClass_Prefix `plain_prefix` gives `Plain Cap` after `Pre Cls` (class `Cls Cap`) and
    // `Cls Four Cap` (class `Cls Four Class`)); when one of them starts with it, or the runner does not read one, main's
    // FieldNotFound stays.
    let caption_starts = |f: &TableFilterField| f.caption.as_ref().is_ok_and(|c| starts(c));
    let passed_over = |g: &TableFilterField| {
        plain_caption(g)
            || (g.caption.is_ok() && !caption_starts(g) && g.class_text.as_deref().is_some_and(|c| !starts(c)))
    };
    match first(def, |f| plain_caption(f) && caption_starts(f)) {
        Ok(Some(f)) if def.fields.iter().all(|g| g.order > f.order || passed_over(g)) => prefixed(def, f),
        _ => unknown(def),
    }
}

/// The first enabled field `matches` takes, in prefix order: the class (normal and Blob, then FlowFilter, then FlowField;
/// TableFilterNameResolveR1.al:689 FieldKinds_Prefix `kd` gives `Kd Blob` over `Kd Flow`, `kd_f` gives `Kd Filter`), the table
/// before its extensions and the first extension before the second (:609 TableExtension_FieldOrder `pre` gives `Pre Base` 60000
/// over `Pre Ext` 50310, `tw` gives `Tw One`), then the declaration order, not the field number (:609 `ord` gives `Ord Hi`, :781
/// DeclarationOrder_TablesAndFields `Dc` gives `Dc Mike` 9 over `Dc Zulu` 4). A field of an extension against a FlowFilter or
/// FlowField of the table is not measured: when the two orders (class first, extension first) disagree, `Unmeasured` keeps
/// main's FieldNotFound.
fn first(
    def: &TableFilterTable,
    matches: impl Fn(&TableFilterField) -> bool,
) -> Result<Option<&TableFilterField>, Unmeasured> {
    let candidates = || def.fields.iter().filter(|f| !f.disabled && matches(f));
    let class_first = candidates().min_by_key(|f| f.order);
    let extension_first = candidates().min_by_key(|f| (f.order.1, f.order.0, f.order.2));
    match (class_first, extension_first) {
        (Some(a), Some(b)) if !std::ptr::eq(a, b) => Err(Unmeasured),
        (found, _) => Ok(found),
    }
}

/// A prefix order the probe did not measure.
struct Unmeasured;

/// A field whose caption the runner reads and that declares no CaptionClass, like every field of the prefix probe.
fn plain_caption(f: &TableFilterField) -> bool {
    f.caption.is_ok() && !f.declares_caption_class
}

/// A field found by a prefix. The prefix is measured on fields below the system fields; a system field found that way keeps
/// main's FieldNotFound.
fn prefixed<'a>(def: &'a TableFilterTable, f: &'a TableFilterField) -> Result<Option<&'a TableFilterField>, String> {
    if f.number >= SYSTEM_FIELDS {
        return unknown(def);
    }
    assume(Assumption::TablefilterNamePrefix);
    Ok(Some(f))
}

/// No field has the text: the FieldNotFound error, or a refusal where a caption the runner does not read may be the one.
fn unknown(def: &TableFilterTable) -> Result<Option<&TableFilterField>, String> {
    // The system fields' captions are refused; they are named as their names (SystemId, SystemCreatedAt, ...).
    // A field with a literal CaptionClass is not found by the caption it resolves to: `Displayed Price`, which a bound
    // OnResolveCaptionClass subscriber gives for `Nominal Price`, is an unknown field (format-evaluate/tablefilter-neutral/
    // TableFilterEnumForms.al:551 TableFilter_Evaluate_ResolvedCaptionClass_RejectsUnknownField, pinned by corpus PR 1157).
    if refused_caption(def) {
        return Err("an unknown field of a table whose captions are refused".into());
    }
    if def.fields.iter().any(|f| f.class_caption.is_some()) {
        assume(Assumption::TablefilterCaptionClassDeclared);
    }
    Ok(None)
}

/// A field below the system fields has a caption the runner refuses, and no CaptionClass.
fn refused_caption(def: &TableFilterTable) -> bool {
    def.fields
        .iter()
        .any(|f| f.caption.is_err() && f.class_caption.is_none() && f.number < SYSTEM_FIELDS)
}

#[cfg(test)]
mod tests {
    use super::*;
    use crate::value::RtType;

    /// A table with one field whose caption the runner refuses (no CaptionClass): no corpus case reaches it.
    fn refused() -> TableFilterTable {
        let field = TableFilterField {
            number: 2,
            name: "Zz Field".into(),
            caption: Err("the caption of field Zz Field".into()),
            class_caption: None,
            declares_caption_class: false,
            class_text: None,
            caption_assumed: None,
            order: (0, 0, 0),
            disabled: false,
            ty: RtType::Integer,
            options: Ok(None),
        };
        TableFilterTable {
            name: "T".into(),
            caption: "T".into(),
            caption_assumed: false,
            fields: vec![field],
        }
    }

    #[test]
    fn a_prefix_in_a_table_with_a_refused_caption_refuses() {
        assert_eq!(
            field(&refused(), "Zz").err().as_deref(),
            Some("a field prefix in a table whose captions are refused")
        );
    }

    #[test]
    fn an_unknown_field_in_a_table_with_a_refused_caption_refuses() {
        assert_eq!(
            field(&refused(), "").err().as_deref(),
            Some("an unknown field of a table whose captions are refused")
        );
    }
}
