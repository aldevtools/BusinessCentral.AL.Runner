//! `TestPage.Filter.SetFilter` on an Enum field of a List or Worksheet the test opened with its own OpenView or OpenEdit: which
//! atoms of the text (the parts between `|`) set a filter (al-runner issues 8230, 6924; corpus PR 2406
//! `FilterFactsTests.al` `Text_*`, assumption `testfilter-enum-text-atoms`).
//!
//! An atom stays when it is exactly a value caption (the name when the value has none; a blank caption is a caption like any
//! other: `' '` or the empty atom between two `|`), an ordinal of a value, or one of the operator forms of non-blank captions
//! `<>C`, `C..C`, `>C`, `>=C`, `<C`, `<=C`, `C..`, `..C`, `C&<>C`. A measured other form is dropped: any other blank atom, a
//! quoted blank, another case, quotes or blanks around a caption, a name that is not the caption, `*`, the start of a caption
//! with `*`, `(C)`, and `=` before nothing, a blank, a caption or another word; before an ordinal only on a temporary Worksheet.
//! When no atom stays, no filter is set and no error is raised.
//! A text with an atom of any other form is not this rule's: the caller's answer stays.
//!
//! Which shapes the rule serves is `enum_text_rule`; the reads after the filter are those of every text (`filter_changed`).

use super::filter_eq_text::EqCell;
use super::*;
use al_builtins::filter::{FieldFilter, FilterExpr};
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
    /// Every atom is dropped: the field's filter stays as it was.
    Dropped,
    /// The atoms that stay, joined by `|`, as `filter`. `shown` is what GetFilter reads, when the empty caption stays.
    Replace { filter: String, shown: Option<String> },
}

/// What one atom of the text is.
#[derive(Clone, PartialEq, Eq)]
enum Atom {
    /// It stays, written as this text for the filter parser.
    Kept(String),
    Dropped,
    Unmeasured,
}

/// `text` without one pair of quotes around it.
fn unquoted(text: &str) -> &str {
    ['\'', '"']
        .iter()
        .find_map(|q| text.strip_prefix(*q).and_then(|t| t.strip_suffix(*q)))
        .unwrap_or(text)
}

/// Nothing but blanks, also in quotes.
fn blank(text: &str) -> bool {
    unquoted(text.trim()).trim().is_empty()
}

/// A text without an operator or a wildcard: letters, digits, blanks and quotes, a letter among them.
fn word(text: &str) -> bool {
    text.chars().any(char::is_alphabetic) && text.chars().all(|c| c.is_alphanumeric() || " '\"".contains(c))
}

/// One value of an Enum. `caption` is the name when the value has no caption.
struct Member<'a> {
    ordinal: i32,
    name: &'a str,
    caption: &'a str,
}

/// The values of one Enum, those of its enumextensions included.
struct Members<'a>(Vec<Member<'a>>);

