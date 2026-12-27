//! The error of a Boolean filter value the session language does not accept (al-runner issue 7195), and the Danish, Norwegian and
//! Swedish filter texts of the measured shape (al-runner issues 8197 and 8199; corpus:"LT GL Filter Language"/BooleanWords,
//! corpus:"LT GL Filter Language"/BooleanForeignWords). Entry points: `boolean_filter_error` (by the SetFilter arm of
//! `records/op_inner.rs`), `measured_boolean_filter` (by `records/measured_setfilter.rs`),
//! `record_filter_text` (by the GetFilter arm of `recmeta.rs`).

use super::*;

impl Session {
    /// A Boolean filter under GlobalLanguage 1030, 1044 or 1053 in the measured shape, for the whole texts
    /// `filter_boolean_words::measured_filter_text` lists: the rows of the word's value, or the language's error. `Ok(None)` for
    /// every other field, language and text: the parser reads them as on main.
    pub(super) fn measured_boolean_filter(
        &self,
        shape: &super::measured_setfilter::MeasuredSetFilter,
        t: &TableDef,
        pos: usize,
    ) -> Result<Option<FilterExpr>, Signal> {
        use al_builtins::filter_boolean_words::{FilterText, measured_filter_text};
        let language = self.global_language();
        // In a report with another language or a region only the three Danish texts are read, as before.
        let danish = language == 1030 && matches!(shape.text, "Ja" | "Nej" | "Yes");
        if !matches!(t.fields[pos].ty, RtType::Boolean)
            || !(danish || al_builtins::format::global_language_in_force(self, language))
        {
            return Ok(None);
        }
        let eq = |b: &bool| FilterExpr::Eq(Value::Boolean(*b));
        match measured_filter_text(language, shape.text) {
            Some(FilterText::Values(values)) => Ok(Some(match values.as_slice() {
                [b] => eq(b),
                several => FilterExpr::Or(several.iter().map(eq).collect()),
            })),
            Some(FilterText::Rejected(word)) => Err(self.boolean_filter_error(t, pos, shape.text, word)),
            None => Ok(None),
        }
    }

    /// The text of `Record.GetFilter`.
    pub(crate) fn record_filter_text(&self, rec: &Rc<RefCell<RecordState>>, pos: usize) -> Result<String, Signal> {
        match self.measured_boolean_filter_text(rec, pos) {
            Some(text) => Ok(text),
            None => self.field_filter_text(rec, pos),
        }
    }

    /// `Record.GetFilter` of a Boolean field whose filter holds false, under 1044 and 1053, in the shape measured: the only filter
    /// of the field, set under the language in force, on a record that is not temporary, in filter group 0, in no report with another
    /// language or a format region; false alone
    /// (corpus:"LT GL Filter Language"/BooleanRoundTrip by SetRange, corpus:"LT GL Filter Language"/BooleanWords by SetFilter), and
    /// `Ja|Nej` under 1053 (corpus:"LT GL Filter Language"/BoolFilter_Words_Swedish1053), also from `%1|%2`, which GetFilter reads
    /// back as the two words (corpus:"LT ECR Enum Readers"/ECR_FilterTexts_2067). `None` keeps `field_filter_text`, which
    /// refuses a false under these languages.
    fn measured_boolean_filter_text(&self, rec: &Rc<RefCell<RecordState>>, pos: usize) -> Option<String> {
        let language = self.global_language();
        let r = rec.borrow();
        if r.temporary || r.filter_group != 0 || !al_builtins::format::global_language_in_force(self, language) {
            return None;
        }
        let mut own = r.filters.iter().filter(|f| f.field == pos);
        let (Some(f), None) = (own.next(), own.next()) else {
            return None;
        };
        if f.lang != language || f.group != 0 {
            return None;
        }
        let word = |b| al_builtins::format::boolean_call_text(b, 0, 0, self)?.ok();
        match &f.expr {
            FilterExpr::Eq(Value::Boolean(false))
            | FilterExpr::Range(Some(Value::Boolean(false)), Some(Value::Boolean(false))) => word(false),
            FilterExpr::Or(sides) if language == 1053 => match sides.as_slice() {
                [
                    FilterExpr::Eq(Value::Boolean(true)),
                    FilterExpr::Eq(Value::Boolean(false)),
                ] => Some(format!("{}|{}", word(true)?, word(false)?)),
                _ => None,
            },
            _ => None,
        }
    }

    /// `SetFilter` on a Boolean field with `text`, of which `word` is not a word of the session language.
    ///
    /// English: corpus:"Probe Filter Text Bool Find"/SetFilter_BooleanField_UnknownWord_Throws (SetFilter_BooleanField_UnknownWord_Throws); a leading blank stays
    /// in the quoted filter (corpus:"LT SyT Evaluate"/BT_Evaluate_Boolean_LeadingBlank, BT_Evaluate_Boolean_LeadingBlank `filter [ Da]`); a
    /// trailing one is not pinned. German and French: the platform's words, the quotes and the table name differ
    /// (corpus:"LT WF3 Bool Filter"/WF3_Words_German, corpus:"LT WF3 Bool Filter"/WF3_Words_French, the French quotes hold
    /// no-break spaces). A blank around the word under another language is not pinned there.
    pub(crate) fn boolean_filter_error(&self, t: &TableDef, pos: usize, text: &str, word: &str) -> Signal {
        let language = al_builtins::format::FormatCtx::language(self);
        if text.ends_with(char::is_whitespace) || language != 1033 && text.trim() != text {
            return Signal::Unsupported(
                "the error of a Boolean filter with a blank around the word (its quoted filter is not pinned)".into(),
            );
        }
        let (field, table) = (self.field_caption(t, pos), self.caption(t));
        let in_force = al_builtins::format::global_language_in_force(self, self.global_language());
        let message = match language {
            1031 => format!(
                "Der Filter '{text}' ist für das Feld '{field}' der Tabelle '{table}' nicht gültig. Der Wert „{word}“ kann nicht in Typ Boolean ausgewertet werden."
            ),
            // corpus:"LT GL Filter Language"/BoolFilter_ForeignWords_Danish1030, corpus:"LT GL Filter Language"/BoolFilter_Words_Norwegian1044,
            // corpus:"LT GL Filter Language"/BoolFilter_ForeignWords_Swedish1053: only from `measured_boolean_filter`. A report that
            // sets one of these languages under another GlobalLanguage is not measured and keeps the English text of 1044 and 1053.
            1044 if in_force => format!(
                "Filteret {text} er ikke gyldig for feltet {field} i tabellen {table}. Verdien {word} kan ikke evalueres til typen Boolean."
            ),
            1053 if in_force => format!(
                "Filtret {text} \u{e4}r inte giltigt f\u{f6}r f\u{e4}ltet {field} i tabellen {table}. Det g\u{e5}r inte att utv\u{e4}rdera v\u{e4}rdet {word} till typen Boolean."
            ),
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
