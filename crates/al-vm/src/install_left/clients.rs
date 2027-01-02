//! The session's page, UI, event, coverage and report state after install code ran ([`crate::Session::install_left`]):
//! each holds what a new session holds. Every field is named: a new one does not compile here until it is decided.

use super::reads::{self, Read, Stop, Weaks};
use crate::login_image::fields::Canon;
use crate::state::{CoverageState, EventState, PageClients, ReportState, UiState};
use crate::state_render::content;

/// The first field (`ui_state.<field>`) of the handler functions and notifications of a test method that does not hold
/// a new session's value (install code runs outside one); `None` when each does.
pub(crate) fn ui_rows(ui: &UiState) -> Vec<Read> {
    vec![
        reads::value(ui.sent_notifications.is_empty(), "ui_state.sent_notifications", |s| {
            content(&s.ui_state.sent_notifications)
        }),
        reads::elsewhere(
            !ui.clientless_login_skipped,
            "ui_state.clientless_login_skipped",
            "al-testrun sets it when it skips a clientless login, not AL code",
        ),
        reads::as_new(ui_left_as_new(ui), "ui_state"),
    ]
}

/// [`ui_rows`]'s rule without the notifications a handler took and whether the clientless login was skipped: the UI
/// state a session image holds besides those (al-vm `login_image`).
pub(crate) fn ui_left_as_new(ui: &UiState) -> bool {
    let UiState {
        scope,
        page_handler_depth,
        handler_depth,
        sent_notifications: _,
        dev_endpoint,
        // Set from the run's session flags before any code runs (`--no-client`), the same in every session of the run.
        clientless: _,
        clientless_login_skipped: _,
        // Set only around a test codeunit's OnRun (`Session::in_test_onrun`), which install code never is.
        in_test_onrun: _,
    } = ui;
    // `on`: set from the run's session flags, the same in every session of the run.
    let crate::dev_endpoint_ui::DevEndpointUi { on: _, answered } = dev_endpoint;
    scope.is_none() && *page_handler_depth == 0 && *handler_depth == 0 && answered.is_empty()
}