impl<'a> Members<'a> {
    fn of(object: &'a al_ir::Object) -> Self {
        let caption = |o: &i32| object.enum_captions.iter().find(|(c, _)| c == o);
        let member = |(o, name): &'a (i32, String)| Member {
            ordinal: *o,
            name,
            caption: caption(o).map_or(name, |(_, t)| t),
        };
        Members(object.enum_values.iter().map(member).collect())
    }

    fn with_caption(&self, text: &str) -> Option<&Member<'a>> {
        self.0.iter().find(|m| m.caption == text)
    }

    /// A caption an operator takes: the cells put no blank one after an operator but in `<>''` and `<>' '`.
    fn operand(&self, text: &str) -> bool {
        !text.trim().is_empty() && self.with_caption(text).is_some()
    }

    /// The ordinal of `member` as filter text. None when a caption or a name spells it: the parser would read that one.
    fn ordinal_text(&self, member: &Member) -> Option<String> {
        let text = member.ordinal.to_string();
        let spelled = self
            .0
            .iter()
            .any(|m| [m.caption, m.name].iter().any(|t| t.trim() == text));
        (!spelled).then_some(text)
    }

    fn is_ordinal(&self, text: &str) -> bool {
        self.0.iter().any(|m| m.ordinal.to_string() == text)
    }

    fn operator_form(&self, atom: &str) -> bool {
        let after = |prefix: &str| atom.strip_prefix(prefix).is_some_and(|c| self.operand(c));
        ["<>", ">=", "<=", ">", "<", ".."].iter().any(|p| after(p))
            || atom.strip_suffix("..").is_some_and(|c| self.operand(c))
            || ["..", "&<>"].iter().any(|op| {
                atom.split_once(op)
                    .is_some_and(|(a, b)| self.operand(a) && self.operand(b))
            })
    }

    /// `C&=C`, `=C&C` or `<>C&=C`: the whole text sets no filter (corpus PR 2713 `G4_*`).
    fn equals_beside_and(&self, text: &str) -> bool {
        text.split_once('&').is_some_and(|(a, b)| {
            let left = a.strip_prefix("<>").unwrap_or(a);
            match (a.strip_prefix('='), b.strip_prefix('=')) {
                (None, Some(c)) => self.operand(left) && self.operand(c),
                (Some(c), None) => self.operand(c) && self.operand(b),
                _ => false,
            }
        })
    }

    /// The atom `atom` of a text; `alone`: it is the whole text.
    fn atom(&self, atom: &str, alone: bool) -> Atom {
        let ordinal = |m: Option<&Member>| m.and_then(|m| self.ordinal_text(m));
        if let Some(m) = self.with_caption(atom) {
            // The filter parser finds no empty caption and trims a blank one: it gets the ordinal of the value.
            return match atom.trim().is_empty() {
                true => ordinal(Some(m)).map_or(Atom::Unmeasured, Atom::Kept),
                false => Atom::Kept(atom.to_owned()),
            };
        }
        if blank(atom) || (alone && self.equals_beside_and(atom)) {
            return Atom::Dropped;
        }
        if self.is_ordinal(atom) || self.operator_form(atom) {
            return Atom::Kept(atom.to_owned());
        }
        // Both exclude the value with the empty caption, also when another one has the caption ' ' (corpus PR 2713 `G1_B_*`).
        if matches!(atom, "<>''" | "<>' '") {
            return ordinal(self.with_caption("")).map_or(Atom::Unmeasured, |o| Atom::Kept(format!("<>{o}")));
        }
        let any_case = |text: &str| self.0.iter().any(|m| m.caption.eq_ignore_ascii_case(text));
        if let Some(rest) = atom.strip_prefix('=') {
            return match blank(rest) || any_case(rest) || self.is_ordinal(rest) || word(rest) {
                true => Atom::Dropped,
                false => Atom::Unmeasured,
            };
        }
        // Another case, quotes or blanks around a caption or a name, or the name itself.
        let bare = unquoted(atom.trim()).trim().to_lowercase();
        let named = self
            .0
            .iter()
            .any(|m| [m.caption, m.name].iter().any(|t| t.to_lowercase() == bare));
        let wildcard = atom
            .strip_suffix('*')
            .is_some_and(|start| self.0.iter().any(|m| m.caption.starts_with(start)));
        let bracketed = atom
            .strip_prefix('(')
            .and_then(|a| a.strip_suffix(')'))
            .is_some_and(|c| self.operand(c));
        // The end of a quoted text that the split at '|' cut, before `&<>C` (corpus PR 2713 `G2_*`, `'A||B'&<>Released`).
        let cut = atom
            .split_once("&<>")
            .is_some_and(|(w, c)| word(w) && w.matches('\'').count() == 1 && self.operand(c));
        match named || wildcard || bracketed || cut || word(atom) {
            true => Atom::Dropped,
            false => Atom::Unmeasured,
        }
    }

    /// An earlier filter text of the test after which the cells set the next one (corpus PR 2713 `G3_*`).
    fn earlier_measured(&self, text: &str) -> bool {
        self.operand(text.strip_prefix("<>").unwrap_or(text)) || text == "<>''"
    }
}

impl Session {
    /// Whether the cells measure what a filter text of the test does on the field at `pos` of `st`, and what GetFilter reads
    /// after it:
    /// - an Enum field with a control, with an enumextension only on a temporary Worksheet (codeunit "WLE Tests"), without a
    ///   CaptionML or a translation, in session language 1033;
    /// - a Worksheet, or a List without its own OnFindRecord, that the test opened with its own OpenView or OpenEdit, not on
    ///   a new row of New() or typing.
    pub(super) fn enum_text_field(&self, st: &St, rec: &Rec, table: &TableDef, pos: usize) -> bool {
        let opened = {
            let s = st.borrow();
            s.test_open_view() || s.test_open_edit()
        };
        opened && self.enum_field_of_the_cells(st, rec, table, pos)
    }

    /// What GetFilter reads for the list `of` of Enum values when one of them has an empty caption: that one reads empty,
    /// the others as one value of a text (corpus PR 3128 "XA R4F Tests"/GetFilter_T_Procedure_List,
    /// GetFilter_S_Procedure_ListWithText). `None`: any other list.
    pub(super) fn enum_list_with_empty_caption(&self, of: &[FilterExpr]) -> Option<String> {
        let mut empty_seen = false;
        let parts: Option<Vec<String>> = of
            .iter()
            .map(|e| {
                let FilterExpr::Eq(Value::Enum(id, ordinal)) = e else {
                    return None;
                };
                let members = Members::of(&self.engine.program.objects[*id as usize]);
                if members.with_caption("").is_some_and(|m| m.ordinal == *ordinal) {
                    empty_seen = true;
                    return Some(String::new());
                }
                self.filter_text(e).ok()
            })
            .collect();
        parts.filter(|_| empty_seen).map(|p| p.join("|"))
    }

