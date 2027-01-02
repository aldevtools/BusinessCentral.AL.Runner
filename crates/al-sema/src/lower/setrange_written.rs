//! The id of a `FieldRef.SetRange`, `FieldRef.SetFilter`, `Record.SetRange` or `Record.SetFilter` call by how its values
//! are written. BC converts a value of another type than the field's by it (al-vm `setrange_convert`): a Text into a Guid
//! field raises the Guid format error when it is written as a Text, and the Evaluate error when it is written as a Variant.
//! The catalog id stays for every shape that is not listed here; the VM keeps its conversion for it. A Text, Code or Label
//! value of `Record.SetRange` and `Record.SetFilter` and a `FieldRef.Value()` of `Record.SetFilter` and `FieldRef.SetFilter`
//! take their own ids too (corpus PR 2022, GuidFieldTextFilter.al and GuidFieldTextFilterMore.al): the VM serves a Text into a
//! Guid field by them alone, and a value written in another way keeps the catalog id and its refusal.

use super::*;

/// How the values of a call are written.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
enum Written {
    /// Every value has a plain value type (a number, Boolean, text, date, time, Guid, Duration, Option or Enum).
    Typed,
    /// Every value is a Variant variable or expression (not a `FieldRef.Value()` call).
    Variant,
    /// Plain values and Variants, at least one of each.
    Mixed,
    /// One value, a `FieldRef.Value()` call.
    FieldRefValue,
    /// Two values: a Variant, then a `FieldRef.Value()` call.
    VariantFieldRefValue,
    /// Anything else: a `FieldRef.Value()` call among other values, a FieldRef, a Label (`FieldRef.SetFilter` with one Label
    /// takes its own id), a type not known, or no value.
    Other,
}

impl Lowerer<'_> {
    /// How the values `args` are written.
    fn values_written(&self, args: &[SyntaxNode]) -> Written {
        if let [one] = args
            && self.is_fieldref_value(one)
        {
            return Written::FieldRefValue;
        }
        if let [variant, value] = args
            && !self.is_fieldref_value(variant)
            && matches!(self.ty_of(variant), Ty::Variant)
            && self.is_fieldref_value(value)
        {
            return Written::VariantFieldRefValue;
        }
        if args.is_empty() || args.iter().any(|a| self.is_fieldref_value(a)) {
            return Written::Other;
        }
        let plain = |t: &Ty| {
            matches!(
                t,
                Ty::Integer
                    | Ty::BigInteger
                    | Ty::Decimal
                    | Ty::Boolean
                    | Ty::Text(_)
                    | Ty::Code(_)
                    | Ty::Date
                    | Ty::Time
                    | Ty::DateTime
                    | Ty::Duration
                    | Ty::Guid
                    | Ty::Option(_)
                    | Ty::Enum(_)
            )
        };
        let tys: Vec<Ty> = args.iter().map(|a| self.ty_of(a)).collect();
        let variants = tys.iter().filter(|t| matches!(t, Ty::Variant)).count();
        let plains = tys.iter().filter(|t| plain(t)).count();
        match (variants, plains) {
            (v, 0) if v == tys.len() => Written::Variant,
            (0, p) if p == tys.len() => Written::Typed,
            (v, p) if v + p == tys.len() => Written::Mixed,
            _ => Written::Other,
        }
    }

    /// Whether the value `arg` is a Text, a Code or a Label (the sources corpus PR 2022 measures into a Guid field).
    fn is_text_value(&self, arg: &SyntaxNode) -> bool {
        matches!(self.ty_of(arg), Ty::Text(_) | Ty::Code(_) | Ty::Label)
    }

    /// Whether `value` is a Boolean written as a pinned cell writes it: the by-value parameter `X` of corpus:"LT FRC Probe"/TryBool
    /// (a local variable is the same) or a literal (corpus:"SBT Bool Into Text Tests"/LiteralTrue_Cod). A global, a `var` parameter, a
    /// record field, an array element, a call and an expression keep the id of any typed value.
    fn is_pinned_boolean(&self, value: &SyntaxNode) -> bool {
        matches!(self.ty_of(value), Ty::Boolean)
            && (value.kind() == SyntaxKind::Literal || self.is_local_named_alone(value, false))
    }

    /// The id lowering gives the call `id` with arguments `args`, `None` for the catalog id. Only the shapes the corpus
    /// probes of al-runner issue 8857 (corpus pull requests 1552 and 1677) measure take another id: `FieldRef.SetRange` with
    /// typed, Variant or mixed values or one `FieldRef.Value()`, `FieldRef.SetFilter` with values that
    /// are all typed or all Variants, `Record.SetRange` with one or two Variant values, one `FieldRef.Value()` or a Variant and a
    /// `FieldRef.Value()`, `Record.SetFilter` with Variant values.
    pub(super) fn setrange_written_id(&self, id: &str, args: &[SyntaxNode]) -> Option<&'static str> {
        match (id, args.len()) {
            ("FieldRef.SetRange#1", 1) if self.is_pinned_boolean(&args[0]) => Some("FieldRef.SetRangeBoolean#1"),
            ("FieldRef.SetFilter#1", 2) if self.is_pinned_boolean(&args[1]) => Some("FieldRef.SetFilterBoolean#1"),
            ("FieldRef.SetRange#1", _) => match self.values_written(args) {
                Written::Typed => Some("FieldRef.SetRangeTyped#1"),
                Written::Variant => Some("FieldRef.SetRangeVariant#1"),
                Written::Mixed => Some("FieldRef.SetRangeMixed#1"),
                Written::FieldRefValue => Some("FieldRef.SetRangeFieldRefValue#1"),
                Written::VariantFieldRefValue | Written::Other => None,
            },
            ("FieldRef.SetFilter#1", 2) => match self.values_written(&args[1..]) {
                Written::Typed => Some("FieldRef.SetFilterTyped#1"),
                Written::Variant => Some("FieldRef.SetFilterVariant#1"),
                // One Label (corpus PR 2022 measures it as a source into a Guid field, GuidFieldTextFilter.al).
                Written::Other if matches!(self.ty_of(&args[1]), Ty::Label) => Some("FieldRef.SetFilterLabel#1"),
                // One `FieldRef.Value()` (corpus PR 2022, GuidFieldTextFilterMore.al).
                Written::FieldRefValue => Some("FieldRef.SetFilterFieldRefValue#1"),
                Written::Mixed | Written::VariantFieldRefValue | Written::Other => None,
            },
            ("FieldRef.SetFilter#1", 3..) => match self.values_written(&args[1..]) {
                Written::Typed => Some("FieldRef.SetFilterTyped#1"),
                Written::Variant => Some("FieldRef.SetFilterVariant#1"),
                _ => None,
            },
            ("Record.SetRange#1", 2 | 3) => match self.values_written(&args[1..]) {
                Written::Variant => Some("Record.SetRangeVariant#1"),
                Written::FieldRefValue => Some("Record.SetRangeFieldRefValue#1"),
                Written::VariantFieldRefValue => Some("Record.SetRangeVariantFieldRefValue#1"),
                _ if args.len() == 2 && self.is_text_value(&args[1]) => Some("Record.SetRangeText#1"),
                _ => None,
            },
            ("Record.SetFilter#1", 3..) => match self.values_written(&args[2..]) {
                Written::Variant => Some("Record.SetFilterVariant#1"),
                Written::FieldRefValue => Some("Record.SetFilterFieldRefValue#1"),
                _ if args.len() == 3 && self.is_text_value(&args[2]) => Some("Record.SetFilterText#1"),
                _ => None,
            },
            _ => None,
        }
    }
}
