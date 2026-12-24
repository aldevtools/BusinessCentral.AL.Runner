//! The CaptionClass texts of a page's source table fields at the open of the page (al-runner issues 7410, 7431 and 11286).
//!
//! - The literal texts: the open of the pinned Card translates every one of them in field order, also of a field without a
//!   control; an own-area text raises OnResolveCaptionClass once per session, text and language
//!   (corpus:"CCA Own Area Tests"/OwnArea_Issue7410_Card_LiteralCaptionReadTwice `(CCAOCL|2,1|s)(CCAOCM|2,1|s)`; a first OpenView:
//!   record/captions/WcExtFieldAfterResolve.al:403). `Caption()` of a control then raises nothing. Any other page translates a
//!   literal at the first `Caption()` (`source_class_caption`, `translate_at_open`).
//! - The subscriber's caption of an expression: `own_area_control_caption_pinned` names the Card and the List the corpus pins, each
//!   fact of the pin by equality (`own_area_pinned_page`, `own_area_session_pinned`, `own_area_calls_pinned`); any other page
//!   carries the assumption `caption-class-field-language` (`control_expression_caption`).
//!
//! Entry points: `resolve_literal_field_classes_at_open` (by `populate_expressions`), `note_literal_read` (by
//! `source_class_caption`), `note_own_area_expression` (by `control_expression_caption` and `source_class_caption`).

use super::pinned_shape::TestCall;
use super::state::LiteralClassesAtOpen;
use super::*;
use al_builtins::assumptions::{Assumption, assume};
use al_builtins::page_op::PageMethod;
use al_ir::{ControlKind, PageType};

/// A test call of the pinned sequences: a control's `Caption()` or a value typed into a control.
#[derive(Clone, Copy, PartialEq, Eq)]
enum PinnedCall {
    Caption,
    Write,
}

