//! `Record.SetFilter` and `FieldRef.SetFilter` with a range without a value on either side (`..`, al-runner issue 8213): BC
//! raises Filter:CSide before it reads the rest of the text, looks at the field's type or asks a filter event subscriber.
//!
//! Pinned for ten field types and four neighbors of `..` alone by corpus:"Filter Dots Only Types"; the entry
//! `set-filter-lone-range` holds the rest. `..` alone on a Text field (`filter::set_filter_text_error`) and on a Date field
//! (the filter parser) are answered elsewhere. Every other caller (SetView, TestPage filters, Query.SetFilter) and text keeps
//! the parser's answer. Entry point: `lone_range_error` (by `check_set_filter_text`, before the parser).

use super::*;
use al_builtins::assumptions::{Assumption, assume};
use al_builtins::filter::BOTH_SIDES_EMPTY;

/// Whether the filter `text` starts with a range without a value on either side, in a measured form: `..` with blanks around it,
/// alone or before `|` or `&`, and the whole texts `....`, `(..)` and `..)`. What follows the `|` or `&` is not read (no value,
/// an operator without a value, a value of another type and a second `..` give the same error), but a placeholder, an unclosed
/// quote and an unclosed parenthesis there are not measured.
fn starts_with_lone_range(text: &str) -> bool {
    if matches!(text, "...." | "(..)" | "..)") {
        return true;
    }
    let Some(rest) = text.trim_start_matches(' ').strip_prefix("..") else {
        return false;
    };
    let rest = rest.trim_start_matches(' ');
    let mut depth = 0i32;
    let closed = rest.chars().all(|c| {
        depth += i32::from(c == '(') - i32::from(c == ')');
        depth >= 0
    }) && depth == 0;
    rest.is_empty()
        || rest.starts_with(['|', '&']) && !rest.contains('%') && rest.matches('\'').count() % 2 == 0 && closed
}

/// The field types of the probe.
fn measured_type(ty: &RtType) -> bool {
    matches!(
        ty,
        RtType::Code(_)
            | RtType::Text(_)
            | RtType::Integer
            | RtType::BigInteger
            | RtType::Decimal
            | RtType::Date
            | RtType::Time
            | RtType::DateTime
            | RtType::Duration
            | RtType::DateFormula
            | RtType::Option(_)
            | RtType::Enum(_)
            | RtType::Boolean
            | RtType::Guid
    )
}

impl Session {
    /// The error of a SetFilter whose text starts with a lone range; `None` leaves the text to the parser. `from_al`: the call is
    /// Record.SetFilter or FieldRef.SetFilter in AL code; `args`: its arguments, the filter text second.
    /// `group`: the filter group of the record. In group 6 BC raises no error and sets no filter
    /// (corpus-pr2754:"Filter Dots Only Types"/SetFilter_FilterGroupSix_NoFilterNoError), which the runtime does not do yet.
    pub(super) fn lone_range_error(
        &self,
        from_al: bool,
        group: i32,
        t: &TableDef,
        pos: usize,
        args: &[Value],
    ) -> Option<Signal> {
        let [_, Value::Text(text) | Value::Code(text)] = args else {
            return None;
        };
        let ty = &t.fields[pos].ty;
        let date_alone = matches!(ty, RtType::Date) && &**text == "..";
        if !(from_al
            && starts_with_lone_range(text)
            && matches!(group, -1..=5 | 7..=12)
            && self.global_language() == 1033
            && measured_type(ty)
            && !date_alone
            && self.measured_field_name(t, pos))
        {
            return None;
        }
        // Also where a cell is pinned: that no `Make...Filter` event is raised for the text is measured by the probe only.
        assume(Assumption::SetFilterLoneRange);
        // The SystemRowVersion field is `timestamp` here too (corpus-pr2754:"Filter Dots Only Types"/SetFilter_DotsOnly_SystemFields).
        Some(self.filter_error_naming(t, &self.error_field_name(t, pos), text, BOTH_SIDES_EMPTY))
    }

    /// Whether `error_field_name` gives the name BC shows for field `pos`. Not for a field with a `CaptionClass`: BC names its
    /// class caption (corpus-pr2754:"Filter Dots Only Types"/SetFilter_DotsOnly_CaptionClass). A caption that a table extension
    /// changes is served in the pinned shape only, one extension that sets a `Caption` where no `CaptionML` is
    /// (corpus:"TableExt Field Modify"/TableExtModify_FieldCaption_AnswersTheExtensionsCaption): the runtime does not merge
    /// `Caption` and `CaptionML`, nor the captions of several extensions, as BC does
    /// (corpus-pr2780:"TableExt Field Modify"/TableExtModify_CaptionAndCaptionML_ErrorTexts). Not measured: a user name system
    /// field (SystemCreatedByUserName and the others).
    fn measured_field_name(&self, t: &TableDef, pos: usize) -> bool {
        let program = &self.engine.program;
        let field = &t.fields[pos];
        let declares = |property: &str| self.field_property(t, pos, property).is_some();
        let mut changes = (crate::table_facts::extensions_of(program, t.object as usize).iter())
            .flat_map(|&ext| &program.objects[ext].modified_fields)
            .filter(|(name, _)| name.eq_ignore_ascii_case(&field.name))
            .flat_map(|(_, properties)| properties)
            .filter(|p| p.eq_ignore_ascii_case("Caption") || p.eq_ignore_ascii_case("CaptionML"));
        let changed = changes.next().is_some();
        !declares("CaptionClass")
            && al_ir::user_name_field_no(field.id).is_none()
            && (!changed || changes.next().is_none() && !declares("CaptionML"))
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn only_the_measured_forms_are_a_lone_range() {
        for text in [
            "..", ".. ", " ..", "  ..  ", "..|1", ".. | 1", " .. & 1", "..|", "..&", "..|..", "..|<>", "..|A*",
            "..|'B'", "..|(1)", "....", "(..)", "..)",
        ] {
            assert!(starts_with_lone_range(text), "{text}");
        }
        for text in [
            "...",
            ".....",
            "..1",
            "1..",
            "..'1'",
            "..<+CM-3D>",
            "..<>",
            "..=",
            "..@",
            "..%1",
            "..(1)",
            "<>..",
            "=..",
            "@..",
            "1|..",
            "|..",
            "((..))",
            "(..)|1",
            "( ..)",
            ".. )",
            ".. ..",
            "\t..",
            "..|%1",
            "..|'B",
            "..|(1",
            "..|1)",
            "..|)1(",
            "",
            "|",
        ] {
            assert!(!starts_with_lone_range(text), "{text}");
        }
    }
}
