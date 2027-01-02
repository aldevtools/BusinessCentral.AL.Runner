//! The English Filter:CSide error of a filter text `Record.SetFilter` rejects: one sentence that names the filter, the field and the
//! table, then the reason; and the German sentence of a Date filter text.
//!
//! The English Filter:CSide sentence of a filter text SetFilter rejects (filter, field, table,
//! reason), the German date-format error, and the date-format error of the other pinned languages
//! (corpus:"LT GL Filter Language"). Entry points: `filter_error` (by the SetFilter arm of
//! `records/op_inner.rs` and `setfilter_empty_or_side`), `german_date_filter_error`,
//! `date_filter_error_in_language` (by `records/measured_setfilter.rs`).

use super::*;
use al_builtins::assumptions::{Assumption, assume};

/// The reason of a date no Date filter reads, `bad` the failing value (corpus:"LT P81 Date Filters"/SetFilter_Date_InvalidTexts).
pub(crate) fn date_format_reason(bad: &str) -> String {
    format!(
        "The format of the Date '{bad}' does not match your device's date settings.\\\\Make sure that the day, month, and year are in the correct order and use the correct separator (such as - or /). Alternatively, you can always use the format 'yyyy-mm-dd'."
    )
}

impl Session {
    /// `The filter "<shown>" is not valid for the <field> field on the <table> table. <reason>` with code Filter:CSide (the
    /// reasons and their pins are at the callers in `op_inner.rs` and `setfilter_empty_or_side.rs`).
    pub(crate) fn filter_error(&self, t: &TableDef, pos: usize, shown: &str, reason: &str) -> Signal {
        self.filter_error_naming(t, &self.field_caption(t, pos), shown, reason)
    }

    /// `filter_error` with the name `field` for the field.
    pub(super) fn filter_error_naming(&self, t: &TableDef, field: &str, shown: &str, reason: &str) -> Signal {
        Signal::Error(Box::new(AlError {
            message: format!(
                "The filter \"{shown}\" is not valid for the {field} field on the {} table. {reason}",
                self.caption(t)
            ),
            code: "Filter:CSide".into(),
            call_stack: String::new(),
            ..Default::default()
        }))
    }

    /// The Filter:CSide error of a filter text whose value `value` is no member of an Option or Enum field that shows `options`,
    /// in the session language: 1033 (corpus:"LT GL Filter NonMember"/Enum_NonMember_English1033), 1030
    /// (corpus:"LT GL Filter NonMember"/Enum_NonMember_Danish1030) and 2067 (corpus:"LT ECR Enum Readers"/ECR_FilterWordsStatus_2067).
    /// `None` for every other language (not pinned).
    pub(super) fn not_an_option_error(
        &self,
        t: &TableDef,
        pos: usize,
        shown: &str,
        value: &str,
        options: &[String],
    ) -> Option<Signal> {
        let options = options.join(",");
        let (field, table) = (self.field_caption(t, pos), self.caption(t));
        let message = match self.global_language() {
            1033 => {
                let reason = format!("'{value}' is not an option. The existing options are: {options}");
                return Some(self.filter_error(t, pos, shown, &reason));
            }
            1030 => format!(
                "Filteret \"{shown}\" er ikke gyldigt for feltet {field} i tabellen {table}. '{value}' er ikke en indstilling. De tilg\u{e6}ngelige indstillinger er: {options}"
            ),
            2067 => format!(
                "Het filter \"{shown}\" is niet geldig voor het veld {field} in de tabel {table}. '{value}' is geen optie. De bestaande opties zijn: {options}"
            ),
            _ => return None,
        };
        Some(Signal::Error(Box::new(AlError {
            message,
            code: "Filter:CSide".into(),
            call_stack: String::new(),
            ..Default::default()
        })))
    }

    /// The German error of a date no Date filter reads, `bad` the failing value (corpus:"LT P143 DePlain"/P143_DePlain,
    /// _DeRanges.al, _DeFormulas.al).
    pub(crate) fn german_date_filter_error(&self, t: &TableDef, pos: usize, shown: &str, bad: &str) -> Signal {
        Signal::Error(Box::new(AlError {
            message: format!(
                "Der Filter '{shown}' ist für das Feld '{}' der Tabelle '{}' nicht gültig. Das Format Date „{bad}“ stimmt nicht mit den Datumseinstellungen Ihres Geräts überein.\\\\Stellen Sie sicher, dass Tag, Monat und Jahr die richtige Reihenfolge aufweisen und das richtige Trennzeichen verwendet wird (z. b. - oder /). Alternativ können Sie das Format „jjjj-mm-tt“ verwenden.",
                self.field_caption(t, pos),
                self.caption(t)
            ),
            code: "Filter:CSide".into(),
            call_stack: String::new(),
            ..Default::default()
        }))
    }