    /// Whether `=rest` on the Enum field at `pos` is a text of a trapped `Run()` (corpus PR 3128 "XA R3 WFM Tests"/Member_*):
    /// `=` and a number, a member's ordinal or not, on an enum without an extension or an empty caption.
    pub(super) fn enum_trapped_ordinal(&self, st: &St, rec: &Rec, table: &TableDef, pos: usize, rest: &str) -> bool {
        let RtType::Enum(id) = &table.fields[pos].ty else {
            return false;
        };
        let members = Members::of(&self.engine.program.objects[*id as usize]);
        // A number as it is written without a sign or a leading zero.
        rest.parse::<u16>().is_ok_and(|n| n.to_string() == rest)
            && members.with_caption("").is_none()
            && !self.engine.program.objects.enum_extended(*id as usize)
            && self.enum_field_of_the_cells(st, rec, table, pos)
    }

    /// The facts of `enum_text_field` but for how the page was opened.
    fn enum_field_of_the_cells(&self, st: &St, rec: &Rec, table: &TableDef, pos: usize) -> bool {
        let RtType::Enum(id) = &table.fields[pos].ty else {
            return false;
        };
        let page_type = &self.engine.object_facts[st.borrow().object as usize].page_type;
        let worksheet = *page_type == Some(al_ir::PageType::Worksheet);
        let extended = self.engine.program.objects.enum_extended(*id as usize);
        // No cell replaces an Enum filter on a List with its own OnFindRecord: main's answer stays there.
        (worksheet || (*page_type == Some(al_ir::PageType::List) && !self.declares(st, "onfindrecord")))
            && (!extended || (worksheet && rec.borrow().temporary))
            && self.engine.program.objects[*id as usize].enum_captions_ml.is_empty()
            && self.enum_source_captions(*id).is_none()
            && al_builtins::format::FormatCtx::language(self) == MEASURED_LANGUAGE
            && !new_row_of_the_test(st)
            && self.has_field_control(st, pos)
    }

    /// Whether `filter` is the one that the test typed, on a field and a page of `enum_text_field`.
    pub(super) fn test_typed_enum_filter(&self, st: &St, rec: &Rec, table: &TableDef, filter: &FieldFilter) -> bool {
        filter.group == 0
            && st.borrow().test_typed_filter(&rec.borrow(), filter.field).is_some()
            && self.enum_text_field(st, rec, table, filter.field)
    }

