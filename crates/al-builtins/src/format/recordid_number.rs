//! The standard format numbers of a RecordId: 0 and 1 format the key values as format 0 does, 2 and 9 with that number, and 3
//! to 8 do not exist (corpus:"LT P79 RId Format Numbers"/TryFmt, corpus:"LT P79 RId Format Numbers"/F, corpus:"LT P79 RId Format Numbers"/TryCustom TryFmt, corpus:"LT P79 RId Format Numbers"/CompositeKey_FormatNumbers CodeKey_FormatNumbers and
//! DateKey_FormatNumbers). 10 is the bookmark ([`bookmark_text`]). Any other number is not pinned and refused.

use super::{FormatCtx, FormatFail, no_such_format};

/// The format number the key values of a RecordId are formatted with, for the RecordId's format number `standard`.
pub(super) fn recordid_key_standard(standard: i32) -> Result<i32, FormatFail> {
    match standard {
        0 | 1 => Ok(0),
        2 | 9 => Ok(standard),
        3..=8 => Err(no_such_format(standard, "RecordID")),
        _ => Err(FormatFail::Unsupported(format!(
            "Format of a RecordId with standard format {standard} (not pinned)"
        ))),
    }
}

/// `Format(RecordId, 0, 10)`: the bookmark of the key as GetUrl writes it, unescaped (`17;D2sBAAJ7/0EALQAx`; the blank RecordId
/// of a Code key `11;D2sBAAJ7`; corpus:"LT Y49 RecordId Format10"/RecIdFormat10_Shapes, `crate::bookmark`). A RecordId
/// that names no table, or a key of another shape, is refused.
pub(super) fn bookmark_text(rid: &crate::value::LibraryValue, ctx: &dyn FormatCtx) -> Result<String, FormatFail> {
    let crate::value::LibraryValue::RecordId {
        table, table_no, key, ..
    } = rid
    else {
        return Err(FormatFail::Unsupported(
            "Format(RecordId, 0, 10) of a RecordId that names no table (not pinned)".into(),
        ));
    };
    let types = ctx
        .record_id_key_types(*table)
        .ok_or_else(|| FormatFail::Unsupported("Format(RecordId, 0, 10) without the table's key".into()))?;
    let shape: Vec<&crate::value::RtType> = types.iter().collect();
    if !crate::bookmark::record_id_shape_pinned(&shape) || key.len() != shape.len() {
        return Err(FormatFail::Unsupported(
            "Format(RecordId, 0, 10) of a key of a shape the corpus does not pin".into(),
        ));
    }
    let values: Vec<&crate::value::Value> = key.iter().collect();
    let (size, data) = crate::bookmark::encode(*table_no, &shape, &values, crate::bookmark::CodeChars::Ascii)
        .map_err(FormatFail::Unsupported)?;
    Ok(format!("{size};{}", crate::platform_native::b64_encode(&data, false)))
}

/// How `Format(RecordId, 0, standard)` names the table with object index `table` and name `name`. Format 1 names it by its
/// caption (corpus:"LT RcB Meta Test"/BT_RecordId_Format_CaptionedTable, also under GlobalLanguage 1031), untranslated where a translation file gives
/// `TableCaption` another text (corpus PR 1413, R7184BaseAppCaption.al:305-336); format 9 of a table in a namespace names it
/// `[<namespace>.<name>]` (corpus:"LT P69 Namespaced Dataitem"/BT_Namespaced_RecordId_Format, a name with spaces; corpus:"LT P69 Namespaced Dataitem"/BT_Namespaced_RecordId_Format format 1 of the same table gives
/// the plain name, which is its caption), a one-word name too, and a name with a dot is quoted inside the brackets
/// (corpus:"R7003 RecordId Format 9"/Format9_NamespacedOwnTables, corpus:"R7003 RecordId Format 9"/Format9_BaseAppContactAndItem `[Microsoft.CRM.Contact.Contact]`; a table outside a namespace
/// gives the plain name, corpus:"R7003 RecordId Format 9"/Format9_TablesWithoutNamespace). Format 9 never shows the caption, so it asks only for the namespace (al-runner issue 8123).
/// The other numbers give the plain name (corpus:"LT RcB Meta Test"/BT_RecordId_Format_CaptionedTable).
pub(super) fn table_shown(standard: i32, table: u32, name: &str, ctx: &dyn FormatCtx) -> Result<String, FormatFail> {
    let unknown =
        || format!("Format of a RecordId with standard format {standard} where the table caption is not known").into();
    match standard {
        1 => ctx
            .record_id_table(table)
            .map(|(caption, _)| caption)
            .ok_or_else(unknown),
        9 => match ctx.record_id_namespace(table).ok_or_else(unknown)? {
            Some(ns) => Ok(format!("[{ns}.{}]", namespaced_name(name)?)),
            None => Ok(name.to_string()),
        },
        _ => Ok(name.to_string()),
    }
}

/// The table name inside the brackets of `Format(RecordId, 0, 9)` for a table in a namespace: as it is when it holds only
/// letters, digits, spaces, `_`, `-` and `/`; in double quotes when it also holds a dot
/// (corpus:"R7003 RecordId Format 9"/Format9_NamespacedOwnTables `R7003_Under`, `R7003-Hyphen`, `"R7003.Dot"`,
/// `R7003/Slash`; corpus:"LT P69 Namespaced Dataitem"/BT_Namespaced_RecordId_Format a name with spaces). Other characters are not pinned.
pub(super) fn namespaced_name(name: &str) -> Result<String, FormatFail> {
    if !name
        .chars()
        .all(|c| c.is_ascii_alphanumeric() || matches!(c, ' ' | '_' | '-' | '/' | '.'))
    {
        return Err(FormatFail::Unsupported(format!(
            "Format(RecordId, 0, 9) of table {name} in a namespace, whose name holds a character other than letters, digits, space, _, -, / and . (not pinned)"
        )));
    }
    if name.contains('.') {
        return Ok(format!("\"{name}\""));
    }
    Ok(name.to_string())
}
