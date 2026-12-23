//! Own-area CaptionClass texts (an area that is not a number, resolved by an OnResolveCaptionClass subscriber) of a page's source
//! table fields, on the pages corpus:"CCA Own Area Tests" pins (al-runner issues 7410 and 7431; BC 27, 28 and 29).
//!
//! - The literal texts (corpus:"CCA Own Area Tests"/OwnArea_Issue7410_Card_LiteralCaptionReadTwice `OwnArea_Issue7410_Card_LiteralCaptionReadTwice`): the open of the Card raises
//!   OnResolveCaptionClass for every field of the source table with such a text, in field order, also for the field without a
//!   control (corpus:"CCA Own Area Tests"/OwnArea_Issue7410_Card_LiteralCaptionReadTwice `(CCAOCL|2,1|s)(CCAOCM|2,1|s)`), once per session and text (corpus:"CCA Own Area Tests"/OwnArea_Issue7410_Card_LiteralCaptionReadTwice, the second open raises nothing).
//!   `Caption()` of the control raises nothing, before and after a SetValue (corpus:"CCA Own Area Tests"/OwnArea_Issue7410_Card_LiteralCaptionReadTwice). A first OpenView raises at the open
//!   too (record/captions/WcExtFieldAfterResolve.al:403, :411 `log-open`). Every other page keeps main's path: the caption is
//!   resolved at the first `Caption()` (`read_literal_field_caption`).
//! - An expression (:315-357 `ReadCard`, `ReadList`, :543-583 the Card of issue 7431): the control shows the subscriber's
//!   caption on the Card opened with OpenEdit and the List opened with OpenView. Elsewhere it stays refused
//!   (`expression_plain_caption`).
//!
//! Each path requires every fact of its pin by equality (`own_area_pinned_page`, `own_area_session_pinned`,
//! `own_area_calls_pinned`).
//!
//! Own-area CaptionClass texts on the pages corpus:"CCA Own Area Tests" pins, each gate an
//! allowlist of the pin's facts (page shape `own_area_pinned_page`, session
//! `own_area_session_pinned`, test calls `own_area_calls_pinned`). The literal of every source table
//! field resolved at the open of the pinned Card (al-runner issue 7410), and `Caption()` reading the
//! session's translation afterwards; every other page resolves at the first read
//! (`read_literal_field_caption` in `caption_class.rs`). The subscriber's caption of an expression on
//! the pinned Card and List (al-runner issue 7431). Entry points:
//! `resolve_literal_field_classes_at_open` (by `populate_expressions`),
//! `own_area_control_caption_pinned` (by `control_expression_caption`).

use super::pinned_shape::TestCall;
use super::*;
use al_builtins::page_op::PageMethod;
use al_ir::{ControlKind, PageType};

/// A test call of the pinned sequences: a control's `Caption()` or a value typed into a control.
#[derive(Clone, Copy, PartialEq, Eq)]
enum PinnedCall {
    Caption,
    Write,
}

/// The test calls on the Card of an expression after its open: four reads, a SetValue, a read (:557-569, issue 7431); `ReadCard`
/// makes the first two (:327-331).
const EXPRESSION_CARD_CALLS: [PinnedCall; 6] = [
    PinnedCall::Caption,
    PinnedCall::Caption,
    PinnedCall::Caption,
    PinnedCall::Caption,
    PinnedCall::Write,
    PinnedCall::Caption,
];
/// The test calls on the List of an expression after its open: two reads (:349-353 `ReadList`).
const EXPRESSION_LIST_CALLS: [PinnedCall; 2] = [PinnedCall::Caption, PinnedCall::Caption];

