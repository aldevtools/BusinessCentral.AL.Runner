//! Code that runs beside the cells' own procedures, which no cell of the committed-before-failure assumption has
//! ([`DataAccess::side_code_effects`](super::DataAccess::side_code_effects), read by al-testrun
//! `isolation/failed_test.rs` `committed_after_insert`). Entry points: `SideCode::of`, `runner_app`,
//! `Session::note_frame_entered`.
//!
//! Inside a test body the cells call only procedures of codeunits and the OnRun triggers of the codeunits corpus PR 1713,
//! commit 73d16905c, SqCalledCommitFixture.al runs by Codeunit.Run, guarded and unguarded (LT SQC Committer, Poster,
//! Releaser, Doc Poster and Receipt Poster; SqCalledCommit.al CD-CR): the pages and the table of corpus PR 1713
//! SqTestPageAfterCommit.al TA-TM (SqTestPageFixture.al page 79585, SqMixedAccessFixture.al page 79523, table 79520)
//! have no triggers, and no cell has an event subscriber or a handler but the `[PageHandler]` of SqEarlierCommit.al EG
//! (:536), which only closes its page. So every frame entered inside a test body whose routine is a trigger other than
//! a codeunit's OnRun, an event subscriber, a handler or a routine of a page or page extension counts; a codeunit's OnRun
//! is judged by what it does, as a procedure is; a `[PageHandler]` does not count, and instead every frame entered,
//! table call, AL Commit(), builtin call of a kind outside `stretch_kinds.rs`, session call, RecordRef or Query call other
//! than the measured ones, Page or TestPage call other than Close and error leaving a frame while it runs counts.
//!
//! The count is a difference of two snapshots, so it does not see side code that was already running at the first one.
//! `side_frames_open` (a gauge of the frames above) is read at the insert: a sequence inserted inside such a frame is not
//! measured, however the frame ends before the Commit().
//!
//! Between the tests the cells run only code of Microsoft's Test Runner app (runner 130450, or the `Test Runner - Mgt`
//! calls of the probe's runner 61301, IsolProbeRunnerCodeunit.Codeunit.al:25-37) and of its Permissions Mock app
//! (codeunit 131006, which `Test Runner - Mgt` runs around each test when it is installed, runner_reset.rs). The cells'
//! app, tests/al-language-isolation-probe/app.json, depends on Test Runner alone; the cells TA-TM, UA-UD, EA-EG and
//! CA-CR read the same with Permissions Mock installed in the local BC of each supported major (assumption
//! `sequence-committed-before-failure`, corpus PR 1713). So every frame entered between the tests counts but one of
//! those two apps compiled from their packages ([`runner_app`]): codeunits 130301, 130302 and 132553
//! (`runner_reset.rs`), a subscriber, an ITestHandler callback, and the triggers of a runner codeunit outside those
//! apps, the probe's 61301 too (its triggers are not compared with the probe's, so under it the assumption does not
//! answer).

use crate::Session;
use crate::ui::UiKind;
use al_builtins::page_op::PageOp;
use al_ir as ir;

/// What a routine is to [`Session::note_frame_entered`].
#[derive(Debug, Clone, Copy, Default, PartialEq, Eq)]
pub(crate) enum SideCode {
    /// A procedure of a codeunit, table, report or other object that is no page, or a codeunit's OnRun: the code of the cells.
    #[default]
    Plain,
    /// A trigger other than a codeunit's OnRun, an event subscriber, a handler other than a `[PageHandler]`, or a routine
    /// of a page or page extension.
    Counted,
    /// A `[PageHandler]` (EG's handler).
    PageHandler,
}

impl SideCode {
    /// The kind of routine `r` of an object of kind `kind`.
    pub(crate) fn of(r: &ir::Routine, kind: ir::ObjKind) -> SideCode {
        let on_run = kind == ir::ObjKind::Codeunit && r.is_trigger && r.name.eq_ignore_ascii_case("OnRun");
        SideCode::of_parts(r.is_trigger, on_run, &r.attributes, kind)
    }

