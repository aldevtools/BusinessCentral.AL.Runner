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
        } else if !(self.get_miss_measured(t, by_key, rec) && self.opens_company_in_english())
            && let Err(refused) = self.note_english_record_error()
        {
            return refused;
        }
        Signal::Error(e)
    }

    /// An OnAfterLogin or OnCompanyOpenCompleted subscriber of a started session whose starter's language is 1033: BC's
    /// sentence is English too, also after an earlier subscriber set `GlobalLanguage(1030)`
    /// (corpus-pr2924:"LT SHV Tests"/StartedSession_SETOPEN_LOGIN,
    /// corpus-pr2924:"LT SHV Tests"/StartedSession_SETOPEN_COMPL), so it is no known wrong value.
    fn opens_company_in_english(&self) -> bool {
        self.background_session
            && self.opening_company
            && self.started_open.at_login_event
            && self.get_miss_language() == Some(1033)
    }

    /// Table `t` and its field `pos` are shown by their names only: neither declares a caption property, a caption class or
    /// a caption equal to the name, nor does a table extension for them, and no translation file of the language can hold one.
    fn without_any_caption(&self, t: &TableDef, pos: usize) -> bool {
        let program = &self.engine.program;
        let of_caption = |k: &str| k.to_ascii_lowercase().contains("caption");
        let table = &program.objects[t.object as usize];
        let field = table.table.as_ref().and_then(|s| s.fields.get(pos));
        let extended = (crate::table_facts::extensions_of(program, t.object as usize).iter())
            .flat_map(|&ext| &program.objects[ext].modified_fields)
            .any(|(name, set)| name.eq_ignore_ascii_case(&t.fields[pos].name) && set.iter().any(|p| of_caption(p)));
        !table.properties.iter().any(|(k, _)| of_caption(k))
            && field.is_some_and(|f| !f.properties.iter().any(|(k, _)| of_caption(k)))
            && !extended
            && !self.error_caption_refused(t.object as usize)
    }

    /// `GetLastErrorText(true)` reads the error of a `Get` that [`Self::word_get_miss`] worded: this reader is not measured
    /// and keeps the English text, a known wrong value.
    pub(crate) fn note_redacted_get_miss(&self, e: &AlError) -> Result<(), Signal> {
        match e.text_hits.has(Assumption::RecordGetMissLanguage) {
            true => {
                self.known_wrong_read("GetLastErrorText(true) gave a record error in English under another language")
            }
            false => Ok(()),
        }
    }

    /// A stored table of the session's company whose key is one Code field, neither with a caption of any kind, by a key
    /// value, outside a report and a page background task.
    fn get_miss_measured(&self, t: &TableDef, by_key: Option<&[Value]>, rec: &RecordState) -> bool {
        let [key] = t.keys[0][..] else {
            return false;
        };
        !rec.temporary
            && rec.company.is_none()
            && matches!(by_key, Some([Value::Text(_) | Value::Code(_)]))
            && matches!(t.fields[key].ty, RtType::Code(_))
            && self.without_any_caption(t, key)
            && self.report.curr_report_language.is_none()
            && self.report.run_language.is_none()
            && self.pages.bg_worker.is_none()
    }

    /// The sentence in the language of the session, where the shape ([`Self::get_miss_measured`]) and the language are measured.
    fn get_miss_text(
        &self,
        t: &TableDef,
        by_key: Option<&[Value]>,
        row: &[Value],
        rec: &RecordState,
    ) -> Option<String> {
        if !self.get_miss_measured(t, by_key, rec) {
            return None;
        }
        let ident = self.identification_text(t, row, &t.keys[0]).ok()?;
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
