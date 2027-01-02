//! How the last close of a page ended (`CloseOutcome`, al-runner issue 7685): the answer of OnQueryClosePage, a save that
//! failed at `TestPage.Close()`, and what a `TestPage.Close()` inside the handler of a modal run left for `RunModal`, with
//! transitions named after what happened and questions named after what the caller needs. The corpus citations are at the
//! callers in `pages/open/close.rs`, `pages/rows.rs` (`answer_page`) and `pages/close_save_failed.rs`. Entry points:
//! `CloseOutcome`, field `PageState::close`.
#![deny(clippy::wildcard_enum_match_arm)]

use std::num::NonZeroU64;

/// The last error a close that OnQueryClosePage refused with false leaves (`FormCloseNotAllowed`; texts and citations at the
/// callers in `pages/open/close.rs`, `pages/rows.rs` and `pages/request_query_close.rs`).
pub fn veto_error() -> al_builtins::native::AlError {
    al_builtins::native::AlError {
        message: "The page cannot be closed at this time.".into(),
        code: "FormCloseNotAllowed".into(),
        ..Default::default()
    }
}

/// The record a closed page leaves by the rule before assumption `modal-builtin-ok-cancel-shapes`, where the assumption's rule
/// leaves another one. A read is under the assumption only where the two differ.
#[derive(Debug, Clone)]
pub enum EarlierRecord {
    /// This row: the one the page showed.
    Row(Vec<al_builtins::value::Value>),
    /// `Rec` as the caller of `Page.RunModal(Id, Rec)` handed it.
    Callers,
    /// Refused, or not known.
    Unknown,
}

/// The row and view of Rec when the running action of a list started: what `CurrPage.Close()` in that action puts back
/// (`pages/close_in_action.rs`).
#[derive(Debug, Clone)]
pub struct ShownRow {
    /// CurrPage.SaveRecord or Update saved in the running action (`pages/close_in_action.rs`).
    pub saved: bool,
    pub fields: Vec<al_builtins::value::Value>,
    pub filters: al_builtins::filter_set::FilterSet,
    pub decimal_cut_filters: Vec<al_builtins::filter::FieldFilter>,
    pub key: usize,
    pub adhoc: Option<(usize, Vec<usize>)>,
    pub ascending: bool,
    pub field_descending: u32,
}

impl ShownRow {
    pub fn of(rec: &al_builtins::value::RecordState) -> Box<Self> {
        Box::new(Self {
            saved: false,
            fields: rec.fields.to_vec(),
            filters: rec.filters.clone(),
            decimal_cut_filters: rec.decimal_cut_filters.clone(),
            key: rec.key,
            adhoc: rec.adhoc.clone(),
            ascending: rec.ascending,
            field_descending: rec.field_descending,
        })
    }

    /// Whether `rec` still has the filters, key and direction the list showed.
    pub fn same_view(&self, rec: &al_builtins::value::RecordState) -> bool {
        crate::records::same_filters(&self.filters, &rec.filters)
            && crate::records::same_filters(&self.decimal_cut_filters, &rec.decimal_cut_filters)
            && self.key == rec.key
            && self.adhoc == rec.adhoc
            && self.ascending == rec.ascending
            && self.field_descending == rec.field_descending
    }
}

/// The OnQueryClosePage error that refused a close, kept from the query until the query is asked again. Handler code that runs
/// in between (a MessageHandler) changes the session's last error, so a gate reads this and never the last error.
#[derive(Debug, Clone, PartialEq, Eq)]
struct FailedQuery {
    code: String,
    /// The delivery of the query's own message, where no handler took it (`RaisedBy::query_message` of the error it raised).
    unhandled: Option<NonZeroU64>,
}

/// What made the platform find that the page's row is gone (`Session::close_without_row`): it decides what an error of the
/// close triggers shows.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum RowGoneBy {
    /// Code of another page: its action or its OnValidate.
    OtherPage,
    /// The page's own built-in View or Edit.
    View,
}

/// The close of a page whose row is gone.
#[derive(Debug, Clone, Copy, Default, PartialEq, Eq)]
enum RowGone {
    /// No such close, or the page read a row since.
    #[default]
    No,
    /// It runs now.
    Closing(RowGoneBy),
    /// OnQueryClosePage refused it, or failed with an error that does not close: the page is open without a row.
    LeftOpen(RowGoneBy),
}

