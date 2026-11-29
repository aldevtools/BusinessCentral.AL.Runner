//! The missing-object error: "You tried to invoke the <kind> object with the ID <id> from the object <caller>. An object
//! with that ID does not exist in the current application compiled with emit version <n>." The one owner of its text, of
//! the object it names as the caller, and of the refusal when the run skipped a dependency app.
//!
//! The caller is the object whose code called the routine that makes the call: the object of the frame below the
//! calling frame. A call the test method makes itself names the test method's caller: Microsoft's runner codeunit
//! "Test Runner - Mgt" under runner 130450, the test codeunit itself on BC's TestRunnerHub, where the test method has no
//! AL caller. Entry points: `Session::missing_object`, `Session::missing_object_from`, `Session::test_method_caller`.

use al_ir::ObjKind;

use crate::Session;
use crate::transactions::al_error_code;

/// Microsoft's runner codeunit that calls a test method under runner 130450 (Test Runner app, `RunTests`).
const TEST_RUNNER_MGT: &str = "Test Runner - Mgt";

impl Session {
    /// The missing-object error for an object of `kind` and `id` that no app declares, naming the caller
    /// ([`Session::missing_object_caller`]).
    pub(crate) fn missing_object(&self, kind: &str, id: i64) -> Signal {
        let caller = self.missing_object_caller(kind);
        self.missing_object_from(kind, id, caller)
    }

    /// The object the missing-object error of `kind` names as the caller.
    ///
    /// - The test method itself makes the call: [`Session::test_method_caller`], for a codeunit, report, page, xmlport
    ///   and query (errors/error-texts/AzErrorTexts.al:127, :564, :574, :584 under runner 130450; errors/
    ///   MissingObjectCaller.al Direct_* for all five on both runners).
    /// - A codeunit routine makes the call and a codeunit routine called it: the object of the calling routine's caller
    ///   (errors/error-texts/AzErrorTexts.al:596 PYD_MissingCodeunit_TwoHelpersDeep, :606 the OnRun of a codeunit the
    ///   test runs, :552 a local procedure of the test codeunit; errors/W5MissingObject.al:26 a helper codeunit;
    ///   errors/MissingObjectCaller.al Helper_All, Nested_All, Deep_All, HelperLocal_Codeunit, Local_*, OnRun_Codeunit for
    ///   all five kinds).
    /// - Any other frame (a trigger of a table, page, report or xmlport, an event subscriber below its publisher's
    ///   frame, code under a test runner codeunit of the apps): the outermost object below the runner, and a page at
    ///   no try depth names the runner (errors/last-error/P70_06RunModalField.al:232), as before.
    fn missing_object_caller(&self, kind: &str) -> &str {
        let direct = matches!(kind, "CodeUnit" | "Report" | "Page" | "XmlPort" | "Query");
        if direct && self.in_test_method_itself() {
            return self.test_method_caller();
        }
        if let Some(below) = self.codeunit_caller_of_codeunit() {
            return self.engine.program.objects[below].name.as_str();
        }
        if kind == "Page" && self.tx.try_depth == 0 {
            return TEST_RUNNER_MGT;
        }
        let base = self.test_frame_base();
        self.frames.get(base).map(|&o| self.engine.program.objects[o].name.as_str()).unwrap_or_default()
    }

    /// The object of the calling frame's caller, when both frames are routines of codeunits, neither an event's
    /// publisher frame, and both stand above the runner's frames.
    fn codeunit_caller_of_codeunit(&self) -> Option<usize> {
        let n = self.frames.len();
        let (calling, below) = (n.checked_sub(1)?, n.checked_sub(2)?);
        if below < self.test_frame_base() {
            return None;
        }
        let codeunit = |i: usize| {
            self.engine.program.objects[self.frames[i]].kind == ObjKind::Codeunit
                && self.call_stack.get(i).is_some_and(|f| !f.event)
        };
        (codeunit(calling) && codeunit(below)).then(|| self.frames[below])
    }

    /// The caller of the running test method, as the missing-object error names it: "Test Runner - Mgt" where
    /// Microsoft's runner 130450 calls it (errors/error-texts/AzErrorTexts.al:127), the test codeunit on the
    /// TestRunnerHub, where the method has no AL caller (errors/MissingObjectCaller.al Direct_* on the hub of BC 27.5, 28.5 and 29.0).
    pub(crate) fn test_method_caller(&self) -> &str {
        if self.test_on_hub {
            let base = self.test_frame_base();
            return self.frames.get(base).map(|&o| self.engine.program.objects[o].name.as_str()).unwrap_or_default();
        }
        TEST_RUNNER_MGT
    }

    /// Whether the running code is the test method itself, outside a try function: the call stack holds only a
    /// test codeunit.
    pub(crate) fn in_test_method_itself(&self) -> bool {
        self.tx.try_depth == 0
            && self.frames.len() == self.test_frame_base() + 1
            && self.frames.last().is_some_and(|&o| {
                self.engine.program.objects[o]
                    .properties
                    .iter()
                    .any(|(k, v)| k.eq_ignore_ascii_case("Subtype") && v.trim().eq_ignore_ascii_case("Test"))
            })
    }

    /// The missing-object error with the object it names as the caller. The text ends in the emit version of the run's
    /// build, read from its platform artifact (`Engine::emit_version`; assumption
    /// `missing-object-emit-version-from-artifact`: the corpus masks the number, errors/error-texts/AzErrorTexts.al:125).
    /// When the number is not known the error is raised with its pinned code and no text, so only a read of the text is
    /// refused.
    pub(crate) fn missing_object_from(&self, kind: &str, id: i64, caller: &str) -> Signal {
        if let Some(why) = self.missing_may_be_skipped(kind, id) {
            return Signal::unsupported(why);
        }
        let emit_version = match self.engine.emit_version.get() {
            Ok(n) => n,
            Err(why) => {
                return Signal::Error(Box::new(al_builtins::native::unpinned_text_error(
                    "AL:MetadataNotFound",
                    &format!(
                        "the missing-object text: it ends with the emit version of the run's BC build, which is not known ({why})"
                    ),
                )));
            }
        };
        al_builtins::assumptions::assume(al_builtins::assumptions::Assumption::MissingObjectEmitVersionFromArtifact);
        al_error_code(
            &format!(
                "You tried to invoke the {kind} object with the ID {id} from the object {caller}. \
                 An object with that ID does not exist in the current application compiled with emit version {emit_version}."
            ),
            "AL:MetadataNotFound",
        )
    }

    /// Why an object of `kind` and `id` that no loaded app declares may still exist on BC: the run skipped a dependency
    /// app, and the object may be one of its own (al-runner issue 5749). `None`: no app was skipped, or the id is none an
    /// app can declare (0, or the platform's range from 2 000 000 000).
    pub(crate) fn missing_may_be_skipped(&self, kind: &str, id: i64) -> Option<String> {
        let skipped = &self.engine.skipped_apps;
        ((1..2_000_000_000).contains(&id) && !skipped.is_empty()).then(|| {
            format!(
                "{kind} object {id} is in no app that was loaded, and the run skipped the dependency {} (no package with its AL source was found): the object may be one of its own, which BC would find",
                skipped.join(", ")
            )
        })
    }
}

use crate::Signal;
