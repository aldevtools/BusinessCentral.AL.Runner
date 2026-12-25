//! The captions and the field order `Evaluate` into a TableFilter reads (corpus PR 1890, format-evaluate/tablefilter-neutral/
//! TableFilterNameResolve.al and TableFilterNameResolveR1.al). From a CaptionML in the language captions are shown in
//! (`FormatCtx::language`: the report language inside a report, else GlobalLanguage; R1.al:930-1590 Report_*), under the
//! assumption tablefilter-name-forms: the table caption its FieldNotFound error names (:461 NoMatch_FieldAndKeep `TNR Doc` in
//! English, :564 Language_Deu `TNR Beleg` under 1031) and the field caption it stores and matches under 1031 (:561-562
//! Language_Deu `Betrag`). A field with a CaptionClass is stored by its Caption, else its name (R1.al:574 CaptionClass_Prefix).
//! Entries: `table`, `field`, `order`. Every other reader of a caption keeps `Session::caption` and
//! `Session::field_caption_written`; they are not measured for these shapes (al-runner issue 10229).
use crate::Session;
use crate::recmeta::WrittenCaption;
use al_builtins::assumptions::Assumption;
use al_builtins::native::Signal;
use al_data::TableDef;

/// The CaptionML language code of the session language: the two the probe measured.
fn language_code(s: &Session) -> Option<&'static str> {
    match al_builtins::format::FormatCtx::language(s) {
        1033 => Some("ENU"),
        1031 => Some("DEU"),
        _ => None,
    }
}

/// The entry of `ml` for the session language.
fn entry(s: &Session, ml: &str) -> Option<String> {
    crate::platform::objects::ml_entry(ml, language_code(s)?).ok().flatten()
}

/// The caption of table `t` when it declares a CaptionML and no Caption, no table extension sets a Caption over it and its
/// caption is not refused; `None` keeps `Session::caption`. The caller marks tablefilter-name-forms when a text shows it.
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

/// The caption of field `pos` of `t`, with the assumption it is served under (marked by the caller when the field is found):
/// - under language 1031, a field that declares a CaptionML and no Caption or CaptionClass, with no translation file of the
///   session language reaching its table: its DEU entry (tablefilter-name-forms; under 1033 `Session::field_caption_written`
///   already gives the ENU entry, corpus:"LT RcB Init" Props_BlankZero_Option_Caption);
/// - a field whose CaptionClass the runner reads as a text and that declares no CaptionML: its Caption, else its name, never
///   the CaptionClass text (R1.al:574 CaptionClass_Prefix `pre`, `four_name`, `class_text`; tablefilter-name-forms);
/// - else `Session::field_caption_written`.
pub(crate) fn field(s: &Session, t: &TableDef, pos: usize) -> (Result<WrittenCaption, Signal>, Option<Assumption>) {
    let declares = |k: &str| s.field_property(t, pos, k).is_some();
    let deu = al_builtins::format::FormatCtx::language(s) == 1031
        && !declares("Caption")
        && !declares("CaptionClass")
        && s.translated_read_refusal(t.object as usize, String::new).is_none();
    if let Some(c) = deu.then(|| entry(s, &s.field_property(t, pos, "CaptionML")?)).flatten() {
        if (s.engine.program.objects[t.object as usize].table.as_ref())
            .and_then(|table| table.fields.get(pos))
            .is_some_and(|f| f.caption_merge.assumed())
        {
            al_builtins::assumptions::assume(Assumption::FieldCaptionMl);
        }
        return (Ok(WrittenCaption::Text(c)), Some(Assumption::TablefilterNameForms));
    }
    let written = s.field_caption_written(t, pos, false);
    if declares("CaptionClass") && !declares("CaptionML") && matches!(written, Ok(WrittenCaption::Text(_))) {
        return (
            Ok(WrittenCaption::Text(s.field_caption(t, pos))),
            Some(Assumption::TablefilterNameForms),
        );
    }
    (written, None)
}

/// Where a name or caption prefix puts field `pos` of `t` (R1.al:689 FieldKinds_Prefix, :609 TableExtension_FieldOrder, :781
/// DeclarationOrder_TablesAndFields): its class (0 normal and Blob, 1 FlowFilter, 2 FlowField), its table extension (0 the
/// table itself, then each extension in the order its fields follow), its position in the declared fields.
pub(crate) fn order(s: &Session, t: &TableDef, pos: usize) -> (u8, u32, u32) {
    let class = match s.field_property(t, pos, "FieldClass") {
        Some(c) if c.eq_ignore_ascii_case("FlowFilter") => 1,
        Some(c) if c.eq_ignore_ascii_case("FlowField") => 2,
        _ => 0,
    };
    let declared = |f: &al_ir::Field| f.declared_in.filter(|&o| o != t.object);
    let fields = s.engine.program.objects[t.object as usize]
        .table
        .as_ref()
        .map_or(&[][..], |table| &table.fields[..]);
    let extension = fields.get(pos).and_then(declared).map_or(0, |own| {
        let mut seen: Vec<u32> = Vec::new();
        for o in fields.iter().filter_map(declared) {
            if !seen.contains(&o) {
                seen.push(o);
            }
        }
        seen.iter().position(|&o| o == own).map_or(0, |i| i as u32 + 1)
    });
    (class, extension, pos as u32)
}
