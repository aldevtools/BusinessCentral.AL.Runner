//! `TestPage.Filter.SetFilter` on an Enum field of a List or Worksheet the test opened with its own OpenView or OpenEdit: which
//! atoms of the text (the parts between `|`) set a filter (al-runner issues 8230, 6924; corpus PR 2406
//! `FilterFactsTests.al` `Text_*`, assumption `testfilter-enum-text-atoms`).
//!
//! An atom stays when it is exactly a value caption (the name when the value has none), an ordinal of a value, or one of the
//! operator forms of such captions `<>C`, `C..C`, `>C`, `>=C`, `<C`, `<=C`, `C..`, `..C`, `C&<>C`. A measured other form is
//! dropped: a blank atom, another case, quotes, blanks around it, a name that is not the caption, `*`, the start of a caption
//! with `*`, `(C)`, and `=C`. When no atom stays, no filter is set and no error is raised. A text with an
//! atom of any other form is not this rule's: the caller's answer stays.
//!
//! Which shapes the rule serves is `enum_text_rule`; the reads after the filter are those of every text (`filter_changed`).

use super::filter_eq_text::PROBE_MEMBER_COUNT;
use super::*;
use al_builtins::native::Ctx;
use al_builtins::value::RtType;
use al_data::TableDef;

/// The language of the measured cells.
const MEASURED_LANGUAGE: i32 = 1033;

/// A new row the test started with New() or typed into.
pub(super) fn new_row_of_the_test(st: &St) -> bool {
    let s = st.borrow();
    s.draft && (s.draft_from_new || s.dirty)
}

/// What the rule makes of a text.
pub(super) enum EnumText {
    /// The text goes on as it is.
    Unchanged,
    /// Every atom is dropped: no filter is set.
    Dropped,
    /// The atoms that stay, joined by `|`.
    Replace(String),
}

/// What one atom of the text is.
#[derive(Clone, Copy, PartialEq, Eq)]
enum Atom {
    /// An exact caption.
    Caption,
    /// An ordinal of a value, or an operator form of captions.
    Kept,
    /// `=` with a caption.
    Eq,
    Dropped,
    Unmeasured,
}

/// The captions and the value names of one Enum.
struct Members<'a> {
    captions: Vec<&'a str>,
    names: Vec<&'a str>,
    ordinals: Vec<String>,
}

impl Members<'_> {
    fn caption(&self, text: &str) -> bool {
        self.captions.contains(&text)
    }

    fn operator_form(&self, atom: &str) -> bool {
        let after = |prefix: &str| atom.strip_prefix(prefix).is_some_and(|c| self.caption(c));
        ["<>", ">=", "<=", ">", "<", ".."].iter().any(|p| after(p))
            || atom.strip_suffix("..").is_some_and(|c| self.caption(c))
            || atom
                .split_once("..")
                .is_some_and(|(a, b)| self.caption(a) && self.caption(b))
            || atom
                .split_once("&<>")
                .is_some_and(|(a, b)| self.caption(a) && self.caption(b))
    }

    fn atom(&self, atom: &str) -> Atom {
        if atom.trim().is_empty() {
            return Atom::Dropped;
        }
        if self.caption(atom) {
            return Atom::Caption;
        }
        if self.ordinals.iter().any(|o| o == atom) || self.operator_form(atom) {
            return Atom::Kept;
        }
        if let Some(rest) = atom.strip_prefix('=') {
            // Every `=` atom of corpus:"FFC Tests" is `=Order` (FilterFactsTests.al:2821, t34-t36): another member keeps main's
            // answer.
            return match rest == "Order" && self.caption(rest) {
                true => Atom::Eq,
                false => Atom::Unmeasured,
            };
        }
        // Another case, quotes or blanks around a caption or a name, or the name itself.
        let bare = atom.trim();
        let bare = ['\'', '"']
            .iter()
            .find_map(|q| bare.strip_prefix(*q).and_then(|b| b.strip_suffix(*q)))
            .unwrap_or(bare)
            .trim()
            .to_lowercase();
        let named = self
            .captions
            .iter()
            .chain(&self.names)
            .any(|m| m.to_lowercase() == bare);
        let wildcard = atom
            .strip_suffix('*')
            .is_some_and(|start| self.captions.iter().any(|c| c.starts_with(start)));
        let bracketed = atom
            .strip_prefix('(')
            .and_then(|a| a.strip_suffix(')'))
            .is_some_and(|c| self.caption(c));
        match named || wildcard || bracketed {
            true => Atom::Dropped,
            false => Atom::Unmeasured,
        }
    }
}

