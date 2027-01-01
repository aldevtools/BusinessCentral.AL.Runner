//! Where the places of a Decimal table field come from when AL code formats it: the one answer for `Format` in all its forms
//! and for the `%n` of StrSubstNo, Message and Error. The property rules are the `decimal_field_*` and `auto_format_*`
//! functions of `stmt.rs`; al-builtins `native/format_field_places.rs` and `format_fns.rs` write the text.

use super::*;

/// How the code formats the field.
#[derive(Clone, Copy, PartialEq, Eq)]
pub(super) enum FormatForm {
    /// `Format(Rec.Field)`.
    Plain,
    /// `%n` of StrSubstNo, Message or Error.
    Substitution,
    /// `Format(Rec.Field, Length)` and `Format(Rec.Field, Length, Number)`.
    Number,
    /// `Format(Rec.Field, Length, FormatString)`.
    Text,
}

/// The source of the places.
pub(super) enum DecimalFieldFormat {
    /// No Decimal field with a format of its own, or one whose form keeps the text of a plain Decimal.
    Value,
    /// A combination of properties nobody measured.
    Refused(String),
    /// `min:max` and the mode of `System.FormatDecimalField#1`.
    Places(String, i32),
    /// The record, the field's number and the sixth argument of `System.FormatAutoFormatField#1`.
    Expression(ir::Place, usize, i32),
}

impl Lowerer<'_> {
    pub(super) fn decimal_field_format(&mut self, arg: &SyntaxNode, form: FormatForm) -> DecimalFieldFormat {
        if let Some(why) = self.decimal_field_format_unpinned(arg) {
            return DecimalFieldFormat::Refused(why);
        }
        if matches!(form, FormatForm::Plain | FormatForm::Substitution)
            && let Some((record, pos, kind)) = self.auto_format_field_without_expression(arg)
        {
            return DecimalFieldFormat::Expression(record, pos, kind);
        }
        if let Some((places, mode)) = self.decimal_field_places(arg) {
            let minimum_only = places.ends_with(':');
            let mode = if minimum_only && form == FormatForm::Substitution { 5 } else { mode };
            return DecimalFieldFormat::Places(places, mode);
        }
        if form == FormatForm::Text && !self.format_string_takes_the_expression(arg) {
            return DecimalFieldFormat::Value;
        }
        let beside_places = self.decimal_field_property(arg, "DecimalPlaces").is_some()
            && self
                .decimal_field_property(arg, "AutoFormatExpression")
                .is_some_and(|e| e.starts_with('\''));
        match self.auto_format_expression_field(arg) {
            Some((record, pos, 0)) if beside_places => DecimalFieldFormat::Expression(record, pos, 1),
            Some((record, pos, kind)) => DecimalFieldFormat::Expression(record, pos, kind),
            None => DecimalFieldFormat::Value,
        }
    }

    /// Whether a format string shows the places of the field's AutoFormatExpression: an amount or a unit amount whose expression
    /// is a constant or a field of the row (assumption `decimal-field-places-source`). A procedure and the other types keep the
    /// text of a plain Decimal.
    fn format_string_takes_the_expression(&mut self, arg: &SyntaxNode) -> bool {
        matches!(
            self.decimal_field_property(arg, "AutoFormatType").as_deref(),
            Some("1" | "2")
        ) && self
            .decimal_field_property(arg, "AutoFormatExpression")
            .is_some_and(|e| e.starts_with('\'') || e.ends_with('"') || !e.contains('('))
    }

    /// The value of the property `name`, as written, of the Decimal table field `arg`.
    fn decimal_field_property(&mut self, arg: &SyntaxNode, name: &str) -> Option<String> {
        let Some(Res::Field { table, id: field }) = self.res(arg).cloned() else {
            return None;
        };
        let f = self.members[table].fields.iter().find(|f| f.id == field)?;
        let value = f.properties.iter().find(|(k, _)| k.eq_ignore_ascii_case(name));
        value
            .filter(|_| matches!(f.ty, Ty::Decimal))
            .map(|(_, v)| v.trim().to_string())
    }
}
