//! `TestPage.Filter.SetFilter` on an Enum field of a List or Worksheet the test opened with its own OpenView or OpenEdit: which
//! atoms of the text set a filter (probe 8230, corpus branch probe-8230-landing, WorksheetEnumSizes.al: 35 cells, identical on
//! BC 27.5, 28.5 and 29.0; assumption `testfilter-eq-text-open-edit`).
//!
//! The rule, for every Enum size, captions, page shape (List or Worksheet), source (temporary or database) and open mode:
//! - an atom (a part of the text between `|`) that starts with `=` sets no filter, whatever follows it (a name, a caption, an
//!   ordinal, a quote, a blank, nothing, a second `=`); `=Alpha|Beta` drops only the `=` atom and filters `Beta`;
//! - a plain atom is a filter only when it is the caption of a member (the name when the member has none) or an ordinal of
//!   one; a plain atom that names no member is dropped the same way, no error;
//! - a text of which every atom is dropped sets no filter and keeps the filter the field had; a drop reads the view again and
//!   lands like the empty text does (`FilterStep::Landing`).
//!
//! Not measured, so main's answer stays: an atom with an operator (`<>`, `..`, `*`, `@`, `&`, `?`) is parsed as before; an
//! atom that starts with a blank before its `=`; a text that mixes `=` atoms and plain atoms after the first; a drop on a
//! field that a filter of page code is on; a new row the test started with New() or typed into; every other session culture.

use super::filter_eq_text::new_row_unmeasured;
use super::*;
use al_builtins::value::RtType;
use al_data::TableDef;

/// What the rule makes of a text.
pub(super) enum EnumText {
    /// The text is parsed as it is.
    Unchanged,
    /// Every atom is dropped: no filter is set, the filter the field had stays.
    Dropped,
    /// The atoms that stay.
    Replace(String),
}

impl Session {
    /// Whether the field at `pos` of `st` is an Enum field of a List or Worksheet the test opened with its own OpenView or OpenEdit.
    pub(super) fn enum_text_shape(&self, st: &St, table: &TableDef, pos: usize) -> bool {
        let page_type = self.engine.object_facts[st.borrow().object as usize].page_type.clone();
        let s = st.borrow();
        matches!(table.fields[pos].ty, RtType::Enum(_))
            && matches!(page_type, Some(al_ir::PageType::List | al_ir::PageType::Worksheet))
            && (s.test_open_view() || s.test_open_edit())
    }

    /// The atoms of `text` that set a filter on the Enum field at `pos` (`enum_text_shape` holds).
    pub(super) fn enum_text_rule(
        &self,
        st: &St,
        rec: &Rec,
        table: &TableDef,
        pos: usize,
        text: &str,
    ) -> Result<EnumText, Signal> {
        let RtType::Enum(id) = &table.fields[pos].ty else {
            return Ok(EnumText::Unchanged);
        };
        let atoms: Vec<&str> = text.split('|').collect();
        if atoms.iter().all(|a| a.trim().is_empty()) {
            return self.enum_text_dropped(st, rec, pos, text, &atoms);
        }
        if atoms
            .iter()
            .any(|a| a.trim_start().starts_with('=') && !a.starts_with('='))
        {
            return unsupported(format!(
                "TestPage.Filter.SetFilter: the text '{text}' on an Enum field has a blank before a '=' (only a text with the '=' first is measured)"
            ));
        }
        let eq_first = atoms[0].starts_with('=');
        let rest = if eq_first { &atoms[1..] } else { &atoms[..] };
        if !eq_first && atoms.iter().any(|a| a.starts_with('=') || a.is_empty()) {
            return Ok(EnumText::Unchanged);
        }
        if rest.iter().any(|a| a.starts_with('=')) && rest.iter().any(|a| !a.is_empty() && !a.starts_with('=')) {
            return unsupported(format!(
                "TestPage.Filter.SetFilter: the text '{text}' on an Enum field mixes atoms with and without '=' after the first (not measured)"
            ));
        }
        let object = &self.engine.program.objects[*id as usize];
        let language = al_builtins::format::FormatCtx::language(self);
        let members = crate::views::enum_filter_members(object, language)
            .map_err(|e| Signal::unsupported(format!("TestPage.Filter.SetFilter: {e}")))?;
        // `enum_filter_members` lists the captions first, then the names of the values; a value without a caption shows its name.
        let captions = &members[..members.len() - object.enum_values.len()];
        let shown = |atom: &str| {
            captions.iter().any(|(_, c)| c == atom)
                || object.enum_values.iter().any(|(o, n)| {
                    (n == atom && !captions.iter().any(|(co, _)| co == o)) || o.to_string() == atom.trim()
                })
        };
        let sets_filter = |a: &&&str| {
            !a.is_empty() && !a.starts_with('=') && (a.contains(['<', '>', '*', '?', '@', '&', '.']) || shown(a))
        };
        let kept: Vec<&str> = rest.iter().filter(sets_filter).copied().collect();
        if kept.len() == atoms.len() {
            return Ok(EnumText::Unchanged);
        }
        if kept.is_empty() {
            return self.enum_text_dropped(st, rec, pos, text, &atoms);
        }
        al_builtins::assumptions::assume(al_builtins::assumptions::Assumption::TestfilterEqTextOpenEdit);
        Ok(EnumText::Replace(kept.join("|")))
    }

    /// A text of which no atom sets a filter: the filter the field had stays, so it must be the test's own, or none.
    fn enum_text_dropped(
        &self,
        st: &St,
        rec: &Rec,
        pos: usize,
        text: &str,
        atoms: &[&str],
    ) -> Result<EnumText, Signal> {
        let blank = atoms.iter().all(|a| a.trim().is_empty());
        let r = rec.borrow();
        let page_filter = r.filters.iter().any(|f| f.field == pos && f.group == 0)
            && st.borrow().test_typed_filter(&r, pos).is_none();
        if page_filter || new_row_unmeasured(st) {
            return unsupported(format!(
                "TestPage.Filter.SetFilter: the text '{text}' on an Enum field {} (a text of which no atom sets a filter is measured with no filter on the field or the test's own, and not on a new row the test started with New() or typed into)",
                if page_filter {
                    "that a filter of page code is on"
                } else {
                    "on a new row"
                },
            ));
        }
        if !blank {
            al_builtins::assumptions::assume(al_builtins::assumptions::Assumption::TestfilterEqTextOpenEdit);
        }
        Ok(EnumText::Dropped)
    }
}