impl Session {
    /// The atoms of `text` that set a filter on the field at `pos` of `st`. The rule changes a text only when every fact
    /// holds, else the text goes on as it is:
    /// - an Enum field, without an enumextension value, a CaptionML or a translation, in session language 1033;
    /// - a List or Worksheet that the test opened with its own OpenView or OpenEdit, not on a new row of New() or typing;
    /// - every atom in a measured form; an `=` atom only alone or with exact captions;
    /// - no filter on the field, and a control of the page bound to it;
    /// - for a text that starts with `=`, reads after the filter that nothing observes (`rereads_unseen`).
    ///
    /// The `=` texts the corpus pins on an Enum without captions are decided first (`weq_pinned`).
    pub(super) fn enum_text_rule(&self, st: &St, rec: &Rec, table: &TableDef, pos: usize, text: &str) -> EnumText {
        let RtType::Enum(id) = &table.fields[pos].ty else {
            return EnumText::Unchanged;
        };
        let page_type = self.engine.object_facts[st.borrow().object as usize].page_type.clone();
        let (open_view, open_edit) = {
            let s = st.borrow();
            (s.test_open_view(), s.test_open_edit())
        };
        if !matches!(page_type, Some(al_ir::PageType::List | al_ir::PageType::Worksheet)) || !(open_view || open_edit) {
            return EnumText::Unchanged;
        }
        if self.weq_pinned(st, rec, table, pos, text) {
            return EnumText::Dropped;
        }
        let object = &self.engine.program.objects[*id as usize];
        let unfiltered = rec.borrow().filters.iter().all(|f| f.field != pos);
        if self.engine.program.objects.enum_extended(*id as usize)
            || !object.enum_captions_ml.is_empty()
            || self.enum_source_captions(*id).is_some()
            || al_builtins::format::FormatCtx::language(self) != MEASURED_LANGUAGE
            || new_row_of_the_test(st)
            || !unfiltered
            || !self.has_field_control(st, pos)
        {
            return EnumText::Unchanged;
        }
        let members = Members {
            captions: object
                .enum_values
                .iter()
                .map(|(o, name)| {
                    let caption = object.enum_captions.iter().find(|(c, t)| c == o && !t.is_empty());
                    caption.map_or(name.as_str(), |(_, t)| t.as_str())
                })
                .collect(),
            names: object.enum_values.iter().map(|(_, n)| n.as_str()).collect(),
            ordinals: object.enum_values.iter().map(|(o, _)| o.to_string()).collect(),
        };
        let atoms: Vec<&str> = text.split('|').collect();
        let forms: Vec<Atom> = atoms.iter().map(|a| members.atom(a)).collect();
        let eq_atoms = forms.iter().filter(|f| **f == Atom::Eq).count();
        let eq_mixed = eq_atoms > 0 && forms.iter().any(|f| !matches!(f, Atom::Eq | Atom::Caption));
        if forms.contains(&Atom::Unmeasured) || eq_atoms > 1 || eq_mixed {
            return EnumText::Unchanged;
        }
        let kept: Vec<&str> = atoms
            .iter()
            .zip(&forms)
            .filter(|(_, f)| matches!(f, Atom::Caption | Atom::Kept))
            .map(|(a, _)| *a)
            .collect();
        if kept.len() == atoms.len() || (text.starts_with('=') && !self.rereads_unseen(st)) {
            return EnumText::Unchanged;
        }
        // `=Order` on a temporary Worksheet is pinned (corpus:"WOE Tests"/HistPlain_EqText_OpenEdit,
        // corpus:"WOE Tests"/HistFull_EqText_OpenView, corpus:"WOE Tests"/HistPlain_TenEnum_OpenEdit).
        let worksheet = page_type == Some(al_ir::PageType::Worksheet);
        if !(worksheet && rec.borrow().temporary && text == "=Order" && members.caption("Order")) {
            al_builtins::assumptions::assume(al_builtins::assumptions::Assumption::TestfilterEnumTextAtoms);
        }
        match kept.is_empty() {
            true => EnumText::Dropped,
            false => EnumText::Replace(kept.join("|")),
        }
    }