/// What the TestPage client keeps between calls: install code opened no page whose state lasts. `weaks` counts the
/// lists of weak references (`CurrFieldNo` per record; the pages whose close was refused at open,
/// `pages/code_close_veto.rs` `blank_after_open_veto`, which drops an entry whose page is gone or closed when it runs: a
/// page alive and closed then can still be open again by that time, so an entry counts while its page lives).
pub(crate) fn pages_as_new(p: &PageClients, weaks: Weaks) -> bool {
    let PageClients {
        // Set by `page_op` around each TestPage call.
        result_used: _,
        action_tally,
        saved_values,
        saved_values_committed,
        test_end_values,
        saved_rows,
        saved_row_pending,
        traps,
        lookup_calls,
        scope_unpinned,
        unlinked_part_unserved,
        bg_worker,
        bg_kept_last_error,
        bg_task_error_unrecorded,
        // Emptied when the session enters a test codeunit (`Session::reset_query_cache`), so what install code read is not
        // carried.
        query_cache: _,
        caption_dialogs,
        caption_write_guard,
        bg_drain_after_call,
        page_xrec,
        spelling,
        page_save,
        // Read only while the save that sets it is handled; the next save clears it.
        stopped_before_any_write: _,
        beside_action,
        leaving_gone_row,
        card_insert,
        modify_record_xrec,
        curr_field_no,
        lenient_bind,
        failed_trigger,
        ext_answers,
        ext_vetoed,
        own_exited,
        named_false_insert,
        insert_keeps_parts,
        // Reset before each use, so what a run leaves here is never read.
        trigger_inserted_row: _,
        parts_read_past_insert,
        early_stored_hosts,
        test_open,
        // A counter only ever compared with itself across one load.
        opens_started: _,
        // An error in flight, which no company keeps.
        read_denial: _,
        run_page_link_open_moved,
        run_page_link_opening,
        action_open,
        page_events_running,
        test_close,
        measured_close_walk,
        closing_after_handler,
        walk_raised,
        close_save_error,
        set_value_insert_error,
        close_save_raised_in,
        shown_frames,
        shown_controls,
        trigger_kinds,
        page_opens: _,
        // Read only for TestPage opens (`part_find_again_at_open.rs`), which install code cannot make.
        host_objects_opened: _,
        watched_calls,
        handler_run,
        client_depth,
        code_close_vetoes,
        open_vetoed,
        trap_adopted,
        test_methods_started,
        onvalidate_pages,
        rows_beside_action,
        pages_in_handler,
        // An id count of TestPage.Close() calls, which install code never makes; only compared.
        query_message_deliveries: _,
    } = p;
    action_tally.is_none()
        && lookup_calls.borrow().is_none()
        && saved_values.is_empty()
        && saved_values_committed.is_empty()
        && test_end_values.is_as_new()
        && saved_rows.is_empty()
        && saved_row_pending.is_empty()
        && traps.is_empty()
        && scope_unpinned.is_empty()
        && unlinked_part_unserved.is_empty()
        && bg_worker.is_none()
        && bg_kept_last_error.borrow().is_none()
        && !bg_task_error_unrecorded
        && *caption_dialogs == crate::pages::CaptionDialogs::default()
        && caption_write_guard.is_none()
        && bg_drain_after_call.is_none()
        && page_xrec.is_none()
        && spelling.holds_no_record()
        && page_save.is_none()
        && !beside_action
        && !leaving_gone_row
        && card_insert.is_none()
        && modify_record_xrec.is_empty()
        && weaks.none(curr_field_no, |(w, _)| reads::lives(w))
        && !lenient_bind
        && failed_trigger.is_none()
        && ext_answers.is_empty()
        && !ext_vetoed
        && !own_exited
        && !named_false_insert
        && !insert_keeps_parts
        && parts_read_past_insert.is_none()
        && early_stored_hosts.is_empty()
        && !test_open
        && !run_page_link_open_moved
        && *run_page_link_opening == 0
        && action_open.is_none()
        && *page_events_running == 0
        && !test_close
        && !measured_close_walk
        && !closing_after_handler
        && walk_raised.is_none()
        && close_save_error.is_none()
        && set_value_insert_error.is_none()
        && close_save_raised_in.is_none()
        && shown_frames.is_empty()
        && shown_controls.is_empty()
        && trigger_kinds.is_empty()
        && watched_calls.is_none()
        && handler_run.is_none()
        && *client_depth == 0
        && code_close_vetoes.is_empty()
        && weaks.none(open_vetoed, reads::lives)
        && weaks.none(trap_adopted, reads::lives)
        && *test_methods_started == 0
        && onvalidate_pages.is_empty()
        && rows_beside_action.is_empty()
        && pages_in_handler.is_empty()
}

/// The first field (`events.<field>`) of the event subscriptions, what the Event Subscription table reports and the
/// install's own event state that does not hold a new session's value; `None` when each does. Not checked:
/// `caption_context_revision`, the language and the calls of `event_stats` (all carried, `InstallLeft`).
pub(crate) fn events_rows(e: &EventState) -> Vec<Read> {
    let mut rows = vec![
        reads::elsewhere(
            e.bindings.is_empty(),
            "events.bindings",
            "the LeftStamp's manual bindings",
        ),
        reads::value(
            e.event_stats.active.borrow().is_empty(),
            "events.event_stats.active",
            |s| s.events.event_stats.active.borrow().canon(),
        ),
        reads::value(e.global_setups.is_empty(), "events.global_setups", |s| {
            s.global_setups_line()
        }),
    ];
    rows.extend(events_not_as_new_rows(e));
    rows
}