impl Session {
    /// At the first row fill since the open: translate the literal CaptionClass of every field of the source table in field order
    /// through the session's translations (which raise OnResolveCaptionClass for a text the session has not translated yet), with
    /// every dialog and error with a text refused, and keep the caption for the controls over those fields. Later fills do nothing.
    pub(super) fn resolve_literal_field_classes_at_open(&mut self, st: &St) -> Result<(), Signal> {
        if std::mem::replace(&mut st.borrow_mut().literal_classes_checked, true) {
            return Ok(());
        }
        let Some(classes) = self.literal_field_classes_at_open(st) else {
            return Ok(());
        };
        if self.global_language() != 1033 {
            al_builtins::assumptions::assume(al_builtins::assumptions::Assumption::CaptionClassFieldLanguage);
        }
        self.note_own_area_bindings();
        // With an expression beside them the literals wait for the passes that run it (`caption_open_pass`). A control with a
        // CaptionClass of its own keeps the literals first: its place in that order is not measured.
        let engine = self.engine();
        let own_class = (page_of(&engine, st).controls.iter()).any(|c| c.prop("captionclass").is_some());
        let table = self.page_rec(st).borrow().table as usize;
        let expression = (engine.program.objects[table].table.iter().flat_map(|t| &t.fields)).any(|f| {
            (f.properties.iter())
                .any(|(k, raw)| k.eq_ignore_ascii_case("CaptionClass") && crate::recmeta::string_literal(raw).is_none())
        });
        if expression && !own_class {
            st.borrow_mut().open_pass_literals = Some(classes.into());
            return Ok(());
        }
        (classes.iter()).try_for_each(|(pos, class)| self.translate_at_open(st, Some(*pos), class))
    }

    /// The open of page `st` translates `class`, the literal CaptionClass of field `pos` or the text an expression gave (`None`),
    /// and keeps a literal's caption for the controls over the field. A text that raises no event is kept for the session too.
    pub(super) fn translate_at_open(&mut self, st: &St, pos: Option<usize>, class: &str) -> Result<(), Signal> {
        if !super::format::raises_resolve(class) {
            self.keep_unraised_translation(class);
            return Ok(());
        }
        // The pin's subscriber shows no dialog and raises no error; what BC does with one at the open is not measured.
        let (caption, unknown) = self.with_caption_dialogs(CaptionDialogs::Refused, |this| {
            this.caption_class_translate_deferring(class)
        })?;
        // A caption the runtime cannot know is refused where it is read.
        if unknown.is_some() || pos.is_none() {
            return Ok(());
        }
        let engine = self.engine();
        for (idx, c) in page_of(&engine, st).controls.iter().enumerate() {
            if matches!(c.binding, ir::Binding::Field(p) if Some(p) == pos) && c.prop("captionclass").is_none() {
                let mut s = st.borrow_mut();
                s.control_captions.retain(|(i, ..)| *i != idx);
                s.control_captions.push((idx, class.to_string(), caption.clone()));
            }
        }
        Ok(())
    }

    /// The literal CaptionClass texts the open of page `st` translates, with their field positions in field order, when the page
    /// is a Card, not a part, that the test opened with OpenEdit or OpenView, at the open's own fill
    /// (corpus:"CCA Own Area Tests"/OwnArea_Issue7410_Card_LiteralCaptionReadTwice, WcExtFieldAfterResolve.al:403; under another
    /// language than 1033: assumption `caption-class-field-language`). `None` keeps the resolution at the first read: any other
    /// page, no subscriber that could see the events, a bound OnAfterCaptionClassResolve subscriber, and a session that refuses
    /// a translation (the open must not carry that refusal to a test that reads no caption).
    fn literal_field_classes_at_open(&mut self, st: &St) -> Option<Vec<(usize, String)>> {
        let at_open = {
            let s = st.borrow();
            s.host.is_none()
                && (s.test_open_edit() || s.test_open_view())
                && s.tree_calls.is_empty()
                && !s.tree_calls_unknown
        };
        let object = st.borrow().object as usize;
        if !at_open
            || !self.has_source(st)
            || self.engine.object_facts[object].page_type != Some(PageType::Card)
            || !self.foreign_caption_class_subscriber()
            || self.caption_event_bound("onaftercaptionclassresolve")
            || self.caption_class_translate_refusal().is_err()
        {
            return None;
        }
        let table = self.page_rec(st).borrow().table as usize;
        let engine = self.engine();
        let fields = &engine.program.objects[table].table.as_ref()?.fields;
        let classes: Vec<_> = (fields.iter().enumerate())
            .filter_map(|(pos, f)| {
                let (_, raw) = (f.properties.iter()).find(|(k, _)| k.eq_ignore_ascii_case("CaptionClass"))?;
                let class = crate::recmeta::string_literal(raw)?;
                Some((pos, class))
            })
            .collect();
        (classes.iter())
            .any(|(_, class)| super::format::raises_resolve(class))
            .then_some(classes)
    }

