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
//!
//! The DocView arms of `preview_run_end` (the Document page's preview, and its Post action) are served with the deep
//! cells' lift shape, their measured uses of the variables that mark (a record method or a buffer write after their
//! `Consistent`) and uses of other variables only from the purchase entry points: the preview's `Purchase` entry, and the
//! Post action's guarded run of codeunit 91 "Purch.-Post (Yes/No)" by the procedure `SendToPosting` of table 38 "Purchase
//! Header" (`Session::purchase_post_entry`), and only when every `Consistent` call and noted use inside the run was made
//! with only frames of Microsoft's apps above its start (`Session::note_use_frames`): a partner subscriber's code is not
//! in the evidence. The deep cells of corpus PR 1709 (`Doc_*_DeepHolders` and
//! `Post_InvoiceCard_DeepHoldersCommitsThenFieldError`, codeunits 88468-88475 :1037-:1349) measure that call structure: a
//! posting codeunit's global entry record that marks, inserts and marks again, and lifts; the Microsoft tests of codeunits
//! 134762 and 134328 that reach these entries pass on real BC (assumption `guarded-run-consistent-preview-purchase`).
//!
//! Entry points: `Session::posting_entry`, `Session::purchase_post_entry` (by `Session::preview_run_end`),
//! `Session::note_use_frames` (by `set_site.rs`, `other_vars.rs` and `Session::set_consistent`).

use super::RunStart;
use crate::Session;

/// One posting entry point of the Microsoft tests (`Session::posting_entry`).
#[derive(Clone, Copy, PartialEq, Eq, Debug)]
pub(super) enum PostingEntry {
    /// Codeunit 7323 "Whse.-Act.-Post (Yes/No)" runs itself (codeunit 134779, three inventory put-away
    /// previews): ThreeKey with Invt. Put-away (ordinal 4) only.
    WhseActivity,
    /// Codeunit 5764 "Whse.-Post Shipment (Yes/No)" runs codeunit 5763 "Whse.-Post Shipment" (codeunit 137108,
    /// PreviewPostingWhseShipmentDirectTransferNoFalseDeletionMessage): CodeKeyFirst.
    WhseShipment,
    /// Codeunit 81 "Sales-Post (Yes/No)" runs codeunit 80 "Sales-Post" (codeunit 137050, SalesPreviewDoesNotCommitShipment):
    /// NoFilter.
    Sales,
    /// Codeunit 91 "Purch.-Post (Yes/No)" runs codeunit 90 "Purch.-Post" (codeunit 134762, the Purchase document previews):
    /// DocView.
    Purchase,
}

/// The publisher frame, the subscriber and the run codeunit of each entry: (object id, object name, procedure name).
const PUBLISHER: (u32, &str, &str) = (19, "Gen. Jnl.-Post Preview", "OnRunPreview");
const PUBLISHER_CALLER: &str = "RunPreview";
/// An object by id and name.
type Object = (u32, &'static str);
const ENTRIES: [(PostingEntry, Object, Object); 4] = [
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
    (
        PostingEntry::Purchase,
        (91, "Purch.-Post (Yes/No)"),
        (90, "Purch.-Post"),
    ),
];
/// The Post action's entry: the table procedure that runs the posting codeunit guarded, and that codeunit.
const POST_CALLER: (u32, &str, &str) = (38, "Purchase Header", "SendToPosting");
const POST_RUN: Object = (91, "Purch.-Post (Yes/No)");
const SUBSCRIBER: &str = "OnRunPreview";

impl Session {
    /// The posting entry point the guarded run `start` was opened from; `None` for any other frame chain.
    pub(super) fn posting_entry(&self, start: &RunStart) -> Option<PostingEntry> {
        let (frame, run) = self.base_frames(start)?;
        let (caller, publisher, raiser) = (frame(1)?, frame(2)?, frame(3)?);
        let chain_is = publisher == (PUBLISHER.0, PUBLISHER.1, PUBLISHER.2, true)
            && raiser == (PUBLISHER.0, PUBLISHER.1, PUBLISHER_CALLER, false);
        ENTRIES
            .iter()
            .find_map(|&(entry, (sub_id, sub_name), (run_id, run_name))| {
                let measured = chain_is && caller == (sub_id, sub_name, SUBSCRIBER, false) && run == (run_id, run_name);
                measured.then_some(entry)
            })
    }

    /// A `Consistent` call or a use noted after a mark happens now: each running guarded run with a frame of an app other
    /// than Microsoft's (`Session::of_microsoft_app`) above its start notes that not only Microsoft's code made its marks
    /// and uses (`GuardedBody::microsoft_code_only`). The purchase entries serve only runs where Microsoft's code made them:
    /// their evidence runs Microsoft's apps only.
    pub(crate) fn note_use_frames(&mut self) {
        let objects = &self.engine.program.objects;
        for i in 0..self.tx.guarded_bodies.len() {
            let body = &self.tx.guarded_bodies[i];
            if !body.microsoft_code_only {
                continue;
            }
            let run_frames = self.frames.get(body.frames_at_start..).unwrap_or_default();
            if run_frames.iter().any(|&o| !self.of_microsoft_app(objects[o].app)) {
                self.tx.guarded_bodies[i].microsoft_code_only = false;
            }
        }
    }

    /// Whether the guarded run `start` is the Post action's run of codeunit 91 "Purch.-Post (Yes/No)" by the procedure
    /// `SendToPosting` of table 38 "Purchase Header", not called as an event subscriber, every object of Microsoft's Base
    /// Application.
    pub(super) fn purchase_post_entry(&self, start: &RunStart) -> bool {
        self.base_frames(start).is_some_and(|(frame, run)| {
            frame(1) == Some((POST_CALLER.0, POST_CALLER.1, POST_CALLER.2, false)) && run == POST_RUN
        })
    }

    /// The frames below the guarded run `start` (`frame(depth)`: object id, object name, procedure name, called as an event
    /// subscriber; `None` past the stack or for an object outside Microsoft's Base Application) and the run codeunit's id and
    /// name; `None` when the frames as the run ended are not those below it as it started, or the run codeunit is outside
    /// the Base Application.
    #[allow(clippy::type_complexity)]
    fn base_frames<'s>(
        &'s self,
        start: &'s RunStart<'_>,
    ) -> Option<(
        impl Fn(usize) -> Option<(u32, &'s str, &'s str, bool)> + 's,
        (u32, &'s str),
    )> {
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
        let frame = move |depth: usize| -> Option<(u32, &'s str, &'s str, bool)> {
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
        let run = &objects[start.run_object];
        if !in_base_application(run) {
            return None;
        }
        Some((frame, (run.id?, run.name.as_str())))
    }
}