/// The first field (`events.<field>`) of [`events_rows`] that does not hold a new session's value, without the manual
/// bindings, the bound instances per subscriber (`event_stats.active`) and the Global Triggers setups: the event state a
/// session image holds besides those (al-vm `login_image`).
pub(crate) fn events_not_as_new(e: &EventState) -> Option<&'static str> {
    reads::first_not_held(events_not_as_new_rows(e))
}

/// [`events_not_as_new`]'s rows: the state of a call in progress (no comparable form), and the runner's own install
/// bookkeeping ([`BOOKKEEPING`]).
fn events_not_as_new_rows(e: &EventState) -> Vec<Read> {
    let EventState {
        bindings: _,
        caption_context_revision: _,
        binding_revision: _,
        login_bindings: _,
        partner_bindings: _,
        page_held,
        pages_with_instance,
        // Read only by the `CurrPage.Run()` gate, and only to refuse the pinned serve.
        gone_parts: _,
        page_var_runs,
        event_stats,
        publish_frame,
        only_targets,
        sender_refused,
        var_origins,
        next_aliases,
        next_is_subscriber,
        by_value_publisher,
        raise_args,
        next_event_args,
        blob_publisher,
        next_blob_event,
        subscriber_stack,
        isolated_subscribers,
        next_var_lens,
        next_var_codeunits,
        next_bound_fields,
        publisher_bound_fields,
        next_option_hops,
        next_option_shown,
        publisher_captions,
        captions_shown,
        next_hand_on_origins,
        next_option_carried,
        publisher_option_carried,
        next_carried_kept,
        publisher_var_lens,
        unpinned_event_depth,
        skip_dependency_subscribers,
        not_installed_apps,
        db_setup_ask,
        marked_uses,
        raise_watch,
        global_setups: _,
        database_writes,
        failed_asks,
    } = e;
    let crate::platform::EventStats {
        calls: _,
        active: _,
        language: _,
        install_view,
        // `Session::set_install_scope`, off again once install code ended.
        install_scope: _,
        // `Session::set_dependency_install_session`, none again once the install of a dependency app ended.
        dependency_install: _,
        // `Session::no_client_test_session`, kept in step by `Session::sync_no_client_test_session`: once install code ended it
        // is what the run's session flags make it in a new session.
        no_client_test_session: _,
        // `Session::set_own_login`: set by al-testrun on a test codeunit's session after it is made, never on install code's.
        own_login: _,
        // `Session::mark_identity_reads`: set by al-testrun on a test codeunit's session, never on install code's.
        identity_marks: _,
        // `Session::mark_binding_reads`: set by al-testrun on a test codeunit's session, never on install code's.
        binding_marks: _,
        // `Session::watch_login_touched`: set by al-testrun when a session's login starts, never on install code's.
        login_touched: _,
    } = &**event_stats;
    vec![
        reads::live_as_new(
            page_held.is_empty(),
            crate::page_held_bindings::no_live_page_held(page_held),
            "events.page_held",
        ),
        reads::live_as_new(
            pages_with_instance.is_empty(),
            crate::page_held_bindings::no_live_page_with_instance(pages_with_instance),
            "events.pages_with_instance",
        ),
        reads::live_as_new(
            page_var_runs.is_empty(),
            crate::page_held_bindings::no_live_page_var_run(page_var_runs),
            "events.page_var_runs",
        ),
        reads::elsewhere(
            *install_view.borrow() == crate::platform::InstallView::default(),
            "events.event_stats.install_view",
            BOOKKEEPING,
        ),
        reads::as_new(!publish_frame, "events.publish_frame"),
        reads::as_new(only_targets.is_none(), "events.only_targets"),
        reads::as_new(sender_refused.is_none(), "events.sender_refused"),
        reads::as_new(var_origins.is_empty(), "events.var_origins"),
        reads::as_new(next_aliases.is_empty(), "events.next_aliases"),
        reads::as_new(!next_is_subscriber, "events.next_is_subscriber"),
        reads::as_new(by_value_publisher.is_none(), "events.by_value_publisher"),
        reads::as_new(*raise_args == Default::default(), "events.raise_args"),
        reads::as_new(next_event_args.is_empty(), "events.next_event_args"),
        reads::as_new(blob_publisher.is_none(), "events.blob_publisher"),
        reads::as_new(!next_blob_event, "events.next_blob_event"),
        reads::as_new(subscriber_stack.is_empty(), "events.subscriber_stack"),
        reads::as_new(isolated_subscribers.is_empty(), "events.isolated_subscribers"),
        reads::as_new(next_var_lens.is_empty(), "events.next_var_lens"),
        reads::as_new(next_var_codeunits.is_empty(), "events.next_var_codeunits"),
        reads::as_new(next_bound_fields.is_none(), "events.next_bound_fields"),
        reads::as_new(publisher_bound_fields.is_none(), "events.publisher_bound_fields"),
        reads::as_new(next_option_hops.is_empty(), "events.next_option_hops"),
        reads::as_new(next_option_shown.is_empty(), "events.next_option_shown"),
        reads::as_new(publisher_captions.is_none(), "events.publisher_captions"),
        reads::as_new(captions_shown.is_empty(), "events.captions_shown"),
        reads::as_new(next_hand_on_origins.is_empty(), "events.next_hand_on_origins"),
        reads::as_new(next_option_carried.is_empty(), "events.next_option_carried"),
        reads::as_new(publisher_option_carried.is_empty(), "events.publisher_option_carried"),
        reads::as_new(next_carried_kept.is_empty(), "events.next_carried_kept"),
        reads::as_new(publisher_var_lens.is_empty(), "events.publisher_var_lens"),
        reads::as_new(*unpinned_event_depth == 0, "events.unpinned_event_depth"),
        // Noted only in the host's session (setup_ask_cells.rs), never in an install session.
        reads::as_new(failed_asks.is_empty(), "events.failed_asks"),
        reads::elsewhere(
            !skip_dependency_subscribers,
            "events.skip_dependency_subscribers",
            BOOKKEEPING,
        ),
        reads::elsewhere(not_installed_apps.is_none(), "events.not_installed_apps", BOOKKEEPING),
        reads::elsewhere(db_setup_ask.is_none(), "events.db_setup_ask", BOOKKEEPING),
        reads::elsewhere(database_writes.is_empty(), "events.database_writes", BOOKKEEPING),
        reads::elsewhere(marked_uses.is_none(), "events.marked_uses", BOOKKEEPING),
        reads::elsewhere(raise_watch.is_none(), "events.raise_watch", BOOKKEEPING),
    ]
}

