//! The caption of a table and the error text that names it: `caption`, `source_caption`, `caption_checked`,
//! `caption_refused`, `relation_error_caption`, `get_record_id_key`, `get_other_tables_record_id` and
//! `record_id_of_other_table`, moved out of `records.rs`.

use super::*;
use crate::translations::CaptionReader;

impl Session {
    /// The table's caption for an error text. Where the caption is refused (`al_ir::CAPTION_REFUSED`) the text holds the
    /// unpinned-error mark, so a read of the error's text or code refuses (`al_builtins::native::text_unpinned`).
    pub(crate) fn caption(&self, t: &TableDef) -> String {
        if self.error_caption_refused(t.object as usize) {
            return al_builtins::native::UNPINNED_ERROR.to_string();
        }
        self.source_caption(t)
    }

    /// Whether an error text cannot name table `object`: any file of the language in force refuses, also one without a unit
    /// for the caption. BC words the whole error text in the language and names fields by their units (BC 28.5 under 1031,
    /// corpus PR 2733); the runtime has neither.
    pub(crate) fn error_caption_refused(&self, object: usize) -> bool {
        self.caption_refusal_by(object, false, false).is_some()
    }

    /// The source caption of a read that is no error text: per text ([`Self::caption_refused`]).
    pub(crate) fn read_caption(&self, t: &TableDef) -> String {
        if self.caption_refused(t.object as usize).is_some() {
            return al_builtins::native::UNPINNED_ERROR.to_string();
        }
        self.source_caption(t)
    }

    /// The table's caption as its source declares it: a tableextension's Caption over its own, its Caption, or its name.
    pub(crate) fn source_caption(&self, t: &TableDef) -> String {
        let o = &self.engine.program.objects[t.object as usize];
        if let Some((_, v)) = o.properties.iter().find(|(k, _)| k == al_ir::EXT_CAPTION_OVER_OWN) {
            return v.trim().trim_matches('\'').to_string();
        }
        o.properties
            .iter()
            .find(|(k, _)| k.eq_ignore_ascii_case("Caption"))
            .map(|(_, v)| v.trim().trim_matches('\'').to_string())
            .unwrap_or_else(|| t.name.clone())
    }

    /// The table's caption where the file of the language in force gives none: under 1031 the en-US unit, else the source.
    pub(crate) fn caption_without_unit(&self, t: &TableDef) -> String {
        let o = &self.engine.program.objects[t.object as usize];
        let ext_over_own = o.properties.iter().any(|(k, _)| k == al_ir::EXT_CAPTION_OVER_OWN);
        (!ext_over_own)
            .then(|| self.object_caption_without_unit(o))
            .flatten()
            .unwrap_or_else(|| self.source_caption(t))
    }

    /// The related table's caption in the TableRelation error of a Validate: [`Self::caption`]. A tableextension's Caption
    /// over the table's own names the table by the extension's source caption (al-runner issue 5955; corpus writer Y5,
    /// branch al-runtime-rs-staging-y5, corpus:"LT Y5 MC Caption Tests", codeunit 90986, source captions only).
    pub(crate) fn relation_error_caption(&self, t: &TableDef) -> String {
        self.caption(t)
    }

    /// The caption a read of it gives (`Format(RecordId, 0, 1)` reads `Self::record_id_caption`): refused where a
    /// tableextension sets it over another caption (`al_ir::CAPTION_REFUSED`). `reader` decides whether the own-app
    /// extension shape is served (the readers a probe measured) or keeps the step 1 refusal.
    pub(crate) fn caption_checked(&self, t: &TableDef, reader: CaptionReader) -> Result<String, Signal> {
        let Some(why) = self.caption_refused(t.object as usize) else {
            return Ok(self.caption_without_unit(t));
        };
        // A caption a translation file of its app gives in the language in force (ADR-053 step 2), also when only the
        // table's own app extends it without a Caption.
        match self.table_caption_translation(
            t.object as usize,
            why,
            reader.serves_extensions(),
            reader.serves_extensions(),
        ) {
            Ok(Some((text, assumption))) => {
                if let Some(assumption) = assumption {
                    al_builtins::assumptions::assume(assumption);
                }
                Ok(text)
            }
            Ok(None) => Ok(self.caption_without_unit(t)),
            Err(why) => Err(Signal::unsupported(why)),
        }
    }

