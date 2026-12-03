//! The captions `Evaluate` into a TableFilter reads from a CaptionML in the session language (corpus PR 1890,
//! format-evaluate/tablefilter-neutral/TableFilterNameResolve.al, under the assumption tablefilter-name-prefix): the table caption
//! its FieldNotFound error names (:461 NoMatch_FieldAndKeep `TNR Doc` in English, :564 Language_Deu `TNR Beleg` under 1031) and
//! the field caption it stores and matches under 1031 (:561-562 Language_Deu `Betrag`). Entries: `table`, `field`. Every other reader of a caption
//! keeps `Session::caption` and `Session::field_caption_written`; they are not measured for these shapes.
use crate::Session;
use al_data::TableDef;

/// The CaptionML language code of the session language: the two the probe measured.
fn language_code(s: &Session) -> Option<&'static str> {
    match al_builtins::format::FormatCtx::language(s) {
        1033 => Some("ENU"),
        1031 => Some("DEU"),
        _ => None,
    }
}

/// The entry of `ml` for the session language, marked as served.
fn entry(s: &Session, ml: &str) -> Option<String> {
    let entry = crate::platform::objects::ml_entry(ml, language_code(s)?)
        .ok()
        .flatten()?;
    al_builtins::assumptions::assume(al_builtins::assumptions::Assumption::TablefilterNamePrefix);
    Some(entry)
}

/// The caption of table `t` when it declares a CaptionML and no Caption, no table extension sets a Caption over it and its
/// caption is not refused; `None` keeps `Session::caption`.
pub(crate) fn table(s: &Session, t: &TableDef) -> Option<String> {
    let o = &s.engine.program.objects[t.object as usize];
    let prop = |n: &str| {
        o.properties
            .iter()
            .find(|(k, _)| k.eq_ignore_ascii_case(n))
            .map(|(_, v)| v.as_str())
    };
    let ext_over_own = o.properties.iter().any(|(k, _)| k == al_ir::EXT_CAPTION_OVER_OWN);
    if ext_over_own || prop("Caption").is_some() || s.caption_refused(t.object as usize).is_some() {
        return None;
    }
    entry(s, prop("CaptionML")?)
}

/// The caption of field `pos` of `t` under GlobalLanguage 1031 when it declares a CaptionML and no Caption or CaptionClass, and
/// no translation file of the session language reaches its table; `None` keeps `Session::field_caption_written` (under 1033 that
/// already gives the ENU entry, record/crud/RcBInit.al Props_BlankZero_Option_Caption).
pub(crate) fn field(s: &Session, t: &TableDef, pos: usize) -> Option<String> {
    let declares = |k: &str| s.field_property(t, pos, k).is_some();
    let shape = al_builtins::format::FormatCtx::language(s) == 1031
        && !declares("Caption")
        && !declares("CaptionClass")
        && s.translated_read_refusal(t.object as usize, String::new).is_none();
    if !shape {
        return None;
    }
    entry(s, &s.field_property(t, pos, "CaptionML")?)
}