/// Why the rows of the event state the runner sets around install code, and notes for its own refusals and flags, are
/// not compared by stopped Company Triggers ([`events_not_as_new_rows`]).
const BOOKKEEPING: &str = "the runner's install bookkeeping: set around install code by al-testrun, or noted for its own refusals; no AL code reads it";

/// Code coverage, the impact trace and the profiler: all off and nothing recorded; the cell tap off, or on with nothing
/// recorded (a test takes its record, `Session::take_cell_record`). A run with one of the others on keeps the install code
/// in each codeunit's session (al-testrun `install_once.rs`); so does a run with the cell tap on, which is set from the
/// session flags: install code is held to a tap that is off besides (`session_fields.rs`, `coverage [install => ...]`).
pub(crate) fn coverage_at_rest(c: &CoverageState) -> bool {
    let CoverageState {
        code_coverage,
        coverage_counts,
        recorder,
        impact,
        impact_on,
        cells,
        profiler,
        stop_left,
        watch_sites,
    } = c;
    !code_coverage
        && coverage_counts.is_none()
        && recorder.as_new()
        && impact.borrow().is_none()
        && !impact_on
        && cells.as_ref().is_none_or(|tap| tap.record == Default::default())
        && profiler.is_none()
        && stop_left.is_off()
        && watch_sites.is_none()
}

