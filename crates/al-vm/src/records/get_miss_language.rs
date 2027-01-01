//! The language of the error a `Record.Get` without a row raises: BC words the whole sentence in the session's
//! `GlobalLanguage`. Two languages are measured, 1031 and 1030; every other language and shape keeps the English text of
//! `Session::fail` (assumption `record-get-miss-language`). A record error that stays English under another language is a
//! known wrong value ([`Session::note_english_record_error`]).

use al_builtins::assumptions::Assumption;
use al_builtins::native::{AlError, Signal};
use al_builtins::value::{RecordState, RtType, Value};
use al_data::TableDef;

use crate::Session;

impl Session {
    /// The error `e` of a `Get` without a row, in the language of the session where that is measured, else the English one.
    /// `by_key`: the arguments, `None` for a RecordId.
    pub(crate) fn word_get_miss(
        &self,
        mut e: Box<AlError>,
        t: &TableDef,
        by_key: Option<&[Value]>,
        row: &[Value],
        rec: &RecordState,
    ) -> Signal {
        if let Some(message) = self.get_miss_text(t, by_key, row, rec) {
            e.message = message;
            // Only a reader of the text relies on it: the raise and the code are main's.
            e.text_hits = e.text_hits.with(Assumption::RecordGetMissLanguage);
        } else if let Err(refused) = self.note_english_record_error() {
            return refused;
        }
        Signal::Error(e)
    }

    /// The sentence in the language of the session: for a stored table of the session's company whose key is one Code field,
    /// neither with a caption of its own, by a key value, outside a report and a page background task.
    fn get_miss_text(
        &self,
        t: &TableDef,
        by_key: Option<&[Value]>,
        row: &[Value],
        rec: &RecordState,
    ) -> Option<String> {
        let [key] = t.keys[0][..] else {
            return None;
        };
        let measured = !rec.temporary
            && rec.company.is_none()
            && matches!(by_key, Some([Value::Text(_) | Value::Code(_)]))
            && matches!(t.fields[key].ty, RtType::Code(_))
            && self.caption(t) == t.name
            && self.field_caption(t, key) == t.fields[key].name
            && self.report.curr_report_language.is_none()
            && self.report.run_language.is_none()
            && self.pages.bg_worker.is_none();
        if !measured {
            return None;
        }
        let ident = self.identification_text(t, row).ok()?;
        match self.get_miss_language() {
            // corpus-pr2924:"LT SHV Tests"/StartedSession_VAR_TEST, corpus-pr2924:"LT SHV Tests"/StartedSession_VAR_RUN
            Some(1031) => Some(format!(
                "'{}' ist nicht vorhanden. Identifizierende Felder und Werte: {ident}",
                t.name
            )),
            // corpus-pr2924:"LT SHV Tests"/StartedSession_SETOPEN_RUN, corpus-pr2924:"LT SHV Tests"/StartedSession_NESTVAR_RUN2
            Some(1030) => Some(format!("{} findes ikke. Id-felter og -værdier: {ident}", t.name)),
            _ => None,
        }
    }

    /// The running code gets a record error in English. Under another session language BC's sentence is in that language
    /// (corpus-pr2924:"LT SHV Tests"/StartedSession_VARCOMP_TEST, issue 11772).
    pub(crate) fn note_english_record_error(&self) -> Result<(), Signal> {
        match self.global_language() {
            1033 => Ok(()),
            _ => self.known_wrong_read("a record error was built in English under another language"),
        }
    }
}
