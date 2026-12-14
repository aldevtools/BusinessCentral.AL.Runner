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

    /// The source of the value `arg` of a SetFilter call, as the cells of corpus PR 1985 write their values
    /// (GuidSetFilterTextCells.al, GuidSetFilterMixedCells.al, GuidSetFilterShapeCells.al), and whether it is a Guid:
    /// - `V`: a Text or Code named alone that is a local variable or a by-value parameter of the routine (the parameter `X` of
    ///   "GSL Helper".TryRecTxt and TryRecCode, the locals `V1` and `V2` of TryRecP2_PlainTxt_TxtB22), or a Guid named alone that
    ///   is a local variable (`V1` of TryRecP2_GuidVar_CodeB22);
    /// - `L`: a text literal (TryRecLit);
    /// - `B`: a Label (`V2` of TryRecP4_Txt_LblB11).
    ///
    /// `None` for every other value: a global, a `var` parameter, a field, a call, an array element and an expression.
    ///
    /// `locals_only`: a Text or Code that is a by-value parameter is no source (the filter text `<>%1&<>%2`, corpus PR 2257,
    /// whose cells hold their values in local variables).
    fn value_source(&self, arg: &SyntaxNode, locals_only: bool) -> Option<(char, bool)> {
        let declared = |n: &String| self.local_var_section_names.contains(n.as_str());
        let by_value = |n: &String| {
            self.locals
                .get(n)
                .is_some_and(|&l| self.var_params.get(l) == Some(&false))
        };
        let named = arg.kind() == SyntaxKind::NameRef;
        let local = |with_param: bool| {
            named && matches!(self.res(arg), Some(Res::Local(n)) if declared(n) || (with_param && by_value(n)))
        };
        match self.ty_of(arg) {
            Ty::Label if named => Some(('B', false)),
            Ty::Text(_) | Ty::Char if arg.kind() == SyntaxKind::Literal => Some(('L', false)),
            Ty::Text(_) | Ty::Code(_) if local(!locals_only) => Some(('V', false)),
            Ty::Guid if local(false) => Some(('V', true)),
            _ => None,
        }
    }

    /// The id of a `Record.SetFilter` or `FieldRef.SetFilter` call with one or two values that all have a source
    /// `value_source` names, at least one of them no Guid: `<receiver>.SetFilterSrc<sources>#1` (al-builtins
    /// `builtin_id::SETFILTER_SRC`, which maps it back to the id the rules below give the call). The VM serves the cells of
    /// corpus PR 1985 by it (al-vm `setrange_convert/guid_setfilter.rs`); every other reader sees the id of the rules below.
    /// One Label of `FieldRef.SetFilter` keeps `FieldRef.SetFilterLabel#1`, which names its source already. A pair of a
    /// literal and a Label has no cell and no id.
    fn setfilter_source_id(&self, id: &str, args: &[SyntaxNode]) -> Option<&'static str> {
        let (record, filter, values) = match (id, args.len()) {
            ("Record.SetFilter#1", 3 | 4) => (true, &args[1], &args[2..]),
            ("FieldRef.SetFilter#1", 2 | 3) => (false, &args[0], &args[1..]),
            _ => return None,
        };
        // Two values are measured with a filter text literal alone (corpus PR 1985 `%1|%2`, corpus PR 2257 `<>%1&<>%2`).
        if values.len() == 2 && filter.kind() != SyntaxKind::Literal {
            return None;
        }
        let locals_only = filter.text().to_string() == "'<>%1&<>%2'";
        let sources = values
            .iter()
            .map(|a| self.value_source(a, locals_only))
            .collect::<Option<Vec<_>>>()?;
        if sources.iter().all(|&(_, guid)| guid) {
            return None;
        }
        let codes: String = sources.iter().map(|&(c, _)| c).collect();
        Some(match (record, codes.as_str()) {
            (true, "V") => "Record.SetFilterSrcV#1",
            (true, "L") => "Record.SetFilterSrcL#1",
            (true, "B") => "Record.SetFilterSrcB#1",
            (true, "VV") => "Record.SetFilterSrcVV#1",
            (true, "VL") => "Record.SetFilterSrcVL#1",
            (true, "LV") => "Record.SetFilterSrcLV#1",
            (true, "LL") => "Record.SetFilterSrcLL#1",
            (true, "BB") => "Record.SetFilterSrcBB#1",
            (true, "VB") => "Record.SetFilterSrcVB#1",
            (true, "BV") => "Record.SetFilterSrcBV#1",
            (false, "V") => "FieldRef.SetFilterSrcV#1",
            (false, "L") => "FieldRef.SetFilterSrcL#1",
            (false, "VV") => "FieldRef.SetFilterSrcVV#1",
            (false, "VL") => "FieldRef.SetFilterSrcVL#1",
            (false, "LV") => "FieldRef.SetFilterSrcLV#1",
            (false, "LL") => "FieldRef.SetFilterSrcLL#1",
            (false, "BB") => "FieldRef.SetFilterSrcBB#1",
            (false, "VB") => "FieldRef.SetFilterSrcVB#1",
            (false, "BV") => "FieldRef.SetFilterSrcBV#1",
            _ => return None,
        })
    }

    /// The id lowering gives the call `id` with arguments `args`, `None` for the catalog id. Only the shapes the corpus
    /// probes of al-runner issue 8857 (corpus pull requests 1552 and 1677) measure take another id: `FieldRef.SetRange` with
    /// typed, Variant or mixed values or one `FieldRef.Value()`, `FieldRef.SetFilter` with one typed or Variant value or more
    /// typed values, `Record.SetRange` with one or two Variant values, one `FieldRef.Value()` or a Variant and a
    /// `FieldRef.Value()`, `Record.SetFilter` with Variant values.
    pub(super) fn setrange_written_id(&self, id: &str, args: &[SyntaxNode]) -> Option<&'static str> {
        if let Some(sourced) = self.setfilter_source_id(id, args) {
            return Some(sourced);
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
                _ if args.len() == 3 && self.is_text_value(&args[2]) => Some("Record.SetFilterText#1"),
                _ => None,
            },
            _ => None,
        }
    }
}