/// What AL code reads of the coverage state, in a form equal values share: `CodeCoverageLog()` answers `code_coverage`
/// (sessionops.rs, corpus:"Test Code Coverage Start Stop"), and the Code Coverage tables are written from `recorder` (platform/coverage.rs).
/// The rest is the runner's own record of the run, which no AL code reads: the statement counts, the impact trace, the
/// cell tap, the profiler, the mark of stopped Company Triggers (`stop_left.rs`) and the sites of
/// watched tables (`faultsite.rs`). Stopped
/// Company Triggers must leave it as they found it (review of PR 9620, round 4).
pub(crate) fn coverage_read_by_al(c: &CoverageState) -> String {
    let CoverageState {
        code_coverage,
        recorder,
        coverage_counts: _,
        impact: _,
        impact_on: _,
        cells: _,
        profiler: _,
        stop_left: _,
        watch_sites: _,
    } = c;
    content(&(code_coverage, recorder))
}

/// The report state: no report ran and nothing it noted lasts. `weaks` counts the lists of weak references (of report
/// instances, and the records `SetTableView` gave a view).
pub(crate) fn report_as_new(r: &ReportState, weaks: Weaks) -> bool {
    report_rest_as_new(r, weaks) && !r.print_only_if_detail && !r.zero_date_view_failed
}

/// The report stop form (`session_fields.rs`, stopped Company Triggers, `stop_left.rs`): what code can still reach of the
/// lists of weak references, and `print_only_if_detail` and `zero_date_view_failed` by value. Each of the two stays as a
/// report run left it until the next run start (reports.rs `CurrReport.PrintOnlyIfDetail` set in OnPreReport, cleared at a
/// run start; reports/item_view.rs `const(0D)`), so an earlier app's run leaves main's own value (review of PR 9620, round
/// 6). With the rest not as new, whether the stop changed it cannot be told.
pub(crate) fn report_stop(r: &ReportState) -> Stop {
    if report_rest_as_new(r, Weaks::Live) {
        Stop::Value(|s| content(&(s.report.print_only_if_detail, s.report.zero_date_view_failed)))
    } else {
        Stop::AsNew(false)
    }
}