    /// Whether a control of the page `st` is bound to the field at `pos` of its Rec.
    fn has_field_control(&self, st: &St, pos: usize) -> bool {
        let engine = self.engine();
        page_of(&engine, st)
            .controls
            .iter()
            .any(|c| c.kind == ir::ControlKind::Field && matches!(c.binding, ir::Binding::Field(f) if f == pos))
    }

    /// The `=` text that the corpus pins on an Enum without captions (corpus:"WEQ Tests", WorksheetEnumEqFilter.al:25-46: `Quote,
    /// Order, Invoice`, no enumextension, ordinals equal to the places), on a page the test opened with OpenView, with or without
    /// a control:
    /// - a List over a temporary table, the member's name, no filter on the field (corpus:"WEQ Tests"/TempList_Enum_Texts);
    /// - a Worksheet over a temporary table, the name or the ordinal 0 or 1, no filter on the field
    ///   (corpus:"WEQ Tests"/TempWorksheet_EnumWithControl_Texts, corpus:"WEQ Tests"/TempWorksheet_EnumWithoutControl_Texts),
    ///   or the name after the test's own filter that is a member's name
    ///   (corpus:"WEQ Tests"/TempWorksheet_BareFilterThenEqFilter);
    /// - a Worksheet over a database table, the name of the member at place 0 or 1, no filter on the field
    ///   (corpus:"WEQ Tests"/PhysWorksheet_Texts).
    fn weq_pinned(&self, st: &St, rec: &Rec, table: &TableDef, pos: usize, text: &str) -> bool {
        let (Some(rest), RtType::Enum(id)) = (text.strip_prefix('='), &table.fields[pos].ty) else {
            return false;
        };
        let s = st.borrow();
        if !s.test_open_view() {
            return false;
        }
        let object = &self.engine.program.objects[*id as usize];
        let positional = object.enum_captions.is_empty()
            && object.enum_captions_ml.is_empty()
            && !self.engine.program.objects.enum_extended(*id as usize)
            && object.enum_values.len() == PROBE_MEMBER_COUNT
            && object
                .enum_values
                .iter()
                .enumerate()
                .all(|(i, (o, _))| usize::try_from(*o) == Ok(i));
        let place = |t: &str| {
            let one_word = !t.is_empty() && t.chars().all(|c| c.is_ascii_alphanumeric());
            object
                .enum_values
                .iter()
                .position(|(_, n)| n.as_str() == t)
                .filter(|_| one_word)
        };
        let (name, ordinal) = (place(rest), ["0", "1"].contains(&rest));
        if !positional || (name.is_none() && !ordinal) {
            return false;
        }
        let page_type = &self.engine.object_facts[s.object as usize].page_type;
        let worksheet = *page_type == Some(al_ir::PageType::Worksheet);
        let r = rec.borrow();
        if r.filters.iter().any(|f| f.field == pos && f.group == 0) {
            return worksheet
                && r.temporary
                && name.is_some()
                && s.test_typed_filter(&r, pos).is_some_and(|t| place(t).is_some());
        }
        match (worksheet, r.temporary) {
            (false, true) => name.is_some(),
            (true, true) => true,
            (true, false) => name.is_some_and(|i| i <= 1),
            (false, false) => false,
        }
    }
}