/// What the last close of a page left. Every field starts false (`Default`).
#[derive(Debug, Clone, Default, PartialEq, Eq)]
pub struct CloseOutcome {
    /// The platform's close of the page because its row is gone.
    row_gone: RowGone,
    /// A request page's handler returned without closing it (`handler_left_it_open`).
    left_open: bool,
    /// The last close was refused because OnQueryClosePage raised an error (shown as a message).
    failed_query: Option<FailedQuery>,
    /// The first delivery of a failed query's own message from this page. Nothing clears it, an answered query or a later
    /// close included: an AL run that goes on after it has caught that error.
    first_unhandled: Option<NonZeroU64>,
    /// The last close was refused because the page's own OnQueryClosePage (or a part's, of a modal page) answered false.
    vetoed: bool,
    /// The last close was refused because a subscriber to OnQueryClosePageEvent answered false.
    vetoed_by_subscriber: bool,
    /// A `TestPage.Close()` of this page failed on the save of its row.
    save_failed: bool,
    /// The save failed at a SetValue instead (`insert_failed_at_set_value`): only a field read and Close are pinned after it.
    save_failed_at_set_value: bool,
    /// The page that failed to save is of a type only the open probe measured (assumption `close-save-error-page-types`): the
    /// steps after the failed Close, also in a later test method for a page that lives in the test codeunit, are flagged.
    save_failed_assumed: bool,
    /// The control the failed Close wrote last, and how many corrections of it the page accepted since: the probe measured one
    /// (`take_assumed_correction`).
    assumed_edit: Option<usize>,
    assumed_corrections: u8,
    /// A SetValue of any control came after the save failed at `TestPage.Close()`.
    set_since_close_failed: bool,
    /// A second Close runs the save once more (a TestField failure).
    retries_save: bool,
    /// A second Close runs the save once more only after the correction (a new row whose insert is still pending).
    retries_once_corrected: bool,
    /// The client's save at a close runs now (`Session::close_save_row`).
    pub saving: bool,
    /// A `TestPage.Close()` in the modal page's handler was refused by OnQueryClosePage and closed the TestPage all the same.
    test_vetoed_in_handler: bool,
    /// A `TestPage.Close()` in the modal page's handler closed the page (no veto).
    test_closed_in_handler: bool,
    /// The last close was the OK of a ModalPageHandler on a page whose part order is measured. With `refused` it says that the
    /// platform's close that follows is measured too.
    measured_ok: bool,
    /// A part's error was shown as a message at a modal close: with `measured_ok`, the platform's close that follows is
    /// measured as after a false answer.
    part_raise_shown: bool,
    /// A part's error reached the ModalPageHandler at its OK and closed the page: a lookup takes no row.
    part_raise_closed: bool,
    /// A part's error or a subscriber's veto ended the last close, and that close was the ModalPageHandler's OK or the
    /// platform's after it. `true`: a part's trigger had answered false before the error.
    part_error_ended_ok: Option<bool>,
    /// `lookup_ok_assigned.rs` changed the answer for OK and the earlier rules did not answer OK (they answered "no OK" or refused), also
    /// where the new answer is "no OK". A close then raises this refusal when no handler takes the message of an OnQueryClosePage error, or when a subscriber of OnQueryClosePageEvent raises: what Business Central does then
    /// (`TestWrapped:MissingUIHandler` out of the action) is not reproduced. Cleared at each open.
    pub refusal_if_query_raises: Option<String>,
}

impl CloseOutcome {
    pub fn part_error_ends_ok(&mut self, after_refusal: bool) {
        self.part_error_ended_ok = Some(after_refusal);
    }

    /// What `part_error_ends_ok` was told for the last close, `None` when it was not called. `Page.GetRecord` reads it
    /// (`pages/page_get_record.rs`).
    pub fn part_error_ended_ok(&self) -> Option<bool> {
        self.part_error_ended_ok
    }

    pub fn part_raise_closed(&mut self) {
        self.part_raise_closed = true;
    }

    /// Whether `part_raise_closed` was called since the page went to its handler.
    pub fn closed_by_part_raise(&self) -> bool {
        self.part_raise_closed
    }

    pub fn part_raise_shown(&mut self) {
        self.part_raise_shown = true;
    }