    /// `on_run`: the routine is a codeunit's OnRun trigger.
    fn of_parts(is_trigger: bool, on_run: bool, attributes: &[ir::Attribute], kind: ir::ObjKind) -> SideCode {
        match attributes.iter().find_map(|a| UiKind::from_attribute(&a.name)) {
            Some(UiKind::Page) => SideCode::PageHandler,
            Some(_) => SideCode::Counted,
            None if on_run => SideCode::Plain,
            None if is_trigger
                || matches!(kind, ir::ObjKind::Page | ir::ObjKind::PageExtension)
                || attributes
                    .iter()
                    .any(|a| a.name.eq_ignore_ascii_case("EventSubscriber")) =>
            {
                SideCode::Counted
            }
            None => SideCode::Plain,
        }
    }
}

/// `app` is Microsoft's Test Runner or Permissions Mock app, compiled from its package: the code the cells run between
/// the tests (the file header).
pub(crate) fn runner_app(app: &ir::AppInfo) -> bool {
    use al_builtins::moduleinfo::{PERMISSIONS_MOCK_APP_ID, TEST_RUNNER_APP_ID};
    app.dependency
        && (app.id.eq_ignore_ascii_case(TEST_RUNNER_APP_ID) || app.id.eq_ignore_ascii_case(PERMISSIONS_MOCK_APP_ID))
}

impl Session {
    /// A frame of a routine of kind `side` is entered (`Session::call_inner`); `runner_app`: of an app [`runner_app`]
    /// names.
    #[inline]
    pub(crate) fn note_frame_entered(&mut self, side: SideCode, runner_app: bool) {
        if side != SideCode::Plain || self.access_notes.page_handlers > 0 || self.access_notes.between_tests {
            self.side_frame_entered(side, runner_app);
        }
    }

    #[cold]
    fn side_frame_entered(&mut self, side: SideCode, runner_app: bool) {
        if self.access_notes.between_tests {
            self.note_side_effects(u64::from(!runner_app));
        } else if side == SideCode::Counted {
            self.note_side_effects(1);
        } else {
            self.note_in_page_handler(1);
        }
        self.access_notes.page_handlers += u32::from(side == SideCode::PageHandler);
        if side != SideCode::Plain && self.access_notes.in_body {
            self.access_notes.access.side_frames_open += 1;
        }
    }

    /// The frame of a routine of kind `side` is left, normally or by an error.
    #[inline]
    pub(crate) fn note_frame_left(&mut self, side: SideCode) {
        if side != SideCode::Plain && self.access_notes.in_body {
            let open = &mut self.access_notes.access.side_frames_open;
            *open = open.saturating_sub(1);
        }
        if side == SideCode::PageHandler {
            self.access_notes.page_handlers = self.access_notes.page_handlers.saturating_sub(1);
        }
    }

    /// An error leaves a frame.
    pub(crate) fn note_error_leaving(&mut self) {
        self.note_in_page_handler(1);
    }

    /// A Page or TestPage call `method`: EG's handler calls only Close.
    pub(super) fn note_page_call_side(&mut self, method: PageOp) {
        if method != PageOp::TestPageClose {
            self.note_in_page_handler(1);
        }
    }

    /// `n` effects (table writes by an outermost table call from AL code, an AL Commit(), ...) while a `[PageHandler]` runs.
    pub(super) fn note_in_page_handler(&mut self, n: u64) {
        if self.access_notes.page_handlers > 0 {
            self.note_side_effects(n);
        }
    }

    fn note_side_effects(&mut self, n: u64) {
        if self.counting_side_code() {
            self.access_notes.access.side_code_effects += n;
        }
    }

