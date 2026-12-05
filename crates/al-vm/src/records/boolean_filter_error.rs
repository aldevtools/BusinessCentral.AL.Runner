//! The error of a Boolean filter value the session language does not accept (al-runner issue 7195), and the Danish filter
//! texts (al-runner issue 8197, shape 3).
//!
//! the error of a Boolean filter word the session language rejects, and the Danish filter texts of
//! the measured shape (`danish_boolean_filter`, corpus:"LT GL Filter Language"/BoolFilter_Words_Danish1030, corpus:"LT GL Filter Language"/BoolFilter_Words_Norwegian1044, corpus:"LT GL Filter Language"/BoolFilter_Words_Swedish1053, corpus:"LT GL Filter Language"/BoolFilter_ForeignWords_Danish1030). Entry
//! points: `boolean_filter_error` (by the SetFilter arm of `records/op_inner.rs`),
//! `danish_boolean_filter` (by `records/measured_setfilter.rs`).

use super::*;

impl Session {
    /// A Boolean filter under GlobalLanguage 1030 in the measured shape whose whole text as written is `Ja` (the true rows), `Nej`
    /// (the false rows) or `Yes` (the Danish error) (corpus:"LT GL Filter Language"/BoolFilter_Words_Danish1030, corpus:"LT GL Filter Language"/BoolFilter_ForeignWords_Danish1030). `Ok(None)` for
    /// every other field, language and text: the parser reads them as on main.
    pub(super) fn danish_boolean_filter(
        &self,
        shape: &super::measured_setfilter::MeasuredSetFilter,
        t: &TableDef,
        pos: usize,
    ) -> Result<Option<FilterExpr>, Signal> {
        if !(matches!(t.fields[pos].ty, RtType::Boolean) && self.global_language() == 1030) {
            return Ok(None);
        }
        let Some(read) = al_builtins::filter_boolean_words::danish_filter_text(shape.text) else {
            return Ok(None);
        };
        match read {
            Some(b) => Ok(Some(FilterExpr::Eq(Value::Boolean(b)))),
            None => Err(self.boolean_filter_error(t, pos, shape.text, shape.text)),
        }
    }

    /// `SetFilter` on a Boolean field with `text`, of which `word` is not a word of the session language.
    ///
    /// English: corpus:"Probe Filter Text Bool Find"/SetFilter_BooleanField_UnknownWord_Throws (SetFilter_BooleanField_UnknownWord_Throws); a leading blank stays
    /// in the quoted filter (corpus:"LT SyT Evaluate"/BT_Evaluate_Boolean_LeadingBlank, BT_Evaluate_Boolean_LeadingBlank `filter [ Da]`); a
    /// trailing one is not pinned. German and French: the platform's words, the quotes and the table name differ
    /// (corpus:"LT WF3 Bool Filter"/WF3_Words_German WF3_Words_German, corpus:"LT WF3 Bool Filter"/WF3_Words_French WF3_Words_French, the French quotes hold
    /// no-break spaces). A blank around the word under another language is not pinned there.
    pub(crate) fn boolean_filter_error(&self, t: &TableDef, pos: usize, text: &str, word: &str) -> Signal {
        let language = al_builtins::format::FormatCtx::language(self);
        if text.ends_with(char::is_whitespace) || language != 1033 && text.trim() != text {
            return Signal::Unsupported(
                "the error of a Boolean filter with a blank around the word (its quoted filter is not pinned)".into(),
            );
        }
        let (field, table) = (self.field_caption(t, pos), self.caption(t));
        let message = match language {
            1031 => format!(
                "Der Filter '{text}' ist für das Feld '{field}' der Tabelle '{table}' nicht gültig. Der Wert „{word}“ kann nicht in Typ Boolean ausgewertet werden."
            ),
            // corpus:"LT GL Filter Language"/BoolFilter_ForeignWords_Danish1030, reached only from `danish_boolean_filter`.
            1030 => format!(
                "Filteret \"{text}\" er ikke gyldigt for feltet {field} i tabellen {table}. V\u{e6}rdien \"{word}\" kan ikke evalueres til typen Boolean."
            ),
            1036 => format!(
                "Le filtre «\u{a0}{text}\u{a0}» n'est pas valide pour le champ {field} de la table {table}. La valeur «\u{a0}{word}\u{a0}» ne peut pas être évaluée en type Boolean."
            ),
            _ => format!(
                "The filter \"{text}\" is not valid for the {field} field on the {table} table. The value \"{word}\" can't be evaluated into type Boolean."
            ),
        };
        Signal::Error(Box::new(AlError {
            message,
            code: "Filter:CSide".into(),
            call_stack: String::new(),
            ..Default::default()
        }))
    }
}