    /// The platform closes a request page whose handler left it open: not the handler's own OK or Cancel.
    pub fn handler_left_it_open(&mut self) {
        self.left_open = true;
    }

    /// Whether `handler_left_it_open` was called: the page is never opened again.
    pub fn left_open(&self) -> bool {
        self.left_open
    }

    /// The platform closes the page because its row is gone; what an earlier close left no longer counts.
    pub fn row_gone(&mut self, by: RowGoneBy) {
        self.failed_query = None;
        self.row_gone = RowGone::Closing(by);
    }

    /// That close ended.
    pub fn row_gone_close_ended(&mut self) {
        self.row_gone = RowGone::No;
    }

    /// What started that close, while it runs.
    pub fn row_gone_by(&self) -> Option<RowGoneBy> {
        match self.row_gone {
            RowGone::Closing(by) => Some(by),
            RowGone::No | RowGone::LeftOpen(_) => None,
        }
    }

    /// That close did not close the page: it stays open without a row, until it reads one (`row_read`).
    pub fn left_open_without_row(&mut self, by: RowGoneBy) {
        self.row_gone = RowGone::LeftOpen(by);
    }

    /// What started the close that left the page open without a row.
    pub fn left_without_row_by(&self) -> Option<RowGoneBy> {
        match self.row_gone {
            RowGone::LeftOpen(by) => Some(by),
            RowGone::No | RowGone::Closing(_) => None,
        }
    }

    /// Whether the page is open without a row after such a close.
    pub fn is_left_open_without_row(&self) -> bool {
        self.left_without_row_by().is_some()
    }

    /// The page reads a row.
    pub fn row_read(&mut self) {
        if self.is_left_open_without_row() {
            self.row_gone = RowGone::No;
        }
    }

    /// A close starts: an earlier veto no longer counts; an earlier error stays until the query is asked again. Answers
    /// whether the close before it was a measured OK that a false answer refused (`measured_ok_asks`).
    pub fn close_started(&mut self) -> bool {
        let raise_shown = std::mem::take(&mut self.part_raise_shown);
        let after_refused_ok = std::mem::take(&mut self.measured_ok) && (self.refused() || raise_shown);
        self.part_error_ended_ok = None;
        self.vetoed = false;
        self.vetoed_by_subscriber = false;
        after_refused_ok
    }

    /// The OK of a ModalPageHandler asks a page whose part order is measured (`pages/part_close_order.rs`).
    pub fn measured_ok_asks(&mut self) {
        self.measured_ok = true;
    }

    /// AL code closes the page, or its handler raised an error: the close that follows is no measured answer to a refused
    /// OK of the handler.
    pub fn forget_measured_ok(&mut self) {
        self.measured_ok = false;
    }

    /// A subscriber to OnQueryClosePageEvent answered false. `vetoed` stays: it is the page's own answer.
    pub fn refused_by_subscriber(&mut self) {
        self.vetoed_by_subscriber = true;
    }

    /// The last close was refused by a false answer: of the page's or an extension's trigger, or of a subscriber.
    pub fn refused(&self) -> bool {
        self.vetoed || self.vetoed_by_subscriber
    }

    /// A `TestPage.Close()` starts: an earlier error of OnQueryClosePage no longer counts.
    pub fn test_close_started(&mut self) {
        self.failed_query = None;
    }

    /// OnQueryClosePage raised an error with `code`, shown as a message (or a Confirm no handler took): the close is refused.
    /// `vetoed` keeps what `close_started` or the last answer left.
    pub fn refused_by_error(&mut self, code: &str) {
        self.failed_query = Some(FailedQuery {
            code: code.into(),
            unhandled: None,
        });
    }

    /// Delivering the message of the failed query raised `delivery`, which leaves the close. Where no handler took the message,
    /// both get the id of this delivery. An error that left a MessageHandler is not the message's own.
    /// `deliveries` is the session's count (`PageClients::query_message_deliveries`).
    pub fn query_message_failed(&mut self, delivery: &mut al_builtins::native::AlError, deliveries: &mut u64) {
        if let Some(q) = &mut self.failed_query
            && delivery.code.ends_with("MissingUIHandler")
            && !delivery.raised_by.handler
        {
            *deliveries += 1;
            q.unhandled = NonZeroU64::new(*deliveries);
            self.first_unhandled = self.first_unhandled.or(q.unhandled);
            delivery.raised_by.query_message = q.unhandled;
        }
    }

