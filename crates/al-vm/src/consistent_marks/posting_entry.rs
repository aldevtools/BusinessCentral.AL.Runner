//! The posting entry points from which Microsoft's posting preview tests open a guarded `Codeunit.Run` on the ThreeKey,
//! CodeKeyFirst and NoFilter arms of `preview_args.rs`. The OVP cells of corpus PR 1709 (at 9f6ebb6c3, the head of its
//! branch; `OVP_A3Invt_*` :6154-:7946, `OVP_S2_*` :7962-:9754, `OVP_NoFilter_*` :9770-:11434) measure those arms with the
//! OV kinds on locals, held codeunit globals and temporary records (`other_vars.rs`), but posting code also runs uses no
//! cell measures (other methods and argument counts, other writes, the run codeunit's own globals) after its first mark. On these arms, a run with such uses is served only when it is opened
//! from one of these entry points: the publisher `OnRunPreview` of codeunit 19 "Gen. Jnl.-Post Preview", raised from its
//! `RunPreview`, the subscriber `OnRunPreview` of the posting codeunit's Yes/No codeunit, and the codeunit that subscriber
//! runs. Each is compared by object id, object name and procedure name, and each object must belong to Microsoft's Base
//! Application, by app id. The evidence is the five Microsoft tests that
//! reach them and pass on real BC (assumption `guarded-run-consistent-preview-posting`).
//!
//! Entry point: `Session::posting_entry` (by `Session::preview_run_end`).

use super::RunStart;
use crate::Session;

/// One posting entry point of the Microsoft tests (`Session::posting_entry`).
#[derive(Clone, Copy, PartialEq, Eq, Debug)]
pub(super) enum PostingEntry {
    /// Codeunit 7323 "Whse.-Act.-Post (Yes/No)" runs itself (codeunit 134779, three inventory put-away previews; codeunit
    /// 134778, two inventory pick previews): ThreeKey with Source Type 39 and Invt. Put-away (ordinal 4), or Source Type 37
    /// and Invt. Pick (ordinal 5), only.
    WhseActivity,
    /// Codeunit 5764 "Whse.-Post Shipment (Yes/No)" runs codeunit 5763 "Whse.-Post Shipment" (codeunit 137108,
    /// PreviewPostingWhseShipmentDirectTransferNoFalseDeletionMessage): CodeKeyFirst.
    WhseShipment,
    /// Codeunit 81 "Sales-Post (Yes/No)" runs codeunit 80 "Sales-Post" (codeunit 137050, SalesPreviewDoesNotCommitShipment):
    /// NoFilter.
    Sales,
}

/// The publisher frame, the subscriber and the run codeunit of each entry: (object id, object name, procedure name).
const PUBLISHER: (u32, &str, &str) = (19, "Gen. Jnl.-Post Preview", "OnRunPreview");
const PUBLISHER_CALLER: &str = "RunPreview";
/// An object by id and name.
type Object = (u32, &'static str);
const ENTRIES: [(PostingEntry, Object, Object); 3] = [
    (
        PostingEntry::WhseActivity,
        (7323, "Whse.-Act.-Post (Yes/No)"),
        (7323, "Whse.-Act.-Post (Yes/No)"),
    ),
    (
        PostingEntry::WhseShipment,
        (5764, "Whse.-Post Shipment (Yes/No)"),
        (5763, "Whse.-Post Shipment"),
    ),
    (PostingEntry::Sales, (81, "Sales-Post (Yes/No)"), (80, "Sales-Post")),
];
const SUBSCRIBER: &str = "OnRunPreview";

impl Session {
    /// The posting entry point the guarded run `start` was opened from; `None` for any other frame chain.
    pub(super) fn posting_entry(&self, start: &RunStart) -> Option<PostingEntry> {
        if !self.caller_frames_on_top(start) {
            return None;
        }
        let program = &self.engine.program;
        // Every object of an entry belongs to Microsoft's Base Application, by app id (the dependency of the corpus apps,
        // corpus/tests/al-language-onprem/app.json:29-31).
        let in_base_application = |object: &al_ir::Object| {
            program
                .apps
                .get(object.app as usize)
                .is_some_and(|app| app.id.eq_ignore_ascii_case(al_ir::BASE_APPLICATION_APP_ID))
        };
        let objects = &program.objects;
        let frame = |depth: usize| -> Option<(u32, &str, &str, bool)> {
            let at = start.caller_frame.checked_sub(depth)?;
            let (object, call) = (&objects[*self.frames.get(at)?], self.call_stack.get(at)?);
            if !in_base_application(object) {
                return None;
            }
            Some((
                object.id?,
                object.name.as_str(),
                object.routines[call.routine].name.as_str(),
                call.event,
            ))
        };
        let (caller, publisher, raiser) = (frame(1)?, frame(2)?, frame(3)?);
        let run = &objects[start.run_object];
        if !in_base_application(run) {
            return None;
        }
        let chain_is = publisher == (PUBLISHER.0, PUBLISHER.1, PUBLISHER.2, true)
            && raiser == (PUBLISHER.0, PUBLISHER.1, PUBLISHER_CALLER, false);
        ENTRIES
            .iter()
            .find_map(|&(entry, (sub_id, sub_name), (run_id, run_name))| {
                let measured = chain_is
                    && caller == (sub_id, sub_name, SUBSCRIBER, false)
                    && (run.id, run.name.as_str()) == (Some(run_id), run_name);
                measured.then_some(entry)
            })
    }
}