    /// Whether a control of page `st` shows the caption a subscriber gave its field's own-area CaptionClass expression: a pinned
    /// Card (`own_area_pinned_page`) the test opened with OpenEdit (CaptionClassOwnArea.al:325, :555) or a pinned List it opened
    /// with OpenView (:347), in the pinned session (`own_area_session_pinned`), after only the pinned test calls
    /// (`EXPRESSION_CARD_CALLS`, `EXPRESSION_LIST_CALLS`). The source table may declare procedures (table 62400's `DynCc` at :110)
    /// but no trigger (:95-115, :117-141).
    pub(super) fn own_area_control_caption_pinned(&mut self, st: &St) -> Result<bool, Signal> {
        let (edit, view) = {
            let s = st.borrow();
            (s.test_open_edit(), s.test_open_view())
        };
        if !self.own_area_session_pinned() {
            return Ok(false);
        }
        let calls: &[PinnedCall] = match self.own_area_pinned_page(st)? {
            Some(PageType::Card) if edit => &EXPRESSION_CARD_CALLS,
            Some(PageType::List) if view => &EXPRESSION_LIST_CALLS,
            _ => return Ok(false),
        };
        let table = self.page_rec(st).borrow().table as usize;
        Ok(self.table_runs_no_trigger(table) && Self::own_area_calls_pinned(st, calls))
    }

    /// Whether page `st` is one of the pages of CaptionClassOwnArea.al (pages 62400 to 62403 at :158-224), every fact required, and
    /// which type: a top-level page that declares PageType (Card or List), SourceTable and UsageCategory = None and nothing else, no
    /// trigger, no action, no page extension and no subscriber; a Card's controls are fields over Rec directly in the content area,
    /// a List's are one repeater with such fields under it, each with ApplicationArea = All alone and no trigger; the source table
    /// declares DataClassification alone (:97, :119, :146), is not temporary, and holds one row (:274-281 `Seed`,
    /// :550-552, :594-596), shown with no filter on its primary key.
    fn own_area_pinned_page(&mut self, st: &St) -> Result<Option<PageType>, Signal> {
        let (top, on_row, object) = {
            let s = st.borrow();
            (s.host.is_none(), s.cursor == Cursor::Row, s.object as usize)
        };
        if !top || !on_row || !self.has_source(st) || !self.page_declares_within(st, &[], &[]) {
            return Ok(None);
        }
        let page_type = {
            let engine = self.engine();
            let page = page_of(&engine, st);
            if !page.triggers.is_empty() || !page.action_areas.is_empty() {
                return Ok(None);
            }
            let page_type = engine.object_facts[object].page_type.clone();
            let type_name = match page_type {
                Some(PageType::Card) => "card",
                Some(PageType::List) => "list",
                _ => return Ok(None),
            };
            let mut props: Vec<(String, String)> = engine.program.objects[object]
                .properties
                .iter()
                .map(|(k, v)| (k.to_ascii_lowercase(), v.trim().to_ascii_lowercase()))
                .filter(|(k, _)| k != "sourcetable")
                .collect();
            props.sort();
            if props
                != [
                    ("pagetype".into(), type_name.into()),
                    ("usagecategory".into(), "none".into()),
                ]
            {
                return Ok(None);
            }
            let field = |c: &ir::Control, parent: Option<usize>| {
                c.kind == ControlKind::Field
                    && c.parent == parent
                    && matches!(c.binding, ir::Binding::Field(_))
                    && c.triggers.is_empty()
                    && matches!(c.props.as_slice(), [(n, ir::PropVal::Lit(v))]
                        if n == "applicationarea" && v.trim().eq_ignore_ascii_case("All"))
            };
            let controls = match page.controls.split_first() {
                None => false,
                Some((repeater, rest)) if page_type == Some(PageType::List) => {
                    repeater.kind == ControlKind::Repeater
                        && repeater.parent.is_none()
                        && repeater.props.is_empty()
                        && repeater.triggers.is_empty()
                        && !rest.is_empty()
                        && rest.iter().all(|c| field(c, Some(0)))
                }
                Some(_) => page.controls.iter().all(|c| field(c, None)),
            };
            if !controls {
                return Ok(None);
            }
            page_type
        };
        let rec = self.page_rec(st);
        let table = rec.borrow().table as usize;
        let table_props = {
            let engine = self.engine();
            let props = &engine.program.objects[table].properties;
            matches!(props.as_slice(), [(k, _)] if k.eq_ignore_ascii_case("DataClassification"))
        };
        if !table_props || rec.borrow().temporary || !self.rec_view_is(st, 0) {
            return Ok(None);
        }
        Ok((self.stored_rows_passing(&rec, Vec::new())? == 1)
            .then_some(page_type)
            .flatten())
    }