    /// The code of the OnQueryClosePage error that refused the last close.
    pub fn failed_query_code(&self) -> Option<&str> {
        self.failed_query.as_ref().map(|q| q.code.as_str())
    }

    /// Whether a failed query of this page ever delivered its own unhandled message.
    pub fn query_message_delivered(&self) -> bool {
        self.first_unhandled.is_some()
    }

    /// Whether `raised` is the very error the unhandled message of the page's first such delivery raised, at the query that
    /// refused the last close: delivering it ended the handler. After AL code caught it, every later error is another one.
    pub fn query_message_raised(&self, raised: &al_builtins::native::AlError) -> bool {
        self.failed_query.as_ref().is_some_and(|q| {
            q.unhandled.is_some()
                && q.unhandled == self.first_unhandled
                && q.unhandled == raised.raised_by.query_message
        })
    }

    /// OnQueryClosePage of the page answered: `vetoed` when it answered false.
    pub fn query_answered(&mut self, vetoed: bool) {
        self.failed_query = None;
        self.vetoed = vetoed;
        self.vetoed_by_subscriber = false;
    }

    /// A part's OnQueryClosePage refused the close of a modal page.
    pub fn vetoed_by_part(&mut self) {
        self.query_answered(true);
    }

    /// The failed save wrote control `idx` last (a page type only the open probe measured).
    pub fn note_assumed_edit(&mut self, idx: Option<usize>, retries_save: bool, retries_once_corrected: bool) {
        self.retries_save = retries_save;
        self.retries_once_corrected = retries_once_corrected;
        self.assumed_edit = idx;
        self.assumed_corrections = 0;
    }

    /// A SetValue of control `idx` after the failed save: the one correction of the edited control the probe measured
    /// (corpus PR 2066, `<Type>_TableModifyError_CorrectedThenClose`). `false` for a second correction or another control.
    pub fn take_assumed_correction(&mut self, idx: usize) -> bool {
        let allowed = self.assumed_edit == Some(idx) && self.assumed_corrections == 0;
        self.set_since_close_failed = true;
        if allowed {
            self.assumed_corrections = 1;
            self.retries_save |= self.retries_once_corrected;
        }
        allowed
    }

    /// The save failed at `TestPage.Close()`, and no SetValue came after it.
    pub fn save_failed_and_uncorrected(&self) -> bool {
        self.save_failed && !self.save_failed_at_set_value && !self.set_since_close_failed
    }

    /// The save of the row failed at `TestPage.Close()`; `assumed` when only the open probe measured the page's type.
    pub fn save_failed_at_close(&mut self, assumed: bool) {
        self.save_failed = true;
        self.save_failed_assumed = assumed;
        self.set_since_close_failed = false;
    }

    /// The insert of the new row failed at a SetValue, and the page holds it as a failed save at Close
    /// (`Session::set_value_insert_hits_onopenpage_row`): Close runs no trigger and no save; only a field read is pinned
    /// before it.
    pub fn insert_failed_at_set_value(&mut self) {
        self.save_failed = true;
        self.save_failed_at_set_value = true;
    }

    /// The failed save no longer holds the page.
    pub fn save_failure_cleared(&mut self) {
        self.save_failed = false;
        self.save_failed_at_set_value = false;
        self.save_failed_assumed = false;
        self.assumed_edit = None;
        self.retries_save = false;
        self.retries_once_corrected = false;
        self.assumed_corrections = 0;
    }

    /// Whether the failed save happened at a SetValue (`insert_failed_at_set_value`).
    pub fn save_failed_at_set_value(&self) -> bool {
        self.save_failed_at_set_value
    }

    /// A `TestPage.Close()` in the handler of a modal run was refused by OnQueryClosePage and closed the TestPage.
    pub fn test_close_vetoed_in_handler(&mut self) {
        self.test_vetoed_in_handler = true;
    }

    /// A `TestPage.Close()` in the handler of a modal run closed the page.
    pub fn test_close_closed_in_handler(&mut self) {
        self.test_closed_in_handler = true;
    }