    /// The key values of `Get(RecordId)` on table `t` (`args`), or the answer of `Get` when the RecordId names no row of `t`;
    /// `Continue(None)` when `args` is no RecordId. `Get(RecordId)`: the row the RecordId names, as RecordRef.Get(RecordId)
    /// does (corpus:"Test RecordRef Keys"/RecordRef_Get_ByPrimaryKey_FindsRecord). The Record form is pinned for a row that exists
    /// (corpus:"Test SetAutoCalcFields On Get"/SetAutoCalcFields_ThenGetByRecordId_Calculates; Base Application's Item Category Management does
    /// `ItemCategory.Get(RecId)`).
    pub(crate) fn get_record_id_key(
        &mut self,
        t: &TableDef,
        args: &[Value],
    ) -> std::ops::ControlFlow<Result<Value, Signal>, Option<Vec<Value>>> {
        use al_builtins::value::LibraryValue as L;
        use std::ops::ControlFlow::{Break, Continue};
        let [Value::Library(_, l)] = args else {
            return Continue(None);
        };
        match &*l.borrow() {
            L::RecordId { table, key, .. } if *table == t.object => Continue(Some(key.clone())),
            L::RecordId { table, .. } => Break(self.get_other_tables_record_id(t, *table as usize)),
            // A RecordId of a table number no table has names no row of `t`: with the result used false with no last error, as
            // a statement the error of a RecordId of another table with the empty name for the missing table
            // (format-evaluate/EvaluateRecordIdTableNumberReaders.al:137-138, corpus PR 1863; assumption
            // `evaluate-record-id-unknown-table-number`).
            L::RecordIdNoTable(_) => {
                al_builtins::assumptions::assume(
                    al_builtins::assumptions::Assumption::EvaluateRecordIdUnknownTableNumber,
                );
                if self.ret_used {
                    return Break(Ok(Value::Boolean(false)));
                }
                Break(Err(match self.caption_checked(t, CaptionReader::Other) {
                    Ok(own) => record_id_of_other_table("", &own),
                    Err(e) => e,
                }))
            }
            // An empty RecordId finds no row: false, no error (record/lt-record-conversion-assumptions/
            // corpus:"LT P98 GetRecordId": P98_Get_RecordId_Empty). With the result unused the outcome is not pinned.
            L::Empty if self.ret_used => Break(Ok(Value::Boolean(false))),
            _ => Continue(None),
        }
    }

    /// `Get` with the RecordId of table `other` (corpus:"LT P98 GetRecordId"/P98_Get_RecordId_OtherTable, corpus:"LT P98 GetRecordId"/P98_Get_RecordId_OtherTable_ResultUsed, al-runner
    /// issue 5795): with the result used it answers false and raises nothing (P98_Get_RecordId_OtherTable_ResultUsed) and
    /// sets no last error: after ClearLastError both texts stay empty, an earlier error stays the last one
    /// (corpus:"LT Y8 Get RecordId Caption"/Y8_Get_OtherTable_Used_LastError). Unused, also in a TryFunction, it raises the error below with code `DB:Ok`
    /// (P98_Get_RecordId_OtherTable), naming both tables by their captions (corpus:"LT Y8 Get RecordId Caption"/Y8_Get_OtherTable_Unused_WithCaptions).
    fn get_other_tables_record_id(&mut self, t: &TableDef, other: usize) -> Result<Value, Signal> {
        if self.ret_used {
            return Ok(Value::Boolean(false));
        }
        let Some(o) = self.engine.tables.get(other).cloned().flatten() else {
            return unsupported("Get of a RecordId of a table that was not compiled");
        };
        let other = self.caption_checked(&o, CaptionReader::Other)?;
        Err(record_id_of_other_table(
            &other,
            &self.caption_checked(t, CaptionReader::Other)?,
        ))
    }

    pub(crate) fn caption_refused(&self, object: usize) -> Option<String> {
        self.caption_refusal(object, false)
    }

    /// [`Self::caption_refused`]; `ml_entry_read`: the reader takes the CaptionML entry of the session language itself, so a
    /// CaptionML without a unit is served like a Caption without one (`table_filter_captions::table`).
    pub(crate) fn caption_refusal(&self, object: usize, ml_entry_read: bool) -> Option<String> {
        self.caption_refusal_by(object, ml_entry_read, true)
    }

    fn caption_refusal_by(&self, object: usize, ml_entry_read: bool, by_text: bool) -> Option<String> {
        let o = &self.engine.program.objects[object];
        // One tableextension that sets a Caption over the table's own: every text that names the table, TableCaption and
        // RecordRef.Caption give the extension's Caption (al-runner issues 5955 and 6378; corpus writer Y5, branch
        // al-runtime-rs-staging-y5, corpus:"LT Y5 MC Caption Tests", codeunit 90986, measured on Base
        // Application's Machine Center). AllObjWithCaption of such a table is not measured and stays refused there.
        let ext_over_own = o.properties.iter().any(|(k, _)| k == al_ir::EXT_CAPTION_OVER_OWN);
        if !ext_over_own && let Some((_, v)) = o.properties.iter().find(|(k, _)| k == al_ir::CAPTION_REFUSED) {
            return Some(v.clone());
        }
        // A declared caption a translation file of its app could change in the language in force (ADR-053 step 1).
        if al_builtins::format::FormatCtx::language(self) == 1033 {
            return None;
        }
        let captioned = o
            .properties
            .iter()
            .any(|(k, _)| k.eq_ignore_ascii_case("Caption") || k.eq_ignore_ascii_case("CaptionML"));
        if !captioned {
            return None;
        }
        let what = || format!("the caption of {} {}", o.kind.label(), o.name);
        // Any other reader of a CaptionML keeps the per-file refusal: the plain read is its ENU entry.
        let ml = !ml_entry_read && crate::translations::has_property(&o.properties, "CaptionML");
        let part = al_ir::xliff_part("Property", "Caption");
        // An extended object keeps the per-file refusal too: [`Self::table_caption_translation`] serves what is measured of it.
        let per_text = by_text && !ml && !self.extended(object);
        self.translated_text_refusal(object, per_text.then_some(part.as_str()), what)
    }
}

/// The error of `Get` with the RecordId of the table captioned `other` on a record of the table captioned `own`
/// (record/crud/GetRecordId.al:123-164, Y8GetRecordIdCaption.al:48-63).
fn record_id_of_other_table(other: &str, own: &str) -> Signal {
    Signal::Error(Box::new(AlError {
        message: format!("A RecordID from table '{other}' cannot be used with a record from table '{own}'."),
        code: "DB:Ok".into(),
        ..Default::default()
    }))
}