/// [`report_as_new`] without `print_only_if_detail` and `zero_date_view_failed`.
fn report_rest_as_new(r: &ReportState, weaks: Weaks) -> bool {
    let ReportState {
        rebind_after_run,
        curr_report_language,
        format_region,
        dotnet_culture_unmeasured,
        dotnet_region_run,
        dotnet_culture_set_before_run,
        // Read only in a run; every run sets its own.
        language_fixed: _,
        // Marks a pass and changes no value; every test method starts without it.
        init_language_set: _,
        // Read only with a `format_region`, and set again by the setter that writes one.
        region_after_language: _,
        variable_culture,
        run_language,
        variable_region,
        region_property,
        region_in_init,
        report_init_depth,
        report_quit,
        report_trigger,
        report_flow,
        quit_at_pre_rendering,
        // Read only by the SaveAs whose run set it, which clears it before the run.
        failed_trigger: _,
        // Set by a failed column and taken by the SaveAs whose run set it; cleared at the start of each run.
        column_error: _,
        // A counter read only as a difference over one SaveAs run.
        reports_started: _,
        // A counter read only as a difference over one run or save.
        management_state_seen: _,
        // Set only while a SaveAs run is in progress, and cleared when it ends.
        save_run: _,
        // Weak references, read only by a RunRequestPage during a SaveAs run.
        report_methods_ran: _,
        // Set and restored around each report method call.
        fresh_receiver: _,
        flow_unwind,
        request_handler,
        // With `print_only_if_detail`: held to false by [`report_as_new`], compared by value by [`report_stop`].
        zero_date_view_failed: _,
        // Set and taken inside one request page handler call.
        page_save_raised: _,
        report_started,
        execute_parameters,
        report_quit_deferred,
        excel_sheets,
        report_running,
        request_captions,
        print_only_if_detail: _,
        csv_written,
        report_save_tried,
        prepared,
        stored_taken,
        rests_on_stored,
        ext_closes,
        rp_init_done,
        rp_init_by_handler,
        report_preview_pinned,
        target_formats,
        run_modal,
        run_bare,
        run_by_variable,
        system_printer,
        set_view_filters,
        // Back to its old value when the call ends, and read only for a date filter text.
        report_calls: _,
        // Read only while its run is the innermost running report, and a new run of the instance replaces it.
        item_views: _,
        dataset,
    } = r;
    !rebind_after_run
        && curr_report_language.is_none()
        && format_region.is_none()
        && !dotnet_culture_unmeasured
        && dotnet_region_run.is_none()
        && weaks.none(dotnet_culture_set_before_run, reads::lives)
        && weaks.none(variable_culture, |c| reads::lives(&c.inst))
        && run_language.is_none()
        && !variable_region
        && !region_property
        && region_in_init.is_none()
        && report_init_depth.is_none()
        && !report_quit
        && report_trigger.is_none()
        && report_flow.is_none()
        && quit_at_pre_rendering.as_ref().is_none_or(|i| !reads::lives(i))
        && flow_unwind.is_none()
        && request_handler.is_none()
        && weaks.none(report_started, |(w, _)| reads::lives(w))
        && execute_parameters.is_none()
        && weaks.none(report_quit_deferred, reads::lives)
        && excel_sheets.is_idle()
        && report_running.is_empty()
        && weaks.none(request_captions, |(w, ..)| reads::lives(w))
        // The stream the last `Query.SaveAsCsv` wrote: its one reader compares it with the stream of the next one
        // (queries.rs `query_save_csv`, corpus:"LT P105 CsvQry Tests"/P105_SaveAsCsv_Stream_UnknownId, corpus:"LT P105 CsvQry Tests"/P105_SaveAsCsv_Stream_Twice), which no code can name once the
        // session holds its only reference.
        && match weaks {
            Weaks::All => csv_written.is_none(),
            Weaks::Live => csv_written.as_ref().is_none_or(|(b, _)| std::sync::Arc::strong_count(b) == 1),
        }
        && weaks.none(report_save_tried, reads::lives)
        && weaks.none(prepared, reads::lives)
        && weaks.none(stored_taken, |t| reads::lives(&t.inst))
        && weaks.none(rests_on_stored, reads::lives)
        && weaks.none(ext_closes, |c| reads::lives(&c.inst))
        && weaks.none(rp_init_done, reads::lives)
        && weaks.none(rp_init_by_handler, reads::lives)
        && report_preview_pinned.is_empty()
        && target_formats.is_empty()
        && !run_modal
        && !run_bare
        && !run_by_variable
        && !system_printer
        && weaks.none(set_view_filters, |(w, _, _)| reads::lives(w))
        && dataset.is_none()
}

#[cfg(test)]
mod tests {
    use super::*;
    use std::{cell::RefCell, rc::Rc};

    // Review of PR 9620, round 6 (L2): a page whose close was refused at open, alive and closed, can be open again by the
    // time its reader runs (`pages/code_close_veto.rs` `blank_after_open_veto`), so the stop counts its entry while it
    // lives (red: a closed live page counted as gone).
    #[test]
    fn a_closed_live_page_of_open_vetoed_counts_for_the_stop() {
        let page = Rc::new(RefCell::new(crate::pages::PageState::default()));
        let mut p = PageClients::default();
        p.open_vetoed.push(Rc::downgrade(&page));
        assert!(!pages_as_new(&p, Weaks::Live));
        drop(page);
        assert!(pages_as_new(&p, Weaks::Live));
    }
}