    /// The page is handed to its handler: nothing a TestPage close in an earlier handler did counts.
    pub fn handler_started(&mut self) {
        self.test_vetoed_in_handler = false;
        self.test_closed_in_handler = false;
        self.measured_ok = false;
        self.part_raise_closed = false;
        self.part_error_ended_ok = None;
    }

    /// Whether a `TestPage.Close()` in the handler was vetoed; reading it clears it.
    pub fn take_test_vetoed_in_handler(&mut self) -> bool {
        std::mem::take(&mut self.test_vetoed_in_handler)
    }

    /// Whether a `TestPage.Close()` in the handler closed the page; reading it clears it.
    pub fn take_test_closed_in_handler(&mut self) -> bool {
        std::mem::take(&mut self.test_closed_in_handler)
    }

    /// The last close was refused by an error of OnQueryClosePage.
    pub fn error(&self) -> bool {
        self.failed_query.is_some()
    }

    /// The last close was refused by a false answer of OnQueryClosePage.
    pub fn vetoed(&self) -> bool {
        self.vetoed
    }

    /// The save of the row failed at `TestPage.Close()`.
    pub fn save_failed(&self) -> bool {
        self.save_failed
    }

    /// A second Close runs the save once more.
    pub fn retries_save(&self) -> bool {
        self.retries_save
    }

    /// The failed save was on a page type only the open probe measured (`save_failed_at_close(true)`).
    pub fn save_failed_assumed(&self) -> bool {
        self.save_failed_assumed
    }

    /// The last close was refused, by a false answer or an error, or a `TestPage.Close()` in a handler left an outcome.
    pub fn refused_or_handled(&self) -> bool {
        self.vetoed || self.error() || self.test_vetoed_in_handler || self.test_closed_in_handler
    }
}

#[cfg(test)]
mod tests {
    use super::{CloseOutcome, RowGoneBy};

    #[test]
    fn a_page_left_open_without_a_row_stays_so_until_it_reads_one() {
        let mut c = CloseOutcome::default();
        c.refused_by_error("Dialog");
        c.row_gone(RowGoneBy::View);
        assert!(!c.error() && c.row_gone_by() == Some(RowGoneBy::View) && !c.is_left_open_without_row());
        // A read of the row while the close runs does not end it.
        c.row_read();
        assert_eq!(c.row_gone_by(), Some(RowGoneBy::View));
        c.row_gone_close_ended();
        assert_eq!((c.row_gone_by(), c.left_without_row_by()), (None, None));
        c.left_open_without_row(RowGoneBy::OtherPage);
        assert_eq!(
            (c.row_gone_by(), c.left_without_row_by()),
            (None, Some(RowGoneBy::OtherPage))
        );
        c.row_read();
        assert!(!c.is_left_open_without_row());
    }

    #[test]
    fn a_new_outcome_answers_nothing() {
        let c = CloseOutcome::default();
        assert!(!c.error() && !c.vetoed() && !c.save_failed() && !c.refused_or_handled());
    }

    #[test]
    fn a_close_start_clears_the_veto_and_keeps_the_error() {
        let mut c = CloseOutcome::default();
        c.query_answered(true);
        c.close_started();
        assert!(!c.vetoed());
        c.refused_by_error("Dialog");
        c.close_started();
        assert!(c.error());
    }

    #[test]
    fn a_test_close_start_clears_the_error_and_keeps_the_veto() {
        let mut c = CloseOutcome::default();
        c.query_answered(true);
        c.refused_by_error("Dialog");
        c.test_close_started();
        assert!(!c.error() && c.vetoed());
    }

    #[test]
    fn an_error_keeps_a_veto_set_in_between() {
        let mut c = CloseOutcome::default();
        c.vetoed_by_part();
        c.refused_by_error("Dialog");
        assert!(c.error() && c.vetoed() && c.refused_or_handled());
    }

    fn unhandled() -> al_builtins::native::AlError {
        al_builtins::native::AlError {
            message: "Unhandled UI: Message boom".into(),
            code: "MissingUIHandler".into(),
            ..Default::default()
        }
    }

