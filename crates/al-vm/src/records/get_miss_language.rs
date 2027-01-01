//! The language of the error a `Record.Get` without a row raises: BC words the whole sentence in the session's
//! `GlobalLanguage`. Two languages are measured, 1031 and 1030; every other language and shape keeps the English text of
//! `Session::fail` (assumption `record-get-miss-language`).

use al_builtins::assumptions::Assumption;
use al_builtins::native::AlError;
use al_builtins::value::{RtType, Value};
use al_data::TableDef;

use crate::Session;

impl Session {
    /// The error `e` of a `Get` without a row, in the language of the session where that is measured: a stored table
    /// whose key is one Code field, neither with a caption of its own, by a key value, outside a report and a page
    /// background task.
    /// `by_key`: the arguments, `None` for a RecordId.
    pub(crate) fn word_get_miss(
        &self,
        e: &mut AlError,
        t: &TableDef,
        by_key: Option<&[Value]>,
        row: &[Value],
        temporary: bool,
    ) {
        let [key] = t.keys[0][..] else {
            return;
        };
        let measured = !temporary
            && matches!(by_key, Some([Value::Text(_) | Value::Code(_)]))
            && matches!(t.fields[key].ty, RtType::Code(_))
            && self.caption(t) == t.name
            && self.field_caption(t, key) == t.fields[key].name
            && self.report.curr_report_language.is_none()
            && self.report.run_language.is_none()
            && self.pages.bg_worker.is_none();
        if !measured {
            return;
        }
        let Ok(ident) = self.identification(t, row) else {
            return;
        };
        e.message = match self.get_miss_language() {
            // corpus-pr2924:"LT SHV Tests"/StartedSession_VAR_TEST, corpus-pr2924:"LT SHV Tests"/StartedSession_VAR_RUN
            Some(1031) => format!(
                "'{}' ist nicht vorhanden. Identifizierende Felder und Werte: {ident}",
                t.name
            ),
            // corpus-pr2924:"LT SHV Tests"/StartedSession_SETOPEN_RUN, corpus-pr2924:"LT SHV Tests"/StartedSession_NESTVAR_RUN2
            Some(1030) => format!("{} findes ikke. Id-felter og -værdier: {ident}", t.name),
            _ => return,
        };
        // Only a reader of the text relies on it: the raise and the code are main's.
        e.text_hits = e.text_hits.with(Assumption::RecordGetMissLanguage);
    }
}