    /// The atoms of `text` that set a filter on the field at `pos` of `st`. The rule changes a text only when every fact
    /// holds, else the text goes on as it is:
    /// - a field and a page of `enum_text_field`;
    /// - every atom in a measured form;
    /// - no filter on the field, or only the test's own in a measured form;
    /// - for a text with a `=` atom, measured reads after the filter (`only_page_triggers_see_reads`, `extended_reads_measured`);
    /// - a `=` before an ordinal only on a temporary Worksheet (corpus PR 2827 "WLE Tests" `n_ord_base`, `n_ord_ext`).
    ///
    /// A `=` cell that `filter_eq_text.rs` pins stays that module's (no assumption there). An empty text, and a blank one of
    /// which no atom stays, are the caller's: they take the filter off.
    pub(super) fn enum_text_rule(&self, st: &St, rec: &Rec, table: &TableDef, pos: usize, text: &str) -> EnumText {
        let engine = self.engine();
        let RtType::Enum(id) = &table.fields[pos].ty else {
            return EnumText::Unchanged;
        };
        if text.is_empty() || !self.enum_text_field(st, rec, table, pos) {
            return EnumText::Unchanged;
        }
        let list = self.engine.object_facts[st.borrow().object as usize].page_type == Some(al_ir::PageType::List);
        let pinned = text
            .strip_prefix('=')
            .is_some_and(|rest| self.eq_text_measured(st, rec, table, pos, rest, list) == EqCell::Pinned);
        if pinned {
            return EnumText::Unchanged;
        }
        let members = Members::of(&engine.program.objects[*id as usize]);
        let filters = rec.borrow().filters.iter().filter(|f| f.field == pos).count();
        let earlier = {
            let (s, r) = (st.borrow(), rec.borrow());
            s.test_typed_filter(&r, pos)
                .is_some_and(|t| members.earlier_measured(t))
        };
        let atoms: Vec<&str> = text.split('|').collect();
        let equals = atoms.iter().any(|a| a.starts_with('='));
        // `<>C|=C` keeps the `=C` (corpus PR 2713 `G4_*`): the filter parser's answer.
        let operator = atoms.len() > 1 && atoms.iter().any(|a| a.contains(['<', '>']) || a.contains(".."));
        let temporary_worksheet = !list && rec.borrow().temporary;
        let equals_ordinal = |a: &&str| a.strip_prefix('=').is_some_and(|o| members.is_ordinal(o));
        let own_reads = !equals || self.only_page_triggers_see_reads(st);
        let reads = (own_reads || (temporary_worksheet && self.extended_reads_measured(st)))
            && (temporary_worksheet || !atoms.iter().any(equals_ordinal))
            && (!equals || !self.declares(st, "onfindrecord") || self.find_worksheet_lands_at_start(st));
        if !(filters == 0 || (filters == 1 && earlier)) || (equals && operator) || !reads {
            return EnumText::Unchanged;
        }
        let forms: Vec<Atom> = atoms.iter().map(|a| members.atom(a, atoms.len() == 1)).collect();
        if forms.contains(&Atom::Unmeasured) {
            return EnumText::Unchanged;
        }
        let kept = atoms.iter().zip(&forms).filter_map(|(a, f)| match f {
            Atom::Kept(filter) => Some((*a, filter.as_str())),
            _ => None,
        });
        let (written, kept): (Vec<&str>, Vec<&str>) = kept.unzip();
        // GetFilter reads captions: the empty caption between the others, also when the text is its ordinal alone (corpus PR
        // 2713 `WS_EC_*`, `LD_EC_*`, `G1_*`).
        let empty = members.with_caption("").map(|m| m.ordinal.to_string());
        let shown = match written.as_slice() {
            [o] if empty.as_deref() == Some(*o) => Some(String::new()),
            w if w.contains(&"") => Some(w.join("|")),
            _ => None,
        };
        let plain = written.iter().all(|a| members.with_caption(a).is_some());
        let filter = kept.join("|");
        if (shown.is_some() && written.len() > 1 && !plain)
            || (filters > 0 && written.iter().any(|a| a.trim().is_empty()))
            || (filters > 0 && shown.is_some())
            || (!kept.is_empty() && filter == text && shown.is_none())
            || (kept.is_empty() && text.trim().is_empty())
        {
            return EnumText::Unchanged;
        }
        al_builtins::assumptions::assume(al_builtins::assumptions::Assumption::TestfilterEnumTextAtoms);
        if !own_reads {
            al_builtins::assumptions::assume(al_builtins::assumptions::Assumption::TestfilterEqTextExtendedWorksheet);
        }
        match kept.is_empty() {
            true => EnumText::Dropped,
            false => EnumText::Replace { filter, shown },
        }
    }

    /// What GetFilter reads on the field at `pos` while the test's filter with the empty caption is on it
    /// (`EnumText::Replace::shown`).
    pub(super) fn enum_empty_caption_read(&self, st: &St, rec: &Rec, pos: usize) -> Option<String> {
        let (s, r) = (st.borrow(), rec.borrow());
        s.test_typed_filter(&r, pos)?;
        let shown = s.test_filters.iter().find(|t| t.field == pos)?.shown.clone()?;
        al_builtins::assumptions::assume(al_builtins::assumptions::Assumption::TestfilterEnumTextAtoms);
        Some(shown)
    }

    /// Whether `text` on a field of type `ty` is one the cells send after the Boolean filter of a `Hist*` walk: `C`, `=C`,
    /// `<>C`, `<>''`, `C|C` or a word that is no caption, on an Enum field (corpus PR 2713 `G3_*`).
    pub(super) fn enum_text_after_hist(&self, ty: &RtType, text: &str) -> bool {
        let RtType::Enum(id) = ty else {
            return false;
        };
        let members = Members::of(&self.engine.program.objects[*id as usize]);
        let pair = text.split_once('|');
        let measured = text
            .strip_prefix('=')
            .map_or_else(|| members.earlier_measured(text), |c| members.operand(c))
            || pair.is_some_and(|(a, b)| members.operand(a) && members.operand(b))
            || word(text);
        if measured {
            al_builtins::assumptions::assume(al_builtins::assumptions::Assumption::TestfilterEnumTextAtoms);
        }
        measured
    }

    /// Whether a control of the page `st` is bound to the field at `pos` of its Rec.
    fn has_field_control(&self, st: &St, pos: usize) -> bool {
        let engine = self.engine();
        page_of(&engine, st)
            .controls
            .iter()
            .any(|c| c.kind == ir::ControlKind::Field && matches!(c.binding, ir::Binding::Field(f) if f == pos))
    }
}
