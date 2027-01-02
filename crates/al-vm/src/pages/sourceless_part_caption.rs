//! The caption `TestPart.Caption()` reads on a part whose page has no source table, where it is not the text in force on the
//! part page. Entry: `sourceless_part_hides_caption` (by `part_caption`, `part_caption.rs`).
//!
//! Evidence (assumption `sourceless-part-caption` until it is pinned), the same on BC 28.5 and 29.0: probe
//! testpage/parts/SourcelessPartCaption.al, "TP SPC Tests" (corpus branch sourceless-part-caption, no pull request yet).
//! The part shows its declared caption (its Caption, else its CaptionML's ENU text, else its name; the Caption of a page
//! extension before these) whatever the host is, however it opened and whatever was called before the read (`<host>_<route>_PartCaption_IsDeclared`, `Card*_After*_PartCaption_IsDeclared`):
//! - a `CurrPage.Caption` the part sets is never shown, in OnInit, OnOpenPage, OnAfterGetRecord, OnAfterGetCurrRecord, an
//!   action, a field's OnValidate, a procedure the host calls or an extension's trigger, nor one the host sets on
//!   `CurrPage.<part>.Page` (`PartCaption_Set*`, `*_AfterPartSetCaptionAction_*`, `*_AfterHostCallsPartProcedure_*`,
//!   `*_AfterHostSetsPartCaption_*`);
//! - on a RoleCenter host the test opened with OpenEdit or OpenView the same (`RoleCenter_*_PartCaption_IsDeclared`);
//! - an empty Caption shows the page's name (`PartCaption_EmptyCaption_IsThePageName`).
//!
//! These keep main's path: a host whose View or Edit action switched its mode (after View the set caption shows,
//! `*_AfterHostViewAction_PartCaption_IsTheSetOne`), a RoleCenter host opened another way, a Card page as a part, a
//! caption a translation file could change, and a part with a DataCaptionExpression, which is refused (BC shows its value
//! alone, on a RoleCenter host the declared caption, and evaluates it a number of times no rule here gives). A CaptionML in
//! another language than English shows that language's text (`PartCaption_German_CaptionML_IsTheGermanText`): the shapes that
//! stopped the run refuse it, the others keep main's ENU text.

use super::*;

impl Session {
    /// Whether part `st` has no source table and is on a measured shape where the page's caption in force is not what its
    /// host shows: the page's code assigned one, or the declared one is empty.
    pub(super) fn sourceless_part_hides_caption(&self, st: &St) -> Result<bool, Signal> {
        if self.has_source(st) {
            return Ok(false);
        }
        let engine = self.engine();
        let s = st.borrow();
        let Some(host) = s.host.as_ref().and_then(|(h, _)| h.upgrade()) else {
            return Ok(false);
        };
        let h = host.borrow();
        let object = s.object as usize;
        let host_measured = match engine.object_facts[h.object as usize].page_type_lower() {
            "card" | "document" | "listplus" | "list" | "worksheet" | "navigatepage" | "standarddialog" => true,
            "rolecenter" => Self::opened_by_test_for_edit_or_view(&h),
            _ => false,
        };
        let measured = h.host.is_none()
            && h.open
            && !h.mode_switched_since_open
            && host_measured
            && matches!(
                engine.object_facts[object].page_type_lower(),
                "cardpart" | "listpart" | "list"
            );
        Ok(measured
            && !self.caption_ml_in_force(object)
            && (s.caption.is_some()
                || (self.declared_page_caption(object).is_empty() && !self.extension_decides_caption(object)))
            && effective_prop(&engine, object, "DataCaptionExpression")?.is_none())
    }

    /// Whether page `object` takes its caption from a CaptionML that may hold a text for the language in force, which is not
    /// English: the page's ENU text is not what BC shows then.
    fn caption_ml_in_force(&self, object: usize) -> bool {
        al_builtins::format::FormatCtx::language(self) != 1033
            && self.engine.program.objects[object]
                .properties
                .iter()
                .any(|(k, _)| k.eq_ignore_ascii_case("CaptionML"))
    }

    /// Refuses the caption of part page `object`, which has no source table, where its CaptionML may hold the text of
    /// another language ("TP SPC Tests"/PartCaption_German_CaptionML_IsTheGermanText reads the German text).
    pub(super) fn refuse_sourceless_caption_ml(&self, object: usize) -> Result<(), Signal> {
        if self.caption_ml_in_force(object) {
            return unsupported(
                "the caption of a part with CaptionML in another language than English (not implemented)",
            );
        }
        Ok(())
    }

    /// The caption a part shows for `declared`: an empty one on a page without a source table shows the page's name
    /// ("TP SPC Tests"/PartCaption_EmptyCaption_IsThePageName, PartCaption_ListPartEmptyCaption_IsThePageName).
    pub(super) fn named_when_empty(&self, st: &St, declared: String) -> String {
        if !declared.is_empty() || self.has_source(st) {
            return declared;
        }
        self.engine.program.objects[st.borrow().object as usize].name.clone()
    }
}
