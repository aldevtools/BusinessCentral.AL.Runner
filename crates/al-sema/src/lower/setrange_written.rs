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
    /// or a pair `is_label_pair` names takes its own id), a type not known, or no value.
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

    /// The kind of the pair of values `args` that corpus PR 1985 measures with a Label into a Guid field (GuidSetFilterShapeCells.al
    /// P4, `%1|%2`): `Some(false)` for two Labels, a Guid and a Label either way round; `Some(true)` for a Text and then a Label.
    fn label_pair(&self, args: &[SyntaxNode]) -> Option<bool> {
        let [a, b] = args else { return None };
        match (self.ty_of(a), self.ty_of(b)) {
            (Ty::Label, Ty::Label) | (Ty::Guid, Ty::Label) | (Ty::Label, Ty::Guid) => Some(false),
            (Ty::Text(_), Ty::Label) => Some(true),
            _ => None,
        }
    }

    /// The id lowering gives the call `id` with arguments `args`, `None` for the catalog id. Only the shapes the corpus
    /// probes of al-runner issue 8857 (corpus pull requests 1552 and 1677) measure take another id: `FieldRef.SetRange` with
    /// typed, Variant or mixed values or one `FieldRef.Value()`, `FieldRef.SetFilter` with one typed or Variant value or more
    /// typed values, `Record.SetRange` with one or two Variant values, one `FieldRef.Value()` or a Variant and a
    /// `FieldRef.Value()`, `Record.SetFilter` with Variant values; `Record.SetFilter` with typed values (corpus PR 1977).
    pub(super) fn setrange_written_id(&self, id: &str, args: &[SyntaxNode]) -> Option<&'static str> {
        // A Label in a pair (corpus PR 1985, GuidSetFilterShapeCells.al Rec_P4_*, Fr_P4_*): its own id, the Text then Label one apart.
        let pair = match (id, args.len()) {
            ("FieldRef.SetFilter#1", 3) => self
                .label_pair(&args[1..])
                .map(|t| (t, "FieldRef.SetFilterLabel#1", "FieldRef.SetFilterTextLabel#1")),
            ("Record.SetFilter#1", 4) => self
                .label_pair(&args[2..])
                .map(|t| (t, "Record.SetFilterLabel#1", "Record.SetFilterTextLabel#1")),
            _ => None,
        };
        if let Some((text_first, label, text_label)) = pair {
            return Some(if text_first { text_label } else { label });
        }
        match (id, args.len()) {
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
                // One Text or Code value is main's (corpus PR 2022); a Label keeps its own id, since corpus PR 1985 measures no Label
                // into a Guid field next to a padded text; `Record.SetFilterTyped#1` takes every other typed value.
                _ if args.len() == 3 && matches!(self.ty_of(&args[2]), Ty::Label) => Some("Record.SetFilterLabel#1"),
                _ if args.len() == 3 && self.is_text_value(&args[2]) => Some("Record.SetFilterText#1"),
                Written::Typed => Some("Record.SetFilterTyped#1"),
                _ => None,
            },
            _ => None,
        }
    }
}