    /// While [`Session::note_tx_ends`] notes: inside the test method bodies and between them.
    fn counting_side_code(&self) -> bool {
        self.access_notes.tx_log.is_some()
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    fn of(is_trigger: bool, attribute: Option<&str>, kind: ir::ObjKind) -> SideCode {
        of_routine(is_trigger, false, attribute, kind)
    }

    fn of_routine(is_trigger: bool, on_run: bool, attribute: Option<&str>, kind: ir::ObjKind) -> SideCode {
        let attributes: Vec<ir::Attribute> = (attribute.into_iter())
            .map(|name| ir::Attribute {
                name: name.into(),
                args: vec![],
                text: String::new(),
                publisher: ir::PublisherRef::NotSubscriber,
            })
            .collect();
        SideCode::of_parts(is_trigger, on_run, &attributes, kind)
    }

    #[test]
    fn triggers_subscribers_handlers_and_page_routines_count_and_a_page_handler_is_apart() {
        let codeunit = ir::ObjKind::Codeunit;
        assert_eq!(of(false, None, codeunit), SideCode::Plain);
        assert_eq!(of(false, None, ir::ObjKind::Table), SideCode::Plain);
        assert_eq!(of(true, None, ir::ObjKind::Table), SideCode::Counted);
        assert_eq!(of(true, None, codeunit), SideCode::Counted, "another codeunit trigger");
        assert_eq!(
            of_routine(true, true, None, codeunit),
            SideCode::Plain,
            "a codeunit's OnRun"
        );
        assert_eq!(of(false, None, ir::ObjKind::Page), SideCode::Counted);
        assert_eq!(of(false, None, ir::ObjKind::PageExtension), SideCode::Counted);
        for counted in [
            "EventSubscriber",
            "MessageHandler",
            "ModalPageHandler",
            "ConfirmHandler",
        ] {
            assert_eq!(of(false, Some(counted), codeunit), SideCode::Counted, "{counted}");
        }
        assert_eq!(of(false, Some("PageHandler"), codeunit), SideCode::PageHandler);
        assert_eq!(of(false, Some("Test"), codeunit), SideCode::Plain);
    }

    #[test]
    fn the_open_frames_gauge_pairs_enters_and_leaves_and_a_new_body_resets_it() {
        let l = al_testkit::compile("codeunit 50100 Probe { }");
        let mut s = Session::new(crate::Engine::new(l.program.clone(), al_testkit::blocked(&l)));
        s.note_body(true);
        let open = |s: &Session| s.access_notes.access.side_frames_open;
        s.note_frame_entered(SideCode::Counted, false);
        assert_eq!(open(&s), 1);
        s.note_frame_entered(SideCode::Plain, false);
        s.note_frame_entered(SideCode::PageHandler, false);
        assert_eq!(open(&s), 2, "a Plain frame adds nothing");
        s.note_frame_left(SideCode::PageHandler);
        s.note_frame_left(SideCode::Plain);
        s.note_frame_left(SideCode::Counted);
        assert_eq!(open(&s), 0);
        s.note_frame_entered(SideCode::Counted, false);
        s.note_body(false);
        s.note_body(true);
        assert_eq!(open(&s), 0, "a leaked frame does not move into the next test");
    }

    #[test]
    fn only_the_test_runner_and_permissions_mock_packages_are_runner_apps() {
        let app = |id: &str, dependency: bool| ir::AppInfo {
            id: id.into(),
            dependency,
            ..Default::default()
        };
        use al_builtins::moduleinfo::{APPLICATION_APP_ID, PERMISSIONS_MOCK_APP_ID, TEST_RUNNER_APP_ID};
        assert!(runner_app(&app(&TEST_RUNNER_APP_ID.to_uppercase(), true)));
        assert!(!runner_app(&app(TEST_RUNNER_APP_ID, false)));
        assert!(runner_app(&app(&PERMISSIONS_MOCK_APP_ID.to_uppercase(), true)));
        assert!(!runner_app(&app(PERMISSIONS_MOCK_APP_ID, false)));
        assert!(!runner_app(&app(APPLICATION_APP_ID, true)));
        assert!(
            !runner_app(&app("5d86850b-0d76-4eca-bd7b-951ad998e997", true)),
            "Tests-TestLibraries"
        );
    }
}
