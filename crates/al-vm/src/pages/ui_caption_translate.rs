//! `CaptionClassTranslate` of the platform codeunit `UI Helper Triggers`.
//!
//! Pinned by corpus:"LT P114 Global Events"/P114_CaptionClassTranslateCall (`P114_CaptionClassTranslateCall`): the
//! `CaptionClassTranslate` statement raises it with (session language, the class text, the translation before the event), where
//! the translation is the text after the comma for area 3 and the whole text for an unclaimed area or a text with no comma.
//! FieldCaption of a table field raises nothing (corpus:"LT W Pt Observe"/Captions `Captions`, `fieldcap`).
//!
//! Not pinned, so refused when a subscriber would see it: a subscriber that changes `Translation`; the same text translated
//! again; the empty text; a translation that other subscribers (OnResolveCaptionClass, OnAfterCaptionClassResolve) changed
//! (the order of the events is not observable by the pinned cases). Refused whatever the test can see: a subscriber of a
//! dependency app other than the System Application's "Caption Class Impl." (compiled or not; a manual one only while bound).
//! A TestPage control's caption class refuses only while a subscriber can run (`caption_class_translate_refusal`); while a
//! Manual one is listed but not bound it is translated plainly and its text is recorded (`refuse_caption_class_translate`).

use super::*;
use crate::events::UI_HELPER_TRIGGERS;

/// The key and event name of UI Helper Triggers' CaptionClassTranslate in `Registry::unraised_subscriber`.
fn caption_class_translate_event() -> (String, String) {
    let key = crate::events::unraised_key(al_ir::UI_HELPER_CODEUNIT);
    (key, al_ir::CAPTION_CLASS_TRANSLATE.to_ascii_lowercase())
}

impl Session {
    /// FieldCaption's translation of an area 3 class: no UI Helper event.
    pub(crate) fn caption_class_translate_silent(&mut self, text: &str) -> Result<String, Signal> {
        match self.caption_class_translate_unrefused(text)? {
            (caption, None) => Ok(caption),
            (_, Some(why)) => unsupported(why),
        }
    }

    /// Whether the test can see a subscriber of UI Helper Triggers' CaptionClassTranslate ([`Session::unraised_seen`]).
    pub(crate) fn ui_helper_caption_subscriber_listed(&self) -> bool {
        let (key, event) = caption_class_translate_event();
        self.unraised_subscriber_listed(&key, &event).is_some()
    }

    /// Records `text` as [`Session::note_caption_class_translated`] does, when a subscriber of UI Helper Triggers'
    /// CaptionClassTranslate is seen now or can be seen later: a Manual one is seen once any code binds it
    /// ([`Session::unraised_seen`]). A translation of the same text after the bind then answers as a second one.
    pub(crate) fn note_for_caption_subscriber(&mut self, text: &str) {
        let (key, event) = caption_class_translate_event();
        let events = &self.engine.events;
        let listens =
            (events.unraised_subscriber(&key, Some(&event), None, &|u| u.manual || self.unraised_seen(u))).is_some();
        if listens && !text.is_empty() {
            self.note_caption_class_translated(text);
        }
    }

    /// Records that `text` was translated in the session language: the one writer of `ui_caption_translated`.
    pub(crate) fn note_caption_class_translated(&mut self, text: &str) {
        let language = self.global_language();
        if !self
            .ui_caption_translated
            .iter()
            .any(|(t, l)| t == text && *l == language)
        {
            self.ui_caption_translated.push((text.to_string(), language));
        }
    }

    /// The `CaptionClassTranslate(Text)` statement.
    pub(crate) fn caption_class_translate_statement(&mut self, text: &str) -> Result<String, Signal> {
        let event = al_ir::CAPTION_CLASS_TRANSLATE.to_ascii_lowercase();
        // The System Application's "Caption Class Impl." subscribes to raise Caption Class's events, which the runtime raises
        // itself (`caption_class_translate_unrefused`), so it is not run. What any other dependency subscriber does is pinned by
        // no case, whether or not the test can see it: refused (al-runner issue 8470).
        if let Some(s) = self.receiving_dependency_subscriber(UI_HELPER_TRIGGERS, &event, al_ir::CAPTION_CLASS_IMPL) {
            return unsupported(format!(
                "CaptionClassTranslate with the subscriber {s} of a dependency app (what it does is not pinned)"
            ));
        }
        // A subscriber the test cannot see (`Session::unraised_seen`) changes nothing the test can observe: the translation
        // runs as it did before the event was raised (decided without owner review, 2026-10-19,
        // `Registry::unraised_subscriber`).
        let key = crate::events::unraised_key(al_ir::UI_HELPER_CODEUNIT);
        if !self.ui_helper_caption_subscriber_listed() {
            self.note_for_caption_subscriber(text);
            return self.caption_class_translate(text);
        }
        let language = self.global_language();
        if text.is_empty()
            || self
                .ui_caption_translated
                .iter()
                .any(|(t, l)| t == text && *l == language)
        {
            return unsupported(
                "CaptionClassTranslate of the empty text or of a text translated before, with a UI Helper Triggers subscriber (whether the event is raised is not pinned)",
            );
        }
        // A Manual subscriber that is not bound runs no event, so the translation is the plain one (`Session::unraised_active`).
        // The text is recorded all the same: translated again once the subscriber is bound it is refused, as on main.
        if self.unraised_subscriber_active(&key, Some(&event), None).is_none() {
            self.note_caption_class_translated(text);
            return self.caption_class_translate(text);
        }
        let before = match text.split_once(',') {
            Some(("3", rest)) => rest.to_string(),
            _ => text.to_string(),
        };
        let caption = match self.caption_class_translate_unrefused(text)? {
            (caption, None) => caption,
            (_, Some(why)) => return unsupported(why),
        };
        if caption != before {
            return unsupported(
                "CaptionClassTranslate whose translation another subscriber changed, with a UI Helper Triggers subscriber (the order of the events is not pinned)",
            );
        }
        let names: Vec<String> = ["Language", "CaptionExpr", "Translation"]
            .iter()
            .map(|n| n.to_string())
            .collect();
        let mut args = vec![
            Value::Integer(language),
            Value::Text(text.to_string().into()),
            Value::Text(before.clone().into()),
        ];
        let call = crate::dispatch::EventCall {
            object: UI_HELPER_TRIGGERS,
            event: &event,
            element: None,
            isolated: false,
            names: &names,
            sender: None,
        };
        // The platform declares `CaptionExpr: Text[1024]` and `var Translation: Text[1024]` (corpus:"LT W Pt Subs"/CaptionClassTranslate).
        self.events.publisher_var_lens = vec![None, None, Some(1024)];
        self.events.skip_dependency_subscribers = true;
        let raised = self.raise(&call, &mut args);
        self.events.skip_dependency_subscribers = false;
        self.events.publisher_var_lens.clear();
        raised?;
        match &args[2] {
            Value::Text(t) | Value::Code(t) if **t == *before => {}
            _ => {
                return unsupported(
                    "a UI Helper Triggers subscriber changed Translation of CaptionClassTranslate (its effect is not pinned)",
                );
            }
        }
        self.note_caption_class_translated(text);
        Ok(caption)
    }
}
