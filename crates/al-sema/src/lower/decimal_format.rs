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
    /// The record, the field's number and the sixth argument of `System.FormatAutoFormatField#1`: 1 for a constant code with
    /// `DecimalPlaces` beside it, 2 for a procedure under a format string, else what `auto_format_*` gives.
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
            let mode = if minimum_only && form == FormatForm::Substitution {
                5
            } else {
                mode
            };
            return DecimalFieldFormat::Places(places, mode);
        }
        let Some((record, pos, kind)) = self.auto_format_expression_field(arg) else {
            // AutoFormatType 0 reads no expression: a constant one leaves the field a plain Decimal, every digit it has.
            let plain = self.decimal_field_property(arg, "AutoFormatType").as_deref() == Some("0")
                && self
                    .decimal_field_property(arg, "AutoFormatExpression")
                    .is_some_and(|e| e.starts_with('\''));
            return match form {
                FormatForm::Substitution if plain => DecimalFieldFormat::Places("0:".into(), 5),
                _ => DecimalFieldFormat::Value,
            };
        };
        let expression = self
            .decimal_field_property(arg, "AutoFormatExpression")
            .unwrap_or_default();
        let constant = expression.starts_with('\'');
        let kind = match (kind, form) {
            (11, FormatForm::Text) => return DecimalFieldFormat::Value,
            (0, FormatForm::Text) if !constant && expression.ends_with(')') => 2,
            (0, _) if constant && self.decimal_field_property(arg, "DecimalPlaces").is_some() => 1,
            _ => kind,
        };
        DecimalFieldFormat::Expression(record, pos, kind)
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