    /// The date-format error of a Date filter whose whole text `value` no Date filter reads under the session language, for the
    /// closing-date text of another language's letter (`closing_letter_date_filter`, its caller and shape). 1031: the pinned German
    /// text. 1030, 1036, 1044, 1053: the language's text (corpus:"LT GL Filter Language"/DateFilter_ClosingLetters_Danish1030 for 1030, corpus:"LT GL Filter Language"/DateFilter_ClosingLetters_French1036
    /// for 1036, corpus:"LT GL Filter Language"/DateFilter_ClosingLetters_Norwegian1044 for 1044, corpus:"LT GL Filter Language"/DateFilter_ClosingLetters_Swedish1053 for 1053), which quotes the filter as written. Every other language refuses.
    pub(crate) fn date_filter_error_in_language(&self, t: &TableDef, pos: usize, value: &str) -> Signal {
        if self.global_language() == 1031 {
            return self.german_date_filter_error(t, pos, value, value);
        }
        let (shown, bad) = (value, value); // the filter as written is the one value
        let (field, table) = (self.field_caption(t, pos), self.caption(t));
        let message = match self.global_language() {
            1030 => format!(
                "Filteret \"{shown}\" er ikke gyldigt for feltet {field} i tabellen {table}. Formatet for Date '{bad}' stemmer ikke overens med enhedens datoindstillinger.\\\\Kontroller, at dagen, måneden og året er i den rigtige rækkefølge, og brug den korrekte separator (f.eks. - eller /). Du kan også altid bruge formatet 'åååå-mm-dd'."
            ),
            1036 => format!(
                "Le filtre \u{ab}\u{a0}{shown}\u{a0}\u{bb} n'est pas valide pour le champ {field} de la table {table}. Le format de Date \u{ab}\u{a0}{bad}\u{a0}\u{bb} ne correspond pas aux paramètres de date de votre appareil.\\\\Assurez-vous que le jour, le mois et l'année sont dans le bon ordre et utilisez le séparateur correct (par exemple, - ou /). Sinon, vous pouvez également utiliser le format \u{ab}\u{a0}aaaa-mm-jj\u{a0}\u{bb}."
            ),
            1044 => format!(
                "Filteret {shown} er ikke gyldig for feltet {field} i tabellen {table}. Formatet på Date {bad} samsvarer ikke med enhetens datoinnstillinger.\\\\Kontroller at dagen, måneden og året er i riktig rekkefølge, og at du bruker riktig skilletegn (for eksempel - eller /). Alternativt kan du alltids bruke formatet åååå-mm-dd."
            ),
            1053 => format!(
                "Filtret {shown} är inte giltigt för fältet {field} i tabellen {table}. Formatet på Date \"{bad}\" stämmer inte överens med enhetens datuminställningar.\\\\Kontrollera att dag, månad och år är i rätt ordning och har rätt avgränsare (som \u{2013} eller /). Alternativt kan du alltid använda formatet \"åååå\u{2013}mm\u{2013}dd\"."
            ),
            lang => {
                return Signal::unsupported(format!(
                    "SetFilter: the Date filter error for `{shown}` under GlobalLanguage {lang} (not measured)"
                ));
            }
        };
        Signal::Error(Box::new(AlError {
            message,
            code: "Filter:CSide".into(),
            call_stack: String::new(),
            ..Default::default()
        }))
    }

    /// The error of a filter text that Record.SetFilter and FieldRef.SetFilter reject before the parser reads it, in an English
    /// session: a Text field's whole texts of `al_builtins::filter::set_filter_text_error`
    /// (corpus:"LT RcA SetFilter"/SetFilter_Text_Invalid), a text with `(` on an Enum or Option field
    /// (`filter_member_text::member_text_error`; Record.SetFilter without placeholder arguments only), and a lone range
    /// (`lone_range_filter.rs`; `args` there) on `rec`. `from`: the call is Record.SetFilter, it is FieldRef.SetFilter.
    /// A login's SetFilter is noted here: the text can name an enum value (`login_routines.rs`).
    pub(crate) fn check_set_filter_text(
        &self,
        t: &TableDef,
        pos: usize,
        rec: &Rec,
        text: &str,
        from: (bool, bool),
        args: &[Value],
    ) -> Result<(), Signal> {
        use al_builtins::filter::{FILTER_SYNTAX, set_filter_text_error};
        self.note_login_field(t, pos);
        let (record, fieldref) = from;
        let ty = &t.fields[pos].ty;
        let english = self.global_language() == 1033;
        if let Some(reason) = set_filter_text_error(text, ty).filter(|_| english) {
            return Err(self.filter_error(t, pos, text, reason));
        }
        let is_caption = |term: &str| matches!(self.members_of_field(t, pos), Ok(Some((_, m))) if m.iter().any(|(_, _, c)| c == term));
        if record
            && english
            && args.len() == 2
            && let Some(error) = al_builtins::filter_member_text::member_text_error(text, ty, is_caption)
        {
            assume(Assumption::FilterTextMemberCaption);
            return Err(self.filter_error(t, pos, text, error.trim_start_matches(FILTER_SYNTAX)));
        }
        self.lone_range_error(record || fieldref, rec.borrow().filter_group, t, pos, args)
            .map_or(Ok(()), Err)
    }
}
