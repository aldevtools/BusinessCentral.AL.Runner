//! `Evaluate` into a TableFilter: which field the field part of a condition names, and the error tail for a table part that
//! names no table, in English and German. The table part itself is resolved by the context (`Ctx::table_filter_table`).
//!
//! Field order: an exact name, then an exact caption (in any casing), then a field number, then the field with the lowest number
//! whose name starts with the text, then the lowest whose caption starts with it. The first three are pinned by corpus:"W4
//! Platform Tests" (TableFilterEvaluate_AcceptedForms) and corpus:"TableFilter Evaluate Tests"/TableFilter_Evaluate_NumericIds_
//! NormalizesValue; the prefixes and their order by corpus PR 1890 (format-evaluate/tablefilter-neutral/
//! TableFilterNameResolve.al, FieldName_PrefixOrder), under the assumption tablefilter-name-prefix until a bump pins that file.

use crate::assumptions::{Assumption, assume};
use crate::native::{TableFilterField, TableFilterTable, table_filter_prefix};

/// The first field number of the system fields (SystemId, SystemCreatedAt, ...).
const SYSTEM_FIELDS: u32 = 2_000_000_000;

/// What a table part that names no table is.
pub(super) enum UnknownTable {
    /// A name (also a quoted or empty one).
    Name,
    /// A number of ASCII digits no table has.
    Number(u32),
    /// Another text that reads as a number (a sign, more digits than a table id has).
    OtherNumber,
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
/// parts in German (corpus PR 1890, TableFilterNameResolve.al:559 Language_Deu `deu_caption`). A number no table has, in
/// English: the same tail naming `Table <n>` (corpus PR 1890, TableFilterNameResolve.al:436 NoMatch_RetUnknownNumber and :446
/// NoMatch_BareUnknownNumber, `Table 99499`). The German text of
/// an unknown number and any other number keep the head alone. The corpus PR 1890 texts run under the assumption
/// tablefilter-name-prefix until a bump pins that file.
pub(super) fn unknown_table(text: &str, table: UnknownTable, language: i32) -> String {
    match (table, language) {
        (UnknownTable::Name, 1031) => {
            assume(Assumption::TablefilterNamePrefix);
            german(
                text,
                " \\      Das Metadatenobjekt Table -1 wurde nicht gefunden.\\      Die Anwendung ist möglicherweise nicht mit dem aktuellen Compiler kompatibel. Bitte heben Sie die Veröffentlichung der Anwendung, die das Anwendungsobjekt Table -1 enthält, auf, und veröffentlichen Sie sie erneut. \\      Oder führen Sie ein technisches Upgrade der Anwendungsdatenbank mit gesetztem „Force“-Flag aus.\\    ",
            )
        }
        (UnknownTable::Name, _) => english(text, &english_tail("-1")),
        (UnknownTable::Number(n), 1033) => {
            assume(Assumption::TablefilterNamePrefix);
            english(text, &english_tail(&n.to_string()))
        }
        (UnknownTable::Number(_) | UnknownTable::OtherNumber, _) => english(text, ""),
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
pub(super) fn field_not_found(text: &str, field: &str, caption: &str, language: i32) -> String {
    if language == 1031 {
        assume(Assumption::TablefilterNamePrefix);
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
/// refusal.
pub(super) fn field<'a>(def: &'a TableFilterTable, text: &str) -> Result<Option<&'a TableFilterField>, String> {
    let mut by_name = def.fields.iter().filter(|f| f.name.eq_ignore_ascii_case(text));
    match (by_name.next(), by_name.next()) {
        (Some(f), None) => return Ok(Some(f)),
        (Some(_), Some(_)) => return Err("a field name two fields have".into()),
        (None, _) => {}
    }
    let mut by_caption = def
        .fields
        .iter()
        .filter(|f| f.caption.as_ref().is_ok_and(|c| c.eq_ignore_ascii_case(text)));
    match (by_caption.next(), by_caption.next()) {
        (Some(f), None) => return Ok(Some(f)),
        (Some(_), Some(_)) => return Err("a field caption two fields have".into()),
        (None, _) => {}
    }
    // The declared Caption of a field with a CaptionClass is not pinned as a field of the text.
    if def
        .fields
        .iter()
        .any(|f| f.class_caption.as_ref().is_some_and(|c| c.eq_ignore_ascii_case(text)))
    {
        return Err("the declared caption of a field with a CaptionClass".into());
    }
    // A field by its number when no name or caption matches (corpus:"TableFilter Evaluate Tests"/
    // TableFilter_Evaluate_NumericIds_NormalizesValue: `67021: 2=1`). A number no field has is not pinned.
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
    let starts = |s: &str| table_filter_prefix(s, text);
    // A name prefix: the lowest field number (TableFilterNameResolve.al:519 FieldName_PrefixOrder `Ra` gives `Rate Two` 2, not `Rate`
    // 3; `Mix` gives `Mix B` 4; `Zeta` gives the name `Zeta Name Long` 7 before the caption `Zeta Cap` of field 6;
    // FieldName_Caption_Forms `Amount XY`).
    if let Some(f) = def.fields.iter().filter(|f| starts(&f.name)).min_by_key(|f| f.number) {
        return prefixed(def, f);
    }
    // A caption prefix: the lowest field number (TableFilterNameResolve.al:523 FieldName_PrefixOrder `Zeta Ca` gives `Zeta Cap`). The probe's fields have no
    // CaptionClass: when a field at or below that number declares one, BC's answer is not measured and main's FieldNotFound
    // stays.
    let by_caption_prefix = def
        .fields
        .iter()
        .filter(|f| plain_caption(f) && f.caption.as_ref().is_ok_and(|c| starts(c)))
        .min_by_key(|f| f.number);
    match by_caption_prefix {
        Some(f) if def.fields.iter().all(|g| g.number > f.number || plain_caption(g)) => prefixed(def, f),
        _ => unknown(def),
    }
}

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