    #[test]
    fn only_the_error_of_the_querys_own_message_is_that_message() {
        let mut c = CloseOutcome::default();
        c.refused_by_error("Dialog");
        let mut deliveries = 0;
        let mut own = unhandled();
        c.query_message_failed(&mut own, &mut deliveries);
        assert!(c.query_message_raised(&own));
        assert!(!c.query_message_raised(&unhandled()), "the same text, raised later");

        let mut other_page = CloseOutcome::default();
        other_page.refused_by_error("Dialog");
        other_page.query_message_failed(&mut unhandled(), &mut deliveries);
        assert!(!other_page.query_message_raised(&own), "the query of another page");
    }

    #[test]
    fn an_error_of_the_message_handler_or_of_a_second_failed_query_is_not_served() {
        let mut c = CloseOutcome::default();
        c.refused_by_error("Dialog");
        let mut from_handler = unhandled();
        from_handler.raised_by.handler = true;
        let mut deliveries = 0;
        c.query_message_failed(&mut from_handler, &mut deliveries);
        assert!(!c.query_message_raised(&from_handler));

        c.query_message_failed(&mut unhandled(), &mut deliveries);
        c.refused_by_error("Dialog");
        let mut second = unhandled();
        c.query_message_failed(&mut second, &mut deliveries);
        assert!(!c.query_message_raised(&second));

        c.query_answered(true);
        c.test_close_started();
        assert!(
            c.query_message_delivered(),
            "an answered query does not undo the delivery"
        );
        c.refused_by_error("Dialog");
        let mut third = unhandled();
        c.query_message_failed(&mut third, &mut deliveries);
        assert!(!c.query_message_raised(&third));
    }

    #[test]
    fn an_answer_clears_the_error_and_sets_the_veto_both_ways() {
        let mut c = CloseOutcome::default();
        c.refused_by_error("Dialog");
        c.query_answered(true);
        assert!(!c.error() && c.vetoed());
        c.query_answered(false);
        assert!(!c.error() && !c.vetoed() && !c.refused_or_handled());
    }

    #[test]
    fn a_failed_save_holds_until_cleared() {
        let mut c = CloseOutcome::default();
        c.save_failed_at_close(true);
        assert!(c.save_failed() && c.save_failed_assumed() && !c.refused_or_handled());
        c.save_failure_cleared();
        assert!(!c.save_failed());
    }

    #[test]
    fn one_correction_of_the_edited_control_is_measured() {
        let mut c = CloseOutcome::default();
        c.save_failed_at_close(true);
        c.note_assumed_edit(Some(2), false, true);
        assert!(!c.take_assumed_correction(1) && !c.retries_save());
        assert!(c.take_assumed_correction(2) && c.retries_save());
        assert!(!c.take_assumed_correction(2));
    }

    #[test]
    fn a_handler_outcome_is_read_once_and_cleared_by_the_next_handler() {
        let mut c = CloseOutcome::default();
        c.test_close_vetoed_in_handler();
        assert!(c.refused_or_handled());
        assert!(c.take_test_vetoed_in_handler());
        assert!(!c.take_test_vetoed_in_handler());
        c.test_close_closed_in_handler();
        assert!(c.refused_or_handled());
        assert!(c.take_test_closed_in_handler());
        assert!(!c.take_test_closed_in_handler());
        c.test_close_vetoed_in_handler();
        c.test_close_closed_in_handler();
        c.handler_started();
        assert!(!c.refused_or_handled());
    }
}

/// `CurrPage.SetRecord` by the page's own code during the current run, for the record the closed page hands back
/// (`modal_answer.rs` `note_left_record`).
#[derive(Debug, Clone, Default)]
pub enum OwnSetRecord {
    #[default]
    None,
    /// Called before the page's OnClosePage.
    BeforeClose,
    /// The page's OnClosePage runs or ran, without a call so far.
    Closing,
    /// Called in OnClosePage only, with these field values.
    InClose(Vec<al_builtins::value::Value>),
}

impl OwnSetRecord {
    /// The page's OnClosePage starts.
    pub fn close_code_started(&mut self) {
        if matches!(self, Self::None) {
            *self = Self::Closing;
        }
    }

    /// Page code called `CurrPage.SetRecord` with a record that holds `fields`.
    pub fn called(&mut self, fields: Vec<al_builtins::value::Value>) {
        *self = match self {
            Self::None | Self::BeforeClose => Self::BeforeClose,
            Self::Closing | Self::InClose(_) => Self::InClose(fields),
        };
    }
}