    /// The session facts of every corpus:"CCA Own Area Tests" pin: the session language is the default one (`s` at :622), 1033, and
    /// the bindings are the pin's (`own_area_bindings_pinned`).
    fn own_area_session_pinned(&self) -> bool {
        self.global_language() == 1033 && self.own_area_bindings_pinned()
    }

    /// The bindings of every CaptionClassOwnArea.al pin: its one subscriber is static (:65), so the test binds nothing and the
    /// live bindings are the ones its login left (`only_login_bindings`): Base Application's binder, whose subscribers are of
    /// table events, so none is a subscriber of a caption class event the runtime raises (`al_ir::RAISED_CAPTION_CLASS_EVENTS`).
    fn own_area_bindings_pinned(&self) -> bool {
        self.only_login_bindings()
            && al_ir::RAISED_CAPTION_CLASS_EVENTS
                .iter()
                .all(|event| !self.caption_event_bound(&event.to_ascii_lowercase()))
    }

    /// The literal Card serves a session whose bindings are not the pin's (`own_area_bindings_pinned`): corpus PR 1942
    /// (tests/al-language/record/captions/CaptionClassOwnAreaBinding.al:305, :342, :379, :416; tests/al-language-login-session/
    /// LoginCaptionBinding.al:245, :281, :355) measures that the open still raises OnResolveCaptionClass once per field and
    /// subscriber, static subscriber first, and Caption(), Close and FieldCaption raise nothing.
    fn note_own_area_bindings(&self) {
        if !self.own_area_bindings_pinned() {
            al_builtins::assumptions::assume(al_builtins::assumptions::Assumption::OwnAreaCaptionBoundSubscriber);
        }
    }

    /// Whether a manual subscriber of the Caption Class codeunit's `event` (lower case) has a bound instance.
    fn caption_event_bound(&self, event: &str) -> bool {
        let engine = self.engine();
        engine
            .events
            .subscribers_at(crate::events::CAPTION_CLASS, event)
            .is_some_and(|subs| subs.iter().any(|s| s.manual && self.is_bound_object(s.object)))
    }

    /// Whether the test calls on page `st` since it opened, the running one last, are a prefix of `pinned` and every one before
    /// the running one succeeded (`test_calls_all_succeeded`). True before the first call (the open's own fill).
    fn own_area_calls_pinned(st: &St, pinned: &[PinnedCall]) -> bool {
        {
            let s = st.borrow();
            if s.host.is_none() && !s.tree_calls_unknown && s.tree_calls.is_empty() {
                return true;
            }
        }
        let Some(calls) = Self::test_calls_all_succeeded(st) else {
            return false;
        };
        calls.len() <= pinned.len()
            && calls.iter().zip(pinned).all(|(call, want)| {
                matches!(
                    (call, want),
                    (TestCall::Other(PageMethod::Caption), PinnedCall::Caption)
                        | (TestCall::Write(_), PinnedCall::Write)
                )
            })
    }
}