/// The test calls on the literal Card after its first open (corpus:"CCA Own Area Tests"/OwnArea_Issue7410_Card_LiteralCaptionReadTwice: Caption, Caption, SetValue, Caption;
/// then Close). The second open reads once (corpus:"CCA Own Area Tests"/OwnArea_Issue7410_Card_LiteralCaptionReadTwice).
const LITERAL_CARD_CALLS: [PinnedCall; 4] = [
    PinnedCall::Caption,
    PinnedCall::Caption,
    PinnedCall::Write,
    PinnedCall::Caption,
];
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
        if st.borrow().literal_classes_at_open != LiteralClassesAtOpen::Unchecked {
            return Ok(());
        }
        st.borrow_mut().literal_classes_at_open = LiteralClassesAtOpen::Elsewhere;
        let Some(classes) = self.literal_field_classes_at_open(st) else {
            return Ok(());
        };
        if self.literal_card_pinned(st, &classes)? {
            let revision = self.events.caption_context_revision;
            st.borrow_mut().literal_classes_at_open = LiteralClassesAtOpen::PinnedCard { revision };
            self.note_own_area_bindings();
        }
        let table = self.page_rec(st).borrow().table as usize;
        // With an expression beside them the literals wait for the passes that run it (`caption_open_pass`). A control with a
        // CaptionClass of its own keeps the literals first: its place in that order is not measured.
        let engine = self.engine();
        let own_class = (page_of(&engine, st).controls.iter()).any(|c| c.prop("captionclass").is_some());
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
    /// A literal is translated here on the pinned Card only.
    pub(super) fn translate_at_open(&mut self, st: &St, pos: Option<usize>, class: &str) -> Result<(), Signal> {
        let on_pinned_card = matches!(
            st.borrow().literal_classes_at_open,
            LiteralClassesAtOpen::PinnedCard { .. }
        );
        // BC translates a literal at the open of every page type the local probe of runner PR 11326 measured (BC 28.5).
        // Outside the pinned Card the literal keeps the first `Caption()`: its event at the open would flag passes that are
        // clean without it. Issue 11452 raises it here once the cells are pinned, also for the Card of
        // corpus:"LT WC Ext Caption Resolve"/WcPageOpen_UndisplayedFieldOfTheSameTable, which this does not serve yet.
        if pos.is_some() && !on_pinned_card {
            return Ok(());
        }
        if !super::format::raises_resolve(class) {
            self.keep_unraised_translation(class);
            return Ok(());
        }
        // The pin's subscriber shows no dialog and raises no error; what BC does with one at the open is not measured.
        let kept = self.kept_caption(class).is_some();
        let (caption, unknown) = self.with_caption_dialogs(CaptionDialogs::Refused, |this| {
            this.refuse_caption_class_translate(class)?;
            this.translated_class(class)
        })?;
        // The open of the pinned Card translates like any other reader. Elsewhere the event of an expression's text is the
        // assumption's: a test can tell it only through what a subscriber leaves behind.
        if !kept && !on_pinned_card {
            let language = self.global_language();
            self.pages.open_translations.push((class.to_string(), language));
            if self.caption_subscriber_leaves_effect() {
                assume(Assumption::CaptionClassFieldLanguage);
            }
        }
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

    /// The literal CaptionClass texts the open of page `st` translates, with their field positions in field order, at the open's
    /// own fill, on a page type and way to open it with a cell (`caption_open_cell`); `translate_at_open` chooses which of them
    /// the open translates. `None` keeps the resolution at the first read: any other
    /// page, no subscriber that could see the events, a bound OnAfterCaptionClassResolve subscriber, and a session that refuses
    /// a translation (the open must not carry that refusal to a test that reads no caption).
    fn literal_field_classes_at_open(&mut self, st: &St) -> Option<Vec<(usize, String)>> {
        let at_open = {
            let s = st.borrow();
            s.tree_calls.is_empty() && !s.tree_calls_unknown
        };
        if !at_open
            || !self.has_source(st)
            || self.caption_open_cell(st).is_none()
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

    /// Whether page `st` is the pinned literal Card (corpus:table:"CCA Own Literal Row", corpus:page:"CCA Own Literal Card") at
    /// the open's own fill, every fact required: a pinned Card (`own_area_pinned_page`) opened with OpenEdit
    /// (corpus:"CCA Own Area Tests"/OwnArea_Issue7410_Card_LiteralCaptionReadTwice) or OpenView (WcExtFieldAfterResolve.al:403);
    /// the source table has no code; each of its fields declares nothing or a literal CaptionClass that raises
    /// OnResolveCaptionClass alone (:150-152); the session of the pin (`literal_card_session_pinned`), which holds none of the
    /// texts `classes` under another language.
    fn literal_card_pinned(&mut self, st: &St, classes: &[(usize, String)]) -> Result<bool, Signal> {
        let opened = {
            let s = st.borrow();
            s.test_open_edit() || s.test_open_view()
        };
        let table = self.page_rec(st).borrow().table as usize;
        let held = |s: &Self| {
            (s.caption_translations.iter()).any(|(t, l, _)| *l != 1033 && classes.iter().any(|(_, c)| c == t))
        };
        if !opened || !self.literal_card_session_pinned() || held(self) || !self.table_code_is(table, &[]) {
            return Ok(false);
        }
        let engine = self.engine();
        let fields = (engine.program.objects[table].table.iter()).flat_map(|t| &t.fields);
        // The platform's system fields (ids from 2000000000) are on every table of the pin too.
        let declared = fields
            .filter(|f| f.id < 2_000_000_000)
            .all(|f| match f.properties.as_slice() {
                [] => true,
                [(k, raw)] => {
                    k.eq_ignore_ascii_case("CaptionClass")
                        && crate::recmeta::string_literal(raw).is_some_and(|c| super::format::raises_resolve(&c))
                }
                _ => false,
            });
        // The page shape last: it counts the table's rows.
        Ok(declared && self.own_area_pinned_page(st)? == Some(PageType::Card))
    }

    /// The session facts of the literal Card (CaptionClassOwnArea.al:587-633): language 1033 (`s` at :622), and bindings the pin
    /// has or corpus PR 1942 measures (`note_own_area_bindings`). A bound OnAfterCaptionClassResolve subscriber is in neither.
    fn literal_card_session_pinned(&self) -> bool {
        self.global_language() == 1033 && !self.caption_event_bound("onaftercaptionclassresolve")
    }

    /// Whether a subscriber that a translation raises now (a manual one only while bound) can leave something behind
    /// (`Engine::subscriber_lasting_effect`), as `caption_class_leaves_effect` asks for an expression.
    fn caption_subscriber_leaves_effect(&self) -> bool {
        let engine = self.engine();
        (al_ir::RAISED_CAPTION_CLASS_EVENTS.iter())
            .filter_map(|e| {
                engine
                    .events
                    .subscribers_at(crate::events::CAPTION_CLASS, &e.to_ascii_lowercase())
            })
            .flatten()
            .filter(|s| !s.manual || self.is_bound_object(s.object))
            .any(|s| engine.subscriber_lasting_effect(s).is_some())
    }

    /// `Caption()` of control `idx` over the literal CaptionClass `class` shows the text its open or its first read gave, and
    /// raises nothing. The assumption `caption-class-field-language` carries every read no pin has:
    /// - on the pinned Card a read after another call than `LITERAL_CARD_CALLS`, a language or binding change, or a
    ///   SelectLatestVersion that dropped the translation;
    /// - elsewhere a second read, unless the page has no extension and no subscriber, the language and the bindings are those of
    ///   the first one, and only the calls of `only_caption_reads_or_other_writes` lie between them.
    pub(super) fn note_literal_read(&mut self, st: &St, idx: usize, class: &str) {
        let revision = self.events.caption_context_revision;
        let opened = st.borrow().literal_classes_at_open;
        let pinned = if let LiteralClassesAtOpen::PinnedCard { revision: at_open } = opened {
            self.note_own_area_bindings();
            at_open == revision
                && self.literal_card_session_pinned()
                && self.kept_caption(class).is_some()
                && Self::own_area_calls_pinned(st, &LITERAL_CARD_CALLS)
        } else {
            let subscriptions = self.bound_subscriptions();
            let first = (st.borrow().literal_field_caption_contexts.iter())
                .find(|(i, ..)| *i == idx)
                .cloned();
            match first {
                Some((_, first_revision, bound, from)) => {
                    first_revision == revision
                        && bound == subscriptions
                        && self.unextended_unsubscribed(st)
                        && self.only_caption_reads_or_other_writes(st, idx, from)
                }
                None => {
                    let calls = Self::tree_root(st).0.borrow().tree_calls.len();
                    let context = (idx, revision, subscriptions, calls);
                    st.borrow_mut().literal_field_caption_contexts.push(context);
                    true
                }
            }
        };
        if !pinned {
            assume(Assumption::CaptionClassFieldLanguage);
        }
    }

    /// Whether every test call on the page tree of `st` from position `from` of its call log is a `Caption()` or a value
    /// typed into a control of `st` other than `index`, and none of them failed. False when the log does not tell
    /// (`PageState::tree_calls_unknown`).
    fn only_caption_reads_or_other_writes(&self, st: &St, index: usize, from: usize) -> bool {
        let engine = self.engine();
        let page = page_of(&engine, st);
        let plain_var_control = |j: usize| {
            page.controls.get(j).is_some_and(|c| {
                matches!(c.binding, ir::Binding::Var(_)) && c.triggers.is_empty() && c.ext_triggers.is_empty()
            })
        };
        let (root, part) = Self::tree_root(st);
        let r = root.borrow();
        !r.tree_calls_unknown
            && r.tree_calls.get(from..).is_some_and(|calls| {
                calls.iter().all(|c| {
                    c.part == part
                        && !c.failed
                        && match c.call {
                            TestCall::Other(PageMethod::Caption) => true,
                            TestCall::Write(j) => j != index && plain_var_control(j),
                            _ => false,
                        }
                })
            })
    }

    /// A subscriber's caption of an own-area expression, given at a fill of page `st` or read from it: the assumption
    /// `caption-class-field-language` anywhere but where `own_area_control_caption_pinned` holds.
    pub(super) fn note_own_area_expression(&mut self, st: &St) -> Result<(), Signal> {
        if !self.own_area_control_caption_pinned(st)? {
            assume(Assumption::CaptionClassFieldLanguage);
        }
        Ok(())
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
            assume(Assumption::OwnAreaCaptionBoundSubscriber);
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
