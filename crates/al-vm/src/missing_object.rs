//! The missing-object error: "You tried to invoke the <kind> object with the ID <id> from the object <caller>. An object
//! with that ID does not exist in the current application compiled with emit version <n>." The one owner of its text, of
//! the object it names as the caller, and of the refusal when the run skipped a dependency app.
//!
//! The caller BC names is the object of the frame below the calling frame. A call the test method makes itself names
//! Microsoft's runner codeunit "Test Runner - Mgt", which calls the test method under runner 130450, the runner al-runner
//! replays. Entry points: `Session::missing_object`, `Session::missing_object_from`.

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
    /// - The test method itself runs a codeunit, report or xmlport: "Test Runner - Mgt" (errors/error-texts/
    ///   AzErrorTexts.al:127, :564, :574; reports/request-page/P91Run.al:117-165).
    /// - A codeunit procedure that a codeunit procedure called, both above the test codeunit's procedure, makes the call:
    ///   the object of the calling procedure's caller ([`Session::nested_codeunit_caller`]).
    /// - A page at no try depth: the runner (errors/last-error/P70_06RunModalField.al:232).
    /// - Any other frame: the outermost object below the runner, the test codeunit (errors/W5MissingObject.al:26 a
    ///   helper codeunit, :52 a try function; errors/error-texts/AzErrorTexts.al:552 a local procedure, :606 the OnRun of
    ///   a codeunit the test runs). Under a test runner codeunit (ADR-066) its frames are below the test codeunit's.
    fn missing_object_caller(&self, kind: &str) -> &str {
        if matches!(kind, "CodeUnit" | "Report" | "XmlPort") && self.in_test_method_itself() {
            return TEST_RUNNER_MGT;
        }
        if let Some(below) = self.nested_codeunit_caller(kind) {
            return self.engine.program.objects[below].name.as_str();
        }
        if kind == "Page" && self.tx.try_depth == 0 {
            return TEST_RUNNER_MGT;
        }
        let base = self.test_frame_base();
        self.frames.get(base).map(|&o| self.engine.program.objects[o].name.as_str()).unwrap_or_default()
    }

    /// The object of the calling frame's caller, for a call of `kind` at no try depth whose calling frame and the frame
    /// below it are plain codeunit procedures ([`Session::plain_codeunit_procedure`]) and the frame below is not the
    /// test codeunit's frame, which stands at the bottom, right above the runner's frames.
    ///
    /// Pinned: a codeunit, two codeunit procedures above the test method, each of its own codeunit (errors/error-texts/
    /// AzErrorTexts.al:596 PYD_MissingCodeunit_TwoHelpersDeep names "LT PYD Missing Outer"). Every other shape that
    /// passes runs through the assumption `missing-object-caller-nested`.
    fn nested_codeunit_caller(&self, kind: &str) -> Option<usize> {
        let base = self.test_frame_base();
        let calling = self.frames.len().checked_sub(1)?;
        let below = calling.checked_sub(1)?;
        let shape = self.tx.try_depth == 0
            && matches!(kind, "CodeUnit" | "Report" | "Page" | "XmlPort")
            && below > base
            && self.test_codeunit_at(base)
            && (base + 1..=calling).all(|i| self.plain_codeunit_procedure(i));
        if !shape {
            return None;
        }
        let pinned = kind == "CodeUnit" && calling == base + 2 && self.frames[calling] != self.frames[below];
        if !pinned {
            al_builtins::assumptions::assume(al_builtins::assumptions::Assumption::MissingObjectCallerNested);
        }
        Some(self.frames[below])
    }

    /// Whether frame `i` runs a procedure of a codeunit that a procedure called by name: no trigger, no event
    /// publisher's frame, no subscriber an event called and no method an interface call entered.
    fn plain_codeunit_procedure(&self, i: usize) -> bool {
        let object = &self.engine.program.objects[self.frames[i]];
        let (Some(frame), Some(caller)) = (self.call_stack.get(i), i.checked_sub(1).and_then(|c| self.call_stack.get(c)))
        else {
            return false;
        };
        object.kind == ObjKind::Codeunit
            && object.routines.get(frame.routine).is_some_and(|r| !r.is_trigger)
            && !frame.event
            && !caller.event
            && !self.iface_frames.contains(&i)
    }

    /// Whether frame `i` runs a test codeunit (Subtype = Test).
    fn test_codeunit_at(&self, i: usize) -> bool {
        self.frames.get(i).is_some_and(|&o| {
            self.engine.program.objects[o]
                .properties
                .iter()
                .any(|(k, v)| k.eq_ignore_ascii_case("Subtype") && v.trim().eq_ignore_ascii_case("Test"))
        })
    }

    /// Whether the running code is the test method itself, outside a try function: the call stack holds only a
    /// test codeunit.
    pub(crate) fn in_test_method_itself(&self) -> bool {
        self.tx.try_depth == 0
            && self.frames.len() == self.test_frame_base() + 1
            && self.test_codeunit_at(self.test_frame_base())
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
